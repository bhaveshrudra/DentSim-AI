# DentSim AI

DentSim AI is a Flutter/Material 3 educational prototype for DATANYX Problem Statement 1601: a scenario-based clinical decision and pressure-training platform concept for dental students.

## Current MVP flow

1. Sign in or create a local demo learner profile. Authentication is mocked and does not create a real account.
2. Review the dashboard, which calculates session totals and averages from saved local results.
3. Open the fictional Class I Cavity Preparation scenario.
4. Adjust the instrument, pressure, depth, and speed controls in the virtual dental lab.
5. Start, pause, reset, or complete the simulation. Live indicators update as sliders change.
6. Review the result screen with overall score, precision, pressure, depth, instrument, speed, elapsed time, practice flags, strengths, improvement areas, and a next-practice suggestion.
7. View the session history and score trend. Results are saved locally using SharedPreferences and remain after app restarts.
8. Ask the offline Mentor about the scoring rubric and the latest completed session.

## Run locally

Prerequisites: Flutter 3.x and Dart 3.x.

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

## Build Android APK

```bash
flutter build apk --release
```

The output is `build/app/outputs/flutter-apk/app-release.apk`.

> The current project environment used for this source update does not have the Flutter SDK installed, so the updated APK has not been rebuilt or runtime-tested here. Build and test it with the Flutter SDK before presenting this source update as a new APK.

## Backend readiness

The app currently operates offline. `docs/API.md` describes the proposed REST contract and service boundaries. The Android manifest includes internet permission, but the app does not yet call your teammates' backend. Confirm the actual API contract and base URL with the website team before implementing the live services. AI provider keys must remain on the backend.

Pass a public API base URL at build time when the client service layer is implemented:

```bash
flutter build apk --release --dart-define=API_BASE_URL=https://your-api.example.com
```

## Scoring and safety

See [`docs/SCORING.md`](docs/SCORING.md) for the exact configurable scoring rules used by this prototype. Scores, control bands, and practice flags are illustrative software rules, not clinically validated thresholds. They must not be used to make decisions about real patients. Phone sensors do not measure clinical pressure. The simulation is not a replacement for qualified clinical supervision or hands-on training with approved faculty guidance.

## 3D Model Attribution & Licence

- **Mandibular First Molar** (`assets/models/mandibular_first_molar.glb`)
- **Creator**: University of Dundee, School of Dentistry (<https://sketchfab.com/DundeeDental>)
- **Source**: <https://sketchfab.com/3d-models/mandibular-first-molar-e1c919d6603846eca873154eeededdd6>
- **Licence**: CC BY 4.0 (<http://creativecommons.org/licenses/by/4.0/>)

## Project files

- `lib/main.dart` — screens, navigation, simulation, local history, and offline Mentor.
- `lib/scoring.dart` — deterministic illustrative scoring functions.
- `lib/services/api_config.dart` — public API base-URL configuration via `--dart-define`.
- `test/simulation_scoring_test.dart` — scoring unit tests.
- `pubspec.yaml` — Flutter dependencies.
- `docs/API.md` — backend integration proposal.
- `docs/SCORING.md` — scoring rules and limitations.
- `TODO.md` — implementation status.
- `docs/INSTRUMENT_GUIDE.md` — brief instrument vocabulary used by the offline Mentor, with introductory references.
