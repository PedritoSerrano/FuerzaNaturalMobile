import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/bloc/explorar/explorar_bloc.dart';
import 'package:dia_de_monte/features/ui/detalle_finca_page.dart';
import 'package:dia_de_monte/features/ui/widgets/acceso.dart';
import 'package:dia_de_monte/features/ui/widgets/app_error_widget.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';
import 'package:dia_de_monte/features/ui/widgets/mapa.dart';

class ExplorarPage extends StatefulWidget {
  const ExplorarPage({super.key});

  @override
  State<ExplorarPage> createState() => _ExplorarPageState();
}

class _ExplorarPageState extends State<ExplorarPage> {
  final _buscador = TextEditingController();
  bool _enMapa = false;

  @override
  void dispose() {
    _buscador.dispose();
    super.dispose();
  }

  void _filtrar(Filtros Function(Filtros) cambiar) =>
      context.read<ExplorarBloc>().add(ExplorarFiltrosChanged(cambiar));

  void _quitarFiltros() {
    _buscador.clear();
    _filtrar((_) => const Filtros());
  }

  Future<void> _recargar() {
    final bloc = context.read<ExplorarBloc>()..add(const ExplorarLoadRequested());
    return bloc.stream.firstWhere((s) => s is! ExplorarLoading);
  }

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: BlocBuilder<ExplorarBloc, ExplorarState>(
            builder: (context, state) => SafeArea(
              bottom: false,
              child: Column(
                children: [
                  _cabecera(state is ExplorarLoaded ? state.filtros : const Filtros()),
                  Expanded(
                    child: switch (state) {
                      ExplorarLoaded() => _contenido(state),
                      ExplorarError(:final mensaje) => AppErrorWidget(
                          mensaje: mensaje,
                          onRetry: () =>
                              context.read<ExplorarBloc>().add(const ExplorarLoadRequested()),
                        ),
                      _ => const Cargando(),
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _cabecera(Filtros filtros) {
    OutlineInputBorder borde(Color color, [double ancho = 1]) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(28),
          borderSide: BorderSide(color: color, width: ancho),
        );
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 8, margen, 0),
          child: Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Image.asset('assets/dia_de_monte_horizontal.png', height: 29, semanticLabel: 'Día de Monte'),
                ),
              ),
              const SizedBox(width: 12),
              OutlinedButton.icon(
                onPressed: () => setState(() => _enMapa = !_enMapa),
                icon: Icon(_enMapa ? Iconos.lista : Iconos.mapa, size: 20),
                label: Text(_enMapa ? 'Lista' : 'Mapa'),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(margen, 10, margen, 2),
          child: TextField(
            controller: _buscador,
            textInputAction: TextInputAction.search,
            onChanged: (v) => _filtrar((f) => f.conTexto(v)),
            decoration: InputDecoration(
              hintText: 'Finca, provincia o especie',
              prefixIcon: const Padding(
                padding: EdgeInsets.only(left: 6),
                child: Icon(Iconos.buscar, size: 21, color: Paleta.tinta),
              ),
              enabledBorder: borde(Paleta.borde),
              focusedBorder: borde(Paleta.tinta, 2),
              suffixIcon: Padding(
                padding: const EdgeInsets.only(right: 4),
                child: IconButton(
                  tooltip: filtros.hayHoja ? 'Filtros, hay alguno puesto' : 'Filtros',
                  onPressed: () => abrirHoja(
                    context,
                    _HojaFiltros(filtros: filtros, alAplicar: _filtrar),
                  ),
                  icon: Badge(
                    isLabelVisible: filtros.hayHoja,
                    backgroundColor: Paleta.naranja,
                    smallSize: 9,
                    child: const Icon(Iconos.filtros, size: 22, color: Paleta.tinta),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(
          width: double.infinity,
          child: Pestanas<TipoReserva?>(
            opciones: const [
              (null, 'Todas'),
              (TipoReserva.monteria, 'Montería'),
              (TipoReserva.rececho, 'Rececho'),
              (TipoReserva.visita, 'Visitas'),
            ],
            elegida: filtros.tipo,
            alElegir: (tipo) => _filtrar((f) => f.conTipo(tipo)),
          ),
        ),
      ],
    );
  }

  Widget _contenido(ExplorarLoaded state) {
    final fincas = state.mostradas;
    if (fincas.isEmpty) {
      return Center(
        child: state.filtros.hay
            ? Vacio(
                texto: 'Nada coincide con lo que buscas.',
                accion: OutlinedButton(
                  onPressed: _quitarFiltros,
                  child: const Text('Quitar los filtros'),
                ),
              )
            : const Vacio(
                texto: 'Todavía no hay fincas para reservar.\nLas tuyas están en Perfil, en Mis fincas.',
              ),
      );
    }
    if (_enMapa) {
      return _MapaFincas(
        // Al cambiar los resultados el mapa se vuelve a encuadrar.
        key: ValueKey(fincas.map((f) => f.id).join(',')),
        fincas: fincas,
      );
    }
    final filas = _filas(state);
    return RefreshIndicator(
      color: Paleta.tinta,
      onRefresh: _recargar,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(margen, 0, margen, 28),
        itemCount: filas.length,
        itemBuilder: (_, i) => filas[i],
      ),
    );
  }

  /// Los días por meses y, al final, las fincas que no tienen ninguno abierto.
  List<Widget> _filas(ExplorarLoaded state) {
    final meses = <DateTime, List<(JornadaModel, FincaModel)>>{};
    for (final abierta in state.abiertas) {
      final fecha = abierta.$1.fecha;
      meses.putIfAbsent(DateTime(fecha.year, fecha.month), () => []).add(abierta);
    }
    return [
      for (final MapEntry(key: mes, value: dias) in meses.entries) ...[
        _Encabezado(mesYAno(mes), '${contar(dias.length, 'jornada')} con plaza'),
        for (final (jornada, finca) in dias) _FilaJornada(jornada: jornada, finca: finca),
      ],
      if (state.sinDia.isNotEmpty) ...[
        _Encabezado('Más fincas', state.filtros.hay ? 'Sin jornada que coincida' : 'Sin jornada con plaza'),
        for (final finca in state.sinDia) _FilaFinca(finca: finca),
      ],
    ];
  }
}

void _abrir(BuildContext context, FincaModel finca, [JornadaModel? jornada]) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => DetalleFincaPage(finca: finca, inicial: jornada)),
    );

class _Encabezado extends StatelessWidget {
  final String titulo;
  final String detalle;
  const _Encabezado(this.titulo, this.detalle);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 12),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [Text(titulo, style: Textos.seccion), Text(detalle, style: Textos.suave)],
        ),
      );
}

