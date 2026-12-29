import 'package:flutter_bloc/flutter_bloc.dart';

part 'navigation_event.dart';
part 'navigation_state.dart';

class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  NavigationBloc() : super(const NavigationState()) {
    on<NavigationTabChanged>((event, emit) {
      emit(state.copyWith(currentIndex: event.tabIndex));
    });
    on<NavigationOrganizaCambiado>((event, emit) => emit(state.copyWith(organiza: event.organiza)));
  }
}
