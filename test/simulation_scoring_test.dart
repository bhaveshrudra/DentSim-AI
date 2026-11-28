import 'package:flutter_test/flutter_test.dart';
import 'package:dentsim_ai/scoring.dart';

void main() {
  group('SimulationScoring', () {
    test('control score is 100 at the configured target', () {
      expect(
        SimulationScoring.controlScore(value: .48, target: .48, tolerance: .32),
        100,
      );
    });

    test('control score is bounded between zero and 100', () {
      final score = SimulationScoring.controlScore(
        value: 1.0,
        target: .48,
        tolerance: .32,
      );
      expect(score, inInclusiveRange(0, 100));
    });

    test('illustrative instrument rubric is deterministic', () {
      expect(SimulationScoring.instrumentScore('Round bur'), 100);
      expect(SimulationScoring.instrumentScore('Fissure bur'), 85);
      expect(SimulationScoring.instrumentScore('Explorer'), 35);
    });

    test('more recorded practice flags reduce the overall score', () {
      final base = SimulationScoring.overallScore(
        pressure: 80,
        depth: 80,
        speed: 80,
        instrument: 100,
        practiceCompletion: 100,
        mistakes: 0,
      );
      final withFlags = SimulationScoring.overallScore(
        pressure: 80,
        depth: 80,
        speed: 80,
        instrument: 100,
        practiceCompletion: 100,
        mistakes: 2,
      );
      expect(withFlags, lessThan(base));
    });

    test('overall score is clamped to the expected range', () {
      final score = SimulationScoring.overallScore(
        pressure: 100,
        depth: 100,
        speed: 100,
        instrument: 100,
        practiceCompletion: 100,
        mistakes: 100,
      );
      expect(score, inInclusiveRange(0, 100));
    });
  });
}
