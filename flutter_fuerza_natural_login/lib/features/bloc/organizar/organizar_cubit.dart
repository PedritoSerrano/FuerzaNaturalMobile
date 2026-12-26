import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_propia.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/organizar_repository.dart';

class OrganizarState {
  final bool listo;
  final String? error;

  /// De hoy en adelante, por fecha y sin las canceladas.
  final List<JornadaPropia> jornadas;

  /// Las que esperan respuesta, la jornada más cercana primero.
  final List<ReservaModel> pendientes;

  /// Confirmadas de hoy en adelante y, después, el resto de la más reciente a la más antigua.
  final List<ReservaModel> resto;

  const OrganizarState({
    this.listo = false,
    this.error,
    this.jornadas = const [],
    this.pendientes = const [],
    this.resto = const [],
  });

  factory OrganizarState.con(List<JornadaPropia> jornadas, List<ReservaModel> reservas) {
    int porFecha(ReservaModel a, ReservaModel b) => a.fechaInicio.compareTo(b.fechaInicio);
    bool pendiente(ReservaModel r) => r.estado == EstadoReserva.pendiente && r.viva;
    bool proxima(ReservaModel r) => r.estado == EstadoReserva.confirmada && r.viva;
    return OrganizarState(
      listo: true,
      jornadas: jornadas.where((j) => !j.cancelada && !j.pasada).toList()
        ..sort((a, b) => a.fecha.compareTo(b.fecha)),
      pendientes: reservas.where(pendiente).toList()..sort(porFecha),
      resto: [
        ...reservas.where(proxima).toList()..sort(porFecha),
        ...reservas.where((r) => !pendiente(r) && !proxima(r)).toList()..sort((a, b) => porFecha(b, a)),
      ],
    );
  }
}

class OrganizarCubit extends Cubit<OrganizarState> {
  final OrganizarRepository repo;

  OrganizarCubit({OrganizarRepository? repo})
      : repo = repo ?? OrganizarRepository(),
        super(const OrganizarState());

  Future<void> cargar() async {
    try {
      final (jornadas, reservas) = await (repo.jornadas(), repo.reservas()).wait;
      if (!isClosed) emit(OrganizarState.con(jornadas, reservas));
    } on ParallelWaitError catch (e) {
      final fallos = e.errors as (AsyncError?, AsyncError?);
      if (!isClosed) emit(OrganizarState(error: '${(fallos.$1 ?? fallos.$2)!.error}'));
    }
  }

  /// Hace el cambio y vuelve a pedirlo todo: aceptar una reserva también mueve las plazas de su jornada.
  Future<void> hacer(Future<void> Function(OrganizarRepository repo) cambio) async {
    await cambio(repo);
    await cargar();
  }
}
