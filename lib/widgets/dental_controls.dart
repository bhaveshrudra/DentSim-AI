import 'package:flutter/material.dart';
import '../services/simulation_service.dart';
import '../theme/dental_theme.dart';

/// Comprehensive telemetry and clinical control panel for 3D Dental Lab.
/// Includes live telemetry cards, handpiece RPM, instrument picker,
/// ergonomic control sliders, action buttons, and practice flag log.
class DentalControls extends StatelessWidget {
  final SimulationService service;
  final VoidCallback onFinish;

  const DentalControls({
    super.key,
    required this.service,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final pressure = service.pressure;
        final depth = service.depth;
        final speed = service.speed;
        final instrument = service.instrument;
        final seconds = service.seconds;
        final running = service.running;
        final completing = service.completing;
        final pressureScore = service.pressureScore;
        final depthScore = service.depthScore;
        final precisionScore = service.precisionScore;
        final mistakeCount = service.mistakeCount;
        final depthMm = service.depthMm;

        // RPM calculation from speed (200,000 - 420,000 RPM range for high-speed turbine)
        final rpm = (200000 + speed * 220000).round();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Live Telemetry Cards
            Row(
              children: [
                Expanded(
                  child: _TelemetryCard(
                    title: 'PRESSURE',
                    value: '${(pressure * 100).round()}%',
                    subvalue: pressureScore >= 70 ? 'Target: 48%' : 'Outside Band',
                    statusColor: pressureScore >= 70 ? cyan : warningOrange,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TelemetryCard(
                    title: 'PREP DEPTH',
                    value: depthMm > 0 ? '${depthMm.toStringAsFixed(1)} mm' : '${(depth * 100).round()}%',
                    subvalue: depthMm >= 1.5 && depthMm <= 2.1
                        ? 'Ideal Pulpal Floor'
                        : (depthMm > 2.1 ? 'Pulp Danger' : 'Target: 1.8mm'),
                    statusColor: (depthMm >= 1.5 && depthMm <= 2.1) || depthScore >= 70
                        ? cyan
                        : (depthMm > 2.1 ? errorRed : warningOrange),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _TelemetryCard(
                    title: 'PRECISION',
                    value: '$precisionScore%',
                    subvalue: precisionScore >= 80 ? 'Optimal' : 'Needs Care',
                    statusColor: precisionScore >= 70 ? blue : warningOrange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Handpiece Speed & RPM Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: blue.withValues(alpha: 0.15)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: navy,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.speed,
                      color: running ? cyan : muted,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'HIGH-SPEED HANDPIECE TURBINE',
                          style: TextStyle(
                            color: muted,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${(rpm / 1000).toStringAsFixed(0)}k RPM  •  ${(speed * 100).round()}% Throttle',
                          style: TextStyle(
                            color: running ? Colors.white : muted,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: running ? cyan.withValues(alpha: 0.15) : panel2,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      running ? 'AIR/WATER ON' : 'IDLE',
                      style: TextStyle(
                        color: running ? cyan : muted,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Instrument Selector
            Container(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: panel,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: blue.withValues(alpha: 0.18)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'INSTRUMENT SELECTION',
                        style: TextStyle(
                          color: muted,
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                        ),
                      ),
                      Text(
                        _instrumentDescription(instrument),
                        style: const TextStyle(
                          color: cyan,
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownButtonFormField<String>(
                    initialValue: instrument,
                    isExpanded: true,
                    dropdownColor: panel2,
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: navy,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: blue.withValues(alpha: 0.3)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: blue.withValues(alpha: 0.3)),
                      ),
                    ),
                    items: SimulationService.availableInstruments
                        .map(
                          (item) => DropdownMenuItem(
                            value: item,
                            child: Row(
                              children: [
                                Icon(
                                  _instrumentIcon(item),
                                  size: 16,
                                  color: item == 'Explorer' ? warningOrange : cyan,
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  item,
                                  style: TextStyle(
                                    color: item == 'Explorer' ? warningOrange : Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                        .toList(),
                    onChanged: completing ? null : service.setInstrument,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),

            // Control Sliders
            _ControlSlider(
              label: 'Tactile Pressure Control',
              value: pressure,
              idealBand: 'Ideal: 40% - 55%',
              color: pressureScore >= 70 ? cyan : warningOrange,
              enabled: !completing,
              onChanged: service.setPressure,
            ),
            const SizedBox(height: 10),
            _ControlSlider(
              label: 'Preparation Depth Target',
              value: depth,
              idealBand: 'Ideal: 1.5mm - 2.0mm',
              color: depthScore >= 70 ? cyan : warningOrange,
              enabled: !completing,
              onChanged: service.setDepth,
            ),
            const SizedBox(height: 10),
            _ControlSlider(
              label: 'Handpiece Speed Control',
              value: speed,
              idealBand: 'Ideal: 50% - 75%',
              color: cyan,
              enabled: !completing,
              onChanged: service.setSpeed,
            ),
            const SizedBox(height: 16),

            // Action Buttons
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: running ? warningOrange : cyan,
                      side: BorderSide(color: running ? warningOrange : cyan, width: 1.5),
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: completing ? null : service.toggle,
                    icon: Icon(running ? Icons.pause_circle_outline : Icons.play_circle_outline),
                    label: Text(
                      running ? 'Pause Simulation' : 'Start Simulation',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 5,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: cyan,
                      foregroundColor: navy,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: completing ? null : onFinish,
                    icon: const Icon(Icons.check_circle, size: 20),
                    label: const Text(
                      'Complete & Evaluate',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Telemetry Footer Status
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: panel.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 15, color: muted),
                      const SizedBox(width: 6),
                      Text(
                        'Elapsed ${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}',
                        style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Icon(
                        mistakeCount > 0 ? Icons.warning_amber : Icons.verified_outlined,
                        size: 15,
                        color: mistakeCount > 0 ? warningOrange : cyan,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Practice flags: $mistakeCount',
                        style: TextStyle(
                          color: mistakeCount > 0 ? warningOrange : muted,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (service.mistakeFlags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: warningOrange.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: warningOrange.withValues(alpha: 0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'RECORDED PRACTICE ALERTS:',
                      style: TextStyle(color: warningOrange, fontSize: 10, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    ...service.mistakeFlags.map(
                      (flag) => Padding(
                        padding: const EdgeInsets.only(bottom: 2),
                        child: Text(
                          '• $flag',
                          style: const TextStyle(color: muted, fontSize: 11),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: 14),
            const Text(
              'Educational simulation model. Interactive 3D drilling, pressure bands, and scores are learning exercises, not clinically validated measurements.',
              style: TextStyle(color: muted, fontSize: 11, height: 1.4),
              textAlign: TextAlign.center,
            ),
          ],
        );
      },
    );
  }

  static String _instrumentDescription(String name) {
    switch (name) {
      case 'Round bur':
        return '#4 Carbide • Initial Entry';
      case 'Fissure bur':
        return '#557 • Wall & Floor Prep';
      case 'Inverted cone':
        return '#33.5 • Retention Undercuts';
      case 'Explorer':
        return 'Tactile Probe (Non-cutting)';
      case 'Diamond bur':
        return 'Abrasive Enamel Plasty';
      default:
        return 'Dental Bur';
    }
  }

  static IconData _instrumentIcon(String name) {
    switch (name) {
      case 'Explorer':
        return Icons.pan_tool_alt;
      case 'Round bur':
        return Icons.circle;
      case 'Fissure bur':
        return Icons.view_headline;
      case 'Inverted cone':
        return Icons.change_history;
      case 'Diamond bur':
        return Icons.diamond_outlined;
      default:
        return Icons.build;
    }
  }
}

class _TelemetryCard extends StatelessWidget {
  final String title;
  final String value;
  final String subvalue;
  final Color statusColor;

  const _TelemetryCard({
    required this.title,
    required this.value,
    required this.subvalue,
    required this.statusColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: statusColor.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: statusColor,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subvalue,
            style: const TextStyle(
              color: muted,
              fontSize: 9,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _ControlSlider extends StatelessWidget {
  final String label;
  final double value;
  final String idealBand;
  final Color color;
  final bool enabled;
  final ValueChanged<double> onChanged;

  const _ControlSlider({
    required this.label,
    required this.value,
    required this.idealBand,
    required this.color,
    required this.enabled,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: panel,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: blue.withValues(alpha: 0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              Row(
                children: [
                  Text(
                    idealBand,
                    style: const TextStyle(color: muted, fontSize: 10),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${(value * 100).round()}%',
                    style: TextStyle(color: color, fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 5,
              activeTrackColor: color,
              inactiveTrackColor: navy,
              thumbColor: color,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
              overlayColor: color.withValues(alpha: 0.2),
            ),
            child: Slider(
              value: value,
              min: 0.05,
              max: 1.0,
              onChanged: enabled ? onChanged : null,
            ),
          ),
        ],
      ),
    );
  }
}
