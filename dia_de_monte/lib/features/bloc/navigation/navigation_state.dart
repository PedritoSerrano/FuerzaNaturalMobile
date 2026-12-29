part of 'navigation_bloc.dart';

class NavigationState {
  final int currentIndex;

  /// Quien tiene fincas ve además la pestaña para gestionarlas.
  final bool organiza;
  const NavigationState({this.currentIndex = 0, this.organiza = false});

  NavigationState copyWith({int? currentIndex, bool? organiza}) => NavigationState(
        currentIndex: currentIndex ?? this.currentIndex,
        organiza: organiza ?? this.organiza,
      );
}
