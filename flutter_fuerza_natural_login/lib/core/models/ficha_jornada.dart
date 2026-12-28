import 'package:flutter_fuerza_natural_login/core/formato.dart';

/// Lo que un cazador quiere saber de la jornada antes de reservar. Vacío es que no se ha dicho.
class FichaJornada {
  /// Al organizar, vacía quiere decir todas las de la finca.
  final List<String> especies;
  final String cupo;

  /// "abierto", "cercado" o vacío.
  final String terreno;
  final String garantia;
  final String incluye;
  final String ultimoResultado;
  final String detalles;

  const FichaJornada({
    this.especies = const [],
    this.cupo = '',
    this.terreno = '',
    this.garantia = '',
    this.incluye = '',
    this.ultimoResultado = '',
    this.detalles = '',
  });

  /// Sirve para la jornada pública y para la del organizador, donde los detalles son la
  /// descripción y, si nadie la ha escrito, repite el título.
  factory FichaJornada.fromJson(Map<String, dynamic> json) {
    String leer(String campo) => json[campo]?.toString() ?? '';
    final descripcion = leer('descripcion');
    return FichaJornada(
      especies: [for (final e in json['especies'] as List? ?? const []) e.toString()],
      cupo: leer('cupo'),
      terreno: leer('terreno'),
      garantia: leer('garantia'),
      incluye: leer('incluye'),
      ultimoResultado: leer('ultimo_resultado'),
      detalles: json.containsKey('detalles') ? leer('detalles') : (descripcion == leer('titulo') ? '' : descripcion),
    );
  }

  /// Lo vacío se envía como nulo: así se puede borrar un dato.
  Map<String, dynamic> toJson() => {
        'especies': especies.isEmpty ? null : especies,
        for (final MapEntry(:key, :value) in {
          'cupo': cupo,
          'terreno': terreno,
          'garantia': garantia,
          'incluye': incluye,
          'ultimo_resultado': ultimoResultado,
          'descripcion': detalles,
        }.entries)
          key: value.trim().isEmpty ? null : value.trim(),
      };

  /// Nombre y valor de cada dato que se ha dado, en el orden en que se leen.
  List<(String, String)> get datos => [
        ('Cupo', cupo),
        ('Especies', enumerar(especies)),
        ('Terreno', switch (terreno) { 'abierto' => 'Finca abierta', 'cercado' => 'Finca cercada', _ => '' }),
        ('Garantía', garantia),
        ('Incluye', incluye),
        ('Último resultado', ultimoResultado),
        ('Más detalles', detalles),
      ].where((d) => d.$2.isNotEmpty).toList();
}
