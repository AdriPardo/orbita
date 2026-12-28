# Lanzar ORBITA

El código, las fichas de tienda (textos, capturas, icono, gráfico de Play), las páginas de privacidad, soporte y borrado de cuenta, y la subida automática a TestFlight y a Play ya están hechos. Estos pasos solo se pueden hacer con tus cuentas, una sola vez. Mientras falten, el juego funciona igual: sin ligas ni cuentas (Firebase vacío) y sin anuncios en la versión de tienda (AdMob vacío).

## 1. Secrets de GitHub (5 min)

En https://github.com/AdriPardo/orbita/settings/secrets/actions crea los mismos secrets que ya tienes en Tangle, con los mismos valores:

- `APP_STORE_CONNECT_KEY_ID`, `APP_STORE_CONNECT_ISSUER_ID`, `APP_STORE_CONNECT_API_KEY`
- `IOS_DISTRIBUTION_P12`, `IOS_DISTRIBUTION_P12_PASSWORD` (el certificado es del equipo, sirve para las dos apps)
- `PLAY_SERVICE_ACCOUNT_JSON`
- `ANDROID_BOOTSTRAP_PASSWORD`: una contraseña nueva que inventes. Luego lanza Actions → **Android keystore bootstrap**, que crea la clave de firma de Orbita (pasos en `docs/play-release.md`).

## 2. App Store (10 min)

1. https://developer.apple.com/account/resources/identifiers/add/bundleId: registra `com.orbitaapp.game` (descripción: ORBITA).
2. https://appstoreconnect.apple.com/apps → **+ Nueva app**: iOS, nombre `ORBITA: Salta de órbita`, idioma principal español (España), bundle id `com.orbitaapp.game`, SKU `orbita`.
3. Al fusionar la PR, CI sube la build a TestFlight. Actions → **iOS metadata** sube textos y capturas.

## 3. Google Play (10 min)

1. https://play.google.com/console → **Crear aplicación**: `ORBITA: Salta de órbita`, juego, gratis.
2. Da acceso a la cuenta de servicio de Tangle en **Usuarios y permisos**.
3. Sube a mano la primera versión (el `.aab` que deja CI en Actions → Android Play → artefacto `orbita-release-aab`) en Pruebas internas. Las siguientes las sube CI.

## 4. Firebase (ligas, rankings, cuentas, notificaciones)

Crea el proyecto `orbita-game` en https://console.firebase.google.com y añade una app iOS y una Android con `com.orbitaapp.game`. Pásame los archivos `GoogleService-Info.plist` y `google-services.json` y yo relleno `lib/core/firebase_config.dart` y despliego el backend. Detalle en `docs/online-setup.md`.

## 5. AdMob

En https://admob.google.com crea las apps ORBITA (iOS y Android) y, en cada una, un bloque intersticial y uno bonificado. Pásame los 2 ids de app y los 4 de bloque y los pongo en `lib/core/ad_config.dart`, `Info.plist` y `AndroidManifest.xml`. Hasta entonces la versión de tienda no muestra anuncios.

## 6. Compras

Crea en las dos tiendas los productos de `docs/in-app-purchases.md` con prefijo `com.orbitaapp.game.` (los mismos 8 que Tangle). Hasta entonces la tienda de dinero real está oculta.

## 7. Páginas web

Publica la carpeta `docs/` en Cloudflare Pages como hiciste con Tangle, con el nombre `orbita-app`. Si Cloudflare te da otra dirección (como `orbita-app-xyz.pages.dev`), dímela y cambio las URLs de las fichas.
