# Beginner Guide

This guide uses a safe feature-branch workflow. Do not upload project changes directly to main.

## 1. Get the project

Open the [Ladder Legends repository](https://github.com/MANayab/Ladder-Legends) and download the source ZIP, or clone it on a computer with Git and Flutter installed.

## 2. Make a feature branch

Create a branch for one focused change, for example:

```bash
git switch main
git pull
git switch -c feat/my-change
```

Make the change, add or update tests, and update CHANGELOG.md, README.md and relevant docs.

## 3. Open a pull request and wait for CI

Push the feature branch and open a pull request targeting main. GitHub Actions runs automatically for pull requests.

Before merging, confirm:
- flutter pub get succeeds.
- flutter analyze reports no issues.
- All unit, widget, rendering and simulation tests pass.
- The release APK builds and remains below the 52 MB project budget.
- The PR diff contains only the intended change.

Merge only after the required checks are green. The normal merge-commit method preserves branch history. The push to main starts a second CI build; verify that run too.

## 4. Download and install the APK

- **Latest published release:** [GitHub Releases — latest](https://github.com/MANayab/Ladder-Legends/releases/latest). Download LadderLegends.apk.
- **Pull-request or main build:** open Actions, choose a successful Build Ladder Legends APK run, then download LadderLegends-apk from Artifacts. The ZIP contains LadderLegends.apk.

Transfer the APK to your Android phone, open it, allow your file manager or browser to install unknown apps if Android asks, and tap Install.

**Signing note:** current CI has no release-signing secrets configured, so CI uses the Android debug key. This APK is suitable for direct testing. It is not signed with a production Play Store upload key.

## 5. Common build issues

| Problem | What to check |
|---|---|
| Workflow not listed | Confirm .github/workflows/build-apk.yml is committed on the branch. |
| Missing Dart file or import | Check the PR diff and ensure every referenced file is committed. |
| Flutter analyze fails | Fix the reported analyzer issue before merging. |
| Tests fail | Read the exact failing test and repair the underlying regression; do not delete or weaken the test to make CI green. |
| APK exceeds 52 MB | Inspect bundled assets and build output before changing dependencies or asset quality. |
| Release is not published | Confirm a version tag beginning with v was pushed and matches pubspec.yaml (excluding the build number). |
