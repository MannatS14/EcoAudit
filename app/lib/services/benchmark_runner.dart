import 'dart:async';
import 'dart:math';
import '../models/benchmark_result.dart';
import 'export_service.dart';
import 'litert_service.dart';
import 'platform_telemetry.dart';

class BenchmarkState {
  final String modelName;
  final String backend;
  final int currentIteration;
  final int totalIterations;
  final bool isCalibratingIdle;
  final int calibrationSecondsRemaining;
  final double idlePowerW;
  final double liveCurrentUa;
  final double livePowerW;
  final double lastTtftMs;
  final double lastTokPerSec;
  final double lastEnergyJoules;
  final double cumulativeEnergyJoules;
  final double cumulativeCarbonG;
  final bool isRunning;
  final String statusMessage;

  BenchmarkState({
    required this.modelName,
    required this.backend,
    required this.currentIteration,
    required this.totalIterations,
    required this.isCalibratingIdle,
    required this.calibrationSecondsRemaining,
    required this.idlePowerW,
    required this.liveCurrentUa,
    required this.livePowerW,
    required this.lastTtftMs,
    required this.lastTokPerSec,
    required this.lastEnergyJoules,
    required this.cumulativeEnergyJoules,
    required this.cumulativeCarbonG,
    required this.isRunning,
    required this.statusMessage,
  });

  factory BenchmarkState.initial() {
    return BenchmarkState(
      modelName: '',
      backend: '',
      currentIteration: 0,
      totalIterations: 1000,
      isCalibratingIdle: false,
      calibrationSecondsRemaining: 0,
      idlePowerW: 0.0,
      liveCurrentUa: 0.0,
      livePowerW: 0.0,
      lastTtftMs: 0.0,
      lastTokPerSec: 0.0,
      lastEnergyJoules: 0.0,
      cumulativeEnergyJoules: 0.0,
      cumulativeCarbonG: 0.0,
      isRunning: false,
      statusMessage: 'Ready to start',
    );
  }

