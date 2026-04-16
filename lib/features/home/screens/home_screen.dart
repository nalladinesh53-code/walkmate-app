// lib/features/home/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/models/walk_session.dart';
import '../../../core/utils/format_utils.dart';
import '../../../shared/services/battery_optimization_service.dart' show BatteryOptimizationService;
import '../../../shared/widgets/custom_bottom_nav.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/ring_progress_painter.dart';
import '../providers/home_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with TickerProviderStateMixin {
  late AnimationController _ringAnimController;
  late Animation<double> _ringAnimation;
  late AnimationController _shimmerController;

  @override
  void initState() {
    super.initState();
    _ringAnimController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _ringAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _ringAnimController,
        curve: Curves.easeOut,
      ),
    );

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _ringAnimController.forward();
  }

  @override
  void dispose() {
    _ringAnimController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeProvider);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: state.isLoading
                  ? _buildShimmerLoading()
                  : state.error != null
                  ? _buildErrorState(state.error!)
                  : _buildContent(state),
            ),
            CustomBottomNav(
              currentIndex: 0,
              onTap: (index) => _onNavTap(index),
            ),
          ],
        ),
      ),
    );
  }

  void _onNavTap(int index) {
    HapticFeedback.lightImpact();
    switch (index) {
      case 0:
        break;
      case 1:
        context.go('/history');
        break;
      case 2:
        context.go('/stats');
        break;
      case 3:
        context.go('/profile');
        break;
    }
  }

  Widget _buildContent(HomeState state) {
    final now = DateTime.now();
    final dateStr = DateFormat('EEEE, d MMMM').format(now);
    final userName = state.user?.name ?? 'Walker';
    final distanceKm = state.todayDistanceM / 1000;
    final distanceM = state.todayDistanceM.round();
    final goalKm = state.user?.dailyGoalKm ?? 5.0;
    final durationS = state.todayDurationS.toInt();
    final avgSpeedKmh = durationS > 0
        ? (state.todayDistanceM / 1000) / (durationS / 3600)
        : 0.0;

    return RefreshIndicator(
      onRefresh: () async {
        await ref.read(homeProvider.notifier).refresh();
        _ringAnimController.forward(from: 0);
      },
      color: AppColors.primary,
      backgroundColor: AppColors.bgCard,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildTopBar(userName, dateStr, state.currentStreak),
            const SizedBox(height: 24),
            _buildProgressRing(distanceKm, distanceM, goalKm, state.progressRatio),
            const SizedBox(height: 20),
            _buildMetricCards(
              state.todayCaloriesKcal,
              durationS,
              avgSpeedKmh,
            ),
            const SizedBox(height: 24),
            _buildStartWalkButton(),
            const SizedBox(height: 28),
            _buildRecentWalksSection(state.recentSessions),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(String name, String dateStr, int streak) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_getGreeting()}, $name!',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                dateStr,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: AppColors.primary.withOpacity(0.3),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                LucideIcons.flame,
                size: 16,
                color: AppColors.amber,
              ),
              const SizedBox(width: 4),
              Text(
                '$streak days',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProgressRing(
      double distanceKm,
      int distanceM,
      double goalKm,
      double progressRatio,
      ) {
    return Center(
      child: Column(
        children: [
          AnimatedBuilder(
            animation: _ringAnimation,
            builder: (context, child) {
              return SizedBox(
                width: 200,
                height: 200,
                child: Stack(
                  children: [
                    CustomPaint(
                      size: const Size(200, 200),
                      painter: RingProgressPainter(
                        progress: _ringAnimation.value * progressRatio,
                        strokeWidth: 14,
                        trackColor: const Color(0xFF1A2744),
                        progressColor: AppColors.primary,
                      ),
                    ),
                    Positioned.fill(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              distanceKm.toStringAsFixed(2),
                              style: GoogleFonts.poppins(
                                fontSize: 40,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                            Text(
                              'km today',
                              style: GoogleFonts.inter(
                                fontSize: 13,
                                fontWeight: FontWeight.w400,
                                color: AppColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 8),
          Text(
            '${NumberFormat('#,###').format(distanceM)} m',
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'goal ${goalKm.toStringAsFixed(0)} km',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricCards(
      double calories,
      int durationS,
      double avgSpeed,
      ) {
    return Row(
      children: [
        MetricCard(
          icon: LucideIcons.flame,
          iconColor: AppColors.calories,
          value: calories.toStringAsFixed(0),
          label: 'Calories',
        ),
        const SizedBox(width: 8),
        MetricCard(
          icon: LucideIcons.timer,
          iconColor: AppColors.amber,
          value: FormatUtils.formatDuration(durationS),
          label: 'Active Time',
        ),
        const SizedBox(width: 8),
        MetricCard(
          icon: LucideIcons.zap,
          iconColor: const Color(0xFF4A90D9),
          value: avgSpeed.toStringAsFixed(1),
          label: 'Avg Speed',
        ),
      ],
    );
  }

  Widget _buildStartWalkButton() {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.mediumImpact();

        try {
          // 🔥 STEP 1: Check battery optimization
          final isIgnored =
          await BatteryOptimizationService.isIgnoringOptimizations();

          if (!isIgnored) {
            await BatteryOptimizationService.requestDisable(context);
          }

          // 🔥 STEP 2: Navigate safely
          if (mounted) {
            context.go('/tracking');
          }
        } catch (e) {
          debugPrint("Start walk error: $e");

          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  "Something went wrong. Please try again.",
                  style: GoogleFonts.inter(color: AppColors.textPrimary),
                ),
                backgroundColor: AppColors.error,
              ),
            );
          }
        }
      },
      child: Container(
        width: double.infinity,
        height: 56,
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.primaryGradient,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.3),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.play,
              size: 20,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 12),
            Text(
              'Start Walk',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentWalksSection(List<WalkSession> sessions) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent walks',
              style: GoogleFonts.poppins(
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                context.go('/history');
              },
              child: Text(
                'See all',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (sessions.isEmpty)
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'No walks yet. Start your first walk!',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          )
        else
          Column(
            children: sessions
                .map((session) => _buildWalkSessionCard(session))
                .toList(),
          ),
      ],
    );
  }

  Widget _buildWalkSessionCard(WalkSession session) {
    final distanceKm = session.distanceM / 1000;
    final dateStr = FormatUtils.dateLabel(session.startTime);
    final timeStr = FormatUtils.timeLabel(session.startTime);
    final durationStr = FormatUtils.formatDuration(session.durationS);

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.go('/session-summary', extra: session);
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: AppColors.primaryGradient,
                ),
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.mapPin,
                  size: 18,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${distanceKm.toStringAsFixed(2)} km',
                    style: GoogleFonts.poppins(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '$dateStr · $timeStr',
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${session.caloriesKcal.toStringAsFixed(0)} kcal',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: AppColors.calories,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  durationStr,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            const Icon(
              LucideIcons.chevronRight,
              size: 16,
              color: AppColors.textMuted,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerLoading() {
    return AnimatedBuilder(
      animation: _shimmerController,
      builder: (context, child) {
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildShimmerBox(180, 24),
                      const SizedBox(height: 8),
                      _buildShimmerBox(120, 14),
                    ],
                  ),
                  _buildShimmerBox(80, 32, borderRadius: 20),
                ],
              ),
              const SizedBox(height: 24),
              Center(child: _buildShimmerBox(200, 200, borderRadius: 100)),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(child: _buildShimmerBox(double.infinity, 80, borderRadius: 16)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildShimmerBox(double.infinity, 80, borderRadius: 16)),
                  const SizedBox(width: 8),
                  Expanded(child: _buildShimmerBox(double.infinity, 80, borderRadius: 16)),
                ],
              ),
              const SizedBox(height: 24),
              _buildShimmerBox(double.infinity, 56, borderRadius: 16),
              const SizedBox(height: 28),
              _buildShimmerBox(150, 20),
              const SizedBox(height: 16),
              _buildShimmerBox(double.infinity, 68, borderRadius: 14),
              const SizedBox(height: 10),
              _buildShimmerBox(double.infinity, 68, borderRadius: 14),
            ],
          ),
        );
      },
    );
  }

  Widget _buildShimmerBox(double width, double height, {double borderRadius = 8}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.bgCard,
            AppColors.bgSurface.withOpacity(0.5),
            AppColors.bgCard,
          ],
          stops: [
            0.0,
            _shimmerController.value,
            1.0,
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              LucideIcons.alertCircle,
              size: 48,
              color: AppColors.error,
            ),
            const SizedBox(height: 16),
            Text(
              error,
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                ref.read(homeProvider.notifier).refresh();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: AppColors.primaryGradient,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Retry',
                  style: GoogleFonts.poppins(
                    fontSize: 14,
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
}