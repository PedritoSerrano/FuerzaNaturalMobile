import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/fotos.dart';
import 'package:flutter_fuerza_natural_login/core/models/finca_model.dart';
import 'package:flutter_fuerza_natural_login/core/services/mock_data_service.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/publicar_finca/publicar_finca_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/detalle_finca_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/mapa.dart';
import 'package:image_picker/image_picker.dart';

class PublicarFincaPage extends StatelessWidget {
  /// Si se da, se edita en lugar de publicar una nueva.
  final FincaModel? finca;
  const PublicarFincaPage({super.key, this.finca});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => finca != null ? PublicarFincaBloc.editar(finca!) : PublicarFincaBloc(),
        child: _Asistente(editando: finca != null),
      );
}

class _Asistente extends StatelessWidget {
  final bool editando;
  const _Asistente({required this.editando});

  @override
  Widget build(BuildContext context) => BlocConsumer<PublicarFincaBloc, PublicarFincaState>(
        listener: (context, state) {
          if (state.publicada) {
            Navigator.pop(context);
            avisar(context, editando ? 'Finca actualizada.' : 'Finca publicada.');
          } else if (state.error != null) {
            avisar(context, state.error!, error: true);
          }
        },
        builder: (context, state) {
          final bloc = context.read<PublicarFincaBloc>();
          return PopScope(
            // El gesto de volver retrocede un paso en lugar de perder lo escrito.
            canPop: state.paso == 0 || state.publicada,
            onPopInvokedWithResult: (salio, _) {
              if (!salio) bloc.add(const PublicarFincaAnteriorPaso());
            },
            child: Scaffold(
              appBar: AppBar(
                leading: IconButton(
                  tooltip: 'Volver',
                  onPressed: () => Navigator.maybePop(context),
                  icon: const Icon(Iconos.atras, size: 21),
                ),
                title: Text(editando ? 'Editar finca' : 'Publicar finca'),
                actions: [
                  Text('${state.paso + 1} de ${PublicarFincaState.totalPasos}', style: Textos.suave),
                  const SizedBox(width: margen),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(3),
                  child: TweenAnimationBuilder(
                    tween: Tween(end: (state.paso + 1) / PublicarFincaState.totalPasos),
                    duration: const Duration(milliseconds: 250),
                    builder: (_, avance, _) => LinearProgressIndicator(
                      value: avance,
                      minHeight: 3,
                      color: Paleta.tinta,
                      backgroundColor: Paleta.linea,
                    ),
                  ),
                ),
              ),
              body: SingleChildScrollView(
                key: ValueKey(state.paso),
                padding: const EdgeInsets.fromLTRB(margen, 24, margen, 32),
                child: switch (state.paso) {
                  0 => _PasoBasico(state),
                  1 => _PasoDetalles(state),
                  2 => _PasoEspecies(state),
                  3 => _PasoServicios(state),
                  4 => _PasoNormas(state),
                  _ => _PasoFotos(state),
                },
              ),
              bottomNavigationBar: _Pie(state: state, editando: editando),
            ),
          );
        },
      );
}

class _Pie extends StatelessWidget {
  final PublicarFincaState state;
  final bool editando;
  const _Pie({required this.state, required this.editando});

