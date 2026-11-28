import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dentsim_ai/services/simulation_service.dart';
import 'package:dentsim_ai/widgets/dental_controls.dart';

void main() {
  group('DentalControls Widget Tests', () {
    late SimulationService service;

    setUp(() {
      service = SimulationService();
    });

    tearDown(() {
      service.dispose();
    });

    testWidgets('renders telemetry, instrument dropdown, sliders, and buttons', (tester) async {
      bool finishCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DentalControls(
                service: service,
                onFinish: () => finishCalled = true,
              ),
            ),
          ),
        ),
      );

      // Verify Telemetry cards
      expect(find.text('PRESSURE'), findsOneWidget);
      expect(find.text('PREP DEPTH'), findsOneWidget);
      expect(find.text('PRECISION'), findsOneWidget);

      // Verify Instrument dropdown
      expect(find.text('INSTRUMENT SELECTION'), findsOneWidget);
      expect(find.text('Round bur'), findsWidgets);

      // Verify Sliders
      expect(find.text('Tactile Pressure Control'), findsOneWidget);
      expect(find.text('Preparation Depth Target'), findsOneWidget);
      expect(find.text('Handpiece Speed Control'), findsOneWidget);

      // Verify Action buttons
      expect(find.text('Start Simulation'), findsOneWidget);
      expect(find.text('Complete & Evaluate'), findsOneWidget);

      // Tap Complete button
      await tester.tap(find.text('Complete & Evaluate'));
      await tester.pump();

      expect(finishCalled, isTrue);
    });

    testWidgets('toggling simulation updates Start/Pause button label', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: DentalControls(
                service: service,
                onFinish: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Start Simulation'), findsOneWidget);

      // Start simulation
      service.start();
      await tester.pump();

      expect(find.text('Pause Simulation'), findsOneWidget);

      // Pause simulation
      service.pause();
      await tester.pump();

      expect(find.text('Start Simulation'), findsOneWidget);
    });
  });
}
