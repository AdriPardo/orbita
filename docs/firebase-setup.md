# Firebase Analytics setup

Rankings, leagues and Google/Apple sign-in use the same project. Their
setup is in [online-setup.md](online-setup.md).

The game ships with Firebase Analytics wired to project `orbita-game-app`.
It starts only when the player taps "Yes, share" on the first-launch card
(or turns on the switch in Settings). Before that, nothing leaves the device.

## 1. Project

The Firebase project is `orbita-game-app`, with iOS and Android apps for
`com.orbitaapp.game`. The storage bucket is
`orbita-game-app.firebasestorage.app`. Do not commit
`GoogleService-Info.plist` or `google-services.json`.

Optional but recommended: **Project settings → Integrations → Google
Analytics → Data retention**: 2 months, and turn off Google signals.

## 2. Keys already in the repo

`lib/core/firebase_config.dart` already has the keys of `orbita-game-app`.
If you ever rotate them, copy these values from the console files:

| Field | iOS (`GoogleService-Info.plist`) | Android (`google-services.json`) |
| --- | --- | --- |
| `apiKey` | `API_KEY` | `client[0].api_key[0].current_key` |
| `appId` | `GOOGLE_APP_ID` | `client[0].client_info.mobilesdk_app_id` |
| `messagingSenderId` | `GCM_SENDER_ID` | `project_info.project_number` |
| `projectId` | `PROJECT_ID` | `project_info.project_id` |

These keys identify the app. They are not secrets, so they can live in the
repository. The native config files themselves are not needed.

## 3. Before the build ships

- App Store Connect → **App Privacy**: declare **Usage Data → Product
  Interaction** and **Identifiers → Device ID**, both *not linked to the user*,
  *not used for tracking*, purpose *Analytics*.
- Google Play → **Data safety**: the same, collected, optional, not shared.
- Publish the updated `docs/privacy/index.html`.

## What is sent

`game_started`, `game_finished` (score, duration,
difficulty step, mistakes, mode, level), `combo_reached`,
`challenge_completed`, `mission_claimed`, `reward_claimed`, `level_up`,
`tutorial_completed`, `booster_bought`, `cosmetic_bought`,
`analytics_allowed`, plus Firebase's automatic `first_open` and
`session_start`. No name, email, or advertising identifier. The iOS build links
`FirebaseAnalyticsCore` (`FIREBASE_ANALYTICS_WITHOUT_ADID=true` in the
Fastfile). Analytics itself does not collect the advertising identifier.
AdMob still needs `AD_ID` to show ads; the ads SDK adds that permission.

## Android native file

`android/app/google-services.json` is not in the repository. The Android keys
of project `orbita-game-app` are already in `lib/core/firebase_config.dart`.
The game calls `Firebase.initializeApp` with those options, so a release
build does not need the native file.

The Google services Gradle plugin is applied only when
`android/app/google-services.json` is present. To use that file in CI, set
`GOOGLE_SERVICES_JSON` to the base64 of the file downloaded from Firebase
(Add app → Android, package `com.orbitaapp.game`). Do not invent the JSON.
The Play workflow writes it before the build when the secret exists.
