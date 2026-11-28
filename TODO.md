# DentSim AI MVP status

## Implemented in the updated source

- [x] Premium dark navy, blue, cyan, and teal Material 3 interface.
- [x] Local demo sign-in and learner profile creation, with a displayed student name and email.
- [x] Dashboard metrics calculated from the learner's saved sessions.
- [x] Class I Cavity Preparation fictional scenario brief.
- [x] Interactive simulated pressure, depth, speed, and instrument controls.
- [x] Live control scores and precision indicator.
- [x] Unique practice flags when configured demo bands are crossed.
- [x] Pause, start, reset, and complete actions with timer cancellation handled on reset and completion.
- [x] Deterministic scoring extracted into `lib/scoring.dart`.
- [x] Dedicated result screen with score breakdown, strengths, improvement areas, duration, practice flags, and next-practice suggestion.
- [x] Session history stored locally in SharedPreferences as JSON.
- [x] Progress dashboard and score-trend chart driven by locally saved sessions.
- [x] Offline Mentor responses for pressure, depth, speed, instrument selection, scores, mistakes, and next practice.
- [x] Profile settings and About dialog have working interactions.
- [x] Android app label set to `DentSim AI` and INTERNET permission declared for future API connectivity.
- [x] Scoring limitations and proposed backend contract documented.
- [x] Unit tests added for deterministic scoring functions.

## Remaining before the DATANYX demo

- [ ] Run `flutter pub get`, `flutter analyze`, and `flutter test` with the Flutter SDK.
- [ ] Build a fresh release APK and install it on a physical Android phone.
- [ ] Verify persistence by completing a session, force-closing the app, and reopening it.
- [ ] Verify reset, pause/resume, completion, and result navigation on-device.
- [ ] Replace the current default Flutter launcher icon with approved DentSim AI branding.
- [ ] Configure a production upload/release signing key if distributing beyond a local hackathon demo.
- [ ] Confirm the website team's actual backend URL, authentication scheme, payloads, and response schema.
- [ ] Implement and test the REST service classes only after the shared API contract is agreed.
- [ ] Run a physical-device accessibility and small-screen layout review.

## Known prototype limitations

- Authentication is local mock authentication, not secure account authentication.
- AI Mentor is offline keyword-based logic, not an LLM or backend-connected AI service.
- No live website backend is connected yet.
- The simulation does not access phone sensors or measure real clinical pressure/depth.
- Scores and feedback rules are illustrative and not clinically validated.
