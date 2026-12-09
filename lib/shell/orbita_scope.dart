import 'package:flutter/widgets.dart';

import 'package:orbita/progression/player_progress.dart';
import 'package:orbita/services/orbita_services.dart';

/// Provides the save, audio, and seams to every route.
class OrbitaScope extends InheritedNotifier<PlayerProgress> {
  OrbitaScope({required this.services, required super.child, super.key})
    : super(notifier: services.progress);

  final OrbitaServices services;

  static OrbitaServices of(BuildContext context) {
    final OrbitaScope? scope = context
        .dependOnInheritedWidgetOfExactType<OrbitaScope>();
    assert(scope != null, 'OrbitaScope is missing above this widget');
    return scope!.services;
  }

  static OrbitaServices? maybeOf(BuildContext context) {
    return context.getInheritedWidgetOfExactType<OrbitaScope>()?.services;
  }

  /// Subscribes when the scope is present, and returns null when it is not.
  static OrbitaServices? watch(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<OrbitaScope>()?.services;
  }
}
