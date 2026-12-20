# 🪜 Ladder Legends

[![Build APK](https://github.com/MANayab/Ladder-Legends/actions/workflows/build-apk.yml/badge.svg)](https://github.com/MANayab/Ladder-Legends/actions/workflows/build-apk.yml)
[![Latest release](https://img.shields.io/github/v/release/MANayab/Ladder-Legends)](https://github.com/MANayab/Ladder-Legends/releases/latest)

### 👉 [Download the latest APK](https://github.com/MANayab/Ladder-Legends/releases/latest)

**Snake & Ladder Board Game — Roll. Climb. Become a Legend.**

Free offline Snake & Ladder board game for Android (Flutter) with 4-player mode, original characters and auto-built APKs.

## Features

- 10×10 board, zig-zag numbering, 2–4 players (Human or Computer – Easy/Hard)
- Modes: **Pass & Play**, **vs Computer**, **Quick Match** (random board)
- 3D-style dice roll with sound and haptics; tokens hop square by square, slide down snakes and climb ladders
- Boards: **Easy**, **Classic**, **Hard** and a **Random** generator (always winnable, never overlapping)
- Rules you can toggle: extra turn on a 6 (default on), exact roll to finish (default off), sound, music, haptics
- Six original characters drawn in code: Ember Fox, Luna Owl, Mossy Turtle, Coral Axolotl, Bolt Robot, Maple Panda
- Four friendly snakes: Zig, Zap, Mellow and Gloom
- Three themes: **Candy Meadow**, **Neon Night**, **Jungle Ruins**
- Winner screen with confetti and ranking, Rematch and Home
- Saves settings, last players, theme and win stats on the device
- 100% offline, no ads, no tracking, no external assets

## Download

1. Open the **Actions** tab → latest **Build Ladder Legends APK** run → download the **LadderLegends-apk** artifact (a zip containing `LadderLegends.apk`), **or**
2. Open **Releases** and download `LadderLegends.apk` (created when a tag such as `v1.0.0` is pushed).
3. On your phone allow "Install unknown apps" for your browser/file manager and open the APK.

## Build it yourself

```bash
flutter create . --platforms=android --org com.ladderlegends --project-name ladder_legends   # only if android/ is missing
python3 tool/patch_android.py        # sets id, label, portrait, icon (and signing if secrets exist)
flutter pub get
flutter test
flutter build apk --release
```

The GitHub Actions workflow (`.github/workflows/build-apk.yml`) does all of this automatically on every push to `main`.

### Release signing (optional)

Add the secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS` and `KEY_PASSWORD` in *Settings → Secrets and variables → Actions*. Without them the APK is signed with the debug key so it always builds. See `docs/BEGINNER_GUIDE.md`.

## Project layout

```
lib/main.dart            app entry
lib/models               plain data classes
lib/logic                pure-Dart rules: board, dice, AI, engine, generator/validator
lib/services             saved state, code-generated audio
lib/theme                the three themes
lib/ui/screens           Splash, Home, Setup, Game, Winner, Theme, Settings, How to Play, Stats
lib/ui/painters          CustomPainter art: characters, board, snakes, ladders, dice, logo
lib/ui/widgets           buttons, dice, avatar, confetti
test/                    unit tests for the game logic
tool/                    Android patch + icon scripts
```

## Screenshots

Add your screenshots to `docs/screenshots/` and link them here.

## License

MIT — see [LICENSE](LICENSE). Privacy: see [PRIVACY_POLICY.md](PRIVACY_POLICY.md).
