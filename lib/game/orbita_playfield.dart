import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'package:orbita/game/playfield_palette.dart';
import 'package:orbita/game/presentation.dart';
import 'package:orbita/rules/adaptive_pace.dart';
import 'package:orbita/rules/object_color.dart';
import 'package:orbita/rules/round.dart';
import 'package:orbita/rules/round_event.dart';
import 'package:orbita/rules/round_snapshot.dart';
import 'package:orbita/rules/space.dart';

/// Short texts the playfield floats over the action. The shell passes
/// translated strings; the defaults are English.
class PlayfieldLabels {
  const PlayfieldLabels({
    this.perfect = 'PERFECT',
    this.fever = 'HYPERSPACE!',
    this.dodged = 'DODGED',
    this.coin = '+1 coin',
  });

  final String perfect;
  final String fever;
  final String dodged;
  final String coin;
}

/// Flame playfield for one round of Orbita.
///
/// Drawing and input live here. Score, lives, and where everything is live
/// on [round]. A tap anywhere launches the ship. A long frame is clamped so
/// one hitch cannot throw the ship off the screen.
class OrbitaPlayfield extends FlameGame {
  /// Font family for the text drawn on the canvas ("+10", "Perfecto").
  /// Null uses the platform default. Screenshot tests set it to a loaded
  /// font, because the test binding's default draws every letter as a box.
  static String? fontFamily;

  OrbitaPlayfield({
    Round? round,
    Presentation? presentation,
    PlayfieldLabels labels = const PlayfieldLabels(),
  }) : this._(round ?? Round(), presentation ?? Presentation.classic, labels);

  OrbitaPlayfield._(this.round, this.presentation, this.labels)
    : style = PlayfieldStyle(presentation),
      hud = ValueNotifier<RoundSnapshot>(_capture(round));

  final Round round;
  final Presentation presentation;
  final PlayfieldStyle style;
  final PlayfieldLabels labels;

  /// Score, lives, and game over. The shell listens. The screen disposes it.
  final ValueNotifier<RoundSnapshot> hud;

  /// When true, a long aim line shows where a jump now would go and lights
  /// up when it would land. First round only.
  bool guide = false;

  /// When true (the system asked to reduce motion), the starfield stands
  /// still and the screen does not shake.
  bool reduceMotion = false;

  static const double _maxFrameStep = 0.1;
  static const double _feedbackSeconds = 0.32;
  static const int _trailLength = 14;

  double _clock = 0;
  double _missUntil = 0;
  double _shake = 0;
  int _seenEventSerial = 0;
  double _camera = 0;
  final List<Offset> _trail = <Offset>[];

  double get clock => _clock;

  /// Pixels per world unit: the field is one unit wide.
  double get unit => hasLayout ? canvasSize.x : 0;

  /// The view bottom in world units, shared by every layer this frame.
  double get viewBottom => _camera;

  /// Screen point of world point ([x], [y]).
  Offset toScreen(double x, double y) {
    final double u = unit;
    return Offset(x * u + shakeOffset, canvasSize.y - (y - _camera) * u);
  }

  bool get showMissFlash => _clock < _missUntil;

  /// Horizontal shake after a lost life, in pixels.
  double get shakeOffset {
    if (_shake <= 0 || reduceMotion) {
      return 0;
    }
    return math.sin(_clock * 60) * 9 * _shake;
  }

  List<Offset> get trail => _trail;

