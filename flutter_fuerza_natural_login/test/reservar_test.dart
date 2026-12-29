import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/reservas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/explorar/explorar_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/reservas/mis_reservas_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/detalle_finca_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/hoja_reserva.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

class _FincasFalso extends FincasRepository {
  final Map<String, dynamic> organizador;
  _FincasFalso(this.organizador);

  @override
  Future<FincaModel> getFinca(String id) async =>
      FincaModel.fromJson({'id': id, 'nombre': 'El Robledal', 'organizador': organizador});
}

class _ReservasFalso extends ReservasRepository {
  Map<String, Object?> enviado = {};

  @override
  Future<ReservaModel> crearReserva({
    required String fincaId,
    required DateTime fecha,
    required String tipoReserva,
    required int numeroPersonas,
    String? notas,
  }) async {
    enviado = {'finca': fincaId, 'fecha': fecha, 'tipo': tipoReserva, 'personas': numeroPersonas};
    return ReservaModel.fromJson({'id': 1});
  }
}

final _finca = FincaModel.fromJson({
  'id': 7,
  'nombre': 'Finca El Robledal',
  'ubicacion': 'Córdoba, Andalucía',
  'extension': 251,
  'capacidad': 8,
  'precio_base': '350.00',
  'especies': ['Ciervo', 'Jabalí'],
  'latitud': 38.01,
  'longitud': -4.9,
  'tipos_proximos': 'visita,monteria',
});

void main() {
  test('la finca trae su punto y los tipos que tiene programados', () {
    expect(_finca.punto!.latitude, 38.01);
    expect(_finca.tiposProximos, {TipoReserva.visita, TipoReserva.monteria});
    expect(FincaModel.fromJson({'id': 1, 'latitud': null, 'longitud': null}).punto, isNull);
  });

  test('los filtros no distinguen tildes ni mayúsculas y se combinan', () {
    bool cumple(Filtros f) => f.cumple(_finca);
    expect(cumple(const Filtros(texto: 'CORDOBA')), isTrue);
    expect(cumple(const Filtros(texto: 'jabali')), isTrue);
    expect(cumple(const Filtros(texto: 'perdiz')), isFalse);
    expect(cumple(const Filtros(tipo: TipoReserva.rececho)), isFalse);
    expect(cumple(const Filtros(tipo: TipoReserva.visita, maxPrecio: 350, minSuperficie: 251)), isTrue);
    expect(cumple(const Filtros(tipo: TipoReserva.visita, maxPrecio: 349)), isFalse);
  });

  test('las canceladas cuentan como pasadas y cada lista va en su orden', () {
    ReservaModel r(int id, String estado, String fecha) => ReservaModel.fromJson({
          'id': id, 'estado': estado, 'evento': {'fecha_inicio': fecha},
        });
    final estado = MisReservasLoaded([
      r(1, 'confirmada', '2027-03-01'), r(2, 'completada', '2026-01-01'),
      r(3, 'pendiente', '2027-02-01'), r(4, 'cancelada', '2026-05-01'),
    ]);
    expect(estado.proximas.map((r) => r.id), ['3', '1']);
    expect(estado.pasadas.map((r) => r.id), ['4', '2']);
  });

  test('enumerar', () {
    expect(enumerar(['Ciervo']), 'Ciervo');
    expect(enumerar(['Ciervo', 'Jabalí', 'Corzo']), 'Ciervo, jabalí y corzo');
    expect(enumerar(['Corzo', 'Íbice']), 'Corzo e íbice');
    expect(fechaLarga(DateTime(2027, 1, 1)), 'viernes 1 de enero');
  });

  testWidgets('el botón de WhatsApp solo sale si el organizador ha puesto su número', (tester) async {
    for (final (numero, botones) in [('34600111213', 1), (null, 0)]) {
      await tester.pumpWidget(MaterialApp(
        theme: temaDiaDeMonte(),
        home: Scaffold(
          body: ContactoOrganizador(
            key: UniqueKey(),
            fincaId: '7',
            repo: _FincasFalso({'nombre': 'Los Quejigos', 'whatsapp': numero}),
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Los Quejigos'), findsOneWidget);
      expect(find.text('Preguntar por WhatsApp'), findsNWidgets(botones));
    }
  });

  testWidgets('al elegir un día con jornada se usan su tipo, su precio y sus plazas', (tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    final hoy = DateUtils.dateOnly(DateTime.now());
    final fecha = DateTime(hoy.year, hoy.month + 1, 15);
    final repo = _ReservasFalso();
    final jornada = JornadaModel(
        tipo: TipoReserva.monteria, fecha: fecha, precio: 420, plazasMax: 12, plazasLibres: 2);

    await tester.pumpWidget(MaterialApp(
      theme: temaDiaDeMonte(),
      locale: const Locale('es'),
      supportedLocales: const [Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(
        body: HojaReserva(finca: _finca, jornadas: Future.value([jornada]), repo: repo),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('15'));
    await tester.pumpAndSettle();
    expect(find.text('Quedan 2 plazas, 420 €'), findsOneWidget);
    expect(find.text('Reservar por 420 €'), findsOneWidget);

    // Solo quedan dos plazas: la tercera pulsación no hace nada.
    for (var i = 0; i < 2; i++) {
      await tester.tap(find.byTooltip('Añadir una persona'));
      await tester.pumpAndSettle();
    }
    expect(find.text('Reservar por 840 €'), findsOneWidget);

    // Otro tipo ese mismo día no está programado: vale el precio de la finca.
    await tester.tap(find.text('Rececho'));
    await tester.pumpAndSettle();
    expect(find.text('Reservar por 700 €'), findsOneWidget);

    await tester.tap(find.text('Reservar por 700 €'));
    await tester.pumpAndSettle();
    expect(repo.enviado, {'finca': '7', 'fecha': fecha, 'tipo': 'rececho', 'personas': 2});
  });

  testWidgets('la hoja de reserva cabe en un móvil estrecho con la letra al doble', (tester) async {
    tester.view
      ..physicalSize = const Size(320, 700)
      ..devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final manana = DateUtils.dateOnly(DateTime.now()).add(const Duration(days: 1));
    final jornada = JornadaModel(
        tipo: TipoReserva.monteria, fecha: manana, precio: 1420, plazasMax: 12, plazasLibres: 12);

    await tester.pumpWidget(MaterialApp(
      theme: temaDiaDeMonte(),
      home: Scaffold(
        body: HojaReserva(finca: _finca, jornadas: Future.value([jornada]), inicial: jornada),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Personas'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
