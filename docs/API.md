# DentSim AI API Integration

The Android manifest now declares `android.permission.INTERNET` for future connectivity. The current app remains offline and does not call these endpoints yet. Once the client service layer is implemented, provide the API base URL through a build-time configuration value or secure runtime configuration, never from a hard-coded secret. Example:

```bash
flutter build apk --dart-define=API_BASE_URL=https://api.example.com
```

Only public configuration such as the base URL belongs in the APK. AI provider keys remain on the backend.

## Suggested endpoints

| Capability | Method | Endpoint | Purpose |
|---|---:|---|---|
| Authentication | POST | `/v1/auth/login` | Exchange email/password for a short-lived session token |
| Registration | POST | `/v1/auth/register` | Create a student account |
| Profile | GET | `/v1/students/me` | Load student profile and aggregate metrics |
| Scenarios | GET | `/v1/scenarios` | Load available scenarios |
| Telemetry | POST | `/v1/simulations` | Store completed simulation telemetry |
| Reports | GET | `/v1/simulations/{id}/report` | Retrieve server-generated evaluation |
| Mentor | POST | `/v1/mentor/messages` | Send question plus simulation context |

## Telemetry payload

```json
{
  "scenarioId": "class-i-cavity-preparation",
  "instrument": "round-bur",
  "pressure": 0.42,
  "depth": 0.48,
  "speed": 0.62,
  "precisionScore": 90,
  "pressureScore": 92,
  "depthScore": 88,
  "instrumentScore": 100,
  "speedScore": 90,
  "mistakes": 0,
  "durationSeconds": 186
}
```

Values are simulation telemetry and should be validated server-side. The current client stores completed results locally in SharedPreferences; it does not queue or retry network requests yet. Confirm the payload and response contract with the website team before implementing the REST service layer. Scores are illustrative demo data, not clinical measurements.

## Mentor safety

The backend should identify the assistant as an educational assistant, avoid patient-specific diagnosis, and include a supervision disclaimer in responses. The Android app should show a safe fallback response whenever the backend is unavailable.

## Client service boundaries

When connecting the real backend, introduce separate Dart classes for `AuthService`, `ProfileService`, `ScenarioService`, `TelemetryService`, `ReportService`, and `MentorService`. Keep widgets unaware of HTTP details; inject a service implementation for live or mock mode.
