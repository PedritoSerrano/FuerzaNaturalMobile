
import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/fotos.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/fincas/mis_fincas_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/publicar_finca_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/app_error_widget.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';
import 'package:image_picker/image_picker.dart';

class MisFincasPage extends StatelessWidget {
  const MisFincasPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          MisFincasBloc()..add(const MisFincasLoadRequested()),
      child: const _MisFincasView(),
    );
  }
}

class _MisFincasView extends StatelessWidget {
  const _MisFincasView();

  void _recargar(BuildContext context) =>
      context.read<MisFincasBloc>().add(const MisFincasLoadRequested());

  Future<void> _publicar(BuildContext context) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => const PublicarFincaPage()));
    if (context.mounted) _recargar(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: const BotonAtras(), title: const Text('Mis fincas')),
        body: BlocBuilder<MisFincasBloc, MisFincasState>(
          builder: (context, state) => switch (state) {
            MisFincasLoaded(:final fincas) when fincas.isEmpty => Center(
                child: Vacio(
                  texto: 'Publica tu finca y empieza a recibir reservas.',
                  accion: ElevatedButton(
                    onPressed: () => _publicar(context),
                    child: const Text('Publicar una finca'),
                  ),
                ),
              ),
            MisFincasLoaded(:final fincas) => ListView(
                padding: const EdgeInsets.fromLTRB(margen, 8, margen, 32),
                children: [
                  for (final f in fincas) _MiFincaCard(finca: f),
                  OutlinedButton.icon(
                    onPressed: () => _publicar(context),
                    icon: const Icon(Iconos.mas, size: 18),
                    label: const Text('Publicar otra finca'),
                  ),
                ],
              ),
            MisFincasError(:final mensaje) =>
              AppErrorWidget(mensaje: mensaje, onRetry: () => _recargar(context)),
            _ => const Cargando(),
          },
        ),
      );
}

class _MiFincaCard extends StatelessWidget {
  final FincaModel finca;
  const _MiFincaCard({required this.finca});

  void _cambiarEstado(BuildContext context) {
    final bloc = context.read<MisFincasBloc>();
    if (finca.estado != EstadoFinca.activa) {
      bloc.add(MisFincasActivarFinca(finca.id));
    } else if (finca.reservasPendientes > 0 || finca.totalReservas > 0) {
      avisar(context, 'No puedes desactivar "${finca.nombre}" porque tiene reservas.',
          error: true);
    } else {
      bloc.add(MisFincasInactivarFinca(finca.id));
    }
  }

  void _editar(BuildContext context) {
    final bloc = context.read<MisFincasBloc>();
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PublicarFincaPage(finca: finca)),
    ).then((_) => bloc.add(const MisFincasLoadRequested()));
  }

  void _condiciones(BuildContext context) {
    final bloc = context.read<MisFincasBloc>();
    abrirHoja<bool>(context, _CondicionesSheet(finca: finca)).then((guardadas) {
      if (!(guardadas ?? false)) return;
      bloc.add(const MisFincasLoadRequested());
      if (context.mounted) avisar(context, 'Condiciones guardadas.');
    });
  }

  void _gestionarFotos(BuildContext context) {
    final bloc = context.read<MisFincasBloc>();
    abrirHoja<bool>(context, _GestionFotosSheet(finca: finca)).then((guardadas) {
      if (guardadas ?? false) bloc.add(const MisFincasLoadRequested());
    });
  }

  @override
  Widget build(BuildContext context) {
    final activa = finca.estado == EstadoFinca.activa;
    final (estado, tono) = switch (finca.estado) {
      EstadoFinca.activa => ('Activa', Tono.bien),
      EstadoFinca.pausada => ('Pausada', Tono.espera),
      EstadoFinca.inactiva => ('Inactiva', Tono.neutro),
    };

    return Padding(
      padding: const EdgeInsets.only(bottom: 30),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 10,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: FotoFinca(url: finca.imageUrl),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Text(finca.nombre, style: Textos.fuerte.copyWith(fontSize: 17))),
              Nota(media: finca.valoracion, cuantas: finca.numeroResenas),
            ],
          ),
          Text('${finca.ubicacion}. ${euros(finca.precioDia)} por persona', style: Textos.suave),
          const SizedBox(height: 6),
          Estado(estado, tono: tono),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(onPressed: () => _editar(context), child: const Text('Editar')),
                    OutlinedButton(onPressed: () => _gestionarFotos(context), child: const Text('Fotos')),
                    OutlinedButton(onPressed: () => _condiciones(context), child: const Text('Reservas')),
                  ],
                ),
              ),
              PopupMenuButton<VoidCallback>(
                tooltip: 'Más opciones',
                icon: const Icon(Iconos.opciones),
                onSelected: (accion) => accion(),
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: () => _cambiarEstado(context),
                    child: Text(activa ? 'Desactivar' : 'Activar'),
                  ),
                  PopupMenuItem(
                    value: () => _confirmDelete(context, finca),
                    child: const Text('Eliminar', style: TextStyle(color: Paleta.rojo)),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context, FincaModel finca) {
    if (finca.totalReservas > 0) {
      avisar(context, 'No puedes eliminar "${finca.nombre}" porque tiene reservas.', error: true);
      return;
    }
    showDialog(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text('¿Eliminar ${finca.nombre}?'),
        content: const Text('Dejará de verse en la app y no podrás recuperarla.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogo),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              context
                  .read<MisFincasBloc>()
                  .add(MisFincasEliminarFinca(finca.id));
              Navigator.pop(dialogo);
            },
            child: const Text('Eliminar',
                style: TextStyle(color: Paleta.rojo)),
          ),
        ],
      ),
    );
  }
}

