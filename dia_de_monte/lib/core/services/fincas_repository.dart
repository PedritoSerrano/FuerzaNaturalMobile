import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:dia_de_monte/core/config/api_config.dart';
import 'package:dia_de_monte/core/fotos.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/services/api_service.dart';
import 'package:dia_de_monte/core/services/errores.dart';

class FincasRepository {
  final _api = ApiService();

  
  static List _extractList(dynamic data, [List<String> keys = const ['data', 'fincas']]) {
    if (data is List) return data;
    if (data is Map) {
      for (final k in keys) {
        if (data[k] is List) return data[k] as List;
      }
    }
    return [];
  }

  
  Future<List<FincaModel>> getFincas({String? search, String? provincia}) async {
    try {
      final Map<String, dynamic> params = {'per_page': 100};
      if (search != null && search.isNotEmpty) params['search'] = search;
      if (provincia != null && provincia.isNotEmpty) params['provincia'] = provincia;

      final fincas = <FincaModel>[];
      int pagina = 1, ultima = 1;
      do {
        final response = await _api.get(ApiConfig.fincas, queryParameters: {...params, 'page': pagina});
        final data = response.data;
        fincas.addAll(_extractList(data).map((e) => FincaModel.fromJson(e as Map<String, dynamic>)));
        ultima = data is Map ? (data['last_page'] as int? ?? 1) : 1;
      } while (pagina++ < ultima);
      return fincas;
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[FincasRepo] getFincas error: $e');
      throw e.toString();
    }
  }

  
  Future<List<FincaModel>> getFincasDestacadas() async {
    try {
      final response = await _api.get(ApiConfig.fincas, queryParameters: {'destacada': 1});
      final list = _extractList(response.data);
      
      final fincas = list.map((e) => FincaModel.fromJson(e as Map<String, dynamic>)).toList();
      return fincas.where((f) => f.destacada).toList();
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[FincasRepo] getFincasDestacadas error: $e');
      throw e.toString();
    }
  }

  
  Future<FincaModel> getFinca(String id) async {
    try {
      final response = await _api.get(ApiConfig.fincaDetalle(id));
      final data = response.data;
      final map = (data is Map && data['finca'] is Map)
          ? data['finca'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return FincaModel.fromJson(map);
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[FincasRepo] getFinca error: $e');
      throw e.toString();
    }
  }

  

  
  /// Jornadas abiertas de hoy en adelante, por fecha.
  Future<List<JornadaModel>> getJornadas(String id) async {
    try {
      final response = await _api.get(ApiConfig.fincaJornadas(id));
      return _extractList(response.data)
          .map((e) => JornadaModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<List<Map<String, dynamic>>> getResenas(String id) async {
    try {
      return _extractList((await _api.get(ApiConfig.fincaResenas(id))).data).cast<Map<String, dynamic>>();
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  /// Las de todas las fincas, de hoy en adelante y por fecha.
  Future<List<JornadaModel>> getTodasLasJornadas() async {
    try {
      final jornadas = <JornadaModel>[];
      var pagina = 1, ultima = 1;
      do {
        final data = (await _api.get('/jornadas', queryParameters: {'per_page': 100, 'page': pagina})).data;
        jornadas.addAll(_extractList(data).map((e) => JornadaModel.fromJson(e as Map<String, dynamic>)));
        ultima = data is Map ? (data['last_page'] as int? ?? 1) : 1;
      } while (pagina++ < ultima);
      return jornadas;
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<List<FincaModel>> getMisFincas() async {
    try {
      final response = await _api.get(ApiConfig.misFincas);
      final list = _extractList(response.data);
      return list.map((e) => FincaModel.fromJson(e as Map<String, dynamic>)).toList();
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      debugPrint('[FincasRepo] getMisFincas error: $e');
      throw e.toString();
    }
  }

  
  Future<FincaModel> crearFincaFormData(FormData formData) async {
    try {
      final response = await _api.postFormData(ApiConfig.misFincas, data: formData);
      final data = response.data;
      final map = (data is Map && data['finca'] is Map)
          ? data['finca'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return FincaModel.fromJson(map);
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  
  Future<FincaModel> crearFinca(Map<String, dynamic> payload) async {
    try {
      final response = await _api.post(ApiConfig.misFincas, data: payload);
      final data = response.data;
      final map = (data is Map && data['finca'] is Map)
          ? data['finca'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return FincaModel.fromJson(map);
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  
  Future<FincaModel> actualizarFincaFormData(String id, FormData formData) async {
    try {
      final response = await _api.patchFormData(ApiConfig.miFincaDetalle(id), data: formData);
      final data = response.data;
      final map = (data is Map && data['finca'] is Map)
          ? data['finca'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return FincaModel.fromJson(map);
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  
  Future<FincaModel> agregarFotosFinca(String id, List<String> fotoPaths) async {
    try {
      final form = FormData()..files.addAll(await fotosParaEnviar(fotoPaths));
      final response = await _api.patchFormData(ApiConfig.miFincaDetalle(id), data: form);
      final data = response.data;
      final map = (data is Map && data['finca'] is Map)
          ? data['finca'] as Map<String, dynamic>
          : data as Map<String, dynamic>;
      return FincaModel.fromJson(map);
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  
  Future<void> cambiarEstado(String id, String estado) async {
    try {
      await _api.patch(ApiConfig.miFincaEstado(id), data: {'estado': estado});
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }

  
  Future<void> guardarCondiciones(
    String id, {
    required int senal,
    required int dias,
    required String instrucciones,
    required bool peticiones,
  }) async {
    try {
      await _api.patch(ApiConfig.miFincaDetalle(id), data: {
        'senal_porcentaje': senal,
        'dias_cancelacion': dias,
        'instrucciones_pago': instrucciones,
        'admite_peticiones': peticiones,
      });
    } on DioException catch (e) {
      throw mensajeError(e);
    }
  }

  Future<void> eliminarFinca(String id) async {
    try {
      await _api.delete(ApiConfig.miFincaDetalle(id));
    } on DioException catch (e) {
      throw mensajeError(e);
    } catch (e) {
      throw e.toString();
    }
  }
}
