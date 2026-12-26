import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/auth/auth_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _nombreCtrl = TextEditingController();
  final _apellidosCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _telefonoCtrl = TextEditingController();
  bool _acepta = false;
  bool _avisarAcepta = false;

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellidosCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _telefonoCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _avisarAcepta = !_acepta);
    if (!(_formKey.currentState?.validate() ?? false) || !_acepta) return;
    context.read<AuthBloc>().add(
          AuthRegisterRequested(
            nombre: _nombreCtrl.text.trim(),
            apellidos: _apellidosCtrl.text.trim(),
            email: _emailCtrl.text.trim(),
            password: _passwordCtrl.text,
            telefono: _telefonoCtrl.text.trim(),
          ),
        );
  }

  @override
  Widget build(BuildContext context) {
    // Los errores los muestra la pantalla principal, que escucha al mismo bloc.
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, current) => current is AuthAuthenticated,
      listener: (context, _) => Navigator.pop(context),
      child: Form(
        key: _formKey,
        child: PantallaAcceso(
          titulo: 'Crea tu cuenta',
          subtitulo: 'Con ella reservas jornadas y publicas tus fincas.',
          children: [
            CampoTexto(
              etiqueta: 'Nombre',
              controller: _nombreCtrl,
              autofill: const [AutofillHints.givenName],
              validator: (v) => v == null || v.trim().isEmpty ? 'Introduce tu nombre' : null,
            ),
            CampoTexto(
              etiqueta: 'Apellidos (opcional)',
              controller: _apellidosCtrl,
              autofill: const [AutofillHints.familyName],
            ),
            CampoTexto(
              etiqueta: 'Teléfono (opcional)',
              controller: _telefonoCtrl,
              teclado: TextInputType.phone,
              autofill: const [AutofillHints.telephoneNumber],
            ),
            CampoTexto(
              etiqueta: 'Email',
              controller: _emailCtrl,
              teclado: TextInputType.emailAddress,
              autofill: const [AutofillHints.email],
              validator: validarEmail,
            ),
            CampoClave(
              etiqueta: 'Contraseña',
              ayuda: 'Mínimo 8 caracteres',
              controller: _passwordCtrl,
              validator: (v) => (v ?? '').length < 8 ? 'Mínimo 8 caracteres' : null,
            ),
            CampoClave(
              etiqueta: 'Repite la contraseña',
              controller: _confirmCtrl,
              onEnviar: _submit,
              validator: (v) =>
                  v != _passwordCtrl.text ? 'Las contraseñas no coinciden' : null,
            ),
            CheckboxListTile(
              value: _acepta,
              onChanged: (v) => setState(() { _acepta = v!; _avisarAcepta = false; }),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: Paleta.tinta,
              title: const Text('Acepto las condiciones y he leído la política de privacidad'),
              subtitle: _avisarAcepta
                  ? const Text('Tienes que aceptarlas para crear la cuenta.', style: Textos.error)
                  : null,
            ),
            Wrap(
              spacing: 8,
              children: [
                TextButton(onPressed: () => abrirWeb(context, '/condiciones'), child: const Text('Condiciones')),
                TextButton(onPressed: () => abrirWeb(context, '/privacidad'), child: const Text('Privacidad')),
              ],
            ),
            const SizedBox(height: 8),
            BlocBuilder<AuthBloc, AuthState>(
              builder: (_, state) => BotonEnviar(
                texto: 'Crear cuenta',
                cargando: state is AuthLoading,
                onTap: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
