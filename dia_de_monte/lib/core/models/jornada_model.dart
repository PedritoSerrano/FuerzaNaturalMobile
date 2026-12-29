import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/ficha_jornada.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';

/// Día de caza o de visita que la finca tiene abierto a reservas.
class JornadaModel {
  /// Solo viene en el listado de todas las fincas.
  final String fincaId;
  final TipoReserva tipo;
  final DateTime fecha;
  final double precio;
  final int plazasMax;
  final int plazasLibres;
  final FichaJornada ficha;

  const JornadaModel({
    this.fincaId = '',
    required this.tipo,
    required this.fecha,
    required this.precio,
    required this.plazasMax,
    required this.plazasLibres,
    this.ficha = const FichaJornada(),
  });

  factory JornadaModel.fromJson(Map<String, dynamic> json) => JornadaModel(
        fincaId: (json['finca'] as Map?)?['id']?.toString() ?? '',
        tipo: ReservaModel.leerTipo(json['tipo']) ?? TipoReserva.visita,
        fecha: DateTime.parse(json['fecha'].toString()),
        precio: double.tryParse(json['precio'].toString()) ?? 0,
        plazasMax: (json['plazas_max'] as num?)?.toInt() ?? 0,
        plazasLibres: (json['plazas_libres'] as num?)?.toInt() ?? 0,
        ficha: FichaJornada.fromJson(json),
      );

  bool get completa => plazasLibres <= 0;

  static const _menor = {
    'perdiz', 'codorniz', 'pato', 'becada', 'conejo', 'liebre', 'paloma', 'tórtola', 'zorzal', 'faisán',
  };

  /// "Rececho de ciervo", "Montería de ciervo y jabalí" o "Rececho de caza menor".
  String get titulo {
    final nombre = ReservaModel.tipoLabel(tipo);
    final especies = [for (final e in ficha.especies) e.toLowerCase()];
    if (tipo == TipoReserva.visita) return 'Visita a la finca';
    if (especies.isEmpty) return nombre;
    if (_nombraEspecies) return '$nombre de ${enumerar(especies)}';
    if (especies.every(_menor.contains)) return '$nombre de caza menor';
    return especies.any(_menor.contains) ? nombre : '$nombre de caza mayor';
  }

  bool get _nombraEspecies => ficha.especies.length <= 2;

  /// Lo que se caza, si no lo dice ya el título.
  String get resumen =>
      ficha.cupo.isNotEmpty ? ficha.cupo : (_nombraEspecies ? '' : enumerar(ficha.especies));

  String get plazas => switch (plazasLibres) {
        <= 0 => 'Completa',
        1 => 'Queda una plaza',
        _ => 'Quedan ${contar(plazasLibres, 'plaza')}',
      };
}
