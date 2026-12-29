import 'package:flutter/material.dart';
import 'package:dia_de_monte/core/config/api_config.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/reserva_model.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

/// Margen lateral de todas las pantallas.
const margen = 20.0;

class BotonAtras extends StatelessWidget {
  const BotonAtras({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        onPressed: () => Navigator.pop(context),
        tooltip: 'Volver',
        style: IconButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Paleta.tinta,
          minimumSize: const Size(44, 44),
        ),
        icon: const Icon(Iconos.atras, size: 21),
      );
}

/// Foto de una finca, o un hueco gris si no tiene o no se puede cargar.
class FotoFinca extends StatelessWidget {
  final String? url;

  /// Lo que se ve mientras carga o si no hay foto. Oscuro si lleva texto blanco encima.
  final Color fondo;
  const FotoFinca({super.key, required this.url, this.fondo = Paleta.linea});

  Widget get _hueco => ColoredBox(
        color: fondo,
        child: fondo == Paleta.linea
            ? const Center(child: Icon(Iconos.finca, size: 30, color: Paleta.tinta2))
            : const SizedBox.expand(),
      );

  @override
  Widget build(BuildContext context) {
    if (url == null || url!.isEmpty) return _hueco;
    return ColoredBox(
      color: fondo,
      child: Image.network(
        url!,
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
        // En el navegador, si el servidor no permite leer la foto desde otro dominio, se pinta como <img>.
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => _hueco,
        frameBuilder: (_, foto, cuadro, yaEstaba) => yaEstaba
            ? foto
            : AnimatedOpacity(
                opacity: cuadro == null ? 0 : 1,
                duration: const Duration(milliseconds: 200),
                child: foto,
              ),
      ),
    );
  }
}

/// Foto de lado a lado, también por detrás de la barra de estado, con texto blanco encima.
class Portada extends StatelessWidget {
  final String? foto;
  final double alto;
  final List<Widget> children;
  const Portada({super.key, required this.foto, required this.alto, required this.children});

  static const _sombra = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0x6B0A0D0E), Color(0x260A0D0E), Color(0x800A0D0E), Color(0xDB0A0D0E)],
    stops: [0, 0.26, 0.58, 0.9],
  );

  @override
  Widget build(BuildContext context) => Stack(
        children: [
          Positioned.fill(child: FotoFinca(url: foto, fondo: Paleta.tinta2)),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: _sombra))),
          Container(
            width: double.infinity,
            constraints: BoxConstraints(minHeight: alto),
            alignment: Alignment.bottomLeft,
            // Con la letra muy grande crece hacia abajo y nunca tapa la hora.
            padding: EdgeInsets.fromLTRB(margen, MediaQuery.paddingOf(context).top + 20, margen, 20),
            child: DefaultTextStyle.merge(
              style: const TextStyle(color: Colors.white),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ],
      );
}

/// El número del día en grande y, debajo, el mes o el día de la semana.
class Dia extends StatelessWidget {
  final DateTime fecha;
  final String debajo;
  final double letra;
  const Dia(this.fecha, {super.key, required this.debajo, this.letra = 28});

  @override
  Widget build(BuildContext context) {
    // Es ya muy grande: con la letra del móvil al doble dejaría sin sitio al resto.
    final escala = MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.3);
    return Semantics(
      label: fechaLarga(fecha),
      excludeSemantics: true,
      child: SizedBox(
        width: escala.scale(54),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${fecha.day}',
                textScaler: escala,
                style: Textos.pantalla.copyWith(fontSize: letra, height: 1, letterSpacing: -letra / 25)),
            const SizedBox(height: 4),
            Text(debajo, textScaler: escala, style: Textos.suave.copyWith(height: 1.1)),
          ],
        ),
      ),
    );
  }
}

/// Un cuadrito por plaza: lleno si está ocupada, naranja si es la que se está pidiendo.
class Plazas extends StatelessWidget {
  final int total;
  final int ocupadas;
  final int pedidas;
  final bool sobreFoto;
  const Plazas({super.key, required this.total, required this.ocupadas, this.pedidas = 0, this.sobreFoto = false});

