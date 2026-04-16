// lib/features/history/screens/history_screen.dart

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/constants/app_colors.dart';
import '../../../core/database/models/walk_session.dart';
import '../../../core/utils/format_utils.dart';
import '../../../shared/widgets/custom_bottom_nav.dart';
import '../providers/history_provider.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key});

  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  @override
  Widget build(BuildContext context) {
    final state = ref.watch(historyProvider);

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            _buildMonthHeader(state),
            _buildDayLabelsRow(),
            _buildCalendarGrid(state),
            _buildSessionListHeader(state),
            Expanded(
              child: _buildSessionList(state),
            ),
          ],
        ),
      ),
      bottomNavigationBar: CustomBottomNav(
        currentIndex: 1,
        onTap: (index) => _onNavTap(index),
      ),
    );
  }

  void _onNavTap(int index) {
    HapticFeedback.lightImpact();
    switch (index) {
      case 0:
        context.go('/home');
        break;
      case 1:
        break;
      case 2:
        context.go('/stats');
        break;
      case 3:
        context.go('/profile');
        break;
    }
  }

  Widget _buildMonthHeader(HistoryState state) {
    final now = DateTime.now();
    final isCurrentMonth =
        state.year == now.year && state.month == now.month;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              ref.read(historyProvider.notifier).prevMonth();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: const Icon(
                LucideIcons.chevronLeft,
                size: 24,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            DateFormat('MMMM yyyy').format(state.currentMonthDate),
            style: GoogleFonts.poppins(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          GestureDetector(
            onTap: isCurrentMonth
                ? null
                : () {
              HapticFeedback.lightImpact();
              ref.read(historyProvider.notifier).nextMonth();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              child: Icon(
                LucideIcons.chevronRight,
                size: 24,
                color: isCurrentMonth
                    ? AppColors.textMuted.withOpacity(0.3)
                    : AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDayLabelsRow() {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: days
            .map((day) => SizedBox(
          width: 40,
          child: Text(
            day,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textMuted,
            ),
            textAlign: TextAlign.center,
          ),
        ))
            .toList(),
      ),
    );
  }

  Widget _buildCalendarGrid(HistoryState state) {
    final daysInMonth = state.daysInMonth;
    final firstWeekday = state.firstWeekdayOfMonth;
    final totalCells = ((daysInMonth + firstWeekday - 1) / 7).ceil() * 7;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 7,
          childAspectRatio: 1.1,
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
        ),
        itemCount: totalCells,
        itemBuilder: (context, index) {
          final dayOffset = index - (firstWeekday - 1);

          if (dayOffset < 1 || dayOffset > daysInMonth) {
            return const SizedBox.shrink();
          }

          final day = dayOffset;
          final distance = state.distanceMap[day] ?? 0;
          final isSelected = state.selectedDate?.day == day &&
              state.selectedDate?.month == state.month &&
              state.selectedDate?.year == state.year;

          final now = DateTime.now();
          final isToday = state.year == now.year &&
              state.month == now.month &&
              day == now.day;

          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              final selectedDate = DateTime(state.year, state.month, day);
              ref.read(historyProvider.notifier).selectDate(selectedDate);
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: _getDayColor(distance),
                border: isSelected
                    ? Border.all(color: AppColors.primary, width: 1.5)
                    : isToday
                    ? Border.all(
                  color: AppColors.textMuted.withOpacity(0.5),
                  width: 1,
                )
                    : null,
              ),
              child: Center(
                child: Text(
                  day.toString(),
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: isToday ? FontWeight.w600 : FontWeight.w400,
                    color: distance > 0
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Color _getDayColor(double meters) {
    if (meters == 0) {
      return Colors.transparent;
    } else if (meters < 2000) {
      return AppColors.primary.withOpacity(0.15);
    } else if (meters < 5000) {
      return AppColors.primary.withOpacity(0.45);
    } else {
      return AppColors.primary.withOpacity(0.90);
    }
  }

  Widget _buildSessionListHeader(HistoryState state) {
    final filteredSessions = state.filteredSessions;
    final totalKm = state.filteredTotalDistance / 1000;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  state.selectedDate != null
                      ? DateFormat('d MMMM').format(state.selectedDate!)
                      : 'All walks this month',
                  style: GoogleFonts.poppins(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (filteredSessions.isNotEmpty)
                  Text(
                    '${filteredSessions.length} walk${filteredSessions.length > 1 ? 's' : ''} · ${totalKm.toStringAsFixed(1)} km',
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: AppColors.textMuted,
                    ),
                  ),
              ],
            ),
          ),
          if (state.selectedDate != null)
            GestureDetector(
              onTap: () {
                HapticFeedback.lightImpact();
                ref.read(historyProvider.notifier).selectDate(null);
              },
              child: Text(
                'Clear',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: AppColors.primary,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSessionList(HistoryState state) {
    if (state.isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppColors.primary,
        ),
      );
    }

    final sessions = state.filteredSessions;

    if (sessions.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              LucideIcons.footprints,
              size: 48,
              color: AppColors.textMuted.withOpacity(0.5),
            ),
            const SizedBox(height: 16),
            Text(
              state.selectedDate != null
                  ? 'No walks on this day'
                  : 'No walks this month',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w400,
                color: AppColors.textMuted,
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: sessions.length,
      itemBuilder: (context, index) {
        final session = sessions[index];
        return _buildSessionCard(session);
      },
    );
  }

  Widget _buildSessionCard(WalkSession session) {
    final distanceKm = session.distanceM / 1000;

    return Dismissible(
      key: ValueKey(session.id),
      direction: DismissDirection.endToStart,
      background: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.2),
          borderRadius: BorderRadius.circular(14),
        ),
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              LucideIcons.trash2,
              size: 20,
              color: AppColors.error,
            ),
            const SizedBox(width: 8),
            Text(
              'Delete',
              style: GoogleFonts.inter(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.error,
              ),
            ),
          ],
        ),
      ),
      confirmDismiss: (direction) async {
        return await _showDeleteConfirmDialog(session);
      },
      onDismissed: (direction) {
        ref.read(historyProvider.notifier).deleteSession(session.id);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Walk deleted',
              style: GoogleFonts.inter(
                fontSize: 14,
                color: AppColors.textPrimary,
              ),
            ),
            backgroundColor: AppColors.bgCard,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        );
      },
      child: GestureDetector(
        onTap: () {
          HapticFeedback.lightImpact();
          _showDetailSheet(session);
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
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      FormatUtils.timeLabel(session.startTime),
                      style: GoogleFonts.inter(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${distanceKm.toStringAsFixed(2)} km',
                      style: GoogleFonts.poppins(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary,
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
                    FormatUtils.formatDuration(session.durationS),
                    style: GoogleFonts.inter(
                      fontSize: 12,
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
      ),
    );
  }

  Future<bool> _showDeleteConfirmDialog(WalkSession session) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete this walk?',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'This action cannot be undone.',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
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
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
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

    return result ?? false;
  }

  void _showDetailSheet(WalkSession session) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _SessionDetailSheet(session: session),
    );
  }
}

