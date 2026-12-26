# Asset and licence register

This register covers fonts, artwork and sound used by the app. Update it whenever an asset is added, replaced or removed.

## Fonts

- assets/fonts/Inter-SemiBold.otf — Inter SemiBold, weight 600.
- assets/fonts/Inter-Bold.otf — Inter Bold, weight 700.
- Both font files are bundled with the Flutter application and packaged into the APK. Runtime font use does not require network access.
- Licence and copyright notice: [assets/fonts/Inter-LICENSE.txt](../assets/fonts/Inter-LICENSE.txt), supplied with the bundled font files. The notice identifies the Inter Project Authors and includes the SIL Open Font License 1.1 and Apache-2.0 licence terms. Preserve this file when redistributing the fonts.

## Artwork

- Board tiles, number plaques, snakes (including the new slim banded bodies), rope-rung ladders, dice, characters and interface illustrations are drawn by the project's own Flutter Canvas/CustomPainter code.
- Rope fibres, band markings, highlights and shadows are vector paths/strokes generated at runtime; no raster art or external asset files were added.
- No copied, traced or third-party game artwork is bundled.
- No paid image, video, model or asset-pack files are used.

## Sound

- No external sound files are bundled.
- Dice, hop, snake, ladder, win and background-music cues are synthesized at runtime by lib/services/wav_synth.dart.
- The synthesized cues are original code-generated effects and do not use third-party samples.
