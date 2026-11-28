/// Deterministic, illustrative scoring rules for the offline DentSim prototype.
/// These values are product-demo rules only, not clinically validated thresholds.
class SimulationScoring {
  const SimulationScoring._();

  static int controlScore({
    required double value,
    required double target,
    required double tolerance,
  }) {
    if (tolerance <= 0) return 0;
    final score = 100 - ((value - target).abs() / tolerance) * 100;
    return score.round().clamp(0, 100).toInt();
  }

  static int instrumentScore(String instrument) => switch (instrument) {
        'Round bur' => 100,
        'Fissure bur' => 85,
        _ => 35,
      };

  static int precisionScore({
    required int pressure,
    required int depth,
    required int speed,
  }) => ((pressure + depth + speed) / 3).round().clamp(0, 100).toInt();

  static int overallScore({
    required int pressure,
    required int depth,
    required int speed,
    required int instrument,
    required int practiceCompletion,
    required int mistakes,
  }) {
    final raw = pressure * .25 +
        depth * .25 +
        speed * .15 +
        instrument * .25 +
        practiceCompletion * .10;
    return (raw - mistakes * 2.5).round().clamp(0, 100).toInt();
  }
}
