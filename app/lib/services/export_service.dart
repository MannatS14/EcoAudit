import 'dart:convert';
import 'dart:io';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import '../models/benchmark_result.dart';

class ExportService {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  static Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'eco_audit.db');

    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE benchmark_results (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            test_id TEXT NOT NULL,
            model_name TEXT NOT NULL,
            backend TEXT NOT NULL,
            iteration INTEGER NOT NULL,
            network_state TEXT NOT NULL,
            prefill_latency_ms REAL NOT NULL,
            decode_latency_ms REAL NOT NULL,
            total_tokens INTEGER NOT NULL,
            avg_voltage_mv REAL NOT NULL,
            avg_current_ua REAL NOT NULL,
            total_energy_joules REAL NOT NULL,
            carbon_gco2e REAL NOT NULL,
            timestamp TEXT NOT NULL,
            is_warmup INTEGER NOT NULL
          )
        ''');
      },
    );
  }

  static Future<void> saveResult(BenchmarkResult result) async {
    final db = await database;
    await db.insert(
      'benchmark_results',
      result.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  static Future<List<BenchmarkResult>> getAllResults() async {
    final db = await database;
    final List<Map<String, dynamic>> maps = await db.query(
      'benchmark_results',
      orderBy: 'timestamp DESC',
    );
    return List.generate(maps.length, (i) => BenchmarkResult.fromMap(maps[i]));
  }

  static Future<void> clearDatabase() async {
    final db = await database;
    await db.delete('benchmark_results');
  }

  /// Exports all results from SQLite to separate CSV/JSON files grouped by test sweep, then shares them.
  static Future<void> exportAndShareLogs() async {
    final results = await getAllResults();
    if (results.isEmpty) {
      throw Exception('No benchmark results to export.');
    }

    final directory = await getTemporaryDirectory();
    final List<XFile> filesToShare = [];

    // Group results by unique test_id
    final Map<String, List<BenchmarkResult>> groupedResults = {};
    for (final r in results) {
      groupedResults.putIfAbsent(r.testId, () => []).add(r);
    }

    for (final entry in groupedResults.entries) {
      final testId = entry.key;
      final sweepResults = entry.value;
      if (sweepResults.isEmpty) continue;

      // Extract model and network name from the first entry of the sweep
      final first = sweepResults.first;
      final safeModel = first.modelName.replaceAll(RegExp(r'[^a-zA-Z0-9.\-]'), '_');
      final safeNetwork = first.networkState.replaceAll(RegExp(r'[^a-zA-Z0-9.\-]'), '_');
      
      // 1. Generate CSV file for this sweep
      final csvPath = p.join(directory.path, 'eco_audit_${safeModel}_${safeNetwork}_$testId.csv');
      final csvFile = File(csvPath);
      final csvBuffer = StringBuffer();
      csvBuffer.writeln(
        'test_id,model_name,backend,iteration,network_state,prefill_latency_ms,decode_latency_ms,total_tokens,avg_voltage_mv,avg_current_ua,total_energy_joules,carbon_gco2e,timestamp,is_warmup'
      );
      for (final r in sweepResults) {
        csvBuffer.writeln(
          '${r.testId},${r.modelName},${r.backend},${r.iteration},${r.networkState},${r.prefillLatencyMs},${r.decodeLatencyMs},${r.totalTokens},${r.avgVoltageMv},${r.avgCurrentUa},${r.totalEnergyJoules},${r.carbonGco2e},${r.timestamp},${r.isWarmup ? 1 : 0}'
        );
      }
      await csvFile.writeAsString(csvBuffer.toString());
      filesToShare.add(XFile(csvPath));

      // 2. Generate JSON file for this sweep
      final jsonPath = p.join(directory.path, 'eco_audit_${safeModel}_${safeNetwork}_$testId.json');
      final jsonFile = File(jsonPath);
      final jsonList = sweepResults.map((r) => r.toMap()).toList();
      await jsonFile.writeAsString(jsonEncode(jsonList));
      filesToShare.add(XFile(jsonPath));
    }

    // 3. Share all generated files using share_plus
    if (filesToShare.isNotEmpty) {
      await Share.shareXFiles(
        filesToShare,
        text: 'Eco-Audit Local SLM Inference Benchmarking Logs',
      );
    }
  }
}
