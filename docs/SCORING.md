# DentSim AI — illustrative scoring rules

This document describes the deterministic scoring currently used by the offline Android prototype. The numbers below are configurable demo values only. They are not derived from clinical research, are not validated assessment thresholds, and must not be used for patient care, clinical competency decisions, or unsupervised procedural training.

## Control scores

Each control score starts at 100 at its configured target and decreases linearly with absolute distance from that target. Scores are clamped to 0–100.

| Control | Demo target | Demo tolerance |
|---|---:|---:|
| Pressure | 0.48 | 0.32 |
| Preparation depth | 0.52 | 0.30 |
| Handpiece speed | 0.62 | 0.38 |

Formula: `max(0, min(100, round(100 - abs(value - target) / tolerance * 100)))`.

## Instrument score

The current mock rubric assigns 100 to `Round bur`, 85 to `Fissure bur`, and 35 to any other selection. This is solely a simplified app demonstration rule and must not be interpreted as clinical instrument-selection guidance.

## Precision and overall score

`precision = round((pressure score + depth score + speed score) / 3)`.

The overall score is a weighted demo score:

- Pressure control: 25%
- Depth control: 25%
- Speed control: 15%
- Instrument selection: 25%
- Practice completion: 10%

Practice completion contributes 100 points when the timer has run for at least 60 seconds, 85 points for a non-zero duration below 60 seconds, and 65 points if the scenario is completed without starting the timer. A penalty of 2.5 points is applied for each unique practice flag, and the final result is rounded and clamped to 0–100.

## Practice flags

A maximum of one flag per category is stored during a session:

- Pressure slider moved below 0.30 or above 0.68.
- Depth slider moved below 0.34 or above 0.70.
- Speed slider moved below 0.35 or above 0.85.
- Explorer selected in this mock exercise.

The flag count records whether a category crossed the demo boundary at least once; it is not a count of every slider movement or a measure of actual clinical mistakes.

## Result interpretation

The result screen uses fixed illustrative feedback rules to generate strengths, improvement areas, and a next-practice suggestion. The Mentor is an offline keyword-based response helper, not a generative AI model. All such feedback should be described in the hackathon demo as prototype logic.
