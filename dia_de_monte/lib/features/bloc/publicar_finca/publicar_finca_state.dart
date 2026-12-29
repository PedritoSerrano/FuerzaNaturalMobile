part of 'publicar_finca_bloc.dart';

class PublicarFincaState {
  final int paso; 
  
  final String? fincaId;
  final String nombre;
  final String provincia;
  final String localidad;
  final String descripcion;
  final double superficie;
  final double precioDia;
  final int capacidad;
  final List<String> especies;
  final List<String> servicios;
  final String normas;
  final List<String> fotos; 
  final LatLng? punto;
  final bool publicando;
  final bool publicada;
  final String? error;

  const PublicarFincaState({
    this.paso = 0,
    this.fincaId,
    this.nombre = '',
    this.provincia = '',
    this.localidad = '',
    this.descripcion = '',
    this.superficie = 0,
    this.precioDia = 0,
    this.capacidad = 0,
    this.especies = const [],
    this.servicios = const [],
    this.normas = '',
    this.fotos = const [],
    this.punto,
    this.publicando = false,
    this.publicada = false,
    this.error,
  });

  static const int totalPasos = 6;

  
  bool get pasoValido {
    switch (paso) {
      case 0: 
        return nombre.trim().isNotEmpty &&
            provincia.isNotEmpty &&
            descripcion.trim().length >= 20;
      case 1:
        return superficie > 0 && precioDia > 0;
      case 2: 
        return especies.isNotEmpty;
      default:
        return true;
    }
  }

  bool get datosCompletos =>
      nombre.trim().isNotEmpty &&
      provincia.isNotEmpty &&
      superficie > 0 &&
      precioDia > 0;

  PublicarFincaState copyWith({
    int? paso,
    String? fincaId,
    String? nombre,
    String? provincia,
    String? localidad,
    String? descripcion,
    double? superficie,
    double? precioDia,
    int? capacidad,
    List<String>? especies,
    List<String>? servicios,
    String? normas,
    List<String>? fotos,
    LatLng? punto,
    bool? publicando,
    bool? publicada,
    String? error,
  }) {
    return PublicarFincaState(
      paso: paso ?? this.paso,
      fincaId: fincaId ?? this.fincaId,
      nombre: nombre ?? this.nombre,
      provincia: provincia ?? this.provincia,
      localidad: localidad ?? this.localidad,
      descripcion: descripcion ?? this.descripcion,
      superficie: superficie ?? this.superficie,
      precioDia: precioDia ?? this.precioDia,
      capacidad: capacidad ?? this.capacidad,
      especies: especies ?? this.especies,
      servicios: servicios ?? this.servicios,
      normas: normas ?? this.normas,
      fotos: fotos ?? this.fotos,
      punto: punto ?? this.punto,
      publicando: publicando ?? this.publicando,
      publicada: publicada ?? this.publicada,
      error: error,
    );
  }
}
