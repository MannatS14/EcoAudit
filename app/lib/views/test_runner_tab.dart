import 'package:flutter/material.dart';
import '../services/benchmark_runner.dart';
import '../models/slm_config.dart';
import '../widgets/metric_tile.dart';
import '../widgets/live_power_chart.dart';

class TestRunnerTab extends StatefulWidget {
  final BenchmarkRunner runner;

  const TestRunnerTab({super.key, required this.runner});

  @override
  State<TestRunnerTab> createState() => _TestRunnerTabState();
}

class _TestRunnerTabState extends State<TestRunnerTab> {
  SlmConfig _selectedModel = SlmConfig.models.first;
  String _selectedBackend = 'CPU';
  String _selectedNetwork = 'Flight Mode';
  int _loopCount = 100;
  bool _excludeWarmup = true;

  final TextEditingController _loopController = TextEditingController(text: '100');
  final List<double> _livePowerPoints = [];

  @override
  void initState() {
    super.initState();
    widget.runner.stateStream.listen((state) {
      if (!mounted) return;
      if (state.isRunning) {
        setState(() {
          _livePowerPoints.add(state.livePowerW);
          if (_livePowerPoints.length > 30) {
            _livePowerPoints.removeAt(0);
          }
        });
      } else {
        setState(() {
          _livePowerPoints.clear();
        });
      }
    });
  }