  @override
  Widget build(BuildContext context) {
    final lleno = sobreFoto ? Colors.white : Paleta.tinta;
    final vacio = sobreFoto ? Colors.white : Paleta.borde;
    // En una montería grande serían demasiados: se resume en una barra.
    if (total > 20) {
      return ExcludeSemantics(
        child: Container(
          width: 130,
          height: 12,
          clipBehavior: Clip.antiAlias,
          foregroundDecoration:
              BoxDecoration(border: Border.all(color: vacio, width: 1.5), borderRadius: BorderRadius.circular(3)),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(3)),
          child: Row(
            children: [
              for (final (cuantas, color) in [
                (ocupadas, lleno),
                (pedidas, Paleta.naranja),
                (total - ocupadas - pedidas, Colors.transparent),
              ])
                if (cuantas > 0) Expanded(flex: cuantas, child: SizedBox.expand(child: ColoredBox(color: color))),
            ],
          ),
        ),
      );
    }
    return ExcludeSemantics(
      child: Wrap(
        spacing: 4,
        runSpacing: 4,
        children: [
          for (var i = 0; i < total; i++)
            Container(
              width: 15,
              height: 15,
              decoration: BoxDecoration(
                color: i < ocupadas ? lleno : (i < ocupadas + pedidas ? Paleta.naranja : null),
                borderRadius: BorderRadius.circular(3),
                border: i < ocupadas + pedidas ? null : Border.all(color: vacio, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Dos botones a partes iguales, o uno debajo del otro si la letra es grande.
class DosBotones extends StatelessWidget {
  final Widget primero;
  final Widget segundo;
  const DosBotones(this.primero, this.segundo, {super.key});

  @override
  Widget build(BuildContext context) => MediaQuery.textScalerOf(context).scale(1) > 1.3
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [segundo, const SizedBox(height: 8), primero],
        )
      : Row(children: [Expanded(child: primero), const SizedBox(width: 10), Expanded(child: segundo)]);
}

enum Tono { bien, espera, mal, neutro }

/// Un punto de color y una palabra.
class Estado extends StatelessWidget {
  final String texto;
  final Tono tono;
  const Estado(this.texto, {super.key, this.tono = Tono.neutro});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Punto(switch (tono) {
            Tono.bien => Paleta.verde,
            Tono.espera => Paleta.naranja,
            Tono.mal => Paleta.rojo,
            Tono.neutro => Paleta.tinta2,
          }),
          const SizedBox(width: 7),
          Text(texto, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
        ],
      );
}

class Punto extends StatelessWidget {
  final Color color;
  final double lado;
  const Punto(this.color, {super.key, this.lado = 8});

  @override
  Widget build(BuildContext context) => Container(
        width: lado,
        height: lado,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

/// Una estrella y "4,7", o "Sin reseñas".
class Nota extends StatelessWidget {
  final double media;
  final int cuantas;
  const Nota({super.key, required this.media, required this.cuantas});

  @override
  Widget build(BuildContext context) {
    if (cuantas == 0) return const Text('Sin reseñas', style: Textos.suave);
    final nota = media.toStringAsFixed(1).replaceAll('.', ',');
    return Semantics(
      label: 'Nota media $nota de 5',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Iconos.estrellaLlena, size: 16),
          const SizedBox(width: 4),
          Text(nota, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class Estrellas extends StatelessWidget {
  final int cuantas;
  const Estrellas(this.cuantas, {super.key});

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$cuantas de 5 estrellas',
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Icon(i < cuantas ? Iconos.estrellaLlena : Iconos.estrella, size: 16),
          ],
        ),
      );
}

/// Pestañas subrayadas. Se desplazan de lado si no caben.
class Pestanas<T> extends StatelessWidget {
  final List<(T, String)> opciones;
  final T elegida;
  final ValueChanged<T> alElegir;
  const Pestanas({super.key, required this.opciones, required this.elegida, required this.alElegir});

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Paleta.linea))),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: margen - 11),
          child: Row(
            children: [
              for (final (valor, texto) in opciones)
                Semantics(
                  button: true,
                  selected: valor == elegida,
                  child: InkWell(
                    onTap: () => alElegir(valor),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          border: Border(
                            bottom: BorderSide(
                              width: 2,
                              color: valor == elegida ? Paleta.tinta : Colors.transparent,
                            ),
                          ),
                        ),
                        child: Text(
                          texto,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: valor == elegida ? Paleta.tinta : Paleta.tinta2,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Icono, texto principal y, debajo, un detalle. Cada línea se separa con una raya.
class Linea extends StatelessWidget {
  final IconData icono;
  final String texto;
  final String? detalle;
  final VoidCallback? alPulsar;
  const Linea({super.key, required this.icono, required this.texto, this.detalle, this.alPulsar});

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: alPulsar,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
          child: Row(
            children: [
              Icon(icono, size: 24),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(texto),
                    if (detalle != null) Text(detalle!, style: Textos.suave),
                  ],
                ),
              ),
              if (alPulsar != null) const Icon(Iconos.siguiente, size: 18, color: Paleta.tinta2),
            ],
          ),
        ),
      );
}

class Seccion extends StatelessWidget {
  final String titulo;
  final Widget child;
  const Seccion({super.key, required this.titulo, required this.child});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 34),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [Text(titulo, style: Textos.seccion), const SizedBox(height: 14), child],
        ),
      );
}

Future<T?> abrirHoja<T>(BuildContext context, Widget hoja) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => hoja,
    );

