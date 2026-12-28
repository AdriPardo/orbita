import 'dart:io';

import 'package:flutter/foundation.dart';

/// AdMob ids. Release builds use the real units. Debug and profile builds
/// keep Google's public test units so development never serves real ads.
///
/// App ids in ios/Runner/Info.plist and
/// android/app/src/main/AndroidManifest.xml are Google's test app ids until
/// Orbita gets its own AdMob app. See
/// docs/admob-setup.md.
abstract final class AdConfig {
  // Production ad units. Used only in release builds. Empty until Orbita has
  // its own AdMob app: release builds then show no ads at all (see
  // [unitsReady]), because AdMob forbids test ads in a store build.
  static const String _androidInterstitial = '';
  static const String _androidRewarded = '';
  static const String _iosInterstitial = '';
  static const String _iosRewarded = '';

  // Google's public test units. Safe to load as often as you like.
  static const String testAndroidInterstitial =
      'ca-app-pub-3940256099942544/1033173712';
  static const String testAndroidRewarded =
      'ca-app-pub-3940256099942544/5224354917';
  static const String testIosInterstitial =
      'ca-app-pub-3940256099942544/4411468910';
  static const String testIosRewarded =
      'ca-app-pub-3940256099942544/1712485313';

  static bool get _ios => Platform.isIOS;

  static bool get _useRealUnits => kReleaseMode;

  static String get interstitialUnit => _ios
      ? _pick(_iosInterstitial, testIosInterstitial)
      : _pick(_androidInterstitial, testAndroidInterstitial);

  static String get rewardedUnit => _ios
      ? _pick(_iosRewarded, testIosRewarded)
      : _pick(_androidRewarded, testAndroidRewarded);

  /// True in debug and profile, or when a production id is still missing.
  static bool get usingTestUnits =>
      !_useRealUnits ||
      (_ios
          ? _iosInterstitial.isEmpty || _iosRewarded.isEmpty
          : _androidInterstitial.isEmpty || _androidRewarded.isEmpty);

  /// False only in a release build whose platform still lacks its real
  /// units. [ReleaseFlags.ads] reads it, so such a build never asks for ad
  /// consent, never loads an ad and does not sell "remove ads".
  static bool get unitsReady =>
      !_useRealUnits ||
      (_ios
          ? _iosInterstitial.isNotEmpty && _iosRewarded.isNotEmpty
          : _androidInterstitial.isNotEmpty && _androidRewarded.isNotEmpty);

  static String _pick(String real, String test) =>
      _useRealUnits && real.isNotEmpty ? real : test;
}
