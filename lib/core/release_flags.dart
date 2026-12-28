import 'package:orbita/core/ad_config.dart';

/// Switches for a store build. Change a value here to bring a feature back.
///
/// [ads] covers AdMob: rewarded buttons on the results screen, interstitials
/// between rounds, and the ads privacy entry in settings. Ads only run on
/// Android and iOS, and only after the consent flow (UMP, then ATT on iOS).
///
/// [realMoney] shows the real-money shop (coin packs, bundles, remove-ads)
/// and "Restore purchases". Products appear only once the App Store or
/// Google Play returns a price for them, so a build without products set up
/// in the stores shows nothing. Remove-ads is listed only while [ads] is on.
///
/// [ads] is also off in a release build until AdConfig has Orbita's real ad
/// units. The products are not created in the stores yet, so the paid
/// section stays hidden until they are.
abstract final class ReleaseFlags {
  static bool get ads => _ads && AdConfig.unitsReady;

  static const bool _ads = true;

  static bool get realMoney => _realMoney;

  static const bool _realMoney = true;
}
