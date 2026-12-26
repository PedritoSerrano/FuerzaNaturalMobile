import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_fuerza_natural_login/core/theme/app_theme.dart';
import 'package:flutter_fuerza_natural_login/core/theme/iconos.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/auth/auth_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/explorar/explorar_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/navigation/navigation_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/organizar/organizar_cubit.dart';
import 'package:flutter_fuerza_natural_login/features/bloc/reservas/mis_reservas_bloc.dart';
import 'package:flutter_fuerza_natural_login/features/ui/explorar_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/organizar_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/reservas_page.dart';
import 'package:flutter_fuerza_natural_login/features/ui/perfil_page.dart';

class MainShell extends StatelessWidget {
  const MainShell({super.key});

  @override
  Widget build(BuildContext context) {
    final authState = context.read<AuthBloc>().state;
    final userId =
        authState is AuthAuthenticated ? authState.user.id : null;

    return MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => MisReservasBloc()
            ..add(const MisReservasLoadRequested()),
        ),
        BlocProvider(create: (_) => OrganizarCubit()),
        BlocProvider(
          create: (_) => ExplorarBloc(currentUserId: userId)
            ..add(const ExplorarLoadRequested()),
        ),
      ],
      child: BlocListener<NavigationBloc, NavigationState>(
        listenWhen: (prev, curr) =>
            prev.currentIndex != curr.currentIndex || prev.organiza != curr.organiza,
        listener: (context, state) {
          // También al entrar en la app: la pestaña lleva la cuenta de las reservas por responder.
          if (state.organiza) context.read<OrganizarCubit>().cargar();
          switch (state.currentIndex) {
            case 0:
              context
                  .read<ExplorarBloc>()
                  .add(const ExplorarLoadRequested());
            case 1:
              context
                  .read<MisReservasBloc>()
                  .add(const MisReservasLoadRequested());
          }
        },
        child: BlocBuilder<NavigationBloc, NavigationState>(
          builder: (context, state) {
            return Scaffold(
              body: IndexedStack(
                index: state.currentIndex,
                children: [
                  const ExplorarPage(),
                  const ReservasPage(),
                  const PerfilPage(),
                  if (state.organiza) const OrganizarPage(),
                ],
              ),
              bottomNavigationBar:
                  _BottomNav(currentIndex: state.currentIndex, organiza: state.organiza),
            );
          },
        ),
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final bool organiza;
  const _BottomNav({required this.currentIndex, required this.organiza});

  @override
  Widget build(BuildContext context) {
    // Perfil siempre es la última que se ve, aunque Organizar se haya añadido después.
    final paginas = [0, 1, if (organiza) 3, 2];
    return DecoratedBox(
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: Paleta.linea))),
      child: NavigationBar(
        selectedIndex: paginas.indexOf(currentIndex),
        onDestinationSelected: (i) =>
            context.read<NavigationBloc>().add(NavigationTabChanged(paginas[i])),
        destinations: [
          const NavigationDestination(icon: Icon(Iconos.buscar), label: 'Explorar'),
          const NavigationDestination(icon: Icon(Iconos.calendario), label: 'Reservas'),
          if (organiza)
            NavigationDestination(
              icon: BlocBuilder<OrganizarCubit, OrganizarState>(
                builder: (_, state) => Badge.count(
                  count: state.pendientes.length,
                  isLabelVisible: state.pendientes.isNotEmpty,
                  backgroundColor: Paleta.naranja,
                  child: const Icon(Iconos.organizar),
                ),
              ),
              label: 'Organizar',
            ),
          const NavigationDestination(icon: Icon(Iconos.persona), label: 'Perfil'),
        ],
      ),
    );
  }
}
