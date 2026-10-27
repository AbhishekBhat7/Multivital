import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../constants/colors.dart';
import '../services/bluetooth_service.dart';
import '../utils/helpers.dart';

class LiveChart extends StatelessWidget {
  final List<LivePoint> data;

  const LiveChart({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    if (data.isEmpty) return const SizedBox.shrink();

    final firstTime = data.first.time.millisecondsSinceEpoch.toDouble();

    final spots = data
        .map((p) => FlSpot(
              (p.time.millisecondsSinceEpoch.toDouble() - firstTime) / 1000.0,
              p.value,
            ))
        .toList();

    final values = data.map((e) => e.value);
    final rawMinY = values.reduce((a, b) => a < b ? a : b);
    final rawMaxY = values.reduce((a, b) => a > b ? a : b);
    final minY = rawMinY - 10;
    final maxY = rawMaxY == rawMinY ? rawMinY + 20 : rawMaxY + 10;

    final minX = spots.first.x;
    final maxX = spots.last.x <= minX ? minX + 1.0 : spots.last.x;
    final interval = ((maxX - minX) / 4).clamp(1.0, double.infinity);

    return RepaintBoundary(
      child: LineChart(
        LineChartData(
          minY: minY,
          maxY: maxY,
          minX: minX,
          maxX: maxX,
          gridData: const FlGridData(
            show: true,
            drawVerticalLine: true,
            drawHorizontalLine: true,
          ),
          borderData: FlBorderData(show: false),
          titlesData: FlTitlesData(
            rightTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            topTitles: const AxisTitles(
              sideTitles: SideTitles(showTitles: false),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 36,
                getTitlesWidget: (value, meta) => Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 26,
                interval: interval,
                getTitlesWidget: (value, meta) {
                  final t = data.first.time
                      .add(Duration(seconds: value.toInt()));
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      Helpers.formatTime(t),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              isCurved: false, // Disabling cubic spline makes rendering butter-smooth and prevents lag!
              color: AppColors.chartLine,
              barWidth: 2,
              dotData: const FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                color: AppColors.chartFill,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
