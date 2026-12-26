part of 'explorar_bloc.dart';

abstract class ExplorarEvent {
  const ExplorarEvent();
}

class ExplorarLoadRequested extends ExplorarEvent {
  const ExplorarLoadRequested();
}

/// Recibe los filtros que hay puestos y devuelve los nuevos.
class ExplorarFiltrosChanged extends ExplorarEvent {
  final Filtros Function(Filtros actuales) cambiar;
  const ExplorarFiltrosChanged(this.cambiar);
}
