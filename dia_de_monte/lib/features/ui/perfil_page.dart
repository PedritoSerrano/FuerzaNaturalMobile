import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:dia_de_monte/core/formato.dart';
import 'package:dia_de_monte/core/models/user_model.dart';
import 'package:dia_de_monte/core/services/auth_repository.dart';
import 'package:dia_de_monte/core/theme/app_theme.dart';
import 'package:dia_de_monte/core/theme/iconos.dart';
import 'package:dia_de_monte/features/bloc/auth/auth_bloc.dart';
import 'package:dia_de_monte/features/bloc/navigation/navigation_bloc.dart';
import 'package:dia_de_monte/features/bloc/perfil/perfil_bloc.dart';
import 'package:dia_de_monte/features/ui/creditos_page.dart';
import 'package:dia_de_monte/features/ui/mis_fincas_page.dart';
import 'package:dia_de_monte/features/ui/mis_resenas_page.dart';
import 'package:dia_de_monte/features/ui/widgets/acceso.dart';
import 'package:dia_de_monte/features/ui/widgets/app_error_widget.dart';
import 'package:dia_de_monte/features/ui/widgets/comunes.dart';
class PerfilPage extends StatelessWidget {
  const PerfilPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => PerfilBloc()..add(const PerfilLoadRequested()),
      // Al entrar en la pestaña se actualiza: puede haber una reserva nueva.
      child: BlocListener<NavigationBloc, NavigationState>(
        listenWhen: (antes, ahora) => antes.currentIndex != 2 && ahora.currentIndex == 2,
        listener: (context, _) => context.read<PerfilBloc>().add(const PerfilLoadRequested()),
        child: BlocListener<PerfilBloc, PerfilState>(
          listener: (context, state) {
            if (state is! PerfilLoaded) return;
            context.read<NavigationBloc>().add(NavigationOrganizaCambiado(state.user.fincasCount > 0));
          },
          child: const _PerfilView(),
        ),
      ),
    );
  }
}

class _PerfilView extends StatelessWidget {
  const _PerfilView();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PerfilBloc, PerfilState>(
      builder: (context, state) {
        if (state is PerfilLoading || state is PerfilInitial) {
          return const Scaffold(
            body: Cargando(),
          );
        }
        if (state is PerfilLoaded) {
          return _buildLoaded(context, state);
        }
        final mensaje = state is PerfilError ? state.mensaje : 'No se pudo cargar el perfil.';
        return Scaffold(
          body: AppErrorWidget(
            mensaje: mensaje,
            onRetry: () =>
                context.read<PerfilBloc>().add(const PerfilLoadRequested()),
          ),
        );
      },
    );
  }

  Widget _buildLoaded(BuildContext context, PerfilLoaded state) {
    final user = state.user;
    final reservas = contar(user.reservasRealizadas, 'reserva');
    final resenas = contar(user.valoracionesCount, 'reseña');
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(margen, 18, margen, 32),
            children: [
              Text(user.nombreCompleto, style: Textos.pantalla),
              const SizedBox(height: 6),
              Text('$reservas y $resenas desde ${user.fechaRegistro.year}',
                  style: Textos.suave.copyWith(fontSize: 16)),
              const SizedBox(height: 18),
              for (final dato in [user.email, user.telefono, user.ubicacion])
                if (dato != null && dato.isNotEmpty) Text(dato),
              const SizedBox(height: 14),
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton(
                  onPressed: () => _editar(context, user),
                  child: const Text('Editar mis datos'),
                ),
              ),
              const SizedBox(height: 30),
              Linea(
                icono: Iconos.finca,
                texto: 'Mis fincas',
                detalle: user.fincasCount == 0
                    ? 'Publica la tuya y recibe reservas'
                    : contar(user.fincasCount, 'publicada'),
                alPulsar: () => _abrir(context, const MisFincasPage()),
              ),
              Linea(
                icono: Iconos.estrella,
                texto: 'Mis reseñas',
                alPulsar: () => _abrir(context, const MisResenasPage()),
              ),
              Linea(
                icono: Iconos.salir,
                texto: 'Cerrar sesión',
                alPulsar: () => context.read<AuthBloc>().add(const AuthLogoutRequested()),
              ),
              const Divider(),
              const SizedBox(height: 26),
              // Hay que tenerlo, pero casi nunca se busca: va junto y en pequeño.
              Wrap(
                spacing: 20,
                children: [
                  _menor('Condiciones de uso', () => abrirWeb(context, '/condiciones')),
                  _menor('Privacidad', () => abrirWeb(context, '/privacidad')),
                  _menor('Autores de fotos y mapas', () => _abrir(context, const CreditosPage())),
                  _menor('Borrar mi cuenta', () => abrirHoja<void>(context, const _BorrarCuentaSheet()),
                      color: Paleta.rojo),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _menor(String texto, VoidCallback alPulsar, {Color color = Paleta.tinta2}) => TextButton(
        style: TextButton.styleFrom(foregroundColor: color, padding: EdgeInsets.zero),
        onPressed: alPulsar,
        child: Text(texto),
      );

  /// Al volver se piden los datos otra vez: puede haber fincas o reseñas nuevas.
  Future<void> _abrir(BuildContext context, Widget pagina) async {
    final bloc = context.read<PerfilBloc>();
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => pagina));
    if (!bloc.isClosed) bloc.add(const PerfilLoadRequested());
  }

  void _editar(BuildContext context, UserModel user) => abrirHoja<void>(
        context,
        BlocProvider.value(
          value: context.read<PerfilBloc>(),
          child: _EditarPerfilSheet(user: user),
        ),
      );
}