/// Señal, plazo para cancelar y forma de pago. Valen para las reservas nuevas: las hechas conservan las suyas.
class _CondicionesSheet extends StatefulWidget {
  final FincaModel finca;
  const _CondicionesSheet({required this.finca});

  @override
  State<_CondicionesSheet> createState() => _CondicionesSheetState();
}

class _CondicionesSheetState extends State<_CondicionesSheet> {
  late final _senal = TextEditingController(text: '${widget.finca.senalPorcentaje}');
  late final _dias = TextEditingController(text: '${widget.finca.diasCancelacion}');
  late final _pago = TextEditingController(text: widget.finca.instruccionesPago);
  late bool _peticiones = widget.finca.admitePeticiones;
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    _senal.dispose();
    _dias.dispose();
    _pago.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final senal = int.tryParse(_senal.text.trim());
    final dias = int.tryParse(_dias.text.trim());
    if (senal == null || dias == null) {
      setState(() => _error = 'Escribe la señal y los días con números enteros.');
      return;
    }
    setState(() { _guardando = true; _error = null; });
    try {
      await FincasRepository().guardarCondiciones(widget.finca.id,
          senal: senal, dias: dias, instrucciones: _pago.text.trim(), peticiones: _peticiones);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() { _guardando = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Reservas y pago',
        subtitulo: '${widget.finca.nombre}. Los cambios valen para las reservas nuevas.',
        children: [
          SwitchListTile(
            value: _peticiones,
            onChanged: (v) => setState(() => _peticiones = v),
            contentPadding: EdgeInsets.zero,
            activeTrackColor: Paleta.tinta,
            title: const Text('Admitir peticiones para otras fechas'),
            subtitle: const Text('Si no, solo se reserva en las jornadas que publiques.', style: Textos.suave),
          ),
          const SizedBox(height: 14),
          CampoTexto(etiqueta: 'Señal (% del total)', controller: _senal, teclado: TextInputType.number),
          CampoTexto(
              etiqueta: 'Cancelación sin coste, días antes', controller: _dias, teclado: TextInputType.number),
          TextField(
            controller: _pago,
            minLines: 2,
            maxLines: 5,
            maxLength: 500,
            decoration: const InputDecoration(
              labelText: 'Cómo pagar la señal',
              alignLabelWithHint: true,
              helperText: 'Lo verá el cliente cuando aceptes su reserva.',
              helperMaxLines: 2,
            ),
          ),
          const SizedBox(height: 14),
          if (_error != null) ...[Text(_error!, style: Textos.error), const SizedBox(height: 12)],
          BotonEnviar(texto: 'Guardar', cargando: _guardando, onTap: _guardar),
        ],
      );
}

class _GestionFotosSheet extends StatefulWidget {
  final FincaModel finca;
  const _GestionFotosSheet({required this.finca});

  @override
  State<_GestionFotosSheet> createState() => _GestionFotosSheetState();
}

class _GestionFotosSheetState extends State<_GestionFotosSheet> {
  static final _picker = ImagePicker();
  final List<String> _nuevasFotos = [];
  bool _subiendo = false;
  String? _error;
  Future<void> _pickImages() async {
    try {
      final picked = await _picker.pickMultiImage(maxWidth: 1600, maxHeight: 1600, imageQuality: 80);
      if (picked.isEmpty) return;
      setState(() {
        for (final x in picked) {
          if (!_nuevasFotos.contains(x.path)) _nuevasFotos.add(x.path);
        }
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo acceder a la galería')),
        );
      }
    }
  }

  Future<void> _guardar() async {
    if (_nuevasFotos.isEmpty) return;
    setState(() {
      _subiendo = true;
      _error = null;
    });
    try {
      await FincasRepository().agregarFotosFinca(widget.finca.id, _nuevasFotos);
      if (!mounted) return;
      avisar(context, 'Fotos guardadas');
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _subiendo = false;
        _error = e.toString();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final existentes = widget.finca.imagenes;
    final totalFotos = existentes.length + _nuevasFotos.length;

    return HojaInferior(
      titulo: 'Fotos',
      subtitulo: widget.finca.nombre,
      children: [
        if (totalFotos == 0)
          const Text('Esta finca todavía no tiene fotos.', style: Textos.suave)
        else
          SizedBox(
            height: 120,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: totalFotos,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) => i < existentes.length
                  ? _Miniatura(
                      child: FotoFinca(url: existentes[i]))
                  : _Miniatura(
                      onQuitar: () => setState(
                          () => _nuevasFotos.removeAt(i - existentes.length)),
                      child: FotoLocal(ruta: _nuevasFotos[i - existentes.length]),
                    ),
            ),
          ),
        if (_error != null) ...[
          const SizedBox(height: 12),
          Text(_error!, style: Textos.error),
        ],
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: _subiendo ? null : _pickImages,
          icon: const Icon(Iconos.imagenes),
          label: const Text('Elegir fotos'),
        ),
        if (_nuevasFotos.isNotEmpty) ...[
          const SizedBox(height: 10),
          BotonEnviar(
            texto: 'Subir ${contar(_nuevasFotos.length, 'foto')}',
            cargando: _subiendo,
            onTap: _guardar,
          ),
        ],
      ],
    );
  }
}

class _Miniatura extends StatelessWidget {
  final Widget child;
  final VoidCallback? onQuitar;
  const _Miniatura({required this.child, this.onQuitar});

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: SizedBox.square(
          dimension: 120,
          child: Stack(
            fit: StackFit.expand,
            children: [
              child,
              if (onQuitar != null)
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton.filled(
                    tooltip: 'Quitar',
                    style: IconButton.styleFrom(backgroundColor: Paleta.tinta),
                    onPressed: onQuitar,
                    icon: const Icon(Iconos.cerrar, size: 18),
                  ),
                ),
            ],
          ),
        ),
      );
}
