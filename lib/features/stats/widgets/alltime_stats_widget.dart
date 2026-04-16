// lib/features/stats/widgets/alltime_stats_widget.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/utils/format_utils.dart';
import '../providers/stats_provider.dart';

class AllTimeStatsWidget extends StatefulWidget {
  final AllTimeStats stats;

  const AllTimeStatsWidget({
    super.key,
    required this.stats,
  });

  @override
  State<AllTimeStatsWidget> createState() => _AllTimeStatsWidgetState();
}

class _AllTimeStatsWidgetState extends State<AllTimeStatsWidget>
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
    if (widget.stats.totalSessions == 0) {
      return _buildEmptyState(context);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          _buildTotalHero(),
          const SizedBox(height: 20),
          _buildTotalsRow(),
          const SizedBox(height: 20),
          _buildRecordsSection(),
          const SizedBox(height: 20),
          _buildStreakHeatmap(),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CustomPaint(
              size: const Size(200, 200),
              painter: WalkingFigurePainter(),
            ),
            const SizedBox(height: 24),
            Text(
              'Start your first walk',
              style: GoogleFonts.poppins(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your statistics will appear here after your first walk',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () {
                HapticFeedback.mediumImpact();
                context.go('/tracking');
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withOpacity(0.3),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  'Start Walking',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTotalHero() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _animation,
            builder: (context, child) {
              final animatedValue = widget.stats.totalKm * _animation.value;
              return Text(
                animatedValue.toStringAsFixed(1),
                style: GoogleFonts.poppins(
                  fontSize: 52,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                  height: 1,
                ),
              );
            },
          ),
          const SizedBox(height: 4),
          Text(
            'km walked total',
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTotalsRow() {
    return Row(
      children: [
        Expanded(
          child: _buildTotalCard(
            icon: LucideIcons.flame,
            iconColor: AppColors.calories,
            value: widget.stats.totalKcal.toStringAsFixed(0),
            label: 'kcal',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTotalCard(
            icon: LucideIcons.timer,
            iconColor: AppColors.amber,
            value: widget.stats.totalHours.toStringAsFixed(1),
            label: 'hours',
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildTotalCard(
            icon: LucideIcons.footprints,
            iconColor: const Color(0xFF4A90D9),
            value: widget.stats.totalSessions.toString(),
            label: 'walks',
          ),
        ),
      ],
    );
  }

  Widget _buildTotalCard({
    required IconData icon,
    required Color iconColor,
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
        children: [
          Icon(
            icon,
            size: 20,
            color: iconColor,
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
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

  Widget _buildRecordsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personal Records',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.5,
          children: [
            _buildRecordCard(
              icon: LucideIcons.mapPin,
              label: 'Longest Walk',
              value: '${(widget.stats.longestWalkM / 1000).toStringAsFixed(2)} km',
              date: widget.stats.longestWalkSession != null
                  ? FormatUtils.shortDateLabel(widget.stats.longestWalkSession!.startTime)
                  : '',
            ),
            _buildRecordCard(
              icon: LucideIcons.zap,
              label: 'Fastest Speed',
              value: '${widget.stats.fastestSpeedKmh.toStringAsFixed(1)} km/h',
              date: widget.stats.fastestSpeedSession != null
                  ? FormatUtils.shortDateLabel(widget.stats.fastestSpeedSession!.startTime)
                  : '',
            ),
            _buildRecordCard(
              icon: LucideIcons.flame,
              label: 'Most Calories',
              value: '${widget.stats.maxCalories.toStringAsFixed(0)} kcal',
              date: widget.stats.maxCaloriesSession != null
                  ? FormatUtils.shortDateLabel(widget.stats.maxCaloriesSession!.startTime)
                  : '',
            ),
            _buildRecordCard(
              icon: LucideIcons.trophy,
              label: 'Best Streak',
              value: '${widget.stats.bestStreak} days',
              date: '',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRecordCard({
    required IconData icon,
    required String label,
    required String value,
    required String date,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: GoogleFonts.poppins(
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
              if (date.isNotEmpty)
                Text(
                  date,
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted.withOpacity(0.7),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStreakHeatmap() {
    const days = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Activity',
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: days
              .map((day) => SizedBox(
            width: 32,
            child: Text(
              day,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ))
              .toList(),
        ),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 7,
            childAspectRatio: 1.0,
            mainAxisSpacing: 3,
            crossAxisSpacing: 3,
          ),
          itemCount: 84,
          itemBuilder: (context, index) {
            final km = widget.stats.last84DaysKm[index];
            return AnimatedBuilder(
              animation: _animation,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: _getHeatmapColor(km * _animation.value),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              'Less',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: AppColors.bgSurface,
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: AppColors.primary.withOpacity(0.2),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: AppColors.primary.withOpacity(0.5),
              ),
            ),
            const SizedBox(width: 2),
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(2),
                color: AppColors.primary.withOpacity(0.9),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              'More',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Color _getHeatmapColor(double km) {
    if (km == 0) {
      return AppColors.bgSurface;
    } else if (km < 2) {
      return AppColors.primary.withOpacity(0.2);
    } else if (km < 5) {
      return AppColors.primary.withOpacity(0.5);
    } else {
      return AppColors.primary.withOpacity(0.9);
    }
  }
}

class WalkingFigurePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Head
    canvas.drawCircle(
      Offset(centerX, centerY - 50),
      15,
      paint,
    );

    // Body
    final bodyPath = Path();
    bodyPath.moveTo(centerX, centerY - 35);
    bodyPath.lineTo(centerX, centerY + 10);
    canvas.drawPath(bodyPath, paint);

    // Left arm
    final leftArmPath = Path();
    leftArmPath.moveTo(centerX, centerY - 25);
    leftArmPath.lineTo(centerX - 25, centerY - 5);
    canvas.drawPath(leftArmPath, paint);

    // Right arm (raised)
    final rightArmPath = Path();
    rightArmPath.moveTo(centerX, centerY - 25);
    rightArmPath.lineTo(centerX + 25, centerY - 40);
    canvas.drawPath(rightArmPath, paint);

    // Left leg
    final leftLegPath = Path();
    leftLegPath.moveTo(centerX, centerY + 10);
    leftLegPath.lineTo(centerX - 20, centerY + 50);
    canvas.drawPath(leftLegPath, paint);

    // Right leg (stepping)
    final rightLegPath = Path();
    rightLegPath.moveTo(centerX, centerY + 10);
    rightLegPath.lineTo(centerX + 25, centerY + 45);
    canvas.drawPath(rightLegPath, paint);

    // Ground line
    final groundPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;

    canvas.drawLine(
      Offset(centerX - 50, centerY + 55),
      Offset(centerX + 50, centerY + 55),
      groundPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}