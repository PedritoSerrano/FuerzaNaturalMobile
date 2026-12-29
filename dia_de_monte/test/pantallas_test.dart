import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/ficha_jornada.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/models/jornada_propia.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/fincas_repository.dart';
import 'package:dia_de_monte/core/services/organizar_repository.dart';
import 'package:dia_de_monte/core/services/reservas_repository.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/features/bloc/explorar/explorar_bloc.dart';
import 'package:dia_de_monte/features/bloc/navigation/navigation_bloc.dart';
import 'package:dia_de_monte/features/bloc/organizar/organizar_cubit.dart';
import 'package:dia_de_monte/features/bloc/reservas/mis_reservas_bloc.dart';
import 'package:dia_de_monte/features/ui/detalle_finca_page.dart';
import 'package:dia_de_monte/features/ui/explorar_page.dart';
import 'package:dia_de_monte/features/ui/organizar_page.dart';
import 'package:dia_de_monte/features/ui/reservas_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

final _enNueve = hoy().add(const Duration(days: 9, hours: 12));
DateTime _dia(int dias) => DateTime(hoy().year, hoy().month, hoy().day + dias);

FincaModel _finca(int id, String nombre, {List<String> especies = const ['Ciervo'], bool peticiones = true}) =>
    FincaModel.fromJson({
      'id': id, 'nombre': nombre, 'ubicacion': 'Jaén, Andalucía', 'extension': 680, 'precio_base': '500.00',
      'especies': especies, 'admite_peticiones': peticiones, 'descripcion': 'Sierra.',
    });

JornadaModel _jornada(int finca, int dias, int libres,
        {double precio = 780, TipoReserva tipo = TipoReserva.rececho, List<String> especies = const ['Ciervo']}) =>
    JornadaModel(
        fincaId: '$finca', tipo: tipo, fecha: _dia(dias), precio: precio, plazasMax: 4, plazasLibres: libres,
        ficha: FichaJornada(especies: especies, incluye: 'Guía y una noche de alojamiento'));

class _FincasFalso extends FincasRepository {
  final List<FincaModel> fincas;
  final List<JornadaModel> dias;
  _FincasFalso(this.fincas, this.dias);

  @override
  Future<List<FincaModel>> getFincas({String? search, String? provincia}) async => fincas;
  @override
  Future<List<JornadaModel>> getTodasLasJornadas() async => dias;
  @override
  Future<List<JornadaModel>> getJornadas(String id) async => dias.where((j) => j.fincaId == id).toList();
  @override
  Future<List<Map<String, dynamic>>> getResenas(String id) async => const [];
  @override
  Future<FincaModel> getFinca(String id) async => fincas.firstWhere((f) => f.id == id);
}

class _ReservasFalso extends ReservasRepository {
  final List<Map<String, dynamic>> datos;
  final canceladas = <String>[];
  _ReservasFalso(this.datos);

  @override
  Future<List<ReservaModel>> getMisReservas() async => [for (final d in datos) ReservaModel.fromJson(d)];
  @override
  Future<void> cancelar(String id) async => canceladas.add(id);
}

class _OrganizarFalso extends OrganizarRepository {
  final int plazas;
  _OrganizarFalso(this.plazas);

  @override
  Future<List<JornadaPropia>> jornadas() async => [
        JornadaPropia.fromJson({
          'id': 4, 'id_finca': 1, 'tipo': 'monteria', 'fecha_inicio': diaIso(_dia(9)), 'precio': '420.00',
          'plazas_max': plazas, 'estado': 'activo', 'finca': {'nombre': 'Cortijo La Encina'},
          'reservas': [
            {'estado': 'confirmada', 'numero_personas': 6},
            {'estado': 'pendiente', 'numero_personas': 2},
            {'estado': 'pendiente', 'numero_personas': 1},
          ],
        }),
      ];
  @override
  Future<List<ReservaModel>> reservas() async => [
        ReservaModel.fromJson(_reserva(9, 'pendiente', 9, personas: 2)..['id_evento'] = 4),
      ];
}

Map<String, dynamic> _reserva(int id, String estado, int dias, {int personas = 1, String finca = 'Sierra Morena'}) => {
      'id': id, 'estado': estado, 'numero_personas': personas, 'precio_total': '780.00', 'senal': '234.00',
      'pagado': '0.00', 'tipo_reserva': 'rececho', 'nombre_cliente': 'Diego Fernández',
      if (estado == 'confirmada') ...{
        'instrucciones_pago': 'Bizum al 600 000 000',
        'contacto': {'nombre': 'Recechos', 'telefono': '667'},
      },
      'evento': {
        'id': id, 'fecha_inicio': '${diaIso(_dia(dias))}T00:00:00.000000Z',
        'finca': {'id': 1, 'nombre': finca, 'ubicacion': 'Jaén, Andalucía'},
      },
    };

