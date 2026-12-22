# Changelog

All notable changes to this project are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) · Versioning: [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Added opaque, high-contrast number plaques to all 100 board squares; plaque size is at least 22×20 logical px and numerals are at least 12 logical px.
- Added a rendered-pixel regression test that samples every square's plaque background.
- Stabilized plaque minimum-size assertions against floating-point edge precision and moved GPU image capture onto the widget test's async zone.
- Moved the 100-square plaque pixel sample to each plaque's interior center so rounded corners and outline anti-aliasing cannot produce false failures.

## [1.0.0] - 2026-12-20

### Added
- Snake & Ladder game on a 10×10 zig-zag board for 2–4 players (Human or Computer, Easy/Hard).
- Modes: Pass & Play, vs Computer, Quick Match (random board).
- Easy, Classic and Hard boards plus a validated random generator (always winnable, no overlaps or chains).
- Rules: extra turn on a 6 (default on), exact roll to finish (default off).
- Six original code-drawn characters and four snakes (Zig, Zap, Mellow, Gloom).
- Three themes: Candy Meadow, Neon Night, Jungle Ruins.
- 3D-style dice, code-generated sound effects and music, haptics, mute toggle.
- Winner screen with confetti, ranking, Rematch and Home.
- Saved settings, last players, theme and win stats.
- GitHub Actions workflow that builds `LadderLegends.apk` and publishes it on `v*` tags.
- Unit tests for movement, snakes, ladders, exact finish, extra turn, layout validation and AI.
