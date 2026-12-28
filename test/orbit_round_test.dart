import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

import 'package:orbita/rules/object_color.dart';
import 'package:orbita/rules/round.dart';
import 'package:orbita/rules/round_config.dart';
import 'package:orbita/rules/round_event.dart';
import 'package:orbita/rules/space.dart';

/// Plays like a decent player: jumps when the line hits a planet and no
/// meteor sits right on the path.
int autopilot(Round round, {double seconds = 120, double skill = 1}) {
  const double dt = 1 / 60;
  final Random reaction = Random(3);
  var steps = 0;
  while (round.elapsed < seconds && !round.isGameOver && steps < 200000) {
    steps += 1;
    round.tick(dt);
    final (Planet, double)? aim = round.aim();
    if (aim != null && aim.$1.y > round.ship.y - 0.05) {
      if (reaction.nextDouble() < skill) {
        round.jump();
      }
    }
  }
  return round.objectsSorted;
}

void main() {
  test('a fresh round orbits the first planet', () {
    final Round round = Round(random: Random(1));
    expect(round.ship.flying, isFalse);
    expect(round.planets.length, greaterThan(4));
    final double before = round.ship.angle;
    round.tick(0.2);
    expect(round.ship.angle, isNot(before));
    expect(round.lives, 3);
  });

  test('jumping leaves the orbit and a good aim lands on the next planet', () {
    final Round round = Round(random: Random(2));
    var guard = 0;
    while (round.aim() == null && guard++ < 2000) {
      round.tick(1 / 120);
    }
    expect(round.aim(), isNotNull);
    final int target = round.aim()!.$1.id;
    expect(round.jump(), isTrue);
    expect(round.ship.flying, isTrue);
    expect(round.jump(), isFalse);
    guard = 0;
    while (round.ship.flying && guard++ < 2000) {
      round.tick(1 / 120);
    }
    expect(round.ship.planetId, target);
    expect(round.objectsSorted, 1);
    expect(round.score, greaterThanOrEqualTo(10));
    expect(round.lastEvent, RoundEvent.correct);
  });

  test('a jump into empty space costs a life and brings the ship back', () {
    final Round round = Round(random: Random(4));
    var guard = 0;
    // Wait until the line misses everything.
    while (round.aim() != null && guard++ < 2000) {
      round.tick(1 / 120);
    }
    expect(round.jump(), isTrue);
    guard = 0;
    while (round.lives == 3 && guard++ < 4000) {
      round.tick(1 / 120);
    }
    expect(round.lives, 2);
    expect(round.livesLostToMisses, 1);
    expect(round.ship.flying, isFalse);
    expect(round.combo, 0);
  });

  test('a decent player keeps going and speed grows without a cap', () {
    final Round round = Round(
      random: Random(5),
      config: const RoundConfig(startingLives: 99),
    );
    final int landed = autopilot(round, seconds: 90);
    expect(landed, greaterThan(25));
    expect(round.topSpeed, greaterThan(1.2));
    final Round later = Round(
      random: Random(5),
      config: const RoundConfig(startingLives: 99),
    );
    autopilot(later, seconds: 400);
    expect(later.topSpeed, greaterThan(round.topSpeed));
  });

  test('novelties arrive one at a time, with a gap', () {
    final Round round = Round(
      random: Random(6),
      config: const RoundConfig(startingLives: 99),
    );
    final List<(Novelty, double)> seen = <(Novelty, double)>[];
    var serial = 0;
    const double dt = 1 / 60;
    while (round.elapsed < 400 && !round.isGameOver) {
      round.tick(dt);
      if (round.unlockSerial != serial) {
        serial = round.unlockSerial;
        seen.add((round.lastUnlockedKind!, round.elapsed));
      }
      if (round.aim() != null) {
        round.jump();
      }
    }
    expect(seen.length, greaterThanOrEqualTo(3));
    expect(seen.first.$1, Novelty.coin);
    for (var i = 1; i < seen.length; i++) {
      expect(seen[i].$2 - seen[i - 1].$2, greaterThanOrEqualTo(11.9));
    }
  });

  test('a known novelty joins without freezing the sky', () {
    final Round fresh = Round(random: Random(7));
    final Round known = Round(
      random: Random(7),
      knownNovelties: <String>{noveltyKey(Novelty.coin)},
    );
    for (final Round r in <Round>[fresh, known]) {
      while (r.unlockSerial == 0 && r.elapsed < 120 && !r.isGameOver) {
        r.tick(1 / 60);
        if (r.aim() != null) {
          r.jump();
        }
      }
    }
    expect(fresh.lastUnlockAnnounced, isTrue);
    expect(fresh.frozen, isTrue);
    expect(known.lastUnlockAnnounced, isFalse);
    expect(known.frozen, isFalse);
  });

  test('pause stops time; continue brings a lost round back once', () {
    final Round round = Round(random: Random(8));
    round.pause();
    final double angle = round.ship.angle;
    round.tick(1);
    expect(round.ship.angle, angle);
    round.resume();
    // Lose every life by jumping into nothing.
    var guard = 0;
    while (!round.isGameOver && guard++ < 100000) {
      round.tick(1 / 60);
      if (round.aim() == null) {
        round.jump();
      }
    }
    expect(round.isGameOver, isTrue);
    expect(round.continueOnce(), isTrue);
    expect(round.lives, 1);
    expect(round.continueOnce(), isFalse);
  });

  test('result carries landings, perfects and colors', () {
    final Round round = Round(random: Random(9));
    autopilot(round, seconds: 40);
    final result = round.toResult();
    expect(result.objectsSorted, round.objectsSorted);
    expect(
      result.sortedByColor.fold<int>(0, (int a, int b) => a + b),
      round.objectsSorted,
    );
    expect(result.perfectSorts, lessThanOrEqualTo(result.objectsSorted));
    expect(result.durationSeconds, closeTo(round.elapsed, 1e-9));
  });

  test('the daily sky is the same for the same seed', () {
    final Round a = Round(random: Random(42));
    final Round b = Round(random: Random(42));
    expect(
      a.planets.map((Planet p) => p.baseX).toList(),
      b.planets.map((Planet p) => p.baseX).toList(),
    );
    expect(ObjectColor.values.length, 5);
  });
}
