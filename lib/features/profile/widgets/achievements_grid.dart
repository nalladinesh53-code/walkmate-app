// lib/features/profile/widgets/achievements_grid.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/constants/app_colors.dart';
import '../../achievements/services/achievement_service.dart';

class AchievementsGrid extends StatelessWidget {
  final List<String> unlockedIds;
  final Map<String, DateTime>? unlockDates;

  const AchievementsGrid({
    super.key,
    required this.unlockedIds,
    this.unlockDates,
  });

  @override
  Widget build(BuildContext context) {
    final allAchievements = Achievement.all;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: allAchievements.length,
      itemBuilder: (context, index) {
        final achievement = allAchievements[index];
        final isUnlocked = unlockedIds.contains(achievement.id);
        final unlockDate = unlockDates?[achievement.id];
        final isRecentlyUnlocked = unlockDate != null &&
            DateTime.now().difference(unlockDate).inHours < 24;

        return GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            _showAchievementDetail(
              context,
              achievement,
              isUnlocked,
              unlockDate,
            );
          },
          child: isRecentlyUnlocked
              ? _ShimmerAchievementCell(achievement: achievement)
              : _AchievementCell(
            achievement: achievement,
            isUnlocked: isUnlocked,
          ),
        );
      },
    );
  }

  void _showAchievementDetail(
      BuildContext context,
      Achievement achievement,
      bool isUnlocked,
      DateTime? unlockDate,
      ) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) => _AchievementDetailSheet(
        achievement: achievement,
        isUnlocked: isUnlocked,
        unlockDate: unlockDate,
      ),
    );
  }
}

class _AchievementCell extends StatelessWidget {
  final Achievement achievement;
  final bool isUnlocked;

  const _AchievementCell({
    required this.achievement,
    required this.isUnlocked,
  });

  @override
  Widget build(BuildContext context) {
    if (isUnlocked) {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.primary,
            width: 1,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              achievement.icon,
              size: 28,
              color: AppColors.primary,
            ),
            const SizedBox(height: 6),
            Text(
              achievement.name,
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.primary,
              ),
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    } else {
      return Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.textMuted.withOpacity(0.3),
            width: 0.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.matrix(<double>[
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0.2126, 0.7152, 0.0722, 0, 0,
                0, 0, 0, 1, 0,
              ]),
              child: Icon(
                achievement.icon,
                size: 28,
                color: AppColors.textMuted,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '???',
              style: GoogleFonts.inter(
                fontSize: 10,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }
  }
}

class _ShimmerAchievementCell extends StatefulWidget {
  final Achievement achievement;

  const _ShimmerAchievementCell({required this.achievement});

  @override
  State<_ShimmerAchievementCell> createState() => _ShimmerAchievementCellState();
}

class _ShimmerAchievementCellState extends State<_ShimmerAchievementCell>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();

    _animation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: AppColors.primary,
              width: 1.5,
            ),
            gradient: LinearGradient(
              begin: Alignment(_animation.value - 1, 0),
              end: Alignment(_animation.value, 0),
              colors: [
                AppColors.bgCard,
                AppColors.primary.withOpacity(0.2),
                AppColors.bgCard,
              ],
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.achievement.icon,
                size: 28,
                color: AppColors.primary,
              ),
              const SizedBox(height: 6),
              Text(
                widget.achievement.name,
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AchievementDetailSheet extends StatelessWidget {
  final Achievement achievement;
  final bool isUnlocked;
  final DateTime? unlockDate;

  const _AchievementDetailSheet({
    required this.achievement,
    required this.isUnlocked,
    this.unlockDate,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(20),
        ),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textMuted.withOpacity(0.3),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: isUnlocked
                  ? const LinearGradient(colors: AppColors.primaryGradient)
                  : null,
              color: isUnlocked ? null : AppColors.bgSurface,
            ),
            child: Center(
              child: isUnlocked
                  ? Icon(
                achievement.icon,
                size: 40,
                color: AppColors.textPrimary,
              )
                  : ColorFiltered(
                colorFilter: const ColorFilter.matrix(<double>[
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0.2126, 0.7152, 0.0722, 0, 0,
                  0, 0, 0, 1, 0,
                ]),
                child: Icon(
                  achievement.icon,
                  size: 40,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            achievement.name,
            style: GoogleFonts.poppins(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: isUnlocked ? AppColors.textPrimary : AppColors.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            achievement.description,
            style: GoogleFonts.inter(
              fontSize: 14,
              fontWeight: FontWeight.w400,
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (isUnlocked)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                unlockDate != null
                    ? 'Unlocked ${_formatDate(unlockDate!)}'
                    : 'Unlocked',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            )
          else
            Text(
              'Complete the challenge to unlock',
              style: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}, ${date.year}';
  }
}