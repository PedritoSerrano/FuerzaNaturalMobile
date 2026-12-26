part of 'mis_reservas_bloc.dart';

abstract class MisReservasState {
  const MisReservasState();
}

class MisReservasInitial extends MisReservasState {
  const MisReservasInitial();
}

class MisReservasLoading extends MisReservasState {
  const MisReservasLoading();
}

class MisReservasLoaded extends MisReservasState {
  /// La más próxima primero.
  final List<ReservaModel> proximas;

  /// Completadas y canceladas, la más reciente primero.
  final List<ReservaModel> pasadas;

  MisReservasLoaded(List<ReservaModel> todas)
      : proximas = todas.where((r) => !_terminada(r)).toList()
          ..sort((a, b) => a.fechaInicio.compareTo(b.fechaInicio)),
        pasadas = todas.where(_terminada).toList()
          ..sort((a, b) => b.fechaInicio.compareTo(a.fechaInicio));

  static bool _terminada(ReservaModel r) =>
      r.estado == EstadoReserva.completada || r.estado == EstadoReserva.cancelada;
}

class MisReservasError extends MisReservasState {
  final String mensaje;
  const MisReservasError(this.mensaje);
}