  /// Lo que falta para poder seguir, en una frase.
  String? get _falta {
    if (state.pasoValido) return null;
    final cosas = switch (state.paso) {
      0 => [
          if (state.nombre.trim().isEmpty) 'el nombre',
          if (state.provincia.isEmpty) 'la provincia',
          if (state.descripcion.trim().length < 20) 'una descripción de 20 letras o más',
        ],
      1 => [
          if (state.superficie <= 0) 'la superficie',
          if (state.precioDia <= 0) 'el precio',
        ],
      _ => ['alguna especie'],
    };
    return 'Falta ${enumerar(cosas)}.';
  }

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<PublicarFincaBloc>();
    final ultimo = state.paso == PublicarFincaState.totalPasos - 1;
    final falta = _falta;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Paleta.linea)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              margen, 12, margen, 12 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (falta != null) ...[
                Text(falta, style: Textos.suave, textAlign: TextAlign.center),
                const SizedBox(height: 10),
              ],
              if (falta != null)
                const SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(onPressed: null, child: Text('Continuar')),
                )
              else
                BotonEnviar(
                  texto: !ultimo ? 'Continuar' : (editando ? 'Guardar cambios' : 'Publicar finca'),
                  cargando: state.publicando,
                  onTap: () => bloc.add(
                      ultimo ? const PublicarFincaPublicar() : const PublicarFincaSiguientePaso()),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Paso extends StatelessWidget {
  final String titulo;
  final String? detalle;
  final List<Widget> children;
  const _Paso({required this.titulo, this.detalle, required this.children});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(titulo, style: Textos.titulo),
          if (detalle != null) ...[const SizedBox(height: 4), Text(detalle!, style: Textos.suave)],
          const SizedBox(height: 22),
          ...children,
        ],
      );
}

class _Campo extends StatelessWidget {
  final String etiqueta;
  final TextEditingController controller;
  final VoidCallback alCambiar;
  final TextInputType? teclado;
  final int lineas;
  final int? maximo;
  final String? ayuda;
  const _Campo({
    required this.etiqueta,
    required this.controller,
    required this.alCambiar,
    this.teclado,
    this.lineas = 1,
    this.maximo,
    this.ayuda,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: TextField(
          controller: controller,
          keyboardType: teclado,
          minLines: lineas,
          maxLines: lineas == 1 ? 1 : lineas + 5,
          maxLength: maximo,
          onChanged: (_) => alCambiar(),
          decoration: InputDecoration(
            labelText: etiqueta,
            alignLabelWithHint: lineas > 1,
            helperText: ayuda,
            helperMaxLines: 2,
          ),
        ),
      );
}

class _PasoBasico extends StatefulWidget {
  final PublicarFincaState state;
  const _PasoBasico(this.state);

  @override
  State<_PasoBasico> createState() => _PasoBasicoState();
}

class _PasoBasicoState extends State<_PasoBasico> {
  late final _nombre = TextEditingController(text: widget.state.nombre);
  late final _localidad = TextEditingController(text: widget.state.localidad);
  late final _descripcion = TextEditingController(text: widget.state.descripcion);
  late String? _provincia = widget.state.provincia.isEmpty ? null : widget.state.provincia;

  @override
  void dispose() {
    _nombre.dispose();
    _localidad.dispose();
    _descripcion.dispose();
    super.dispose();
  }

  void _guardar() => context.read<PublicarFincaBloc>().add(PublicarFincaActualizarBasico(
        nombre: _nombre.text,
        provincia: _provincia ?? '',
        localidad: _localidad.text,
        descripcion: _descripcion.text,
      ));

  @override
  Widget build(BuildContext context) {
    final punto = widget.state.punto;
    return _Paso(
      titulo: 'Tu finca',
      children: [
        _Campo(etiqueta: 'Nombre', controller: _nombre, alCambiar: _guardar),
        DropdownButtonFormField<String>(
          initialValue: _provincia,
          decoration: const InputDecoration(labelText: 'Provincia'),
          items: [
            for (final p in {
              ...MockDataService.provincias,
              // La que ya tenía puede no estar en la lista, por ejemplo una comunidad.
              ?_provincia,
            })
              DropdownMenuItem(value: p, child: Text(p)),
          ],
          onChanged: (v) {
            _provincia = v;
            _guardar();
          },
        ),
        const SizedBox(height: 18),
        _Campo(etiqueta: 'Localidad o paraje (opcional)', controller: _localidad, alCambiar: _guardar),
        _Campo(
          etiqueta: 'Descripción',
          controller: _descripcion,
          alCambiar: _guardar,
          lineas: 4,
          maximo: 500,
          ayuda: 'El terreno, la vegetación, cómo son las jornadas.',
        ),
        const Text('Situación en el mapa (opcional)', style: Textos.fuerte),
        Text(
          punto == null
              ? 'Acércate y pulsa donde está. Sin esto no saldrá en el mapa de la app.'
              : 'Pulsa en otro sitio para moverla.',
          style: Textos.suave,
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: SizedBox(
            height: 300,
            child: Mapa(
              puntos: [?punto],
              marcas: [if (punto != null) marca(punto, 'Finca', elegida: true)],
              alPulsar: (p) => context.read<PublicarFincaBloc>().add(PublicarFincaSituar(p)),
            ),
          ),
        ),
      ],
    );
  }
}

class _PasoDetalles extends StatefulWidget {
  final PublicarFincaState state;
  const _PasoDetalles(this.state);

