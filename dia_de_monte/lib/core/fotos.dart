import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Campos del formulario con las fotos elegidas. Se leen como bytes porque en
/// el navegador no hay acceso a archivos.
Future<List<MapEntry<String, MultipartFile>>> fotosParaEnviar(List<String> rutas) async => [
      for (final (i, ruta) in rutas.indexed)
        MapEntry(
          'imagenes[]',
          MultipartFile.fromBytes(await XFile(ruta).readAsBytes(), filename: 'foto_$i.jpg'),
        ),
    ];

/// Vista previa de una foto recién elegida, todavía sin subir.
class FotoLocal extends StatelessWidget {
  final String ruta;
  const FotoLocal({super.key, required this.ruta});

  @override
  Widget build(BuildContext context) => kIsWeb
      ? Image.network(ruta, fit: BoxFit.cover)
      : Image.file(File(ruta), fit: BoxFit.cover, cacheWidth: 600);
}
