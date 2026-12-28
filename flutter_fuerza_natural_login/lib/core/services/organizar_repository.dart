import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/ficha_jornada.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_propia.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/api_service.dart';
import 'package:flutter_fuerza_natural_login/core/services/errores.dart';

/// Lo que hace quien organiza: sus jornadas y las reservas que recibe. La API solo le deja ver lo suyo.
class OrganizarRepository {
  final _api = ApiService();

  Future<T> _pedir<T>(Future<T> Function() peticion) async {
    try {
      return await peticion();
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<List<JornadaPropia>> jornadas() => _pedir(() async {
        final r = await _api.get('/eventos');
        return [for (final j in r.data as List) JornadaPropia.fromJson(j as Map<String, dynamic>)];
      });

  Future<List<ReservaModel>> reservas() => _pedir(() async {
        final r = await _api.get('/reservas');
        return [for (final x in r.data as List) ReservaModel.fromJson(x as Map<String, dynamic>)];
      });

  /// Sin `id` crea la jornada; con él, la cambia.
  Future<void> guardarJornada({
    String? id,
    required String fincaId,
    required TipoReserva tipo,
    required DateTime fecha,
    required double precio,
    required int plazas,
    required FichaJornada ficha,
  }) =>
      _pedir(() async {
        final datos = {
          ...ficha.toJson(),
          'id_finca': int.parse(fincaId),
          'tipo': tipo.name,
          'fecha_inicio': diaIso(fecha),
          'precio': precio,
          'plazas_max': plazas,
        };
        id == null ? await _api.post('/eventos', data: datos) : await _api.put('/eventos/$id', data: datos);
      });

  Future<void> cancelarJornada(String id) => _pedir(() => _api.post('/eventos/$id/cancelar'));

  Future<void> cambiarReserva(String id, {String? estado, double? pagado}) =>
      _pedir(() => _api.put('/reservas/$id', data: {'estado': ?estado, 'pagado': ?pagado}));

  Future<void> apuntarReserva({
    required String jornadaId,
    required String nombre,
    required int personas,
    String telefono = '',
    String email = '',
  }) =>
      _pedir(() => _api.post('/reservas', data: {
            'id_evento': int.parse(jornadaId),
            'nombre_cliente': nombre,
            'telefono_cliente': telefono,
            'email_cliente': email,
            'numero_personas': personas,
          }));

  /// En el campo no suele haber cobertura: la última lista vista queda guardada, cifrada, en el móvil.
  Future<ListaAsistentes> asistentes(String id) async {
    try {
      final r = await _api.get('/eventos/$id/asistentes');
      return _guardar(id, r.data as Map<String, dynamic>);
    } on DioException catch (e) {
      final copia = sinConexion(e) ? await _api.leer('$_lista$id') : null;
      if (copia == null) throw mensajeError(e);
      final guardada = jsonDecode(copia) as Map<String, dynamic>;
      return ListaAsistentes.fromJson(guardada['datos'] as Map<String, dynamic>,
          guardadaEl: DateTime.parse(guardada['el'] as String));
    }
  }

  Future<ListaAsistentes> sortear(String id, List<String> puestos) => _pedir(() async {
        final r = await _api.post('/eventos/$id/sorteo', data: {'puestos': puestos});
        return _guardar(id, r.data as Map<String, dynamic>);
      });

  static const _lista = 'lista_';

  Future<ListaAsistentes> _guardar(String id, Map<String, dynamic> datos) async {
    final lista = ListaAsistentes.fromJson(datos);
    final ahora = DateTime.now();
    try {
      // Llevan DNI y teléfonos: se borran del móvil una semana después de la jornada.
      for (final MapEntry(:key, :value) in (await _api.guardado()).entries) {
        if (!key.startsWith(_lista)) continue;
        final vieja = ListaAsistentes.fromJson((jsonDecode(value) as Map)['datos'] as Map<String, dynamic>);
        if (ahora.difference(vieja.fecha).inDays > 7) await _api.borrar(key);
      }
      if (ahora.difference(lista.fecha).inDays <= 7) {
        await _api.guardar('$_lista$id', jsonEncode({'el': ahora.toIso8601String(), 'datos': datos}));
      }
    } catch (_) {
      // Sin copia la lista se ve igual; solo faltará si se pierde la cobertura.
    }
    return lista;
  }
}
