import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/asistente_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/ficha_jornada.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_propia.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/organizar_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/reservas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/organizar/organizar_cubit.dart';
import 'package:flutter_fuerza_natural_login/features/ui/asistentes_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/hoja_reserva.dart';
import 'package:flutter_fuerza_natural_login/features/ui/organizar_hojas.dart';
import 'package:flutter_fuerza_natural_login/features/ui/organizar_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/quien_viene_sheet.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

final _enUnMes = hoy().add(const Duration(days: 30));

Map<String, dynamic> _reservaJson(int id, String estado, {Map<String, dynamic> extra = const {}}) => {
      'id': id,
      'estado': estado,
      'numero_personas': 2,
      'precio_total': '840.00',
      'senal': '252.00',
      'pagado': '0.00',
      'tipo_reserva': 'monteria',
      'evento': {
        'fecha_inicio': '${diaIso(_enUnMes)}T00:00:00.000000Z',
        'finca': {'id': 1, 'nombre': 'La Encina', 'ubicacion': 'Sevilla, Andalucía'},
      },
      ...extra,
    };

Map<String, dynamic> _jornadaJson({List<Map<String, dynamic>> reservas = const []}) => {
      'id': 4,
      'id_finca': 1,
      'tipo': 'monteria',
      'fecha_inicio': '${diaIso(_enUnMes)}T00:00:00.000000Z',
      'precio': '420.00',
      'plazas_max': 10,
      'estado': 'activo',
      'finca': {'nombre': 'La Encina'},
      'reservas': reservas,
    };

final _lista = {
  'evento': {'tipo': 'monteria', 'fecha_inicio': '${diaIso(_enUnMes)}T00:00:00.000000Z'},
  'reservas': [
    {
      'cliente': 'Pepa', 'telefono': '600', 'personas': 2, 'precio_total': '840.00', 'pagado': '252.00',
      'asistentes': [{'nombre': 'Pepa Ruiz', 'documento': '1X', 'licencia': 'A', 'seguro': 'B'}],
      'puestos': ['Traviesa 1', 'Cierre 3'],
    },
  ],
};

class _FincasFalso extends FincasRepository {
  @override
  Future<List<FincaModel>> getMisFincas() async => [
        FincaModel.fromJson({'id': 1, 'nombre': 'La Encina', 'estado': 'activa', 'especies': ['Ciervo', 'Gamo', 'Jabalí']}),
      ];
}

class _RepoFalso extends OrganizarRepository {
  final cambios = <String>[];
  FichaJornada? ficha;

  @override
  Future<void> guardarJornada({
    String? id,
    required String fincaId,
    required TipoReserva tipo,
    required DateTime fecha,
    required double precio,
    required int plazas,
    required FichaJornada ficha,
  }) async =>
      this.ficha = ficha;
  String estado = 'pendiente';

  @override
  Future<List<JornadaPropia>> jornadas() async => [
        JornadaPropia.fromJson(_jornadaJson(reservas: [
          {'estado': estado, 'numero_personas': 2},
          {'estado': 'cancelada', 'numero_personas': 5},
        ])),
      ];

  @override
  Future<List<ReservaModel>> reservas() async => [
        ReservaModel.fromJson(_reservaJson(9, estado, extra: {
          'usuario': {'name': 'Pepa', 'apellidos': 'Ruiz', 'telefono': '600 111', 'email': 'p@e.es'},
        })),
      ];

  @override
  Future<void> cambiarReserva(String id, {String? estado, double? pagado}) async {
    cambios.add('$id $estado $pagado');
    if (estado != null) this.estado = estado;
  }

  @override
  Future<ListaAsistentes> asistentes(String id) async => ListaAsistentes.fromJson(_lista);
}

class _ReservasFalso extends ReservasRepository {
  List<Asistente>? enviados;

  @override
  Future<void> guardarAsistentes(String id, List<Asistente> asistentes) async => enviados = asistentes;
}

