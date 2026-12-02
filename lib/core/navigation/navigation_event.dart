import 'package:equatable/equatable.dart';

/// Base class for all navigation events
abstract class NavigationEvent extends Equatable {
  const NavigationEvent();

  @override
  List<Object?> get props => [];
}

/// Event triggered when navigation tab is changed
class NavigationTabChanged extends NavigationEvent {
  final int tabIndex;
  const NavigationTabChanged(this.tabIndex);

  @override
  List<Object?> get props => [tabIndex];
}
