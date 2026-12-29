import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/auth_repository.dart';
import 'package:dia_de_monte/core/services/reservas_repository.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/bloc/navigation/navigation_bloc.dart';
import 'package:dia_de_monte/features/bloc/reservas/mis_reservas_bloc.dart';
import 'package:dia_de_monte/features/ui/quien_viene_sheet.dart';
import 'package:dia_de_monte/features/ui/widgets/acceso.dart';
import 'package:dia_de_monte/features/ui/widgets/app_error_widget.dart';
import 'package:dia_de_monte/features/ui/widgets/calendario_mes.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';

class ReservasPage extends StatefulWidget {
  final ReservasRepository? repo;
  const ReservasPage({super.key, this.repo});

  @override
  State<ReservasPage> createState() => _ReservasPageState();
}

class _ReservasPageState extends State<ReservasPage> {
  static const _pasadasALaVista = 3;
  bool _todasLasPasadas = false;

  MisReservasBloc get _bloc => context.read<MisReservasBloc>();

  void _pedir() => _bloc.add(const MisReservasLoadRequested());

  Future<void> _recargar() {
    _pedir();
    return _bloc.stream.firstWhere((s) => s is! MisReservasLoading);
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<MisReservasBloc, MisReservasState>(
        builder: (context, state) {
          final siguiente =
              state is MisReservasLoaded ? state.proximas.where((r) => r.viva).firstOrNull : null;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: siguiente == null ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
            child: Scaffold(
              body: switch (state) {
                MisReservasLoaded() => RefreshIndicator(
                    color: Paleta.tinta,
                    onRefresh: _recargar,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.only(bottom: 28),
                      children: siguiente == null ? _sinProxima(state) : _conProxima(state, siguiente),
                    ),
                  ),
                MisReservasError(:final mensaje) =>
                  SafeArea(child: AppErrorWidget(mensaje: mensaje, onRetry: _pedir)),
                _ => const Cargando(),
              },
            ),
          );
        },
      );

  List<Widget> _conProxima(MisReservasLoaded state, ReservaModel r) => [
        Portada(
          foto: r.fincaImageUrl,
          alto: (MediaQuery.sizeOf(context).height * 0.48).clamp(260, 420),
          children: [
            Text(cuantoFalta(r.fechaInicio),
                style: Textos.pantalla.copyWith(fontSize: 52, height: 1, letterSpacing: -2.2, color: Colors.white)),
            const SizedBox(height: 10),
            Text('${ReservaModel.tipoLabel(r.tipoReserva)} en ${r.fincaNombre}',
                style: Textos.seccion.copyWith(color: Colors.white)),
            Text('${mayuscula(fechaLarga(r.fechaInicio))}, ${contar(r.numeroPersonas, 'persona')}. '
                '${r.estado == EstadoReserva.pendiente ? 'Sin confirmar' : 'Confirmada'}'),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: margen),
          child: _QueFalta(reserva: r, alQuienViene: () => _quienViene(r), alCancelar: () => _cancelar(r)),
        ),
        ..._listas(state, state.proximas.where((x) => x != r).toList(), 'Después'),
      ];

  List<Widget> _sinProxima(MisReservasLoaded state) {
    final ninguna = state.proximas.isEmpty && state.pasadas.isEmpty;
    return [
      Padding(
        padding: EdgeInsets.fromLTRB(margen, MediaQuery.paddingOf(context).top + 18, margen, 0),
        child: Text('Reservas', style: Textos.pantalla),
      ),
      Vacio(
        texto: ninguna ? 'Aún no has reservado ninguna jornada.' : 'No tienes ninguna jornada por delante.',
        accion: ElevatedButton(
          onPressed: () => context.read<NavigationBloc>().add(const NavigationTabChanged(0)),
          child: const Text('Buscar jornada'),
        ),
      ),
      ..._listas(state, state.proximas, 'Sin cerrar'),
    ];
  }

  List<Widget> _listas(MisReservasLoaded state, List<ReservaModel> otras, String titulo) {
    final pasadas = _todasLasPasadas ? state.pasadas : state.pasadas.take(_pasadasALaVista).toList();
    final calendario = TextButton(
      style: TextButton.styleFrom(padding: EdgeInsets.zero),
      onPressed: () => _verCalendario(state),
      child: const Text('Ver calendario'),
    );
    return [
      if (otras.isNotEmpty) ...[
        _Titulo(titulo, accion: calendario),
        for (final r in otras) _FilaReserva(reserva: r, alPulsar: () => _verReserva(r)),
      ],
      if (pasadas.isNotEmpty) ...[
        _Titulo('Pasadas', accion: otras.isEmpty ? calendario : null),
        for (final r in pasadas)
          _FilaReserva(
            reserva: r,
            alPulsar: () => _verReserva(r),
            alValorar: r.estado == EstadoReserva.completada && !r.tieneValoracion ? () => _valorar(r) : null,
          ),
        if (pasadas.length < state.pasadas.length)
          Padding(
            padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () => setState(() => _todasLasPasadas = true),
                child: Text('Ver las ${state.pasadas.length} pasadas'),
              ),
            ),
          ),
      ],
    ];
  }

  void _verCalendario(MisReservasLoaded state) => abrirHoja<ReservaModel>(
        context,
        _CalendarioSheet(todas: [...state.proximas, ...state.pasadas], proxima: state.proximas.firstOrNull),
      ).then((r) {
        if (r != null && mounted) _verReserva(r);
      });

  /// Cada acción cierra antes la hoja: después de hacerla, sus datos ya no valen.
  void _verReserva(ReservaModel r) => abrirHoja<VoidCallback>(
        context,
        _ReservaSheet(
          reserva: r,
          alQuienViene: () => _quienViene(r),
          alCancelar: () => _cancelar(r),
          alValorar: () => _valorar(r),
        ),
      ).then((accion) {
        if (mounted) accion?.call();
      });

  Future<void> _quienViene(ReservaModel reserva) async {
    final guardado = await abrirHoja<bool>(context, QuienVieneSheet(reserva: reserva, repo: widget.repo)) ?? false;
    if (!guardado || !mounted) return;
    _pedir();
    avisar(context, 'Datos guardados.');
  }

  Future<void> _cancelar(ReservaModel reserva) async {
    final bloc = _bloc;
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
      await (widget.repo ?? ReservasRepository()).cancelar(reserva.id);
      if (mounted) avisar(context, 'Reserva cancelada.');
    } catch (e) {
      if (mounted) avisar(context, e.toString(), error: true);
    }
    bloc.add(const MisReservasLoadRequested());
  }

  void _valorar(ReservaModel reserva) => abrirHoja<void>(
        context,
        _DejarResenaSheet(reservaId: reserva.id, fincaNombre: reserva.fincaNombre, onGuardado: _pedir),
      );
}

