import 'package:flutter/material.dart';
import '../services/export_service.dart';
import '../models/benchmark_result.dart';

class SustainabilityCardTab extends StatefulWidget {
  const SustainabilityCardTab({super.key});

  @override
  State<SustainabilityCardTab> createState() => _SustainabilityCardTabState();
}

class _SustainabilityCardTabState extends State<SustainabilityCardTab> {
  String _selectedModel = 'Qwen2.5-1.5B';
  List<BenchmarkResult> _modelResults = [];
  bool _isLoading = true;

  // Adjustable Green SLA Thresholds
  double _maxEnergyThresholdMj = 400.0; 
  double _maxLatencyThresholdMs = 2500.0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    final results = await ExportService.getAllResults();
    
    // Exclude warmup iterations (iteration = 0 or isWarmup = true)
    _modelResults = results
        .where((r) => r.modelName == _selectedModel && !r.isWarmup)
        .toList();
    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    double avgEnergyMj = 0.0;
    double avgLatencyMs = 0.0;
    double avgThroughput = 0.0;
    double estCarbon1kG = 0.0;
    
    double p50 = 0.0;
    double p95 = 0.0;
    double p99 = 0.0;
    final List<double> latencies = [];

    if (_modelResults.isNotEmpty) {
      double totalEnergy = 0.0;
      double totalLatency = 0.0;
      double totalThroughput = 0.0;
      double totalCarbon = 0.0;
      int tokenCount = 0;

      for (final r in _modelResults) {
        totalEnergy += r.totalEnergyJoules;
        final double runLatency = r.prefillLatencyMs + r.decodeLatencyMs;
        totalLatency += runLatency;
        latencies.add(runLatency);

        final double runThroughput = r.totalTokens > 0 && r.decodeLatencyMs > 0
            ? (r.totalTokens / (r.decodeLatencyMs / 1000.0))
            : 0.0;
        totalThroughput += runThroughput;
        totalCarbon += r.carbonGco2e;
        tokenCount += r.totalTokens;
      }

      avgEnergyMj = tokenCount > 0 ? (totalEnergy * 1000.0) / tokenCount : 0.0;
      avgLatencyMs = totalLatency / _modelResults.length;
      avgThroughput = totalThroughput / _modelResults.length;
      estCarbon1kG = (totalCarbon / _modelResults.length) * 1000.0;

      latencies.sort();
      final int len = latencies.length;
      p50 = latencies[(len * 0.50).floor()];
      p95 = latencies[(len * 0.95).floor()];
      p99 = latencies[(len * 0.99).floor()];
    }

