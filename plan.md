# DentSim AI MVP Plan

## Product approach
DentSim AI is a phone-first educational simulator for dental students. The MVP prioritizes a complete offline path: mock authentication → dashboard → scenario brief → interactive virtual dental lab → illustrative score → progress history, with an educational AI Mentor mock mode and clear clinical-safety disclaimers.

## Design
Three possible movements: **Clinical command center** (0.04), **Calm med-tech instrument panel** (0.07), **Academic laboratory notebook** (0.03). Chosen: **Calm med-tech instrument panel**.

- **Design movement:** premium dark healthcare technology with a calm, instrument-like control language.
- **Core principles:** focused hierarchy, glanceable telemetry, high-contrast accessible controls, safe educational framing.
- **Color philosophy:** navy grounds the experience like a clinical lab; cyan signals safe active states; blue provides trust and depth; orange is reserved for caution.
- **Layout paradigm:** vertically staged workflows with a persistent bottom navigation and large task cards rather than dense grids.
- **Signature elements:** cyan instrument ring, rounded telemetry cards, and a tooth visualization with live cavity state.
- **Interaction philosophy:** every control visibly changes the simulation state; primary actions are singular and obvious.
- **Animation:** use Material transitions and small state changes; avoid distracting clinical imagery.
- **Typography:** Plus Jakarta Sans with bold display labels and compact uppercase telemetry labels.
- **Brand essence:** confident practice for dental students before supervised clinical work. Personality: precise, encouraging, responsible.
- **Brand voice:** concise and coaching. Examples: “Your next confident decision starts here.” and “Practise one variable at a time.”
- **Wordmark/logo:** a cyan rounded biotech mark paired with the DentSim AI wordmark.
- **Signature brand color:** DentSim Cyan `#52E0D0`.

## Architecture
- `lib/main.dart`: current self-contained MVP UI and state flow.
- `services/`: reserved boundary for REST-ready auth, scenario, telemetry, report, and mentor services when the backend contract is available.
- `docs/API.md`: API contract and configuration guidance.
- `shared_preferences`: local persistence dependency for the offline-first implementation path.
- `fl_chart`: progress visualization.

## Scoring model
Scores are illustrative, configurable, and educational only. The current prototype combines precision (40%), pressure control (20%), depth control (20%), and instrument selection (20%). It does not claim clinical validity or use phone sensors.
