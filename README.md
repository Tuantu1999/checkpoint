# Checkpoint (Frontend)

**Checkpoint** — *Track Your Time. Own Your Value.*

Android-first Flutter application for personal attendance and salary tracking.

## Stack
- Flutter / Dart (Material 3)
- Riverpod (state management)
- GoRouter (navigation)
- Dio (HTTP client, ready for API integration)
- Geolocator (tap-only GPS capture)
- flutter_local_notifications (Out-session warnings)
- flutter_secure_storage / shared_preferences (local persistence)
- fl_chart (insights charts)

## Project structure
Feature-first Clean Architecture:

```text
lib/
  app/            # app bootstrap, router, theme, providers (DI)
  core/           # constants, errors, services, utils, shared widgets
  features/
    authentication/
    dashboard/
    attendance/
    calendar/
    location/
    leave/
    salary/
    salary_simulator/
    insights/
    monthly_lock/
    settings/
```

Each feature follows `data/`, `domain/`, `presentation/`.

## Key frontend behaviors
- **Attendance state machine**: `NOT_CHECKED_IN -> WORKING -> OUT -> WORKING -> CHECKED_OUT` with validation (no double check-in, no OUT while OUT, no check-out while OUT open, no actions after check-out).
- **GPS tap-capture only**: location is requested only when the user taps Check-in / Out / In / Check-out. No continuous or background tracking. No background location permission.
- **GPS statuses**: VERIFIED, OUTSIDE_GEOFENCE, LOW_ACCURACY, PERMISSION_DENIED, GPS_DISABLED, TIMEOUT, MANUAL_OVERRIDE, UNVERIFIED.
- **Mock mode**: enabled by default for demo stability. Simulated GPS scenarios are selectable in Settings. Mock data is persisted locally and can be reset.
- **Out warnings**: local notifications scheduled at 20/30 minutes after Out (Android notification permission required on Android 13+). Notifications are cancelled on In/Check-out and reconciled on app resume.
- **Salary simulator**: isolated what-if calculations; never mutates real attendance/salary records.

## Run
1. Install Flutter (stable) and Android SDK.
2. From `checkpoint-FE/`:

```bash
flutter pub get
flutter run
```

To generate code (if you add freezed/json_serializable generated models later):
```bash
dart run build_runner build --delete-conflicting-outputs
```

## Demo account
- Email: `demo@checkpoint.app`
- Password: `Checkpoint@123`

(Also shown in the login screen via "Use demo account".)

## Tests
```bash
flutter test
```

Included tests cover attendance state machine transitions, salary simulation calculations, and leave/GPS status rules.

## API integration readiness
- Repository interfaces are defined per feature; mock implementations are used by default.
- `lib/core/network/` is reserved for Dio client/interceptors.
- See `docs/api-contract-provisional.md` for the proposed Spring Boot REST contract (provisional).

## Notes / platform limitations
- Android notification delivery depends on OS/OEM background policies; warnings are scheduled at event time for best-effort delivery.
- Real GPS requires device location services and runtime permission; the app handles denied/disabled/timeout/low-accuracy states.
- This phase implements frontend + mock data only (no Spring Boot backend).