  @override
  Color backgroundColor() => presentation.backgroundBottom;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    camera.viewfinder.anchor = Anchor.topLeft;
    await world.addAll(<Component>[
      _Backdrop(),
      _Planets(),
      _Meteors(),
      _ShipView(),
      _TapLayer(),
    ]);
    _camera = round.cameraY;
  }

  @override
  void update(double dt) {
    if (round.isPaused) {
      super.update(0);
      return;
    }
    final double step = dt > _maxFrameStep ? _maxFrameStep : dt;
    if (step > 0) {
      _clock += step;
      if (_shake > 0) {
        _shake = math.max(0, _shake - step * 3);
      }
      if (!round.isGameOver) {
        final int livesBefore = round.lives;
        final int serialBefore = round.eventSerial;
        final int unlockBefore = round.unlockSerial;
        final bool feverBefore = round.feverActive;
        final bool flyingBefore = round.ship.flying;
        final Offset shipBefore = Offset(round.ship.x, round.ship.y);
        round.tick(step);
        if (round.lives != livesBefore) {
          _missUntil = _clock + _feedbackSeconds;
          _shake = 1;
          _trail.clear();
          if (hasLayout) {
            _burstAt(shipBefore, PlayfieldPalette.coral, 16);
          }
        }
        if (round.eventSerial != serialBefore) {
          _onEvent(flyingBefore);
        }
        if (round.eventSerial != serialBefore ||
            round.unlockSerial != unlockBefore ||
            round.feverActive != feverBefore) {
          _publish();
        }
      }
      // The camera eases after the rules so every layer shares one frame.
      _camera = round.cameraY;
      if (hasLayout && !round.isGameOver) {
        _trail.add(Offset(round.ship.x, round.ship.y));
        if (_trail.length > _trailLength) {
          _trail.removeAt(0);
        }
      }
    }
    super.update(step);
  }

  void _onEvent(bool flyingBefore) {
    if (!hasLayout) {
      return;
    }
    final Planet? planet = round.planetById(round.lastPlanetId);
    switch (round.lastEvent) {
      case RoundEvent.correct:
        if (planet == null) {
          return;
        }
        final Offset at = Offset(round.ship.x, round.ship.y);
        final Color color = PlayfieldPalette.fill(planet.color);
        _burstAt(at, color, round.lastEventPerfect ? 18 : 10);
        final Offset top = toScreen(planet.x, planet.y + planet.orbit);
        _floatText(
          '+${round.lastPoints}',
          top.dx,
          top.dy - 4,
          color: PlayfieldPalette.cream,
          size: 22,
        );
        if (round.lastEventPerfect) {
          _floatText(
            labels.perfect,
            top.dx,
            top.dy - 34,
            color: PlayfieldPalette.gold,
            size: 26,
          );
        }
        if (round.lastEventCoin) {
          _floatText(
            labels.coin,
            top.dx,
            top.dy - (round.lastEventPerfect ? 64 : 34),
            color: PlayfieldPalette.gold,
            size: 18,
          );
        }
        if (round.feverActive && round.combo % round.config.feverEvery == 0) {
          _floatText(
            labels.fever,
            canvasSize.x / 2,
            canvasSize.y * 0.42,
            color: PlayfieldPalette.gold,
            size: 34,
            life: 1.2,
          );
        }
      case RoundEvent.dodged:
        _floatText(
          labels.dodged,
          canvasSize.x / 2,
          canvasSize.y * 0.3,
          color: PlayfieldPalette.mist,
          size: 18,
        );
      case RoundEvent.wrong:
        if (planet != null) {
          _burstAt(
            Offset(planet.x, planet.y),
            const Color(0xFFFF9F1C),
            22,
            power: 1.4,
          );
        }
      default:
        break;
    }
  }

  void _burstAt(Offset at, Color color, int count, {double power = 1}) {
    world.add(
      _Burst(
        origin: toScreen(at.dx, at.dy),
        color: color,
        count: count,
        power: power,
      ),
    );
  }

  void _floatText(
    String text,
    double x,
    double y, {
    required Color color,
    required double size,
    double life = 0.75,
  }) {
    world.add(
      _FloatingText(
        text: text,
        x: x,
        y: y,
        color: color,
        size: size,
        life: life,
      ),
    );
  }

  /// A tap anywhere: launch the ship.
  void tap() {
    if (round.jump()) {
      _publish();
    }
  }

  /// Freezes the round. False when it is not playing.
  bool pauseRound() {
    final bool paused = round.pause();
    if (paused) {
      _publish();
    }
    return paused;
  }

  /// Continues a paused round. False from any other status.
  bool resumeRound() {
    final bool resumed = round.resume();
    if (resumed) {
      _publish();
    }
    return resumed;
  }

  /// Pushes the current round numbers to the HUD after a booster or continue.
  void syncHud() => _publish();

  /// New round in place: 0 points, full lives, a new sky.
  void restart({PaceConfig? pace}) {
    round.restart(pace: pace);
    _missUntil = 0;
    _shake = 0;
    _trail.clear();
    _camera = round.cameraY;
    _seenEventSerial = 0;
    final List<_Transient> transient = world.children
        .whereType<_Transient>()
        .toList();
    for (final _Transient component in transient) {
      component.removeFromParent();
    }
    _publish();
  }

  void _publish() {
    _seenEventSerial = round.eventSerial;
    final RoundSnapshot next = _capture(round);
    if (next == hud.value) {
      return;
    }
    hud.value = next;
  }

  /// Serial of the latest round event pushed to the HUD.
  int get publishedEventSerial => _seenEventSerial;

  /// Where a jump right now would land, and how far it would fly.
  (Planet, double)? aimTarget() => round.aim();
}

