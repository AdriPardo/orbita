import 'package:firebase_core/firebase_core.dart';

/// Keys of the Firebase project `orbita-game-app`, one app per platform.
///
/// Empty means "not configured": the game does not start Firebase and sends
/// nothing. Fill each block from the files the Firebase console gives:
///
/// * iOS, `GoogleService-Info.plist`: `API_KEY`, `GOOGLE_APP_ID`,
///   `GCM_SENDER_ID`, `PROJECT_ID`.
/// * Android, `google-services.json`: `client[0].api_key[0].current_key`,
///   `client[0].client_info.mobilesdk_app_id`, `project_info.project_number`,
///   `project_info.project_id`.
///
/// These values identify the app to Firebase. They are not secrets, and the
/// native config files are not needed because the options are passed here.
abstract final class FirebaseConfig {
  static const String projectId = 'orbita-game-app';
  static const String messagingSenderId = '1082716986178';
  static const String storageBucket = 'orbita-game-app.firebasestorage.app';

  static const FirebaseKeys ios = FirebaseKeys(
    apiKey: 'AIzaSyBieZcCMrwBfZtDUwUhjetZt4lo6QtlXyY',
    appId: '1:1082716986178:ios:8c09a5ad47f6a02b9846db',
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
    iosBundleId: 'com.orbitaapp.game',
  );

  static const FirebaseKeys android = FirebaseKeys(
    apiKey: 'AIzaSyDnCywWCKvH40dQRXC9wmHBzsCkRV2n4ag',
    appId: '1:1082716986178:android:4f45ea20d0daaa159846db',
    messagingSenderId: messagingSenderId,
    projectId: projectId,
    storageBucket: storageBucket,
  );

  /// Cloud Functions region. Must match `REGION` in backend/functions.
  static const String functionsRegion = 'europe-west1';

  /// iOS OAuth client: `CLIENT_ID` in the `GoogleService-Info.plist` that the
  /// console gives after turning on Google sign-in. Its `REVERSED_CLIENT_ID`
  /// must also be a URL scheme in ios/Runner/Info.plist, or Google sign-in
  /// crashes, so the button stays hidden on iOS until both are in.
  static const String googleIosClientId = '';

  /// Web OAuth client (Authentication → Sign-in method → Google → Web SDK
  /// configuration → Web client ID). Android needs it to get an ID token.
  static const String googleWebClientId = '';

  /// Sign in with Apple on iOS. The Runner entitlement and the App Store
  /// profile must include com.apple.developer.applesignin.
  static const bool appleSignInReady = false;

  /// Apple on Android uses the Services ID `com.orbitaapp.game.signin` through
  /// Firebase's web handler. The iOS app still signs in natively; Firebase
  /// accepts that token because the provider lists bundle id `com.orbitaapp.game`.
  static const bool appleSignInAndroidReady = false;
}

class FirebaseKeys {
  const FirebaseKeys({
    required this.apiKey,
    required this.appId,
    required this.messagingSenderId,
    required this.projectId,
    this.storageBucket,
    this.iosBundleId,
  });

  final String apiKey;
  final String appId;
  final String messagingSenderId;
  final String projectId;
  final String? storageBucket;
  final String? iosBundleId;

  bool get isComplete =>
      apiKey.isNotEmpty &&
      appId.isNotEmpty &&
      messagingSenderId.isNotEmpty &&
      projectId.isNotEmpty;

  /// Null until every key is filled in.
  FirebaseOptions? get options => isComplete
      ? FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: messagingSenderId,
          projectId: projectId,
          storageBucket: storageBucket,
          iosBundleId: iosBundleId,
        )
      : null;
}
