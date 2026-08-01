import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/benchmark_runner.dart';
import 'test_runner_tab.dart';
import 'noise_monitor_tab.dart';
import 'sustainability_card_tab.dart';
import 'log_exporter_tab.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final BenchmarkRunner _runner = BenchmarkRunner();

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F19), // Deep Slate body background
        appBar: AppBar(
          backgroundColor: const Color(0xFF0F172A),
          elevation: 0,
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ECO-AUDIT',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 18.0,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                ),
              ),
              const SizedBox(height: 2.0),
              Text(
                'QMUL MSc Edge AI Sustainability Suite',
                style: GoogleFonts.inter(
                  color: const Color(0xFF06B6D4), // Cyan subtext
                  fontSize: 9.0,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                ),
              ),
            ],
          ),
          bottom: TabBar(
            indicatorColor: const Color(0xFF10B981), // Neon Green selector
            labelColor: const Color(0xFF10B981),
            unselectedLabelColor: const Color(0xFF475569),
            indicatorSize: TabBarIndicatorSize.tab,
            labelStyle: GoogleFonts.inter(
              fontSize: 10.0,
              fontWeight: FontWeight.bold,
            ),
            tabs: const [
              Tab(icon: Icon(Icons.play_arrow_outlined, size: 20), text: 'Runner'),
              Tab(icon: Icon(Icons.bar_chart_outlined, size: 20), text: 'Noise'),
              Tab(icon: Icon(Icons.assignment_turned_in_outlined, size: 20), text: 'Compliance'),
              Tab(icon: Icon(Icons.storage_outlined, size: 20), text: 'Logs'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            TestRunnerTab(runner: _runner),
            const NoiseMonitorTab(),
            const SustainabilityCardTab(),
            const LogExporterTab(),
          ],
        ),
      ),
    );
  }
}
