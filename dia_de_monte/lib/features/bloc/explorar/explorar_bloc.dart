import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/fincas_repository.dart';

part 'explorar_event.dart';
part 'explorar_state.dart';

class ExplorarBloc extends Bloc<ExplorarEvent, ExplorarState> {
  final FincasRepository _repo;
  final String? currentUserId;

  /// Se guardan aparte del estado: así siguen puestos al recargar o tras un error.
  Filtros _filtros = const Filtros();

  ExplorarBloc({FincasRepository? repo, this.currentUserId})
      : _repo = repo ?? FincasRepository(),
        super(const ExplorarInitial()) {
    on<ExplorarLoadRequested>(_onLoadRequested);
    on<ExplorarFiltrosChanged>((event, emit) {
      _filtros = event.cambiar(_filtros);
      final actual = state;
      if (actual is ExplorarLoaded) {
        emit(ExplorarLoaded(todas: actual.todas, jornadas: actual.jornadas, filtros: _filtros));
      }
    });
  }

  Future<void> _onLoadRequested(
    ExplorarLoadRequested event,
    Emitter<ExplorarState> emit,
  ) async {
    if (state is! ExplorarLoaded) emit(const ExplorarLoading());
    try {
      final (fincas, jornadas) = await (_repo.getFincas(), _repo.getTodasLasJornadas()).wait;
      emit(ExplorarLoaded(
        todas: [
          for (final f in fincas)
            if (f.estado == EstadoFinca.activa &&
                (currentUserId == null || f.propietarioId != currentUserId))
              f,
        ],
        jornadas: jornadas,
        filtros: _filtros,
      ));
    } on ParallelWaitError catch (e) {
      final fallos = e.errors as (AsyncError?, AsyncError?);
      emit(ExplorarError('${(fallos.$1 ?? fallos.$2)!.error}'));
    } catch (e) {
      emit(ExplorarError(e.toString()));
    }
  }
}
