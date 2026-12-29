import 'package:dio/dio.dart';

/// Lo que se le dice a la persona cuando falla una petición.
String mensajeError(DioException e) {
  final datos = e.response?.data;
  if (datos is Map) {
    // Laravel resume varios fallos en "message"; el primero, entero, se entiende mejor.
    final errores = datos['errors'];
    if (errores is Map && errores.isNotEmpty) {
      final primero = errores.values.first;
      return (primero is List ? primero.first : primero).toString();
    }
    if (datos['message'] != null) return datos['message'].toString();
  }
  return e.response == null
      ? 'No hay conexión. Comprueba la cobertura y vuelve a probar.'
      : 'Algo ha fallado en el servidor. Prueba dentro de un rato.';
}

bool sinConexion(DioException e) => e.response == null;
