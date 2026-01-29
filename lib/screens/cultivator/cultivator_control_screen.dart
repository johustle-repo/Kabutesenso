import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../widgets/cultivator_drawer.dart';

enum EnvStatus { normal, warning, critical }

class CultivatorControlScreen extends StatefulWidget {
  const CultivatorControlScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<CultivatorControlScreen> createState() =>
      _CultivatorControlScreenState();
}

class _CultivatorControlScreenState extends State<CultivatorControlScreen> {
  final DatabaseReference _root = FirebaseDatabase.instance.ref();

  Future<void> _updateManual(bool value) async {
    await _root.child('control_mode/manual').set(value);
  }

  Future<void> _updateControl(String key, bool value, bool manual) async {
    if (!manual) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Switch to manual mode to control devices.'),
          ),
        );
      }
      return;
    }
    await _root.child('controls/$key').set(value);
  }

  double _num(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  // ---------- Thresholds (same logic as dashboard) ----------

  EnvStatus _tempStatus(double t) {
    // Normal: 20–28, Warning: 18–19.9 / 28.1–30, Critical: <18 or >30
    if (t < 18 || t > 30) return EnvStatus.critical;
    if ((t >= 18 && t < 20) || (t > 28 && t <= 30)) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _humidityStatus(double h) {
    // Normal: 80–95, Warning: 70–79 / 96–99, Critical: <70 or >=100
    if (h < 70 || h >= 100) return EnvStatus.critical;
    if ((h >= 70 && h < 80) || (h > 95 && h < 100)) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _moistureStatus(double m) {
    // Sensor: 0 = very dry, 100 = very moist
    // Normal: 70–100, Warning: 40–69, Critical: 0–39
    if (m < 40) return EnvStatus.critical;
    if (m >= 40 && m < 70) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _carbonStatus(double c) {
    // Simple thresholds; refine after sensor calibration
    if (c > 0.08) return EnvStatus.critical;
    if (c > 0.05) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CultivatorControlScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: CultivatorControlScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'Cultivator Control',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: const CultivatorDrawer(),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _root.onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Failed to load control data.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final raw = snapshot.data?.snapshot.value;
            if (raw == null || raw is! Map) {
              return const Center(
                child: Text(
                  'No control data available.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final data = Map<String, dynamic>.from(raw);
            final modeMap =
                (data['control_mode'] as Map?)?.cast<String, dynamic>() ?? {};
            final controlsMap =
                (data['controls'] as Map?)?.cast<String, dynamic>() ?? {};

            // latest_data for automatic thresholds
            final latestMap =
                (data['latest_data'] as Map?)?.cast<String, dynamic>() ?? {};

            final bool manual = (modeMap['manual'] as bool?) ?? true;

            bool _b(dynamic v) => (v as bool?) ?? false;

            final bool exhaustIn1 = _b(controlsMap['exhaust_in1']);
            final bool exhaustIn2 = _b(controlsMap['exhaust_in2']);
            final bool exhaustIn3 = _b(controlsMap['exhaust_in3']);
            final bool exhaustOut1 = _b(controlsMap['exhaust_out1']);
            final bool exhaustOut2 = _b(controlsMap['exhaust_out2']);
            final bool exhaustOut3 = _b(controlsMap['exhaust_out3']);
            final bool lightControl = _b(controlsMap['light_control']);
            final bool waterSystem = _b(controlsMap['water_system']);

            // ---------- Read environment (for auto hints) ----------
            final hasEnv = latestMap.isNotEmpty;
            final double temp = hasEnv ? _num(latestMap['temperature_1']) : 0;
            final double humidity =
            hasEnv ? _num(latestMap['humidity_1']) : 0;
            final double moisture =
            hasEnv ? _num(latestMap['Moisture_1']) : 0;
            final double carbon =
            hasEnv ? _num(latestMap['Carbon_Level_1']) : 0;

            String? autoInHint;
            String? autoOutHint;
            String? autoWaterHint;

            if (!manual && hasEnv) {
              final tempSt = _tempStatus(temp);
              final humSt = _humidityStatus(humidity);
              final moistSt = _moistureStatus(moisture);
              final co2St = _carbonStatus(carbon);

              final bool needVent =
                  tempSt != EnvStatus.normal || co2St != EnvStatus.normal;
              final bool needWater = moistSt != EnvStatus.normal;

              autoInHint = needVent
                  ? 'Auto: ON (high temp/CO₂)'
                  : 'Auto: OFF (temp & CO₂ OK)';
              autoOutHint = autoInHint;

              autoWaterHint = needWater
                  ? 'Auto: ON (low bag moisture)'
                  : 'Auto: OFF (moisture OK)';
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: ListView(
                children: [
                  const SizedBox(height: 8),
                  const Text(
                    'Control Mode',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Card(
                    color: CultivatorControlScreen.cardGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: SwitchListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      title: Text(
                        manual ? 'Manual Control' : 'Automatic Control',
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      subtitle: Text(
                        manual
                            ? 'You can directly toggle fans and water system.'
                            : 'Microcontroller is in automatic mode using mushroom thresholds. Devices follow sensor-based rules.',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      value: manual,
                      activeColor: CultivatorControlScreen.bgGreen,
                      onChanged: (val) => _updateManual(val),
                    ),
                  ),
                  const SizedBox(height: 16),

                  const Text(
                    'Intake Fans',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _controlCard(
                    children: [
                      _controlTile(
                        label: 'Exhaust IN 1',
                        value: exhaustIn1,
                        manual: manual,
                        autoHint: (!manual) ? autoInHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_in1', v, manual),
                      ),
                      _controlTile(
                        label: 'Exhaust IN 2',
                        value: exhaustIn2,
                        manual: manual,
                        autoHint: (!manual) ? autoInHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_in2', v, manual),
                      ),
                      _controlTile(
                        label: 'Exhaust IN 3',
                        value: exhaustIn3,
                        manual: manual,
                        autoHint: (!manual) ? autoInHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_in3', v, manual),
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),
                  const Text(
                    'Outlet Fans & Environment',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _controlCard(
                    children: [
                      _controlTile(
                        label: 'Exhaust OUT 1',
                        value: exhaustOut1,
                        manual: manual,
                        autoHint: (!manual) ? autoOutHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_out1', v, manual),
                      ),
                      _controlTile(
                        label: 'Exhaust OUT 2',
                        value: exhaustOut2,
                        manual: manual,
                        autoHint: (!manual) ? autoOutHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_out2', v, manual),
                      ),
                      _controlTile(
                        label: 'Exhaust OUT 3',
                        value: exhaustOut3,
                        manual: manual,
                        autoHint: (!manual) ? autoOutHint : null,
                        onChanged: (v) =>
                            _updateControl('exhaust_out3', v, manual),
                      ),
                      const Divider(height: 4),
                      // Lights kept optional for now
                      // _controlTile(
                      //   label: 'Grow Lights',
                      //   value: lightControl,
                      //   manual: manual,
                      //   onChanged: (v) =>
                      //       _updateControl('light_control', v, manual),
                      //   icon: Icons.light_mode_outlined,
                      // ),
                      _controlTile(
                        label: 'Water System',
                        value: waterSystem,
                        manual: manual,
                        autoHint: (!manual) ? autoWaterHint : null,
                        icon: Icons.water_drop_outlined,
                        onChanged: (v) =>
                            _updateControl('water_system', v, manual),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Text(
                      manual
                          ? 'Any change you make here is written to the KabuteSenso controller via Realtime Database.'
                          : 'Automatic mode is using oyster mushroom thresholds:\n'
                          '• Temperature ideal: 20–30°C\n'
                          '• Humidity ideal: 80–95%\n'
                          '• Moisture ideal: 70–100%\n'
                          '• CO₂ kept low via exhaust fans.\n'
                          'Fans and water system are driven by sensor readings.',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _controlCard({required List<Widget> children}) {
    return Card(
      color: CultivatorControlScreen.cardGreen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(children: children),
    );
  }

  Widget _controlTile({
    required String label,
    required bool value,
    required bool manual,
    required ValueChanged<bool> onChanged,
    IconData? icon,
    String? autoHint,
  }) {
    final subtitleText = !manual && autoHint != null ? autoHint : null;

    return SwitchListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16),
      title: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 20, color: CultivatorControlScreen.bgGreen),
            const SizedBox(width: 8),
          ],
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black87,
            ),
          ),
        ],
      ),
      subtitle: subtitleText == null
          ? null
          : Text(
        subtitleText,
        style: const TextStyle(
          fontSize: 11,
          color: Colors.black54,
        ),
      ),
      value: value,
      activeColor: CultivatorControlScreen.bgGreen,
      onChanged: manual ? onChanged : null, // disabled in auto mode
    );
  }
}
