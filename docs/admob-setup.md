# Anuncios con AdMob: qué hay que crear

Hasta que ORBITA tenga su propia app de AdMob, `lib/core/ad_config.dart`
deja vacíos los bloques de producción. En **debug** y **profile** el juego
usa los IDs de prueba de Google. En una build de **release** no muestra
anuncios: AdMob no permite anuncios de prueba en la tienda.

No copies IDs de otra app. Crea las apps y los bloques de ORBITA y pégalos
en el código.

## Qué hace el juego

- **Vídeo con recompensa, "¿Una vida más?"**: al perder en modo infinito, si hay
  un vídeo cargado, sale una oferta con cuenta atrás de 6 s. Si el jugador mira
  el vídeo entero, sigue con 1 vida tras un 3-2-1. Una vez por ronda. No sale en
  el reto diario (para que el ranking diario sea justo) ni en el tutorial.
- **Vídeo con recompensa, "Doblar monedas"**: en la pantalla de resultados, una
  vez por ronda.
- **Intersticial** al salir de resultados (Otra vez o Menú), como mucho uno
  cada 3 rondas y cada 3 minutos, nunca en las 5 primeras partidas de un jugador
  nuevo, nunca al abrir la app y nunca justo después de que haya visto un vídeo
  con recompensa. Ajustable en `AdPolicy.store` (`lib/services/ad_policy.dart`).
- **Quitar anuncios** apaga los intersticiales. Los vídeos con recompensa
  siguen, porque los elige el jugador.
- Sin red o sin vídeo cargado no aparece ningún botón de anuncio.
- La música se silencia mientras hay un anuncio en pantalla.

## Consentimiento

1. Formulario de Google (UMP) para el EEE, Reino Unido y Suiza. Solo aparece
   ahí y solo si falta la respuesta.
2. En iPhone, el aviso de Apple "¿Permitir que ORBITA rastree…?" (ATT).
3. Después se inicia AdMob y se precargan los anuncios.

`OrbitaServices.requestAdConsent()` hace los tres pasos y la llama la splash en
el primer arranque. Si nadie la ha llamado, se lanza sola al terminar la
primera partida. En los siguientes arranques, si ya está todo decidido, AdMob
arranca en silencio. En Ajustes aparece "Privacidad de anuncios" cuando Google
exige poder cambiar el consentimiento (EEE).

Mientras los bloques de producción estén vacíos, una build de tienda no pide
consentimiento de anuncios, no carga anuncios y no vende "Quitar anuncios".

## 1. Cuenta y apps en AdMob

Crea en AdMob una app iOS y una Android para ORBITA, y en cada una un bloque
intersticial y uno de recompensa. Luego pega los IDs:

- App iOS (`GADApplicationIdentifier` en `ios/Runner/Info.plist`). Ahora mismo
  está el ID de prueba de Google `ca-app-pub-3940256099942544~1458002511`.
- App Android (`APPLICATION_ID` en `AndroidManifest.xml`). Ahora mismo está el
  ID de prueba de Google `ca-app-pub-3940256099942544~3347511713`.
- Bloques de producción, en `lib/core/ad_config.dart`:
  `_iosInterstitial`, `_iosRewarded`, `_androidInterstitial`, `_androidRewarded`.

Pendiente, con tu cuenta:

1. Completar los datos de pago y fiscales en AdMob (sin eso no cobras).
2. **Vincular cada app a su ficha** de App Store / Play cuando estén
   publicadas, para que termine la revisión de AdMob.
3. (Opcional) **Vincular a Firebase** el proyecto de ORBITA, para ver
   ingresos junto a la analítica.
4. Antes de probar una release en un dispositivo, añádelo en
   AdMob → Configuración → **Dispositivos de prueba**. No pulses tus propios
   anuncios en un móvil que no esté registrado.

## 3. Privacidad y mensajes (AdMob → Privacidad y mensajes)

1. **RGPD (Reglamento europeo)**: crea un mensaje, añade las dos apps, idiomas
   español e inglés, enlace a la política:
   <https://orbita-app.pages.dev/privacy/> y publícalo.
2. **Mensaje de explicación de IDFA (iOS)**: créalo y publícalo. Es la pantalla
   que Google enseña antes del aviso de Apple; mejora el porcentaje de "Permitir".
   Si no lo creas, el juego lanza igualmente el aviso de Apple.

## 4. app-ads.txt

AdMob te da una línea tipo
`google.com, pub-XXXXXXXXXXXXXXXX, DIRECT, f08c47fec0942fa0`. Sustituye el
marcador de `docs/app-ads.txt` y publícalo en
`https://orbita-app.pages.dev/app-ads.txt` (la web de desarrollador de las
fichas de las tiendas). Sin ese archivo AdMob reduce los anuncios que sirve.

## 5. App Store Connect

- **Privacidad de la app**: añade lo que recoge el SDK de Google para
  *Publicidad de terceros*: Identificadores (ID de dispositivo), Datos de uso
  (interacción con el producto, datos de publicidad), Ubicación aproximada (por
  la IP) y Diagnóstico. Marca **"Se usa para rastrear"** en el ID de dispositivo
  y los datos de publicidad.
- Clasificación por edades: indica que la app contiene anuncios.
- El texto del aviso ATT está en `NSUserTrackingUsageDescription` (Info.plist).

## 6. Google Play Console

- **Contenido de la app → Anuncios**: "Sí, mi app contiene anuncios".
- **ID de publicidad**: declara que se usa para Publicidad o marketing.
- **Seguridad de los datos**: añade "ID de dispositivo u otros identificadores"
  y "Interacciones con la app", compartidos con terceros para publicidad.
- Actualiza el cuestionario de clasificación de contenido.

## 7. Comprobar antes de publicar

- En una build de **release**, `AdConfig.usingTestUnits` es false en las dos
  plataformas cuando los cuatro bloques reales están rellenados (en debug y
  profile sigue en true, a propósito).
- En TestFlight / prueba interna: perder una partida debe ofrecer "¿Una vida
  más?" y, al cabo de unas rondas, salir un intersticial al pulsar "Otra vez".
  Usa un dispositivo de prueba mientras AdMob no haya terminado de revisar las
  apps.
- Tras comprar "Quitar anuncios" no deben salir intersticiales.
