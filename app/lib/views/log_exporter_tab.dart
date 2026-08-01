import 'package:flutter/material.dart';
import '../services/export_service.dart';
import '../models/benchmark_result.dart';

class LogExporterTab extends StatefulWidget {
  const LogExporterTab({super.key});

  @override
  State<LogExporterTab> createState() => _LogExporterTabState();
}

class _LogExporterTabState extends State<LogExporterTab> {
  List<BenchmarkResult> _results = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    setState(() => _isLoading = true);
    final logs = await ExportService.getAllResults();
    setState(() {
      _results = logs;
      _isLoading = false;
    });
  }

  Future<void> _exportLogs() async {
    try {
      await ExportService.exportAndShareLogs();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: ${e.toString()}'),
            backgroundColor: const Color(0xFFF43F5E),
          ),
        );
      }
    }
  }

  Future<void> _clearLogs() async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF0F172A),
        title: const Text('Clear All Logs?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This will permanently delete all raw benchmark logs from the local SQLite database. This action cannot be undone.',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13.0, height: 1.4),
        ),
        actions: [
          TextButton(
            child: const Text('CANCEL', style: TextStyle(color: Color(0xFF64748B))),
            onPressed: () => Navigator.of(context).pop(false),
          ),
          TextButton(
            child: const Text('WIPE DATABASE', style: TextStyle(color: Color(0xFFF43F5E), fontWeight: FontWeight.bold)),
            onPressed: () => Navigator.of(context).pop(true),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await ExportService.clearDatabase();
      await _loadLogs();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Database wiped successfully.'),
            backgroundColor: Color(0xFF10B981),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Share & Wipe panel
        Container(
          margin: const EdgeInsets.all(16.0),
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
                'DATA MANAGEMENT UTILITIES',
                style: TextStyle(
                  color: Color(0xFF06B6D4),
                  fontSize: 11.0,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.0,
                ),
              ),
              const SizedBox(height: 16.0),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF06B6D4),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14.0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.0),
                        ),
                      ),
                      icon: const Icon(Icons.share_outlined, size: 18.0),
                      label: const Text('EXPORT RAW LOGS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.0)),
                      onPressed: _results.isEmpty ? null : _exportLogs,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFFF43F5E), width: 1.5),
                      foregroundColor: const Color(0xFFF43F5E),
                      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12.0),
                      ),
                    ),
                    icon: const Icon(Icons.delete_sweep_outlined, size: 18.0),
                    label: const Text('WIPE', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13.0)),
                    onPressed: _results.isEmpty ? null : _clearLogs,
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'RAW METRIC ARCHIVE',
                style: TextStyle(color: Color(0xFF475569), fontWeight: FontWeight.bold, fontSize: 11.0),
              ),
              Text(
                '${_results.length} total iterations logged',
                style: const TextStyle(color: Color(0xFF64748B), fontSize: 11.0),
              ),
            ],
          ),
        ),
        const SizedBox(height: 8.0),
        // Live raw log lists
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF06B6D4)))
              : _results.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          Icon(Icons.folder_open_outlined, color: Color(0xFF334155), size: 40.0),
                          SizedBox(height: 12.0),
                          Text('No raw telemetry records in DB.', style: TextStyle(color: Color(0xFF64748B), fontSize: 13.0)),
                        ],
                      ),
                    )
                  : RefreshIndicator(
                      color: const Color(0xFF06B6D4),
                      backgroundColor: const Color(0xFF0F172A),
                      onRefresh: _loadLogs,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16.0, 4.0, 16.0, 16.0),
                        itemCount: _results.length,
                        itemBuilder: (context, index) {
                          final r = _results[index];
                          final totalLatency = r.prefillLatencyMs + r.decodeLatencyMs;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8.0),
                            padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFF131B2E).withOpacity(0.4),
                              borderRadius: BorderRadius.circular(12.0),
                              border: Border.all(color: const Color(0xFF1E293B)),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          r.modelName,
                                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13.0),
                                        ),
                                        const SizedBox(width: 8.0),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: const Color(0xFF06B6D4).withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(4),
                                          ),
                                          child: Text(
                                            r.backend,
                                            style: const TextStyle(color: Color(0xFF06B6D4), fontSize: 8.5, fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                        if (r.isWarmup) ...[
                                          const SizedBox(width: 6.0),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: const Color(0xFFF59E0B).withOpacity(0.12),
                                              borderRadius: BorderRadius.circular(4),
                                            ),
                                            child: const Text(
                                              'WARMUP',
                                              style: TextStyle(color: Color(0xFFF59E0B), fontSize: 8.5, fontWeight: FontWeight.bold),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 4.0),
                                    Text(
                                      'Iter: ${r.iteration} | Latency: ${totalLatency.toStringAsFixed(0)}ms | State: ${r.networkState}',
                                      style: const TextStyle(color: Color(0xFF64748B), fontSize: 10.5),
                                    ),
                                  ],
                                ),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${(r.totalEnergyJoules * 1000).toStringAsFixed(0)} mJ',
                                      style: const TextStyle(color: Color(0xFF10B981), fontWeight: FontWeight.bold, fontSize: 13.0),
                                    ),
                                    const SizedBox(height: 2.0),
                                    Text(
                                      r.timestamp.substring(11, 19),
                                      style: const TextStyle(color: Color(0xFF475569), fontSize: 9.5),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
        ),
      ],
    );
  }
}
