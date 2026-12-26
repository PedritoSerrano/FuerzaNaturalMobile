import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/config/api_config.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/services/api_service.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/app_error_widget.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';
class MisResenasPage extends StatefulWidget {
  const MisResenasPage({super.key});

  @override
  State<MisResenasPage> createState() => _MisResenasPageState();
}

class _MisResenasPageState extends State<MisResenasPage> {
  final _api = ApiService();
  late Future<List<_ResenaData>> _future;

  @override
  void initState() {
    super.initState();
    _future = _cargar();
  }

  Future<List<_ResenaData>> _cargar() async {
    final response = await _api.get(ApiConfig.misValoraciones);
    final raw = response.data;
    final list = raw is List
        ? raw
        : (raw is Map ? (raw['data'] ?? raw['valoraciones'] ?? []) : []);
    return (list as List)
        .map((e) => _ResenaData.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: const BotonAtras(), title: const Text('Mis reseñas')),
        body: FutureBuilder<List<_ResenaData>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState != ConnectionState.done) return const Cargando();
            if (snap.hasError) {
              return AppErrorWidget(
                mensaje: 'No se han podido cargar tus reseñas.',
                onRetry: () => setState(() => _future = _cargar()),
              );
            }
            final resenas = snap.requireData;
            if (resenas.isEmpty) {
              return const Center(
                child: Vacio(texto: 'Cuando termines una jornada podrás contar qué tal fue.'),
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(margen, 4, margen, 32),
              itemCount: resenas.length,
              separatorBuilder: (_, _) => const Divider(),
              itemBuilder: (_, i) => _FilaResena(resenas[i]),
            );
          },
        ),
      );
}

class _ResenaData {
  final int puntuacion;
  final String? comentario;
  final String fincaNombre;
  final DateTime fecha;

  const _ResenaData({
    required this.puntuacion,
    this.comentario,
    required this.fincaNombre,
    required this.fecha,
  });

  factory _ResenaData.fromJson(Map<String, dynamic> json) {
    final reserva = json['reserva'] as Map<String, dynamic>?;
    final evento  = reserva?['evento'] as Map<String, dynamic>?;
    final finca   = evento?['finca']   as Map<String, dynamic>?;

    final fechaRaw = json['fecha_valoracion'] ?? json['created_at'];
    return _ResenaData(
      puntuacion:  (json['puntuacion'] as num?)?.toInt() ?? 0,
      comentario:  json['comentario'] as String?,
      fincaNombre: (finca?['nombre'] ?? json['finca_nombre'] ?? 'Finca desconocida').toString(),
      fecha: fechaRaw != null
          ? DateTime.tryParse(fechaRaw.toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}

class _FilaResena extends StatelessWidget {
  final _ResenaData resena;
  const _FilaResena(this.resena);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(resena.fincaNombre, style: Textos.fuerte)),
                Estrellas(resena.puntuacion),
              ],
            ),
            Text(fechaCorta(resena.fecha), style: Textos.suave),
            if (resena.comentario?.isNotEmpty ?? false) ...[
              const SizedBox(height: 6),
              Text(resena.comentario!),
            ],
          ],
        ),
      );
}