    final bool energyPass = avgEnergyMj <= _maxEnergyThresholdMj && _modelResults.isNotEmpty;
    final bool latencyPass = avgLatencyMs <= _maxLatencyThresholdMs && _modelResults.isNotEmpty;
    final bool slaPassed = energyPass && latencyPass;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Selector Card
          Row(
            children: [
              const Text(
                'BENCHMARK TARGET: ',
                style: TextStyle(color: Color(0xFF64748B), fontWeight: FontWeight.bold, fontSize: 11.0),
              ),
              const SizedBox(width: 12.0),
              Expanded(
                child: DropdownButton<String>(
                  value: _selectedModel,
                  dropdownColor: const Color(0xFF0F172A),
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14.0),
                  underline: Container(height: 1.5, color: const Color(0xFF06B6D4)),
                  items: ['Qwen2.5-1.5B', 'Gemma2-2B', 'RedPajama-3B'].map((m) {
                    return DropdownMenuItem(value: m, child: Text(m));
                  }).toList(),
                  onChanged: (val) {
                    if (val != null) {
                      setState(() {
                        _selectedModel = val;
                        _loadData();
                      });
                    }
                  },
                ),
              ),
              IconButton(
                icon: const Icon(Icons.refresh, color: Color(0xFF06B6D4)),
                onPressed: _loadData,
              ),
            ],
          ),
          const SizedBox(height: 20.0),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
          else if (_modelResults.isEmpty)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 60.0),
              alignment: Alignment.center,
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.assessment_outlined, color: Color(0xFF334155), size: 48.0),
                  SizedBox(height: 16.0),
                  Text(
                    'No recorded benchmark data found.\nRun a test sweep first to populate report cards.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13.0, height: 1.4),
                  ),
                ],
              ),
            )
          else ...[
            // Report Card Card
            Container(
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF131B2E), Color(0xFF0B101E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20.0),
                border: Border.all(
                  color: slaPassed ? const Color(0xFF10B981).withOpacity(0.5) : const Color(0xFFF43F5E).withOpacity(0.4),
                  width: 1.8,
                ),
                boxShadow: [
                  BoxShadow(
                    color: slaPassed ? const Color(0xFF10B981).withOpacity(0.04) : const Color(0xFFF43F5E).withOpacity(0.04),
                    blurRadius: 16,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selectedModel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22.0,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 4.0),
                          const Text(
                            'SUSTAINABILITY COMPLIANCE LOG',
                            style: TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 9.0,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                        decoration: BoxDecoration(
                          color: slaPassed ? const Color(0xFF10B981).withOpacity(0.1) : const Color(0xFFF43F5E).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8.0),
                          border: Border.all(
                            color: slaPassed ? const Color(0xFF10B981) : const Color(0xFFF43F5E),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          slaPassed ? 'GREEN SLA PASS' : 'SLA FAILED',
                          style: TextStyle(
                            color: slaPassed ? const Color(0xFF10B981) : const Color(0xFFF43F5E),
                            fontWeight: FontWeight.bold,
                            fontSize: 10.0,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20.0),
                  const Divider(color: Color(0xFF1E293B)),
                  const SizedBox(height: 16.0),
                  _buildReportRow('Energy per Token', '${avgEnergyMj.toStringAsFixed(1)} mJ', 'SLA Threshold: ${_maxEnergyThresholdMj.toStringAsFixed(0)} mJ'),
                  const SizedBox(height: 16.0),
                  _buildReportRow('Mean Loop Latency', '${avgLatencyMs.toStringAsFixed(0)} ms', 'SLA Threshold: ${_maxLatencyThresholdMs.toStringAsFixed(0)} ms'),
                  const SizedBox(height: 16.0),
                  _buildReportRow('Output Speed', '${avgThroughput.toStringAsFixed(1)} tok/s', 'Token delivery rate'),
                  const SizedBox(height: 16.0),
                  _buildReportRow('Est. Carbon (1k Sweeps)', '${estCarbon1kG.toStringAsFixed(4)} gCO2e', 'UK Grid Intensity Coefficient scaled'),
                  const SizedBox(height: 24.0),
                  const Divider(color: Color(0xFF1E293B)),
                  const SizedBox(height: 16.0),
                  const Text(
                    'TAIL LATENCY PERCENTILE SPREAD',
                    style: TextStyle(
                      color: Color(0xFF06B6D4),
                      fontSize: 11.0,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 14.0),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildPercentileBlock('p50 (Median)', '${p50.toStringAsFixed(0)} ms'),
                      _buildPercentileBlock('p95 (Tail)', '${p95.toStringAsFixed(0)} ms'),
                      _buildPercentileBlock('p99 (Extreme)', '${p99.toStringAsFixed(0)} ms'),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24.0),
            // SLA Settings
            Container(
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: const Color(0xFF131B2E).withOpacity(0.3),
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: const Color(0xFF1E293B)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'CONFIG COMPLIANCE CRITERIA',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 11.0, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                  const SizedBox(height: 16.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Energy Cap', style: TextStyle(color: Colors.white, fontSize: 12.0)),
                          Text('${_maxEnergyThresholdMj.toStringAsFixed(0)} mJ/token', style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 12.0, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Slider(
                        value: _maxEnergyThresholdMj,
                        min: 100,
                        max: 1000,
                        activeColor: const Color(0xFF06B6D4),
                        inactiveColor: const Color(0xFF1E293B),
                        onChanged: (val) {
                          setState(() => _maxEnergyThresholdMj = val);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Latency Cap', style: TextStyle(color: Colors.white, fontSize: 12.0)),
                          Text('${(_maxLatencyThresholdMs / 1000).toStringAsFixed(2)} seconds', style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 12.0, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      Slider(
                        value: _maxLatencyThresholdMs,
                        min: 500,
                        max: 5000,
                        activeColor: const Color(0xFF06B6D4),
                        inactiveColor: const Color(0xFF1E293B),
                        onChanged: (val) {
                          setState(() => _maxLatencyThresholdMs = val);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReportRow(String label, String value, String subtext) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(color: Colors.white, fontSize: 13.0, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 2.0),
            Text(
              subtext,
              style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.0),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 14.0, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  Widget _buildPercentileBlock(String percentile, String value) {
    return Container(
      width: 95.0,
      padding: const EdgeInsets.symmetric(vertical: 12.0, horizontal: 4.0),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B).withOpacity(0.3),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFF1E293B)),
      ),
      child: Column(
        children: [
          Text(
            percentile,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFF64748B), fontSize: 9.0, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6.0),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontSize: 12.0, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}
