import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/reservas_repository.dart';

part 'mis_reservas_event.dart';
part 'mis_reservas_state.dart';

class MisReservasBloc extends Bloc<MisReservasEvent, MisReservasState> {
  final ReservasRepository _repo;

  MisReservasBloc({ReservasRepository? repo})
      : _repo = repo ?? ReservasRepository(),
        super(const MisReservasInitial()) {
    on<MisReservasLoadRequested>(_onLoadRequested);
  }

  Future<void> _onLoadRequested(
      MisReservasLoadRequested event, Emitter<MisReservasState> emit) async {
    if (state is! MisReservasLoaded) emit(const MisReservasLoading());
    try {
      emit(MisReservasLoaded(await _repo.getMisReservas()));
    } catch (e) {
      emit(MisReservasError(e.toString()));
    }
  }
}
