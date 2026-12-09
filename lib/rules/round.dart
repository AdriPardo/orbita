import 'dart:math';

import 'package:orbita/rules/adaptive_pace.dart';
import 'package:orbita/rules/object_color.dart';
import 'package:orbita/rules/round_config.dart';
import 'package:orbita/rules/round_event.dart';
import 'package:orbita/rules/round_result.dart';
import 'package:orbita/rules/round_transitions.dart';
import 'package:orbita/rules/space.dart';

export 'package:orbita/rules/round_transitions.dart' show RoundStatus;

/// One endless round of Orbita.
///
/// The ship circles a planet. A tap launches it along the tangent; it flies
/// straight until it enters the orbit of another planet, which catches it.
/// Flying off the screen or too far, touching a meteor, or staying too long
/// on an unstable star costs a life, and the ship comes back on a planet.
/// At zero lives the round stops.
///
/// Speed grows forever. New things (coins, meteors, drifting planets,
/// unstable stars, tight orbits) arrive one at a time, by landings, with at
/// least [RoundConfig.noveltyGap] seconds between them. Paused time moves
/// nothing.
class Round {
  Round({
    this.config = const RoundConfig(),
    Random? random,
    Set<String>? knownNovelties,
  }) : _random = random ?? Random(),
       knownNovelties = knownNovelties ?? <String>{},
       _pace = AdaptivePace(config.pace),
       lives = config.startingLives {
    _setUp();
  }

  final RoundConfig config;
  final Random _random;

  /// Novelty keys this player has seen before. Those join without a banner.
  final Set<String> knownNovelties;

  AdaptivePace _pace;

  final List<Planet> planets = <Planet>[];
  final List<Meteor> meteors = <Meteor>[];
  late Ship ship;

  /// World y at the bottom of the view. Only moves up.
  double cameraY = 0;

  RoundStatus _status = RoundStatus.playing;
  RoundStatus get status => _status;
  bool get isGameOver => _status == RoundStatus.gameOver;
  bool get isPaused => _status == RoundStatus.paused;

  int score = 0;
  int lives;
  int combo = 0;
  int bestCombo = 0;
  int mistakes = 0;
  int objectsSorted = 0;
  int perfectSorts = 0;
  int coinsCollected = 0;
  int bombsDodged = 0;
  int feversReached = 0;
  int milestonesReached = 0;
  int livesLostToMisses = 0;
  int livesLostToWrongTaps = 0;
  int livesLostToBombs = 0;
  final List<int> sortedByColor = List<int>.filled(
    ObjectColor.values.length,
    0,
  );
  final List<ScoreMark> _scoreMarks = <ScoreMark>[];

  double elapsed = 0;
  double _freezeLeft = 0;
  double _graceUntil = -1;
  double _slowUntil = -1;
  double _feverUntil = -1;
  double _calmUntil = 0;
  double _meteorClock = 0;
  int _nextId = 0;

  bool secondChanceUsed = false;
  bool continueUsed = false;

  int eventSerial = 0;
  RoundEvent lastEvent = RoundEvent.none;
  bool lastEventMilestone = false;
  bool lastEventPerfect = false;

  /// True when the last landing also took a gold moon.
  bool lastEventCoin = false;

  /// Points the last landing or dodge gave.
  int lastPoints = 0;

  /// Planet of the last landing or lost life, for effects.
  int? lastPlanetId;

  final Set<Novelty> unlocked = <Novelty>{};
  int unlockSerial = 0;
  RoundUnlock lastUnlock = RoundUnlock.none;
  Novelty? lastUnlockedKind;
  String? lastUnlockKey;
  bool lastUnlockAnnounced = false;

  bool get frozen => _freezeLeft > 0;
  double get freezeLeft => _freezeLeft;
  bool get slowMotionActive => elapsed < _slowUntil;
  bool get feverActive => elapsed < _feverUntil;
  double get feverLeft => feverActive ? _feverUntil - elapsed : 0;

  /// True for a short while after a lost life: the ship blinks and cannot
  /// lose another one.
  bool get shielded => elapsed < _graceUntil;

