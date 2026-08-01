import 'dart:async';
import 'package:flutter/material.dart';
import '../services/platform_telemetry.dart';
import '../widgets/metric_tile.dart';
import '../widgets/live_power_chart.dart';

class NoiseMonitorTab extends StatefulWidget {
  const NoiseMonitorTab({super.key});

  @override
  State<NoiseMonitorTab> createState() => _NoiseMonitorTabState();
}

class _NoiseMonitorTabState extends State<NoiseMonitorTab> {
  Timer? _pollingTimer;
  double _currentUa = 0.0;
  double _voltageMv = 3800.0;
  double _tempC = 25.0;
  double _lastTempC = 25.0;
  DateTime _lastTempTime = DateTime.now();
  double _dTdt = 0.0;

  final List<double> _powerHistory = [];

  @override
  void initState() {
    super.initState();
    _pollingTimer = Timer.periodic(const Duration(seconds: 1), (timer) async {
      final currentUa = await PlatformTelemetry.getBatteryCurrentNow();
      final voltageMv = await PlatformTelemetry.getBatteryVoltageNow();
      final tempC = await PlatformTelemetry.getBatteryTemperature();
      final now = DateTime.now();

      final diffSeconds = now.difference(_lastTempTime).inSeconds;
      if (diffSeconds >= 5) {
        final tempDiff = tempC - _lastTempC;
        if (mounted) {
          setState(() {
            _dTdt = (tempDiff / diffSeconds) * 60.0; // °C per minute
            _lastTempC = tempC;
            _lastTempTime = now;
          });
        }
      }

      final powerW = (currentUa * voltageMv) / 1e9;

      if (mounted) {
        setState(() {
          _currentUa = currentUa;
          _voltageMv = voltageMv;
          _tempC = tempC;
          _powerHistory.add(powerW);
          if (_powerHistory.length > 30) {
            _powerHistory.removeAt(0);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double powerW = (_currentUa * _voltageMv) / 1e9;
    final bool isThrottlingRisk = _dTdt > 0.8 || _tempC > 42.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: BoxDecoration(
              color: const Color(0xFF131B2E).withOpacity(0.5),
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFF1E293B)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'OS BACKGROUND NOISE MONITOR',
                  style: TextStyle(
                    color: Color(0xFF06B6D4),
                    fontSize: 11.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 8.0),
                const Text(
                  'Isolates software execution energy from background processes. Monitoring thermal derivatives helps avoid Dynamic Voltage and Frequency Scaling (DVFS) Governor skews.',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 12.0, height: 1.4),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20.0),
          // Telemetry Widgets
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.8,
            children: [
              MetricTile(
                label: 'Baseline Current',
                value: (_currentUa / 1000).toStringAsFixed(1),
                unit: 'mA',
                icon: Icons.electric_meter_outlined,
                accentColor: const Color(0xFF06B6D4),
              ),
              MetricTile(
                label: 'Sensor Voltage',
                value: (_voltageMv / 1000).toStringAsFixed(3),
                unit: 'V',
                icon: Icons.battery_charging_full_outlined,
                accentColor: const Color(0xFF06B6D4),
              ),
              MetricTile(
                label: 'SoC Core Temp',
                value: _tempC.toStringAsFixed(1),
                unit: '°C',
                icon: Icons.thermostat_outlined,
                accentColor: isThrottlingRisk ? const Color(0xFFF43F5E) : const Color(0xFF10B981),
              ),
              MetricTile(
                label: 'Thermal Delta',
                value: '${_dTdt >= 0 ? '+' : ''}${_dTdt.toStringAsFixed(2)}',
                unit: '°C/min',
                icon: Icons.trending_up_outlined,
                accentColor: _dTdt > 0.6 ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          // Warning Callouts
          if (isThrottlingRisk) ...[
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: const Color(0xFF881337).withOpacity(0.3),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: const Color(0xFFF43F5E)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.warning_amber_rounded, color: Color(0xFFF43F5E), size: 20),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Text(
                      _tempC > 42.0
                          ? 'HIGH SoC TEMPERATURE: Core is at ${_tempC.toStringAsFixed(1)}°C. DVFS scale down likely. Let device cool before executing benchmarks.'
                          : 'THERMAL FLOOD WARNING: SoC heat dissipation rate is critical (+${_dTdt.toStringAsFixed(2)}°C/min). Baseline calculations may be skewed.',
                      style: const TextStyle(color: Colors.white, fontSize: 11.5, height: 1.4),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20.0),
          ],
          // Chart
          LivePowerChart(
            dataPoints: _powerHistory,
            title: 'Idle Power Noise Stream',
            unit: 'W',
            chartColor: const Color(0xFF06B6D4),
          ),
        ],
      ),
    );
  }
}
