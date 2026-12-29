class ApiConfig {
  
  /// Por defecto apunta al ordenador visto desde el emulador de Android.
  /// Para otro servidor: flutter run --dart-define=API_URL=https://mi-api.com/api
  static const String baseUrl =
      String.fromEnvironment('API_URL', defaultValue: 'http://10.0.2.2:8000/api');

  
  /// La web pública, donde están las condiciones y la política de privacidad.
  static const String webUrl =
      String.fromEnvironment('WEB_URL', defaultValue: 'http://10.0.2.2:4200');

  static const String login = '/login';
  static const String register = '/register';
  static const String logout = '/logout';
  static const String me = '/user';
  static const String miPerfil = '/mi-perfil';

  
  static const String fincas = '/fincas';
  static String fincaDetalle(String id) => '/fincas/$id';
  static String fincaJornadas(String id) => '/fincas/$id/jornadas';
  static String fincaResenas(String id) => '/fincas/$id/resenas';

  
  static const String misReservas = '/mis-reservas';
  static String reservaDetalle(String id) => '/mis-reservas/$id';
  static const String crearReserva = '/mis-reservas';

  
  static const String misValoraciones = '/mis-valoraciones';

  
  static const String misFincas = '/mis-fincas';
  static String miFincaDetalle(String id) => '/mis-fincas/$id';
  static String miFincaEstado(String id) => '/mis-fincas/$id/estado';
}
