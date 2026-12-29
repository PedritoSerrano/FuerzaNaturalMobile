import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/jornada_propia.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/bloc/organizar/organizar_cubit.dart';
import 'package:dia_de_monte/features/ui/asistentes_page.dart';
import 'package:dia_de_monte/features/ui/organizar_hojas.dart';
import 'package:dia_de_monte/features/ui/widgets/app_error_widget.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';

enum _Parte { pendientes, jornadas, reservas }

/// Lo que un organizador necesita llevar encima: responder, ver el calendario y pasar lista.
class OrganizarPage extends StatefulWidget {
  const OrganizarPage({super.key});

  @override
  State<OrganizarPage> createState() => _OrganizarPageState();
}

class _OrganizarPageState extends State<OrganizarPage> {
  _Parte _parte = _Parte.pendientes;

  /// La reserva que se está aceptando o rechazando.
  String? _ocupada;

  OrganizarCubit get _cubit => context.read<OrganizarCubit>();

  Future<void> _responder(ReservaModel r, String estado) async {
    if (estado == 'cancelada' &&
        !await confirmar(context,
            titulo: '¿Rechazar la reserva?', texto: 'Avisaremos a ${r.clienteNombre} por correo.', accion: 'Rechazar')) {
      return;
    }
    setState(() => _ocupada = r.id);
    try {
      await _cubit.hacer((repo) => repo.cambiarReserva(r.id, estado: estado));
      if (mounted) avisar(context, estado == 'confirmada' ? 'Reserva aceptada.' : 'Reserva rechazada.');
    } catch (e) {
      if (mounted) avisar(context, e.toString(), error: true);
    } finally {
      if (mounted) setState(() => _ocupada = null);
    }
  }

  void _abrir(Widget hoja) => abrirHoja<String>(context, BlocProvider.value(value: _cubit, child: hoja)).then((aviso) {
        if (aviso != null && mounted) avisar(context, aviso);
      });