double _easeOutBack(double t) {
  const double c1 = 1.70158;
  const double c3 = c1 + 1;
  final double x = t - 1;
  return 1 + c3 * x * x * x + c1 * x * x;
}

RoundSnapshot _capture(Round round) {
  int? next;
  for (final milestone in round.config.combos.milestones) {
    if (milestone.streak > round.combo &&
        (next == null || milestone.streak < next)) {
      next = milestone.streak;
    }
  }
  return RoundSnapshot(
    score: round.score,
    lives: round.lives,
    startingLives: round.config.startingLives,
    isGameOver: round.isGameOver,
    combo: round.combo,
    multiplier: round.multiplier,
    isPaused: round.isPaused,
    milestonesReached: round.milestonesReached,
    eventSerial: round.eventSerial,
    lastEvent: round.lastEvent,
    lastEventMilestone: round.lastEventMilestone,
    lastEventPerfect: round.lastEventPerfect,
    slowMotion: round.slowMotionActive,
    difficultyStep: round.difficultyStep,
    fever: round.feverActive,
    unlockSerial: round.unlockSerial,
    lastUnlock: round.lastUnlock,
    lastUnlockedKind: round.lastUnlockedKind,
    nextMilestone: next,
    lastUnlockKey: round.lastUnlockKey,
    lastUnlockAnnounced: round.lastUnlockAnnounced,
  );
}

/// Marker for short-lived effects that a restart clears.
mixin _Transient on Component {}

/// Catches taps anywhere on the field.
class _TapLayer extends PositionComponent
    with TapCallbacks, HasGameReference<OrbitaPlayfield> {
  _TapLayer() : super(priority: 30);

  @override
  void update(double dt) {
    super.update(dt);
    size.setFrom(game.canvasSize);
  }

  @override
  bool containsLocalPoint(Vector2 point) => true;

  @override
  void onTapDown(TapDownEvent event) => game.tap();
}

/// Planets, their orbits, the aim line, and the unstable countdown.
class _Planets extends Component with HasGameReference<OrbitaPlayfield> {
  _Planets() : super(priority: 1);

  final Paint _orbit = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 1.6;
  final Paint _home = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.4;
  final Paint _aim = Paint()..strokeCap = StrokeCap.round;
  final Paint _timer = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 4
    ..strokeCap = StrokeCap.round;

  @override
  void render(Canvas canvas) {
    if (!game.hasLayout || game.unit <= 0) {
      return;
    }
    final Round round = game.round;
    final double u = game.unit;
    final Planet? home = round.home;
    final (Planet, double)? aim = home == null ? null : game.aimTarget();
    for (final Planet p in round.planets) {
      final Offset c = game.toScreen(p.x, p.y);
      if (c.dy < -p.orbit * u * 2 || c.dy > game.canvasSize.y + p.orbit * u) {
        continue;
      }
      if (p.collapsed) {
        continue;
      }
      final bool isHome = home != null && p.id == home.id;
      final bool isAim = game.guide && aim != null && aim.$1.id == p.id;
      final Paint ring = isHome ? _home : _orbit;
      ring.color = isAim
          ? PlayfieldPalette.mint.withValues(alpha: 0.9)
          : PlayfieldPalette.cream.withValues(alpha: isHome ? 0.5 : 0.22);
      _dashedCircle(canvas, c, p.orbit * u, ring, dashes: isHome ? 36 : 28);
      final double r = p.radius * u;
      final double heat = p.unstable
          ? (p.heldFor / round.unstableLimit).clamp(0.0, 1.0)
          : 0;
      ObjectArt.draw(
        canvas,
        Rect.fromCircle(center: c, radius: r),
        game.presentation.objectShape,
        p.color,
        kind: p.kind,
        coinTaken: p.coinTaken,
        clock: game.clock,
        heat: heat,
      );
      if (isHome && p.unstable) {
        _timer.color = PlayfieldPalette.coral;
        canvas.drawArc(
          Rect.fromCircle(center: c, radius: p.orbit * u + 8),
          -math.pi / 2,
          math.pi * 2 * (1 - heat),
          false,
          _timer,
        );
      }
    }
    if (home != null && !round.isGameOver) {
      _drawAim(canvas, aim);
    }
  }

