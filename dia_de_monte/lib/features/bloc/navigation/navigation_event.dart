part of 'navigation_bloc.dart';

abstract class NavigationEvent {
  const NavigationEvent();
}

class NavigationTabChanged extends NavigationEvent {
  final int tabIndex;
  const NavigationTabChanged(this.tabIndex);
}

class NavigationOrganizaCambiado extends NavigationEvent {
  final bool organiza;
  const NavigationOrganizaCambiado(this.organiza);
}
