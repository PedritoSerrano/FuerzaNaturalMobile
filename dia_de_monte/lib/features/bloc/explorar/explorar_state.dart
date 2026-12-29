part of 'explorar_bloc.dart';

class Filtros {
  final String texto;
  final TipoReserva? tipo;
  final String provincia;
  final double? maxPrecio;
  final double? minSuperficie;

  const Filtros({
    this.texto = '',
    this.tipo,
    this.provincia = '',
    this.maxPrecio,
    this.minSuperficie,
  });

  Filtros conTexto(String texto) => Filtros(
      texto: texto, tipo: tipo, provincia: provincia, maxPrecio: maxPrecio, minSuperficie: minSuperficie);

  Filtros conTipo(TipoReserva? tipo) => Filtros(
      texto: texto, tipo: tipo, provincia: provincia, maxPrecio: maxPrecio, minSuperficie: minSuperficie);

  Filtros conHoja({String provincia = '', double? maxPrecio, double? minSuperficie}) => Filtros(
      texto: texto, tipo: tipo, provincia: provincia, maxPrecio: maxPrecio, minSuperficie: minSuperficie);

  /// Los de la hoja de filtros, sin contar la búsqueda ni las pestañas.
  bool get hayHoja => provincia.isNotEmpty || maxPrecio != null || minSuperficie != null;

  bool get hay => hayHoja || texto.isNotEmpty || tipo != null;

  bool cumple(FincaModel f) =>
      (tipo == null || f.tiposProximos.contains(tipo)) &&
      (maxPrecio == null || f.precioDia <= maxPrecio!) &&
      (minSuperficie == null || f.superficie >= minSuperficie!) &&
      _contiene(f.ubicacion, provincia) &&
      [f.nombre, f.ubicacion, ...f.especies].any((t) => _contiene(t, texto));

  /// Como `cumple`, pero con el precio, el tipo y las especies de ese día, que pueden no ser los de la finca.
  bool cumpleJornada(JornadaModel j, FincaModel f) =>
      (tipo == null || j.tipo == tipo) &&
      (maxPrecio == null || j.precio <= maxPrecio!) &&
      (minSuperficie == null || f.superficie >= minSuperficie!) &&
      _contiene(f.ubicacion, provincia) &&
      [f.nombre, f.ubicacion, ...j.ficha.especies.isEmpty ? f.especies : j.ficha.especies]
          .any((t) => _contiene(t, texto));

  static bool _contiene(String donde, String que) => _plano(donde).contains(_plano(que));

  /// Sin tildes ni mayúsculas: en el móvil casi nadie escribe "Córdoba" o "jabalí".
  static String _plano(String s) {
    const con = 'áéíóúüñ', sin = 'aeiouun';
    return s
        .trim()
        .toLowerCase()
        .split('')
        .map((c) => con.contains(c) ? sin[con.indexOf(c)] : c)
        .join();
  }
}

abstract class ExplorarState {
  const ExplorarState();
}

class ExplorarInitial extends ExplorarState {
  const ExplorarInitial();
}

class ExplorarLoading extends ExplorarState {
  const ExplorarLoading();
}

class ExplorarLoaded extends ExplorarState {
  final List<FincaModel> todas;
  final List<JornadaModel> jornadas;
  final Filtros filtros;

  /// Los días que se pueden reservar, por fecha.
  late final List<(JornadaModel, FincaModel)> abiertas = _abiertas();

  /// Fincas que cumplen los filtros pero no tienen un día en `abiertas`.
  late final List<FincaModel> sinDia = _sinDia();

  /// Todas las que salen en el mapa.
  late final List<FincaModel> mostradas = [
    ...{for (final (_, finca) in abiertas) finca},
    ...sinDia,
  ];

  ExplorarLoaded({required this.todas, this.jornadas = const [], this.filtros = const Filtros()});

  List<(JornadaModel, FincaModel)> _abiertas() {
    final porId = {for (final f in todas) f.id: f};
    return [
      for (final j in jornadas)
        if (porId[j.fincaId] case final f? when !j.completa && filtros.cumpleJornada(j, f)) (j, f),
    ]..sort((a, b) => a.$1.fecha.compareTo(b.$1.fecha));
  }

  List<FincaModel> _sinDia() {
    final conDia = {for (final (_, f) in abiertas) f.id};
    return todas.where((f) => !conDia.contains(f.id) && filtros.cumple(f)).toList();
  }
}

class ExplorarError extends ExplorarState {
  final String mensaje;
  const ExplorarError(this.mensaje);
}
