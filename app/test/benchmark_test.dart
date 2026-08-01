


import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:eco_audit/models/benchmark_result.dart';

void main() {
  group('Eco-Audit Telemetry Math Tests', () {
    test('Differential Energy Math matches specifications', () {
      final double idleCurrentUa = 150000.0; // 150 mA
      final double idleVoltageMv = 3800.0;   // 3.8 V
      final double idlePowerW = (idleCurrentUa * idleVoltageMv) / 1e9; // 0.57 W idle

      final double activeCurrentUa = 900000.0; // 900 mA
      final double activeVoltageMv = 3800.0;   // 3.8 V
      final double activePowerW = (activeCurrentUa * activeVoltageMv) / 1e9; // 3.42 W active

      final double durationSeconds = 1.5;

      final double activePowerAboveIdle = max(0.0, activePowerW - idlePowerW);
      final double energyJoules = activePowerAboveIdle * durationSeconds;

      expect(idlePowerW, equals(0.57));
      expect(activePowerW, equals(3.42));
      expect(activePowerAboveIdle, equals(2.85)); 
      expect(energyJoules, equals(4.275)); // 2.85 * 1.5
    });

    test('BenchmarkResult serialization matches fields', () {
      final result = BenchmarkResult(
        testId: 'test_123',
        modelName: 'Qwen2.5-1.5B',
        backend: 'CPU',
        iteration: 1,
        networkState: 'Flight Mode',
        prefillLatencyMs: 150.0,
        decodeLatencyMs: 1200.0,
        totalTokens: 20,
        avgVoltageMv: 3800.0,
        avgCurrentUa: 450000.0,
        totalEnergyJoules: 3.5,
        carbonGco2e: 0.00014,
        timestamp: '2026-07-28T18:00:00Z',
        isWarmup: false,
      );

      final map = result.toMap();
      expect(map['test_id'], equals('test_123'));
      expect(map['model_name'], equals('Qwen2.5-1.5B'));
      expect(map['backend'], equals('CPU'));
      expect(map['iteration'], equals(1));
      expect(map['network_state'], equals('Flight Mode'));
      expect(map['prefill_latency_ms'], equals(150.0));
      expect(map['decode_latency_ms'], equals(1200.0));
      expect(map['total_tokens'], equals(20));
      expect(map['avg_voltage_mv'], equals(3800.0));
      expect(map['avg_current_ua'], equals(450000.0));
      expect(map['total_energy_joules'], equals(3.5));
      expect(map['carbon_gco2e'], equals(0.00014));
      expect(map['timestamp'], equals('2026-07-28T18:00:00Z'));
      expect(map['is_warmup'], equals(0));

      final deserialized = BenchmarkResult.fromMap(map);
      expect(deserialized.testId, equals('test_123'));
      expect(deserialized.isWarmup, isFalse);
    });

    test('Warmup run tag logic works correctly', () {
      final results = [
        BenchmarkResult(
          testId: 'test_123',
          modelName: 'Qwen2.5-1.5B',
          backend: 'CPU',
          iteration: 0,
          networkState: 'Flight Mode',
          prefillLatencyMs: 400.0, 
          decodeLatencyMs: 1200.0,
          totalTokens: 20,
          avgVoltageMv: 3800.0,
          avgCurrentUa: 900000.0,
          totalEnergyJoules: 5.0,
          carbonGco2e: 0.0002,
          timestamp: '2026-07-28T18:00:00Z',
          isWarmup: true,
        ),
        BenchmarkResult(
          testId: 'test_123',
          modelName: 'Qwen2.5-1.5B',
          backend: 'CPU',
          iteration: 1,
          networkState: 'Flight Mode',
          prefillLatencyMs: 150.0,
          decodeLatencyMs: 1200.0,
          totalTokens: 20,
          avgVoltageMv: 3800.0,
          avgCurrentUa: 450000.0,
          totalEnergyJoules: 3.5,
          carbonGco2e: 0.00014,
          timestamp: '2026-07-28T18:00:01Z',
          isWarmup: false,
        ),
      ];

      final validRuns = results.where((r) => !r.isWarmup).toList();
      expect(validRuns.length, equals(1));
      expect(validRuns.first.prefillLatencyMs, equals(150.0));
    });
  });
}
