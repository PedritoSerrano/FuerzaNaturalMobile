import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/ficha_jornada.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_propia.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/services/organizar_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/organizar/organizar_cubit.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

/// "falta la señal", "señal recibida"... o nada si la reserva no llegó a confirmarse.
String? cobro(ReservaModel r) {
  if (r.estado == EstadoReserva.cancelada) return r.pagado > 0 ? 'Hay dinero cobrado' : null;
  if (r.estado == EstadoReserva.pendiente || r.precioTotal == 0) return null;
  if (r.faltaTotal == 0) return 'Pagada';
  if (r.faltaSenal > 0) return 'Falta la señal';
  return r.senal > 0 ? 'Señal recibida' : 'Sin cobrar';
}

/// Lo común a las hojas que guardan: espera, error y cierre con un aviso.
mixin _Guarda<T extends StatefulWidget> on State<T> {
  bool guardando = false;
  String? error;

  Future<void> guardar(String aviso, Future<void> Function(OrganizarRepository repo) cambio) async {
    setState(() {
      guardando = true;
      error = null;
    });
    try {
      await context.read<OrganizarCubit>().hacer(cambio);
      if (mounted) Navigator.pop(context, aviso);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = e.toString();
        guardando = false;
      });
    }
  }

  List<Widget> pie(String texto, VoidCallback alPulsar) => [
        if (error != null) ...[Text(error!, style: Textos.error), const SizedBox(height: 12)],
        BotonEnviar(texto: texto, cargando: guardando, onTap: alPulsar),
      ];
}

class JornadaOpcionesSheet extends StatefulWidget {
  final JornadaPropia jornada;
  final VoidCallback alEditar;
  final VoidCallback alPasarLista;
  const JornadaOpcionesSheet({
    super.key,
    required this.jornada,
    required this.alEditar,
    required this.alPasarLista,
  });

  @override
  State<JornadaOpcionesSheet> createState() => _JornadaOpcionesSheetState();
}

class _JornadaOpcionesSheetState extends State<JornadaOpcionesSheet> with _Guarda {
  Future<void> _cancelar() async {
    final j = widget.jornada;
    final seguro = await confirmar(
      context,
      titulo: '¿Cancelar la jornada?',
      texto: j.ocupadas == 0
          ? 'Dejará de verse y nadie podrá reservarla.'
          : 'Se cancelan sus reservas (${contar(j.ocupadas, 'persona')}) y avisamos a cada cliente por correo. '
              'Tendrás que devolverles lo que hayan pagado.',
      accion: 'Cancelar jornada',
    );
    if (seguro && mounted) await guardar('Jornada cancelada.', (repo) => repo.cancelarJornada(j.id));
  }

  @override
  Widget build(BuildContext context) {
    final j = widget.jornada;
    return HojaInferior(
      titulo: j.nombre,
      subtitulo: '${mayuscula(fechaLarga(j.fecha))}. '
          '${j.libres <= 0 ? 'Completa' : 'Quedan ${contar(j.libres, 'plaza')}'}.',
      children: [
        Linea(
          icono: Iconos.organizar,
          texto: 'Asistentes y puestos',
          alPulsar: () {
            Navigator.pop(context);
            widget.alPasarLista();
          },
        ),
        Linea(
          icono: Iconos.editar,
          texto: 'Editar jornada',
          alPulsar: () {
            Navigator.pop(context);
            widget.alEditar();
          },
        ),
        const Divider(),
        const SizedBox(height: 18),
        if (error != null) ...[Text(error!, style: Textos.error), const SizedBox(height: 12)],
        BotonRojo(texto: guardando ? 'Cancelando…' : 'Cancelar jornada', onTap: guardando ? null : _cancelar),
      ],
    );
  }
}

/// Crea una jornada o, si se da una, la cambia. Con reservas no se mueven la finca, el día ni el tipo.
class JornadaSheet extends StatefulWidget {
  final JornadaPropia? jornada;
  final FincasRepository? fincas;
  const JornadaSheet({super.key, this.jornada, this.fincas});

  @override
  State<JornadaSheet> createState() => _JornadaSheetState();
}

