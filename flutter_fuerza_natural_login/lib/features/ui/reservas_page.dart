import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/auth_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/reservas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/reservas/mis_reservas_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/quien_viene_sheet.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/app_error_widget.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/calendario_mes.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

class ReservasPage extends StatefulWidget {
  const ReservasPage({super.key});

  @override
  State<ReservasPage> createState() => _ReservasPageState();
}

class _ReservasPageState extends State<ReservasPage> {
  bool _pasadas = false;
  DateTime? _dia;

  Future<void> _recargar() {
    final bloc = context.read<MisReservasBloc>()..add(const MisReservasLoadRequested());
    return bloc.stream.firstWhere((s) => s is! MisReservasLoading);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: BlocBuilder<MisReservasBloc, MisReservasState>(
              builder: (context, state) => switch (state) {
                MisReservasLoaded() => RefreshIndicator(
                    color: Paleta.tinta,
                    onRefresh: _recargar,
                    child: _contenido(state),
                  ),
                MisReservasError(:final mensaje) => AppErrorWidget(
                    mensaje: mensaje,
                    onRetry: () =>
                        context.read<MisReservasBloc>().add(const MisReservasLoadRequested()),
                  ),
                _ => const Cargando(),
              },
            ),
          ),
        ),
      );

  Widget _contenido(MisReservasLoaded state) {
    final todas = [...state.proximas, ...state.pasadas];
    final marcas = <DateTime, Set<TipoReserva?>>{};
    for (final r in todas) {
      if (r.estado == EstadoReserva.cancelada) continue;
      marcas.putIfAbsent(DateUtils.dateOnly(r.fechaInicio), () => {}).add(r.tipoReserva);
    }
    final dia = _dia;
    final mostradas = dia != null
        ? todas.where((r) => DateUtils.isSameDay(r.fechaInicio, dia)).toList()
        : (_pasadas ? state.pasadas : state.proximas);

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(top: 18, bottom: 28),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: margen),
          child: Text('Reservas', style: Textos.pantalla),
        ),
        if (todas.isEmpty)
          const Vacio(texto: 'Aún no has reservado ninguna jornada.\nBusca una finca en Explorar.')
        else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 14, margen, 18),
            child: CalendarioMes(
              marcas: marcas,
              elegido: dia,
              mesInicial: state.proximas.firstOrNull?.fechaInicio,
              sePuede: marcas.containsKey,
              alElegir: (d) => setState(() => _dia = d == _dia ? null : d),
            ),
          ),
          if (dia != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(margen, 0, margen - 12, 0),
              child: Row(
                children: [
                  Expanded(child: Text(mayuscula(fechaLarga(dia)), style: Textos.seccion)),
                  TextButton(
                    onPressed: () => setState(() => _dia = null),
                    child: const Text('Ver todas'),
                  ),
                ],
              ),
            )
          else
            Pestanas<bool>(
              opciones: [
                (false, 'Próximas ${state.proximas.length}'),
                (true, 'Pasadas ${state.pasadas.length}'),
              ],
              elegida: _pasadas,
              alElegir: (v) => setState(() => _pasadas = v),
            ),
          if (mostradas.isEmpty)
            Vacio(texto: _pasadas ? 'Aquí verás las jornadas terminadas.' : 'No tienes jornadas pendientes.')
          else
            for (final r in mostradas) _FilaReserva(key: ValueKey(r.id), reserva: r),
        ],
      ],
    );
  }
}

