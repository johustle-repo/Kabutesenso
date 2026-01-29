import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kabutesenso_v2/widgets/cultivator_drawer.dart';
import '../../routes/approutes.dart';

enum EnvStatus { normal, warning, critical }

class CultivatorHomeScreen extends StatefulWidget {
  const CultivatorHomeScreen({super.key});

  static const Color bgGreen = Color(0xFF004225);
  static const Color cardGreen = Color(0xFFDFF5E1);

  @override
  State<CultivatorHomeScreen> createState() => _CultivatorHomeScreenState();
}

class _CultivatorHomeScreenState extends State<CultivatorHomeScreen> {
  DatabaseReference get _latestDataRef =>
      FirebaseDatabase.instance.ref('latest_data');

  // simple in-memory guard so we don’t spam notifications
  EnvStatus? _lastSentStatus;
  DateTime? _lastSentTime;

  double _toDouble(dynamic v) {
    if (v is num) return v.toDouble();
    return double.tryParse(v?.toString() ?? '') ?? 0;
  }

  EnvStatus _tempStatus(double t) {
    if (t < 18 || t > 30) return EnvStatus.critical;
    if ((t >= 18 && t < 20) || (t > 28 && t <= 30)) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _humidityStatus(double h) {
    if (h < 70 || h >= 100) return EnvStatus.critical;
    if ((h >= 70 && h < 80) || (h > 95 && h < 100)) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _moistureStatus(double m) {
    if (m < 40) return EnvStatus.critical;
    if (m >= 40 && m < 70) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _carbonStatus(double c) {
    if (c > 0.08) return EnvStatus.critical;
    if (c > 0.05) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  EnvStatus _overallStatus(double t, double h, double m, double c) {
    final list = [
      _tempStatus(t),
      _humidityStatus(h),
      _moistureStatus(m),
      _carbonStatus(c),
    ];
    if (list.contains(EnvStatus.critical)) return EnvStatus.critical;
    if (list.contains(EnvStatus.warning)) return EnvStatus.warning;
    return EnvStatus.normal;
  }

  String _statusLabel(EnvStatus status) {
    switch (status) {
      case EnvStatus.normal:
        return 'Normal';
      case EnvStatus.warning:
        return 'Warning';
      case EnvStatus.critical:
        return 'Critical';
    }
  }

  String _statusDescription(EnvStatus status) {
    switch (status) {
      case EnvStatus.normal:
        return 'Cultivator is in normal status. Environment is within the recommended range for oyster mushroom growth.';
      case EnvStatus.warning:
        return 'Some readings are slightly outside the ideal range. Monitor closely and adjust humidifier, fan, or ventilation as needed.';
      case EnvStatus.critical:
        return 'Critical conditions detected. Immediate action is required to correct temperature, humidity, moisture, or CO₂ to avoid crop loss.';
    }
  }

  Color _statusChipBg(EnvStatus status) {
    switch (status) {
      case EnvStatus.normal:
        return Colors.green.withOpacity(0.12);
      case EnvStatus.warning:
        return Colors.orange.withOpacity(0.12);
      case EnvStatus.critical:
        return Colors.red.withOpacity(0.12);
    }
  }

  Color _statusChipFg(EnvStatus status) {
    switch (status) {
      case EnvStatus.normal:
        return Colors.green[800]!;
      case EnvStatus.warning:
        return Colors.orange[800]!;
      case EnvStatus.critical:
        return Colors.red[800]!;
    }
  }

  Future<void> _maybeSendNotification({
    required EnvStatus status,
    required double temp,
    required double humidity,
    required double moisture,
    required double carbon,
    required String timestamp,
  }) async {
    if (status == EnvStatus.normal) return;

    final now = DateTime.now();

    if (_lastSentStatus == status &&
        _lastSentTime != null &&
        now.difference(_lastSentTime!).inMinutes < 10) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    final label = _statusLabel(status);

    String message;
    if (status == EnvStatus.warning) {
      message =
      'Warning: Some KabuteSenso readings are outside the ideal range. Temp: ${temp.toStringAsFixed(1)}°C, Humidity: ${humidity.toStringAsFixed(0)}%, Moisture: ${moisture.toStringAsFixed(0)}%, CO₂: ${carbon.toStringAsFixed(2)}.';
    } else {
      message =
      'Critical alert: KabuteSenso environment is at risk. Check your humidifier, fan, and ventilation now. Temp: ${temp.toStringAsFixed(1)}°C, Humidity: ${humidity.toStringAsFixed(0)}%, Moisture: ${moisture.toStringAsFixed(0)}%, CO₂: ${carbon.toStringAsFixed(2)}.';
    }

    await FirebaseFirestore.instance
        .collection('notification_database')
        .add({
      'userId': user?.uid,
      'status': label,
      'message': message,
      'timestamp': FieldValue.serverTimestamp(),
      'latest_data_timestamp': timestamp,
      'temperature': temp,
      'humidity': humidity,
      'moisture': moisture,
      'carbon_level': carbon,
    });

    _lastSentStatus = status;
    _lastSentTime = now;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CultivatorHomeScreen.bgGreen,
      appBar: AppBar(
        backgroundColor: CultivatorHomeScreen.bgGreen,
        elevation: 0,
        title: const Text(
          'KabuteSenso Dashboard',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      drawer: CultivatorDrawer(),
      body: SafeArea(
        child: StreamBuilder<DatabaseEvent>(
          stream: _latestDataRef.onValue,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(color: Colors.white),
              );
            }

            if (snapshot.hasError) {
              return const Center(
                child: Text(
                  'Failed to load data.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final raw = snapshot.data?.snapshot.value;
            if (raw == null || raw is! Map) {
              return const Center(
                child: Text(
                  'No sensor data available.',
                  style: TextStyle(color: Colors.white),
                ),
              );
            }

            final data = Map<String, dynamic>.from(raw);

            final tempC = _toDouble(data['temperature_1']);
            final humidity = _toDouble(data['humidity_1']);
            final moisture = _toDouble(data['Moisture_1']);
            final carbon = _toDouble(data['Carbon_Level_1']);
            final timestamp = data['Timestamp']?.toString() ?? '--';

            final overall = _overallStatus(tempC, humidity, moisture, carbon);

            // fire-and-forget notification (no setState, so no build loop)
            _maybeSendNotification(
              status: overall,
              temp: tempC,
              humidity: humidity,
              moisture: moisture,
              carbon: carbon,
              timestamp: timestamp,
            );

            return _buildDashboard(
              context,
              tempC: tempC,
              humidity: humidity,
              moisture: moisture,
              carbon: carbon,
              timestamp: timestamp,
              overallStatus: overall,
            );
          },
        ),
      ),
    );
  }

  Widget _buildDashboard(
      BuildContext context, {
        required double tempC,
        required double humidity,
        required double moisture,
        required double carbon,
        required String timestamp,
        required EnvStatus overallStatus,
      }) {
    final tempText = '${tempC.toStringAsFixed(0)}°C';
    final humidityText = '${humidity.toStringAsFixed(0)}%';
    final moistureText = '${moisture.toStringAsFixed(0)}%';
    final carbonText = carbon.toStringAsFixed(2);

    final humidityPercent = (humidity / 100).clamp(0.0, 1.0);
    final moisturePercent = (moisture / 100).clamp(0.0, 1.0);
    final carbonPercent = carbon.clamp(0.0, 1.0);

    final statusLabel = _statusLabel(overallStatus);
    final statusDesc = _statusDescription(overallStatus);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          const Text(
            'Cultivator Box',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Last update: $timestamp',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 20),

          // Temperature rectangle
          Card(
            color: CultivatorHomeScreen.cardGreen,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            elevation: 2,
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              child: Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: CultivatorHomeScreen.bgGreen.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.thermostat,
                      color: CultivatorHomeScreen.bgGreen,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Temperature',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          tempText,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: CultivatorHomeScreen.bgGreen,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Ideal range: 20°C – 30°C',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text(
                        'Status',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          color: _statusChipBg(overallStatus),
                        ),
                        child: Text(
                          statusLabel,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _statusChipFg(overallStatus),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 18),

          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.water_drop_outlined,
                  label: 'Humidity',
                  value: humidityText,
                  percent: humidityPercent, height: 150,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _MetricCard(
                  icon: Icons.grass_outlined,
                  label: 'Moisture',
                  value: moistureText,
                  percent: moisturePercent, height: 150,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MetricCard(
                  icon: Icons.cloud_outlined,
                  label: 'Carbon Level',
                  value: carbonText,
                  percent: carbonPercent, height: 150,
                ),
              ),
              const SizedBox(width: 12),
              _StatusMetricCard(status: overallStatus, height: 150,),
            ],
          ),

          const SizedBox(height: 20),

          // Responsive monitoring description
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              statusDesc,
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
  }
}

// Metric Card Widget - for Humidity, Moisture, and Carbon Level
class _MetricCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final double percent; // 0.0 – 1.0
  final double height; // Specified height for each card

  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.percent,
    required this.height,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: CultivatorHomeScreen.cardGreen,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 1.5,
      child: Container(
        height: height, // Set the height of the card
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: CultivatorHomeScreen.bgGreen),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.black54,
              ),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: percent.clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.white.withOpacity(0.4),
                color: CultivatorHomeScreen.bgGreen,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Status Metric Card Widget - for Overall Status (Normal, Warning, Critical)
class _StatusMetricCard extends StatelessWidget {
  final EnvStatus status;
  final double height; // Specified height for each card

  const _StatusMetricCard({required this.status, required this.height});

  @override
  Widget build(BuildContext context) {
    final label = status == EnvStatus.normal
        ? 'Normal'
        : status == EnvStatus.warning
        ? 'Warning'
        : 'Critical';

    final bg = status == EnvStatus.normal
        ? Colors.green.withOpacity(0.12)
        : status == EnvStatus.warning
        ? Colors.orange.withOpacity(0.12)
        : Colors.red.withOpacity(0.12);

    final fg = status == EnvStatus.normal
        ? Colors.green[800]!
        : status == EnvStatus.warning
        ? Colors.orange[800]!
        : Colors.red[800]!;

    return Expanded(
      child: Card(
        color: CultivatorHomeScreen.cardGreen,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        elevation: 1.5,
        child: Container(
          height: height, // Set the height of the card
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.check_circle_outline,
                  color: CultivatorHomeScreen.bgGreen),
              const SizedBox(height: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 2),
              const Text(
                'Overall Status',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.black54,
                ),
              ),
              const SizedBox(height: 10),
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  color: bg,
                ),
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

