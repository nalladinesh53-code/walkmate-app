// lib/shared/widgets/achievement_unlock_overlay.dart

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/constants/app_colors.dart';
import '../../features/achievements/services/achievement_service.dart';

void showAchievementUnlock(BuildContext context, Achievement achievement) {
  OverlayEntry? entry;

  entry = OverlayEntry(
    builder: (ctx) => AchievementUnlockWidget(
      achievement: achievement,
      onDismiss: () {
        entry?.remove();
      },
    ),
  );

  Overlay.of(context).insert(entry);

  Future.delayed(const Duration(milliseconds: 3000), () {
    entry?.remove();
  });
}

void showAchievementUnlocks(BuildContext context, List<Achievement> achievements) {
  if (achievements.isEmpty) return;

  int currentIndex = 0;

  void showNext() {
    if (currentIndex >= achievements.length) return;

    final achievement = achievements[currentIndex];
    currentIndex++;

    OverlayEntry? entry;

    entry = OverlayEntry(
      builder: (ctx) => AchievementUnlockWidget(
        achievement: achievement,
        onDismiss: () {
          entry?.remove();
          if (currentIndex < achievements.length) {
            Future.delayed(const Duration(milliseconds: 300), showNext);
          }
        },
      ),
    );

    Overlay.of(context).insert(entry);

    Future.delayed(const Duration(milliseconds: 3000), () {
      entry?.remove();
      if (currentIndex < achievements.length) {
        Future.delayed(const Duration(milliseconds: 300), showNext);
      }
    });
  }

  showNext();
}

class AchievementUnlockWidget extends StatefulWidget {
  final Achievement achievement;
  final VoidCallback onDismiss;

  const AchievementUnlockWidget({
    super.key,
    required this.achievement,
    required this.onDismiss,
  });

  @override
  State<AchievementUnlockWidget> createState() => _AchievementUnlockWidgetState();
}

class _AchievementUnlockWidgetState extends State<AchievementUnlockWidget>
    with TickerProviderStateMixin {
  late AnimationController _slideController;
  late AnimationController _glowController;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    _slideController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _glowController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 1.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _slideController,
      curve: Curves.elasticOut,
    ));

    _glowAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _glowController,
      curve: Curves.easeInOut,
    ));

    _slideController.forward();
    HapticFeedback.heavyImpact();
  }

  @override
  void dispose() {
    _slideController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: GestureDetector(
        onTap: widget.onDismiss,
        child: Container(
          width: double.infinity,
          height: double.infinity,
          color: Colors.black.withOpacity(0.3),
          child: Stack(
            children: [
              Positioned(
                bottom: 80,
                left: 20,
                right: 20,
                child: SlideTransition(
                  position: _slideAnimation,
                  child: AnimatedBuilder(
                    animation: _glowAnimation,
                    builder: (context, child) {
                      return Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.bgCard,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primary,
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary
                                  .withOpacity(_glowAnimation.value * 0.6),
                              blurRadius: 20 + _glowAnimation.value * 10,
                              spreadRadius: 2,
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: AppColors.primaryGradient,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                              ),
                              child: Center(
                                child: Icon(
                                  widget.achievement.icon,
                                  size: 28,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Achievement unlocked! 🏆',
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.primary,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.achievement.name,
                                    style: GoogleFonts.poppins(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  Text(
                                    widget.achievement.description,
                                    style: GoogleFonts.inter(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w400,
                                      color: AppColors.textSecondary,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}