  int get multiplier => config.combos.multiplierFor(combo);

  /// Number of novelties already in this round.
  int get difficultyStep => unlocked.length;

  /// Difficulty clock. Equal to [elapsed] when the pace is fixed.
  double get difficultyClock => _pace.clock;

  /// Endless growth alone: 1 at the start, 2 after about 170 s.
  double get speedMultiplier => 1 + config.speedGrowth * _pace.clock;

  /// Speed as a multiple of a new player's opening speed.
  double get topSpeed => _pace.config.startSpeed * speedMultiplier;

  /// Ship speed on an orbit right now, in screen widths per second.
  double get shipSpeed {
    final double base = config.shipSpeed * topSpeed * _pace.speedFactor;
    return slowMotionActive ? base * config.slowMotionFactor : base;
  }

  double get _gapScale =>
      min(config.maxGapScale, 1 + config.gapGrowth * _pace.clock);

  /// Seconds an unstable star holds the ship right now.
  double get unstableLimit => max(
    config.minUnstableSeconds,
    config.unstableSeconds / sqrt(speedMultiplier),
  );

  Planet? planetById(int? id) {
    if (id == null) {
      return null;
    }
    for (final Planet planet in planets) {
      if (planet.id == id) {
        return planet;
      }
    }
    return null;
  }

  /// The planet the ship circles, or null while it flies.
  Planet? get home => planetById(ship.planetId);

  // ---------------------------------------------------------------- set up

  void _setUp() {
    final Planet first = Planet(
      id: _nextId++,
      baseX: 0.5,
      y: 0.42,
      radius: 0.07,
      orbit: 0.07 + config.orbitMargin + 0.02,
      color: ObjectColor.values[_random.nextInt(ObjectColor.values.length)],
    );
    planets.add(first);
    ship = Ship(planetId: first.id, angle: -pi / 2);
    _placeOnOrbit();
    _fillAhead();
  }

  /// New round in place: 0 points, full lives, a new sky.
  void restart({PaceConfig? pace}) {
    _pace = AdaptivePace(pace ?? _pace.config);
    planets.clear();
    meteors.clear();
    cameraY = 0;
    _status = RoundStatus.playing;
    score = 0;
    lives = config.startingLives;
    combo = 0;
    bestCombo = 0;
    mistakes = 0;
    objectsSorted = 0;
    perfectSorts = 0;
    coinsCollected = 0;
    bombsDodged = 0;
    feversReached = 0;
    milestonesReached = 0;
    livesLostToMisses = 0;
    livesLostToWrongTaps = 0;
    livesLostToBombs = 0;
    sortedByColor.fillRange(0, sortedByColor.length, 0);
    _scoreMarks.clear();
    elapsed = 0;
    _freezeLeft = 0;
    _graceUntil = -1;
    _slowUntil = -1;
    _feverUntil = -1;
    _calmUntil = 0;
    _meteorClock = 0;
    secondChanceUsed = false;
    continueUsed = false;
    eventSerial = 0;
    lastEvent = RoundEvent.none;
    lastEventMilestone = false;
    lastEventPerfect = false;
    lastEventCoin = false;
    lastPoints = 0;
    lastPlanetId = null;
    unlocked.clear();
    unlockSerial = 0;
    lastUnlock = RoundUnlock.none;
    lastUnlockedKind = null;
    lastUnlockKey = null;
    lastUnlockAnnounced = false;
    _setUp();
  }

  void _fillAhead() {
    while (planets.isEmpty || planets.last.y < cameraY + 2.6) {
      _spawnPlanet();
    }
  }