class _Titulo extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const _Titulo(this.texto, {this.accion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 22, margen, 6),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [Text(texto, style: Textos.seccion), ?accion],
        ),
      );
}

class _FilaReserva extends StatelessWidget {
  final ReservaModel reserva;
  final VoidCallback alPulsar;
  final VoidCallback? alValorar;
  const _FilaReserva({required this.reserva, required this.alPulsar, this.alValorar});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alPulsar,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: margen),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Dia(reserva.fechaInicio, debajo: mesCorto(reserva.fechaInicio), letra: 26),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${ReservaModel.tipoLabel(reserva.tipoReserva)} en ${reserva.fincaNombre}',
                        style: Textos.fuerte.copyWith(fontSize: 17)),
                    Text.rich(
                      TextSpan(children: [
                        TextSpan(text: '${contar(reserva.numeroPersonas, 'persona')}. '),
                        _situacion,
                      ]),
                      style: Textos.suave,
                    ),
                    if (alValorar != null)
                      TextButton(
                        style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: alValorar,
                        child: const Text('Dejar reseña'),
                      ),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: 4, left: 8),
                child: Icon(Iconos.siguiente, size: 18, color: Paleta.tinta2),
              ),
            ],
          ),
        ),
      );

  TextSpan get _situacion => switch (reserva.estado) {
        EstadoReserva.pendiente => const TextSpan(text: 'Sin confirmar', style: Textos.urgente),
        EstadoReserva.confirmada when reserva.viva && reserva.faltaSenal > 0 =>
          const TextSpan(text: 'Falta la señal', style: Textos.urgente),
        EstadoReserva.confirmada => const TextSpan(text: 'Confirmada'),
        EstadoReserva.enCurso => const TextSpan(text: 'En curso'),
        EstadoReserva.completada => const TextSpan(text: 'Completada'),
        EstadoReserva.cancelada => TextSpan(text: reserva.canceladaPorFinca ? 'La canceló la finca' : 'La cancelaste'),
      };
}

