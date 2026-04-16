// lib/features/tracking/screens/session_summary_screen.dart (UPDATED with achievements)

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/models/walk_session.dart';
import '../../../core/utils/format_utils.dart';
import '../../../shared/widgets/achievement_unlock_overlay.dart';
import '../../achievements/services/achievement_service.dart';
import '../providers/tracking_provider.dart';

class SessionSummaryScreen extends ConsumerStatefulWidget {
  final WalkSession session;

  const SessionSummaryScreen({
    super.key,
    required this.session,
  });

  @override
  ConsumerState<SessionSummaryScreen> createState() =>
      _SessionSummaryScreenState();
}

class _SessionSummaryScreenState extends ConsumerState<SessionSummaryScreen>
    with TickerProviderStateMixin {
  late AnimationController _checkAnimController;
  late Animation<double> _checkAnimation;
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  bool _isPersonalBest = false;
  List<Achievement> _newAchievements = [];
  bool _isLoading = false;
  bool _achievementsShown = false;

  // lib/features/tracking/screens/session_summary_screen.dart (FINAL PRODUCTION FIXED)

  @override
  void initState() {
    super.initState();

    _checkAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _checkAnimation = CurvedAnimation(
      parent: _checkAnimController,
      curve: Curves.easeOut,
    );

    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

    _checkAnimController.forward();
    _detectPersonalBest();

    // ✅ FIX: delay provider modification safely
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _safeLoadAchievements();
    });
  }

  @override
  void dispose() {
    _checkAnimController.dispose();
    _shimmerController.dispose();
    super.dispose();
  }

  void _loadAchievements() {
    final trackingState = ref.read(trackingProvider);
    if (trackingState.newAchievements.isNotEmpty) {
      _newAchievements = trackingState.newAchievements;

      // Show achievement overlays after a short delay
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!_achievementsShown && _newAchievements.isNotEmpty) {
          _achievementsShown = true;
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              showAchievementUnlocks(context, _newAchievements);
            }
          });
        }
      });

      // Clear achievements from tracking state
      ref.read(trackingProvider.notifier).clearAchievements();
    }
  }

  Future<void> _detectPersonalBest() async {
    final user = await UserDao.getUser();
    if (user?.id == null) return;

    final allSessions = await WalkDao.getAllCompletedSessions(user!.id!);

    final otherSessions =
    allSessions.where((s) => s.id != widget.session.id).toList();

    if (otherSessions.isEmpty) {
      setState(() {
        _isPersonalBest = true;
      });
    } else {
      final maxDistance =
      otherSessions.map((s) => s.distanceM).reduce(math.max);
      setState(() {
        _isPersonalBest = widget.session.distanceM > maxDistance;
      });
    }

    if (_isPersonalBest) {
      _shimmerController.repeat();
    }
  }

  Future<void> _saveWalk() async {
    HapticFeedback.mediumImpact();
    setState(() {
      _isLoading = true;
    });

    try {
      if (!widget.session.isComplete) {
        final completedSession = widget.session.copyWith(
          isComplete: true,
          endTime: widget.session.endTime ?? DateTime.now(),
        );
        await WalkDao.insertSession(completedSession);
      }

      if (mounted) {
        context.go('/home');
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Failed to save walk. Please try again.',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }

  Future<void> _shareWalk() async {
    HapticFeedback.lightImpact();

    final distanceKm = widget.session.distanceM / 1000;
    final distanceM = widget.session.distanceM.round();
    final kcal = widget.session.caloriesKcal;
    final duration = FormatUtils.formatDuration(widget.session.durationS);

    final shareText =
        'I walked ${distanceKm.toStringAsFixed(2)} km ($distanceM m) in $duration and burned ${kcal.toStringAsFixed(0)} kcal with WalkMate! 🚶‍♂️\n\n#WalkMate #Walking #Fitness';

    await Share.share(shareText);
  }

  Future<void> _safeLoadAchievements() async {
    try {
      final trackingState = ref.read(trackingProvider);

      if (trackingState.newAchievements.isNotEmpty) {
        _newAchievements = trackingState.newAchievements;

        if (!_achievementsShown && _newAchievements.isNotEmpty) {
          _achievementsShown = true;

          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              showAchievementUnlocks(context, _newAchievements);
            }
          });
        }

        // ✅ SAFE CLEAR (delayed)
        Future.microtask(() {
          if (mounted) {
            ref.read(trackingProvider.notifier).clearAchievements();
          }
        });
      }
    } catch (e) {
      debugPrint("Achievement error: $e");
    }
  }

  void _showDiscardDialog() {
    HapticFeedback.lightImpact();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Discard this walk?',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'This walk will be permanently deleted and cannot be recovered.',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
            height: 1.5,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.of(context).pop();
              await WalkDao.deleteSession(widget.session.id);
              if (mounted) {
                context.go('/home');
              }
            },
            child: Text(
              'Discard',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _onWillPop() async {
    _showDiscardDialog();
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              children: [
                _buildAnimatedCheckmarkHeader(),
                const SizedBox(height: 20),
                _buildMainStatsCard(),
                if (_isPersonalBest) _buildPersonalBestBanner(),
                if (_newAchievements.isNotEmpty) _buildAchievementsBanner(),
                const SizedBox(height: 28),
                _buildActionButtons(),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedCheckmarkHeader() {
    return Column(
      children: [
        Center(
          child: SizedBox(
            width: 80,
            height: 80,
            child: AnimatedBuilder(
              animation: _checkAnimation,
              builder: (context, child) {
                return CustomPaint(
                  size: const Size(80, 80),
                  painter: CheckmarkPainter(
                    progress: _checkAnimation.value,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Walk Complete!',
          style: GoogleFonts.poppins(
            fontSize: 28,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 4),
        Text(
          FormatUtils.dateLabel(widget.session.startTime),
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  Widget _buildMainStatsCard() {
    final distanceKm = widget.session.distanceM / 1000;
    final distanceM = widget.session.distanceM.round();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                distanceKm.toStringAsFixed(2),
                style: GoogleFonts.poppins(
                  fontSize: 48,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  ' km',
                  style: GoogleFonts.poppins(
                    fontSize: 28,
                    fontWeight: FontWeight.w500,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '$distanceM m',
                style: GoogleFonts.poppins(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Container(
              height: 1,
              color: AppColors.primary.withOpacity(0.2),
            ),
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            childAspectRatio: 2.2,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            children: [
              _buildStatCell(
                icon: LucideIcons.flame,
                iconColor: AppColors.calories,
                value: '${widget.session.caloriesKcal.toStringAsFixed(0)} kcal',
                label: 'Calories',
              ),
              _buildStatCell(
                icon: LucideIcons.timer,
                iconColor: AppColors.amber,
                value: FormatUtils.formatDuration(widget.session.durationS),
                label: 'Duration',
              ),
              _buildStatCell(
                icon: LucideIcons.zap,
                iconColor: const Color(0xFF4A90D9),
                value: '${widget.session.avgSpeedKmh.toStringAsFixed(1)} km/h',
                label: 'Avg Speed',
              ),
              _buildStatCell(
                icon: LucideIcons.trendingUp,
                iconColor: const Color(0xFF4CAF50),
                value: '+${widget.session.elevationGainM.toStringAsFixed(0)} m',
                label: 'Elevation',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCell({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: iconColor,
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              value,
              style: GoogleFonts.poppins(
                fontSize: 16,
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
      ],
    );
  }

  Widget _buildPersonalBestBanner() {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 600),
      opacity: _isPersonalBest ? 1.0 : 0.0,
      child: AnimatedBuilder(
        animation: _shimmerAnimation,
        builder: (context, child) {
          return Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.amber.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.amber,
                width: 1,
              ),
              gradient: LinearGradient(
                begin: Alignment(_shimmerAnimation.value - 1, 0),
                end: Alignment(_shimmerAnimation.value, 0),
                colors: [
                  AppColors.amber.withOpacity(0.1),
                  AppColors.amber.withOpacity(0.2),
                  AppColors.amber.withOpacity(0.1),
                ],
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  LucideIcons.trophy,
                  size: 24,
                  color: AppColors.amber,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'New personal best!',
                        style: GoogleFonts.poppins(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: AppColors.amber,
                        ),
                      ),
                      Text(
                        'Your longest walk ever!',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildAchievementsBanner() {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: AppColors.primary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          const Icon(
            LucideIcons.award,
            size: 24,
            color: AppColors.primary,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_newAchievements.length} New Achievement${_newAchievements.length > 1 ? 's' : ''}!',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
                Text(
                  _newAchievements.map((a) => a.name).join(', '),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Column(
      children: [
        GestureDetector(
          onTap: _isLoading ? null : _saveWalk,
          child: Container(
            width: double.infinity,
            height: 52,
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
            child: Center(
              child: _isLoading
                  ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    AppColors.textPrimary,
                  ),
                ),
              )
                  : Text(
                'Save Walk',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _shareWalk,
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: AppColors.primary,
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  LucideIcons.share2,
                  size: 18,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  'Share',
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        GestureDetector(
          onTap: _showDiscardDialog,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Discard Walk',
              style: GoogleFonts.poppins(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.calories,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class CheckmarkPainter extends CustomPainter {
  final double progress;

  CheckmarkPainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 3;

    final trackPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final arcRect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(
      arcRect,
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      arcPaint,
    );

    if (progress > 0.3) {
      final checkProgress = ((progress - 0.3) / 0.7).clamp(0.0, 1.0);

      final checkPaint = Paint()
        ..color = AppColors.primary
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      final path = Path();
      path.moveTo(size.width * 0.25, size.height * 0.5);
      path.lineTo(size.width * 0.44, size.height * 0.69);
      path.lineTo(size.width * 0.75, size.height * 0.31);

      final pathMetrics = path.computeMetrics().first;
      final extractedPath = pathMetrics.extractPath(
        0,
        pathMetrics.length * checkProgress,
      );

      canvas.drawPath(extractedPath, checkPaint);
    }
  }

  @override
  bool shouldRepaint(CheckmarkPainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}