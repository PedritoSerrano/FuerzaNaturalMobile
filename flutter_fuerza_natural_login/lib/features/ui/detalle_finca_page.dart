import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fuerza_natural_login/core/config/api_config.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/jornada_model.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/api_service.dart';
import 'package:flutter_fuerza_natural_login/core/services/fincas_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/ui/hoja_reserva.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/mapa.dart';
import 'package:url_launcher/url_launcher.dart';

const iconosServicios = {
  'Alojamiento': Iconos.cama,
  'Guía': Iconos.guia,
  'Guía de caza': Iconos.guia,
  'Transporte': Iconos.coche,
  'Comidas': Iconos.comida,
  'Comidas incluidas': Iconos.comida,
  'Perros de caza': Iconos.perro,
  'Equipamiento': Iconos.mochila,
  'Fotografía': Iconos.camara,
  'Procesado de piezas': Iconos.paquete,
};

class DetalleFincaPage extends StatefulWidget {
  final FincaModel finca;
  const DetalleFincaPage({super.key, required this.finca});

  @override
  State<DetalleFincaPage> createState() => _DetalleFincaPageState();
}

class _DetalleFincaPageState extends State<DetalleFincaPage> {
  late Future<List<JornadaModel>> _jornadas = _pedirJornadas();

  FincaModel get finca => widget.finca;

  Future<List<JornadaModel>> _pedirJornadas() => FincasRepository().getJornadas(finca.id);

  Future<void> _reservar([JornadaModel? jornada]) async {
    final reservada = await abrirHoja<bool>(
      context,
      HojaReserva(finca: finca, jornadas: _jornadas, inicial: jornada),
    );
    if (!mounted || reservada != true) return;
    avisar(context, 'Reserva enviada. La verás en la pestaña Reservas.');
    setState(() => _jornadas = _pedirJornadas());
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: _BarraReserva(finca: finca, alReservar: _reservar),
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 340,
              pinned: true,
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              leadingWidth: 68,
              leading: const Center(child: BotonAtras()),
              flexibleSpace: FlexibleSpaceBar(background: _Fotos(finca.imagenes)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(margen, 22, margen, 36),
              sliver: SliverList.list(children: _contenido()),
            ),
          ],
        ),
      );

  List<Widget> _contenido() => [
        Text(finca.nombre, style: Textos.pantalla),
        const SizedBox(height: 6),
        Row(
          children: [
            Nota(media: finca.valoracion, cuantas: finca.numeroResenas),
            const SizedBox(width: 12),
            Expanded(
              child: Text('${finca.provincia}, ${decimal(finca.superficie)} hectáreas',
                  style: Textos.suave.copyWith(fontSize: 16)),
            ),
          ],
        ),
        const SizedBox(height: 18),
        if (finca.especies.isNotEmpty)
          Linea(
            icono: Iconos.huella,
            texto: enumerar(finca.especies),
            detalle: finca.capacidad > 0
                ? 'Hasta ${contar(finca.capacidad, 'persona')} por jornada'
                : null,
          ),
        if (finca.servicios.isNotEmpty)
          Linea(
            icono: iconosServicios[finca.servicios.first] ?? Iconos.hecho,
            texto: enumerar(finca.servicios),
            detalle: 'Incluido en el precio',
          ),
        if (finca.descripcion.isNotEmpty) ...[
          const Divider(),
          const SizedBox(height: 18),
          Text(finca.descripcion, style: const TextStyle(height: 1.5)),
        ],
        Seccion(
          titulo: 'Próximas jornadas',
          child: _Jornadas(
            jornadas: _jornadas,
            alElegir: _reservar,
            alReintentar: () => setState(() => _jornadas = _pedirJornadas()),
          ),
        ),
        ContactoOrganizador(fincaId: finca.id),
        Seccion(titulo: 'Dónde está', child: _Situacion(finca)),
        if (finca.normas.isNotEmpty)
          Seccion(
            titulo: 'Antes de ir',
            child: Column(
              children: [for (final n in finca.normas) Linea(icono: Iconos.norma, texto: n)],
            ),
          ),
        Seccion(titulo: 'Reseñas', child: _Resenas(fincaId: finca.id)),
      ];
}

/// El listado no trae al organizador: se pide aparte. Si falla no se enseña nada, porque la ficha sirve igual.
class ContactoOrganizador extends StatefulWidget {
  final String fincaId;
  final FincasRepository? repo;
  const ContactoOrganizador({super.key, required this.fincaId, this.repo});

  @override
  State<ContactoOrganizador> createState() => _ContactoOrganizadorState();
}

class _ContactoOrganizadorState extends State<ContactoOrganizador> {
  late final _finca = (widget.repo ?? FincasRepository()).getFinca(widget.fincaId);

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _finca,
        builder: (context, snap) {
          final finca = snap.data;
          if (finca == null || finca.organizador.isEmpty) return const SizedBox.shrink();
          return Seccion(
            titulo: 'Quién organiza',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(finca.organizador),
                if (finca.whatsapp.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => escribirWhatsapp(
                      context,
                      finca.whatsapp,
                      'Hola, quería preguntarte por ${finca.nombre}.\n${ApiConfig.webUrl}/finca/${finca.id}',
                    ),
                    icon: const Icon(Iconos.whatsapp, size: 20),
                    label: const Text('Preguntar por WhatsApp'),
                  ),
                ],
              ],
            ),
          );
        },
      );
}

