import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dia_de_monte/core/config/api_config.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/fincas_repository.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/ui/hoja_reserva.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';
import 'package:dia_de_monte/features/ui/widgets/mapa.dart';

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

  /// El día desde el que se ha llegado: sale ya elegido.
  final JornadaModel? inicial;
  final FincasRepository? repo;
  const DetalleFincaPage({super.key, required this.finca, this.inicial, this.repo});

  @override
  State<DetalleFincaPage> createState() => _DetalleFincaPageState();
}

class _DetalleFincaPageState extends State<DetalleFincaPage> {
  late final _repo = widget.repo ?? FincasRepository();
  late Future<List<JornadaModel>> _jornadas;

  /// Nulo mientras no han llegado.
  List<JornadaModel>? _lista;
  late JornadaModel? _elegida = widget.inicial;

  FincaModel get finca => widget.finca;

  @override
  void initState() {
    super.initState();
    _pedirJornadas();
  }

  void _pedirJornadas() {
    _jornadas = _repo.getJornadas(finca.id);
    _jornadas.then<void>((lista) {
      if (!mounted) return;
      setState(() {
        _lista = lista;
        final libres = lista.where((j) => !j.completa);
        _elegida = libres.where((j) => j.fecha == _elegida?.fecha && j.tipo == _elegida?.tipo).firstOrNull ??
            libres.firstOrNull;
      });
    }, onError: (_) {
      // El fallo lo enseña la lista. Aun así se puede proponer un día.
      if (mounted) setState(() => _lista = const []);
    });
  }

  Future<void> _reservar(JornadaModel? jornada) async {
    final reservada = await abrirHoja<bool>(
      context,
      HojaReserva(finca: finca, jornadas: _jornadas, inicial: jornada),
    );
    if (!mounted || reservada != true) return;
    avisar(context, 'Reserva enviada. La verás en la pestaña Reservas.');
    setState(_pedirJornadas);
  }

  Future<void> _copiarEnlace() async {
    await Clipboard.setData(ClipboardData(text: '${ApiConfig.webUrl}/finca/${finca.id}'));
    if (mounted) avisar(context, 'Enlace copiado. Pégalo donde quieras compartirlo.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        bottomNavigationBar: _BarraReserva(
          finca: finca,
          cargando: _lista == null && _elegida == null,
          elegida: _elegida,
          alReservar: () => _reservar(_elegida),
        ),
        body: CustomScrollView(
          slivers: [
            SliverAppBar(
              expandedHeight: 270,
              pinned: true,
              systemOverlayStyle: SystemUiOverlayStyle.dark,
              leadingWidth: 68,
              leading: const Center(child: BotonAtras()),
              actions: [
                IconButton(
                  onPressed: _copiarEnlace,
                  tooltip: 'Copiar el enlace para compartir',
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: Paleta.tinta,
                    minimumSize: const Size(44, 44),
                  ),
                  icon: const Icon(Iconos.compartir, size: 21),
                ),
                const SizedBox(width: 12),
              ],
              flexibleSpace: FlexibleSpaceBar(background: _Fotos(finca.imagenes)),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(margen, 20, margen, 36),
              sliver: SliverList.list(children: _contenido()),
            ),
          ],
        ),
      );

  List<Widget> _contenido() => [
        Text(finca.nombre, style: Textos.pantalla),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          children: [
            if (finca.numeroResenas > 0) Nota(media: finca.valoracion, cuantas: finca.numeroResenas),
            Text('${finca.provincia}, ${decimal(finca.superficie)} hectáreas',
                style: Textos.suave.copyWith(fontSize: 16)),
          ],
        ),
        const SizedBox(height: 26),
        Text('¿Qué día vienes?', style: Textos.seccion),
        const SizedBox(height: 4),
        _Jornadas(
          jornadas: _jornadas,
          elegida: _elegida,
          admitePeticiones: finca.admitePeticiones,
          alElegir: (j) => setState(() => _elegida = j),
          alReintentar: () => setState(_pedirJornadas),
        ),
        if (finca.admitePeticiones && _elegida != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () => _reservar(null),
              child: const Text('Proponer otro día'),
            ),
          ),
        Seccion(
          titulo: 'La finca',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (finca.descripcion.isNotEmpty) ...[
                Text(finca.descripcion, style: const TextStyle(height: 1.5)),
                const SizedBox(height: 16),
              ],
              if (finca.especies.isNotEmpty)
                Linea(
                  icono: Iconos.huella,
                  texto: enumerar(finca.especies),
                  detalle:
                      finca.capacidad > 0 ? 'Hasta ${contar(finca.capacidad, 'persona')} por jornada' : null,
                ),
              if (finca.servicios.isNotEmpty)
                Linea(
                  icono: iconosServicios[finca.servicios.first] ?? Iconos.hecho,
                  texto: enumerar(finca.servicios),
                  detalle: 'Incluido en el precio',
                ),
            ],
          ),
        ),
        ContactoOrganizador(fincaId: finca.id, repo: widget.repo),
        Seccion(titulo: 'Dónde está', child: _Situacion(finca)),
        if (finca.normas.isNotEmpty)
          Seccion(
            titulo: 'Antes de ir',
            child: Column(
              children: [for (final n in finca.normas) Linea(icono: Iconos.norma, texto: n)],
            ),
          ),
        Seccion(titulo: 'Reseñas', child: _Resenas(fincaId: finca.id, repo: _repo)),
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
  final bool cargando;
  final JornadaModel? elegida;
  final VoidCallback alReservar;
  const _BarraReserva({
    required this.finca,
    required this.cargando,
    required this.elegida,
    required this.alReservar,
  });

  @override
  Widget build(BuildContext context) {
    final sePuede = !cargando && (elegida != null || finca.admitePeticiones);
    final precio = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(euros(elegida?.precio ?? finca.precioDia), style: Textos.seccion),
        Text(elegida == null ? 'por persona' : mayuscula(fechaLarga(elegida!.fecha)), style: Textos.suave),
      ],
    );
    final boton = ElevatedButton(
      onPressed: sePuede ? alReservar : null,
      child: Text(cargando || elegida != null
          ? 'Pedir reserva'
          : (finca.admitePeticiones ? 'Proponer un día' : 'Sin plazas')),
    );
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Paleta.linea)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: margen, vertical: 12),
          // Con la letra muy grande no caben uno al lado del otro.
          child: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [precio, const SizedBox(height: 8), boton],
                )
              : Row(children: [Expanded(child: precio), const SizedBox(width: 12), boton]),
        ),
      ),
    );
  }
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