class _JornadaSheetState extends State<JornadaSheet> with _Guarda {
  late final _j = widget.jornada;
  late final _precio = TextEditingController(text: _j == null ? '' : decimal(_j.precio));
  late final _plazas = TextEditingController(text: _j == null ? '' : '${_j.plazas}');
  late final _ficha = _j?.ficha ?? const FichaJornada();
  late final _cupo = TextEditingController(text: _ficha.cupo);
  late final _garantia = TextEditingController(text: _ficha.garantia);
  late final _incluye = TextEditingController(text: _ficha.incluye);
  late final _resultado = TextEditingController(text: _ficha.ultimoResultado);
  late final _detalles = TextEditingController(text: _ficha.detalles);
  late String _terreno = _ficha.terreno;

  /// Sin elegir ninguna valen todas las de la finca.
  late List<String> _especies = _ficha.especies;
  late DateTime? _fecha = _j?.fecha;
  late TipoReserva _tipo = _j?.tipo ?? TipoReserva.monteria;
  late String? _finca = _j?.fincaId;
  List<FincaModel>? _fincas;

  bool get _conReservas => (_j?.ocupadas ?? 0) > 0;

  @override
  void initState() {
    super.initState();
    (widget.fincas ?? FincasRepository()).getMisFincas().then((todas) {
      if (!mounted) return;
      setState(() => _fincas = todas.where((f) => f.estado == EstadoFinca.activa || f.id == _finca).toList());
      if (_j == null && _fincas!.length == 1) _elegirFinca(_fincas!.first.id);
    }, onError: (Object e) {
      if (mounted) setState(() => error = e.toString());
    });
  }

  @override
  void dispose() {
    for (final c in [_precio, _plazas, _cupo, _garantia, _incluye, _resultado, _detalles]) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _deLaFinca => _fincas?.where((f) => f.id == _finca).firstOrNull?.especies ?? const [];

  void _elegirFinca(String? id) => setState(() {
        if (id != _finca) _especies = const [];
        _finca = id;
        final finca = _fincas?.where((f) => f.id == id).firstOrNull;
        if (_j != null || finca == null) return;
        _precio.text = decimal(finca.precioDia);
        if (finca.capacidad > 0) _plazas.text = '${finca.capacidad}';
      });

  Future<void> _elegirFecha() async {
    final hoyMismo = hoy();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fecha != null && !_fecha!.isBefore(hoyMismo) ? _fecha : hoyMismo,
      firstDate: hoyMismo,
      lastDate: DateTime(hoyMismo.year + 2, 12, 31),
    );
    if (fecha != null) setState(() => _fecha = fecha);
  }

  void _enviar() {
    final plazas = int.tryParse(_plazas.text.trim()) ?? 0;
    final precio = double.tryParse(_precio.text.trim().replaceAll(',', '.'));
    if (_finca == null || _fecha == null || plazas < 1 || precio == null || precio < 0) {
      setState(() => error = 'Elige finca y día, y escribe el precio y las plazas.');
      return;
    }
    guardar(
      _j == null ? 'Jornada publicada.' : 'Jornada actualizada.',
      (repo) => repo.guardarJornada(
        id: _j?.id,
        fincaId: _finca!,
        tipo: _tipo,
        fecha: _fecha!,
        precio: precio,
        plazas: plazas,
        ficha: FichaJornada(
          // Marcarlas todas es lo mismo que no elegir.
          especies: listEquals(_especies, _deLaFinca) ? const [] : _especies,
          cupo: _cupo.text,
          terreno: _terreno,
          garantia: _garantia.text,
          incluye: _incluye.text,
          ultimoResultado: _resultado.text,
          detalles: _detalles.text,
        ),
      ),
    );
  }

  /// En el orden de la finca, para que marcar y desmarcar no cuente como un cambio.
  void _alternarEspecie(String especie) => setState(() {
        final marcadas = _especies.contains(especie) ? ({..._especies}..remove(especie)) : {..._especies, especie};
        _especies = [for (final e in {..._deLaFinca, ..._especies}) if (marcadas.contains(e)) e];
      });

