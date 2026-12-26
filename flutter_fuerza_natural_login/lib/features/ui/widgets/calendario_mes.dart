import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/formato.dart';
import 'package:flutter_fuerza_natural_login/core/models/reserva_model.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

/// Mes con un punto de color por cada tipo de jornada que hay en un día.
class CalendarioMes extends StatefulWidget {
  final Map<DateTime, Set<TipoReserva?>> marcas;
  final DateTime? elegido;
  final ValueChanged<DateTime> alElegir;

  /// Si se da, los días que no la cumplen salen apagados.
  final bool Function(DateTime dia)? sePuede;
  final DateTime? mesInicial;

  const CalendarioMes({
    super.key,
    required this.marcas,
    required this.elegido,
    required this.alElegir,
    this.sePuede,
    this.mesInicial,
  });

  @override
  State<CalendarioMes> createState() => _CalendarioMesState();
}

class _CalendarioMesState extends State<CalendarioMes> {
  static final _hoy = DateUtils.dateOnly(DateTime.now());
  late DateTime _mes = DateUtils.addMonthsToMonthDate(widget.elegido ?? widget.mesInicial ?? _hoy, 0);

  void _mover(int meses) => setState(() => _mes = DateUtils.addMonthsToMonthDate(_mes, meses));

  @override
  Widget build(BuildContext context) {
    final huecos = _mes.weekday - 1;
    final dias = DateUtils.getDaysInMonth(_mes.year, _mes.month);
    final semanas = ((huecos + dias) / 7).ceil();
    final tipos = {for (final t in widget.marcas.values) ...t}.nonNulls.toList()
      ..sort((a, b) => a.index - b.index);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: Text(mesYAno(_mes), style: Textos.seccion)),
            IconButton(
              tooltip: 'Mes anterior',
              onPressed: () => _mover(-1),
              icon: const Icon(Iconos.anterior, size: 20),
            ),
            IconButton(
              tooltip: 'Mes siguiente',
              onPressed: () => _mover(1),
              icon: const Icon(Iconos.siguiente, size: 20),
            ),
          ],
        ),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final d in const ['L', 'M', 'X', 'J', 'V', 'S', 'D'])
                Expanded(child: Text(d, textAlign: TextAlign.center, style: Textos.suave)),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var s = 0; s < semanas; s++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(child: _celda(s * 7 + c - huecos + 1, dias)),
            ],
          ),
        if (tipos.isNotEmpty) ...[
          const SizedBox(height: 10),
          Wrap(
            spacing: 18,
            children: [
              for (final t in tipos)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Punto(Paleta.jornada(t)),
                    const SizedBox(width: 7),
                    Text(ReservaModel.tipoLabel(t), style: Textos.suave),
                  ],
                ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _celda(int numero, int dias) {
    if (numero < 1 || numero > dias) return const SizedBox(height: 46);
    final dia = DateTime(_mes.year, _mes.month, numero);
    final marcas = widget.marcas[dia] ?? const {};
    final activo = widget.sePuede?.call(dia) ?? true;
    final elegido = dia == widget.elegido;
    final color = elegido ? Colors.white : (activo ? Paleta.tinta : Paleta.borde);

    return Semantics(
      button: activo,
      selected: elegido,
      label: [fechaLarga(dia), for (final t in marcas) ReservaModel.tipoLabel(t)].join(', '),
      excludeSemantics: true,
      onTap: activo ? () => widget.alElegir(dia) : null,
      child: InkResponse(
        onTap: activo ? () => widget.alElegir(dia) : null,
        radius: 24,
        child: SizedBox(
          height: 46,
          child: Center(
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: elegido ? Paleta.tinta : null,
                border: dia == _hoy && !elegido ? Border.all(color: Paleta.tinta) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('$numero',
                      // El día cabe en su círculo aunque la letra del móvil sea muy grande.
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.4),
                      softWrap: false,
                      style: TextStyle(
                          height: 1.2,
                          fontWeight: marcas.isEmpty ? FontWeight.w400 : FontWeight.w600,
                          color: color)),
                  if (marcas.isNotEmpty)
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final t in marcas)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 1.5),
                            child: Punto(elegido ? Colors.white : Paleta.jornada(t), lado: 6),
                          ),
                      ],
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
