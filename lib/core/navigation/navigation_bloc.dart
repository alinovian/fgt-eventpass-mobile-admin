import 'package:flutter_bloc/flutter_bloc.dart';
import 'navigation_event.dart';
import 'navigation_state.dart';

/// BLoC for managing bottom navigation and drawer state
/// Handles tab switching and maintains selected index
class NavigationBloc extends Bloc<NavigationEvent, NavigationState> {
  NavigationBloc() : super(const NavigationState()) {
    on<NavigationTabChanged>((event, emit) {
      emit(state.copyWith(selectedIndex: event.tabIndex));
    });
  }
}
