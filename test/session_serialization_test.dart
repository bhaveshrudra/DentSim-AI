import 'package:flutter_test/flutter_test.dart';
import 'package:dentsim_ai/main.dart';

void main() {
  test('session can be serialized and restored with its evaluation details', () {
    const original = Session(
      score: 86,
      title: 'Class I Cavity Preparation',
      date: '28 Nov, 12:30',
      precisionScore: 90,
      pressureScore: 92,
      depthScore: 88,
      instrumentScore: 100,
      speedScore: 90,
      seconds: 125,
      mistakes: 1,
      strengths: ['Pressure indicator stayed near the exercise target.'],
      improvements: ['Make smaller depth adjustments.'],
      nextPractice: 'Next focus: depth control.',
    );

    final restored = Session.fromJson(original.toJson());

    expect(restored.score, original.score);
    expect(restored.title, original.title);
    expect(restored.precisionScore, original.precisionScore);
    expect(restored.pressureScore, original.pressureScore);
    expect(restored.depthScore, original.depthScore);
    expect(restored.instrumentScore, original.instrumentScore);
    expect(restored.speedScore, original.speedScore);
    expect(restored.seconds, original.seconds);
    expect(restored.mistakes, original.mistakes);
    expect(restored.strengths, original.strengths);
    expect(restored.improvements, original.improvements);
    expect(restored.nextPractice, original.nextPractice);
  });
}
