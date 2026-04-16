// lib/features/stats/widgets/week_stats_widget.dart

import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/utils/format_utils.dart';
import '../providers/stats_provider.dart';

class WeekStatsWidget extends StatefulWidget {
  final WeekStats stats;
  final UserProfile? user;

  const WeekStatsWidget({
    super.key,
    required this.stats,
    this.user,
  });

  @override
  State<WeekStatsWidget> createState() => _WeekStatsWidgetState();
}

class _WeekStatsWidgetState extends State<WeekStatsWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;
  int? _touchedIndex;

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
          _buildSummaryCards(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildChart() {
    final dailyGoalKm = widget.user?.dailyGoalKm ?? 5.0;
    final maxY = [
      ...widget.stats.dailyKm,
      dailyGoalKm,
    ].reduce((a, b) => a > b ? a : b) * 1.2;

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
          return BarChart(
            BarChartData(
              alignment: BarChartAlignment.spaceAround,
              maxY: maxY > 0 ? maxY : 10,
              barTouchData: BarTouchData(
                enabled: true,
                touchTooltipData: BarTouchTooltipData(
                  getTooltipColor: (group) => AppColors.bgSurface,
                  tooltipPadding: const EdgeInsets.all(8),
                  tooltipMargin: 8,
                  getTooltipItem: (group, groupIndex, rod, rodIndex) {
                    final km = widget.stats.dailyKm[group.x];
                    final kcal = widget.stats.dailyKcal[group.x];
                    final duration = widget.stats.dailyDurationS[group.x];
                    return BarTooltipItem(
                      '${km.toStringAsFixed(2)} km\n${kcal.toStringAsFixed(0)} kcal\n${FormatUtils.formatDuration(duration)}',
                      GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                      ),
                    );
                  },
                ),
                touchCallback: (event, response) {
                  setState(() {
                    if (response?.spot != null && event is FlTapUpEvent) {
                      _touchedIndex = response!.spot!.touchedBarGroupIndex;
                    } else {
                      _touchedIndex = null;
                    }
                  });
                },
              ),
              titlesData: FlTitlesData(
                show: true,
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    getTitlesWidget: (value, meta) {
                      const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
                      return Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          days[value.toInt()],
                          style: GoogleFonts.inter(
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textMuted,
                          ),
                        ),
                      );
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
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(
                    y: dailyGoalKm,
                    color: AppColors.primary.withOpacity(0.5),
                    strokeWidth: 1,
                    dashArray: [6, 4],
                    label: HorizontalLineLabel(
                      show: true,
                      alignment: Alignment.topRight,
                      labelResolver: (line) => 'Goal',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w500,
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ],
              ),
              barGroups: List.generate(7, (index) {
                final km = widget.stats.dailyKm[index] * _animation.value;
                final isGoalMet = widget.stats.dailyKm[index] >= dailyGoalKm;
                final hasActivity = widget.stats.dailyKm[index] > 0;

                return BarChartGroupData(
                  x: index,
                  barRods: [
                    BarChartRodData(
                      toY: km,
                      width: 18,
                      borderRadius: BorderRadius.circular(4),
                      color: isGoalMet
                          ? AppColors.primary
                          : hasActivity
                          ? AppColors.primary.withOpacity(0.4)
                          : AppColors.bgSurface,
                    ),
                  ],
                );
              }),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSummaryCards() {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.6,
      children: [
        _buildSummaryCard(
          value: widget.stats.totalKm.toStringAsFixed(1),
          label: 'Total km this week',
        ),
        _buildSummaryCard(
          value: widget.stats.totalKcal.toStringAsFixed(0),
          label: 'Total kcal',
        ),
        _buildSummaryCard(
          value: '${widget.stats.activeDays}/7',
          label: 'Active days',
        ),
        _buildSummaryCard(
          value: widget.stats.avgDailyKm.toStringAsFixed(1),
          label: 'Avg daily km',
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}