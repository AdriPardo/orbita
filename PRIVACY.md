# Privacy Policy — ORBITA

Last updated: 28 December 2026.

ORBITA (bundle id `com.orbitaapp.game`) can be played offline. This page is the privacy policy for the first App Store and Google Play release. Host it at a public URL and paste that URL into App Store Connect and Play Console. The current, complete policy is `docs/privacy/index.html`.

## Data we collect

The game does not ask for an account to play. Rankings and weekly leagues are optional: if the player joins, the game creates a Firebase account and sends a user id, a public name, and each round's score and stats. Google or Apple sign-in is optional and stores the account email in Firebase Auth. Anonymous stats go to Google Analytics for Firebase only after the player says yes. Ads from Google AdMob receive device data as described below.

## Data stored on your device

The game writes a save file on the device so it can remember coins, scores, challenges, cosmetic choices, and sound settings. That file stays on the device. We cannot read it. Deleting the app deletes the file.

## Rankings, leagues, and accounts

The first time the player opens Leagues & ranking, or turns on the switch in Settings → Account, the game asks whether to join. If they say no, no account is created and nothing is sent. If they say yes, the game creates an anonymous Firebase account and sends the user id, a public name, and each round's stats (score, length, landings, combos, mistakes, and meteors dodged). Other players see the public name next to the score. The player can leave at any time. Settings → Account → Delete my online data removes the account, the name, the scores, and the cloud copy. The same deletion can be requested at the public delete-account page.

If the player signs in with Google or Apple, a copy of progress is tied to that account. Firebase Auth stores the email (Apple can hide it) and the name the provider sends. The email is not shown to other players.

## Ads

ORBITA shows Google AdMob ads: rewarded videos the player chooses to watch (one more life, double coins) and an occasional full-screen ad between rounds. Google receives device data such as the IP address, device model, language, a device or advertising identifier, and ad interactions. In the EEA, UK and Switzerland the game asks for consent with Google's form first (change it in Settings → Ad privacy). On iPhone the game asks for tracking permission; if the player declines, Apple's advertising identifier is not used.

Until ORBITA has its own AdMob app and ad units, a store build shows no ads.

## Network

The game can be played with no network connection. Then no ads are shown, and rounds played offline do not count for the rankings.

## Notifications

The game asks whether the player wants reminders (streak, league close, new missions, league result). If they say no, nothing is sent. If they say yes, reminders are scheduled on the phone, and Firebase Cloud Messaging creates an install identifier. If they play in the leagues, that identifier and their language are stored on the account for the weekly result. Turning notifications off in the game removes the identifier. They can also turn them off in the phone's settings.

## In-app purchases

The player can buy coins, bundles and "Remove ads". The App Store or Google Play handles the payment; we never see the card, name or email. The store tells the game only which product was bought and a transaction id, kept in the save so a purchase is never granted twice. If anonymous stats were allowed, the product bought is sent too.

## Children

The game is not directed at children under 13 and does not knowingly collect data from them. Ads are limited to content suitable for general audiences.

## Changes

This policy is updated before any version that changes what data is shared ships.

## Contact

Use the support link on the App Store or Google Play product page.
