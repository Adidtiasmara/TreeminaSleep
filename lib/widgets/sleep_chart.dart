import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import '../utils/sleep_calculator.dart';

class SleepChartPoint {
  final String label;
  final int durationMinutes;
  final String? detail;

  const SleepChartPoint({
    required this.label,
    required this.durationMinutes,
    this.detail,
  });
}

class SleepChart extends StatelessWidget {
  final List<SleepChartPoint> points;
  final bool isDark;

  const SleepChart({
    super.key,
    required this.points,
    required this.isDark,
  });

  Color _barColor(double hours) {
    if (hours < 7) {
      return isDark ? AppColors.badSleepDark : AppColors.badSleepLight;
    }
    if (hours <= 8) {
      return isDark
          ? AppColors.excellentSleepDark
          : AppColors.excellentSleepLight;
    }
    return isDark ? AppColors.overSleepDark : AppColors.overSleepLight;
  }

  @override
  Widget build(BuildContext context) {
    if (points.isEmpty) return const SizedBox.shrink();

    final axisColor = isDark
        ? AppColors.textSecondaryDark.withOpacity(.78)
        : AppColors.textSecondaryLight;
    final gridColor = isDark
        ? Colors.white.withOpacity(.10)
        : AppColors.dividerLight.withOpacity(.75);
    final maxHours = points.fold<double>(
      0,
      (maxValue, point) => math.max(
        maxValue,
        SleepCalculator.durationInHours(point.durationMinutes),
      ),
    );
    final maxY = math.max(12, (maxHours.ceil() + 1).clamp(12, 24)).toDouble();
    final showSparseLabels = points.length > 14;

    return BarChart(
      BarChartData(
        minY: 0,
        maxY: maxY,
        alignment: BarChartAlignment.spaceAround,
        groupsSpace: showSparseLabels ? 2 : 8,
        barTouchData: BarTouchData(
          enabled: true,
          touchTooltipData: BarTouchTooltipData(
            getTooltipColor: (group) => AppColors.inkDark,
            tooltipRoundedRadius: 12,
            getTooltipItem: (group, groupIndex, rod, rodIndex) {
              final point = points[group.x.toInt()];
              final detail = point.detail ?? 'Tidak ada sesi';
              final duration = point.durationMinutes == 0
                  ? 'Belum ada data'
                  : SleepCalculator.formatDuration(point.durationMinutes);
              return BarTooltipItem(
                '${point.label}\n$detail\n$duration',
                const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              );
            },
          ),
        ),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          horizontalInterval: 4,
          getDrawingHorizontalLine: (value) =>
              FlLine(color: gridColor, strokeWidth: 1),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              interval: 4,
              reservedSize: 24,
              getTitlesWidget: (value, meta) => Text(
                '${value.toInt()}h',
                style: TextStyle(color: axisColor, fontSize: 9),
              ),
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 24,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= points.length) {
                  return const SizedBox.shrink();
                }
                if (showSparseLabels &&
                    index % 5 != 0 &&
                    index != points.length - 1) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Text(
                    points[index].label,
                    style: TextStyle(color: axisColor, fontSize: 9),
                  ),
                );
              },
            ),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
        ),
        barGroups: points.asMap().entries.map((entry) {
          final hours = SleepCalculator.durationInHours(
            entry.value.durationMinutes,
          );
          return BarChartGroupData(
            x: entry.key,
            barRods: [
              BarChartRodData(
                toY: hours,
                width: showSparseLabels ? 7 : 18,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(5),
                ),
                color: hours == 0
                    ? Colors.white.withOpacity(.12)
                    : _barColor(hours),
              ),
            ],
          );
        }).toList(),
      ),
    );
  }
}
