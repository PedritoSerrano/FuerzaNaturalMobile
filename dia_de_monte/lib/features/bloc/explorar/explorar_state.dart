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
  final List<FincaModel> mostradas;
  final Filtros filtros;

  ExplorarLoaded({required this.todas, this.filtros = const Filtros()})
      : mostradas = todas.where(filtros.cumple).toList();
}

class ExplorarError extends ExplorarState {
  final String mensaje;
  const ExplorarError(this.mensaje);
}