  void _drawAim(Canvas canvas, (Planet, double)? aim) {
    final Round round = game.round;
    final Ship ship = round.ship;
    final double d = ship.direction.toDouble();
    final double ux = -math.sin(ship.angle) * d;
    final double uy = math.cos(ship.angle) * d;
    final double length = game.guide
        ? (aim?.$2 ?? 0.6)
        : math.min(0.16, aim?.$2 ?? 0.16);
    final bool hit = game.guide && aim != null;
    _aim.color = (hit ? PlayfieldPalette.mint : PlayfieldPalette.cream)
        .withValues(alpha: game.guide ? 0.8 : 0.45);
    const int dots = 12;
    for (var i = 1; i <= dots; i++) {
      final double t = length * i / dots;
      final Offset at = game.toScreen(ship.x + ux * t, ship.y + uy * t);
      canvas.drawCircle(at, game.guide ? 3 : 2.2 * (1 - i / (dots + 2)), _aim);
    }
  }

  void _dashedCircle(
    Canvas canvas,
    Offset c,
    double r,
    Paint paint, {
    required int dashes,
  }) {
    final double spin = game.reduceMotion ? 0 : game.clock * 0.3;
    final double sweep = math.pi * 2 / dashes;
    final Rect rect = Rect.fromCircle(center: c, radius: r);
    for (var i = 0; i < dashes; i++) {
      canvas.drawArc(rect, spin + i * sweep, sweep * 0.55, false, paint);
    }
  }
}

class _Meteors extends Component with HasGameReference<OrbitaPlayfield> {
  _Meteors() : super(priority: 3);

  @override
  void render(Canvas canvas) {
    if (!game.hasLayout || game.unit <= 0) {
      return;
    }
    final double u = game.unit;
    for (final Meteor m in game.round.meteors) {
      if (m.hit) {
        continue;
      }
      final Offset c = game.toScreen(m.x, m.y);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      // The tail is drawn pointing up; turn it to trail behind the motion.
      canvas.rotate(m.vx > 0 ? -math.pi / 2 : math.pi / 2);
      ObjectArt.meteor(
        canvas,
        Rect.fromCircle(center: Offset.zero, radius: m.radius * u),
        game.clock,
      );
      canvas.restore();
    }
  }
}

/// The ship, its glowing trail, and the shield blink after a lost life.
class _ShipView extends Component with HasGameReference<OrbitaPlayfield> {
  _ShipView() : super(priority: 5);

  final Paint _trail = Paint()..strokeCap = StrokeCap.round;
  final Paint _body = Paint()..color = PlayfieldPalette.cream;
  final Paint _window = Paint()..color = const Color(0xFF3D8BFF);
  final Paint _flame = Paint();
  final Paint _shield = Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2.5;

  @override
  void render(Canvas canvas) {
    if (!game.hasLayout || game.unit <= 0) {
      return;
    }
    final Round round = game.round;
    final Ship ship = round.ship;
    final List<Offset> trail = game.trail;
    for (var i = 1; i < trail.length; i++) {
      final double t = i / trail.length;
      _trail
        ..color =
            (round.feverActive
                    ? PlayfieldPalette.gold
                    : const Color(0xFF7FE7FF))
                .withValues(alpha: 0.55 * t)
        ..strokeWidth = 2 + 6 * t;
      canvas.drawLine(
        game.toScreen(trail[i - 1].dx, trail[i - 1].dy),
        game.toScreen(trail[i].dx, trail[i].dy),
        _trail,
      );
    }
    if (round.shielded && !game.reduceMotion) {
      if ((game.clock * 10).floor().isEven) {
        return;
      }
    }
    final Offset c = game.toScreen(ship.x, ship.y);
    // Heading on screen. y flips between the world and the canvas.
    double hx;
    double hy;
    if (ship.flying) {
      hx = ship.vx;
      hy = ship.vy;
    } else {
      final double d = ship.direction.toDouble();
      hx = -math.sin(ship.angle) * d;
      hy = math.cos(ship.angle) * d;
    }
    final double heading = math.atan2(-hy, hx);
    final double s = math.max(9, game.unit * 0.026);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(heading);
    final double flicker = 0.7 + 0.3 * math.sin(game.clock * 40);
    _flame.color =
        (round.feverActive ? PlayfieldPalette.gold : const Color(0xFFFF9F1C))
            .withValues(alpha: 0.9);
    final Path flame = Path()
      ..moveTo(-s * 0.7, -s * 0.35)
      ..lineTo(-s * (ship.flying ? 2.1 : 1.4) * flicker, 0)
      ..lineTo(-s * 0.7, s * 0.35)
      ..close();
    canvas.drawPath(flame, _flame);
    final Path body = Path()
      ..moveTo(s * 1.1, 0)
      ..quadraticBezierTo(s * 0.4, -s * 0.75, -s * 0.8, -s * 0.55)
      ..lineTo(-s * 0.8, s * 0.55)
      ..quadraticBezierTo(s * 0.4, s * 0.75, s * 1.1, 0)
      ..close();
    canvas.drawPath(body, _body);
    canvas.drawCircle(Offset(s * 0.2, 0), s * 0.24, _window);
    canvas.restore();
    if (round.shielded) {
      _shield.color = const Color(0xFF7FE7FF).withValues(alpha: 0.7);
      canvas.drawCircle(c, s * 1.7, _shield);
    }
  }
}

