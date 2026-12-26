import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_fuerza_natural_login/core/config/api_config.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  factory ApiService() => _instance;

  late final Dio _dio;
  final _storage = const FlutterSecureStorage();

  static const _tokenKey = 'auth_token';

  
  
  final _unauthorizedController = StreamController<void>.broadcast();
  Stream<void> get unauthorizedStream => _unauthorizedController.stream;

  ApiService._internal() {
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConfig.baseUrl,
        connectTimeout: const Duration(seconds: 8),
        receiveTimeout: const Duration(seconds: 8),
        headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
      ),
    );

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _storage.read(key: _tokenKey);
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          debugPrint('[ApiService] --> ${options.method} ${options.uri}');
          return handler.next(options);
        },
        onResponse: (response, handler) {
          debugPrint('[ApiService] <-- ${response.statusCode} ${response.requestOptions.uri}');
          return handler.next(response);
        },
        onError: (DioException error, handler) async {
          debugPrint(
            '[ApiService] ERROR ${error.response?.statusCode ?? error.type.name} '
            '${error.requestOptions.uri}\n'
            '  message: ${error.message}',
          );
          if (error.response?.statusCode == 401) {
            debugPrint('[ApiService] 401 detectado → borrando token y notificando');
            await deleteToken();
            _unauthorizedController.add(null);
          }
          return handler.next(error);
        },
      ),
    );
  }

  
  Future<void> saveToken(String token) =>
      _storage.write(key: _tokenKey, value: token);

  /// Con la sesión se va todo lo guardado: también las listas de asistentes.
  Future<void> deleteToken() => _storage.deleteAll();

  Future<void> guardar(String clave, String valor) => _storage.write(key: clave, value: valor);
  Future<String?> leer(String clave) => _storage.read(key: clave);
  Future<void> borrar(String clave) => _storage.delete(key: clave);
  Future<Map<String, String>> guardado() => _storage.readAll();

  Future<String?> getToken() => _storage.read(key: _tokenKey);

  Future<bool> hasToken() async => (await _storage.read(key: _tokenKey)) != null;

  
  Future<Response> get(String path, {Map<String, dynamic>? queryParameters}) =>
      _dio.get(path, queryParameters: queryParameters);

  Future<Response> post(String path, {dynamic data}) =>
      _dio.post(path, data: data);

  /// Subir fotos puede tardar más que una petición normal.
  Future<Response> postFormData(String path, {required FormData data}) =>
      _dio.post(path, data: data,
          options: Options(
            contentType: 'multipart/form-data',
            sendTimeout: const Duration(seconds: 60),
            receiveTimeout: const Duration(seconds: 60),
          ));

  /// PHP solo lee los archivos adjuntos si la petición es POST, así que se
  /// envía como POST y Laravel la trata como PATCH gracias al campo _method.
  Future<Response> patchFormData(String path, {required FormData data}) {
    data.fields.add(const MapEntry('_method', 'PATCH'));
    return postFormData(path, data: data);
  }

  Future<Response> put(String path, {dynamic data}) =>
      _dio.put(path, data: data);

  Future<Response> patch(String path, {dynamic data}) =>
      _dio.patch(path, data: data);

  Future<Response> delete(String path, {dynamic data}) => _dio.delete(path, data: data);
}
