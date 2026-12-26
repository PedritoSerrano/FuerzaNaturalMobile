import 'package:dio/dio.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/user_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/auth_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/auth/auth_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/publicar_finca/publicar_finca_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

class _AuthFalso extends AuthRepository {
  bool token = true;
  final bool servidorBorraToken;
  _AuthFalso({required this.servidorBorraToken});

  @override
  Future<bool> isLoggedIn() async => token;

  @override
  Future<void> deleteToken() async => token = false;

  @override
  Future<UserModel> getMe() async {
    if (servidorBorraToken) token = false; // lo que hace el interceptor con un 401
    throw 'Error de conexión';
  }
}

class _FincasFalso extends FincasRepository {
  Map<String, String> enviado = {};

  @override
  Future<FincaModel> actualizarFincaFormData(String id, FormData formData) async {
    enviado = Map.fromEntries(formData.fields);
    return _finca;
  }
}

final _finca = FincaModel.fromJson({
  'id': 7,
  'nombre': 'Dehesa',
  'descripcion': 'Dehesa con encinas y alcornoques',
  'ubicacion': 'Badajoz, Extremadura',
  'extension': '250.50',
  'capacidad': 8,
  'precio_base': '180.00',
  'estado': 'pausada',
  'especies': ['Ciervo'],
});

Future<Map<String, String>> _guardar(void Function(PublicarFincaBloc) cambios) async {
  final repo = _FincasFalso();
  final bloc = PublicarFincaBloc.editar(_finca, repo: repo);
  cambios(bloc);
  bloc.add(const PublicarFincaPublicar());
  await bloc.stream.firstWhere((s) => s.publicada || s.error != null);
  expect(bloc.state.error, isNull);
  return repo.enviado;
}

void main() {
  group('sesión al abrir la app', () {
    test('sin conexión se conserva', () async {
      final repo = _AuthFalso(servidorBorraToken: false);
      final bloc = AuthBloc(repo: repo)..add(const AuthCheckRequested());

      await expectLater(
          bloc.stream, emitsInOrder([isA<AuthLoading>(), isA<AuthSinConexion>()]));
      expect(repo.token, isTrue);
    });

    test('si el servidor la rechaza, vuelve al acceso', () async {
      final bloc = AuthBloc(repo: _AuthFalso(servidorBorraToken: true))
        ..add(const AuthCheckRequested());

      await expectLater(
          bloc.stream, emitsInOrder([isA<AuthLoading>(), isA<AuthUnauthenticated>()]));
    });
  });

  group('editar una finca', () {
    test('no la reactiva ni recorta su ubicación', () async {
      final enviado = await _guardar((_) {});

      expect(enviado['nombre'], 'Dehesa');
      expect(enviado['extension'], '250.5');
      expect(enviado['capacidad'], '8');
      expect(enviado.keys, isNot(contains('estado')));
      expect(enviado.keys, isNot(contains('ubicacion')));
    });

    test('conserva su punto en el mapa y lo envía si se mueve', () async {
      expect((await _guardar((_) {})).keys, isNot(contains('latitud')));

      final enviado =
          await _guardar((bloc) => bloc.add(const PublicarFincaSituar(LatLng(38.5, -6.25))));
      expect(enviado['latitud'], '38.500000');
      expect(enviado['longitud'], '-6.250000');
    });

    test('envía la ubicación si cambia', () async {
      final enviado = await _guardar((bloc) => bloc.add(const PublicarFincaActualizarBasico(
            nombre: 'Dehesa',
            provincia: 'Cáceres',
            localidad: 'Trujillo',
            descripcion: 'Dehesa con encinas y alcornoques',
          )));

      expect(enviado['ubicacion'], 'Trujillo, Cáceres');
    });
  });

  test('la reserva muestra su total, sus notas y la foto de la finca', () {
    final reserva = ReservaModel.fromJson({
      'id': 1,
      'numero_personas': 3,
      'precio_total': '1050.00',
      'metodo_pago': 'tarjeta',
      'estado': 'confirmada',
      'evento': {
        'precio': '350.00',
        'finca': {'id': 2, 'nombre': 'Dehesa', 'ubicacion': 'Badajoz, Extremadura', 'imagenes': ['/storage/a.jpg']},
      },
    });

    expect(reserva.precioTotal, 1050);
    expect(reserva.notas, isNull);
    expect(reserva.ubicacion, 'Badajoz');
    expect(reserva.fincaImageUrl, 'http://10.0.2.2:8000/storage/a.jpg');
  });

  test('formatos en español', () {
    expect(euros(1250), '1.250 €');
    expect(euros(980), '980 €');
    expect(euros(1234567), '1.234.567 €');
    expect(euros(361.5), '361,50 €');
    expect(decimal(400), '400');
    expect(decimal(250.5), '250,5');
    expect(decimal(0.25), '0,25');
    expect(leerDecimal('250,5'), 250.5);
    expect(contar(1, 'persona'), '1 persona');
    expect(contar(3, 'persona'), '3 personas');
    expect(fechaCorta(DateTime(2026, 12, 3)), '3 dic 2026');
  });
}