/// Lo que queda por hacer en una reserva que aún está por delante, y a quién llamar.
class _QueFalta extends StatelessWidget {
  final ReservaModel reserva;
  final VoidCallback alQuienViene;
  final VoidCallback alCancelar;
  const _QueFalta({required this.reserva, required this.alQuienViene, required this.alCancelar});

  @override
  Widget build(BuildContext context) {
    final r = reserva;
    final listos = r.asistentesCompletos;
    final faltan = listos < r.numeroPersonas;
    final llegar = OutlinedButton.icon(
      onPressed: () => comoLlegar(context, r.fincaPunto, '${r.fincaNombre}, ${r.ubicacion}'),
      icon: const Icon(Iconos.lugar, size: 20),
      label: const Text('Cómo llegar'),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (r.puestos.isNotEmpty)
          _Tarea('${r.puestos.length == 1 ? 'Tu puesto' : 'Vuestros puestos'}: ${r.puestos.join(', ')}'),
        if (r.estado == EstadoReserva.pendiente)
          const _Tarea('La finca aún no ha contestado', detalle: 'Te avisaremos por correo.')
        else if (r.faltaTotal > 0)
          _Tarea(
            r.faltaSenal > 0
                ? 'Falta la señal: ${euros(r.faltaSenal)}'
                : 'Falta por pagar: ${euros(r.faltaTotal)}',
            detalle: r.instruccionesPago,
            accion: r.instruccionesPago.isEmpty
                ? null
                : OutlinedButton(onPressed: () => _copiar(context), child: const Text('Copiar')),
          )
        else
          const _Tarea('Todo pagado'),
        _Tarea(
          faltan ? 'Falta decir quién viene' : 'Ya has dicho quién viene',
          detalle: [
            if (r.numeroPersonas > 1) '$listos de ${r.numeroPersonas}',
            if (faltan) r.caza ? 'Nombre, DNI, licencia y seguro' : 'Nombre y DNI',
          ].join('. '),
          accion: faltan
              ? ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    textStyle: Theme.of(context).outlinedButtonTheme.style?.textStyle?.resolve({}),
                  ),
                  onPressed: alQuienViene,
                  child: const Text('Rellenar'),
                )
              : OutlinedButton(onPressed: alQuienViene, child: const Text('Cambiar')),
        ),
        const SizedBox(height: 16),
        if (r.contactoTelefono.isEmpty)
          llegar
        else
          DosBotones(
            OutlinedButton.icon(
              onPressed: () => llamar(context, r.contactoTelefono),
              icon: const Icon(Iconos.telefono, size: 20),
              label: const Text('Llamar'),
            ),
            llegar,
          ),
        const SizedBox(height: 4),
        Align(
          child: TextButton(
            style: TextButton.styleFrom(foregroundColor: Paleta.rojo),
            onPressed: alCancelar,
            child: const Text('Cancelar la reserva'),
          ),
        ),
      ],
    );
  }

  Future<void> _copiar(BuildContext context) async {
    await Clipboard.setData(ClipboardData(text: reserva.instruccionesPago));
    if (context.mounted) avisar(context, 'Copiado.');
  }
}