  @override
  State<_PasoDetalles> createState() => _PasoDetallesState();
}

class _PasoDetallesState extends State<_PasoDetalles> {
  static String _texto(double valor) => valor > 0 ? decimal(valor) : '';

  late final _superficie = TextEditingController(text: _texto(widget.state.superficie));
  late final _precio = TextEditingController(text: _texto(widget.state.precioDia));
  late final _capacidad = TextEditingController(text: _texto(widget.state.capacidad.toDouble()));

  @override
  void dispose() {
    _superficie.dispose();
    _precio.dispose();
    _capacidad.dispose();
    super.dispose();
  }

  void _guardar() => context.read<PublicarFincaBloc>().add(PublicarFincaActualizarDetalles(
        superficie: leerDecimal(_superficie.text),
        precioDia: leerDecimal(_precio.text),
        capacidad: int.tryParse(_capacidad.text) ?? 0,
      ));

  @override
  Widget build(BuildContext context) {
    const decimales = TextInputType.numberWithOptions(decimal: true);
    return _Paso(
      titulo: 'Tamaño y precio',
      children: [
        _Campo(
          etiqueta: 'Superficie en hectáreas',
          controller: _superficie,
          alCambiar: _guardar,
          teclado: decimales,
        ),
        _Campo(
          etiqueta: 'Precio por persona en euros',
          controller: _precio,
          alCambiar: _guardar,
          teclado: decimales,
        ),
        _Campo(
          etiqueta: 'Personas por jornada (opcional)',
          controller: _capacidad,
          alCambiar: _guardar,
          teclado: TextInputType.number,
          ayuda: 'El máximo de plazas que se podrán reservar un mismo día.',
        ),
      ],
    );
  }
}

/// Añade o quita un elemento sin tocar la lista original.
List<String> _alternar(List<String> lista, String cosa) =>
    lista.contains(cosa) ? (List.of(lista)..remove(cosa)) : [...lista, cosa];

class _PasoEspecies extends StatelessWidget {
  final PublicarFincaState state;
  const _PasoEspecies(this.state);

  static const _especies = [
    'Ciervo', 'Jabalí', 'Corzo', 'Gamo', 'Rebeco', 'Muflón',
    'Perdiz', 'Codorniz', 'Pato', 'Becada', 'Conejo', 'Liebre',
  ];

  @override
  Widget build(BuildContext context) => _Paso(
        titulo: '¿Qué especies hay?',
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final e in {..._especies, ...state.especies})
                FilterChip(
                  label: Text(e),
                  selected: state.especies.contains(e),
                  showCheckmark: false,
                  backgroundColor: Colors.white,
                  selectedColor: Paleta.tinta,
                  shape: const StadiumBorder(),
                  side: BorderSide(
                      color: state.especies.contains(e) ? Paleta.tinta : Paleta.borde),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                  labelStyle: TextStyle(
                    fontFamily: 'InstrumentSans',
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: state.especies.contains(e) ? Colors.white : Paleta.tinta,
                  ),
                  onSelected: (_) => context
                      .read<PublicarFincaBloc>()
                      .add(PublicarFincaActualizarEspecies(_alternar(state.especies, e))),
                ),
            ],
          ),
        ],
      );
}

