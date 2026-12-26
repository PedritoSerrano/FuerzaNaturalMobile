import 'package:flutter/material.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';
import 'package:url_launcher/url_launcher.dart';

const _licencias = 'https://creativecommons.org/licenses/';

/// Obra, autor, licencia y dirección de la licencia. Las licencias CC obligan a citarlos.
const _obras = [
  ('Parque nacional de Cabañeros, números 08, 17, 40, 41, 54, 57, 60 y 76', 'FrDr', 'CC BY-SA 4.0', 'by-sa/4.0/'),
  ('Ciervo común (Cervus elaphus), Parque de Doñana', 'Diego Delso, delso.photo', 'CC BY-SA 4.0', 'by-sa/4.0/'),
  ('Dehesa con encinas y estanque', 'jasuparri', 'CC BY-SA 4.0', 'by-sa/4.0/'),
  ('Dehesa de encinas en invierno', 'Parnacor15', 'CC BY-SA 3.0 ES', 'by-sa/3.0/es/'),
  ('Dehesa de Cerro Alto', 'Lito Encinas', 'CC BY-SA 3.0', 'by-sa/3.0/'),
  ('Rode patrijs (Alectoris rufa)', 'Bouke ten Cate', 'CC BY 4.0', 'by/4.0/'),
  ('Mapa base y mapa topográfico', 'Instituto Geográfico Nacional', 'CC BY 4.0', 'by/4.0/'),
];

class CreditosPage extends StatelessWidget {
  const CreditosPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(leading: const BotonAtras(), title: const Text('Autores')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(margen, 8, margen, 32),
          children: [
            const Text(
              'Las fotos de las fincas de ejemplo son de Wikimedia Commons y se han reducido de '
              'tamaño. Las fincas son inventadas: las fotos son de otros lugares.',
            ),
            const SizedBox(height: 20),
            for (final (obra, autor, licencia, ruta) in _obras)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 8),
                decoration:
                    const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [Text(obra), Text(autor, style: Textos.suave)],
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton(
                      onPressed: () => launchUrl(Uri.parse('$_licencias$ruta'),
                          mode: LaunchMode.externalApplication),
                      child: Text(licencia),
                    ),
                  ],
                ),
              ),
          ],
        ),
      );
}
