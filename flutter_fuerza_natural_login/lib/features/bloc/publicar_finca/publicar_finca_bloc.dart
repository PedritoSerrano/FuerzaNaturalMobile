import 'package:dio/dio.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/fotos.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:latlong2/latlong.dart';

part 'publicar_finca_event.dart';
part 'publicar_finca_state.dart';

class PublicarFincaBloc extends Bloc<PublicarFincaEvent, PublicarFincaState> {
  final FincasRepository _repo;
  final FincaModel? _original;

  PublicarFincaBloc({FincasRepository? repo})
      : _repo = repo ?? FincasRepository(),
        _original = null,
        super(const PublicarFincaState()) {
    _registerHandlers();
  }

  
  PublicarFincaBloc.editar(FincaModel finca, {FincasRepository? repo})
      : _repo = repo ?? FincasRepository(),
        _original = finca,
        super(PublicarFincaState(
          fincaId: finca.id,
          nombre: finca.nombre,
          provincia: finca.provincia,
          localidad: finca.localidad ?? '',
          descripcion: finca.descripcion,
          superficie: finca.superficie,
          precioDia: finca.precioDia,
          capacidad: finca.capacidad,
          especies: List.from(finca.especies),
          servicios: List.from(finca.servicios),
          normas: finca.normas.join('\n'),
          punto: finca.punto,
        )) {
    _registerHandlers();
  }

  void _registerHandlers() {
    on<PublicarFincaIniciar>(_onIniciar);
    on<PublicarFincaSiguientePaso>(_onSiguientePaso);
    on<PublicarFincaAnteriorPaso>(_onAnteriorPaso);
    on<PublicarFincaActualizarBasico>(_onActualizarBasico);
    on<PublicarFincaSituar>((e, emit) => emit(state.copyWith(punto: e.punto)));
    on<PublicarFincaActualizarDetalles>(_onActualizarDetalles);
    on<PublicarFincaActualizarEspecies>(_onActualizarEspecies);
    on<PublicarFincaActualizarServicios>(_onActualizarServicios);
    on<PublicarFincaActualizarNormas>(_onActualizarNormas);
    on<PublicarFincaActualizarFotos>(_onActualizarFotos);
    on<PublicarFincaPublicar>(_onPublicar);
    on<PublicarFincaReset>(_onReset);
  }

  void _onIniciar(PublicarFincaIniciar e, Emitter<PublicarFincaState> emit) =>
      emit(const PublicarFincaState());

  void _onSiguientePaso(
      PublicarFincaSiguientePaso e, Emitter<PublicarFincaState> emit) {
    if (state.paso < PublicarFincaState.totalPasos - 1) {
      emit(state.copyWith(paso: state.paso + 1));
    }
  }

  void _onAnteriorPaso(
      PublicarFincaAnteriorPaso e, Emitter<PublicarFincaState> emit) {
    if (state.paso > 0) {
      emit(state.copyWith(paso: state.paso - 1));
    }
  }

  void _onActualizarBasico(
      PublicarFincaActualizarBasico e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(
      nombre: e.nombre,
      provincia: e.provincia,
      localidad: e.localidad,
      descripcion: e.descripcion,
    ));
  }

  void _onActualizarDetalles(
      PublicarFincaActualizarDetalles e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(
      superficie: e.superficie,
      precioDia: e.precioDia,
      capacidad: e.capacidad,
    ));
  }

  void _onActualizarEspecies(
      PublicarFincaActualizarEspecies e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(especies: e.especies));
  }

  void _onActualizarServicios(
      PublicarFincaActualizarServicios e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(servicios: e.servicios));
  }

  void _onActualizarNormas(
      PublicarFincaActualizarNormas e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(normas: e.normas));
  }

  void _onActualizarFotos(
      PublicarFincaActualizarFotos e, Emitter<PublicarFincaState> emit) {
    emit(state.copyWith(fotos: e.fotos));
  }

  Future<void> _onPublicar(
      PublicarFincaPublicar e, Emitter<PublicarFincaState> emit) async {
    if (!state.datosCompletos) {
      emit(state.copyWith(
          error: 'Completa al menos el nombre, provincia, superficie y precio.'));
      return;
    }
    emit(state.copyWith(publicando: true, error: null));
    try {
      
      final ubicacion = [state.localidad, state.provincia]
          .where((s) => s.isNotEmpty)
          .join(', ');

      
      final formData = FormData.fromMap({
        'nombre': state.nombre,
        // Al editar, la ubicación solo se envía si ha cambiado: el modelo no
        // guarda el texto original completo y lo recortaría.
        if (_ubicacionCambiada) ...{
          'ubicacion': ubicacion,
          'provincia': state.provincia,
          'localidad': state.localidad,
        },
        'descripcion': state.descripcion,
        if (state.punto case final punto?) ...{
          'latitud': punto.latitude.toStringAsFixed(6),
          'longitud': punto.longitude.toStringAsFixed(6),
        },
        
        'extension': state.superficie,
        'superficie': state.superficie, 
        'precio_base': state.precioDia,
        'precio_dia': state.precioDia, 
        'capacidad': state.capacidad,
        'especies': state.especies.join(','),
        'servicios': state.servicios.join(','),
        'normas': state.normas,
        // Editar una finca pausada no debe volver a activarla.
        if (_original == null) 'estado': 'activa',
      });

      formData.files.addAll(await fotosParaEnviar(state.fotos));

      if (state.fincaId != null) {
        await _repo.actualizarFincaFormData(state.fincaId!, formData);
      } else {
        await _repo.crearFincaFormData(formData);
      }
      emit(state.copyWith(publicando: false, publicada: true));
    } catch (err) {
      emit(state.copyWith(publicando: false, error: err.toString()));
    }
  }

  bool get _ubicacionCambiada =>
      _original == null ||
      state.provincia != _original.provincia ||
      state.localidad != (_original.localidad ?? '');

  void _onReset(PublicarFincaReset e, Emitter<PublicarFincaState> emit) {
    emit(const PublicarFincaState());
  }
}
