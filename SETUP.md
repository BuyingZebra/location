# Trail Beacon – Prototype Setup (Windows)

Goal: get the app onto **two Android phones**. One is the "hiker" (beacon), one is the "searcher".
iPhone comes later, built in the cloud (see the end of this guide).

---

## 1. Install the tools (one time, about 1 hour)

1. Install **Android Studio**: https://developer.android.com/studio
   - Open it once and let it finish downloading the Android SDK.
2. Install **Flutter**: https://docs.flutter.dev/get-started/install/windows/mobile
   - Follow the "Android" path.
3. Open **Command Prompt** and run:
   ```
   flutter doctor
   ```
   Fix anything with a red ✗ for Android (it tells you how). Ignore iOS/Xcode lines.

## 2. Create the project

In Command Prompt, go to a folder you want to work in (for example Documents), then:

```
flutter create --org ca.trailbeacon trail_beacon
```

This makes a folder called `trail_beacon`.

## 3. Copy in my files

Replace these two files inside the new `trail_beacon` folder with the ones I sent you:

| My file | Put it here (overwrite) |
|---|---|
| `pubspec.yaml` | `trail_beacon\pubspec.yaml` |
| `main.dart` | `trail_beacon\lib\main.dart` |

## 4. Add Bluetooth permissions (Android)

Open `trail_beacon\android\app\src\main\AndroidManifest.xml` in Notepad.
Paste these lines **just above** the line that starts with `<application`:

```xml
    <!-- Android 11 and older -->
    <uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />
    <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" android:maxSdkVersion="30" />
    <!-- Android 12 and newer -->
    <uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />
    <uses-permission android:name="android.permission.BLUETOOTH_ADVERTISE" />
    <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
```

Save.

## 5. Get the packages

```
cd trail_beacon
flutter pub get
```

If it complains about **minSdk**, open `android\app\build.gradle` (or `build.gradle.kts`)
and set `minSdk` to `21` or higher, then run `flutter pub get` again.

## 6. Put it on the phones

On **each** Android phone:
1. Settings → About phone → tap **Build number** 7 times (turns on Developer options).
2. Settings → Developer options → turn on **USB debugging**.
3. Plug the phone into the computer with USB. Tap **Allow** on the phone.

Then in Command Prompt (inside `trail_beacon`):

```
flutter run --release
```

Do this once per phone (unplug the first, plug in the second, run again).
The app stays installed after you unplug.

If anything errors, copy the red text and send it to me.

---

## 7. Field test (this is the real proof)

Phone A → **I'm hiking**. Lock the screen, put it in a pocket or on the ground.
Phone B → **Search for a hiker**. Walk away until signal is lost, then walk back.

Write down the distance where Phone B **first picks up** the signal:

| Test | Open field | In the woods | Phone A on ground behind a log |
|---|---|---|---|
| Distance first detected | ___ m | ___ m | ___ m |
| WARMER/COLDER led you to it? | Y / N | Y / N | Y / N |
| Phone A battery after 8 hrs beacon | ___ % drop | | |

Send me the results — they decide what we build next.

---

## Later: iPhone (no Mac needed)

1. Add these to `ios\Runner\Info.plist`, inside the main `<dict>`:
   ```xml
   <key>NSBluetoothAlwaysUsageDescription</key>
   <string>Trail Beacon uses Bluetooth so searchers can find you if you're lost.</string>
   <key>UIBackgroundModes</key>
   <array>
     <string>bluetooth-central</string>
     <string>bluetooth-peripheral</string>
   </array>
   ```
2. Build in the cloud with **Codemagic** (free tier): https://codemagic.io
3. Installing on iPhones needs an Apple Developer account (~US$99/yr).

Known iPhone limit to test: when the app is in the background, iPhones broadcast in an
Apple-only format. iPhone searchers should still find it; Android searchers may not.