class _FilaJornada extends StatelessWidget {
  final JornadaModel jornada;
  final FincaModel finca;
  const _FilaJornada({required this.jornada, required this.finca});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _abrir(context, finca, jornada),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Dia(jornada.fecha, debajo: diaCorto(jornada.fecha), letra: 34),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: AspectRatio(aspectRatio: 15 / 7, child: FotoFinca(url: finca.imageUrl)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: Text(jornada.titulo, style: Textos.fuerte.copyWith(fontSize: 17))),
                        const SizedBox(width: 12),
                        Text(euros(jornada.precio), style: Textos.fuerte),
                      ],
                    ),
                    Text('${finca.nombre}, ${finca.provincia}', style: Textos.suave),
                    Text.rich(
                      TextSpan(children: [
                        if (jornada.resumen.isNotEmpty) TextSpan(text: '${jornada.resumen}. '),
                        TextSpan(text: jornada.plazas, style: jornada.plazasLibres == 1 ? Textos.urgente : null),
                      ]),
                      style: Textos.suave,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

class _FilaFinca extends StatelessWidget {
  final FincaModel finca;
  const _FilaFinca({required this.finca});

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _abrir(context, finca),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox.square(dimension: 84, child: FotoFinca(url: finca.imageUrl)),
              ),
              const SizedBox(width: 14),
              Expanded(child: _Datos(finca: finca, conEspecies: true)),
            ],
          ),
        ),
      );
}

class _Datos extends StatelessWidget {
  final FincaModel finca;
  final bool conEspecies;
  const _Datos({required this.finca, this.conEspecies = false});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(finca.nombre, style: Textos.fuerte.copyWith(fontSize: 17))),
              if (finca.numeroResenas > 0) ...[
                const SizedBox(width: 12),
                Nota(media: finca.valoracion, cuantas: finca.numeroResenas),
              ],
            ],
          ),
          Text(
            [
              finca.provincia,
              if (conEspecies && finca.especies.isNotEmpty) enumerar(finca.especies),
            ].join('. '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: Textos.suave,
          ),
          Text.rich(TextSpan(children: [
            TextSpan(text: euros(finca.precioDia), style: Textos.fuerte),
            const TextSpan(text: ' por persona'),
          ])),
        ],
      );
}

