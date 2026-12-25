# Running Wavr on a Huawei MatePad SE from Windows

## The one thing to know first

**DevEco Studio cannot run this project.** It's an IDE built around ArkTS/eTS,
Java, and C++ for native HarmonyOS apps — it has no Dart support at all.
DevEco Studio's Flutter integration (the `ohos` platform target) is for a
completely different scenario: compiling Dart down to a native HarmonyOS
NEXT app on devices that have *no* Android compatibility layer at all
(newer phones running pure HarmonyOS 5+).

Your MatePad SE runs **HarmonyOS 2–4 / EMUI**, which is still AOSP-based
underneath. It runs standard Android APKs directly. So for this tablet,
you don't touch DevEco Studio for building or running the app — you use
the normal Flutter/Android toolchain, exactly like deploying to any other
Android tablet. DevEco Studio only becomes relevant if you later want to
*publish* through AppGallery Connect (optional, covered at the end).

## What's different in this build

Two things were added for Huawei reliability, neither requires HMS Core
or an AppGallery account to use:

1. **AGConnect Gradle wiring** (`android/build.gradle`, `android/app/build.gradle`)
   — present but inert unless you drop an `agconnect-services.json` into
   `android/app/`. Without that file the plugin doesn't apply at all, so
   sideloaded builds are unaffected.
2. **Battery-optimization helper** (`lib/services/huawei_compat.dart` +
   `MainActivity.kt`) — EMUI kills background audio aggressively to save
   power. Settings now shows a card (only on detected Huawei/Honor devices)
   that opens the system dialog to exempt Wavr from battery optimization,
   plus a shortcut to EMUI's "App launch management" screen. This is plain
   `PowerManager`/`Settings` API, no Huawei SDK involved.

## Step-by-step: Windows → MatePad SE

### 1. Enable Developer Mode + USB debugging on the MatePad SE

- Settings → About tablet → tap **Build number** 7 times
- Back out to Settings → **System & updates → Developer options**
- Enable **USB debugging**
- Set USB connection mode to **Transfer files** when you plug in (HiSuite
  may grab the port otherwise — close HiSuite if it auto-launches)

### 2. Install Huawei USB drivers on Windows

Standard `adb` on Windows usually doesn't auto-detect Huawei tablets.

```
# Easiest path: install HiSuite once just for the drivers, then close it
https://consumer.huawei.com/en/support/hisuite/
```

Or pull the driver-only package from Huawei's developer site if you'd
rather skip HiSuite entirely.

### 3. Verify the device is visible

```powershell
adb devices
```

You should see something like:
```
List of devices attached
ABC123XYZ       device
```

If it shows `unauthorized`, check the tablet screen for an "Allow USB
debugging" prompt and tap Allow.

If it shows nothing, the driver didn't install correctly — Device Manager
on Windows should show the tablet under **Portable Devices** or
**Android Device**, not as an unknown device.

### 4. Get Flutter dependencies

```powershell
cd wavr
flutter pub get
```

### 5. Confirm Flutter sees the tablet

```powershell
flutter devices
```

Expected output includes a line like:
```
MatePad SE (mobile) • ABC123XYZ • android-arm64 • Android 12 (API 31)
```

### 6. Run it

```powershell
flutter run -d ABC123XYZ
```

(or just `flutter run` if it's the only device attached). First run will
be slower while Gradle resolves dependencies including the Huawei Maven
repo added for AGConnect.

### 7. After install: allow background playback

Open the app → **Settings** → you'll see a **"Huawei Device Detected"**
card (only shows up on actual Huawei/Honor hardware) → tap **"Allow
background playback"**. This is the single most important step — without
it, EMUI will pause/kill the audio within a minute or two of the screen
turning off.

## Building a standalone APK to sideload (no cable needed after this)

```powershell
flutter build apk --release
```

Output: `build\app\outputs\flutter-apk\app-release.apk`

Copy that file to the MatePad SE (USB transfer, or upload somewhere and
download on-device), then open it with a file manager and tap to install.
You'll need to allow "Install from unknown sources" the first time —
EMUI will prompt for this automatically when you try to open the APK.

## Optional: Publishing through AppGallery Connect (via DevEco Studio)

This is only needed if you want Wavr distributed through Huawei's own app
store rather than sideloaded. This is where DevEco Studio actually comes
into play — not for building/running, but for its bundled AppGallery
Connect tooling and signing wizard:

1. Create a project at https://developer.huawei.com/consumer/en/service/josp/agc/index.html
2. Register the app with package name `com.wavr.app`
3. Download the generated `agconnect-services.json`
4. Drop it into `android/app/agconnect-services.json` — the Gradle config
   in this project will automatically pick it up and apply the AGConnect
   plugin on the next build
5. In DevEco Studio: **File → Open** the `android/` folder (DevEco can
   open plain Android Gradle projects, not just ArkTS ones) to use its
   signing config wizard, or just sign manually with `flutter build apk`
   and a keystore via standard Android signing — DevEco isn't required
   for this part either, it just makes the AppGallery signing flow more
   guided if you're new to it.
6. Upload the signed APK/AAB through AppGallery Connect's console

This step is entirely optional for getting the app running on your own
MatePad SE — steps 1–7 above are sufficient for that.