  void _spawnPlanet() {
    final Planet previous = planets.last;
    final bool gentle = planets.length < 5;
    final PlanetKind kind = gentle ? PlanetKind.normal : _rollKind();
    final bool tight = kind == PlanetKind.tight;
    final double radius = tight
        ? config.minRadius * 0.7
        : config.minRadius +
              _random.nextDouble() * (config.maxRadius - config.minRadius);
    final double orbit =
        radius + (tight ? config.orbitMargin * 0.62 : config.orbitMargin);
    final double margin = orbit + 0.03;
    double x;
    if (gentle) {
      x = (previous.baseX + (_random.nextDouble() - 0.5) * 0.3).clamp(
        margin,
        1 - margin,
      );
    } else {
      x = margin + _random.nextDouble() * (1 - margin * 2);
    }
    final double gap =
        (config.minGap +
            _random.nextDouble() * (config.maxGap - config.minGap)) *
        (gentle ? 1 : _gapScale);
    double y = previous.y + gap;
    // Orbits never touch: keep a little space between them.
    final double need = previous.orbit + orbit + 0.05;
    final double dx = x - previous.baseX;
    final double dy = y - previous.y;
    if (dx * dx + dy * dy < need * need) {
      y = previous.y + sqrt(max(0, need * need - dx * dx)) + 0.01;
    }
    final bool drifts = kind == PlanetKind.drifting;
    planets.add(
      Planet(
        id: _nextId++,
        baseX: x,
        y: y,
        radius: radius,
        orbit: orbit,
        color: ObjectColor.values[_random.nextInt(ObjectColor.values.length)],
        kind: kind,
        driftAmplitude: drifts ? min(0.14, x - margin + 0.0001) : 0,
        driftPeriod: 3 + _random.nextDouble() * 2,
        driftPhase: _random.nextDouble() * pi * 2,
      ),
    );
    if (drifts) {
      // Keep a drifting planet inside the screen on both sides.
      final Planet p = planets.removeLast();
      final double room = min(p.baseX - margin, 1 - margin - p.baseX);
      planets.add(
        Planet(
          id: p.id,
          baseX: p.baseX,
          y: p.y,
          radius: p.radius,
          orbit: p.orbit,
          color: p.color,
          kind: room > 0.04 ? PlanetKind.drifting : PlanetKind.normal,
          driftAmplitude: room > 0.04 ? min(0.14, room) : 0,
          driftPeriod: p.driftPeriod,
          driftPhase: p.driftPhase,
        ),
      );
    }
  }

  PlanetKind _rollKind() {
    final double roll = _random.nextDouble();
    var edge = 0.0;
    if (unlocked.contains(Novelty.unstable)) {
      edge += config.unstableChance * 0.5;
      if (roll < edge) {
        return PlanetKind.unstable;
      }
    }
    if (unlocked.contains(Novelty.tight)) {
      edge += config.tightChance * 0.5;
      if (roll < edge) {
        return PlanetKind.tight;
      }
    }
    if (unlocked.contains(Novelty.drifting)) {
      edge += config.driftChance * 0.6;
      if (roll < edge) {
        return PlanetKind.drifting;
      }
    }
    if (unlocked.contains(Novelty.coin)) {
      edge += config.coinChance;
      if (roll < edge) {
        return PlanetKind.coin;
      }
    }
    return PlanetKind.normal;
  }

  void _placeOnOrbit() {
    final Planet? p = home;
    if (p == null) {
      return;
    }
    ship
      ..x = p.x + cos(ship.angle) * p.orbit
      ..y = p.y + sin(ship.angle) * p.orbit;
  }

  // ------------------------------------------------------------- controls

  /// Leaves the orbit along the tangent. False while flying, paused, frozen,
  /// or over.
  bool jump() {
    if (_status != RoundStatus.playing || frozen || ship.flying) {
      return false;
    }
    final Planet? p = home;
    if (p == null) {
      return false;
    }
    final double d = ship.direction.toDouble();
    ship
      ..vx = -sin(ship.angle) * d
      ..vy = cos(ship.angle) * d
      ..launchedFrom = p.id
      ..planetId = null
      ..flown = 0;
    p.heldFor = 0;
    return true;
  }

  bool pause() {
    if (!RoundTransitions.canPause(_status)) {
      return false;
    }
    _status = RoundStatus.paused;
    return true;
  }

  bool resume() {
    if (!RoundTransitions.canResume(_status)) {
      return false;
    }
    _status = RoundStatus.playing;
    return true;
  }

  bool startSlowMotion({double? seconds}) {
    if (_status != RoundStatus.playing || slowMotionActive) {
      return false;
    }
    _slowUntil = elapsed + (seconds ?? config.slowMotionSeconds);
    return true;
  }