  BenchmarkState copyWith({
    String? modelName,
    String? backend,
    int? currentIteration,
    int? totalIterations,
    bool? isCalibratingIdle,
    int? calibrationSecondsRemaining,
    double? idlePowerW,
    double? liveCurrentUa,
    double? livePowerW,
    double? lastTtftMs,
    double? lastTokPerSec,
    double? lastEnergyJoules,
    double? cumulativeEnergyJoules,
    double? cumulativeCarbonG,
    bool? isRunning,
    String? statusMessage,
  }) {
    return BenchmarkState(
      modelName: modelName ?? this.modelName,
      backend: backend ?? this.backend,
      currentIteration: currentIteration ?? this.currentIteration,
      totalIterations: totalIterations ?? this.totalIterations,
      isCalibratingIdle: isCalibratingIdle ?? this.isCalibratingIdle,
      calibrationSecondsRemaining: calibrationSecondsRemaining ?? this.calibrationSecondsRemaining,
      idlePowerW: idlePowerW ?? this.idlePowerW,
      liveCurrentUa: liveCurrentUa ?? this.liveCurrentUa,
      livePowerW: livePowerW ?? this.livePowerW,
      lastTtftMs: lastTtftMs ?? this.lastTtftMs,
      lastTokPerSec: lastTokPerSec ?? this.lastTokPerSec,
      lastEnergyJoules: lastEnergyJoules ?? this.lastEnergyJoules,
      cumulativeEnergyJoules: cumulativeEnergyJoules ?? this.cumulativeEnergyJoules,
      cumulativeCarbonG: cumulativeCarbonG ?? this.cumulativeCarbonG,
      isRunning: isRunning ?? this.isRunning,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class BenchmarkRunner {
  final LiteRtService _liteRtService = LiteRtService();
  final _stateController = StreamController<BenchmarkState>.broadcast();
  BenchmarkState _currentState = BenchmarkState.initial();
  bool _stopRequested = false;

  Stream<BenchmarkState> get stateStream => _stateController.stream;
  BenchmarkState get currentState => _currentState;

  // Grid Intensity: UK average carbon footprint of electricity ~150g CO2e/kWh.
  // 1 kWh = 3,600,000 Joules.
  // Coefficient = 150 / 3.6e6 = 0.00004167 gCO2e / Joule.
  static const double _gridCarbonIntensity = 0.00004167;

  void requestStop() {
    _stopRequested = true;
  }

  Future<void> runBenchmark({
    required String modelName,
    required String modelPath,
    required String backend,
    required String networkState,
    int loops = 1000,
    bool excludeWarmup = true,
  }) async {
    _stopRequested = false;
    
    _currentState = BenchmarkState.initial().copyWith(
      modelName: modelName,
      backend: backend,
      totalIterations: loops,
      isRunning: true,
      statusMessage: 'Loading LiteRT Model...',
    );
    _stateController.add(_currentState);

    // 1. Initialize the inference backend
    await _liteRtService.loadModel(modelPath, backend, modelName);

    // 2. Idle Calibration Phase (measures P_idle baseline)
    _currentState = _currentState.copyWith(
      isCalibratingIdle: true,
      calibrationSecondsRemaining: 10,
      statusMessage: 'Calibrating baseline idle power (keep device still)...',
    );
    _stateController.add(_currentState);

    final List<double> idleCurrents = [];
    final List<double> idleVoltages = [];

    for (int sec = 10; sec > 0; sec--) {
      if (_stopRequested) break;
      _currentState = _currentState.copyWith(calibrationSecondsRemaining: sec);
      _stateController.add(_currentState);

      // Sample 2 times per second
      for (int sample = 0; sample < 2; sample++) {
        final currentUa = await PlatformTelemetry.getBatteryCurrentNow();
        final voltageMv = await PlatformTelemetry.getBatteryVoltageNow();
        idleCurrents.add(currentUa);
        idleVoltages.add(voltageMv);
        
        final powerW = (currentUa * voltageMv) / 1e9;
        _currentState = _currentState.copyWith(
          liveCurrentUa: currentUa,
          livePowerW: powerW,
        );
        _stateController.add(_currentState);
        
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }

    if (_stopRequested) {
      _currentState = _currentState.copyWith(isRunning: false, statusMessage: 'Benchmark stopped.');
      _stateController.add(_currentState);
      return;
    }

    final double avgIdleCurrentUa = idleCurrents.isNotEmpty
        ? idleCurrents.reduce((a, b) => a + b) / idleCurrents.length
        : 0.0;
    final double avgIdleVoltageMv = idleVoltages.isNotEmpty
        ? idleVoltages.reduce((a, b) => a + b) / idleVoltages.length
        : 3800.0;
    final double avgIdlePowerW = (avgIdleCurrentUa * avgIdleVoltageMv) / 1e9;

    _currentState = _currentState.copyWith(
      isCalibratingIdle: false,
      idlePowerW: avgIdlePowerW,
      statusMessage: 'Baseline complete. Idle Power: ${avgIdlePowerW.toStringAsFixed(4)}W. Starting sweep...',
    );
    _stateController.add(_currentState);
    await Future.delayed(const Duration(seconds: 1));

    // 3. Execution Loops
    final testId = 'test_${DateTime.now().millisecondsSinceEpoch}';
    double cumulativeEnergy = 0.0;
    double cumulativeCarbon = 0.0;

    final int totalLoopsToRun = excludeWarmup ? loops + 1 : loops;

    for (int i = 0; i < totalLoopsToRun; i++) {
      if (_stopRequested) break;

      final isWarmup = excludeWarmup && i == 0;
      final iterationNum = excludeWarmup ? i : i + 1;

      _currentState = _currentState.copyWith(
        currentIteration: isWarmup ? 0 : iterationNum,
        statusMessage: isWarmup 
            ? 'Warmup Run (Iteration 0 - Excluded from averages)...' 
            : 'Running Iteration $iterationNum of $loops...',
      );
      _stateController.add(_currentState);

      final List<double> activeCurrents = [];
      final List<double> activeVoltages = [];

      // High-frequency telemetry sampler during inference
      final telemetryTimer = Timer.periodic(const Duration(milliseconds: 40), (timer) async {
        final currentUa = await PlatformTelemetry.getBatteryCurrentNow();
        final voltageMv = await PlatformTelemetry.getBatteryVoltageNow();
        activeCurrents.add(currentUa);
        activeVoltages.add(voltageMv);
        
        final powerW = (currentUa * voltageMv) / 1e9;
        _currentState = _currentState.copyWith(
          liveCurrentUa: currentUa,
          livePowerW: powerW,
        );
        _stateController.add(_currentState);
      });

      // Get microsecond precision time before launch
      final int startNanos = await PlatformTelemetry.getSystemTimeNanos();
      
      int prefillMs = 0;
      int decodeMs = 0;
      int tokens = 0;
      
      final completer = Completer<void>();
      _liteRtService.generate("Print twenty words", onComplete: (pMs, dMs, tok) {
        prefillMs = pMs;
        decodeMs = dMs;
        tokens = tok;
        completer.complete();
      }).listen((_) {}); // Drain stream
      
      await completer.future;

      // Precision end timestamp
      final int endNanos = await PlatformTelemetry.getSystemTimeNanos();
      telemetryTimer.cancel();

      final double durationSeconds = (endNanos - startNanos) / 1e9;

      // Compute averages
      final double avgActiveCurrentUa = activeCurrents.isNotEmpty
          ? activeCurrents.reduce((a, b) => a + b) / activeCurrents.length
          : avgIdleCurrentUa;
      final double avgActiveVoltageMv = activeVoltages.isNotEmpty
          ? activeVoltages.reduce((a, b) => a + b) / activeVoltages.length
          : avgIdleVoltageMv;
      
      final double avgActivePowerW = (avgActiveCurrentUa * avgActiveVoltageMv) / 1e9;

      // Differential noise subtraction
      final double activePowerAboveIdle = max(0.0, avgActivePowerW - avgIdlePowerW);
      final double energyJoules = activePowerAboveIdle * durationSeconds;
      final double carbonG = energyJoules * _gridCarbonIntensity;

      // Store in database
      final result = BenchmarkResult(
        testId: testId,
        modelName: modelName,
        backend: backend,
        iteration: isWarmup ? 0 : iterationNum,
        networkState: networkState,
        prefillLatencyMs: prefillMs.toDouble(),
        decodeLatencyMs: decodeMs.toDouble(),
        totalTokens: tokens,
        avgVoltageMv: avgActiveVoltageMv,
        avgCurrentUa: avgActiveCurrentUa,
        totalEnergyJoules: energyJoules,
        carbonGco2e: carbonG,
        timestamp: DateTime.now().toIso8601String(),
        isWarmup: isWarmup,
      );

      await ExportService.saveResult(result);

      if (!isWarmup) {
        cumulativeEnergy += energyJoules;
        cumulativeCarbon += carbonG;
      }

      // Update current iteration benchmarks
      _currentState = _currentState.copyWith(
        lastTtftMs: prefillMs.toDouble(),
        lastTokPerSec: tokens > 0 && decodeMs > 0 
            ? (tokens / (decodeMs / 1000.0)) 
            : 0.0,
        lastEnergyJoules: energyJoules,
        cumulativeEnergyJoules: cumulativeEnergy,
        cumulativeCarbonG: cumulativeCarbon,
      );
      _stateController.add(_currentState);

      // Brief rest between runs to protect hardware from overheating (thermal throttling avoidance)
      await Future.delayed(const Duration(milliseconds: 100));
    }

    _currentState = _currentState.copyWith(
      isRunning: false,
      statusMessage: _stopRequested ? 'Benchmark stopped.' : 'Benchmark sweep complete!',
    );
    _stateController.add(_currentState);
    
    _liteRtService.dispose();
  }
}