class _MapaFincas extends StatefulWidget {
  final List<FincaModel> fincas;
  const _MapaFincas({super.key, required this.fincas});

  @override
  State<_MapaFincas> createState() => _MapaFincasState();
}

class _MapaFincasState extends State<_MapaFincas> {
  late FincaModel? _elegida = _situadas.firstOrNull;

  List<FincaModel> get _situadas => widget.fincas.where((f) => f.punto != null).toList();

  @override
  Widget build(BuildContext context) {
    final situadas = _situadas;
    final sinSituar = widget.fincas.length - situadas.length;
    // La elegida se pinta la última para que quede por encima de sus vecinas.
    final orden = [...situadas.where((f) => f != _elegida), ?_elegida];

    return Stack(
      children: [
        Positioned.fill(
          child: Mapa(
            puntos: [for (final f in situadas) f.punto!],
            margenes: const EdgeInsets.fromLTRB(56, 70, 56, 150),
            marcas: [
              for (final f in orden)
                marca(
                  f.punto!,
                  euros(f.precioDia),
                  leer: '${f.nombre}, ${euros(f.precioDia)}',
                  elegida: f == _elegida,
                  alPulsar: () => setState(() => _elegida = f),
                ),
            ],
          ),
        ),
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_elegida case final finca?)
                Material(
                  color: Colors.white,
                  elevation: 3,
                  borderRadius: BorderRadius.circular(14),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => _abrir(context, finca),
                    child: Row(
                      children: [
                        SizedBox(width: 112, height: 104, child: FotoFinca(url: finca.imageUrl)),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            child: _Datos(finca: finca),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              if (sinSituar > 0)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  color: Colors.white,
                  child: Text(
                    '${contar(sinSituar, 'finca')} sin situar en el mapa: '
                    '${sinSituar == 1 ? 'está' : 'están'} en la lista.',
                    style: Textos.suave,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HojaFiltros extends StatefulWidget {
  final Filtros filtros;
  final void Function(Filtros Function(Filtros)) alAplicar;
  const _HojaFiltros({required this.filtros, required this.alAplicar});

  @override
  State<_HojaFiltros> createState() => _HojaFiltrosState();
}

class _HojaFiltrosState extends State<_HojaFiltros> {
  static const _precioTope = 2000.0;
  static const _superficieTope = 1500.0;

  late final _provincia = TextEditingController(text: widget.filtros.provincia);
  late double _precio = widget.filtros.maxPrecio ?? _precioTope;
  late double _superficie = widget.filtros.minSuperficie ?? 0;

  @override
  void dispose() {
    _provincia.dispose();
    super.dispose();
  }

  void _aplicar(Filtros Function(Filtros) cambiar) {
    widget.alAplicar(cambiar);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Filtros',
        children: [
          CampoTexto(etiqueta: 'Provincia o comunidad', controller: _provincia),
          _ajuste(
            'Precio máximo',
            _precio >= _precioTope ? 'Sin límite' : euros(_precio),
            Slider(
              value: _precio,
              max: _precioTope,
              divisions: 40,
              label: euros(_precio),
              onChanged: (v) => setState(() => _precio = v),
            ),
          ),
          _ajuste(
            'Superficie mínima',
            _superficie <= 0 ? 'Cualquiera' : '${decimal(_superficie)} ha',
            Slider(
              value: _superficie,
              max: _superficieTope,
              divisions: 30,
              label: '${decimal(_superficie)} ha',
              onChanged: (v) => setState(() => _superficie = v),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              TextButton(
                onPressed: () => _aplicar((f) => f.conHoja()),
                child: const Text('Quitar filtros'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => _aplicar((f) => f.conHoja(
                        provincia: _provincia.text.trim(),
                        maxPrecio: _precio >= _precioTope ? null : _precio,
                        minSuperficie: _superficie <= 0 ? null : _superficie,
                      )),
                  child: const Text('Aplicar'),
                ),
              ),
            ],
          ),
        ],
      );

  Widget _ajuste(String titulo, String valor, Widget control) => Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(titulo, style: Textos.fuerte)),
              Text(valor),
            ],
          ),
          control,
        ],
      );
}
