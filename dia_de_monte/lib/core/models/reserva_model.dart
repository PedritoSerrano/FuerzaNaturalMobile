import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/asistente_model.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:latlong2/latlong.dart';

enum EstadoReserva {
  pendiente,
  confirmada,
  cancelada,
  completada,
  enCurso,
}

enum TipoReserva { monteria, rececho, visita }

class ReservaModel {
  final String id;
  final String eventoId;
  final String clienteId;
  final String clienteNombre;
  final String fincaId;
  final String fincaNombre;
  final String fincaProvincia;
  final String fincaPais;
  final String? fincaImageUrl;
  final LatLng? fincaPunto;
  final DateTime fechaInicio;
  final DateTime fechaFin;
  final int numeroDias;
  final int numeroPersonas;
  final double precioTotal;
  final double? descuento;
  final EstadoReserva estado;
  final TipoReserva? tipoReserva;
  final String? notas;
  final DateTime fechaReserva;
  final DateTime? fechaConfirmacion;
  final DateTime? fechaCancelacion;
  final String? motivoCancelacion;
  final bool tieneValoracion;

  final String clienteEmail;
  final String clienteTelefono;
  final double senal;
  final double pagado;

  /// Último día para cancelar sin perder la señal.
  final DateTime? cancelableHasta;
  final bool canceladaPorFinca;
  final List<Asistente> asistentes;
  final List<String> puestos;

  /// Solo llegan cuando la finca ha aceptado la reserva.
  final String instruccionesPago;
  final String contactoNombre;
  final String contactoTelefono;

  const ReservaModel({
    required this.id,
    this.eventoId = '',
    required this.clienteId,
    required this.clienteNombre,
    required this.fincaId,
    required this.fincaNombre,
    this.fincaProvincia = '',
    this.fincaPais = '',
    this.fincaImageUrl,
    this.fincaPunto,
    required this.fechaInicio,
    required this.fechaFin,
    required this.numeroDias,
    required this.numeroPersonas,
    required this.precioTotal,
    this.descuento,
    this.estado = EstadoReserva.pendiente,
    this.tipoReserva,
    this.notas,
    required this.fechaReserva,
    this.fechaConfirmacion,
    this.fechaCancelacion,
    this.motivoCancelacion,
    this.tieneValoracion = false,
    this.clienteEmail = '',
    this.clienteTelefono = '',
    this.senal = 0,
    this.pagado = 0,
    this.cancelableHasta,
    this.canceladaPorFinca = false,
    this.asistentes = const [],
    this.puestos = const [],
    this.instruccionesPago = '',
    this.contactoNombre = '',
    this.contactoTelefono = '',
  });

  bool get caza => tipoReserva != TipoReserva.visita;

  bool get viva =>
      (estado == EstadoReserva.pendiente || estado == EstadoReserva.confirmada) &&
      !leerDia(fechaInicio.toIso8601String())!.isBefore(hoy());

  bool get enPlazo => cancelableHasta != null && !cancelableHasta!.isBefore(hoy());

  double get faltaSenal => (senal - pagado).clamp(0, double.infinity);
  double get faltaTotal => (precioTotal - pagado).clamp(0, double.infinity);

  int get asistentesCompletos => asistentes.where((a) => a.completo(caza: caza)).length;

  String get ubicacion => [fincaProvincia, fincaPais].where((e) => e.isNotEmpty).join(', ');

  
  static double _d(dynamic v) =>
      (num.tryParse(v?.toString() ?? '') ?? 0).toDouble();

  static int _i(dynamic v) =>
      (num.tryParse(v?.toString() ?? '') ?? 0).toInt();

  static DateTime _dt(dynamic v) {
    if (v == null) return DateTime.now();
    return DateTime.tryParse(v.toString()) ?? DateTime.now();
  }

  static DateTime? _dtOpt(dynamic v) {
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }

  static EstadoReserva _parseEstado(dynamic v) {
    final s = v?.toString().toLowerCase() ?? '';
    if (s == 'confirmada' || s == 'confirmed') return EstadoReserva.confirmada;
    if (s == 'cancelada' || s == 'cancelled' || s == 'canceled') return EstadoReserva.cancelada;
    if (s == 'completada' || s == 'completed') return EstadoReserva.completada;
    if (s == 'encurso' || s == 'en_curso' || s == 'in_progress') return EstadoReserva.enCurso;
    return EstadoReserva.pendiente;
  }

  static TipoReserva? leerTipo(dynamic v) {
    final s = v?.toString().toLowerCase() ?? '';
    if (s == 'monteria' || s == 'montería') return TipoReserva.monteria;
    if (s == 'rececho') return TipoReserva.rececho;
    if (s == 'visita') return TipoReserva.visita;
    return null;
  }

