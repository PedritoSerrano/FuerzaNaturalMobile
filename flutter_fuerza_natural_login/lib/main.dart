import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_fuerza_natural_login/core/services/api_service.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/auth/auth_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/navigation/navigation_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/login_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/main_shell.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/app_error_widget.dart';
import 'package:flutter_fuerza_natural_login/features/ui/widgets/comunes.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Los registros llevan datos personales: solo en desarrollo.
  if (kReleaseMode) debugPrint = (_, {wrapWidth}) {};
  runApp(const FuerzaNaturalApp());
}

class FuerzaNaturalApp extends StatelessWidget {
  const FuerzaNaturalApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => AuthBloc()..add(const AuthCheckRequested()),
      child: MaterialApp(
        title: 'Fuerza Natural',
        debugShowCheckedModeBanner: false,
        theme: temaFuerzaNatural(),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const _AppRouter(),
      ),
    );
  }
}

class _AppRouter extends StatefulWidget {
  const _AppRouter();

  @override
  State<_AppRouter> createState() => _AppRouterState();
}

class _AppRouterState extends State<_AppRouter> {
  StreamSubscription<void>? _unauthorizedSub;
  bool _forcingLogout = false;

  @override
  void initState() {
    super.initState();
    _unauthorizedSub = ApiService().unauthorizedStream.listen((_) {
      if (mounted && !_forcingLogout) {
        _forcingLogout = true;
        context.read<AuthBloc>().add(const AuthForceLogout());
        
        Future.delayed(const Duration(seconds: 2), () => _forcingLogout = false);
      }
    });
  }

  @override
  void dispose() {
    _unauthorizedSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (_, current) => current is AuthError || current is AuthUnauthenticated,
      listener: (context, state) {
        if (state is AuthError) {
          avisar(context, state.message, error: true);
        } else {
          // La sesión puede caducar con otra pantalla abierta encima.
          Navigator.of(context).popUntil((ruta) => ruta.isFirst);
        }
      },
      child: BlocBuilder<AuthBloc, AuthState>(
        // Al enviar el formulario de acceso se mantiene en pantalla: así no se
        // pierde lo escrito si la contraseña es incorrecta.
        buildWhen: (previous, current) => !(current is AuthLoading &&
            (previous is AuthUnauthenticated || previous is AuthError)),
        builder: (context, state) {
          if (state is AuthLoading || state is AuthInitial) {
            return const Scaffold(
              body: Cargando(),
            );
          }

          if (state is AuthSinConexion) {
            return Scaffold(
              body: AppErrorWidget(
                mensaje: state.message,
                onRetry: () => context.read<AuthBloc>().add(const AuthCheckRequested()),
              ),
            );
          }

          if (state is AuthAuthenticated) {
            return BlocProvider(
              create: (_) => NavigationBloc(),
              child: const MainShell(),
            );
          }

          
          return const LoginPage();
        },
      ),
    );
  }
}
