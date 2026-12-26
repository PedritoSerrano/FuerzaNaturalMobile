import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/models/asistente_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/reservas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

/// Datos de cada persona que viene con la reserva. Se puede guardar a medias.
class QuienVieneSheet extends StatefulWidget {
  final ReservaModel reserva;
  final ReservasRepository? repo;
  const QuienVieneSheet({super.key, required this.reserva, this.repo});

  @override
  State<QuienVieneSheet> createState() => _QuienVieneSheetState();
}

class _QuienVieneSheetState extends State<QuienVieneSheet> {
  late final List<List<TextEditingController>> _personas = List.generate(widget.reserva.numeroPersonas, (i) {
    final guardados = widget.reserva.asistentes;
    final a = i < guardados.length ? guardados[i] : const Asistente();
    return [
      for (final texto in [a.nombre, a.documento, a.licencia, a.seguro]) TextEditingController(text: texto),
    ];
  });
  bool _guardando = false;
  String? _error;

  @override
  void dispose() {
    for (final campos in _personas) {
      for (final c in campos) {
        c.dispose();
      }
    }
    super.dispose();
  }

  Future<void> _guardar() async {
    final asistentes = [
      for (final [nombre, documento, licencia, seguro] in _personas)
        Asistente(
          nombre: nombre.text.trim(),
          documento: documento.text.trim(),
          licencia: licencia.text.trim(),
          seguro: seguro.text.trim(),
        ),
    ].where((a) => !a.vacio).toList();
    if (asistentes.any((a) => a.nombre.isEmpty)) {
      setState(() => _error = 'Escribe el nombre de cada persona.');
      return;
    }
    setState(() {
      _guardando = true;
      _error = null;
    });
    try {
      await (widget.repo ?? ReservasRepository()).guardarAsistentes(widget.reserva.id, asistentes);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _guardando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Quién viene',
        subtitulo: 'Se guardan cifrados, solo los ve quien organiza la jornada y se borran al cabo de un año. '
            'Puedes dejar algo en blanco y volver más tarde.',
        children: [
          for (final (i, [nombre, documento, licencia, seguro]) in _personas.indexed) ...[
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 10, bottom: 14),
              child: Text('Persona ${i + 1}', style: Textos.fuerte),
            ),
            CampoTexto(etiqueta: 'Nombre y apellidos', controller: nombre),
            CampoTexto(etiqueta: 'DNI o pasaporte', controller: documento),
            if (widget.reserva.caza) ...[
              CampoTexto(etiqueta: 'Licencia de caza', controller: licencia),
              CampoTexto(etiqueta: 'Seguro (compañía y póliza)', controller: seguro),
            ],
          ],
          if (_error != null) ...[Text(_error!, style: Textos.error), const SizedBox(height: 12)],
          BotonEnviar(texto: 'Guardar', cargando: _guardando, onTap: _guardar),
        ],
      );
}