  static String tipoLabel(TipoReserva? t) {
    switch (t) {
      case TipoReserva.monteria: return 'Montería';
      case TipoReserva.rececho:  return 'Rececho';
      case TipoReserva.visita:   return 'Visita';
      default: return 'Sin tipo';
    }
  }

  factory ReservaModel.fromJson(Map<String, dynamic> json) {
    
    final evento = json['evento'] as Map<String, dynamic>?;
    final fincaMap = evento?['finca'] as Map<String, dynamic>?;
    final usuario = json['usuario'] as Map<String, dynamic>?;
    final contacto = json['contacto'] as Map<String, dynamic>?;

    
    String? fincaImage(Map<String, dynamic>? f) {
      if (f == null) return null;
      final imgs = f['imagenes'];
      if (imgs is List && imgs.isNotEmpty) return FincaModel.urlImagen(imgs[0].toString());
      if (imgs is String && imgs.isNotEmpty) return imgs;
      return f['imageUrl']?.toString() ?? f['image_url']?.toString();
    }

    
    String provFromUbicacion(Map<String, dynamic>? f) {
      if (f == null) return '';
      final prov = f['provincia']?.toString() ?? '';
      if (prov.isNotEmpty) return prov;
      final ub = f['ubicacion']?.toString() ?? '';
      return ub.split(',').first.trim();
    }

    return ReservaModel(
      id: json['id']?.toString() ?? '0',
      eventoId: (json['id_evento'] ?? evento?['id'] ?? '').toString(),
      
      clienteId: (json['id_usuario'] ?? json['clienteId'] ?? json['cliente_id'] ?? json['user_id'] ?? '0').toString(),
      clienteNombre: usuario != null
          ? [usuario['name'], usuario['apellidos']].nonNulls.join(' ')
          : (json['nombre_cliente'] ?? json['clienteNombre'] ?? '').toString(),
      
      fincaId: (fincaMap?['id'] ?? evento?['id_finca'] ?? json['fincaId'] ?? json['finca_id'] ?? '0').toString(),
      fincaNombre: (fincaMap?['nombre'] ?? json['fincaNombre'] ?? json['finca_nombre'] ?? json['finca']?['nombre'] ?? '').toString(),
      fincaProvincia: provFromUbicacion(fincaMap),
      fincaPais: (fincaMap?['pais'] ?? '').toString(),
      fincaImageUrl: fincaImage(fincaMap) ?? json['fincaImageUrl']?.toString() ?? json['finca_image_url']?.toString(),
      fincaPunto: fincaMap?['latitud'] == null || fincaMap?['longitud'] == null
          ? null
          : LatLng(_d(fincaMap!['latitud']), _d(fincaMap['longitud'])),
      
      fechaInicio: _dt(evento?['fecha_inicio'] ?? json['fechaInicio'] ?? json['fecha_inicio']),
      fechaFin: _dt(evento?['fecha_fin'] ?? json['fechaFin'] ?? json['fecha_fin']),
      numeroDias: _i(json['numeroDias'] ?? json['numero_dias']),
      numeroPersonas: _i(json['numero_personas'] ?? json['numeroPersonas'] ?? json['numero_personas']) == 0
          ? 1
          : _i(json['numero_personas'] ?? json['numeroPersonas']),
      
      precioTotal: _d(json['precio_total'] ?? json['precioTotal']),
      descuento: json['descuento'] != null ? _d(json['descuento']) : null,
      estado: _parseEstado(json['estado']),
      tipoReserva: leerTipo(json['tipo_reserva'] ?? evento?['tipo']),
      notas: json['notas']?.toString(),
      fechaReserva: _dt(json['fechaReserva'] ?? json['fecha_reserva'] ?? json['created_at']),
      fechaConfirmacion: _dtOpt(json['fechaConfirmacion'] ?? json['fecha_confirmacion']),
      fechaCancelacion: _dtOpt(json['fechaCancelacion'] ?? json['fecha_cancelacion']),
      motivoCancelacion: (json['motivoCancelacion'] ?? json['motivo_cancelacion'])?.toString(),
      tieneValoracion: (_i(json['valoraciones_count'])) > 0,
      clienteEmail: (usuario?['email'] ?? json['email_cliente'] ?? '').toString(),
      clienteTelefono: (usuario?['telefono'] ?? json['telefono_cliente'] ?? '').toString(),
      senal: _d(json['senal']),
      pagado: _d(json['pagado']),
      cancelableHasta: leerDia(json['cancelable_hasta']),
      canceladaPorFinca: json['cancelada_por'] == 'finca',
      asistentes: Asistente.lista(json['asistentes']),
      puestos: [for (final p in json['puestos'] as List? ?? const []) p.toString()],
      instruccionesPago: json['instrucciones_pago']?.toString() ?? '',
      contactoNombre: contacto?['nombre']?.toString() ?? '',
      contactoTelefono: contacto?['telefono']?.toString() ?? '',
    );
  }
}
