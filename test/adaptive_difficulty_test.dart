import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:orbita/progression/player_save.dart';
import 'package:orbita/progression/skill.dart';
import 'package:orbita/rules/adaptive_pace.dart';
import 'package:orbita/rules/round.dart';
import 'package:orbita/rules/round_config.dart';
import 'package:orbita/rules/round_result.dart';

import 'support/driver.dart';

/// A simple player: once a jump would land, reacts after [reaction] plus up
/// to [jitter] seconds and jumps, whether or not the line still hits. A
/// faster ship leaves a shorter window, so slow players miss more. With
/// probability 1 - [accuracy] a jump is simply mistimed.
RoundResult simulate({
  required PaceConfig pace,
  required double accuracy,
  double reaction = 0,
  double jitter = 0,
  int lives = 3,
  bool perfectOnly = false,
  int seed = 1,
  double limit = 600,
}) {
  final Random dice = Random(seed);
  final Round round = Round(
    config: RoundConfig(pace: pace, startingLives: lives),
    random: Random(seed),
  );
  double? jumpAt;
  for (double t = 0; t < limit && !round.isGameOver; t += 1 / 60) {
    round.tick(1 / 60);
    if (round.ship.flying || round.frozen) {
      jumpAt = null;
      continue;
    }
    if (jumpAt == null) {
      if (round.aim() != null && (!perfectOnly || perfectLine(round))) {
        jumpAt = t + reaction + dice.nextDouble() * jitter;
      }
      continue;
    }
    if (t < jumpAt) {
      continue;
    }
    jumpAt = null;
    if (dice.nextDouble() < accuracy) {
      round.jump();
    } else {
      // Mistimed: the line already passed the planet.
      while (round.aim() != null && !round.isGameOver) {
        round.tick(1 / 60);
        t += 1 / 60;
      }
      round.jump();
    }
  }
  return round.toResult();
}

/// Average round length of a weak player: slow to react, confused by colors.
double weakPlayer(PaceConfig pace) {
  var total = 0.0;
  for (var seed = 1; seed <= 12; seed++) {
    total += simulate(
      pace: pace,
      accuracy: 1,
      reaction: 0.08,
      jitter: 0.16,
      seed: seed,
    ).durationSeconds;
  }
  return total / 12;
}

