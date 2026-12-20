# Beginner Guide

## 1. Upload the files to GitHub (works from a phone browser too)

**Computer:** open https://github.com/MANayab/Ladder-Legends → **Add file → Upload files** → drag in the *contents* of the unzipped project (keep the folders: `lib`, `test`, `tool`, `docs`, `.github` …) → **Commit changes** to `main`.

**Phone browser:**
1. Unzip the project with your Files app.
2. Open the repo in Chrome and request the desktop site (⋮ menu → *Desktop site*).
3. **Add file → Upload files**, pick the files/folders and commit.
   GitHub's mobile upload can be limited to a few files at a time — upload folder by folder, or create each file with **Add file → Create new file** and type a path such as `lib/main.dart` (typing `/` creates folders).
4. The workflow file **must** be at exactly `.github/workflows/build-apk.yml`.

## 2. Run the Action
Repo → **Actions** → **Build Ladder Legends APK** → **Run workflow** (it also runs on every push to `main`). Wait about 5–10 minutes for the green tick.

## 3. Download the APK
- **Artifacts:** open the finished run → scroll to *Artifacts* → **LadderLegends-apk** (zip with `LadderLegends.apk`).
- **Releases:** create a tag, e.g. repo → **Releases → Draft a new release → new tag `v1.0.0` → Publish**. The workflow attaches `LadderLegends.apk` automatically.

## 4. Install on Android
Copy/download the APK to your phone → open it → allow **Install unknown apps** for that app when asked → **Install**.

## 5. Fix common build errors
| Problem | Fix |
|---|---|
| Workflow not listed in Actions | File must be `.github/workflows/build-apk.yml` on the `main` branch. |
| `Target of URI doesn't exist` / missing file | A file was skipped during upload. Compare with the file tree; upload the missing one. |
| `Waiting for another flutter command…` / Gradle download fails | Re-run the job (**Re-run all jobs**); it is usually a temporary network issue. |
| `Release build failed … signing` | Re-check the four secrets, or delete them to fall back to the debug key. |
| `flutter analyze` / tests show a red ✗ but APK built | Those steps are non-blocking. Open the log, fix the message, or ignore. Remove `continue-on-error: true` in the workflow to make them strict. |
| Release not created | Releases are only made for tags starting with `v`. |

## 6. Create a keystore and add signing secrets (Play Store)
On a computer with Java (or Android Studio's terminal):
```bash
keytool -genkey -v -keystore upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
base64 -w0 upload-keystore.jks > keystore.b64      # macOS: base64 -i upload-keystore.jks -o keystore.b64
```
Repo → **Settings → Secrets and variables → Actions → New repository secret**:

| Secret | Value |
|---|---|
| `KEYSTORE_BASE64` | the whole content of `keystore.b64` |
| `KEYSTORE_PASSWORD` | the keystore password you typed |
| `KEY_ALIAS` | `upload` (the alias you used) |
| `KEY_PASSWORD` | the key password you typed |

Run the workflow again — the APK is now signed with your key. **Back up `upload-keystore.jks` and the passwords safely; never commit them.** For the Play Store you normally upload an app bundle (`flutter build appbundle --release`) — change the build step if you need an `.aab`.
