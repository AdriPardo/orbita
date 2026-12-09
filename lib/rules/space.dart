import 'dart:math';

import 'package:orbita/rules/object_color.dart';

/// World units: the screen is 1 unit wide, y grows upward. Positions are
/// independent of the device; the playfield scales them by its width.

/// What a planet does besides holding an orbit.
enum PlanetKind { normal, coin, drifting, unstable, tight }

class Planet {
  Planet({
    required this.id,
    required this.baseX,
    required this.y,
    required this.radius,
    required this.orbit,
    required this.color,
    this.kind = PlanetKind.normal,
    this.driftAmplitude = 0,
    this.driftPeriod = 4,
    this.driftPhase = 0,
  }) : x = baseX;

  final int id;
  final double baseX;
  double x;
  final double y;

  /// Radius of the planet body.
  final double radius;

  /// Radius of the orbit the ship flies on and the capture distance.
  final double orbit;
  final ObjectColor color;
  final PlanetKind kind;
  final double driftAmplitude;
  final double driftPeriod;
  final double driftPhase;

  /// True once the gold moon was collected.
  bool coinTaken = false;

  /// Seconds the ship has spent on this planet, for unstable stars.
  double heldFor = 0;

  /// True once an unstable star collapsed. It is removed soon after.
  bool collapsed = false;

  bool get unstable => kind == PlanetKind.unstable;

  void advance(double time) {
    if (driftAmplitude > 0) {
      x =
          baseX +
          driftAmplitude * sin(time * 2 * pi / driftPeriod + driftPhase);
    }
  }
}

/// The player's ship. Either on an orbit or flying straight.
class Ship {
  Ship({required this.planetId, required this.angle, this.direction = 1});

  /// Planet the ship orbits, or null while flying.
  int? planetId;

  /// Angle on the orbit, radians, counterclockwise from +x.
  double angle;

  /// 1 counterclockwise, -1 clockwise.
  int direction;

  double x = 0;
  double y = 0;
  double vx = 0;
  double vy = 0;

  /// Planet the ship last left. It cannot catch the ship again mid-flight.
  int? launchedFrom;

  /// Distance flown since the last launch.
  double flown = 0;

  bool get flying => planetId == null;
}

/// A rock that crosses the screen sideways.
class Meteor {
  Meteor({
    required this.id,
    required this.x,
    required this.y,
    required this.vx,
    required this.radius,
  });

  final int id;
  double x;
  final double y;
  final double vx;
  final double radius;

  /// Set once it hit the ship. Hit meteors burst and are removed.
  bool hit = false;

  /// Closest it came to the ship. A close pass counts as a dodge.
  double closest = double.infinity;
}