Future<void> _montar(WidgetTester tester, Widget pantalla, {double letra = 1}) async {
  tester.view
    ..physicalSize = Size(letra > 1 ? 320 : 400, 1600)
    ..devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = letra;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  await tester.pumpWidget(MaterialApp(
    theme: temaFuerzaNatural(),
    locale: const Locale('es'),
    supportedLocales: const [Locale('es')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: pantalla,
  ));
  await tester.pumpAndSettle();
}

void main() {
  test('la reserva lee pagos, plazo, contacto y asistentes', () {
    final r = ReservaModel.fromJson(_reservaJson(1, 'confirmada', extra: {
      'pagado': '100.00',
      'cancelable_hasta': diaIso(hoy()),
      'contacto': {'nombre': 'Los Quejigos', 'telefono': '622'},
      'asistentes': [
        {'nombre': 'Ana', 'documento': '1X', 'licencia': 'A', 'seguro': null},
      ],
      'puestos': ['7'],
    }));
    expect((r.faltaSenal, r.faltaTotal), (152, 740));
    expect((r.viva, r.enPlazo), (true, true));
    expect(r.asistentesCompletos, 0, reason: 'falta el seguro');
    expect(r.asistentes.first.completo(caza: false), isTrue);
    expect(r.contactoNombre, 'Los Quejigos');
    expect(r.puestos, ['7']);
  });

  test('una reserva apuntada a mano no tiene cuenta, pero sí nombre', () {
    final r = ReservaModel.fromJson(
        _reservaJson(1, 'confirmada', extra: {'usuario': null, 'nombre_cliente': 'Peña Los Jaras'}));
    expect(r.clienteNombre, 'Peña Los Jaras');
  });

  test('las canceladas no ocupan plaza', () {
    final j = JornadaPropia.fromJson(_jornadaJson(reservas: [
      {'estado': 'confirmada', 'numero_personas': 3},
      {'estado': 'cancelada', 'numero_personas': 4},
    ]));
    expect((j.ocupadas, j.libres), (3, 7));
  });

  test('la lista del día tiene una fila por persona, con su puesto y lo que debe la reserva', () {
    final lista = ListaAsistentes.fromJson(_lista);
    expect(lista.filas.map((f) => f.puesto), ['Traviesa 1', 'Cierre 3']);
    expect(lista.filas.map((f) => f.debe), [588, null]);
    expect((lista.completas, lista.sorteada), (1, true));
  });

  testWidgets('aceptar una reserva la saca de las que esperan', (tester) async {
    final repo = _RepoFalso();
    await _montar(
      tester,
      BlocProvider(create: (_) => OrganizarCubit(repo: repo)..cargar(), child: const OrganizarPage()),
    );
    expect(find.text('Por responder 1'), findsOneWidget);

    await tester.tap(find.text('Aceptar'));
    await tester.pumpAndSettle();
    expect(repo.cambios, ['9 confirmada null']);
    expect(find.text('Por responder 0'), findsOneWidget);

    await tester.ensureVisible(find.text('Reservas'));
    await tester.tap(find.text('Reservas'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pepa Ruiz'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Señal recibida'));
    await tester.pumpAndSettle();
    expect(repo.cambios.last, '9 null 252.0');
  });

  testWidgets('rechazar pide confirmación', (tester) async {
    final repo = _RepoFalso();
    await _montar(
      tester,
      BlocProvider(create: (_) => OrganizarCubit(repo: repo)..cargar(), child: const OrganizarPage()),
    );
    await tester.tap(find.text('Rechazar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();
    expect(repo.cambios, isEmpty);
  });

  testWidgets('quién viene: se guarda a medias, pero cada persona necesita nombre', (tester) async {
    final repo = _ReservasFalso();
    await _montar(
      tester,
      Scaffold(body: QuienVieneSheet(reserva: ReservaModel.fromJson(_reservaJson(1, 'pendiente')), repo: repo)),
    );
    await tester.enterText(find.widgetWithText(TextFormField, 'DNI o pasaporte').first, '1X');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repo.enviados, isNull);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nombre y apellidos').first, 'Pepa');
    await tester.tap(find.text('Guardar'));
    await tester.pumpAndSettle();
    expect(repo.enviados!.map((a) => a.nombre), ['Pepa']);
  });

  testWidgets('si la finca no admite peticiones, solo se ofrecen sus jornadas', (tester) async {
    final finca = FincaModel.fromJson(
        {'id': 1, 'nombre': 'F', 'precio_base': 100, 'admite_peticiones': false, 'senal_porcentaje': 30});
    final jornada = JornadaModel(
        tipo: TipoReserva.monteria, fecha: _enUnMes, precio: 200, plazasMax: 5, plazasLibres: 5,
        ficha: const FichaJornada(cupo: '2 venados', garantia: 'Un venado tirado'));
    await _montar(
        tester, Scaffold(body: HojaReserva(finca: finca, jornadas: Future.value([jornada]), inicial: jornada)));
    expect(find.text('Rececho'), findsNothing);
    expect(find.text('2 venados'), findsOneWidget);
    expect(find.text('Garantía'), findsOneWidget);
    expect(find.textContaining('una señal de 60 €'), findsOneWidget);
  });

  test('la ficha lee lo que manda la API y envía nulo lo que se vacía', () {
    final publica = FichaJornada.fromJson({'especies': ['Ciervo', 'Gamo'], 'cupo': '1 venado', 'terreno': 'cercado', 'garantia': null, 'detalles': null});
    expect(publica.datos, [('Cupo', '1 venado'), ('Especies', 'Ciervo y gamo'), ('Terreno', 'Finca cercada')]);

    final propia = FichaJornada.fromJson({'titulo': 'Montería', 'descripcion': 'Montería', 'especies': null});
    expect(propia.datos, isEmpty);
    expect(propia.toJson().values.toSet(), {null});
  });

  testWidgets('al editar se conserva la ficha y se guarda lo que cambia', (tester) async {
    final repo = _RepoFalso();
    final jornada = JornadaPropia.fromJson(_jornadaJson()..addAll({'cupo': '1 venado', 'terreno': 'cercado', 'especies': ['Ciervo']}));
    await _montar(
      tester,
      BlocProvider(
        create: (_) => OrganizarCubit(repo: repo)..cargar(),
        child: Scaffold(body: JornadaSheet(jornada: jornada, fincas: _FincasFalso())),
      ),
      letra: 2,
    );
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Jabalí'));
    await tester.tap(find.text('Jabalí'));
    await tester.enterText(find.widgetWithText(TextFormField, 'Cupo por cazador'), '2 venados');
    await tester.ensureVisible(find.text('Guardar cambios'));
    await tester.tap(find.text('Guardar cambios'));
    await tester.pump();

    expect(repo.ficha!.especies, ['Ciervo', 'Jabalí']);
    expect(repo.ficha!.cupo, '2 venados');
    expect(repo.ficha!.terreno, 'cercado');
  });

  testWidgets('organizar y asistentes caben con la letra al doble', (tester) async {
    final repo = _RepoFalso();
    await _montar(
      tester,
      BlocProvider(create: (_) => OrganizarCubit(repo: repo)..cargar(), child: const OrganizarPage()),
      letra: 2,
    );
    expect(tester.takeException(), isNull);
    await _montar(tester, AsistentesPage(jornada: (await repo.jornadas()).first, repo: repo), letra: 2);
    expect(find.text('Puesto Traviesa 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