class _FilaReserva extends StatelessWidget {
  final ReservaModel reserva;
  const _FilaReserva({super.key, required this.reserva});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: margen),
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Paleta.linea))),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: SizedBox(width: 92, height: 92, child: FotoFinca(url: reserva.fincaImageUrl)),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(reserva.fincaNombre, style: Textos.fuerte.copyWith(fontSize: 17)),
                      Text(
                        '${ReservaModel.tipoLabel(reserva.tipoReserva)}, ${fechaLarga(reserva.fechaInicio)}',
                        style: Textos.suave,
                      ),
                      Text(
                        '${contar(reserva.numeroPersonas, 'persona')}, ${euros(reserva.precioTotal)}',
                        style: Textos.suave,
                      ),
                      const SizedBox(height: 6),
                      EstadoReservaTexto(reserva),
                    ],
                  ),
                ),
              ],
            ),
            if (reserva.puestos.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                '${reserva.puestos.length == 1 ? 'Tu puesto' : 'Vuestros puestos'}: ${reserva.puestos.join(', ')}',
                style: Textos.fuerte,
              ),
            ],
            if (_aviso case final texto?) ...[const SizedBox(height: 12), Text(texto)],
            if (reserva.viva && reserva.instruccionesPago.isNotEmpty && reserva.faltaTotal > 0)
              Text('Cómo pagar: ${reserva.instruccionesPago}', style: Textos.suave),
            if (reserva.viva && reserva.contactoTelefono.isNotEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  style: TextButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: () => llamar(context, reserva.contactoTelefono),
                  icon: const Icon(Iconos.telefono, size: 19),
                  label: Text('Llamar a ${reserva.contactoNombre}'),
                ),
              ),
            if (reserva.viva) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  OutlinedButton(
                    onPressed: () => _quienViene(context),
                    child: Text('Quién viene (${reserva.asistentesCompletos} de ${reserva.numeroPersonas})'),
                  ),
                  BotonRojo(texto: 'Cancelar', onTap: () => _cancelar(context)),
                ],
              ),
            ],
            if (reserva.estado == EstadoReserva.completada) ...[
              const SizedBox(height: 12),
              if (reserva.tieneValoracion)
                const Text('Ya has dejado tu reseña.', style: Textos.suave)
              else
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton(onPressed: () => _valorar(context), child: const Text('Dejar reseña')),
                ),
            ],
          ],
        ),
      );

  /// Lo que hay que saber ahora mismo de esta reserva.
  String? get _aviso {
    if (reserva.estado == EstadoReserva.cancelada) {
      return reserva.canceladaPorFinca ? 'La canceló la finca.' : 'La cancelaste tú.';
    }
    if (!reserva.viva) return null;
    if (reserva.estado == EstadoReserva.pendiente) return 'La finca aún no ha contestado. Te avisaremos por correo.';
    if (reserva.faltaSenal > 0) return 'Falta la señal: ${euros(reserva.faltaSenal)}.';
    if (reserva.faltaTotal > 0) return 'Falta por pagar: ${euros(reserva.faltaTotal)}.';
    return 'Todo pagado.';
  }

  Future<void> _quienViene(BuildContext context) async {
    final bloc = context.read<MisReservasBloc>();
    final guardado = await abrirHoja<bool>(context, QuienVieneSheet(reserva: reserva)) ?? false;
    if (!guardado) return;
    bloc.add(const MisReservasLoadRequested());
    if (context.mounted) avisar(context, 'Datos guardados.');
  }

  Future<void> _cancelar(BuildContext context) async {
    final bloc = context.read<MisReservasBloc>();
    final texto = switch (reserva) {
      ReservaModel(pagado: 0) => 'La finca recibirá el aviso y tu plaza quedará libre.',
      ReservaModel(enPlazo: true, :final pagado) =>
        'Estás en plazo: la finca tiene que devolverte los ${euros(pagado)} que has pagado.',
      ReservaModel(:final senal) when senal > 0 =>
        'El plazo ha pasado: la finca puede quedarse con la señal de ${euros(senal)}.',
      _ => 'El plazo para cancelar sin coste ha pasado. Habla con la finca sobre lo que has pagado.',
    };
    final seguro = await confirmar(context,
        titulo: '¿Cancelar esta reserva?', texto: texto, accion: 'Cancelar reserva');
    if (!seguro) return;
    try {
      await ReservasRepository().cancelar(reserva.id);
      if (context.mounted) avisar(context, 'Reserva cancelada.');
    } catch (e) {
      if (context.mounted) avisar(context, e.toString(), error: true);
    }
    bloc.add(const MisReservasLoadRequested());
  }

  void _valorar(BuildContext context) {
    final bloc = context.read<MisReservasBloc>();
    abrirHoja<void>(
      context,
      _DejarResenaSheet(
        reservaId: reserva.id,
        fincaNombre: reserva.fincaNombre,
        onGuardado: () => bloc.add(const MisReservasLoadRequested()),
      ),
    );
  }
}

class _DejarResenaSheet extends StatefulWidget {
  final String reservaId;
  final String fincaNombre;
  final VoidCallback onGuardado;

  const _DejarResenaSheet({
    required this.reservaId,
    required this.fincaNombre,
    required this.onGuardado,
  });

  @override
  State<_DejarResenaSheet> createState() => _DejarResenaSheetState();
}

class _DejarResenaSheetState extends State<_DejarResenaSheet> {
  final _auth = AuthRepository();
  final _comentarioCtrl = TextEditingController();
  int _puntuacion = 0;
  bool _cargando = false;
  String? _error;

  @override
  void dispose() {
    _comentarioCtrl.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    if (_puntuacion == 0) {
      setState(() => _error = 'Selecciona una puntuación');
      return;
    }
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      await _auth.crearValoracion(
        idReserva: widget.reservaId,
        puntuacion: _puntuacion,
        comentario: _comentarioCtrl.text.trim().isEmpty
            ? null
            : _comentarioCtrl.text.trim(),
      );
      if (mounted) {
        Navigator.pop(context);
        widget.onGuardado();
        avisar(context, 'Reseña enviada. ¡Gracias!');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _cargando = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HojaInferior(
      titulo: '¿Qué tal la jornada?',
      subtitulo: widget.fincaNombre,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            for (var i = 1; i <= 5; i++)
              IconButton(
                tooltip: contar(i, 'estrella'),
                onPressed: () => setState(() => _puntuacion = i),
                icon: Icon(
                  i <= _puntuacion ? Iconos.estrellaLlena : Iconos.estrella,
                  size: 34,
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _comentarioCtrl,
          minLines: 3,
          maxLines: 6,
          maxLength: 1000,
          decoration: const InputDecoration(
            labelText: 'Comentario (opcional)',
            alignLabelWithHint: true,
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: Textos.error),
        ],
        const SizedBox(height: 16),
        BotonEnviar(texto: 'Enviar reseña', cargando: _cargando, onTap: _enviar),
      ],
    );
  }
}
