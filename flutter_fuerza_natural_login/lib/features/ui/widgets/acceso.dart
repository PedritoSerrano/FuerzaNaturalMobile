import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

/// Estructura común de las pantallas de entrar y crear cuenta.
class PantallaAcceso extends StatelessWidget {
  final String titulo;
  final String subtitulo;

  /// Con foto se entra; sin ella hay flecha para volver y más sitio para el formulario.
  final bool conFoto;
  final List<Widget> children;

  const PantallaAcceso({
    super.key,
    required this.titulo,
    required this.subtitulo,
    required this.children,
    this.conFoto = false,
  });

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle.dark,
        child: Scaffold(
          body: SingleChildScrollView(
            child: Column(
              children: [
                if (conFoto)
                  Stack(
                    children: [
                      Image.asset(
                        'assets/fotos/ciervo.jpg',
                        height: MediaQuery.sizeOf(context).height * 0.42,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        alignment: const Alignment(-0.1, 0),
                        excludeFromSemantics: true,
                      ),
                      SafeArea(
                        bottom: false,
                        child: Padding(
                          padding: const EdgeInsets.all(margen),
                          child: Image.asset(
                            'assets/dia_de_monte.png',
                            width: 108,
                            semanticLabel: 'Día de Monte',
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  SafeArea(
                    bottom: false,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                      alignment: Alignment.centerLeft,
                      child: const BotonAtras(),
                    ),
                  ),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(margen, conFoto ? 28 : 12, margen, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(titulo, style: Textos.pantalla),
                        const SizedBox(height: 6),
                        Text(subtitulo, style: Textos.suave.copyWith(fontSize: 16)),
                        const SizedBox(height: 24),
                        ...children,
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

class CampoTexto extends StatelessWidget {
  final String etiqueta;
  final TextEditingController controller;
  final TextInputType? teclado;
  final String? Function(String?)? validator;
  final Iterable<String>? autofill;
  final String? ejemplo;
  final int? maximo;
  final int lineas;

  const CampoTexto({
    super.key,
    required this.etiqueta,
    required this.controller,
    this.teclado,
    this.validator,
    this.autofill,
    this.ejemplo,
    this.maximo,
    this.lineas = 1,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: controller,
          keyboardType: teclado,
          autofillHints: autofill,
          textInputAction: lineas > 1 ? TextInputAction.newline : TextInputAction.next,
          validator: validator,
          maxLength: maximo,
          minLines: 1,
          maxLines: lineas,
          decoration: InputDecoration(labelText: etiqueta, hintText: ejemplo, counterText: ''),
        ),
      );
}

class CampoClave extends StatefulWidget {
  final String etiqueta;
  final String? ayuda;
  final TextEditingController controller;
  final String? Function(String?) validator;
  final VoidCallback? onEnviar;

  const CampoClave({
    super.key,
    required this.etiqueta,
    this.ayuda,
    required this.controller,
    required this.validator,
    this.onEnviar,
  });

  @override
  State<CampoClave> createState() => _CampoClaveState();
}

class _CampoClaveState extends State<CampoClave> {
  bool _oculta = true;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextFormField(
          controller: widget.controller,
          obscureText: _oculta,
          autofillHints: const [AutofillHints.password],
          textInputAction:
              widget.onEnviar == null ? TextInputAction.next : TextInputAction.done,
          onFieldSubmitted: (_) => widget.onEnviar?.call(),
          validator: widget.validator,
          decoration: InputDecoration(
            labelText: widget.etiqueta,
            helperText: widget.ayuda,
            suffixIcon: IconButton(
              tooltip: _oculta ? 'Mostrar contraseña' : 'Ocultar contraseña',
              onPressed: () => setState(() => _oculta = !_oculta),
              icon: Icon(_oculta ? Iconos.ver : Iconos.ocultar),
            ),
          ),
        ),
      );
}

/// Botón que muestra una espera mientras se hace el trabajo.
class BotonEnviar extends StatelessWidget {
  final String texto;
  final bool cargando;
  final VoidCallback onTap;
  const BotonEnviar({super.key, required this.texto, required this.cargando, required this.onTap});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: cargando ? null : onTap,
          child: cargando
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2.5, color: Paleta.tinta),
                )
              : Text(texto),
        ),
      );
}

String? validarEmail(String? v) {
  if (v == null || v.trim().isEmpty) return 'Introduce tu email';
  return v.contains('@') ? null : 'Email no válido';
}