class _EditarPerfilSheet extends StatefulWidget {
  final UserModel user;
  const _EditarPerfilSheet({required this.user});

  @override
  State<_EditarPerfilSheet> createState() => _EditarPerfilSheetState();
}

class _EditarPerfilSheetState extends State<_EditarPerfilSheet> {
  late final TextEditingController _nombreCtrl;
  late final TextEditingController _apellidosCtrl;
  late final TextEditingController _telefonoCtrl;
  late final TextEditingController _ubicacionCtrl;
  late final _comercialCtrl = TextEditingController(text: widget.user.nombreComercial ?? '');
  late final _whatsappCtrl = TextEditingController(
      text: widget.user.whatsapp == null ? '' : '+${widget.user.whatsapp}');
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _nombreCtrl   = TextEditingController(text: widget.user.nombre);
    _apellidosCtrl= TextEditingController(text: widget.user.apellidos ?? '');
    _telefonoCtrl = TextEditingController(text: widget.user.telefono ?? '');
    _ubicacionCtrl= TextEditingController(text: widget.user.ubicacion ?? '');
  }

  @override
  void dispose() {
    _nombreCtrl.dispose();
    _apellidosCtrl.dispose();
    _telefonoCtrl.dispose();
    _ubicacionCtrl.dispose();
    _comercialCtrl.dispose();
    _whatsappCtrl.dispose();
    super.dispose();
  }

  Future<void> _guardar() async {
    final nombre = _nombreCtrl.text.trim();
    if (nombre.isEmpty) {
      setState(() => _error = 'El nombre no puede estar vacío.');
      return;
    }
    setState(() { _loading = true; _error = null; });
    try {
      await AuthRepository().updateMiPerfil(
        nombre:    nombre,
        apellidos: _apellidosCtrl.text.trim().isNotEmpty ? _apellidosCtrl.text.trim() : null,
        telefono:  _telefonoCtrl.text.trim().isNotEmpty  ? _telefonoCtrl.text.trim()  : null,
        ubicacion: _ubicacionCtrl.text.trim().isNotEmpty ? _ubicacionCtrl.text.trim() : null,
        nombreComercial: widget.user.fincasCount > 0 ? _comercialCtrl.text.trim() : null,
        whatsapp: widget.user.fincasCount > 0 ? _whatsappCtrl.text.trim() : null,
      );
      if (mounted) {
        context.read<PerfilBloc>().add(const PerfilLoadRequested());
        Navigator.pop(context);
        avisar(context, 'Perfil actualizado');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return HojaInferior(
      titulo: 'Editar mis datos',
      children: [
        CampoTexto(etiqueta: 'Nombre', controller: _nombreCtrl),
        CampoTexto(etiqueta: 'Apellidos', controller: _apellidosCtrl),
        CampoTexto(
          etiqueta: 'Teléfono',
          controller: _telefonoCtrl,
          teclado: TextInputType.phone,
        ),
        CampoTexto(etiqueta: 'Ciudad', controller: _ubicacionCtrl),
        if (widget.user.fincasCount > 0) ...[
          CampoTexto(etiqueta: 'Nombre comercial, el que ven tus clientes', controller: _comercialCtrl),
          CampoTexto(
            etiqueta: 'WhatsApp (opcional), lo ve cualquiera',
            controller: _whatsappCtrl,
            teclado: TextInputType.phone,
          ),
        ],
        if (_error != null) ...[
          Text(_error!, style: Textos.error),
          const SizedBox(height: 12),
        ],
        BotonEnviar(texto: 'Guardar cambios', cargando: _loading, onTap: _guardar),
      ],
    );
  }
}

class _BorrarCuentaSheet extends StatefulWidget {
  const _BorrarCuentaSheet();

  @override
  State<_BorrarCuentaSheet> createState() => _BorrarCuentaSheetState();
}

class _BorrarCuentaSheetState extends State<_BorrarCuentaSheet> {
  final _clave = TextEditingController();
  bool _borrando = false;
  String? _error;

  @override
  void dispose() {
    _clave.dispose();
    super.dispose();
  }

  Future<void> _borrar() async {
    if (_clave.text.isEmpty) {
      setState(() => _error = 'Escribe tu contraseña.');
      return;
    }
    setState(() { _borrando = true; _error = null; });
    final auth = context.read<AuthBloc>();
    try {
      await AuthRepository().borrarCuenta(_clave.text);
      auth.add(const AuthForceLogout());
    } catch (e) {
      if (mounted) setState(() { _borrando = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => HojaInferior(
        titulo: 'Borrar mi cuenta',
        subtitulo: 'Se borran tus datos personales, se cancelan tus reservas pendientes y se retiran tus fincas. '
            'No se puede deshacer.',
        children: [
          CampoClave(etiqueta: 'Contraseña', controller: _clave, validator: (_) => null),
          if (_error != null) ...[Text(_error!, style: Textos.error), const SizedBox(height: 12)],
          BotonRojo(texto: _borrando ? 'Borrando…' : 'Borrar mi cuenta', onTap: _borrando ? null : _borrar),
        ],
      );
}
