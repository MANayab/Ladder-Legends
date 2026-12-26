# Asset and licence register

This register covers assets bundled with the app and sound cues used by the game. Update it whenever an asset is added, replaced or removed.

## Fonts

- `assets/fonts/Inter-SemiBold.otf` — Inter, SemiBold (weight 600).
- `assets/fonts/Inter-Bold.otf` — Inter, Bold (weight 700).
- Licence: SIL Open Font License 1.1, as identified by the existing board painter documentation. The OFL text is not currently present beside the font files in this repository; retain the upstream licence notice when redistributing the font.

## Sound

- No external sound files are bundled.
- Dice throw, bounce and settle cues are synthesized at runtime by `lib/services/wav_synth.dart`. They are original code-generated effects and do not use third-party samples.
- Existing hop, snake, ladder, win and background-music cues are also synthesized in code by `WavSynth`; no external sound licence applies.

## Other assets

- No third-party image, video, model or paid asset-pack files are used by the dice throw implementation.
