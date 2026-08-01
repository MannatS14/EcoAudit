class BenchmarkResult {
  final int? id;
  final String testId;
  final String modelName;
  final String backend;
  final int iteration;
  final String networkState;
  final double prefillLatencyMs;
  final double decodeLatencyMs;
  final int totalTokens;
  final double avgVoltageMv;
  final double avgCurrentUa;
  final double totalEnergyJoules;
  final double carbonGco2e;
  final String timestamp;
  final bool isWarmup;

  BenchmarkResult({
    this.id,
    required this.testId,
    required this.modelName,
    required this.backend,
    required this.iteration,
    required this.networkState,
    required this.prefillLatencyMs,
    required this.decodeLatencyMs,
    required this.totalTokens,
    required this.avgVoltageMv,
    required this.avgCurrentUa,
    required this.totalEnergyJoules,
    required this.carbonGco2e,
    required this.timestamp,
    required this.isWarmup,
  });

  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'test_id': testId,
      'model_name': modelName,
      'backend': backend,
      'iteration': iteration,
      'network_state': networkState,
      'prefill_latency_ms': prefillLatencyMs,
      'decode_latency_ms': decodeLatencyMs,
      'total_tokens': totalTokens,
      'avg_voltage_mv': avgVoltageMv,
      'avg_current_ua': avgCurrentUa,
      'total_energy_joules': totalEnergyJoules,
      'carbon_gco2e': carbonGco2e,
      'timestamp': timestamp,
      'is_warmup': isWarmup ? 1 : 0,
    };
  }

  factory BenchmarkResult.fromMap(Map<String, dynamic> map) {
    return BenchmarkResult(
      id: map['id'] as int?,
      testId: map['test_id'] as String,
      modelName: map['model_name'] as String,
      backend: map['backend'] as String,
      iteration: map['iteration'] as int,
      networkState: map['network_state'] as String,
      prefillLatencyMs: (map['prefill_latency_ms'] as num).toDouble(),
      decodeLatencyMs: (map['decode_latency_ms'] as num).toDouble(),
      totalTokens: map['total_tokens'] as int,
      avgVoltageMv: (map['avg_voltage_mv'] as num).toDouble(),
      avgCurrentUa: (map['avg_current_ua'] as num).toDouble(),
      totalEnergyJoules: (map['total_energy_joules'] as num).toDouble(),
      carbonGco2e: (map['carbon_gco2e'] as num).toDouble(),
      timestamp: map['timestamp'] as String,
      isWarmup: (map['is_warmup'] as int) == 1,
    );
  }
}
