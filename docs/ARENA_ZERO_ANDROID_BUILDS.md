# Arena Zero Android builds

## Installable debug APK

Changes under `godot/` on `main` start **ARENA ZERO Android debug APK** automatically. You can also run the workflow manually on the main branch. Download the successful run’s **arena-zero-apk-<commit>** artifact, unzip it, and install `arena-zero-debug.apk` (ARM64, Android 7.0+). The included `build-info.txt` ties the package and SHA-256 to the exact source revision.

This is a test APK, not the Play release. GitHub Actions generates a new debug key each run. If Android rejects an update because the signing certificate changed, back up any important game data before uninstalling the old test build; uninstalling deletes local app data. For repeated local builds, keep the same local debug keystore.

## App Bundle for later

In GitHub Actions, select **ARENA ZERO Android release AAB** → **Run workflow** on `main`. Set `version_code` to the next unused Play version code, and set `version_name` as you want it displayed. Artifacts are held for 30 days. The AAB is not directly installable; the workflow does not contact Google Play or publish anything.

The default is an **unsigned AAB** for handoff. Only select **sign_release** once your approved release upload key is configured through GitHub Actions secrets:

| GitHub Actions secret | Meaning |
| --- | --- |
| `ARENA_ANDROID_UPLOAD_KEYSTORE_B64` | Base64-encoded upload keystore file |
| `ARENA_ANDROID_UPLOAD_KEY_ALIAS` | Key alias |
| `ARENA_ANDROID_UPLOAD_STORE_PASSWORD` | Keystore password |
| `ARENA_ANDROID_UPLOAD_KEY_PASSWORD` | Key password if different from the keystore password |

Keep the key, passwords and backup out of Git and chat. For an existing Play app, use its proper upload key rather than generating a random replacement. A signed AAB still requires your separate upload/release step.

## Local APK fallback

Install **Godot 4.8 and its matching export templates**, Java 17, and the Android SDK packages for **platforms;android-36** and **build-tools;36.1.0**. In Godot Editor Settings → Export → Android, set the SDK and Java paths. The local debug keystore can be configured in the same editor settings. Then run from the repository root:

```sh
mkdir -p godot/build
godot --headless --editor --path godot --import --quit
godot --headless --path godot --export-debug "Android Debug APK" build/arena-zero-debug.apk
"$ANDROID_HOME/build-tools/36.1.0/apksigner" verify --verbose --print-certs godot/build/arena-zero-debug.apk
sha256sum godot/build/arena-zero-debug.apk
```

The expected application ID is `com.frshtagl.arenazero`, target SDK 36, version code 1, and the only enabled architecture is ARM64. See the [official Godot Android export guide](https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html).
