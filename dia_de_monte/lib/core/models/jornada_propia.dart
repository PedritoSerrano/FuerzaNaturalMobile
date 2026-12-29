import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/asistente_model.dart';
import 'package:dia_de_monte/core/models/ficha_jornada.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';

/// Jornada vista por quien la organiza.
class JornadaPropia {
  final String id;
  final String fincaId;
  final String fincaNombre;
  final String? foto;
  final TipoReserva tipo;
  final DateTime fecha;
  final double precio;
  final int plazas;
  final int ocupadas;

  /// De las ocupadas, las que aún esperan respuesta.
  final int pedidas;
  final bool cancelada;
  final FichaJornada ficha;

  const JornadaPropia({
    required this.id,
    required this.fincaId,
    required this.fincaNombre,
    this.foto,
    required this.tipo,
    required this.fecha,
    required this.precio,
    required this.plazas,
    this.ocupadas = 0,
    this.pedidas = 0,
    this.cancelada = false,
    this.ficha = const FichaJornada(),
  });

  factory JornadaPropia.fromJson(Map<String, dynamic> json) {
    int personas(bool Function(dynamic estado) cuenta) => [
          for (final r in json['reservas'] as List? ?? const [])
            if (cuenta(r['estado'])) (r['numero_personas'] as num?)?.toInt() ?? 1,
        ].fold(0, (suma, n) => suma + n);
    final fotos = (json['finca'] as Map?)?['imagenes'];

    return JornadaPropia(
        id: json['id'].toString(),
        fincaId: json['id_finca'].toString(),
        fincaNombre: (json['finca'] as Map?)?['nombre']?.toString() ?? '',
        tipo: ReservaModel.leerTipo(json['tipo']) ?? TipoReserva.visita,
        fecha: leerDia(json['fecha_inicio'])!,
        precio: leerDecimal(json['precio'].toString()),
        plazas: (json['plazas_max'] as num?)?.toInt() ?? 0,
        cancelada: json['estado'] == 'cancelado',
        ficha: FichaJornada.fromJson(json),
        foto: fotos is List && fotos.isNotEmpty ? FincaModel.urlImagen(fotos.first.toString()) : null,
        ocupadas: personas((estado) => estado != 'cancelada'),
        pedidas: personas((estado) => estado == 'pendiente'),
      );
  }

  String get nombre => '${ReservaModel.tipoLabel(tipo)} en $fincaNombre';

  bool get pasada => fecha.isBefore(hoy());

  int get libres => plazas - ocupadas;
}

/// Una persona de la lista del día, con el puesto que le ha tocado.
class FilaAsistente {
  final Asistente datos;
  final String puesto;
  final String cliente;
  final String telefono;

  /// Solo en la primera persona de cada reserva.
  final double? debe;

  const FilaAsistente({
    required this.datos,
    required this.puesto,
    required this.cliente,
    required this.telefono,
    this.debe,
  });
}

class ListaAsistentes {
  final TipoReserva tipo;
  final DateTime fecha;
  final List<FilaAsistente> filas;

  /// Si se da, es la copia guardada en el móvil y no la del servidor.
  final DateTime? guardadaEl;

  const ListaAsistentes({required this.tipo, required this.fecha, required this.filas, this.guardadaEl});

  factory ListaAsistentes.fromJson(Map<String, dynamic> json, {DateTime? guardadaEl}) {
    final evento = json['evento'] as Map;
    final filas = <FilaAsistente>[];
    for (final r in json['reservas'] as List) {
      final asistentes = Asistente.lista(r['asistentes']);
      final puestos = r['puestos'] as List? ?? const [];
      final debe = leerDecimal('${r['precio_total']}') - leerDecimal('${r['pagado'] ?? 0}');
      for (var i = 0; i < ((r['personas'] as num?)?.toInt() ?? 1); i++) {
        filas.add(FilaAsistente(
          datos: i < asistentes.length ? asistentes[i] : const Asistente(),
          puesto: i < puestos.length ? puestos[i].toString() : '',
          cliente: r['cliente']?.toString() ?? '',
          telefono: r['telefono']?.toString() ?? '',
          debe: i == 0 && debe > 0 ? debe : null,
        ));
      }
    }
    return ListaAsistentes(
      tipo: ReservaModel.leerTipo(evento['tipo']) ?? TipoReserva.visita,
      fecha: leerDia(evento['fecha_inicio'])!,
      filas: filas,
      guardadaEl: guardadaEl,
    );
  }

  bool get caza => tipo != TipoReserva.visita;
  int get completas => filas.where((f) => f.datos.completo(caza: caza)).length;
  bool get sorteada => filas.any((f) => f.puesto.isNotEmpty);
}

/// Condiciones que pone cada finca a sus reservas.
extension CondicionesFinca on FincaModel {
  double senal(double total) => (total * senalPorcentaje).round() / 100;
}