class _PasoServicios extends StatelessWidget {
  final PublicarFincaState state;
  const _PasoServicios(this.state);

  static const _servicios = [
    'Alojamiento', 'Guía de caza', 'Transporte', 'Comidas incluidas',
    'Perros de caza', 'Equipamiento', 'Fotografía', 'Procesado de piezas',
  ];

  @override
  Widget build(BuildContext context) => _Paso(
        titulo: '¿Qué incluye el precio?',
        detalle: 'Si no incluye nada más, continúa.',
        children: [
          for (final s in {..._servicios, ...state.servicios}) ...[
            const Divider(),
            CheckboxListTile(
              value: state.servicios.contains(s),
              onChanged: (_) => context
                  .read<PublicarFincaBloc>()
                  .add(PublicarFincaActualizarServicios(_alternar(state.servicios, s))),
              title: Text(s, style: const TextStyle(fontSize: 16)),
              secondary: Icon(iconosServicios[s] ?? Iconos.hecho, color: Paleta.tinta),
              activeColor: Paleta.tinta,
              contentPadding: EdgeInsets.zero,
            ),
          ],
        ],
      );
}

class _PasoNormas extends StatefulWidget {
  final PublicarFincaState state;
  const _PasoNormas(this.state);

  @override
  State<_PasoNormas> createState() => _PasoNormasState();
}

class _PasoNormasState extends State<_PasoNormas> {
  late final _normas = TextEditingController(text: widget.state.normas);

  @override
  void dispose() {
    _normas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _Paso(
        titulo: '¿Qué hay que saber antes de ir?',
        detalle: 'Permisos, seguros, horarios. Es opcional.',
        children: [
          _Campo(
            etiqueta: 'Normas',
            controller: _normas,
            lineas: 6,
            ayuda: 'Escribe una en cada línea.',
            alCambiar: () => context
                .read<PublicarFincaBloc>()
                .add(PublicarFincaActualizarNormas(_normas.text)),
          ),
        ],
      );
}

class _PasoFotos extends StatelessWidget {
  final PublicarFincaState state;
  const _PasoFotos(this.state);

  static final _galeria = ImagePicker();

  Future<void> _elegir(BuildContext context) async {
    final bloc = context.read<PublicarFincaBloc>();
    try {
      final elegidas = await _galeria.pickMultiImage(imageQuality: 80);
      if (elegidas.isEmpty) return;
      bloc.add(PublicarFincaActualizarFotos(
          {...state.fotos, for (final x in elegidas) x.path}.toList()));
    } catch (_) {
      if (context.mounted) avisar(context, 'No se ha podido abrir la galería.', error: true);
    }
  }

  @override
  Widget build(BuildContext context) => _Paso(
        titulo: 'Fotos',
        detalle: 'La primera es la que se ve al buscar. JPG o PNG, hasta 8 MB cada una.',
        children: [
          if (state.fotos.isNotEmpty) ...[
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              children: [
                for (final foto in state.fotos)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        FotoLocal(ruta: foto),
                        Align(
                          alignment: Alignment.topRight,
                          child: IconButton.filled(
                            tooltip: 'Quitar',
                            style: IconButton.styleFrom(backgroundColor: Paleta.tinta),
                            onPressed: () => context.read<PublicarFincaBloc>().add(
                                PublicarFincaActualizarFotos(_alternar(state.fotos, foto))),
                            icon: const Icon(Iconos.cerrar, size: 16),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          OutlinedButton.icon(
            onPressed: () => _elegir(context),
            icon: const Icon(Iconos.imagenes, size: 20),
            label: Text(state.fotos.isEmpty ? 'Elegir fotos' : 'Añadir más'),
          ),
        ],
      );
}
