# Lanzar ORBITA

El código, las fichas de tienda (textos, capturas, icono, gráfico de Play), las páginas de privacidad, soporte y borrado de cuenta, y la subida automática a TestFlight y a Play ya están hechos. Firebase (`orbita-game-app`), AdMob y las páginas en `https://orbita-app-4ts.pages.dev` ya están cableados. App Check sigue con `ENFORCE_APP_CHECK=false`. Lo que queda son las cuentas de las tiendas, la firma y el despliegue del backend.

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

El proyecto es `orbita-game-app`. Las claves de las apps iOS y Android (`com.orbitaapp.game`) ya están en `lib/core/firebase_config.dart`. No hace falta commitear `GoogleService-Info.plist` ni `google-services.json`. Queda desplegar el backend, activar Auth/APNs/App Check y pegar los client ids de Google cuando existan. Detalle en `docs/online-setup.md`.

## 5. AdMob

Las apps y los bloques de ORBITA ya están en `lib/core/ad_config.dart`, `Info.plist` y `AndroidManifest.xml`. En debug y profile se siguen usando los IDs de prueba de Google. Queda vincular cada app a su ficha cuando esté publicada, publicar el mensaje RGPD y dejar `https://orbita-app-4ts.pages.dev/app-ads.txt` con la línea de AdMob.

## 6. Compras

Crea en las dos tiendas los productos de `docs/in-app-purchases.md` con prefijo `com.orbitaapp.game.` (los mismos 8 que Tangle). Hasta entonces la tienda de dinero real está oculta.

## 7. Páginas web

Las páginas están en Cloudflare Pages: `https://orbita-app-4ts.pages.dev/privacy/`, `https://orbita-app-4ts.pages.dev/support/`, `https://orbita-app-4ts.pages.dev/delete-account/` y `https://orbita-app-4ts.pages.dev/app-ads.txt`. Si cambias `docs/`, vuelve a publicar esa carpeta.