  List<Widget> _camposFicha() {
    final caza = _tipo != TipoReserva.visita;
    final opciones = {..._deLaFinca, ..._especies};
    return [
      if (caza && opciones.isNotEmpty) ...[
        const Text('Especies que se cazan', style: Textos.fuerte),
        const Text('Si no marcas ninguna, valen todas.', style: Textos.suave),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            for (final e in opciones)
              Opcion(texto: e, elegida: _especies.contains(e), alPulsar: () => _alternarEspecie(e)),
          ],
        ),
        const SizedBox(height: 18),
      ],
      if (caza) ...[
        CampoTexto(etiqueta: 'Cupo por cazador', controller: _cupo, ejemplo: '2 venados, jabalí libre', maximo: 200),
        DropdownButtonFormField<String>(
          initialValue: _terreno,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Terreno'),
          items: const [
            DropdownMenuItem(value: '', child: Text('Sin indicar')),
            DropdownMenuItem(value: 'abierto', child: Text('Finca abierta')),
            DropdownMenuItem(value: 'cercado', child: Text('Finca cercada')),
          ],
          onChanged: (t) => setState(() => _terreno = t!),
        ),
        const SizedBox(height: 16),
        CampoTexto(etiqueta: 'Garantía', controller: _garantia, ejemplo: 'Un venado tirado por puesto', maximo: 200),
      ],
      CampoTexto(etiqueta: 'Qué incluye', controller: _incluye, ejemplo: 'Desayuno y comida', maximo: 200),
      if (caza) CampoTexto(etiqueta: 'Último resultado', controller: _resultado, ejemplo: '14 venados con 30 puestos', maximo: 200),
      CampoTexto(etiqueta: 'Más detalles', controller: _detalles, ejemplo: 'Hora de la junta, rehalas…', maximo: 2000, lineas: 4),
    ];
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: _j == null ? 'Añadir jornada' : 'Editar jornada',
        subtitulo: _conReservas ? 'Ya hay reservas: no puedes cambiar la finca, el día ni el tipo. Si cambias las condiciones, avisaremos por correo a quien ha reservado.' : null,
        children: [
          if (_fincas == null && error == null)
            const Cargando()
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _finca,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Finca'),
              items: [
                for (final f in _fincas ?? const <FincaModel>[]) DropdownMenuItem(value: f.id, child: Text(f.nombre)),
              ],
              onChanged: _conReservas ? null : _elegirFinca,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<TipoReserva>(
              initialValue: _tipo,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Jornada'),
              items: [
                for (final t in TipoReserva.values)
                  DropdownMenuItem(value: t, child: Text(ReservaModel.tipoLabel(t))),
              ],
              onChanged: _conReservas ? null : (t) => setState(() => _tipo = t!),
            ),
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _conReservas ? null : _elegirFecha,
              icon: const Icon(Iconos.calendario, size: 20),
              label: Text(_fecha == null ? 'Elegir día' : mayuscula(fechaLarga(_fecha!))),
            ),
            const SizedBox(height: 16),
            CampoTexto(
              etiqueta: 'Precio por persona (€)',
              controller: _precio,
              teclado: const TextInputType.numberWithOptions(decimal: true),
            ),
            CampoTexto(etiqueta: 'Plazas', controller: _plazas, teclado: TextInputType.number),
            ..._camposFicha(),
            ...pie(_j == null ? 'Publicar jornada' : 'Guardar cambios', _enviar),
          ],
        ],
      );
}

/// Reserva hecha por teléfono o WhatsApp. Ocupa plaza igual que las de la app.
class ApuntarReservaSheet extends StatefulWidget {
  const ApuntarReservaSheet({super.key});

  @override
  State<ApuntarReservaSheet> createState() => _ApuntarReservaSheetState();
}

class _ApuntarReservaSheetState extends State<ApuntarReservaSheet> with _Guarda {
  late final _jornadas = context.read<OrganizarCubit>().state.jornadas.where((j) => j.libres > 0).toList();
  late String? _jornada = _jornadas.length == 1 ? _jornadas.first.id : null;
  final _nombre = TextEditingController();
  final _telefono = TextEditingController();
  final _email = TextEditingController();
  final _personas = TextEditingController(text: '1');

  @override
  void dispose() {
    for (final c in [_nombre, _telefono, _email, _personas]) {
      c.dispose();
    }
    super.dispose();
  }

