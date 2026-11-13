# Payment Buzzer

Flutter payment tracking app with SMS tracking and spoken notification services.

## Project setup

Use a Flutter SDK compatible with the Dart constraint in `pubspec.yaml`.

```sh
flutter pub get
flutter run
```

## App behavior

At startup, the app configures portrait orientation, initializes the SMS tracker and voice services, and restores the saved theme preference. The interface uses light and dark themes.

## Build

Use the standard Flutter build command for your target platform, for example:

```sh
flutter build apk
```

Review platform permissions and service configuration before installing on a device. SMS access and background behavior depend on platform permissions and Android configuration.
