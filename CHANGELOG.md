# Changelog

All notable changes to this project are documented here.
Format: [Keep a Changelog](https://keepachangelog.com/en/1.1.0/) · Versioning: [Semantic Versioning](https://semver.org/).

## [Unreleased]

### Changed
- Added adaptive, uniformly scaled 2–4 player pawn layouts in a centred two-row stagger; back-row pawns render first and front-row pawns render last; the row separation is 0.1 cell for 2 players and 0.2 cell for 3–4.
- Kept one-player pawn geometry unchanged; 2-player scale targets 0.8 and 3–4-player scale targets 0.55, subject only to a plaque-clearance cap.

### Tests
- Added measured face-visibility, pairwise face-centre separation, cell-bound and plaque-intersection checks for every square and square 1 at four compact cell sizes.


### Added
- Slim, tapered bodies with transverse bands across all four original snake species.
- Curved, highlighted rope rungs and rope lashings on teak ladders, drawn entirely with Flutter Canvas paths.


## [1.1.0] - 2026-12-26

### Added
- Screen-space opaque number plaques on all 100 board squares, with 12 logical-pixel numerals and a minimum 22×20 logical-pixel plaque.
- Rendered-pixel regression coverage for all 100 squares and all three in-app themes, including an opacity invariant against different underlying board artwork.
- Automated Android APK builds for every pull request, with read-only default workflow permissions and write permission isolated to tag releases.

### Changed
- Updated the portrait board presentation and player/gameplay layout while retaining the Classic and Adventure rules.
- Bundled the Inter SemiBold and Bold font files in the application; font rendering works offline.

### Build
- Release artifact: LadderLegends.apk.
- This release APK is debug-signed because no release-signing secrets are configured. It is suitable for direct Android testing, not a production Play Store signing identity.
- Verification: Flutter analyze passed; 75 tests passed; release APK built at 50.9 MB (below the 52 MB budget).

## [1.0.0] - 2026-12-20

### Added
- Snake & Ladder game on a 10×10 zig-zag board for 2–4 players (Human or Computer).
- Pass & Play, vs Computer and Quick Match modes.
- Easy, Classic and Hard boards plus a validated random generator.
- Classic and Adventure modes with deterministic Adventure board events.
- Six original code-drawn characters and four original snake designs.
- Three in-app visual themes: Verdant Atelier, Nocturne and Relic.
- Dice, code-generated sound effects and music, haptics, mute toggle, winner screen, ranking, rematch and saved settings.
- Offline-first Android app with no ads, tracking, accounts or in-app purchases.