void main() {
  group('AdaptivePace', () {
    test('fixed pace keeps the schedule in real seconds', () {
      final AdaptivePace pace = AdaptivePace(PaceConfig.fixed);
      for (var i = 0; i < 100; i++) {
        pace.noteCorrect(perfect: true);
        pace.advance(0.1, lives: 3, startingLives: 3);
      }
      expect(pace.clock, closeTo(10, 1e-9));
    });

    test('clean perfect sorts speed the clock up to the cap', () {
      final AdaptivePace pace = AdaptivePace(
        const PaceConfig(adaptive: true, maxPace: 1.6),
      );
      for (var i = 0; i < 200; i++) {
        pace.noteCorrect(perfect: true);
        pace.advance(0.1, lives: 3, startingLives: 3);
      }
      expect(pace.pace, closeTo(1.6, 0.01));
    });

    test('a mistake gives a breather, then the pace recovers', () {
      final AdaptivePace pace = AdaptivePace(
        const PaceConfig(adaptive: true, breatherSeconds: 5),
      );
      for (var i = 0; i < 8; i++) {
        pace.noteCorrect(perfect: false);
      }
      pace.noteMistake();
      pace.advance(0.1, lives: 2, startingLives: 3);
      expect(pace.breathing, isTrue);
      expect(pace.pace, closeTo(0.35, 1e-9));
      for (var i = 0; i < 200; i++) {
        pace.advance(0.1, lives: 2, startingLives: 3);
      }
      expect(pace.breathing, isFalse);
      expect(pace.relief, 0);
      expect(pace.pace, greaterThan(0.9));
    });

    test('the last life never runs faster than the cap', () {
      final AdaptivePace pace = AdaptivePace(
        const PaceConfig(adaptive: true, lastLifeCap: 0.8),
      );
      for (var i = 0; i < 12; i++) {
        pace.noteCorrect(perfect: true);
      }
      expect(pace.target(lives: 1, startingLives: 3), 0.8);
      expect(pace.target(lives: 3, startingLives: 3), greaterThan(1.5));
    });

    test('a head start begins the schedule later in', () {
      final Round round = Round(
        config: const RoundConfig(
          pace: PaceConfig(adaptive: true, headStartSeconds: 18),
        ),
      );
      round.tick(0.01);
      expect(round.difficultyClock, greaterThan(18));
      // The head start already counts toward the endless speed growth.
      expect(round.speedMultiplier, greaterThan(1.1));
    });
  });

  group('rounds with a simulated player', () {
    test('a strong player meets the hard part sooner', () {
      final RoundResult fixed = simulate(
        pace: PaceConfig.fixed,
        accuracy: 1,
        lives: 99,
        perfectOnly: true,
        limit: 90,
      );
      final RoundResult adaptive = simulate(
        pace: const PaceConfig(adaptive: true),
        accuracy: 1,
        lives: 99,
        perfectOnly: true,
        limit: 90,
      );
      expect(adaptive.reachedClock, greaterThan(fixed.reachedClock * 1.2));
    });

    test('a weak player lasts longer than on the fixed schedule', () {
      final double fixed = weakPlayer(PaceConfig.fixed);
      final double adaptive = weakPlayer(
        const SkillModel().paceFor(const PlayerSave.initial()),
      );
      // ignore: avoid_print
      print(
        'weak player: fixed ${fixed.toStringAsFixed(1)} s, '
        'adaptive ${adaptive.toStringAsFixed(1)} s',
      );
      expect(adaptive, greaterThanOrEqualTo(fixed));
    });
  });

  group('SkillModel', () {
    const SkillModel model = SkillModel();

    RoundResult reached(double clock, {String mode = 'endless'}) => RoundResult(
      score: 0,
      bestCombo: 0,
      bestCleanStreak: 0,
      mistakes: 3,
      objectsSorted: 0,
      durationSeconds: clock,
      difficultyStep: 0,
      scoreMarks: const [],
      gameOver: true,
      difficultyClock: clock,
      mode: mode,
    );

    test('a new player starts gently with no head start', () {
      final PaceConfig pace = model.paceFor(const PlayerSave.initial());
      expect(pace.adaptive, isTrue);
      expect(pace.startPace, lessThan(1));
      expect(pace.headStartSeconds, 0);
      expect(pace.startSpeed, 1);
    });

    test('a strong player starts with faster belts', () {
      PaceConfig paceAt(double rating) => model.paceFor(
        const PlayerSave.initial().copyWith(skillRating: rating),
      );
      expect(paceAt(80).startSpeed, 1);
      expect(paceAt(150).startSpeed, closeTo(1.1, 1e-9));
      expect(paceAt(400).startSpeed, closeTo(1.3, 1e-9));

      Round roundWith(PaceConfig pace) => Round(
        config: RoundConfig(pace: pace),
        random: Random(1),
      );
      final Round normal = roundWith(paceAt(80));
      final Round fast = roundWith(paceAt(400));
      expect(fast.shipSpeed / normal.shipSpeed, greaterThan(1.29));
    });

    test('a mercy round never starts with faster belts', () {
      final PlayerSave save = const PlayerSave.initial().copyWith(
        skillRating: 300,
        toughRounds: 2,
      );
      expect(model.paceFor(save).startSpeed, 1);
    });

    test('belts start near the speed the player already handles', () {
      PaceConfig paceAt(double comfort) => model.paceFor(
        const PlayerSave.initial().copyWith(
          skillRating: 150,
          comfortSpeed: comfort,
        ),
      );
      expect(paceAt(0).startSpeed, closeTo(1.1, 1e-9));
      expect(paceAt(2).startSpeed, closeTo(1.5, 1e-9));
      expect(paceAt(5).startSpeed, SkillModel.maxStartSpeed);
      // Only speed jumps ahead: the head start stays small, so new colors
      // and belts still come one at a time.
      expect(paceAt(5).headStartSeconds, lessThanOrEqualTo(24));
    });

    test('comfort speed follows the top speed of recent rounds', () {
      PlayerSave save = const PlayerSave.initial();
      save = model.update(
        save,
        const RoundResult(
          score: 0,
          bestCombo: 0,
          bestCleanStreak: 0,
          mistakes: 3,
          objectsSorted: 0,
          durationSeconds: 200,
          difficultyStep: 0,
          scoreMarks: <ScoreMark>[],
          gameOver: true,
          topSpeed: 2,
        ),
      );
      expect(save.comfortSpeed, 2);
      save = model.update(save, reached(40));
      expect(save.comfortSpeed, closeTo(2 * 0.7 + 1 * 0.3, 1e-9));
      final PlayerSave reloaded = PlayerSave.decode(save.encode());
      expect(reloaded.comfortSpeed, closeTo(save.comfortSpeed, 1e-9));
    });

    test('a round reports its top speed including the faster start', () {
      final Round round = Round(
        config: const RoundConfig(pace: PaceConfig(startSpeed: 1.5)),
      );
      round.tick(0.05);
      expect(round.toResult().topSpeed, closeTo(1.5, 0.01));
    });

    test('a strong rating starts faster and skips the opening', () {
      final PaceConfig pace = model.paceFor(
        const PlayerSave.initial().copyWith(skillRating: 200),
      );
      expect(pace.startPace, greaterThan(1.15));
      expect(pace.headStartSeconds, 20);
    });

    test('two short rounds in a row bring a mercy round', () {
      PlayerSave save = const PlayerSave.initial().copyWith(skillRating: 120);
      save = model.update(save, reached(40));
      expect(model.isMercy(save), isFalse);
      save = model.update(save, reached(40));
      expect(model.isMercy(save), isTrue);
      final PaceConfig pace = model.paceFor(save);
      expect(pace.headStartSeconds, 0);
      expect(pace.startPace, lessThanOrEqualTo(1));
      expect(pace.maxPace, lessThan(1.6));
      save = model.update(save, reached(130));
      expect(model.isMercy(save), isFalse);
    });

    test('three great rounds in a row heat the next one up', () {
      PlayerSave save = const PlayerSave.initial().copyWith(skillRating: 100);
      final double before = model.paceFor(save).startPace;
      for (var i = 0; i < 3; i++) {
        save = model.update(save, reached(save.skillRating * 1.5));
      }
      expect(model.isHot(save), isTrue);
      expect(model.paceFor(save).startPace, greaterThan(before));
    });

    test('the daily run does not move the rating', () {
      final PlayerSave save = const PlayerSave.initial().copyWith(
        skillRating: 100,
      );
      expect(model.update(save, reached(10, mode: 'daily')), same(save));
    });

    test('the profile survives a save round trip', () {
      final PlayerSave save = const PlayerSave.initial().copyWith(
        skillRating: 87.5,
        toughRounds: 2,
        hotRounds: 1,
      );
      final PlayerSave decoded = PlayerSave.decode(save.encode());
      expect(decoded.skillRating, 87.5);
      expect(decoded.toughRounds, 2);
      expect(decoded.hotRounds, 1);
    });
  });
}
