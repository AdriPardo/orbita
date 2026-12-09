import 'package:orbita/rules/adaptive_pace.dart';
import 'package:orbita/rules/combo.dart';
import 'package:orbita/rules/object_color.dart';

/// When a novelty may join a round: after [landings] planets and, so a
/// player who skips ahead still meets them one by one, never sooner than
/// [RoundConfig.noveltyGap] seconds after the previous one.
class NoveltyStep {
  const NoveltyStep(this.novelty, {required this.landings});

  final Novelty novelty;
  final int landings;
}

const List<NoveltyStep> defaultNoveltySteps = <NoveltyStep>[
  NoveltyStep(Novelty.coin, landings: 6),
  NoveltyStep(Novelty.meteor, landings: 20),
  NoveltyStep(Novelty.drifting, landings: 38),
  NoveltyStep(Novelty.unstable, landings: 60),
  NoveltyStep(Novelty.tight, landings: 90),
];

/// Balance numbers for one round. Distances are in screen widths.
class RoundConfig {
  const RoundConfig({
    this.pointsPerLanding = 10,
    this.startingLives = 3,
    this.shipSpeed = 0.62,
    this.launchFactor = 1.75,
    this.speedGrowth = 0.006,
    this.gapGrowth = 0.0025,
    this.maxGapScale = 1.3,
    this.minGap = 0.34,
    this.maxGap = 0.46,
    this.minRadius = 0.05,
    this.maxRadius = 0.075,
    this.orbitMargin = 0.095,
    this.perfectShare = 0.4,
    this.perfectBonus = 5,
    this.combos = defaultComboTable,
    this.slowMotionFactor = 0.55,
    this.slowMotionSeconds = 6,
    this.feverEvery = 15,
    this.feverSeconds = 6,
    this.feverMultiplier = 2,
    this.novelties = defaultNoveltySteps,
    this.noveltyGap = 12,
    this.unlockFreezeSeconds = 2.2,
    this.missGraceSeconds = 1.2,
    this.maxFlight = 1.7,
    this.coinChance = 0.16,
    this.driftChance = 0.3,
    this.unstableChance = 0.22,
    this.tightChance = 0.25,
    this.unstableSeconds = 2.6,
    this.minUnstableSeconds = 1.4,
    this.meteorInterval = 3.6,
    this.minMeteorInterval = 1.3,
    this.meteorSpeed = 0.45,
    this.dodgePoints = 5,
    this.pace = PaceConfig.fixed,
  }) : assert(pointsPerLanding >= 0, 'pointsPerLanding must be >= 0'),
       assert(startingLives > 0, 'startingLives must be positive'),
       assert(shipSpeed > 0, 'shipSpeed must be positive'),
       assert(launchFactor > 0, 'launchFactor must be positive'),
       assert(
         slowMotionFactor > 0 && slowMotionFactor <= 1,
         'slowMotionFactor must be in (0, 1]',
       ),
       assert(minGap > 0 && maxGap >= minGap, 'gaps must be ordered');

  final int pointsPerLanding;
  final int startingLives;

  /// Ship speed on an orbit at the start, in screen widths per second.
  final double shipSpeed;

  /// Flight speed as a multiple of the orbit speed.
  final double launchFactor;

  /// Speed grows forever: 1 + [speedGrowth] per second of difficulty clock.
  final double speedGrowth;

  /// Gaps between planets grow a little with time, up to [maxGapScale].
  final double gapGrowth;
  final double maxGapScale;
  final double minGap;
  final double maxGap;
  final double minRadius;
  final double maxRadius;

  /// Orbit radius minus body radius.
  final double orbitMargin;

  /// A landing whose straight line passes this share of the orbit radius
  /// or closer to the center is PERFECT.
  final double perfectShare;
  final int perfectBonus;
  final ComboTable combos;

  final double slowMotionFactor;
  final double slowMotionSeconds;

  /// Every [feverEvery] landings in a row starts a fever of double points.
  final int feverEvery;
  final double feverSeconds;
  final int feverMultiplier;

  final List<NoveltyStep> novelties;

  /// Seconds between two novelties. Never two at once.
  final double noveltyGap;

  /// Seconds everything waits while a never-seen novelty is announced.
  final double unlockFreezeSeconds;

  /// Seconds after a lost life when nothing else can cost one.
  final double missGraceSeconds;

  /// Flight distance after which the ship is lost in space.
  final double maxFlight;

  final double coinChance;
  final double driftChance;
  final double unstableChance;
  final double tightChance;

  /// Seconds on an unstable star before it collapses. Shrinks with speed.
  final double unstableSeconds;
  final double minUnstableSeconds;

  final double meteorInterval;
  final double minMeteorInterval;
  final double meteorSpeed;
  final int dodgePoints;

  final PaceConfig pace;
}
