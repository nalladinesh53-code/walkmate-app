// lib/features/stats/widgets/month_stats_widget.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/models/user_profile.dart';
import '../providers/stats_provider.dart';

class MonthStatsWidget extends StatefulWidget {
  final MonthStats stats;
  final UserProfile? user;

  const MonthStatsWidget({
    super.key,
    required this.stats,
    this.user,
  });

  @override
  State<MonthStatsWidget> createState() => _MonthStatsWidgetState();
}

class _MonthStatsWidgetState extends State<MonthStatsWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _buildChart(),
          const SizedBox(height: 20),
          _buildMonthlyGoalBar(),
          const SizedBox(height: 20),
          _buildRecordsRow(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildChart() {
    final dailyKm = widget.stats.dailyKm;
    final maxY = dailyKm.isNotEmpty
        ? dailyKm.reduce((a, b) => a > b ? a : b) * 1.3
        : 10.0;
    final maxValueIndex = dailyKm.indexOf(dailyKm.reduce((a, b) => a > b ? a : b));

    final spots = <FlSpot>[];
    for (int i = 0; i < dailyKm.length; i++) {
      spots.add(FlSpot(i.toDouble(), dailyKm[i] * _animation.value));
    }

    return Container(
      height: 220,
      padding: const EdgeInsets.fromLTRB(8, 16, 16, 8),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(16),
      ),
      child: AnimatedBuilder(
        animation: _animation,
        builder: (context, child) {
          return LineChart(
            LineChartData(
              minY: 0,
              maxY: maxY > 0 ? maxY : 10,
              lineTouchData: LineTouchData(
                enabled: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipColor: (spot) => AppColors.bgSurface,
                  tooltipPadding: const EdgeInsets.all(8),
                  getTooltipItems: (spots) {
                    return spots.map((spot) {
                      return LineTooltipItem(
                        'Day ${spot.x.toInt() + 1}\n${spot.y.toStringAsFixed(2)} km',
                        GoogleFonts.inter(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      );
                    }).toList();
                  },
                ),
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    interval: 5,
                    getTitlesWidget: (value, meta) {
                      final day = value.toInt() + 1;
                      if (day == 1 || day == 5 || day == 10 || day == 15 || day == 20 || day == 25 || day == 30) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            day.toString(),
                            style: GoogleFonts.inter(
                              fontSize: 10,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                            ),
                          ),
                        );
                      }
                      return const SizedBox.shrink();
                    },
                    reservedSize: 28,
                  ),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 32,
                    interval: maxY > 0 ? maxY / 4 : 2.5,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toStringAsFixed(1),
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textMuted,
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
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: maxY > 0 ? maxY / 4 : 2.5,
                getDrawingHorizontalLine: (value) {
                  return FlLine(
                    color: AppColors.textMuted.withOpacity(0.1),
                    strokeWidth: 1,
                  );
                },
              ),
              borderData: FlBorderData(show: false),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: AppColors.primary,
                  barWidth: 2,
                  isStrokeCapRound: true,
                  dotData: FlDotData(
                    show: true,
                    checkToShowDot: (spot, barData) {
                      return spot.x.toInt() == maxValueIndex && dailyKm[maxValueIndex] > 0;
                    },
                    getDotPainter: (spot, percent, bar, index) {
                      return FlDotCirclePainter(
                        radius: 4,
                        color: AppColors.primary,
                        strokeWidth: 2,
                        strokeColor: AppColors.textPrimary,
                      );
                    },
                  ),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      colors: [
                        AppColors.primary.withOpacity(0.3),
                        AppColors.primary.withOpacity(0.0),
                      ],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildMonthlyGoalBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${widget.stats.totalKm.toStringAsFixed(1)} / ${widget.stats.monthGoalKm.toStringAsFixed(0)} km this month',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              Text(
                '${(widget.stats.goalProgress * 100).toStringAsFixed(0)}%',
                style: GoogleFonts.poppins(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, constraints) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: AnimatedBuilder(
                  animation: _animation,
                  builder: (context, child) {
                    return Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 800),
                          width: constraints.maxWidth * widget.stats.goalProgress * _animation.value,
                          height: 10,
                          decoration: const BoxDecoration(
                            gradient: LinearGradient(
                              colors: AppColors.primaryGradient,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Container(
                            height: 10,
                            color: AppColors.bgSurface,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildRecordsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildRecordCard(
            label: 'Best day',
            value: widget.stats.bestDay != '-'
                ? '${widget.stats.bestDayKm.toStringAsFixed(1)} km'
                : '-',
            subLabel: widget.stats.bestDay != '-' ? 'Day ${widget.stats.bestDay}' : '',
            color: AppColors.primary,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildRecordCard(
            label: 'Worst active',
            value: widget.stats.worstDay != '-'
                ? '${widget.stats.worstDayKm.toStringAsFixed(1)} km'
                : '-',
            subLabel: widget.stats.worstDay != '-' ? 'Day ${widget.stats.worstDay}' : '',
            color: AppColors.amber,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildRecordCard(
            label: 'Active days',
            value: '${widget.stats.activeDays}',
            subLabel: 'of ${widget.stats.daysInMonth}',
            color: AppColors.success,
          ),
        ),
      ],
    );
  }

  Widget _buildRecordCard({
    required String label,
    required String value,
    required String subLabel,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 10,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
          if (subLabel.isNotEmpty)
            Text(
              subLabel,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
        ],
      ),
    );
  }
}