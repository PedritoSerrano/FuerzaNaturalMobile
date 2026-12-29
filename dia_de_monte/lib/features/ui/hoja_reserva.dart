import 'package:flutter/material.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/finca_model.dart';
import 'package:dia_de_monte/core/models/jornada_model.dart';
import 'package:dia_de_monte/core/models/jornada_propia.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/services/reservas_repository.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/ui/widgets/acceso.dart';
import 'package:dia_de_monte/features/ui/widgets/calendario_mes.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';

/// Se elige el día en un calendario que marca las jornadas abiertas. Los demás días también
/// se pueden pedir: la finca decide si los acepta. Al cerrarse devuelve `true` si se ha reservado.
class HojaReserva extends StatefulWidget {
  final FincaModel finca;
  final Future<List<JornadaModel>> jornadas;
  final JornadaModel? inicial;
  final ReservasRepository? repo;
  const HojaReserva({super.key, required this.finca, required this.jornadas, this.inicial, this.repo});

  @override
  State<HojaReserva> createState() => _HojaReservaState();
}

class _HojaReservaState extends State<HojaReserva> {
  /// El mismo máximo que admite la API en una reserva.
  static const _maximo = 30;

  final _notas = TextEditingController();
  List<JornadaModel> _jornadas = const [];
  bool _listo = false;

