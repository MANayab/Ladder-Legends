# Releasing a new version

Every change ships through a feature branch, pull request and green CI. Do not commit feature or release changes directly to main.

## Feature delivery

1. Create a focused branch from the current main.
2. Implement one scoped change. Add/update tests and update CHANGELOG.md, README.md and relevant design/asset documentation.
3. Push the branch and open a pull request targeting main.
4. Wait for GitHub Actions: dependency resolution, flutter analyze, all tests and the release APK build must pass. Confirm the APK is below 52 MB.
5. Review the complete diff and merge using a normal merge commit.
6. Verify the follow-up CI run on the resulting main commit is green.

## Version and release preparation

1. In a separate release-preparation branch, bump version: in pubspec.yaml using MAJOR.MINOR.PATCH+BUILD. The build number must increase; the tag omits the +BUILD suffix.
2. Move the corresponding [Unreleased] notes in CHANGELOG.md into a dated version section.
3. Update README.md, STORE_LISTING.md, docs/BEGINNER_GUIDE.md, this guide and docs/ASSETS_LICENSES.md. Keep feature and theme names aligned with the shipped app. Add screenshots only when real screenshots have been captured.
4. Open a release-preparation PR into main. Require the same green checks and APK-size gate; merge with a normal merge commit.
5. Verify CI is green on the new main SHA.
6. Create and push the matching version tag (for example, v1.1.0). The tag must match the semantic version in pubspec.yaml without the build number.
7. Verify the GitHub Release exists, contains LadderLegends.apk, and has accurate release notes.

## Signing

The current repository workflow has no release-signing secrets configured. It therefore builds the APK with the Android debug key. State this clearly in release notes. Do not describe the artifact as production-signed or Play Store-ready. A production signing identity must be configured and managed securely by the repository owner; never commit keystores or passwords.
