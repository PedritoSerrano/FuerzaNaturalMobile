import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_propia.dart';
import 'package:flutter_fuerza_natural_login/core/services/organizar_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/app_error_widget.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

/// La lista del día. Una vez abierta se puede volver a ver sin cobertura.
class AsistentesPage extends StatefulWidget {
  final JornadaPropia jornada;
  final OrganizarRepository repo;
  const AsistentesPage({super.key, required this.jornada, required this.repo});

  @override
  State<AsistentesPage> createState() => _AsistentesPageState();
}

class _AsistentesPageState extends State<AsistentesPage> {
  ListaAsistentes? _lista;
  String? _error;

  @override
  void initState() {
    super.initState();
    _cargar();
  }

  Future<void> _cargar() async {
    try {
      final lista = await widget.repo.asistentes(widget.jornada.id);
      if (mounted) setState(() { _lista = lista; _error = null; });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _sortear(ListaAsistentes lista) async {
    final nueva = await abrirHoja<ListaAsistentes>(
      context,
      _SorteoSheet(personas: lista.filas.length, repetir: lista.sorteada, sortear: (p) => widget.repo.sortear(widget.jornada.id, p)),
    );
    if (nueva == null || !mounted) return;
    setState(() => _lista = nueva);
    avisar(context, 'Puestos sorteados.');
  }

  @override
  Widget build(BuildContext context) {
    final lista = _lista;
    return Scaffold(
      appBar: AppBar(leading: const BotonAtras(), title: const Text('Asistentes')),
      body: _error != null
          ? AppErrorWidget(mensaje: _error!, onRetry: _cargar)
          : lista == null
              ? const Cargando()
              : RefreshIndicator(color: Paleta.tinta, onRefresh: _cargar, child: _contenido(lista)),
    );
  }

  Widget _contenido(ListaAsistentes lista) {
    final personas = lista.filas.length;
    final guardada = lista.guardadaEl;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(margen, 8, margen, 32),
      children: [
        Text(widget.jornada.nombre, style: Textos.titulo),
        const SizedBox(height: 4),
        Text(
          '${mayuscula(fechaLarga(lista.fecha))}. '
          '${contar(personas, 'persona')}, ${lista.completas} con todos los datos.',
          style: Textos.suave,
        ),
        if (guardada != null) ...[
          const SizedBox(height: 10),
          Text(
            'Sin conexión. Es la lista que viste el ${fechaCorta(guardada)} a las '
            '${guardada.hour}:${guardada.minute.toString().padLeft(2, '0')}.',
            style: Textos.suave.copyWith(color: Paleta.ambar),
          ),
        ],
        if (personas == 0)
          const Vacio(texto: 'Aquí saldrán las personas de cada reserva que aceptes.')
        else ...[
          const SizedBox(height: 16),
          if (guardada == null)
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => _sortear(lista),
                icon: const Icon(Iconos.sorteo, size: 19),
                label: Text(lista.sorteada ? 'Repetir sorteo' : 'Sortear puestos'),
              ),
            ),
          const SizedBox(height: 16),
          const Divider(),
          for (final f in lista.filas) _persona(f, lista.caza),
        ],
      ],
    );
  }

  Widget _persona(FilaAsistente f, bool caza) {
    final d = f.datos;
    final faltan = [
      if (d.documento.isEmpty) 'DNI',
      if (caza && d.licencia.isEmpty) 'licencia',
      if (caza && d.seguro.isEmpty) 'seguro',
    ];
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Paleta.linea))),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.nombre.isEmpty ? 'Sin nombre, viene con ${f.cliente}' : d.nombre, style: Textos.fuerte),
                if (f.puesto.isNotEmpty) Text('Puesto ${f.puesto}'),
                if (d.documento.isNotEmpty) Text('DNI ${d.documento}', style: Textos.suave),
                if (d.licencia.isNotEmpty) Text('Licencia ${d.licencia}', style: Textos.suave),
                if (d.seguro.isNotEmpty) Text('Seguro ${d.seguro}', style: Textos.suave),
                if (faltan.isNotEmpty)
                  Text('Falta: ${faltan.join(', ')}', style: Textos.suave.copyWith(color: Paleta.naranjaOscuro)),
                if (f.debe != null)
                  Text('${f.cliente} debe ${euros(f.debe!)}', style: Textos.suave.copyWith(color: Paleta.ambar)),
              ],
            ),
          ),
          if (f.telefono.isNotEmpty)
            IconButton(
              tooltip: 'Llamar a ${f.cliente}',
              onPressed: () => llamar(context, f.telefono),
              icon: const Icon(Iconos.telefono, size: 22),
            ),
        ],
      ),
    );
  }
}

class _SorteoSheet extends StatefulWidget {
  final int personas;
  final bool repetir;
  final Future<ListaAsistentes> Function(List<String> puestos) sortear;
  const _SorteoSheet({required this.personas, required this.repetir, required this.sortear});

  @override
  State<_SorteoSheet> createState() => _SorteoSheetState();
}

class _SorteoSheetState extends State<_SorteoSheet> {
  late final _puestos = TextEditingController(text: [for (var i = 1; i <= widget.personas; i++) '$i'].join('\n'));
  bool _sorteando = false;
  String? _error;

  @override
  void dispose() {
    _puestos.dispose();
    super.dispose();
  }

  Future<void> _sortear() async {
    final puestos = [for (final p in _puestos.text.split('\n')) if (p.trim().isNotEmpty) p.trim()];
    setState(() { _sorteando = true; _error = null; });
    try {
      final lista = await widget.sortear(puestos);
      if (mounted) Navigator.pop(context, lista);
    } catch (e) {
      if (mounted) setState(() { _sorteando = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: widget.repetir ? 'Repetir sorteo' : 'Sortear puestos',
        subtitulo: 'Se reparte un puesto al azar a cada persona y cada cliente ve el suyo en su reserva.'
            '${widget.repetir ? ' El sorteo anterior se pierde.' : ''}',
        children: [
          TextField(
            controller: _puestos,
            minLines: 5,
            maxLines: 9,
            decoration: InputDecoration(
              labelText: 'Puestos, uno por línea',
              alignLabelWithHint: true,
              helperText: 'Hay ${contar(widget.personas, 'persona')}. Puedes escribir la armada: Traviesa 1, Cierre 3.',
              helperMaxLines: 3,
            ),
          ),
          const SizedBox(height: 16),
          if (_error != null) ...[Text(_error!, style: Textos.error), const SizedBox(height: 12)],
          BotonEnviar(texto: 'Sortear', cargando: _sorteando, onTap: _sortear),
        ],
      );
}
