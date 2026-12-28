import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/ficha_jornada.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';

/// Día de caza o de visita que la finca tiene abierto a reservas.
class JornadaModel {
  final TipoReserva tipo;
  final DateTime fecha;
  final double precio;
  final int plazasMax;
  final int plazasLibres;
  final FichaJornada ficha;

  const JornadaModel({
    required this.tipo,
    required this.fecha,
    required this.precio,
    required this.plazasMax,
    required this.plazasLibres,
    this.ficha = const FichaJornada(),
  });

  factory JornadaModel.fromJson(Map<String, dynamic> json) => JornadaModel(
        tipo: ReservaModel.leerTipo(json['tipo']) ?? TipoReserva.visita,
        fecha: DateTime.parse(json['fecha'].toString()),
        precio: double.tryParse(json['precio'].toString()) ?? 0,
        plazasMax: (json['plazas_max'] as num?)?.toInt() ?? 0,
        plazasLibres: (json['plazas_libres'] as num?)?.toInt() ?? 0,
        ficha: FichaJornada.fromJson(json),
      );

  bool get completa => plazasLibres <= 0;

  String get plazas => switch (plazasLibres) {
        <= 0 => 'Completa',
        1 => 'Queda una plaza',
        _ => 'Quedan ${contar(plazasLibres, 'plaza')}',
      };
}
