import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models/session.dart';
import '../scoring.dart';

/// Clinical simulation service managing 3D simulation state, telemetry,
/// timer, real-time rubric evaluation and two-way JavaScript bridge.
class SimulationService extends ChangeNotifier {
  double pressure = 0.42;
  double depth = 0.48;
  double speed = 0.62;
  String instrument = 'Round bur';
  int seconds = 0;
  bool running = false;
  bool completing = false;
  final Set<String> mistakeFlags = {};

  // 3D Telemetry values
  double depthMm = 0.0;
  double cavityProgress = 0.0;
  bool isDrilling = false;
  String cameraView = 'perspective';
  bool handpieceVisible = true;
  String touchMode = 'drill';

  Timer? _timer;
  WebViewController? _webViewController;

  // Available bur instruments
  static const List<String> availableInstruments = [
    'Round bur',
    'Fissure bur',
    'Inverted cone',
    'Explorer',
    'Diamond bur',
  ];

  int get pressureScore =>
      SimulationScoring.controlScore(value: pressure, target: 0.48, tolerance: 0.32);

  int get depthScore =>
      SimulationScoring.controlScore(value: depth, target: 0.52, tolerance: 0.30);

  int get speedScore =>
      SimulationScoring.controlScore(value: speed, target: 0.62, tolerance: 0.38);

  int get instrumentScore => SimulationScoring.instrumentScore(instrument);

  int get precisionScore => SimulationScoring.precisionScore(
        pressure: pressureScore,
        depth: depthScore,
        speed: speedScore,
      );

  int get mistakeCount => mistakeFlags.length;

  void attachWebViewController(WebViewController controller) {
    _webViewController = controller;
  }

  void onWebMessageReceived(String jsonString) {
    try {
      final data = jsonDecode(jsonString) as Map<String, dynamic>;
      final type = data['type'] as String?;

      if (type == 'telemetry') {
        final newDepthMm = (data['depthMm'] as num?)?.toDouble();
        final newProgress = (data['cavityProgress'] as num?)?.toDouble();
        final drilling = data['isDrilling'] as bool? ?? false;

        if (newDepthMm != null) depthMm = newDepthMm;
        if (newProgress != null) cavityProgress = newProgress;
        isDrilling = drilling;
        notifyListeners();
      } else if (type == 'mistake') {
        final reason = data['reason'] as String? ?? 'Practice band warning';
        mistakeFlags.add(reason);
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error parsing 3D webview message: $e');
    }
  }

  void _recordOutOfBand(String key, double value, double minimum, double maximum) {
    if (value < minimum || value > maximum) {
      mistakeFlags.add(key);
    }
  }

  void setPressure(double value) {
    pressure = value;
    _recordOutOfBand('Pressure moved outside the practice band', value, 0.30, 0.68);
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.setPressure($value);',
    );
    notifyListeners();
  }

