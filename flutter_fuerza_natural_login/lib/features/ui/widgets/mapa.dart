import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

String _ign(String servicio, String capa) =>
    'https://www.ign.es/wmts/$servicio?service=WMTS&request=GetTile&version=1.0.0&layer=$capa'
    '&style=default&format=image/jpeg&tilematrixset=GoogleMapsCompatible'
    '&tilematrix={z}&tilerow={y}&tilecol={x}';

/// Mapa del Instituto Geográfico Nacional: general de lejos y topográfico, con curvas de nivel, de cerca.
class Mapa extends StatelessWidget {
  final List<LatLng> puntos;
  final List<Marker> marcas;
  final double zoom;
  final EdgeInsets margenes;
  final bool fijo;
  final ValueChanged<LatLng>? alPulsar;

  const Mapa({
    super.key,
    required this.puntos,
    required this.marcas,
    this.zoom = 11,
    this.margenes = const EdgeInsets.all(56),
    this.fijo = false,
    this.alPulsar,
  });

  static const _agente = 'com.pedritoserrano.fuerzanatural';
  static const _peninsula = LatLng(39.8, -4.2);

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Paleta.linea,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: puntos.firstOrNull ?? _peninsula,
            initialZoom: puntos.isEmpty ? 5.4 : zoom,
            initialCameraFit: puntos.length < 2
                ? null
                : CameraFit.coordinates(coordinates: puntos, padding: margenes, maxZoom: zoom),
            minZoom: 4,
            maxZoom: 17,
            backgroundColor: Paleta.linea,
            onTap: alPulsar == null ? null : (_, punto) => alPulsar!(punto),
            interactionOptions: InteractionOptions(
              flags: fijo ? InteractiveFlag.none : InteractiveFlag.all & ~InteractiveFlag.rotate,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: _ign('ign-base', 'IGNBaseTodo'),
              userAgentPackageName: _agente,
              maxZoom: 13.5,
            ),
            TileLayer(
              urlTemplate: _ign('mapa-raster', 'MTN'),
              userAgentPackageName: _agente,
              minZoom: 13.5,
            ),
            MarkerLayer(markers: marcas),
            const Align(
              alignment: Alignment.topRight,
              child: ColoredBox(
                color: Color(0xCCFFFFFF),
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  child: Text('© Instituto Geográfico Nacional', style: TextStyle(fontSize: 12)),
                ),
              ),
            ),
          ],
        ),
      );
}

/// Etiqueta con una rayita que señala el punto exacto.
Marker marca(LatLng punto, String texto, {bool elegida = false, String? leer, VoidCallback? alPulsar}) {
  final fondo = elegida ? Paleta.naranja : Colors.white;
  return Marker(
    point: punto,
    width: 130,
    height: 46,
    alignment: Alignment.topCenter,
    child: Semantics(
      button: alPulsar != null,
      selected: elegida,
      label: leer ?? texto,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: alPulsar,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: fondo,
                borderRadius: BorderRadius.circular(18),
                boxShadow: const [BoxShadow(color: Color(0x59000000), blurRadius: 5, offset: Offset(0, 1))],
              ),
              child: Text(
                texto,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                  color: elegida ? Colors.white : Paleta.tinta,
                ),
              ),
            ),
            Container(width: 2, height: 9, color: elegida ? Paleta.naranja : Paleta.tinta),
          ],
        ),
      ),
    ),
  );
}
