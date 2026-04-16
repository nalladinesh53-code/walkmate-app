// lib/features/history/providers/history_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/dao/user_dao.dart';
import '../../../core/database/dao/walk_dao.dart';
import '../../../core/database/models/walk_session.dart';

class HistoryState {
  final int year;
  final int month;
  final DateTime? selectedDate;
  final List<WalkSession> sessions;
  final Map<int, double> distanceMap;
  final bool isLoading;
  final String? error;

  const HistoryState({
    required this.year,
    required this.month,
    this.selectedDate,
    this.sessions = const [],
    this.distanceMap = const {},
    this.isLoading = false,
    this.error,
  });

  factory HistoryState.initial() {
    final now = DateTime.now();
    return HistoryState(
      year: now.year,
      month: now.month,
    );
  }

  HistoryState copyWith({
    int? year,
    int? month,
    DateTime? selectedDate,
    List<WalkSession>? sessions,
    Map<int, double>? distanceMap,
    bool? isLoading,
    String? error,
    bool clearSelectedDate = false,
    bool clearError = false,
  }) {
    return HistoryState(
      year: year ?? this.year,
      month: month ?? this.month,
      selectedDate: clearSelectedDate ? null : (selectedDate ?? this.selectedDate),
      sessions: sessions ?? this.sessions,
      distanceMap: distanceMap ?? this.distanceMap,
      isLoading: isLoading ?? this.isLoading,
      error: clearError ? null : (error ?? this.error),
    );
  }

  DateTime get currentMonthDate => DateTime(year, month);

  int get daysInMonth => DateTime(year, month + 1, 0).day;

  int get firstWeekdayOfMonth => DateTime(year, month, 1).weekday;

  List<WalkSession> get filteredSessions {
    List<WalkSession> filtered;

    if (selectedDate == null) {
      filtered = List.from(sessions);
    } else {
      filtered = sessions.where((s) {
        return s.startTime.year == selectedDate!.year &&
            s.startTime.month == selectedDate!.month &&
            s.startTime.day == selectedDate!.day;
      }).toList();
    }

    filtered.sort((a, b) => b.startTime.compareTo(a.startTime));
    return filtered;
  }

  double get filteredTotalDistance {
    return filteredSessions.fold(0.0, (sum, s) => sum + s.distanceM);
  }
}

class HistoryNotifier extends StateNotifier<HistoryState> {
  HistoryNotifier() : super(HistoryState.initial()) {
    _loadCurrentMonth();
  }

  Future<void> _loadCurrentMonth() async {
    await loadMonth(state.year, state.month);
  }

  Future<void> loadMonth(int year, int month) async {
    state = state.copyWith(
      year: year,
      month: month,
      isLoading: true,
      clearError: true,
      clearSelectedDate: true,
    );

    try {
      final user = await UserDao.getUser();
      if (user?.id == null) {
        state = state.copyWith(
          sessions: [],
          distanceMap: {},
          isLoading: false,
        );
        return;
      }

      final results = await Future.wait([
        WalkDao.getSessionsByMonth(year, month),
        WalkDao.getMonthlyDistanceMap(user!.id!, year, month),
      ]);

      final sessions = results[0] as List<WalkSession>;
      final distanceMap = results[1] as Map<int, double>;

      state = state.copyWith(
        sessions: sessions,
        distanceMap: distanceMap,
        isLoading: false,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Failed to load history. Please try again.',
      );
    }
  }

  void prevMonth() {
    int newYear = state.year;
    int newMonth = state.month - 1;

    if (newMonth < 1) {
      newMonth = 12;
      newYear -= 1;
    }

    loadMonth(newYear, newMonth);
  }

  void nextMonth() {
    final now = DateTime.now();
    final currentMonthStart = DateTime(state.year, state.month);
    final nextMonthStart = DateTime(state.year, state.month + 1);

    if (nextMonthStart.isAfter(DateTime(now.year, now.month + 1))) {
      return;
    }

    int newYear = state.year;
    int newMonth = state.month + 1;

    if (newMonth > 12) {
      newMonth = 1;
      newYear += 1;
    }

    loadMonth(newYear, newMonth);
  }

  void selectDate(DateTime? date) {
    if (date == null) {
      state = state.copyWith(clearSelectedDate: true);
    } else {
      state = state.copyWith(selectedDate: date);
    }
  }

  Future<void> deleteSession(String id) async {
    try {
      await WalkDao.deleteSession(id);
      await loadMonth(state.year, state.month);
    } catch (e) {
      state = state.copyWith(error: 'Failed to delete walk.');
    }
  }

  Future<void> refresh() async {
    await loadMonth(state.year, state.month);
  }
}

final historyProvider =
StateNotifierProvider<HistoryNotifier, HistoryState>((ref) {
  return HistoryNotifier();
});