class _Tarea extends StatelessWidget {
  final String texto;
  final String detalle;
  final Widget? accion;
  const _Tarea(this.texto, {this.detalle = '', this.accion});

  @override
  Widget build(BuildContext context) {
    final letraGrande = MediaQuery.textScalerOf(context).scale(1) > 1.3;
    final textos = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(texto, style: Textos.fuerte.copyWith(fontSize: 17)),
        if (detalle.isNotEmpty) Text(detalle, style: Textos.suave),
      ],
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 15),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Paleta.linea))),
      child: letraGrande
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [textos, if (accion != null) ...[const SizedBox(height: 8), accion!]],
            )
          : Row(children: [Expanded(child: textos), if (accion != null) ...[const SizedBox(width: 14), accion!]]),
    );
  }
}

class _ReservaSheet extends StatelessWidget {
  final ReservaModel reserva;
  final VoidCallback alQuienViene;
  final VoidCallback alCancelar;
  final VoidCallback alValorar;
  const _ReservaSheet({
    required this.reserva,
    required this.alQuienViene,
    required this.alCancelar,
    required this.alValorar,
  });

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: reserva.fincaNombre,
        subtitulo: '${ReservaModel.tipoLabel(reserva.tipoReserva)}, ${fechaLarga(reserva.fechaInicio)}. '
            '${contar(reserva.numeroPersonas, 'persona')}, ${euros(reserva.precioTotal)}',
        children: [
          Align(alignment: Alignment.centerLeft, child: EstadoReservaTexto(reserva)),
          const SizedBox(height: 4),
          if (reserva.viva)
            _QueFalta(
              reserva: reserva,
              alQuienViene: () => Navigator.pop(context, alQuienViene),
              alCancelar: () => Navigator.pop(context, alCancelar),
            )
          else if (reserva.estado == EstadoReserva.cancelada)
            Text(reserva.canceladaPorFinca ? 'La canceló la finca.' : 'La cancelaste tú.', style: Textos.suave)
          else if (reserva.estado == EstadoReserva.completada) ...[
            const SizedBox(height: 8),
            if (reserva.tieneValoracion)
              const Text('Ya has dejado tu reseña.', style: Textos.suave)
            else
              ElevatedButton(
                onPressed: () => Navigator.pop(context, alValorar),
                child: const Text('Dejar reseña'),
              ),
          ],
        ],
      );
}

/// Al cerrarse devuelve la reserva que se ha tocado.
class _CalendarioSheet extends StatefulWidget {
  final List<ReservaModel> todas;
  final ReservaModel? proxima;
  const _CalendarioSheet({required this.todas, this.proxima});

  @override
  State<_CalendarioSheet> createState() => _CalendarioSheetState();
}

class _CalendarioSheetState extends State<_CalendarioSheet> {
  DateTime? _dia;

  @override
  Widget build(BuildContext context) {
    final porDia = <DateTime, List<ReservaModel>>{};
    for (final r in widget.todas) {
      if (r.estado == EstadoReserva.cancelada) continue;
      porDia.putIfAbsent(DateUtils.dateOnly(r.fechaInicio), () => []).add(r);
    }
    return HojaInferior(
      titulo: 'Tus jornadas',
      children: [
        CalendarioMes(
          marcas: porDia.map((dia, rs) => MapEntry(dia, {for (final r in rs) r.tipoReserva})),
          elegido: _dia,
          mesInicial: widget.proxima?.fechaInicio ?? porDia.keys.firstOrNull,
          sePuede: porDia.containsKey,
          alElegir: (d) => setState(() => _dia = d == _dia ? null : d),
        ),
        const SizedBox(height: 12),
        for (final r in porDia[_dia] ?? const <ReservaModel>[])
          Linea(
            icono: Iconos.calendario,
            texto: '${ReservaModel.tipoLabel(r.tipoReserva)} en ${r.fincaNombre}',
            detalle: mayuscula(fechaLarga(r.fechaInicio)),
            alPulsar: () => Navigator.pop(context, r),
          ),
      ],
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