class _SessionDetailSheet extends ConsumerWidget {
  final WalkSession session;

  const _SessionDetailSheet({required this.session});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.5,
      maxChildSize: 0.95,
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
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textMuted.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                _buildHeader(),
                const SizedBox(height: 20),
                _buildStatsGrid(),
                if (session.routePoints != null &&
                    session.routePoints!.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  _buildRouteSection(),
                ],
                const SizedBox(height: 20),
                _buildDeleteButton(context, ref),
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader() {
    final startTime = FormatUtils.timeLabel(session.startTime);
    final endTime = session.endTime != null
        ? FormatUtils.timeLabel(session.endTime!)
        : 'In progress';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          FormatUtils.dateLabel(session.startTime),
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '$startTime – $endTime',
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.w400,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    final distanceKm = session.distanceM / 1000;

    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.5,
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        _buildStatCell(
          icon: LucideIcons.mapPin,
          iconColor: AppColors.primary,
          value: '${distanceKm.toStringAsFixed(2)} km',
          label: 'Distance',
        ),
        _buildStatCell(
          icon: LucideIcons.timer,
          iconColor: AppColors.amber,
          value: FormatUtils.formatDuration(session.durationS),
          label: 'Duration',
        ),
        _buildStatCell(
          icon: LucideIcons.flame,
          iconColor: AppColors.calories,
          value: '${session.caloriesKcal.toStringAsFixed(0)}',
          label: 'Calories',
        ),
        _buildStatCell(
          icon: LucideIcons.gauge,
          iconColor: const Color(0xFF4A90D9),
          value: '${session.avgSpeedKmh.toStringAsFixed(1)}',
          label: 'Avg km/h',
        ),
        _buildStatCell(
          icon: LucideIcons.zap,
          iconColor: const Color(0xFF9C27B0),
          value: '${session.maxSpeedKmh.toStringAsFixed(1)}',
          label: 'Max km/h',
        ),
        _buildStatCell(
          icon: LucideIcons.trendingUp,
          iconColor: const Color(0xFF4CAF50),
          value: '+${session.elevationGainM.toStringAsFixed(0)} m',
          label: 'Elevation',
        ),
      ],
    );
  }

  Widget _buildStatCell({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 16,
            color: iconColor,
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          Text(
            label,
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

  Widget _buildRouteSection() {
    List<LatLng> routePoints = [];

    try {
      final decoded = jsonDecode(session.routePoints!) as List;
      routePoints = decoded.map((p) {
        return LatLng(
          (p['lat'] as num).toDouble(),
          (p['lon'] as num).toDouble(),
        );
      }).toList();
    } catch (e) {
      return const SizedBox.shrink();
    }

    if (routePoints.isEmpty) {
      return const SizedBox.shrink();
    }

    final center = routePoints.isNotEmpty
        ? routePoints[routePoints.length ~/ 2]
        : routePoints.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Route',
          style: GoogleFonts.poppins(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 200,
            child: FlutterMap(
              options: MapOptions(
                initialCenter: center,
                initialZoom: 15,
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
                      points: routePoints,
                      color: AppColors.primary,
                      strokeWidth: 4,
                    ),
                  ],
                ),
                MarkerLayer(
                  markers: [
                    if (routePoints.length > 1)
                      Marker(
                        point: routePoints.first,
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
                      point: routePoints.last,
                      width: 16,
                      height: 16,
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.error,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.textPrimary,
                            width: 2,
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
      ],
    );
  }

  Widget _buildDeleteButton(BuildContext context, WidgetRef ref) {
    return GestureDetector(
      onTap: () async {
        HapticFeedback.lightImpact();
        final confirmed = await _showDeleteConfirmDialog(context);
        if (confirmed && context.mounted) {
          await ref.read(historyProvider.notifier).deleteSession(session.id);
          Navigator.of(context).pop();
        }
      },
      child: Container(
        width: double.infinity,
        height: 48,
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.15),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.error.withOpacity(0.3),
            width: 1,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                LucideIcons.trash2,
                size: 18,
                color: AppColors.error,
              ),
              const SizedBox(width: 8),
              Text(
                'Delete walk',
                style: GoogleFonts.poppins(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.error,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<bool> _showDeleteConfirmDialog(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Delete this walk?',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'This action cannot be undone.',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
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
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Delete',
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

    return result ?? false;
  }
}