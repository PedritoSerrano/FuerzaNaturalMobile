const _meses = ['ene', 'feb', 'mar', 'abr', 'may', 'jun', 'jul', 'ago', 'sep', 'oct', 'nov', 'dic'];

const _mesesLargos = [
  'enero', 'febrero', 'marzo', 'abril', 'mayo', 'junio',
  'julio', 'agosto', 'septiembre', 'octubre', 'noviembre', 'diciembre',
];
const _dias = ['lunes', 'martes', 'miércoles', 'jueves', 'viernes', 'sábado', 'domingo'];

String mesCorto(DateTime fecha) => _meses[fecha.month - 1];

String fechaCorta(DateTime fecha) => '${fecha.day} ${mesCorto(fecha)} ${fecha.year}';

/// "viernes 1 de enero"
String fechaLarga(DateTime fecha) =>
    '${_dias[fecha.weekday - 1]} ${fecha.day} de ${_mesesLargos[fecha.month - 1]}';

/// "Enero 2027"
String mesYAno(DateTime fecha) => '${mayuscula(_mesesLargos[fecha.month - 1])} ${fecha.year}';

String mayuscula(String texto) =>
    texto.isEmpty ? texto : texto[0].toUpperCase() + texto.substring(1);

/// ["Ciervo", "Jabalí", "Corzo"] -> "Ciervo, jabalí y corzo"
String enumerar(List<String> cosas) {
  final textos = [for (final (i, c) in cosas.indexed) i == 0 ? c : c.toLowerCase()];
  if (textos.length < 2) return textos.join();
  final ultimo = textos.removeLast();
  // Delante del sonido "i" la conjunción cambia: "corzo e íbice".
  final y = RegExp(r'^h?[ií](?![aeou])').hasMatch(ultimo) ? 'e' : 'y';
  return '${textos.join(', ')} $y $ultimo';
}

DateTime hoy() {
  final ahora = DateTime.now();
  return DateTime(ahora.year, ahora.month, ahora.day);
}

/// Lee solo el día: la API manda la fecha a medianoche UTC y pasarla a hora local podría cambiarlo.
DateTime? leerDia(dynamic valor) {
  final texto = valor?.toString() ?? '';
  return texto.length < 10 ? null : DateTime.tryParse(texto.substring(0, 10));
}

String diaIso(DateTime fecha) => fecha.toIso8601String().substring(0, 10);

/// 1250 -> "1.250 €", 361.5 -> "361,50 €"
String euros(double cantidad) {
  final partes = cantidad.toStringAsFixed(2).split('.');
  final enteros = partes[0].replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  return partes[1] == '00' ? '$enteros €' : '$enteros,${partes[1]} €';
}

/// 400 -> "400", 250.5 -> "250,5"
String decimal(double valor) =>
    valor.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '').replaceAll('.', ',');

/// Lee un número escrito con coma o con punto decimal.
double leerDecimal(String texto) => double.tryParse(texto.trim().replaceAll(',', '.')) ?? 0;

/// "1 persona", "3 personas"
String contar(int cantidad, String singular, [String? plural]) =>
    '$cantidad ${cantidad == 1 ? singular : plural ?? '${singular}s'}';
