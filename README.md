# Adora Location Tracker

Flutter hiring assignment for foreground, background, and terminated-state location tracking on Android and iOS.

## What It Does

- Requests foreground and background location permissions.
- Captures a high-accuracy foreground location from the main screen.
- Starts and stops continuous background tracking from a user-controlled toggle.
- Persists every location update to an on-device JSONL log.
- Shows the current or last known latitude/longitude, accuracy, provider, mock status, source, and timestamp.
- Keeps an Android foreground-service notification visible while tracking is active and updates it with the latest coordinate.
- Registers background callbacks as Flutter entry points so location updates can continue when the app UI is not active.

## Project Structure

```text
lib/
  main.dart
  src/
    app.dart
    home/
      home_screen.dart
    location/
      location_background_callbacks.dart
      location_cubit.dart
      location_state.dart
      location_log_store.dart
      location_sample.dart
third_party/
  background_locator_2/
```

The app is intentionally small but separated by responsibility:

- `LocationCubit` owns permission flow, foreground capture, tracker lifecycle, and UI state.
- `LocationState` exposes immutable state for the UI.
- `LocationBackgroundCallbacks` owns isolate-safe background callbacks and notification text updates.
- `LocationLogStore` owns durable location persistence.
- `LocationSample` is the shared foreground/background location model.
- `HomeScreen` renders the permission/tracking status, last location, controls, and recent log.

The UI state is managed with `flutter_bloc` and Cubit. The background-location engine is a vendored, current-toolchain-compatible copy of `background_locator_2` because the assessment's critical behavior is recurring location callbacks from a foreground service after the app UI is inactive or removed from recents.

## Platform Configuration

Android is configured with foreground, background, notification, and wake-lock permissions in `android/app/src/main/AndroidManifest.xml`. The background tracking service runs as a location foreground service.

Android backup/data extraction is disabled for app data so locally persisted location logs are not eligible for cloud backup or device-transfer migration.

iOS is configured with `NSLocationWhenInUseUsageDescription`, `NSLocationAlwaysAndWhenInUseUsageDescription`, `NSLocationAlwaysUsageDescription`, and `UIBackgroundModes` containing `location`.

## Important OS Note

Android supports continuing a foreground service after the app is removed from recents, subject to the device vendor's battery policy.

iOS supports background location when the user grants Always permission and the system allows the app to continue receiving location updates. If the user force-quits an iOS app, iOS may suppress further background execution until the user opens the app again. The project is configured for the maximum supported iOS behavior, but that final force-quit behavior is controlled by the operating system.

## Setup

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Build

```bash
flutter build apk --release
flutter build ios --no-codesign
```

The Android APK is generated at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

The iOS command validates the iOS project without requiring an Apple signing profile.

## Manual QA Checklist

- Launch the app.
- Grant foreground location permission.
- Tap `Capture foreground location` and confirm a coordinate appears.
- Enable `Background tracking`.
- Grant Always location permission when prompted.
- Confirm the persistent Android notification appears.
- Background the app and wait for updates.
- Remove the app from recents on Android and confirm the foreground-service notification remains active.
- Reopen the app and confirm recorded updates are still visible.
- Disable tracking and confirm the foreground service stops.
- Clear the log and confirm the empty state returns.

## Verification

Verified locally:

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
flutter build ios --no-codesign
```

Android emulator QA was also completed with:

- release APK install and launch
- foreground location capture using emulator GPS
- background tracking toggle
- persistent notification inspection
- background updates at the configured interval
- app removal from recents while the foreground-service notification stayed active
- relaunch after recents removal with persisted background updates visible
- logcat crash scan after the final fix
