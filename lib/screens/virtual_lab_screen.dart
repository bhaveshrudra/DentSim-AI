import 'package:flutter/material.dart';
import '../models/session.dart';
import '../services/simulation_service.dart';
import '../theme/dental_theme.dart';
import '../widgets/dental_controls.dart';
import '../widgets/dental_model_3d.dart';

/// Interactive 3D Virtual Dental Lab Screen.
/// Combines the Three.js WebGL dental operatory viewport with real-time
/// telemetry, handpiece controls, dynamic cavity preparation, and educational scoring.
class VirtualLabScreen extends StatefulWidget {
  final Future<void> Function(Session) onComplete;

  const VirtualLabScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<VirtualLabScreen> createState() => _VirtualLabScreenState();
}

class _VirtualLabScreenState extends State<VirtualLabScreen> {
  late final SimulationService _service;

  @override
  void initState() {
    super.initState();
    _service = SimulationService();
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  Future<void> _handleFinish() async {
    final session = _service.buildSession();
    await widget.onComplete(session);
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: panel,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Row(
          children: [
            Icon(Icons.view_in_ar, color: cyan, size: 24),
            SizedBox(width: 10),
            Text('3D Dental Simulation Guide', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          ],
        ),
        content: const Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'How to interact with the 3D Operatory:',
              style: TextStyle(color: cyan, fontWeight: FontWeight.w700, fontSize: 13),
            ),
            SizedBox(height: 8),
            Text(
              '• DRILL MODE (🎯): Touch & drag across the occlusal fissures to guide the handpiece and progressively carve the cavity.\n'
              '• ORBIT MODE (🔄): One-finger drag rotates and orbits the molar from all angles.\n'
              '• Pinch-to-zoom: Zoom in close to inspect the floor and cavity margins.\n'
              '• Target Margin: Follow the cyan dashed Class I guide along the central developmental groove.\n'
              '• Ideal Floor Depth: Target 1.8mm pulpal floor. Exceeding 2.2mm triggers pulp danger warning.\n'
              '• Multiple Burs: Switch between Round, Straight Fissure, Inverted cone, Diamond bur, and non-cutting Explorer probe.\n\n'
              '3D Tooth Model: "Mandibular First Molar" by University of Dundee, School of Dentistry (CC BY 4.0).',
              style: TextStyle(color: Colors.white70, fontSize: 12, height: 1.5),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it', style: TextStyle(color: cyan, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        elevation: 0,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.view_in_ar_outlined, color: cyan, size: 20),
            SizedBox(width: 8),
            Text('Virtual dental lab', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            tooltip: '3D Guide & Tips',
            onPressed: _showInfoDialog,
            icon: const Icon(Icons.help_outline, color: muted),
          ),
          IconButton(
            tooltip: 'Reset simulation',
            onPressed: _service.completing ? null : _service.reset,
            icon: const Icon(Icons.restart_alt, color: cyan),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          // Scenario Clinical Context Banner
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: panel,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: blue.withValues(alpha: 0.18)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: navy,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.medical_services_outlined, color: cyan, size: 16),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'TOOTH 36 • MANDIBULAR FIRST MOLAR',
                        style: TextStyle(
                          color: cyan,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 1),
                      Text(
                        'Class I Occlusal Cavity Preparation (Pit & Fissure Caries)',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // 3D Tooth Viewport (Three.js WebGL operatory)
          DentalModel3D(
            service: _service,
            height: 330,
          ),
          const SizedBox(height: 14),

          // Dental Telemetry & Clinical Controls
          DentalControls(
            service: _service,
            onFinish: _handleFinish,
          ),
        ],
      ),
    );
  }
}