class _Jornadas extends StatefulWidget {
  final Future<List<JornadaModel>> jornadas;
  final JornadaModel? elegida;
  final bool admitePeticiones;
  final ValueChanged<JornadaModel> alElegir;
  final VoidCallback alReintentar;
  const _Jornadas({
    required this.jornadas,
    required this.elegida,
    required this.admitePeticiones,
    required this.alElegir,
    required this.alReintentar,
  });

  @override
  State<_Jornadas> createState() => _JornadasState();
}

class _JornadasState extends State<_Jornadas> {
  static const _aLaVista = 4;
  bool _todas = false;

  @override
  Widget build(BuildContext context) => FutureBuilder(
        future: widget.jornadas,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) return const Cargando();
          if (snap.hasError) {
            return _FalloDeCarga('No se han podido cargar las jornadas.', widget.alReintentar);
          }
          final lista = snap.requireData;
          if (lista.isEmpty) {
            return Text(
              widget.admitePeticiones
                  ? 'No hay ninguna jornada abierta ahora. Puedes proponer tú el día.'
                  : 'No hay ninguna jornada abierta ahora.',
              style: Textos.suave,
            );
          }
          // La elegida se ve siempre, aunque sea de las últimas.
          final corta = !_todas && lista.length > _aLaVista && lista.indexWhere(_esElegida) < _aLaVista;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final j in corta ? lista.take(_aLaVista) : lista)
                _OpcionJornada(jornada: j, elegida: _esElegida(j), alPulsar: () => widget.alElegir(j)),
              if (corta)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    onPressed: () => setState(() => _todas = true),
                    child: Text('Ver las ${lista.length} jornadas'),
                  ),
                ),
            ],
          );
        },
      );

  bool _esElegida(JornadaModel j) => j.fecha == widget.elegida?.fecha && j.tipo == widget.elegida?.tipo;
}

class _OpcionJornada extends StatelessWidget {
  final JornadaModel jornada;
  final bool elegida;
  final VoidCallback alPulsar;
  const _OpcionJornada({required this.jornada, required this.elegida, required this.alPulsar});

  @override
  Widget build(BuildContext context) {
    final j = jornada;
    final apagado = j.completa ? const TextStyle(color: Paleta.tinta2) : null;
    final detalle = [
      j.resumen,
      switch (j.ficha.terreno) { 'abierto' => 'terreno abierto', 'cercado' => 'terreno cercado', _ => '' },
    ].where((t) => t.isNotEmpty).join(', ');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: elegida,
        enabled: !j.completa,
        child: Material(
          color: j.completa ? Paleta.suave : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: elegida ? Paleta.tinta : (j.completa ? Paleta.linea : Paleta.borde),
              width: elegida ? 2 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: j.completa ? null : alPulsar,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Dia(j.fecha, debajo: mesCorto(j.fecha)),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          spacing: 12,
                          children: [
                            Text('${ReservaModel.tipoLabel(j.tipo)}, ${diaSemana(j.fecha)}',
                                style: Textos.fuerte.copyWith(fontSize: 17).merge(apagado)),
                            Text(euros(j.precio), style: Textos.fuerte.merge(apagado)),
                          ],
                        ),
                        if (detalle.isNotEmpty) Text(mayuscula(detalle), style: Textos.suave),
                        if (j.ficha.incluye.isNotEmpty) Text(j.ficha.incluye, style: Textos.suave),
                        Text(j.plazas, style: j.plazasLibres == 1 ? Textos.urgente : Textos.suave),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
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
            onPressed: () => comoLlegar(context, finca.punto, _lugar),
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
  final FincasRepository repo;
  const _Resenas({required this.fincaId, required this.repo});

  @override
  State<_Resenas> createState() => _ResenasState();
}

class _ResenasState extends State<_Resenas> {
  late Future<List<_Resena>> _resenas = _cargar();

  Future<List<_Resena>> _cargar() async =>
      [for (final r in await widget.repo.getResenas(widget.fincaId)) _Resena.fromJson(r)];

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