  void _enviar() {
    final personas = int.tryParse(_personas.text.trim()) ?? 0;
    if (_jornada == null || _nombre.text.trim().isEmpty || personas < 1) {
      setState(() => error = 'Elige la jornada y escribe el nombre y cuántas personas son.');
      return;
    }
    guardar(
      'Reserva apuntada.',
      (repo) => repo.apuntarReserva(
        jornadaId: _jornada!,
        nombre: _nombre.text.trim(),
        personas: personas,
        telefono: _telefono.text.trim(),
        email: _email.text.trim(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Apuntar reserva',
        subtitulo: 'Para quien te reserva por teléfono o en persona.',
        children: [
          DropdownButtonFormField<String>(
            initialValue: _jornada,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Jornada'),
            items: [
              for (final j in _jornadas)
                DropdownMenuItem(
                  value: j.id,
                  child: Text('${j.fecha.day} ${mesCorto(j.fecha)}, ${j.nombre}', overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (id) => setState(() => _jornada = id),
          ),
          const SizedBox(height: 16),
          CampoTexto(etiqueta: 'Nombre', controller: _nombre),
          CampoTexto(etiqueta: 'Teléfono (opcional)', controller: _telefono, teclado: TextInputType.phone),
          CampoTexto(
            etiqueta: 'Email, para avisarle (opcional)',
            controller: _email,
            teclado: TextInputType.emailAddress,
          ),
          CampoTexto(etiqueta: 'Personas', controller: _personas, teclado: TextInputType.number),
          ...pie('Apuntar reserva', _enviar),
        ],
      );
}

class ReservaRecibidaSheet extends StatefulWidget {
  final ReservaModel reserva;
  const ReservaRecibidaSheet({super.key, required this.reserva});

  @override
  State<ReservaRecibidaSheet> createState() => _ReservaRecibidaSheetState();
}

class _ReservaRecibidaSheetState extends State<ReservaRecibidaSheet> with _Guarda {
  late final _cobrado = TextEditingController(text: decimal(widget.reserva.pagado));

  @override
  void dispose() {
    _cobrado.dispose();
    super.dispose();
  }

  void _cobrar(double cantidad) =>
      guardar('Cobro anotado.', (repo) => repo.cambiarReserva(widget.reserva.id, pagado: cantidad));

  Future<void> _cancelar() async {
    final r = widget.reserva;
    final seguro = await confirmar(
      context,
      titulo: '¿Cancelar la reserva?',
      texto: 'Avisaremos a ${r.clienteNombre} por correo.'
          '${r.pagado > 0 ? ' Tendrás que devolverle los ${euros(r.pagado)} que ha pagado.' : ''}',
      accion: 'Cancelar reserva',
    );
    if (seguro && mounted) await guardar('Reserva cancelada.', (repo) => repo.cambiarReserva(r.id, estado: 'cancelada'));
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.reserva;
    final cobrable = r.estado == EstadoReserva.confirmada || r.estado == EstadoReserva.completada;
    return HojaInferior(
      titulo: r.clienteNombre,
      subtitulo: '${ReservaModel.tipoLabel(r.tipoReserva)} en ${r.fincaNombre}, ${fechaLarga(r.fechaInicio)}. '
          '${contar(r.numeroPersonas, 'persona')}, ${euros(r.precioTotal)}.',
      children: [
        Align(alignment: Alignment.centerLeft, child: EstadoReservaTexto(r)),
        const SizedBox(height: 12),
        if (r.notas?.isNotEmpty ?? false) ...[Text('“${r.notas}”'), const SizedBox(height: 12)],
        if (r.clienteTelefono.isNotEmpty)
          Linea(icono: Iconos.telefono, texto: r.clienteTelefono, alPulsar: () => llamar(context, r.clienteTelefono)),
        if (r.clienteEmail.isNotEmpty) Linea(icono: Iconos.correo, texto: r.clienteEmail),
        const Divider(),
        const SizedBox(height: 18),
        if (cobrable) ...[
          if (r.senal > 0) ...[
            Text('Señal pedida: ${euros(r.senal)}', style: Textos.suave),
            const SizedBox(height: 12),
          ],
          CampoTexto(
            etiqueta: 'Cobrado hasta ahora (€)',
            controller: _cobrado,
            teclado: const TextInputType.numberWithOptions(decimal: true),
          ),
          if (r.faltaSenal > 0) ...[
            OutlinedButton(
              onPressed: guardando ? null : () => _cobrar(r.senal),
              child: const Text('Señal recibida'),
            ),
            const SizedBox(height: 10),
          ],
          ...pie('Guardar cobro', () => _cobrar(leerDecimal(_cobrado.text))),
        ] else if (error != null)
          Text(error!, style: Textos.error),
        if (r.viva && r.estado == EstadoReserva.confirmada) ...[
          const SizedBox(height: 10),
          BotonRojo(texto: 'Cancelar reserva', onTap: guardando ? null : _cancelar),
        ],
      ],
    );
  }
}