/// Deep-space gradient, a slow starfield, two nebula clouds, the fever glow,
/// and the red edge flash after a mistake.
class _Backdrop extends Component with HasGameReference<OrbitaPlayfield> {
  _Backdrop() : super(priority: -1);

  static const int _starCount = 90;
  final Paint _gradient = Paint();
  final Paint _glow = Paint();
  final Paint _star = Paint();
  final Paint _nebulaA = Paint();
  final Paint _nebulaB = Paint();
  final List<double> _stars = <double>[];
  double _w = -1;
  double _h = -1;

  void _seedStars() {
    final math.Random random = math.Random(42);
    for (var i = 0; i < _starCount; i++) {
      // x, y, radius, parallax speed, twinkle phase.
      _stars
        ..add(random.nextDouble())
        ..add(random.nextDouble())
        ..add(0.6 + random.nextDouble() * random.nextDouble() * 1.8)
        ..add(0.004 + random.nextDouble() * 0.018)
        ..add(random.nextDouble() * math.pi * 2);
    }
  }

  @override
  void render(Canvas canvas) {
    final double w = game.canvasSize.x;
    final double h = game.canvasSize.y;
    if (w <= 0 || h <= 0) {
      return;
    }
    if (_stars.isEmpty) {
      _seedStars();
    }
    if (_w != w || _h != h) {
      _w = w;
      _h = h;
      _gradient.shader = ui.Gradient.linear(Offset.zero, Offset(0, h), <Color>[
        game.presentation.background,
        game.presentation.backgroundBottom,
      ]);
      _nebulaA.shader = ui.Gradient.radial(
        Offset(w * 0.15, h * 0.22),
        w * 0.7,
        <Color>[
          game.presentation.rail.withValues(alpha: 0.22),
          game.presentation.rail.withValues(alpha: 0),
        ],
      );
      _nebulaB.shader = ui.Gradient.radial(
        Offset(w * 0.9, h * 0.62),
        w * 0.6,
        <Color>[const Color(0x33FF5CC8), const Color(0x00FF5CC8)],
      );
    }
    final Rect field = Rect.fromLTWH(0, 0, w, h);
    canvas.drawRect(field, _gradient);
    canvas.drawRect(field, _nebulaA);
    canvas.drawRect(field, _nebulaB);
    final double clock = game.reduceMotion ? 0 : game.clock;
    for (var i = 0; i < _stars.length; i += 5) {
      final double y = (_stars[i + 1] + clock * _stars[i + 3]) % 1.0;
      final double twinkle =
          0.45 + 0.55 * (0.5 + 0.5 * math.sin(clock * 2.2 + _stars[i + 4]));
      _star.color = PlayfieldPalette.cream.withValues(alpha: 0.75 * twinkle);
      canvas.drawCircle(Offset(_stars[i] * w, y * h), _stars[i + 2], _star);
    }
    if (game.round.feverActive) {
      final double pulse = 0.5 + 0.5 * math.sin(game.clock * 8);
      _glow
        ..color = PlayfieldPalette.gold.withValues(alpha: 0.18 + 0.14 * pulse)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 + 6 * pulse;
      canvas.drawRect(field, _glow);
    } else if (game.showMissFlash) {
      _glow
        ..color = PlayfieldPalette.coral.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 18;
      canvas.drawRect(field, _glow);
    }
  }
}

/// Planet, symbol, and meteor drawing shared by the field and the shell.
abstract final class ObjectArt {
  static final Path _path = Path();
  static final Paint _bomb = Paint()..color = const Color(0xFF5B4A44);
  static final Paint _bombShine = Paint()..color = const Color(0x55FFFFFF);
  static final Paint _fuse = Paint()
    ..color = const Color(0xFFB98A5A)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3
    ..strokeCap = StrokeCap.round;
  static final Paint _danger = Paint()
    ..color = PlayfieldPalette.coral
    ..style = PaintingStyle.stroke
    ..strokeWidth = 3;
  static final Paint _halo = Paint();
  static final Paint _gold = Paint()..color = PlayfieldPalette.gold;
  static final Paint _goldEdge = Paint()
    ..color = const Color(0xFFC98A00)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2;