  /// Second-chance booster: one life back, once per round.
  bool restoreOneLife() {
    if (secondChanceUsed ||
        _status != RoundStatus.playing ||
        lives <= 0 ||
        lives >= config.startingLives) {
      return false;
    }
    lives += 1;
    secondChanceUsed = true;
    return true;
  }

  /// Rewarded continue: back from game over with one life, once per round.
  bool continueOnce() {
    if (continueUsed || !RoundTransitions.canContinue(_status)) {
      return false;
    }
    continueUsed = true;
    lives = 1;
    _status = RoundStatus.playing;
    _graceUntil = elapsed + config.missGraceSeconds * 2;
    meteors.clear();
    return true;
  }

  /// Where a jump right now would land, or null if it would be lost.
  /// Also returns how far the flight would go before landing.
  (Planet, double)? aim() {
    final Planet? home = this.home;
    if (home == null) {
      return null;
    }
    final double d = ship.direction.toDouble();
    final double ux = -sin(ship.angle) * d;
    final double uy = cos(ship.angle) * d;
    (Planet, double)? best;
    for (final Planet p in planets) {
      if (p.id == home.id || p.collapsed) {
        continue;
      }
      final double rx = p.x - ship.x;
      final double ry = p.y - ship.y;
      final double along = rx * ux + ry * uy;
      if (along <= 0) {
        continue;
      }
      final double off = (rx * uy - ry * ux).abs();
      if (off > p.orbit) {
        continue;
      }
      final double enter = along - sqrt(p.orbit * p.orbit - off * off);
      if (enter > config.maxFlight) {
        continue;
      }
      final double exitX = ship.x + ux * enter;
      if (exitX < -0.06 || exitX > 1.06) {
        continue;
      }
      if (best == null || enter < best.$2) {
        best = (p, enter);
      }
    }
    return best;
  }

  // ----------------------------------------------------------------- time

  void tick(double dt) {
    if (_status != RoundStatus.playing || dt <= 0) {
      return;
    }
    if (_freezeLeft > 0) {
      _freezeLeft = max(0, _freezeLeft - dt);
      return;
    }
    elapsed += dt;
    _pace.advance(dt, lives: lives, startingLives: config.startingLives);
    _maybeUnlock();
    if (frozen) {
      return;
    }
    for (final Planet planet in planets) {
      planet.advance(elapsed);
    }
    _moveShip(dt);
    if (isGameOver) {
      return;
    }
    _moveMeteors(dt);
    if (isGameOver) {
      return;
    }
    _moveCamera(dt);
    planets.removeWhere(
      (Planet p) =>
          p.id != ship.planetId &&
          (p.y + p.orbit < cameraY - 0.4 || (p.collapsed && !shielded)),
    );
    _fillAhead();
  }

  void _moveShip(double dt) {
    final double v = shipSpeed;
    final Planet? p = home;
    if (p != null) {
      ship.angle += ship.direction * v / p.orbit * dt;
      _placeOnOrbit();
      if (p.unstable) {
        p.heldFor += dt;
        if (p.heldFor >= unstableLimit) {
          p.collapsed = true;
          _loseLife(RoundEvent.wrong, planet: p);
        }
      }
      return;
    }
    final double step = v * config.launchFactor * dt;
    ship
      ..x += ship.vx * step
      ..y += ship.vy * step
      ..flown += step;
    for (final Planet planet in planets) {
      if (planet.id == ship.launchedFrom || planet.collapsed) {
        continue;
      }
      final double rx = ship.x - planet.x;
      final double ry = ship.y - planet.y;
      if (rx * rx + ry * ry <= planet.orbit * planet.orbit) {
        _land(planet, rx, ry);
        return;
      }
    }
    if (ship.x < -0.06 ||
        ship.x > 1.06 ||
        ship.y < cameraY - 0.06 ||
        ship.flown > config.maxFlight) {
      _loseLife(RoundEvent.miss);
    }
  }

