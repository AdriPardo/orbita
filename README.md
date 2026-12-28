# ORBITA

One tap. One more orbit.

ORBITA is a portrait one-tap game for iOS and Android. A rocket circles a planet; tap to leave on a straight line and land in the next planet's orbit. Speed keeps rising, meteors, drifting planets, unstable stars and tight orbits arrive one at a time. It shares Tangle's codebase and decisions (progression, shop, missions, leagues, ads, purchases, notifications) with its own mechanic. Rules are in `Documentation/GDD.md`.

## Status

Complete first release, not yet in the stores:

- Orbit hopping with perfect landings, combos, hyperspace, 3 lives and an endless speed ramp
- Novelties one at a time: gold moons, meteors, drifting planets, unstable stars, tight orbits
- Adaptive difficulty, tutorial round, daily run
- Levels, daily and weekly missions, login streak, achievements, challenges, titles
- Coin shop with rockets, planets, trails and backgrounds, daily deal and boosters
- AdMob with ORBITA's production units in release (`lib/core/ad_config.dart`); debug and profile keep Google's test units
- In-app purchases with product ids `com.orbitaapp.game.<id>` (`lib/services/catalog.dart`)
- Push reminders, animated splash that asks for permissions once
- Firebase leaderboards and weekly leagues on project `orbita-game-app`. Google/Apple sign-in stays hidden until the OAuth client ids are set
- Spanish and English

## Checks

```sh
flutter analyze
flutter test
UI_PREVIEW=1 flutter test test/ui_preview_test.dart   # screen previews in build/ui_preview
```

## Manual test

1. `flutter run`. The animated splash plays, then the menu shows ORBITA, coins and the daily reward.
2. **Jugar / Play**. The first round is a tutorial: tap to jump from orbit to orbit.
3. Land through the middle of an orbit for **Perfecto**. Miss an orbit: a life is lost and the rocket returns.
4. Keep going: gold moons, then meteors, drifting planets, unstable stars and tight orbits arrive, each with a splash.
5. Lose all lives: results with coins, XP, missions and achievements. **Otra vez** or **Menú**.

## Layout

```text
lib/core          product constants and route names (no Flame, no Flutter)
lib/rules         planets, rocket, landings, score, lives, difficulty (no Flutter)
lib/progression   versioned save, coins, challenges, daily rewards, cosmetics, boosters
lib/services      analytics, ad policy, store catalog, audio (no vendor SDK)
lib/shell         bootstrap, menu, HUD, pause, results, meta screens
lib/game          Flame playfield: planets, orbits, meteors, rocket, tap forwarding
assets/audio      original generated tones
assets/branding   source app icon; `dart run flutter_launcher_icons` writes the platform sets
test              rules, save, services, menu, layout, playfield input
android           applicationId com.orbitaapp.game, portrait
ios               bundle id com.orbitaapp.game, iPhone and iPad, portrait
Documentation
docs              TestFlight, the store listing, privacy and support pages
fastlane          App Store metadata and screenshots
.github           TestFlight upload and metadata upload
```

Read `Documentation/ARCHITECTURE.md` before adding systems. Read `Documentation/GDD.md` for the product rules and `Documentation/ROADMAP.md` for what is still manual.

## Still to set up (one time, outside the code)

The step-by-step version, in Spanish with links, is `docs/LANZAMIENTO.md`.

1. **GitHub secrets** in this repo (Settings > Secrets and variables > Actions). The App Store Connect key (`APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY`) and the Play service account (`PLAY_SERVICE_ACCOUNT_JSON`) can be the same as Tangle's. The signing bootstrap workflows create the iOS distribution certificate and the Android upload keystore (`docs/ios-release.md`, `docs/play-release.md`).
2. **App Store Connect:** register the bundle id `com.orbitaapp.game` and create the app (name "ORBITA: Salta de órbita"). The upload finds it by bundle id.
3. **Google Play Console:** create the app with package `com.orbitaapp.game`.
4. **Firebase:** project `orbita-game-app` is already in `lib/core/firebase_config.dart`. Deploy the backend and finish Auth, APNs and App Check (`docs/online-setup.md`, `docs/firebase-setup.md`). Keep `ENFORCE_APP_CHECK=false` until the metrics look verified.
5. **AdMob:** ORBITA's app ids and units are already in the repo (`docs/admob-setup.md`). Link each app to its store listing after publish.
6. **In-app products:** create the 8 products in both stores (`docs/in-app-purchases.md`).