  static Path shape(Rect rect, ObjectShape shape) {
    final Path p = _path..reset();
    switch (shape) {
      case ObjectShape.circle:
        p.addOval(
          Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2),
        );
      case ObjectShape.diamond:
        p
          ..moveTo(rect.center.dx, rect.top)
          ..lineTo(rect.right, rect.center.dy)
          ..lineTo(rect.center.dx, rect.bottom)
          ..lineTo(rect.left, rect.center.dy)
          ..close();
      case ObjectShape.hexagon:
        final double r = rect.shortestSide / 2 * 1.08;
        for (var i = 0; i < 6; i++) {
          final double a = math.pi / 6 + i * math.pi / 3;
          final Offset point =
              rect.center + Offset(math.cos(a), math.sin(a)) * r;
          if (i == 0) {
            p.moveTo(point.dx, point.dy);
          } else {
            p.lineTo(point.dx, point.dy);
          }
        }
        p.close();
      case ObjectShape.star:
        _star(p, rect.center, rect.shortestSide / 2 * 1.15, 0.5);
      case ObjectShape.rounded:
        // The default look is a ringed planet: a round body.
        p.addOval(
          Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2),
        );
    }
    return p;
  }

  static void _star(Path p, Offset center, double r, double inner) {
    for (var i = 0; i < 10; i++) {
      final double a = -math.pi / 2 + i * math.pi / 5;
      final double radius = i.isEven ? r : r * inner;
      final Offset point = center + Offset(math.cos(a), math.sin(a)) * radius;
      if (i == 0) {
        p.moveTo(point.dx, point.dy);
      } else {
        p.lineTo(point.dx, point.dy);
      }
    }
    p.close();
  }

  /// The symbol that names a color without relying on hue.
  static void symbol(
    Canvas canvas,
    Offset c,
    double s,
    ObjectColor color, {
    Paint? ink,
  }) {
    final Paint paint = ink ?? PlayfieldPaints.label(color);
    final Path p = _path..reset();
    switch (color) {
      case ObjectColor.red:
        canvas.drawCircle(c, s * 0.5, paint);
        return;
      case ObjectColor.blue:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: c, width: s * 0.9, height: s * 0.9),
            Radius.circular(s * 0.15),
          ),
          paint,
        );
        return;
      case ObjectColor.yellow:
        p
          ..moveTo(c.dx, c.dy - s * 0.55)
          ..lineTo(c.dx + s * 0.55, c.dy + s * 0.42)
          ..lineTo(c.dx - s * 0.55, c.dy + s * 0.42)
          ..close();
      case ObjectColor.green:
        final double t = s * 0.2;
        canvas.drawRect(
          Rect.fromCenter(center: c, width: s, height: t * 2),
          paint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c, width: t * 2, height: s),
          paint,
        );
        return;
      case ObjectColor.purple:
        _star(p, c, s * 0.6, 0.45);
    }
    canvas.drawPath(p, paint);
  }

  /// Draws one planet of [color] and [kind] filling [rect].
  static void draw(
    Canvas canvas,
    Rect rect,
    ObjectShape skin,
    ObjectColor color, {
    PlanetKind kind = PlanetKind.normal,
    bool coinTaken = false,
    double clock = 0,
    double heat = 0,
  }) {
    if (kind == PlanetKind.unstable) {
      // A hot halo that swells as the star nears collapse.
      final double pulse = 0.5 + 0.5 * math.sin(clock * (6 + heat * 14));
      _halo.color = PlayfieldPalette.coral.withValues(
        alpha: 0.25 + 0.35 * pulse + 0.3 * heat,
      );
      canvas.drawCircle(
        rect.center,
        rect.shortestSide / 2 * (1.25 + 0.2 * pulse + 0.25 * heat),
        _halo,
      );
    }
    final Path body = shape(rect.shift(const Offset(0, 5)), skin);
    canvas.drawPath(body, PlayfieldPaints.shadow);
    final bool ringed = skin == ObjectShape.rounded;
    if (ringed) {
      _ring(canvas, rect, color, back: true);
    }
    canvas.drawPath(shape(rect, skin), PlayfieldPaints.shade(color));
    final Path lit = shape(
      Rect.fromLTRB(
        rect.left,
        rect.top,
        rect.right - rect.width * 0.06,
        rect.bottom - rect.height * 0.08,
      ),
      skin,
    );
    canvas.drawPath(lit, PlayfieldPaints.fill(color));
    if (skin == ObjectShape.rounded || skin == ObjectShape.circle) {
      // Cloud bands or craters, clipped to the planet body.
      canvas.save();
      canvas.clipPath(shape(rect, skin));
      final Paint band = PlayfieldPaints.band(color);
      if (skin == ObjectShape.rounded) {
        final double h = rect.height;
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top + h * 0.22, rect.width, h * 0.1),
          band,
        );
        canvas.drawRect(
          Rect.fromLTWH(rect.left, rect.top + h * 0.66, rect.width, h * 0.12),
          band,
        );
      } else {
        final double r = rect.shortestSide;
        canvas.drawCircle(
          rect.center + Offset(-r * 0.24, r * 0.2),
          r * 0.11,
          band,
        );
        canvas.drawCircle(
          rect.center + Offset(r * 0.26, -r * 0.18),
          r * 0.08,
          band,
        );
        canvas.drawCircle(
          rect.center + Offset(r * 0.18, r * 0.28),
          r * 0.06,
          band,
        );
      }
      canvas.restore();
    }
    canvas.drawOval(
      Rect.fromLTWH(
        rect.left + rect.width * 0.24,
        rect.top + rect.height * 0.12,
        rect.width * 0.26,
        rect.height * 0.16,
      ),
      PlayfieldPaints.gloss,
    );
    if (ringed) {
      _ring(canvas, rect, color, back: false);
    }
    symbol(canvas, rect.center, rect.shortestSide * 0.3, color);
    if (kind == PlanetKind.coin && !coinTaken) {
      // A gold moon orbiting the planet.
      final double a = clock * 3.2;
      final Offset at =
          rect.center +
          Offset(
            math.cos(a) * rect.width * 0.62,
            math.sin(a) * rect.height * 0.5,
          );
      final double r = rect.shortestSide * 0.2;
      canvas.drawCircle(at, r, _gold);
      canvas.drawCircle(at, r, _goldEdge);
      canvas.drawCircle(at, r * 0.45, _goldEdge);
    }
  }

  /// Half of a tilted planet ring. The back half goes under the body.
  static void _ring(
    Canvas canvas,
    Rect rect,
    ObjectColor color, {
    required bool back,
  }) {
    final Rect oval = Rect.fromCenter(
      center: rect.center,
      width: rect.width * 1.42,
      height: rect.height * 0.42,
    );
    canvas.save();
    canvas.translate(rect.center.dx, rect.center.dy);
    canvas.rotate(-0.32);
    canvas.translate(-rect.center.dx, -rect.center.dy);
    final Paint ring = PlayfieldPaints.ring(color)
      ..strokeWidth = math.max(2.5, rect.height * 0.07);
    canvas.drawArc(oval, back ? math.pi : 0, math.pi, false, ring);
    canvas.restore();
  }

  static final Path _rock = Path();
  static final Paint _flame = Paint();
  static final Paint _crater = Paint()..color = const Color(0x55000000);

  /// The meteor: a tumbling rock with a burning tail. Never tap it.
  static void meteor(Canvas canvas, Rect rect, double clock) {
    final double r = rect.shortestSide / 2;
    final Offset c = rect.center;
    final double pulse = 0.5 + 0.5 * math.sin(clock * 14);
    // Burning tail behind the fall (above the rock).
    for (var i = 0; i < 3; i++) {
      final double spread = r * (0.95 - i * 0.25);
      final double length = r * (2.2 - i * 0.45) * (0.85 + 0.15 * pulse);
      _flame.color = <Color>[
        PlayfieldPalette.coral.withValues(alpha: 0.55),
        const Color(0xFFFF9F1C).withValues(alpha: 0.7),
        PlayfieldPalette.gold.withValues(alpha: 0.85),
      ][i];
      final Path tail = Path()
        ..moveTo(c.dx - spread, c.dy)
        ..quadraticBezierTo(
          c.dx - spread * 0.4,
          c.dy - length * 0.6,
          c.dx,
          c.dy - length,
        )
        ..quadraticBezierTo(
          c.dx + spread * 0.4,
          c.dy - length * 0.6,
          c.dx + spread,
          c.dy,
        )
        ..close();
      canvas.drawPath(tail, _flame);
    }
    canvas.drawCircle(c + const Offset(0, 5), r, PlayfieldPaints.shadow);
    // Lumpy rock outline that slowly tumbles.
    final Path rock = _rock..reset();
    const int points = 9;
    for (var i = 0; i < points; i++) {
      final double a = clock * 1.4 + i * math.pi * 2 / points;
      final double bump = 0.84 + 0.16 * math.sin(i * 2.7 + 1.3);
      final Offset p = c + Offset(math.cos(a), math.sin(a)) * r * bump;
      if (i == 0) {
        rock.moveTo(p.dx, p.dy);
      } else {
        rock.lineTo(p.dx, p.dy);
      }
    }
    rock.close();
    canvas.drawPath(rock, _bomb);
    canvas.drawCircle(c + Offset(-r * 0.3, r * 0.25), r * 0.2, _crater);
    canvas.drawCircle(c + Offset(r * 0.32, -r * 0.2), r * 0.14, _crater);
    canvas.drawCircle(c + Offset(-r * 0.35, -r * 0.35), r * 0.16, _bombShine);
    _danger.color = PlayfieldPalette.coral.withValues(alpha: 0.4 + 0.6 * pulse);
    canvas.drawCircle(c, r + 4, _danger);
    // An X: do not tap.
    final double x = r * 0.36;
    _fuse.color = PlayfieldPalette.cream;
    canvas.drawLine(c + Offset(-x, -x), c + Offset(x, x), _fuse);
    canvas.drawLine(c + Offset(x, -x), c + Offset(-x, x), _fuse);
    _fuse.color = const Color(0xFFB98A5A);
  }
}

