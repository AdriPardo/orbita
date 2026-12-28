import 'dart:math';

import 'package:orbita/game/orbita_playfield.dart';
import 'package:orbita/rules/round.dart';
import 'package:orbita/rules/round_config.dart';
import 'package:orbita/rules/space.dart';

const double _dt = 1 / 120;

/// A round with no novelties and plenty of lives, for tests that only need
/// landings and misses.
Round quietRound({int lives = 3}) {
  return Round(
    config: RoundConfig(startingLives: lives, novelties: const <NoveltyStep>[]),
  );
}

/// Waits for a good aim, jumps, and flies until the ship lands, [times]
/// times. Returns how many landings happened.
int land(Round round, [int times = 1]) {
  var landed = 0;
  for (var i = 0; i < times && !round.isGameOver; i++) {
    final int before = round.objectsSorted;
    var guard = 0;
    while (round.aim() == null && guard++ < 20000) {
      round.tick(_dt);
    }
    if (!round.jump()) {
      continue;
    }
    guard = 0;
    while (round.ship.flying && !round.isGameOver && guard++ < 20000) {
      round.tick(_dt);
    }
    if (round.objectsSorted > before) {
      landed += 1;
    }
  }
  return landed;
}

/// Jumps into empty space [times] times, losing a life each time. A jump
/// that lands after all (a drifting planet can wander into the line) is
/// simply tried again.
void miss(Round round, [int times = 1]) {
  for (var i = 0; i < times && !round.isGameOver; i++) {
    final int lives = round.lives;
    var guard = 0;
    while (round.lives == lives && !round.isGameOver && guard++ < 60000) {
      if (round.isPaused) {
        round.resume();
      }
      final bool ready =
          !round.ship.flying &&
          !round.frozen &&
          !round.shielded &&
          round.aim() == null;
      if (ready) {
        round.jump();
      }
      round.tick(_dt);
    }
  }
}

/// True when a jump now would land close to the target's center.
bool perfectLine(Round round, {double share = 0.3}) {
  final (Planet, double)? aim = round.aim();
  if (aim == null) {
    return false;
  }
  final Planet p = aim.$1;
  final double d = round.ship.direction.toDouble();
  final double ux = -sin(round.ship.angle) * d;
  final double uy = cos(round.ship.angle) * d;
  final double rx = p.x - round.ship.x;
  final double ry = p.y - round.ship.y;
  return (rx * uy - ry * ux).abs() <= p.orbit * share;
}

/// Plays the field forward without rendering: jumps on a near-perfect line
/// and dodges nothing on purpose. Lives are topped up when [immortal].
void autoplay(OrbitaPlayfield game, double seconds, {bool immortal = false}) {
  for (double t = 0; t < seconds; t += 0.02) {
    game.update(0.02);
    if (perfectLine(game.round, share: 0.45)) {
      game.tap();
    }
    if (immortal && game.round.lives < 3) {
      game.round.lives = 3;
    }
  }
}

/// Ends the round by jumping into empty space until no lives are left.
void loseAll(OrbitaPlayfield game) {
  game.round.lives = 1;
  miss(game.round, 1);
  game.syncHud();
}