/// Panel que sube desde abajo. Deja sitio al teclado y se puede desplazar.
class HojaInferior extends StatelessWidget {
  final String titulo;
  final String? subtitulo;
  final List<Widget> children;
  const HojaInferior({super.key, required this.titulo, this.subtitulo, required this.children});

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Material(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(
                margen, 14, margen, MediaQuery.paddingOf(context).bottom + margen),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(titulo, style: Textos.titulo)),
                    IconButton(
                      tooltip: 'Cerrar',
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Iconos.cerrar, size: 21),
                    ),
                  ],
                ),
                if (subtitulo != null) Text(subtitulo!, style: Textos.suave),
                const SizedBox(height: 16),
                ...children,
              ],
            ),
          ),
        ),
      );
}

class Vacio extends StatelessWidget {
  final String texto;
  final Widget? accion;
  const Vacio({super.key, required this.texto, this.accion});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(texto, textAlign: TextAlign.center, style: Textos.suave.copyWith(fontSize: 16)),
            if (accion != null) ...[const SizedBox(height: 18), accion!],
          ],
        ),
      );
}

class Cargando extends StatelessWidget {
  const Cargando({super.key});

  @override
  Widget build(BuildContext context) => const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: SizedBox.square(
            dimension: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: Paleta.tinta),
          ),
        ),
      );
}

void avisar(BuildContext context, String texto, {bool error = false}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(texto), backgroundColor: error ? Paleta.rojo : Paleta.tinta),
  );
}

Future<bool> confirmar(
  BuildContext context, {
  required String titulo,
  required String texto,
  required String accion,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (dialogo) => AlertDialog(
        title: Text(titulo),
        content: Text(texto),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogo, false), child: const Text('Volver')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Paleta.rojo),
            onPressed: () => Navigator.pop(dialogo, true),
            child: Text(accion),
          ),
        ],
      ),
    ) ??
    false;

Future<void> llamar(BuildContext context, String telefono) =>
    _abrirFuera(context, Uri(scheme: 'tel', path: telefono.replaceAll(' ', '')), 'Marca el $telefono');

/// Abre la conversación con el mensaje ya escrito.
Future<void> escribirWhatsapp(BuildContext context, String numero, String mensaje) => _abrirFuera(
    context, Uri.https('wa.me', '/$numero', {'text': mensaje}), 'Escribe por WhatsApp al +$numero');

/// La finca en la aplicación de mapas del móvil. Sin punto exacto, se busca por su nombre.
Future<void> comoLlegar(BuildContext context, LatLng? punto, String lugar) => _abrirFuera(
      context,
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': punto == null ? lugar : '${punto.latitude},${punto.longitude}',
      }),
      'No se ha podido abrir el mapa.',
    );

/// Páginas que solo están en la web: condiciones y privacidad.
Future<void> abrirWeb(BuildContext context, String ruta) =>
    _abrirFuera(context, Uri.parse('${ApiConfig.webUrl}$ruta'), 'No se ha podido abrir el navegador');

Future<void> _abrirFuera(BuildContext context, Uri uri, String siFalla) async {
  var abierto = false;
  try {
    abierto = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    // Una tableta sin teléfono, por ejemplo.
  }
  if (!abierto && context.mounted) avisar(context, siFalla);
}

class BotonRojo extends StatelessWidget {
  final String texto;
  final VoidCallback? onTap;
  const BotonRojo({super.key, required this.texto, required this.onTap});

  @override
  Widget build(BuildContext context) => OutlinedButton(
        style: OutlinedButton.styleFrom(
          foregroundColor: Paleta.rojo,
          side: const BorderSide(color: Color(0xFFE5B5B1)),
        ),
        onPressed: onTap,
        child: Text(texto),
      );
}

class EstadoReservaTexto extends StatelessWidget {
  final ReservaModel reserva;
  const EstadoReservaTexto(this.reserva, {super.key});

  @override
  Widget build(BuildContext context) {
    final (texto, tono) = switch (reserva.estado) {
      EstadoReserva.confirmada => ('Confirmada', Tono.bien),
      EstadoReserva.pendiente => ('Pendiente', Tono.espera),
      EstadoReserva.cancelada => ('Cancelada', Tono.mal),
      EstadoReserva.completada => ('Completada', Tono.neutro),
      EstadoReserva.enCurso => ('En curso', Tono.bien),
    };
    return Estado(texto, tono: tono);
  }
}

/// Una de varias que se pueden marcar a la vez.
class Opcion extends StatelessWidget {
  final String texto;
  final bool elegida;
  final VoidCallback alPulsar;
  const Opcion({super.key, required this.texto, required this.elegida, required this.alPulsar});

  @override
  Widget build(BuildContext context) => FilterChip(
        label: Text(texto),
        selected: elegida,
        showCheckmark: false,
        backgroundColor: Colors.white,
        selectedColor: Paleta.tinta,
        shape: const StadiumBorder(),
        side: BorderSide(color: elegida ? Paleta.tinta : Paleta.borde),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        labelStyle: TextStyle(
          fontFamily: 'InstrumentSans',
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: elegida ? Colors.white : Paleta.tinta,
        ),
        onSelected: (_) => alPulsar(),
      );
}
