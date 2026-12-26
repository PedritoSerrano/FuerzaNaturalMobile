import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';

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
      if (actual is ExplorarLoaded) emit(ExplorarLoaded(todas: actual.todas, filtros: _filtros));
    });
  }

  Future<void> _onLoadRequested(
    ExplorarLoadRequested event,
    Emitter<ExplorarState> emit,
  ) async {
    if (state is! ExplorarLoaded) emit(const ExplorarLoading());
    try {
      final fincas = await _repo.getFincas();
      emit(ExplorarLoaded(
        todas: [
          for (final f in fincas)
            if (f.estado == EstadoFinca.activa &&
                (currentUserId == null || f.propietarioId != currentUserId))
              f,
        ],
        filtros: _filtros,
      ));
    } catch (e) {
      emit(ExplorarError(e.toString()));
    }
  }
}
