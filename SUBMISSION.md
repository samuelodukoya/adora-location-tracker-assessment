# Adora Flutter Hiring Assignment Submission

Hello Adora team,

Thank you for sharing the Flutter hiring assignment. I completed the location-tracking mobile app requested in the assessment.

## Summary

I built a Flutter application that handles foreground and background location tracking on Android and iOS. The app lets the user enable or disable tracking, captures accurate foreground location fixes, persists location updates locally, displays the most recent location in the UI, and updates an Android persistent notification while background tracking is active.

## Implemented Requirements

- Location permission request and handling for Android and iOS.
- Foreground high-accuracy location capture.
- Background tracking with a foreground service on Android.
- Background callback entry points for location updates when the Flutter UI is not active.
- Persistent JSONL storage for location updates.
- Location logging at regular intervals.
- Android persistent notification showing the latest location.
- Simple UI showing tracking status, last known location, controls, and recent updates.
- User-controlled toggle to enable or disable background tracking.
- Android and iOS platform permission configuration.
- Android backup/data extraction disabled for locally persisted location logs.

## Technical Notes

The app uses `flutter_bloc` with a `LocationCubit` for UI and tracker state, `geolocator` for foreground location capture, `permission_handler` for permission flow, `shared_preferences` for local state, and a vendored copy of `background_locator_2` for background tracking. The package was vendored because the published package needed Android Gradle/Kotlin/Dart compatibility updates for the current Flutter toolchain.

I kept the background engine focused on location callbacks rather than a generic background-service loop because the assessment's critical behavior is reliable foreground-service location updates after the app UI is inactive or removed from recents. This was verified on Android with the release APK.

The project is structured with a small separation of concerns:

- `LocationCubit` manages permissions, foreground capture, tracking lifecycle, and immutable UI state.
- `LocationState` exposes the current tracking status, busy state, and recent samples.
- `LocationBackgroundCallbacks` handles background-isolate callbacks and notification updates.
- `LocationLogStore` persists updates to local storage.
- `LocationSample` normalizes foreground and background location data.
- `HomeScreen` renders the user-facing tracking experience.

## OS Behavior Note

Android foreground-service tracking is configured to continue after the app is removed from recents, subject to device battery policy.

iOS is configured with Always location permission and background location mode. However, iOS may stop background execution after an explicit user force-quit. The app is configured for the maximum supported background-location behavior, but force-quit behavior is ultimately controlled by iOS.

## Verification

I verified the project with:

```bash
flutter analyze
flutter test
flutter build apk --debug
flutter build apk --release
flutter build ios --no-codesign
```

I also performed Android emulator QA with the release APK: launch, foreground capture, background tracking, persistent notification validation, removal from recents, relaunch, persisted background update review, and logcat crash scan.

## Build Output

The Android APK is available after release build at:

```text
build/app/outputs/flutter-apk/app-release.apk
```

Best regards,
Samuel Odukoya
