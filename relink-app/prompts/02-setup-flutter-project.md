# Prompt 02: Setup Flutter Project

You are setting up the RE:LINK Flutter Android MVP project.

## Preconditions

- Android Studio is installed.
- Flutter and Dart plugins are enabled.
- Flutter SDK is installed.
- `flutter doctor` has been checked.

## Commands

Run from `relink-app/`:

```bash
flutter create --platforms=android relink_app
cd relink_app
flutter pub get
flutter test
flutter run
```

## Dependencies to Consider

- nearby_connections
- hive
- hive_flutter
- path_provider
- geolocator
- permission_handler
- flutter_riverpod or provider
- qr_flutter
- mobile_scanner

## AndroidManifest Permission Candidates

- ACCESS_FINE_LOCATION
- ACCESS_COARSE_LOCATION
- BLUETOOTH
- BLUETOOTH_ADMIN
- BLUETOOTH_SCAN
- BLUETOOTH_ADVERTISE
- BLUETOOTH_CONNECT
- NEARBY_WIFI_DEVICES
- ACCESS_WIFI_STATE
- CHANGE_WIFI_STATE
- INTERNET

## Assets

Create `assets/maps/demo_map.png` and register it in `pubspec.yaml`:

```yaml
flutter:
  assets:
    - assets/maps/demo_map.png
```

## Output Required

- Flutter project created in `relink_app/`
- Android Studio can open the project
- First `flutter test` result
- First `flutter run` result or blocker