class _Burst extends Component with _Transient {
  _Burst({
    required Offset origin,
    required Color color,
    required int count,
    double power = 1,
  }) : _paint = Paint()..color = color,
       _xs = List<double>.filled(count, origin.dx),
       _ys = List<double>.filled(count, origin.dy),
       _vx = List<double>.filled(count, 0),
       _vy = List<double>.filled(count, 0),
       _r = List<double>.filled(count, 0),
       _color = color,
       super(priority: 18) {
    final math.Random random = math.Random();
    for (var i = 0; i < count; i++) {
      final double a = -math.pi * random.nextDouble();
      final double speed = (140 + random.nextDouble() * 160) * power;
      _vx[i] = math.cos(a) * speed;
      _vy[i] = math.sin(a) * speed;
      _r[i] = 3 + random.nextDouble() * 4;
    }
  }

  final Paint _paint;
  final Color _color;
  final List<double> _xs;
  final List<double> _ys;
  final List<double> _vx;
  final List<double> _vy;
  final List<double> _r;
  double _age = 0;
  static const double _life = 0.5;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    for (var i = 0; i < _xs.length; i++) {
      _vy[i] += 600 * dt;
      _xs[i] += _vx[i] * dt;
      _ys[i] += _vy[i] * dt;
    }
    if (_age >= _life) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final double fade = (1 - _age / _life).clamp(0.0, 1.0);
    _paint.color = _color.withValues(alpha: fade);
    for (var i = 0; i < _xs.length; i++) {
      canvas.drawCircle(
        Offset(_xs[i], _ys[i]),
        _r[i] * (0.5 + fade * 0.5),
        _paint,
      );
    }
  }
}

