# ORBITA — Game Design Document

**Status:** Complete first release. One-tap orbit hopping with endless rising speed, novelties that arrive one at a time, levels, missions, streaks, achievements, a coin shop, AdMob ads, real-money purchases, push reminders, and Firebase leaderboards and weekly leagues (hidden until Firebase keys are set). Built from the Tangle codebase, keeping its decisions, with its own mechanic.
**Tagline:** One tap. One more orbit.
**Platforms:** iOS and Android, portrait, one-handed touch.
**Engine:** Flutter for screens, Flame for the playfield. Rules are pure Dart in `lib/rules`.
**Session shape:** Short rounds. Easy to learn, hard to stop.

## 1. Fantasy

A small rocket hops up through space from planet to planet. Each jump is a leap of faith: leave too early or too late and the rocket drifts into the void.

## 2. Audience

Casual mobile players who like one-tap timing games and beating their own score or a friend's.

## 3. Core loop

1. The rocket circles the planet it sits on.
2. The player taps. The rocket leaves on the tangent, in a straight line.
3. If the line enters the orbit of another planet, the rocket is captured and circles it (direction from the angle of arrival). If not, it is lost: one life, a short grace shield, and it respawns on the planet it left.
4. The camera only moves up. A planet that falls below the view is gone.
5. Repeat until no lives are left. Results, rewards, one more round.

## 4. Controls

One tap anywhere on the screen jumps. Pause is the only button during play. While a new-hazard splash shows, the sky freezes and taps are ignored.

## 5. Scoring