  void _land(Planet planet, double rx, double ry) {
    // Closest approach of the flight line to the center: how well aimed.
    final double closest = (rx * ship.vy - ry * ship.vx).abs();
    final bool perfect = closest <= planet.orbit * config.perfectShare;
    final double spin = rx * ship.vy - ry * ship.vx;
    ship
      ..planetId = planet.id
      ..angle = atan2(ry, rx)
      ..direction = spin >= 0 ? 1 : -1
      ..launchedFrom = null;
    planet.heldFor = 0;
    _placeOnOrbit();

    combo += 1;
    bestCombo = max(bestCombo, combo);
    final bool milestone = config.combos.isMilestone(combo);
    if (milestone) {
      milestonesReached += 1;
    }
    if (config.feverEvery > 0 && combo % config.feverEvery == 0) {
      _feverUntil = elapsed + config.feverSeconds;
      feversReached += 1;
    }
    final int factor = multiplier * (feverActive ? config.feverMultiplier : 1);
    final int points =
        (config.pointsPerLanding + (perfect ? config.perfectBonus : 0)) *
        factor;
    score += points;
    objectsSorted += 1;
    sortedByColor[planet.color.index] += 1;
    if (perfect) {
      perfectSorts += 1;
    }
    final bool coin = planet.kind == PlanetKind.coin && !planet.coinTaken;
    if (coin) {
      planet.coinTaken = true;
      coinsCollected += 1;
    }
    _pace.noteCorrect(perfect: perfect);
    _scoreMarks.add(ScoreMark(score: score, elapsedSeconds: elapsed));
    _event(
      RoundEvent.correct,
      perfect: perfect,
      milestone: milestone,
      coin: coin,
      points: points,
      planet: planet.id,
    );
  }

  void _loseLife(RoundEvent cause, {Planet? planet}) {
    if (shielded && cause != RoundEvent.wrong) {
      // The grace after a lost life: no new loss, just bring the ship back.
      if (cause == RoundEvent.miss) {
        _respawn();
      }
      return;
    }
    lives -= 1;
    mistakes += 1;
    combo = 0;
    _feverUntil = -1;
    _pace.noteMistake();
    switch (cause) {
      case RoundEvent.bomb:
        livesLostToBombs += 1;
      case RoundEvent.wrong:
        livesLostToWrongTaps += 1;
      default:
        livesLostToMisses += 1;
    }
    _graceUntil = elapsed + config.missGraceSeconds;
    if (lives <= 0) {
      lives = 0;
      _status = RoundStatus.gameOver;
      _event(RoundEvent.gameOver, planet: planet?.id);
    } else {
      _event(cause, planet: planet?.id);
    }
    if (cause != RoundEvent.bomb || ship.flying) {
      _respawn();
    }
  }

  /// Puts the ship back on a safe planet: the one it left if it is still
  /// there, else the lowest standing planet in view.
  void _respawn() {
    Planet? target = planetById(ship.launchedFrom ?? ship.planetId);
    if (target == null || target.collapsed) {
      target = null;
      for (final Planet p in planets) {
        if (!p.collapsed && p.y > cameraY + 0.15) {
          target = p;
          break;
        }
      }
    }
    if (target == null) {
      _spawnPlanet();
      target = planets.last;
    }
    target.heldFor = 0;
    ship
      ..planetId = target.id
      ..launchedFrom = null
      ..angle = -pi / 2
      ..flown = 0;
    _placeOnOrbit();
  }

  void _moveMeteors(double dt) {
    if (unlocked.contains(Novelty.meteor)) {
      _meteorClock -= dt;
      if (_meteorClock <= 0) {
        _meteorClock = max(
          config.minMeteorInterval,
          config.meteorInterval / sqrt(speedMultiplier),
        );
        _spawnMeteor();
      }
    }
    for (final Meteor m in meteors) {
      m.x += m.vx * dt;
      if (m.hit) {
        continue;
      }
      final double dx = m.x - ship.x;
      final double dy = m.y - ship.y;
      final double reach = m.radius + 0.018;
      m.closest = min(m.closest, sqrt(dx * dx + dy * dy));
      if (!shielded && dx * dx + dy * dy < reach * reach) {
        m.hit = true;
        _loseLife(RoundEvent.bomb);
        if (isGameOver) {
          return;
        }
      }
    }
    final List<Meteor> gone = <Meteor>[
      for (final Meteor m in meteors)
        if (m.hit || m.x < -0.15 || m.x > 1.15 || m.y < cameraY - 0.3) m,
    ];
    for (final Meteor m in gone) {
      meteors.remove(m);
      // A close pass that did not hit: a dodge, worth a few points.
      if (!m.hit && m.closest < 0.22) {
        bombsDodged += 1;
        score += config.dodgePoints;
        _pace.noteDodge();
        _event(RoundEvent.dodged, points: config.dodgePoints);
      }
    }
  }