class _BarraReserva extends StatelessWidget {
  final FincaModel finca;
  final VoidCallback alReservar;
  const _BarraReserva({required this.finca, required this.alReservar});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Paleta.linea)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: margen, vertical: 12),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(euros(finca.precioDia), style: Textos.seccion),
                      const Text('por persona', style: Textos.suave),
                    ],
                  ),
                ),
                ElevatedButton(onPressed: alReservar, child: const Text('Elegir fecha')),
              ],
            ),
          ),
        ),
      );
}

class _Fotos extends StatefulWidget {
  final List<String> fotos;
  const _Fotos(this.fotos);

  @override
  State<_Fotos> createState() => _FotosState();
}

class _FotosState extends State<_Fotos> {
  int _actual = 0;

  @override
  Widget build(BuildContext context) {
    final total = widget.fotos.length;
    if (total == 0) return const FotoFinca(url: null);
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          itemCount: total,
          onPageChanged: (i) => setState(() => _actual = i),
          itemBuilder: (_, i) => FotoFinca(url: widget.fotos[i]),
        ),
        if (total > 1)
          Positioned(
            right: 16,
            bottom: 14,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: const Color(0xB3000000),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                '${_actual + 1} de $total',
                style: const TextStyle(fontSize: 14, color: Colors.white),
              ),
            ),
          ),
      ],
    );
  }
}

class _Jornadas extends StatelessWidget {
  final Future<List<JornadaModel>> jornadas;
  final ValueChanged<JornadaModel> alElegir;
  final VoidCallback alReintentar;
  const _Jornadas({required this.jornadas, required this.alElegir, required this.alReintentar});

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: jornadas,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Cargando();
          if (snap.hasError) {
            return _FalloDeCarga('No se han podido cargar las jornadas.', alReintentar);
          }
          final lista = snap.requireData;
          if (lista.isEmpty) {
            return const Text(
              'No hay ninguna abierta ahora. Puedes proponer un día desde “Elegir fecha”.',
              style: Textos.suave,
            );
          }
          return Column(
            children: [
              for (final j in lista)
                InkWell(
                  onTap: j.completa ? null : () => alElegir(j),
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    decoration:
                        const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
                    child: Row(
                      children: [
                        Punto(Paleta.jornada(j.tipo), lado: 11),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${ReservaModel.tipoLabel(j.tipo)}, ${fechaLarga(j.fecha)}'),
                              if (j.ficha.cupo.isNotEmpty) Text(j.ficha.cupo),
                              Text(j.plazas, style: Textos.suave),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          euros(j.precio),
                          style: Textos.fuerte
                              .copyWith(color: j.completa ? Paleta.tinta2 : Paleta.tinta),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
}

class _FalloDeCarga extends StatelessWidget {
  final String texto;
  final VoidCallback alReintentar;
  const _FalloDeCarga(this.texto, this.alReintentar);

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(texto, style: Textos.suave),
          const SizedBox(height: 10),
          OutlinedButton(onPressed: alReintentar, child: const Text('Reintentar')),
        ],
      );
}

class _Situacion extends StatelessWidget {
  final FincaModel finca;
  const _Situacion(this.finca);

  String get _lugar => [finca.localidad, finca.provincia, finca.pais]
      .where((e) => e != null && e.isNotEmpty)
      .join(', ');

  Future<void> _abrirMapas(BuildContext context) async {
    final punto = finca.punto;
    final uri = Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': punto == null ? _lugar : '${punto.latitude},${punto.longitude}',
    });
    final abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!abierto && context.mounted) avisar(context, 'No se ha podido abrir el mapa.', error: true);
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (finca.punto case final punto?) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                height: 240,
                // Fijo, para que no atrape el dedo al desplazar la página.
                child: Mapa(
                  puntos: [punto],
                  marcas: [marca(punto, 'Finca', elegida: true)],
                  zoom: 14,
                  fijo: true,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(_lugar),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => _abrirMapas(context),
            icon: const Icon(Iconos.fuera, size: 18),
            label: const Text('Cómo llegar'),
          ),
        ],
      );
}

class _Resena {
  final int puntuacion;
  final String comentario;
  final String autor;
  final DateTime? fecha;

  _Resena.fromJson(Map<String, dynamic> j)
      : puntuacion = (j['puntuacion'] as num?)?.toInt() ?? 0,
        comentario = j['comentario']?.toString() ?? '',
        autor = j['usuario_nombre']?.toString() ?? 'Anónimo',
        fecha = DateTime.tryParse('${j['fecha_valoracion'] ?? j['created_at']}');
}

class _Resenas extends StatefulWidget {
  final String fincaId;
  const _Resenas({required this.fincaId});

  @override
  State<_Resenas> createState() => _ResenasState();
}

class _ResenasState extends State<_Resenas> {
  late Future<List<_Resena>> _resenas = _cargar();

  Future<List<_Resena>> _cargar() async {
    final datos = (await ApiService().get(ApiConfig.fincaResenas(widget.fincaId))).data;
    final lista = datos is Map ? datos['data'] ?? [] : datos;
    return [for (final r in lista as List) _Resena.fromJson(r as Map<String, dynamic>)];
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: _resenas,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Cargando();
          if (snap.hasError) {
            return _FalloDeCarga('No se han podido cargar las reseñas.',
                () => setState(() => _resenas = _cargar()));
          }
          if (snap.requireData.isEmpty) {
            return const Text('Nadie ha dejado una reseña todavía.', style: Textos.suave);
          }
          return Column(
            children: [
              for (final r in snap.requireData)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  decoration:
                      const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(r.autor, style: Textos.fuerte)),
                          Estrellas(r.puntuacion),
                        ],
                      ),
                      if (r.fecha != null) Text(fechaCorta(r.fecha!), style: Textos.suave),
                      if (r.comentario.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.comentario),
                      ],
                    ],
                  ),
                ),
            ],
          );
        },
      );
}