class _FloatingText extends Component with _Transient {
  _FloatingText({
    required String text,
    required this.x,
    required this.y,
    required Color color,
    required double size,
    required this.life,
  }) : painter = TextPainter(
         text: TextSpan(
           text: text,
           style: TextStyle(
             color: color,
             fontFamily: OrbitaPlayfield.fontFamily,
             fontSize: size,
             fontWeight: FontWeight.w900,
             shadows: const <Shadow>[
               Shadow(
                 color: Color(0x88000000),
                 offset: Offset(0, 3),
                 blurRadius: 4,
               ),
             ],
           ),
         ),
         textDirection: TextDirection.ltr,
       )..layout(),
       super(priority: 20);

  final TextPainter painter;
  final double life;
  double x;
  double y;
  double _age = 0;

  @override
  void update(double dt) {
    super.update(dt);
    _age += dt;
    y -= 40 * dt;
    if (_age >= life) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    final double t = (_age / 0.18).clamp(0.0, 1.0);
    final double pop = _easeOutBack(t);
    final double fade = _age > life * 0.6
        ? (1 - (_age - life * 0.6) / (life * 0.4)).clamp(0.0, 1.0)
        : 1;
    canvas.save();
    canvas.translate(x, y);
    canvas.scale(pop.clamp(0.01, 2));
    if (fade < 1) {
      canvas.saveLayer(null, Paint()..color = Color.fromRGBO(0, 0, 0, fade));
    }
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height));
    if (fade < 1) {
      canvas.restore();
    }
    canvas.restore();
  }
}
