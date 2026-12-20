# Releasing a new version

Follow this checklist for every change that ships.

1. **Code and tests** – update the code and add or adjust tests in `test/`.
2. **Version** – bump `version:` in `pubspec.yaml` as `MAJOR.MINOR.PATCH+BUILD` (e.g. `1.1.0+2`). The build number must always increase.
3. **Changelog** – move the `[Unreleased]` items in `CHANGELOG.md` into a new `## [X.Y.Z] - YYYY-MM-DD` section (Added / Changed / Fixed / Removed).
4. **Docs** – update everything the change touches: `README.md` (features, download link, screenshots), `STORE_LISTING.md`, `docs/BEGINNER_GUIDE.md`.
5. **Commit** with a Conventional Commit message (`feat:`, `fix:`, `docs:`, `chore:`, `refactor:`, `test:`) and push to `main`. Wait for the Actions run to turn green.
6. **Tag** the release: `git tag vX.Y.Z && git push origin vX.Y.Z` (or Releases → Draft a new release → new tag). The tag must match the `pubspec.yaml` version without the `+BUILD` part, otherwise the workflow stops.
7. **Verify** the Releases page has `LadderLegends.apk` and the release notes match the changelog.

Signing: add the secrets `KEYSTORE_BASE64`, `KEYSTORE_PASSWORD`, `KEY_ALIAS`, `KEY_PASSWORD` (see `docs/BEGINNER_GUIDE.md`, section 6) to sign with your own key. Never commit keystores or passwords.