- A landing scores 10 points times the combo multiplier.
- A **perfect** landing (the flight line passes within 40% of the orbit radius from the planet's center) adds 5 base points.
- A meteor that passes close and leaves without a hit counts as dodged: +5 points.
- A gold moon on a planet gives a coin when the rocket lands there.

## 6. Lives and combos

3 lives. A miss, a meteor hit, or staying on an unstable star until it collapses costs a life and resets the combo. Each landing raises the combo; every 15 landings in a row starts **hyperspace** for 6 s (points ×2).

## 7. Difficulty

**Speed never stops rising.** The rocket speed is 0.5 screen widths per second times 1 + 0.006 × seconds of difficulty clock, with no ceiling (`RoundConfig.speedGrowth`). The gap between planets grows slowly too (up to ×1.3).

**One new thing at a time.** Novelties unlock by landings, at least 12 s apart (`RoundConfig.noveltyGap`):

| Landings | Novelty |
| --- | --- |
| 6 | Gold moons (coins) |
| 20 | Meteors crossing the screen |
| 38 | Drifting planets |
| 60 | Unstable stars that collapse after a few seconds |
| 90 | Tight orbits |

A novelty the player has never seen freezes the sky for 2.2 s with a big splash, then a one-line notice. Later rounds only show the splash. The first round is a tutorial: slower rocket and every novelty pushed back 6 landings.

### Adaptive difficulty

The difficulty clock follows the player's form (`lib/rules/adaptive_pace.dart`, `lib/progression/skill.dart`): clean, perfect play pushes it up to 1.6× real time; a lost life gives a breather and a short slowdown. Strong players start faster and closer to the speed they already handle; two short rounds in a row bring a mercy round. The daily run uses the fixed schedule so scores compare.

## 8. Extras

- **Slow motion** booster: 6 s at 55% speed.
- **Second chance:** restores one life once per round (coins or a rewarded ad).
- Coin planets, dodge points and perfects feed missions, achievements and challenges.

## 9. Modes

### Endless

The main mode and the MVP:

- No fixed end
- Rising difficulty
- 3 lives
- Running score
- Personal best
- Game over when lives hit zero

### Daily run

The same endless round for everyone on a given date: the random seed comes from the local date. It keeps its own best for the day and does not touch the endless personal best.

### Challenges

A secondary mode. The structure must hold about 30 challenges defined as data, not as one class per challenge. Examples of goals:

- Reach 500 points
- Reach a combo of 20
- Finish a round with no mistakes
- Reach 1000 points before a timer ends
- Sort 100 objects correctly

### Later modes

New modes plug in beside Endless and Challenges. They do not rewrite the sorting rules.

## 10. Economy

**ORBITA Coins** are the only soft currency. They come from rounds, challenges, daily rewards, and special goals. They buy cosmetics.

Cosmetics:

- Object skins
- Color themes
- Container skins
- Backgrounds
- Visual effects

Cosmetics never change speed, score, or lives.

### Daily rewards

A seven-day streak calendar (15, 20, 25, 35, 45, 60, 120 coins). Claiming on consecutive local days walks the calendar; missing a day starts again from day 1. Day 7 also grants one charge of each booster. Skipping a claim never blocks play.

### Daily missions

Three missions a day, one from each difficulty tier, picked from the local date so they are the same on every device. Some count across every round of the day (rounds played, objects sorted, perfect sorts, bombs let through, objects of one color), others keep the best round (score, combo, seconds survived). A finished mission is claimed by hand for coins and 25 XP.

### Levels

Each finished round gives XP (10, plus score / 40, plus half the objects sorted). Level `n` to `n + 1` costs `60 + 30 × (n − 1)` XP. Each level pays coins, every second level a Slow Motion charge, every fourth an Extra Life charge, and some levels unlock looks (Noir at 3, Lagoon at 6, Star objects at 8, Solar at 10). Noir, Lagoon, and Solar stay in the store catalog for a later paid release, but while real money is off they are level rewards, so nothing in the game is a dead end.

### Boosters

Two boosters, implemented behind a shared interface so more can be added:

- **Second Chance** (shown as Extra Life) — restore one life, once per round. 80 coins in the shop
- **Slow Motion** — temporarily reduce gameplay speed. 50 coins in the shop

Boosters also come from levels and the day-7 daily reward.

## 11. Presentation

Look: colorful, playful, modern, clean. Not a toddler toy, and not a grey technical demo.

Screens:

1. Splash / Bootstrap
2. Main Menu
3. Gameplay
4. Pause
5. Game Over
6. Results
7. Challenges
8. Shop
9. Collection
10. Settings

Bootstrap, Main Menu, and Gameplay are routes. Pause and the results panel are overlays on `/play`. There is no Menu button during play: leaving goes through Pause, so a stray thumb cannot end a round. The game pauses itself when the app goes to the background.

The results panel counts the score up, celebrates a new best, says "only N points from your best" when the player was close, and lists coins, XP, level-ups, finished challenges, finished missions, and the progress of the nearest unfinished challenge. Play again is the biggest button.

Challenges, Missions, Shop, Collection (shown as Looks), and Settings are their own routes from the menu. The menu shows level and XP, coins, the daily calendar, the missions tile, and the daily run tile. The first-round tutorial flag is `hintSeen` on the save. Settings can reset it.

All player-facing text is in Spanish and English (`lib/shell/strings.dart`), following the device language.

### Gameplay HUD

Score, personal best, lives, combo, pause, the conveyor, and the containers. The containers stay the most obvious control.

### Motion

Spawn, travel, correct sort, wrong sort, lost life, combo step, game over, rewards. Animation never blocks input.

### Look

Night-blue field with a gradient, chunky raised buttons, floating shapes in the menu, and a word mark in the five sorting colors. Objects have a shadow, a highlight, and their color symbol. Containers are raised and squash when an object lands. A correct sort flies the object into its container with a burst of particles and a floating score. The lead object has a pulsing ring.

### Audio and haptics

Music, correct (pitch rises with the combo), perfect, wrong, bomb, combo, fever, unlock, level up, button, reward, game over. Effects rotate through a pool of players so fast play does not cut sounds off. Music and effects have separate volume controls. Vibration: a light tap on a correct sort, medium on a milestone, heavy on a mistake, and an on/off switch in Settings.

## 12. Business model

Free to play. The catalog and the placement rules are in the build. No ad or purchase SDK is linked, and normal play does not show a fake ad.

- Rewarded ads are opt-in. The local gateway completes one only when a debug or test double says so.
- Interstitials are allowed only between rounds, behind a frequency cap, never during a round, never at cold start, and never back to back.
- Remove ads is a non-consumable at 3.99 EUR. It removes interstitials and keeps rewarded ads optional.
- Coin packs are 0.99 / 2.99 / 4.99 EUR.
- Store cosmetic themes are 1.99 to 3.99 EUR. Coin-priced looks are a separate offline shop.

No subscriptions. Prices live on `storeCatalog`. `adsRemoved` in the save is a local presentation flag. The store has to restore it later. Continue once, double coins, and an extra daily reward are granted only when the gateway reports completion.

## 13. Analytics hypotheses

Events, behind `Analytics`. `lib/rules` does not import it. Debug builds log them. Release builds use a no-op until a vendor is chosen:

`session_started`, `game_started`, `game_finished`, `combo_reached`, `challenge_completed`, `reward_claimed`, `ad_impression`, `ad_reward_completed`, `purchase_completed`.

When relevant, attach score, round duration, difficulty step, mistakes, mode, and reward type.

Early targets, treated as hypotheses rather than promises:

| Metric | Hypothesis |
|---|---:|
| D1 retention | ≥ 30% |
| D7 retention | ≥ 10% |
| Rounds per session | ≥ 3 |
| Session length | 3–8 minutes |

## 14. Quality bar

- 60 FPS on supported phones
- Immediate taps
- Fast loads
- No UI stalls
- No per-frame allocations on the hot path
- Object pooling when objects spawn often enough to matter
- Safe areas and common phone aspect ratios
- Offline rounds

## 15. MVP acceptance

The MVP is accepted when a player can start from the menu, see objects move on the conveyor, sort them, gain points, lose lives, build combos, feel difficulty rise, reach game over at zero lives, see the final score, keep a personal best, and play again. The build runs offline and compiles for iOS and Android. Ads and store submission are not required for that acceptance.

## 16. Priority

1. A round people want to repeat
2. Precise controls
3. Retention
4. Look and sound
5. Progression
6. Analytics
7. Monetization
8. Future scale

Do not trade the round for an earlier ad.