Future<void> _montar(WidgetTester tester, Widget pantalla, {double letra = 1}) async {
  tester.view
    ..physicalSize = Size(letra > 1 ? 320 : 390, 3000)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(BlocProvider(
    key: UniqueKey(),
    create: (_) => NavigationBloc(),
    child: MaterialApp(
      theme: temaDiaDeMonte(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: pantalla,
    ),
  ));
  await tester.pumpAndSettle();
}

Widget _reservas(_ReservasFalso repo) => BlocProvider(
      create: (_) => MisReservasBloc(repo: repo)..add(const MisReservasLoadRequested()),
      child: ReservasPage(repo: repo),
    );

Widget _explorar(FincasRepository repo) => BlocProvider(
      create: (_) => ExplorarBloc(repo: repo)..add(const ExplorarLoadRequested()),
      child: const ExplorarPage(),
    );

void main() {
  test('los días que faltan', () {
    expect(cuantoFalta(hoy()), 'Hoy');
    expect(cuantoFalta(_dia(1)), 'Mañana');
    expect(cuantoFalta(_enNueve), 'En 9 días');
  });

  test('el título de una jornada dice lo que se caza', () {
    String titulo(List<String> e, [TipoReserva tipo = TipoReserva.monteria]) =>
        _jornada(1, 1, 1, especies: e, tipo: tipo).titulo;
    expect(titulo(['Ciervo']), 'Montería de ciervo');
    expect(titulo(['Ciervo', 'Jabalí']), 'Montería de ciervo y jabalí');
    expect(titulo(['Perdiz', 'Conejo', 'Liebre']), 'Montería de caza menor');
    expect(titulo(['Ciervo', 'Gamo', 'Jabalí']), 'Montería de caza mayor');
    expect(titulo(['Ciervo', 'Gamo', 'Perdiz']), 'Montería');
    expect(titulo([]), 'Montería');
    expect(titulo(['Ciervo'], TipoReserva.visita), 'Visita a la finca');
  });

  test('explorar: días con plaza por fecha y aparte las fincas sin día', () {
    final estado = ExplorarLoaded(
      todas: [_finca(1, 'Una'), _finca(2, 'Llena'), _finca(3, 'Dos')],
      jornadas: [_jornada(3, 20, 2), _jornada(1, 5, 1), _jornada(2, 6, 0), _jornada(99, 7, 3)],
    );
    expect(estado.abiertas.map((a) => a.$2.nombre), ['Una', 'Dos']);
    expect(estado.sinDia.map((f) => f.nombre), ['Llena']);
    expect(estado.mostradas.length, 3);

    // El filtro mira el precio y las especies del día, no los de la finca.
    ExplorarLoaded con(Filtros f) => ExplorarLoaded(
        todas: [_finca(1, 'Una', especies: ['Ciervo', 'Corzo'])], jornadas: [_jornada(1, 5, 1)], filtros: f);
    expect(con(const Filtros(maxPrecio: 600)).abiertas, isEmpty);
    expect(con(const Filtros(texto: 'corzo')).abiertas, isEmpty);
    expect(con(const Filtros(texto: 'corzo')).sinDia, hasLength(1));
    expect(con(const Filtros(texto: 'JAEN', tipo: TipoReserva.rececho)).abiertas, hasLength(1));
  });

  testWidgets('desde un día de Explorar se llega a la finca con ese día elegido', (tester) async {
    final repo = _FincasFalso([_finca(1, 'Sierra Morena'), _finca(2, 'Sin fechas')], [_jornada(1, 9, 1)]);
    await _montar(tester, _explorar(repo));
    expect(find.text('Rececho de ciervo'), findsOneWidget);
    expect(find.text('Más fincas'), findsOneWidget);
    expect(find.text('Sin fechas'), findsOneWidget);
    await tester.tap(find.text('Rececho de ciervo'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final ficha = tester.widget<DetalleFincaPage>(find.byType(DetalleFincaPage));
    expect((ficha.finca.id, ficha.inicial!.fecha), ('1', _dia(9)));
  });

  testWidgets('la ficha deja elegir otro día y lo lleva a la reserva sin calendario', (tester) async {
    final finca = _finca(1, 'Sierra Morena');
    final repo = _FincasFalso([finca], [_jornada(1, 3, 0), _jornada(1, 9, 1), _jornada(1, 20, 2, precio: 900)]);
    await _montar(tester, DetalleFincaPage(finca: finca, repo: repo));
    expect(find.text('Completa'), findsOneWidget);
    expect(find.text(mayuscula(fechaLarga(_dia(9)))), findsOneWidget);

    await tester.tap(find.text('Quedan 2 plazas'));
    await tester.pumpAndSettle();
    expect(find.text(mayuscula(fechaLarga(_dia(20)))), findsOneWidget);
    await tester.tap(find.text('Pedir reserva'));
    await tester.pumpAndSettle();
    expect(find.text('Rececho, ${fechaLarga(_dia(20))}'), findsOneWidget);
    expect(find.text('Reservar por 900 €'), findsOneWidget);
    expect(find.byTooltip('Mes siguiente'), findsNothing);
    await tester.tap(find.text('Cambiar el día'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mes siguiente'), findsOneWidget);
  });

  testWidgets('sin jornadas con plaza se propone un día, si la finca quiere', (tester) async {
    for (final (admite, boton) in [(true, 'Proponer un día'), (false, 'Sin plazas')]) {
      final finca = _finca(1, 'Sierra Morena', peticiones: admite);
      await _montar(tester, DetalleFincaPage(finca: finca, repo: _FincasFalso([finca], [])));
      final b = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, boton));
      expect(b.enabled, admite);
    }
  });

  testWidgets('reservas abre con la siguiente y lo que le falta', (tester) async {
    final repo = _ReservasFalso([
      _reserva(1, 'pendiente', 20, finca: 'La Encina'),
      _reserva(2, 'confirmada', 9),
      _reserva(3, 'completada', -20, finca: 'Los Pinos'),
    ]);
    await _montar(tester, _reservas(repo));
    expect(find.text('En 9 días'), findsOneWidget);
    expect(find.text('Falta la señal: 234 €'), findsOneWidget);
    expect(find.text('Falta decir quién viene'), findsOneWidget);
    expect(find.text('Llamar'), findsOneWidget);
    expect(find.text('Dejar reseña'), findsOneWidget);

    // Las demás se abren en una hoja y desde ahí se pueden cancelar.
    await tester.tap(find.text('Rececho en La Encina'));
    await tester.pumpAndSettle();
    expect(find.text('La finca aún no ha contestado'), findsOneWidget);
    await tester.tap(find.text('Cancelar la reserva').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar reserva'));
    await tester.pumpAndSettle();
    expect(repo.canceladas, ['1']);
  });

  testWidgets('el calendario lleva a la reserva del día', (tester) async {
    final repo = _ReservasFalso([_reserva(2, 'confirmada', 9), _reserva(1, 'pendiente', 9, finca: 'La Encina')]);
    await _montar(tester, _reservas(repo));
    await tester.tap(find.text('Ver calendario'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('${_dia(9).day}').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Rececho en La Encina').last);
    await tester.pumpAndSettle();
    expect(find.text('La finca aún no ha contestado'), findsOneWidget);
  });

  testWidgets('sin reservas se invita a buscar', (tester) async {
    await _montar(tester, _reservas(_ReservasFalso([])));
    expect(find.text('Buscar jornada'), findsOneWidget);
  });

  testWidgets('cada petición dice cuántas plazas quedarían', (tester) async {
    await _montar(
      tester,
      BlocProvider(
          create: (_) => OrganizarCubit(repo: _OrganizarFalso(12))..cargar(), child: const OrganizarPage()),
    );
    expect(find.text('Cortijo La Encina, en 9 días'), findsOneWidget);
    expect(find.text('9 de 12 plazas'), findsOneWidget);
    expect(find.text('Si aceptas, quedan 4 plazas de 12. Hay 1 más por responder'), findsOneWidget);
  });

  testWidgets('todo cabe en un móvil estrecho con la letra al doble', (tester) async {
    final fincas = [_finca(1, 'Hacienda Sierra Morena'), _finca(2, 'Sin fechas')];
    final repo = _FincasFalso(fincas, [_jornada(1, 9, 1), _jornada(1, 20, 0)]);
    final reservas = _ReservasFalso([
      _reserva(2, 'confirmada', 9), _reserva(1, 'pendiente', 20), _reserva(3, 'completada', -20),
    ]);
    for (final pantalla in [
      _explorar(repo),
      DetalleFincaPage(finca: fincas.first, repo: repo),
      _reservas(reservas),
      for (final plazas in [12, 60])
        BlocProvider(
            create: (_) => OrganizarCubit(repo: _OrganizarFalso(plazas))..cargar(), child: const OrganizarPage()),
    ]) {
      await _montar(tester, pantalla, letra: 2);
      final fallo = tester.takeException();
      expect(fallo, isNull, reason: fallo is FlutterError ? fallo.toStringDeep() : '');
    }
  });
}
