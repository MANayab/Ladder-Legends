# 🪜 Ladder Legends

**Snake & Ladder Board Game — Roll. Climb. Become a Legend.**

Ladder Legends is a free, offline Android board game built with Flutter. Play locally with 2–4 people or challenge the computer.

## Features

- 10×10 zig-zag board with opaque, readable number plaques on all 100 squares.
- **2–4 players** in Pass & Play or vs Computer (Easy/Hard).
- **Quick Match** for a fresh random board.
- **Boards:** Easy, Classic, Hard and validated Random.
- **Modes:** Classic and Adventure. Adventure adds deterministic checkpoints, treasure, traps and portals; Classic keeps the original snakes-and-ladders rules.
- Six original code-drawn characters: Ember Fox, Luna Owl, Mossy Turtle, Coral Axolotl, Bolt Robot and Maple Panda.
- Four original slim, banded snakes: Zig, Zap, Mellow and Gloom.
- Wooden ladders with individually drawn rope rungs and lashings in the Relic/Jungle board art.
- Larger, gently elevated pawns with stable, symmetric 2–4 player lanes that stay within each square and below number plaques.
- Three selectable in-app themes: **Verdant Atelier** (warm ceramic), **Nocturne** (dark lacquer) and **Relic** (weathered stone and teak).
- Dice, synthesized sound effects/music, haptics, mute controls, winner ranking and rematch.
- Settings and player preferences are saved locally.
- Fully offline: no ads, tracking, accounts, network gameplay or in-app purchases.

## Download

**[Download the latest Android release](https://github.com/MANayab/Ladder-Legends/releases/latest)**

Download LadderLegends.apk from the latest release assets. To test an unreleased commit, open Actions, select a successful build, and download the LadderLegends-apk artifact (ZIP containing the APK).

On Android, allow your browser or file manager to install unknown apps when prompted, then open the downloaded APK.

## Build it yourself

```bash
flutter create . --platforms=android --org com.ladderlegends --project-name ladder_legends   # only if android/ is missing
python3 tool/patch_android.py
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

GitHub Actions builds the APK for pull requests and pushes to main. Tag pushes beginning with v publish a GitHub Release.

## Fonts and assets

Inter SemiBold and Bold are bundled in assets/fonts/; they are included in the APK and do not require an internet connection. Their licence is included at [assets/fonts/Inter-LICENSE.txt](assets/fonts/Inter-LICENSE.txt). Board, character, snake, ladder and dice illustrations are drawn by the app's own Flutter Canvas code.

## Project layout

- lib/logic — pure-Dart rules, board generation and validation
- lib/models — game and board data
- lib/services — saved state and synthesized audio
- lib/theme — theme palettes and styling
- lib/ui — screens, widgets and CustomPainter artwork
- test/ — unit, widget, rendering and simulation tests
- docs/ — design, asset and release documentation

## License

MIT — see [LICENSE](LICENSE). See [PRIVACY_POLICY.md](PRIVACY_POLICY.md) for privacy information.
