import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:dentsim_ai/services/simulation_service.dart';

void main() {
  group('SimulationService', () {
    late SimulationService service;

    setUp(() {
      service = SimulationService();
    });

    tearDown(() {
      service.dispose();
    });

    test('initial state matches baseline clinical setup', () {
      expect(service.pressure, closeTo(0.42, 0.001));
      expect(service.depth, closeTo(0.48, 0.001));
      expect(service.speed, closeTo(0.62, 0.001));
      expect(service.instrument, 'Round bur');
      expect(service.running, isFalse);
      expect(service.seconds, 0);
      expect(service.mistakeCount, 0);
      expect(service.depthMm, 0.0);
    });

    test('setting controls recalculates scores and flags out-of-band mistakes', () {
      service.setPressure(0.48); // Near ideal target
      expect(service.pressureScore, greaterThanOrEqualTo(90));

      // Out of safe band test (> 0.68)
      service.setPressure(0.85);
      expect(service.mistakeFlags, contains('Pressure moved outside the practice band'));
      expect(service.mistakeCount, greaterThanOrEqualTo(1));
    });

    test('instrument selection handles cutting burs and explorer flag', () {
      service.setInstrument('Fissure bur');
      expect(service.instrument, 'Fissure bur');
      expect(service.instrumentScore, 85);

      service.setInstrument('Explorer');
      expect(service.instrumentScore, 35);
      expect(service.mistakeFlags, contains('Non-cutting instrument selected in this mock exercise'));
    });

    test('3D Web message bridge parses telemetry correctly', () {
      final telemetryMsg = jsonEncode({
        'type': 'telemetry',
        'depthMm': 1.85,
        'cavityProgress': 0.72,
        'isDrilling': true,
      });

      service.onWebMessageReceived(telemetryMsg);

      expect(service.depthMm, 1.85);
      expect(service.cavityProgress, 0.72);
      expect(service.isDrilling, isTrue);
    });

    test('3D Web message bridge records boundary violation mistakes', () {
      final mistakeMsg = jsonEncode({
        'type': 'mistake',
        'reason': 'Margin violation: cut outside Class I conservative boundary',
      });

      service.onWebMessageReceived(mistakeMsg);

      expect(service.mistakeCount, 1);
      expect(service.mistakeFlags, contains('Margin violation: cut outside Class I conservative boundary'));
    });

    test('buildSession generates comprehensive evaluation with rubric feedback', () {
      service.setPressure(0.48);
      service.setDepth(0.52);
      service.setSpeed(0.62);
      service.setInstrument('Round bur');

      final session = service.buildSession();

      expect(session.title, 'Class I Cavity Preparation');
      expect(session.score, inInclusiveRange(0, 100));
      expect(session.precisionScore, greaterThanOrEqualTo(80));
      expect(session.strengths, isNotEmpty);
      expect(session.improvements, isNotEmpty);
      expect(session.nextPractice, isNotEmpty);
    });

    test('reset restores initial state and clears mistakes', () {
      service.setPressure(0.9);
      service.setInstrument('Explorer');
      service.onWebMessageReceived(jsonEncode({
        'type': 'telemetry',
        'depthMm': 2.3,
        'cavityProgress': 1.0,
      }));

      expect(service.mistakeCount, greaterThan(0));

      service.reset();

      expect(service.pressure, closeTo(0.42, 0.001));
      expect(service.instrument, 'Round bur');
      expect(service.mistakeCount, 0);
      expect(service.depthMm, 0.0);
      expect(service.cavityProgress, 0.0);
    });
  });
}
