# Kaboom app (Flutter)

The Kaboom app for Android, iOS and the web. It talks to the Spring Boot backend in
`../backend`; the website version is served by that same backend (see the root
[README](../README.md) and the `Dockerfile`).

## Run it

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=http://localhost:8080/api/v1
```

On a phone, use your computer's IP address instead of `localhost`. To use the live server:
`--dart-define=API_BASE_URL=https://kaboom-implementation-production.up.railway.app/api/v1`.

Build the Android app:

```bash
flutter build apk --dart-define=API_BASE_URL=https://kaboom-implementation-production.up.railway.app/api/v1
```

## Folder layout

```text
lib/
├── core/        config (API_BASE_URL), network, router, secure storage, theme, translations (l10n/ar.dart), notifications
├── shared/      widgets and controllers used everywhere (Sparky's face, the robot or phone camera choice)
└── features/
    ├── splash/       start screen
    ├── auth/         log in, sign up
    ├── home/         Sparky, the 10 to 60 minute dial, Start Session
    ├── focus_mode/   choose the robot or the phone camera
    ├── session/      the running session (timer ring, live state) and the summary
    ├── camera/       phone camera face detection (ML Kit on Android and iOS, MediaPipe on the web)
    ├── robot/        Connect Robot: pair with the 6-digit code on Sparky's screen
    ├── shop/         buy and equip designs for Sparky
    ├── history/      focused time by day, week and month
    ├── account/      profile, password, language, robot
    └── admin/        admin dashboard: overview and products
```

State management is GetX: each feature has a controller, and screens rebuild with `Obx`.
English is the source text; Arabic translations are in `lib/core/l10n/ar.dart`.

## Tests

```bash
flutter test
```