  void setDepth(double value) {
    depth = value;
    _recordOutOfBand('Depth moved outside the practice band', value, 0.34, 0.70);
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.setDepth($value);',
    );
    notifyListeners();
  }

  void setSpeed(double value) {
    speed = value;
    _recordOutOfBand('Speed moved outside the practice band', value, 0.35, 0.85);
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.setSpeed($value);',
    );
    notifyListeners();
  }

  void setInstrument(String? value) {
    if (value == null) return;
    instrument = value;
    if (value == 'Explorer') {
      mistakeFlags.add('Non-cutting instrument selected in this mock exercise');
    }
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.setInstrument("$value");',
    );
    notifyListeners();
  }

  void setCameraView(String view) {
    cameraView = view;
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.setCameraPreset("$view");',
    );
    notifyListeners();
  }

  void toggleHandpiece() {
    handpieceVisible = !handpieceVisible;
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.toggleHandpiece();',
    );
    notifyListeners();
  }

  void toggleMode() {
    touchMode = touchMode == 'drill' ? 'orbit' : 'drill';
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.toggleMode();',
    );
    notifyListeners();
  }

  void toggle() {
    if (completing) return;
    if (running) {
      pause();
    } else {
      start();
    }
  }

  void start() {
    if (completing) return;
    running = true;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (running) {
        seconds++;
        notifyListeners();
      }
    });
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.start();',
    );
    notifyListeners();
  }

  void pause() {
    running = false;
    _timer?.cancel();
    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.pause();',
    );
    notifyListeners();
  }

  void reset() {
    _timer?.cancel();
    running = false;
    completing = false;
    pressure = 0.42;
    depth = 0.48;
    speed = 0.62;
    instrument = 'Round bur';
    seconds = 0;
    depthMm = 0.0;
    cavityProgress = 0.0;
    isDrilling = false;
    mistakeFlags.clear();

    _webViewController?.runJavaScript(
      'if (window.DentSimEngine) window.DentSimEngine.reset();',
    );
    notifyListeners();
  }

  String _dateLabel() {
    final now = DateTime.now();
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final hour = now.hour.toString().padLeft(2, '0');
    final minute = now.minute.toString().padLeft(2, '0');
    return '${now.day} ${months[now.month - 1]}, $hour:$minute';
  }

  Session buildSession() {
    _timer?.cancel();
    completing = true;
    running = false;

    final practiceCompletion = seconds >= 60 ? 100 : (seconds > 0 ? 85 : 65);
    final overall = SimulationScoring.overallScore(
      pressure: pressureScore,
      depth: depthScore,
      speed: speedScore,
      instrument: instrumentScore,
      practiceCompletion: practiceCompletion,
      mistakes: mistakeCount,
    );

    final strengths = <String>[];
    final improvements = <String>[];

    if (pressureScore >= 80) {
      strengths.add('Tactile pressure control remained stable near ideal tolerance.');
    } else {
      improvements.add('Maintain steady, light pressure to prevent enamel cracking or overheating.');
    }

    if (depthScore >= 80) {
      strengths.add('Preparation depth controlled within optimal Class I conservative pulpal floor.');
    } else {
      improvements.add('Use incremental depth checks to prevent pulpal floor encroachment.');
    }

    if (instrumentScore >= 80) {
      strengths.add('Instrument selection matched the Class I cavity access rubric.');
    } else {
      improvements.add('Review clinical bur indications for initial access vs cavity refinement.');
    }

    if (speedScore >= 80) {
      strengths.add('Simulated high-speed handpiece RPM was maintained within recommended operating range.');
    } else {
      improvements.add('Keep handpiece RPM steady to avoid bur stalling or excessive thermal rise.');
    }

    if (depthMm >= 1.5 && depthMm <= 2.1) {
      strengths.add('Cavity floor reached ideal target depth of ${depthMm.toStringAsFixed(1)} mm.');
    } else if (depthMm > 2.1) {
      improvements.add('Pulpal floor exceeded safe depth at ${depthMm.toStringAsFixed(1)} mm — caution near pulp.');
    }

    if (mistakeCount > 0) {
      improvements.add('$mistakeCount practice flags recorded (margin extensions or out-of-band parameters).');
    }

    if (strengths.isEmpty) {
      strengths.add('Completed 3D procedural simulation and established an initial performance baseline.');
    }
    if (improvements.isEmpty) {
      improvements.add('Practice repeating the drill with consistent precision across multiple sessions.');
    }

    final lowest = [
      ('Pressure control', pressureScore),
      ('Depth control', depthScore),
      ('Speed control', speedScore),
      ('Instrument selection', instrumentScore),
    ]..sort((a, b) => a.$2.compareTo(b.$2));

    return Session(
      score: overall,
      title: 'Class I Cavity Preparation',
      date: _dateLabel(),
      precisionScore: precisionScore,
      pressureScore: pressureScore,
      depthScore: depthScore,
      instrumentScore: instrumentScore,
      speedScore: speedScore,
      seconds: seconds,
      mistakes: mistakeCount,
      strengths: strengths,
      improvements: improvements,
      nextPractice:
          'Next focus: ${lowest.first.$1}. Repeat this 3D practice scenario to refine your muscle memory.',
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