  @override
  void dispose() {
    _loopController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<BenchmarkState>(
      stream: widget.runner.stateStream,
      initialData: widget.runner.currentState,
      builder: (context, snapshot) {
        final state = snapshot.data!;
        final isRunning = state.isRunning;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Configuration Panel
              Container(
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
                      'BENCHMARK PARAMETERS',
                      style: TextStyle(
                        color: Color(0xFF06B6D4),
                        fontSize: 11.0,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    // Model Dropdown
                    DropdownButtonFormField<SlmConfig>(
                      value: _selectedModel,
                      dropdownColor: const Color(0xFF0F172A),
                      decoration: const InputDecoration(
                        labelText: 'Target SLM',
                        labelStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.0),
                        enabledBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: Color(0xFF1E293B)),
                        ),
                      ),
                      style: const TextStyle(color: Colors.white, fontSize: 14.0),
                      items: SlmConfig.models.map((model) {
                        return DropdownMenuItem(
                          value: model,
                          child: Text('${model.name} (${model.size})'),
                        );
                      }).toList(),
                      onChanged: isRunning
                          ? null
                          : (val) {
                              if (val != null) setState(() => _selectedModel = val);
                            },
                    ),
                    const SizedBox(height: 16.0),
                    // Backend and Network configs
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedBackend,
                            dropdownColor: const Color(0xFF0F172A),
                            decoration: const InputDecoration(
                              labelText: 'Delegate Backend',
                              labelStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.0),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: Color(0xFF1E293B)),
                              ),
                            ),
                            style: const TextStyle(color: Colors.white, fontSize: 14.0),
                            items: ['CPU', 'GPU', 'NPU'].map((b) {
                              return DropdownMenuItem(value: b, child: Text(b));
                            }).toList(),
                            onChanged: isRunning
                                ? null
                                : (val) {
                                    if (val != null) setState(() => _selectedBackend = val);
                                  },
                          ),
                        ),
                        const SizedBox(width: 16.0),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            value: _selectedNetwork,
                            dropdownColor: const Color(0xFF0F172A),
                            decoration: const InputDecoration(
                              labelText: 'Network Environment',
                              labelStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.0),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: Color(0xFF1E293B)),
                              ),
                            ),
                            style: const TextStyle(color: Colors.white, fontSize: 14.0),
                            items: ['Wi-Fi Active', '5G / Cellular Active', 'Flight Mode'].map((n) {
                              return DropdownMenuItem(value: n, child: Text(n));
                            }).toList(),
                            onChanged: isRunning
                                ? null
                                : (val) {
                                    if (val != null) setState(() => _selectedNetwork = val);
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16.0),
                    // Loop Count and Warmup Exclusions
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _loopController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white, fontSize: 14.0),
                            decoration: const InputDecoration(
                              labelText: 'Sweeps Loop Count',
                              labelStyle: TextStyle(color: Color(0xFF64748B), fontSize: 12.0),
                              enabledBorder: UnderlineInputBorder(
                                borderSide: BorderSide(color: Color(0xFF1E293B)),
                              ),
                            ),
                            enabled: !isRunning,
                            onChanged: (val) {
                              final loops = int.tryParse(val);
                              if (loops != null) {
                                setState(() => _loopCount = loops);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 16.0),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Warmup Excl.',
                              style: TextStyle(color: Colors.white, fontSize: 13.0),
                            ),
                            value: _excludeWarmup,
                            activeColor: const Color(0xFF10B981),
                            inactiveTrackColor: const Color(0xFF1E293B),
                            onChanged: isRunning
                                ? null
                                : (val) {
                                    setState(() => _excludeWarmup = val);
                                  },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24.0),
                    // Actions
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF10B981),
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 16.0),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12.0),
                              ),
                            ),
                            onPressed: isRunning
                                ? null
                                : () {
                                    widget.runner.runBenchmark(
                                      modelName: _selectedModel.name,
                                      modelPath: _selectedModel.defaultLocalPath,
                                      backend: _selectedBackend,
                                      networkState: _selectedNetwork,
                                      loops: _loopCount,
                                      excludeWarmup: _excludeWarmup,
                                    );
                                  },
                            child: const Text(
                              'LAUNCH SWEEP',
                              style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
                            ),
                          ),
                        ),
                        if (isRunning) ...[
                          const SizedBox(width: 16.0),
                          Expanded(
                            child: OutlinedButton(
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: Color(0xFFF43F5E), width: 1.5),
                                foregroundColor: const Color(0xFFF43F5E),
                                padding: const EdgeInsets.symmetric(vertical: 16.0),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12.0),
                                ),
                              ),
                              onPressed: () {
                                widget.runner.requestStop();
                              },
                              child: const Text(
                                'STOP SWEEP',
                                style: TextStyle(fontWeight: FontWeight.bold, letterSpacing: 0.8),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20.0),
              // Status Bar
              Container(
                padding: const EdgeInsets.all(14.0),
                decoration: BoxDecoration(
                  color: isRunning 
                      ? const Color(0xFF0F172A).withOpacity(0.8)
                      : const Color(0xFF131B2E).withOpacity(0.4),
                  borderRadius: BorderRadius.circular(12.0),
                  border: Border.all(
                    color: isRunning ? const Color(0xFF06B6D4) : const Color(0xFF1E293B),
                  ),
                ),
                child: Row(
                  children: [
                    if (isRunning)
                      const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFF06B6D4),
                        ),
                      )
                    else
                      const Icon(Icons.info_outline, color: Color(0xFF475569), size: 16.0),
                    const SizedBox(width: 12.0),
                    Expanded(
                      child: Text(
                        state.statusMessage,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (isRunning && !state.isCalibratingIdle) ...[
                const SizedBox(height: 12.0),
                LinearProgressIndicator(
                  value: state.currentIteration / state.totalIterations,
                  backgroundColor: const Color(0xFF131B2E),
                  color: const Color(0xFF10B981),
                  borderRadius: BorderRadius.circular(4.0),
                ),
              ],
              const SizedBox(height: 20.0),
              // Live Telemetry
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.8,
                children: [
                  MetricTile(
                    label: 'TTFT / Prefill',
                    value: state.lastTtftMs > 0 ? state.lastTtftMs.toStringAsFixed(0) : '--',
                    unit: 'ms',
                    icon: Icons.timer_outlined,
                    accentColor: const Color(0xFF06B6D4),
                  ),
                  MetricTile(
                    label: 'Throughput',
                    value: state.lastTokPerSec > 0 ? state.lastTokPerSec.toStringAsFixed(1) : '--',
                    unit: 'tok/s',
                    icon: Icons.speed_outlined,
                    accentColor: const Color(0xFF06B6D4),
                  ),
                  MetricTile(
                    label: 'Net AI Energy',
                    value: state.lastEnergyJoules > 0 ? (state.lastEnergyJoules * 1000).toStringAsFixed(0) : '--',
                    unit: 'mJ',
                    icon: Icons.energy_savings_leaf_outlined,
                    accentColor: const Color(0xFF10B981),
                  ),
                  MetricTile(
                    label: 'Carbon footprint',
                    value: state.cumulativeCarbonG > 0 ? state.cumulativeCarbonG.toStringAsFixed(5) : '--',
                    unit: 'gCO2e',
                    icon: Icons.co2_outlined,
                    accentColor: const Color(0xFF10B981),
                  ),
                ],
              ),
              const SizedBox(height: 20.0),
              // Active Chart
              if (_livePowerPoints.isNotEmpty)
                LivePowerChart(
                  dataPoints: _livePowerPoints,
                  title: 'Active Power Draw Profile',
                  unit: 'W',
                  chartColor: const Color(0xFF10B981),
                ),
            ],
          ),
        );
      },
    );
  }
}
