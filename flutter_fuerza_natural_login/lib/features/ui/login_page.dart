import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/services/auth_repository.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/auth/auth_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/register_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/acceso.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    context.read<AuthBloc>().add(AuthLoginRequested(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: PantallaAcceso(
        conFoto: true,
        titulo: 'Reserva tu día de monte',
        subtitulo: 'Fincas de caza y visitas por toda España.',
        children: [
          CampoTexto(
            etiqueta: 'Email',
            controller: _emailController,
            teclado: TextInputType.emailAddress,
            autofill: const [AutofillHints.email],
            validator: validarEmail,
          ),
          CampoClave(
            etiqueta: 'Contraseña',
            controller: _passwordController,
            onEnviar: _submit,
            validator: (v) => v == null || v.isEmpty ? 'Introduce tu contraseña' : null,
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(padding: EdgeInsets.zero),
              onPressed: () async {
                final aviso =
                    await abrirHoja<String>(context, _ClaveOlvidadaSheet(email: _emailController.text.trim()));
                if (aviso != null && context.mounted) avisar(context, aviso);
              },
              child: const Text('He olvidado la contraseña'),
            ),
          ),
          const SizedBox(height: 4),
          BlocBuilder<AuthBloc, AuthState>(
            builder: (_, state) => BotonEnviar(
              texto: 'Entrar',
              cargando: state is AuthLoading,
              onTap: _submit,
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const RegisterPage()),
            ),
            child: const Text('Crear una cuenta'),
          ),
        ],
      ),
    );
  }
}

class _ClaveOlvidadaSheet extends StatefulWidget {
  final String email;
  const _ClaveOlvidadaSheet({required this.email});

  @override
  State<_ClaveOlvidadaSheet> createState() => _ClaveOlvidadaSheetState();
}

class _ClaveOlvidadaSheetState extends State<_ClaveOlvidadaSheet> {
  late final _email = TextEditingController(text: widget.email);
  bool _enviando = false;
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final fallo = validarEmail(_email.text);
    if (fallo != null) {
      setState(() => _error = fallo);
      return;
    }
    setState(() { _enviando = true; _error = null; });
    try {
      final aviso = await AuthRepository().pedirNuevaClave(_email.text.trim());
      if (mounted) Navigator.pop(context, aviso);
    } catch (e) {
      if (mounted) setState(() { _enviando = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Cambia tu contraseña',
        subtitulo: 'Te enviamos un enlace para elegir otra.',
        children: [
          CampoTexto(etiqueta: 'Email', controller: _email, teclado: TextInputType.emailAddress),
          if (_error != null) ...[Text(_error!, style: Textos.error), const SizedBox(height: 12)],
          BotonEnviar(texto: 'Enviar enlace', cargando: _enviando, onTap: _enviar),
        ],
      );
}