  /// Si ya se viene con el día elegido, el calendario solo sale al pedirlo.
  late bool _conCalendario = widget.inicial == null;
  late DateTime? _fecha = widget.inicial?.fecha;
  late TipoReserva _tipo = widget.inicial?.tipo ?? TipoReserva.rececho;
  int _personas = 1;
  bool _enviando = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    // Si no llegan las jornadas el calendario sale sin marcas, pero se puede pedir día igual.
    widget.jornadas.then((j) => _jornadas = j, onError: (_) {}).whenComplete(() {
      if (mounted) setState(() => _listo = true);
    });
  }

  @override
  void dispose() {
    _notas.dispose();
    super.dispose();
  }

  JornadaModel? _de(TipoReserva tipo) =>
      _jornadas.where((j) => j.fecha == _fecha && j.tipo == tipo).firstOrNull;

  double get _precio => _de(_tipo)?.precio ?? widget.finca.precioDia;

  int get _tope {
    final capacidad = widget.finca.capacidad;
    final plazas = _de(_tipo)?.plazasLibres ?? (capacidad > 0 ? capacidad : _maximo);
    return plazas.clamp(0, _maximo);
  }

  void _elegirTipo(TipoReserva tipo) => setState(() {
        _tipo = tipo;
        if (_tope > 0) _personas = _personas.clamp(1, _tope);
        _error = null;
      });

  void _elegirDia(DateTime dia) {
    _fecha = dia;
    final abiertas = _jornadas.where((j) => j.fecha == dia && !j.completa);
    _elegirTipo(abiertas.any((j) => j.tipo == _tipo) ? _tipo : abiertas.firstOrNull?.tipo ?? _tipo);
  }

  Future<void> _confirmar() async {
    setState(() {
      _enviando = true;
      _error = null;
    });
    try {
      await (widget.repo ?? ReservasRepository()).crearReserva(
        fincaId: widget.finca.id,
        fecha: _fecha!,
        tipoReserva: _tipo.name,
        numeroPersonas: _personas,
        notas: _notas.text.trim(),
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _enviando = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final marcas = <DateTime, Set<TipoReserva?>>{};
    for (final j in _jornadas) {
      if (!j.completa) marcas.putIfAbsent(j.fecha, () => {}).add(j.tipo);
    }
    return HojaInferior(
      titulo: _conCalendario ? 'Elige el día' : 'Pedir reserva',
      subtitulo: widget.finca.nombre,
      children: [
        if (!_listo)
          const SizedBox(height: 340, child: Cargando())
        else if (_conCalendario)
          CalendarioMes(
            marcas: marcas,
            elegido: _fecha,
            mesInicial: marcas.keys.firstOrNull,
            sePuede: (dia) =>
                widget.finca.admitePeticiones ? !dia.isBefore(hoy()) : marcas.containsKey(dia),
            alElegir: _elegirDia,
          ),
        if (_listo && _conCalendario && !widget.finca.admitePeticiones) ...[
          const SizedBox(height: 12),
          Text(
            marcas.isEmpty
                ? 'Esta finca no tiene ahora mismo ninguna jornada con plazas.'
                : 'Esta finca solo admite reservas en los días marcados.',
            style: Textos.suave,
          ),
        ],
        if (_listo && _fecha != null) ..._datos(),
      ],
    );
  }

  String get _condiciones {
    final senal = widget.finca.senal(_precio * _personas);
    if (senal == 0) return 'No pagas nada ahora. La finca confirma la reserva y te dice cómo pagarle.';
    final dias = widget.finca.diasCancelacion;
    return 'No pagas nada ahora. Al confirmarla, la finca te pedirá una señal de ${euros(senal)}. '
        '${dias == 0 ? 'La recuperas si cancelas antes del día.' : 'La recuperas si cancelas con ${contar(dias, 'día')} o más.'}';
  }

  List<Widget> _datos() {
    final jornada = _de(_tipo);
    final completa = _tope == 0;
    return [
      if (_conCalendario) ...[
        const SizedBox(height: 20),
        Text(mayuscula(fechaLarga(_fecha!)), style: Textos.seccion),
        const SizedBox(height: 10),
        for (final tipo in TipoReserva.values)
          if (widget.finca.admitePeticiones || _de(tipo) != null) _opcion(tipo),
        const Divider(),
      ] else ...[
        Text('${ReservaModel.tipoLabel(_tipo)}, ${fechaLarga(_fecha!)}', style: Textos.seccion),
        const SizedBox(height: 4),
        Text('${euros(_precio)} por persona${jornada == null ? '' : '. ${jornada.plazas}'}', style: Textos.suave),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            style: TextButton.styleFrom(padding: EdgeInsets.zero),
            onPressed: () => setState(() => _conCalendario = true),
            child: const Text('Cambiar el día'),
          ),
        ),
        const Divider(),
      ],
      if (jornada != null)
        for (final (nombre, valor) in jornada.ficha.datos) _dato(nombre, valor),
      if (jornada == null) ...[
        const SizedBox(height: 12),
        const Text(
          'Ese día no hay una programada. Puedes pedirla y la finca decidirá si la abre.',
          style: Textos.suave,
        ),
      ],
      const SizedBox(height: 14),
      Row(
        children: [
          const Expanded(child: Text('Personas', style: Textos.fuerte)),
          IconButton.outlined(
            tooltip: 'Quitar una persona',
            onPressed: _personas > 1 ? () => setState(() => _personas--) : null,
            icon: const Icon(Iconos.menos, size: 18),
          ),
          SizedBox(
            width: 48,
            child: Text('$_personas', textAlign: TextAlign.center, style: Textos.seccion),
          ),
          IconButton.outlined(
            tooltip: 'Añadir una persona',
            onPressed: _personas < _tope ? () => setState(() => _personas++) : null,
            icon: const Icon(Iconos.mas, size: 18),
          ),
        ],
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _notas,
        maxLength: 500,
        minLines: 1,
        maxLines: 4,
        decoration: const InputDecoration(labelText: 'Mensaje para la finca (opcional)'),
      ),
      if (_error != null) ...[const SizedBox(height: 8), Text(_error!, style: Textos.error)],
      const SizedBox(height: 14),
      if (completa)
        const ElevatedButton(onPressed: null, child: Text('Jornada completa'))
      else
        BotonEnviar(
          texto: 'Reservar por ${euros(_precio * _personas)}',
          cargando: _enviando,
          onTap: _confirmar,
        ),
      const SizedBox(height: 8),
      Text(_condiciones, textAlign: TextAlign.center, style: Textos.suave),
    ];
  }

  Widget _dato(String nombre, String valor) => Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Text(nombre, style: Textos.suave), Text(valor)],
        ),
      );

  Widget _opcion(TipoReserva tipo) {
    final jornada = _de(tipo);
    final elegida = tipo == _tipo;
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: elegida,
      child: InkWell(
        onTap: () => _elegirTipo(tipo),
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: elegida ? 6 : 1.5,
                    color: elegida ? Paleta.tinta : Paleta.tinta2,
                  ),
                ),
              ),
              const SizedBox(width: 13),
              // Con letra grande, las plazas y el precio bajan a otra línea.
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    children: [
                      Text.rich(TextSpan(
                        text: ReservaModel.tipoLabel(tipo),
                        children: [
                          if (jornada != null)
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsets.only(left: 9),
                                child: Punto(Paleta.jornada(tipo)),
                              ),
                            ),
                        ],
                      )),
                      Text(
                        jornada == null
                            ? 'Sin programar'
                            : '${jornada.plazas}, ${euros(jornada.precio)}',
                        style: Textos.suave,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
