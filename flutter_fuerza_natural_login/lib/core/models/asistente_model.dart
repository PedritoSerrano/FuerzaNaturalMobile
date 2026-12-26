/// Una de las personas que vienen con una reserva. Son datos personales: no se escriben en los registros.
class Asistente {
  final String nombre;
  final String documento;
  final String licencia;
  final String seguro;

  const Asistente({this.nombre = '', this.documento = '', this.licencia = '', this.seguro = ''});

  factory Asistente.fromJson(Map<String, dynamic> json) => Asistente(
        nombre: json['nombre']?.toString() ?? '',
        documento: json['documento']?.toString() ?? '',
        licencia: json['licencia']?.toString() ?? '',
        seguro: json['seguro']?.toString() ?? '',
      );

  Map<String, String> toJson() =>
      {'nombre': nombre, 'documento': documento, 'licencia': licencia, 'seguro': seguro};

  bool get vacio => [nombre, documento, licencia, seguro].every((t) => t.isEmpty);

  /// En una visita no se caza: no hacen falta licencia ni seguro.
  bool completo({required bool caza}) =>
      nombre.isNotEmpty && documento.isNotEmpty && (!caza || (licencia.isNotEmpty && seguro.isNotEmpty));

  static List<Asistente> lista(dynamic json) => [
        if (json is List)
          for (final a in json) Asistente.fromJson(Map<String, dynamic>.from(a as Map)),
      ];
}