  void _spawnMeteor() {
    final bool fromLeft = _random.nextBool();
    final double speed =
        config.meteorSpeed *
        (0.8 + _random.nextDouble() * 0.4) *
        sqrt(speedMultiplier);
    final double low = max(ship.y + 0.18, cameraY + 0.35);
    meteors.add(
      Meteor(
        id: _nextId++,
        x: fromLeft ? -0.12 : 1.12,
        y: low + _random.nextDouble() * 0.7,
        vx: fromLeft ? speed : -speed,
        radius: 0.026 + _random.nextDouble() * 0.014,
      ),
    );
  }

  void _moveCamera(double dt) {
    final Planet? p = home;
    // Follow the planet the ship circles, and a ship flying high, so it
    // never leaves the top of a phone-sized view.
    final double target = p != null ? p.y - 0.36 : ship.y - 1.6;
    if (target > cameraY) {
      cameraY += (target - cameraY) * min(1, dt * (p != null ? 2.6 : 4));
    }
  }

  void _maybeUnlock() {
    if (elapsed < _calmUntil) {
      return;
    }
    for (final NoveltyStep step in config.novelties) {
      if (unlocked.contains(step.novelty) || objectsSorted < step.landings) {
        continue;
      }
      unlocked.add(step.novelty);
      unlockSerial += 1;
      lastUnlock = RoundUnlock.kind;
      lastUnlockedKind = step.novelty;
      final String key = noveltyKey(step.novelty);
      lastUnlockKey = key;
      lastUnlockAnnounced = !knownNovelties.contains(key);
      if (lastUnlockAnnounced) {
        knownNovelties.add(key);
        _freezeLeft = config.unlockFreezeSeconds;
      }
      _calmUntil = elapsed + config.noveltyGap;
      if (step.novelty == Novelty.meteor) {
        _meteorClock = 1.5;
      }
      return;
    }
  }

  void _event(
    RoundEvent event, {
    bool perfect = false,
    bool milestone = false,
    bool coin = false,
    int points = 0,
    int? planet,
  }) {
    eventSerial += 1;
    lastEvent = event;
    lastEventPerfect = perfect;
    lastEventMilestone = milestone;
    lastEventCoin = coin;
    lastPoints = points;
    lastPlanetId = planet;
  }

  RoundResult toResult({String mode = 'endless'}) {
    return RoundResult(
      score: score,
      bestCombo: bestCombo,
      bestCleanStreak: bestCombo,
      mistakes: mistakes,
      objectsSorted: objectsSorted,
      durationSeconds: elapsed,
      difficultyStep: difficultyStep,
      scoreMarks: List<ScoreMark>.unmodifiable(_scoreMarks),
      gameOver: isGameOver,
      perfectSorts: perfectSorts,
      bombsDodged: bombsDodged,
      coinsCollected: coinsCollected,
      feversReached: feversReached,
      sortedByColor: List<int>.unmodifiable(sortedByColor),
      mode: mode,
      difficultyClock: _pace.clock,
      averagePace: _pace.averagePace,
      topSpeed: topSpeed,
      livesLostToMisses: livesLostToMisses,
      livesLostToWrongTaps: livesLostToWrongTaps,
      livesLostToBombs: livesLostToBombs,
    );
  }
}

/// Saved key of a novelty, shared with the save's seen tips.
String noveltyKey(Novelty novelty) => 'kind_${novelty.name}';
