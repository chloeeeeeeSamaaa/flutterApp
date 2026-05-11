import 'package:intl/intl.dart';
import '../models/streak_model.dart';
import '../models/session_model.dart';
import '../models/reflection_model.dart';
import '../utils/app_constants.dart';

// Daily summary used for streak calculations
class DaySummary {
  final String dateKey;
  final int totalMinutes;
  final bool hasReflection;

  DaySummary({
    required this.dateKey,
    required this.totalMinutes,
    required this.hasReflection,
  });

  // A day counts for the streak if it has enough focus minutes
  bool get countsForStreak =>
      totalMinutes >= AppConstants.minSessionForStreak;
}

class StreakService {
  // Build day summaries from sessions and reflections
  List<DaySummary> buildDaySummaries({
    required List<SessionModel> sessions,
    required List<ReflectionModel> reflections,
  }) {
    // Group sessions by date key
    final minutesByDay = <String, int>{};
    for (final session in sessions) {
      minutesByDay[session.dateKey] =
          (minutesByDay[session.dateKey] ?? 0) +
              session.durationMinutes;
    }

    // Map reflections by date key
    final reflectionDays = <String>{};
    for (final reflection in reflections) {
      reflectionDays.add(reflection.dateKey);
    }

    // Merge into day summaries
    final allKeys = {
      ...minutesByDay.keys,
      ...reflectionDays,
    };

    return allKeys
        .map((key) => DaySummary(
              dateKey: key,
              totalMinutes: minutesByDay[key] ?? 0,
              hasReflection: reflectionDays.contains(key),
            ))
        .toList()
      ..sort((a, b) => a.dateKey.compareTo(b.dateKey));
  }

  // Calculate current streak from sorted day summaries
  // A streak breaks if a day is skipped (excluding today if
  // the user hasn't logged yet)
  int calculateCurrentStreak(List<DaySummary> sortedSummaries) {
    if (sortedSummaries.isEmpty) return 0;

    final today = _todayKey();
    final yesterday = _offsetKey(-1);

    // Filter to only streak-qualifying days
    final streakDays = sortedSummaries
        .where((d) => d.countsForStreak)
        .map((d) => d.dateKey)
        .toSet();

    if (streakDays.isEmpty) return 0;

    // Start counting backwards from today or yesterday
    String checkDate =
        streakDays.contains(today) ? today : yesterday;

    // If neither today nor yesterday has a session, streak is 0
    if (!streakDays.contains(checkDate)) return 0;

    int streak = 0;
    String current = checkDate;

    while (streakDays.contains(current)) {
      streak++;
      current = _offsetFromKey(current, -1);
    }

    return streak;
  }

  // Calculate longest streak ever from sorted summaries
  int calculateLongestStreak(List<DaySummary> sortedSummaries) {
    if (sortedSummaries.isEmpty) return 0;

    final streakDays = sortedSummaries
        .where((d) => d.countsForStreak)
        .map((d) => d.dateKey)
        .toList()
      ..sort();

    if (streakDays.isEmpty) return 0;

    int longest = 1;
    int current = 1;

    for (int i = 1; i < streakDays.length; i++) {
      final prev = DateTime.parse(streakDays[i - 1]);
      final curr = DateTime.parse(streakDays[i]);
      final diff = curr.difference(prev).inDays;

      if (diff == 1) {
        current++;
        if (current > longest) longest = current;
      } else {
        current = 1;
      }
    }

    return longest;
  }

  // Get last 7 days of focus minutes for the bar chart
  // Returns list of [dateKey, minutes] in chronological order
  List<WeekDay> buildWeekData(List<DaySummary> summaries) {
    final result = <WeekDay>[];
    final now = DateTime.now();

    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final key = _dateKey(date);
      final summary = summaries.firstWhere(
        (s) => s.dateKey == key,
        orElse: () => DaySummary(
          dateKey: key,
          totalMinutes: 0,
          hasReflection: false,
        ),
      );

      result.add(WeekDay(
        dateKey: key,
        date: date,
        minutes: summary.totalMinutes,
        hasReflection: summary.hasReflection,
        countsForStreak: summary.countsForStreak,
      ));
    }

    return result;
  }

  // Compute updated streak model after a new session is saved
  StreakModel computeUpdatedStreak({
    required StreakModel existing,
    required List<DaySummary> allSummaries,
    required int totalSessions,
    required int totalReflections,
  }) {
    final current = calculateCurrentStreak(allSummaries);
    final longest =
        calculateLongestStreak(allSummaries).clamp(
            existing.longestStreak, 999999);

    final totalMinutes = allSummaries.fold(
        0, (sum, d) => sum + d.totalMinutes);

    return existing.copyWith(
      currentStreak: current,
      longestStreak: longest,
      totalFocusMinutes: totalMinutes,
      totalSessions: totalSessions,
      totalReflections: totalReflections,
      lastActiveDate: _todayKey(),
    );
  }

  // ── Date helpers ─────────────────────────────────────────

  String _todayKey() => _dateKey(DateTime.now());

  String _offsetKey(int days) =>
      _dateKey(DateTime.now().add(Duration(days: days)));

  String _offsetFromKey(String key, int days) {
    final date = DateTime.parse(key).add(Duration(days: days));
    return _dateKey(date);
  }

  String _dateKey(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);
}

// A single day's data for the weekly bar chart
class WeekDay {
  final String dateKey;
  final DateTime date;
  final int minutes;
  final bool hasReflection;
  final bool countsForStreak;

  WeekDay({
    required this.dateKey,
    required this.date,
    required this.minutes,
    required this.hasReflection,
    required this.countsForStreak,
  });

  // Short day label e.g. "Mon"
  String get dayLabel {
    const labels = [
      'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'
    ];
    return labels[date.weekday - 1];
  }

  bool get isToday {
    final now = DateTime.now();
    return date.year == now.year &&
        date.month == now.month &&
        date.day == now.day;
  }
}