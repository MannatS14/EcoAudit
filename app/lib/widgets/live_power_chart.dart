import 'dart:math';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class LivePowerChart extends StatelessWidget {
  final List<double> dataPoints;
  final String title;
  final String unit;
  final Color chartColor;

  const LivePowerChart({
    super.key,
    required this.dataPoints,
    required this.title,
    required this.unit,
    this.chartColor = const Color(0xFF06B6D4), // Cyan default
  });

  @override
  Widget build(BuildContext context) {
    final List<FlSpot> spots = [];
    for (int i = 0; i < dataPoints.length; i++) {
      spots.add(FlSpot(i.toDouble(), dataPoints[i]));
    }

    if (spots.isEmpty) {
      spots.add(const FlSpot(0, 0));
    }

    // Determine min/max values for axis bounds
    final double minY = spots.map((s) => s.y).reduce(min);
    final double maxY = spots.map((s) => s.y).reduce(max);
    final double padding = (maxY - minY) * 0.15;
    final double paddedMin = max(0.0, minY - padding);
    final double paddedMax = maxY + (padding == 0 ? 1.0 : padding);

    return Container(
      padding: const EdgeInsets.fromLTRB(12.0, 16.0, 16.0, 8.0),
      decoration: BoxDecoration(
        color: const Color(0xFF131B2E).withOpacity(0.7),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(
          color: const Color(0xFF1E293B),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 8.0, bottom: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    color: Color(0xFF64748B),
                    fontSize: 11.0,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                Text(
                  dataPoints.isNotEmpty
                      ? '${dataPoints.last.toStringAsFixed(1)} $unit'
                      : '-- $unit',
                  style: TextStyle(
                    color: chartColor,
                    fontSize: 13.0,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 180,
            child: LineChart(
              LineChartData(
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (value) {
                    return FlLine(
                      color: const Color(0xFF1E293B).withOpacity(0.5),
                      strokeWidth: 1.0,
                    );
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 45,
                      getTitlesWidget: (value, meta) {
                        return SideTitleWidget(
                          axisSide: meta.axisSide,
                          space: 6.0,
                          child: Text(
                            value.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Color(0xFF475569),
                              fontSize: 9.0,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ),
                borderData: FlBorderData(show: false),
                minX: 0,
                maxX: max(15.0, (spots.length - 1).toDouble()),
                minY: paddedMin,
                maxY: paddedMax,
                lineBarsData: [
                  LineChartBarData(
                    spots: spots,
                    isCurved: true,
                    gradient: LinearGradient(
                      colors: [chartColor, chartColor.withOpacity(0.6)],
                    ),
                    barWidth: 2.5,
                    isStrokeCapRound: true,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      gradient: LinearGradient(
                        colors: [
                          chartColor.withOpacity(0.15),
                          chartColor.withOpacity(0.0),
                        ],
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
