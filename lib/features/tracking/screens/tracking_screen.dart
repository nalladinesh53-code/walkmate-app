// lib/features/tracking/screens/tracking_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/models/user_profile.dart';
import '../../../core/utils/format_utils.dart';
import '../../../shared/widgets/metric_card.dart';
import '../providers/tracking_provider.dart';
import '../services/milestone_service.dart';

class TrackingScreen extends ConsumerStatefulWidget {
  const TrackingScreen({super.key});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen>
    with TickerProviderStateMixin {
  late AnimationController _distanceAnimController;
  late AnimationController _pulseAnimController;
  late Animation<double> _pulseAnimation;

  double _displayedDistanceM = 0;
  bool _mapVisible = false;
  bool _stopConfirmVisible = false;
  bool _isInitialized = false;

  OverlayEntry? _milestoneOverlay;
  final MilestoneService _milestones = MilestoneService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final MapController _mapController = MapController();

  UserProfile? _user;

  @override
  void initState() {
    super.initState();

    _distanceAnimController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _pulseAnimController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _pulseAnimController,
        curve: Curves.easeInOut,
      ),
    );

    _initializeTracking();
  }

  Future<void> _initializeTracking() async {
    try {
      final user = await UserDao.getUser();

      if (user == null || user.id == null) {
        if (mounted) context.go('/home');
        return;
      }

      _user = user;
      _milestones.setDailyGoal(user.dailyGoalKm);

      if (mounted && !_isInitialized) {
        _isInitialized = true;

        Future.microtask(() async {
          await ref.read(trackingProvider.notifier).startWalk(user);
        });
      }
    } catch (e) {
      debugPrint("Tracking init error: $e");
    }
  }

  @override
  void dispose() {
    _distanceAnimController.dispose();
    _pulseAnimController.dispose();
    _audioPlayer.dispose();
    _milestoneOverlay?.remove();
    super.dispose();
  }

  void _showMilestoneToast(MilestoneEvent event) {
    _milestoneOverlay?.remove();

    _milestoneOverlay = OverlayEntry(
      builder: (context) => _MilestoneToast(
        event: event,
        onDismiss: () {
          _milestoneOverlay?.remove();
          _milestoneOverlay = null;
        },
      ),
    );

    Overlay.of(context).insert(_milestoneOverlay!);

    if (event.isChime) {
      _playChimeSound();
    }

    HapticFeedback.mediumImpact();
  }

  Future<void> _playChimeSound() async {
    try {
      await _audioPlayer.play(AssetSource('sounds/chime.mp3'));
    } catch (e) {
      // Sound file may not exist, silently ignore
    }
  }

  void _showStopConfirmSheet() {
    HapticFeedback.mediumImpact();
    setState(() {
      _stopConfirmVisible = true;
    });
  }

  void _hideStopConfirmSheet() {
    setState(() {
      _stopConfirmVisible = false;
    });
  }

  Future<void> _handleStopWalk() async {
    final session = await ref.read(trackingProvider.notifier).stopWalk();
    if (mounted) {
      context.go('/session-summary', extra: session);
    }
  }

  void _handleBackPress() {
    final state = ref.read(trackingProvider);
    if (state.isActive) {
      _showDiscardConfirmDialog();
    } else {
      context.go('/home');
    }
  }

  void _showDiscardConfirmDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Discard Walk?',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'Your current walk progress will be lost.',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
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
            onPressed: () {
              Navigator.of(context).pop();
              ref.read(trackingProvider.notifier).reset();
              context.go('/home');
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

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(trackingProvider);

    ref.listen<TrackingState>(trackingProvider, (prev, next) {
      if (prev != null && next.distanceM > prev.distanceM) {
        final event = _milestones.checkMilestone(next.distanceM);
        if (event != null) {
          _showMilestoneToast(event);
        }
      }

      if (next.currentMilestone != null &&
          (prev?.currentMilestone == null ||
              next.currentMilestone!.distanceM != prev?.currentMilestone?.distanceM)) {
        _showMilestoneToast(next.currentMilestone!);
        ref.read(trackingProvider.notifier).clearMilestone();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Stack(
          children: [
            _buildMainContent(state),
            if (_stopConfirmVisible) _buildStopConfirmSheet(),
          ],
        ),
      ),
    );
  }

  Widget _buildMainContent(TrackingState state) {
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                _buildTopRow(state),
                const SizedBox(height: 32),
                _buildHeroDistance(state),
                const SizedBox(height: 16),
                _buildStatsRow(state),
                const SizedBox(height: 16),
                _buildMilestoneProgressBar(state),
                const SizedBox(height: 12),
                _buildMapToggle(),
                _buildMap(state),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
        _buildControlButtons(state),
      ],
    );
  }

  Widget _buildTopRow(TrackingState state) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              _handleBackPress();
            },
            child: Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: AppColors.bgCard,
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  LucideIcons.chevronLeft,
                  size: 20,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
          Text(
            state.isPaused ? 'Paused' : 'Walking',
            style: GoogleFonts.poppins(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            FormatUtils.formatDuration(state.durationSeconds),
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroDistance(TrackingState state) {
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 400),
          tween: Tween<double>(begin: _displayedDistanceM, end: state.distanceM),
          onEnd: () {
            _displayedDistanceM = state.distanceM;
          },
          builder: (context, value, child) {
            final km = value / 1000;
            return Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      km.toStringAsFixed(2),
                      style: GoogleFonts.poppins(
                        fontSize: 72,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                        letterSpacing: -2,
                        height: 1,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Text(
                        ' km',
                        style: GoogleFonts.poppins(
                          fontSize: 28,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '${value.toStringAsFixed(0)} m',
                  style: GoogleFonts.poppins(
                    fontSize: 24,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 500),
          opacity: state.isPaused ? 1.0 : 0.0,
          child: Text(
            '⏸ PAUSED',
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.amber,
              letterSpacing: 2,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStatsRow(TrackingState state) {
    return Row(
      children: [
        MetricCard(
          icon: LucideIcons.flame,
          iconColor: AppColors.calories,
          value: state.kcal.toStringAsFixed(0),
          label: 'Calories',
        ),
        const SizedBox(width: 8),
        MetricCard(
          icon: LucideIcons.zap,
          iconColor: const Color(0xFF4A90D9),
          value: '${state.speedKmh.toStringAsFixed(1)}',
          label: 'Speed',
        ),
        const SizedBox(width: 8),
        MetricCard(
          icon: LucideIcons.trendingUp,
          iconColor: const Color(0xFF4CAF50),
          value: '+${state.elevationM.toStringAsFixed(0)}',
          label: 'Elevation',
        ),
      ],
    );
  }

  Widget _buildMilestoneProgressBar(TrackingState state) {
    final distanceKm = state.distanceM / 1000;
    double nextMilestone;

    if (distanceKm < 0.5) {
      nextMilestone = 0.5;
    } else {
      nextMilestone = (distanceKm.ceil()).toDouble();
      if (nextMilestone <= distanceKm) {
        nextMilestone = distanceKm + 1;
      }
    }

    final prevMilestone = nextMilestone <= 0.5 ? 0 : nextMilestone - (distanceKm < 0.5 ? 0.5 : 1);
    final progress = ((distanceKm - prevMilestone) / (nextMilestone - prevMilestone)).clamp(0.0, 1.0);
    final progressPct = progress * 100;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Next: ${nextMilestone.toStringAsFixed(1)} km',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '${progressPct.toStringAsFixed(0)}%',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          LayoutBuilder(
            builder: (context, constraints) {
              return ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: Stack(
                  children: [
                    Container(
                      height: 6,
                      width: constraints.maxWidth,
                      color: AppColors.bgSurface,
                    ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      height: 6,
                      width: constraints.maxWidth * progress,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: AppColors.primaryGradient,
                        ),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMapToggle() {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() {
          _mapVisible = !_mapVisible;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.map,
              size: 16,
              color: _mapVisible ? AppColors.primary : AppColors.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              _mapVisible ? 'Hide map' : 'Show map',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: _mapVisible ? AppColors.primary : AppColors.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMap(TrackingState state) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      child: _mapVisible ? _buildMapContent(state) : const SizedBox.shrink(),
    );
  }

  Widget _buildMapContent(TrackingState state) {
    final routePoints = state.routePoints;

    if (routePoints.isEmpty) {
      return Container(
        height: 180,
        margin: const EdgeInsets.only(top: 8),
        decoration: BoxDecoration(
          color: AppColors.bgCard,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.mapPin,
                size: 32,
                color: AppColors.textMuted,
              ),
              const SizedBox(height: 8),
              Text(
                'Acquiring GPS signal...',
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w400,
                  color: AppColors.textMuted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final routeLatLngs = routePoints
        .map((p) => LatLng(p.lat, p.lon))
        .toList();

    final lastPoint = routeLatLngs.last;

    return Container(
      height: 180,
      margin: const EdgeInsets.only(top: 8),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
      ),
      child: FlutterMap(
        mapController: _mapController,
        options: MapOptions(
          initialCenter: lastPoint,
          initialZoom: 16,
          interactionOptions: const InteractionOptions(
            flags: InteractiveFlag.pinchZoom | InteractiveFlag.drag,
          ),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.walkmate.app',
          ),
          PolylineLayer(
            polylines: [
              Polyline(
                points: routeLatLngs,
                color: AppColors.primary,
                strokeWidth: 4,
              ),
            ],
          ),
          MarkerLayer(
            markers: [
              if (routeLatLngs.length > 1)
                Marker(
                  point: routeLatLngs.first,
                  width: 16,
                  height: 16,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.textPrimary,
                        width: 2,
                      ),
                    ),
                  ),
                ),
              Marker(
                point: lastPoint,
                width: 24,
                height: 24,
                child: AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return Container(
                      width: 12 + _pulseAnimation.value * 8,
                      height: 12 + _pulseAnimation.value * 8,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.6 - _pulseAnimation.value * 0.3),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: AppColors.primary,
                          width: 2,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons(TrackingState state) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      decoration: BoxDecoration(
        color: AppColors.bgDark,
        border: Border(
          top: BorderSide(
            color: AppColors.bgCard.withOpacity(0.5),
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                if (state.isPaused) {
                  ref.read(trackingProvider.notifier).resumeWalk();
                } else {
                  ref.read(trackingProvider.notifier).pauseWalk();
                }
              },
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: state.isPaused ? AppColors.primary : AppColors.textMuted,
                    width: state.isPaused ? 1.5 : 1,
                  ),
                ),
                child: Center(
                  child: Text(
                    state.isPaused ? 'Resume' : 'Pause',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: state.isPaused ? AppColors.primary : AppColors.textMuted,
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: _showStopConfirmSheet,
              child: Container(
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.calories,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Center(
                  child: Text(
                    'Stop',
                    style: GoogleFonts.poppins(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStopConfirmSheet() {
    return Positioned.fill(
      child: GestureDetector(
        onTap: _hideStopConfirmSheet,
        child: Container(
          color: Colors.black.withOpacity(0.5),
          child: GestureDetector(
            onTap: () {},
            child: DraggableScrollableSheet(
              initialChildSize: 0.35,
              minChildSize: 0.3,
              maxChildSize: 0.5,
              builder: (context, scrollController) {
                return Container(
                  decoration: const BoxDecoration(
                    color: AppColors.bgCard,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(20),
                    ),
                  ),
                  child: SingleChildScrollView(
                    controller: scrollController,
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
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
                          Text(
                            'End walk?',
                            style: GoogleFonts.poppins(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Your walk will be saved.',
                            style: GoogleFonts.inter(
                              fontSize: 14,
                              fontWeight: FontWeight.w400,
                              color: AppColors.textMuted,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          Row(
                            children: [
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.lightImpact();
                                    _hideStopConfirmSheet();
                                  },
                                  child: Container(
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: Colors.transparent,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: AppColors.primary,
                                        width: 1.5,
                                      ),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'Cancel',
                                        style: GoogleFonts.poppins(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () {
                                    HapticFeedback.mediumImpact();
                                    _hideStopConfirmSheet();
                                    _handleStopWalk();
                                  },
                                  child: Container(
                                    height: 52,
                                    decoration: BoxDecoration(
                                      color: AppColors.calories,
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                    child: Center(
                                      child: Text(
                                        'End Walk',
                                        style: GoogleFonts.poppins(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w600,
                                          color: AppColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _MilestoneToast extends StatefulWidget {
  final MilestoneEvent event;
  final VoidCallback onDismiss;

  const _MilestoneToast({
    required this.event,
    required this.onDismiss,
  });

  @override
  State<_MilestoneToast> createState() => _MilestoneToastState();
}

class _MilestoneToastState extends State<_MilestoneToast>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _slideAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -1),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    _controller.forward();

    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted) {
        _controller.reverse().then((_) {
          widget.onDismiss();
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 80,
      left: 20,
      right: 20,
      child: SlideTransition(
        position: _slideAnimation,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Material(
            color: Colors.transparent,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.bgCard,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Text(
                    widget.event.isChime ? '🔔' : '🏆',
                    style: const TextStyle(fontSize: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      widget.event.label,
                      style: GoogleFonts.poppins(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}