  void _asistentes(JornadaPropia j) => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => AsistentesPage(jornada: j, repo: _cubit.repo)),
      );

  @override
  Widget build(BuildContext context) => BlocBuilder<OrganizarCubit, OrganizarState>(
        builder: (context, state) => AnnotatedRegion<SystemUiOverlayStyle>(
          value: state.jornadas.isEmpty ? SystemUiOverlayStyle.dark : SystemUiOverlayStyle.light,
          child: Scaffold(
            body: state.error != null
                ? SafeArea(child: AppErrorWidget(mensaje: state.error!, onRetry: _cubit.cargar))
                : !state.listo
                    ? const Cargando()
                    : RefreshIndicator(
                        color: Paleta.tinta,
                        onRefresh: _cubit.cargar,
                        child: _contenido(state),
                      ),
          ),
        ),
      );

  /// La siguiente jornada y cómo va de llena.
  Widget _portada(JornadaPropia j) => Portada(
        foto: j.foto,
        alto: 224,
        children: [
          Text('${j.fincaNombre}, ${cuantoFalta(j.fecha).toLowerCase()}',
              style: Textos.titulo.copyWith(color: Colors.white)),
          Text('${ReservaModel.tipoLabel(j.tipo)}, ${fechaLarga(j.fecha)}'),
          const SizedBox(height: 10),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Plazas(total: j.plazas, ocupadas: j.ocupadas - j.pedidas, pedidas: j.pedidas, sobreFoto: true),
                  Text(_ocupacion(j), style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
              TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.zero,
                  textStyle: const TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white,
                  ),
                ),
                onPressed: () => _asistentes(j),
                child: const Text('Asistentes'),
              ),
            ],
          ),
        ],
      );

  static String _ocupacion(JornadaPropia j) =>
      j.libres <= 0 ? 'Completa' : '${j.ocupadas} de ${contar(j.plazas, 'plaza')}';

  Widget _contenido(OrganizarState state) => ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 28),
        children: [
          if (state.jornadas.firstOrNull case final j?)
            _portada(j)
          else
            Padding(
              padding: EdgeInsets.fromLTRB(margen, MediaQuery.paddingOf(context).top + 18, margen, 4),
              child: Text('Organizar', style: Textos.pantalla),
            ),
          const SizedBox(height: 4),
          Pestanas<_Parte>(
            opciones: [
              (_Parte.pendientes, 'Por responder ${state.pendientes.length}'),
              (_Parte.jornadas, 'Jornadas ${state.jornadas.length}'),
              (_Parte.reservas, 'Reservas'),
            ],
            elegida: _parte,
            alElegir: (p) => setState(() => _parte = p),
          ),
          ...switch (_parte) {
            _Parte.pendientes => _pendientes(state),
            _Parte.jornadas => _jornadas(state),
            _Parte.reservas => _reservas(state),
          },
        ],
      );

  List<Widget> _pendientes(OrganizarState state) => [
        if (state.pendientes.isEmpty) const Vacio(texto: 'No hay reservas esperando respuesta.'),
        for (final r in state.pendientes)
          _Fila(
            alPulsar: () => _abrir(ReservaRecibidaSheet(reserva: r)),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox.square(dimension: 84, child: FotoFinca(url: r.fincaImageUrl)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 12,
                          children: [
                            Text(r.clienteNombre, style: Textos.fuerte.copyWith(fontSize: 17)),
                            Text(euros(r.precioTotal), style: Textos.fuerte),
                          ],
                        ),
                        Text('${contar(r.numeroPersonas, 'persona')}, ${fechaLarga(r.fechaInicio)}',
                            style: Textos.suave),
                        Text('${ReservaModel.tipoLabel(r.tipoReserva)} en ${r.fincaNombre}', style: Textos.suave),
                      ],
                    ),
                  ),
                ],
              ),
              if (r.notas?.isNotEmpty ?? false) ...[const SizedBox(height: 10), Text('“${r.notas}”')],
              if (state.jornadas.where((j) => j.id == r.eventoId).firstOrNull case final j?) ...[
                const SizedBox(height: 12),
                _siAceptas(r, j),
              ],
              const SizedBox(height: 14),
              DosBotones(
                OutlinedButton(
                  onPressed: _ocupada == null ? () => _responder(r, 'cancelada') : null,
                  child: const Text('Rechazar'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _ocupada == null ? () => _responder(r, 'confirmada') : null,
                  child: Text(_ocupada == r.id ? 'Guardando…' : 'Aceptar'),
                ),
              ),
            ],
          ),
      ];

  Widget _siAceptas(ReservaModel r, JornadaPropia j) {
    final confirmadas = j.ocupadas - j.pedidas;
    final quedan = j.plazas - confirmadas - r.numeroPersonas;
    final otras = j.pedidas - r.numeroPersonas;
    return Wrap(
      spacing: 10,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Plazas(total: j.plazas, ocupadas: confirmadas, pedidas: r.numeroPersonas),
        Text(
          '${switch (quedan) {
            <= 0 => 'Si aceptas, se completa',
            1 => 'Si aceptas, queda una plaza de ${j.plazas}',
            _ => 'Si aceptas, quedan $quedan plazas de ${j.plazas}',
          }}${otras > 0 ? '. Hay $otras más por responder' : ''}',
          style: const TextStyle(fontSize: 15),
        ),
      ],
    );
  }

  List<Widget> _jornadas(OrganizarState state) => [
        _boton('Añadir jornada', () => _abrir(const JornadaSheet())),
        if (state.jornadas.isEmpty)
          const Vacio(texto: 'No tienes jornadas publicadas.\nAl añadir una, cualquiera podrá reservar plaza.'),
        for (final j in state.jornadas)
          _Fila(
            alPulsar: () => _opciones(j),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Dia(j.fecha, debajo: mesCorto(j.fecha), letra: 26),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Punto(Paleta.jornada(j.tipo)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(j.nombre, style: Textos.fuerte)),
                          ],
                        ),
                        Text('${_ocupacion(j)}. ${euros(j.precio)} por persona', style: Textos.suave),
                        const SizedBox(height: 7),
                        Plazas(total: j.plazas, ocupadas: j.ocupadas - j.pedidas, pedidas: j.pedidas),
                      ],
                    ),
                  ),
                  const Padding(
                    padding: EdgeInsets.only(top: 4),
                    child: Icon(Iconos.siguiente, size: 18, color: Paleta.tinta2),
                  ),
                ],
              ),
            ],
          ),
      ];

  List<Widget> _reservas(OrganizarState state) => [
        if (state.jornadas.any((j) => j.libres > 0))
          _boton('Apuntar reserva', () => _abrir(const ApuntarReservaSheet())),
        if (state.resto.isEmpty) const Vacio(texto: 'Aquí verás las reservas confirmadas y las pasadas.'),
        for (final r in state.resto)
          _Fila(
            alPulsar: () => _abrir(ReservaRecibidaSheet(reserva: r)),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(r.clienteNombre, style: Textos.fuerte)),
                  const SizedBox(width: 12),
                  Text(euros(r.precioTotal), style: Textos.fuerte),
                ],
              ),
              Text(
                '${ReservaModel.tipoLabel(r.tipoReserva)} en ${r.fincaNombre}, ${fechaCorta(r.fechaInicio)}. '
                '${contar(r.numeroPersonas, 'persona')}.',
                style: Textos.suave,
              ),
              const SizedBox(height: 4),
              Wrap(
                spacing: 14,
                children: [EstadoReservaTexto(r), if (cobro(r) case final texto?) Text(texto, style: Textos.suave)],
              ),
            ],
          ),
      ];

  Widget _boton(String texto, VoidCallback alPulsar) => Padding(
        padding: const EdgeInsets.fromLTRB(margen, 18, margen, 4),
        child: Align(
          alignment: Alignment.centerLeft,
          child: ElevatedButton.icon(
            onPressed: alPulsar,
            icon: const Icon(Iconos.mas, size: 18),
            label: Text(texto),
          ),
        ),
      );

  void _opciones(JornadaPropia j) => _abrir(JornadaOpcionesSheet(
        jornada: j,
        alEditar: () => _abrir(JornadaSheet(jornada: j)),
        alPasarLista: () => _asistentes(j),
      ));
}

class _Fila extends StatelessWidget {
  final VoidCallback alPulsar;
  final List<Widget> children;
  const _Fila({required this.alPulsar, required this.children});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alPulsar,
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: margen),
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Paleta.linea))),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
        ),
      );
}
