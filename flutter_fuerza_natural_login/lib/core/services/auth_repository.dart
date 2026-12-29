import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_fuerza_natural_login/core/config/api_config.dart';
import 'package:flutter_fuerza_natural_login/core/models/user_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/api_service.dart';
import 'package:flutter_fuerza_natural_login/core/services/errores.dart';

class AuthRepository {
  final _api = ApiService();

  
  Future<UserModel> login(String email, String password) async {
    try {
      final response = await _api.post(
        ApiConfig.login,
        data: {'email': email, 'password': password},
      );
      debugPrint('[AuthRepo] login status: ${response.statusCode}');
      final data = response.data as Map<String, dynamic>;
      
      final token = (data['access_token'] ?? data['token']) as String?;
      if (token == null) throw 'El servidor no devolvió un token válido';
      await _api.saveToken(token);
      
      final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      debugPrint('[AuthRepo] DioException status: ${e.response?.statusCode}');
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[AuthRepo] error inesperado en login: $e');
      rethrow;
    }
  }

  
  Future<UserModel> register({
    required String nombre,
    required String apellidos,
    required String email,
    required String password,
    String telefono = '',
  }) async {
    try {
      final response = await _api.post(
        ApiConfig.register,
        data: {
          'name': nombre,
          'apellidos': apellidos,
          'email': email,
          'password': password,
          'password_confirmation': password,
          if (telefono.isNotEmpty) 'telefono': telefono,
          'acepta_condiciones': true,
        },
      );
      debugPrint('[AuthRepo] register status: ${response.statusCode}');
      final data = response.data as Map<String, dynamic>;
      final token = (data['access_token'] ?? data['token']) as String?;
      if (token == null) throw 'El servidor no devolvió un token válido';
      await _api.saveToken(token);
      final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      debugPrint('[AuthRepo] DioException register: ${e.response?.statusCode}');
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[AuthRepo] error inesperado en register: $e');
      rethrow;
    }
  }

  
  Future<void> logout() async {
    try {
      await _api.post(ApiConfig.logout);
    } catch (_) {
      
    } finally {
      await _api.deleteToken();
    }
  }

  
  Future<UserModel> getMe() async {
    try {
      final response = await _api.get(ApiConfig.me);
      return UserModel.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  
  Future<UserModel> updateMiPerfil({
    String? nombre,
    String? apellidos,
    String? telefono,
    String? ubicacion,
    String? nombreComercial,
    String? whatsapp,
  }) async {
    try {
      final body = <String, dynamic>{};
      if (nombre != null) body['nombre'] = nombre;
      if (apellidos != null) body['apellidos'] = apellidos;
      if (telefono != null) body['telefono'] = telefono;
      if (ubicacion != null) body['ubicacion'] = ubicacion;
      if (nombreComercial != null) body['nombre_comercial'] = nombreComercial;
      if (whatsapp != null) body['whatsapp'] = whatsapp;
      final response = await _api.patch(ApiConfig.miPerfil, data: body);
      final data = response.data as Map<String, dynamic>;
      final userJson = (data['user'] as Map<String, dynamic>?) ?? data;
      return UserModel.fromJson(userJson);
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  
  Future<void> crearValoracion({
    required String idReserva,
    required int puntuacion,
    String? comentario,
  }) async {
    try {
      final body = <String, dynamic>{
        'id_reserva': idReserva,
        'puntuacion': puntuacion,
        if (comentario != null && comentario.isNotEmpty) 'comentario': comentario,
      };
      await _api.post(ApiConfig.misValoraciones, data: body);
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  /// Devuelve lo que contesta el servidor, que no dice si ese email tiene cuenta.
  Future<String> pedirNuevaClave(String email) async {
    try {
      final r = await _api.post('/forgot-password', data: {'email': email});
      return r.data['status'].toString();
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<void> borrarCuenta(String clave) async {
    try {
      await _api.delete(ApiConfig.miPerfil, data: {'password': clave});
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<bool> isLoggedIn() => _api.hasToken();

  Future<void> deleteToken() => _api.deleteToken();
}
