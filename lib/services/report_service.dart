import 'package:intl/intl.dart';
import '../models/weekly_report_model.dart';
import '../models/session_model.dart';
import '../models/reflection_model.dart';
import '../services/firestore_service.dart';

class ReportService {
  final FirestoreService _firestoreService = FirestoreService();

  // Generate weekly report for the last completed week
  // If current = true, generates for the current week so far
  Future<WeeklyReportModel> generateWeeklyReport({
    required String uid,
    bool currentWeek = true,
  }) async {
    final now = DateTime.now();

    // Calculate week boundaries
    DateTime weekStart;
    DateTime weekEnd;

    if (currentWeek) {
      // Current week: Monday to today
      final daysFromMonday = now.weekday - 1;
      weekStart = DateTime(
          now.year, now.month, now.day - daysFromMonday);
      weekEnd = now;
    } else {
      // Last completed week: Mon to Sun
      final daysFromMonday = now.weekday - 1;
      weekEnd = DateTime(
          now.year, now.month, now.day - daysFromMonday - 1);
      weekStart = weekEnd.subtract(const Duration(days: 6));
    }

    // Previous week for comparison
    final prevWeekStart =
        weekStart.subtract(const Duration(days: 7));
    final prevWeekEnd =
        weekStart.subtract(const Duration(days: 1));

    final fromKey = _dateKey(weekStart);
    final toKey = _dateKey(weekEnd);
    final prevFromKey = _dateKey(prevWeekStart);
    final prevToKey = _dateKey(prevWeekEnd);

    // Fetch all data in parallel
    final results = await Future.wait([
      _firestoreService.fetchSessionsInRange(
          uid: uid, fromDateKey: fromKey, toDateKey: toKey),
      _firestoreService.fetchReflectionsInRange(
          uid: uid, fromDateKey: fromKey, toDateKey: toKey),
      _firestoreService.fetchSessionsInRange(
          uid: uid,
          fromDateKey: prevFromKey,
          toDateKey: prevToKey),
    ]);

    final sessions = results[0] as List<SessionModel>;
    final reflections = results[1] as List<ReflectionModel>;
    final prevSessions = results[2] as List<SessionModel>;

    // Build daily breakdown
    final dailyBreakdown = _buildDailyBreakdown(
      weekStart: weekStart,
      weekEnd: weekEnd,
      sessions: sessions,
      reflections: reflections,
    );

    // Totals
    final totalMinutes = sessions.fold(
        0, (sum, s) => sum + s.durationMinutes);
    final prevTotalMinutes = prevSessions.fold(
        0, (sum, s) => sum + s.durationMinutes);
    final daysActive =
        dailyBreakdown.where((d) => d.minutes > 0).length;

    // Best day
    DailyMinutes? bestDayData;
    if (dailyBreakdown.isNotEmpty) {
      bestDayData = dailyBreakdown.reduce(
          (a, b) => a.minutes >= b.minutes ? a : b);
    }

    // Average mood
    double avgMood = 0;
    final moodScores = reflections
        .map((r) => r.moodScore)
        .toList();
    final moodLabels = reflections
        .map((r) => r.moodLabel)
        .toList();
    if (moodScores.isNotEmpty) {
      avgMood = moodScores.reduce((a, b) => a + b) /
          moodScores.length;
    }

    // Most used session label
    final labelCounts = <String, int>{};
    for (final s in sessions) {
      labelCounts[s.label] =
          (labelCounts[s.label] ?? 0) + 1;
    }
    String mostUsedLabel = 'Deep Work';
    if (labelCounts.isNotEmpty) {
      mostUsedLabel = labelCounts.entries
          .reduce((a, b) => a.value >= b.value ? a : b)
          .key;
    }

    return WeeklyReportModel(
      weekStart: weekStart,
      weekEnd: weekEnd,
      totalMinutes: totalMinutes,
      totalSessions: sessions.length,
      totalReflections: reflections.length,
      daysActive: daysActive,
      averageMoodScore: avgMood,
      bestDay: bestDayData?.dayLabel ?? '—',
      bestDayMinutes: bestDayData?.minutes ?? 0,
      mostUsedLabel: mostUsedLabel,
      dailyBreakdown: dailyBreakdown,
      previousWeekMinutes: prevTotalMinutes,
      moodLabels: moodLabels,
    );
  }

  List<DailyMinutes> _buildDailyBreakdown({
    required DateTime weekStart,
    required DateTime weekEnd,
    required List<SessionModel> sessions,
    required List<ReflectionModel> reflections,
  }) {
    // Group sessions by dateKey
    final minutesByDay = <String, int>{};
    final countByDay = <String, int>{};
    for (final s in sessions) {
      minutesByDay[s.dateKey] =
          (minutesByDay[s.dateKey] ?? 0) + s.durationMinutes;
      countByDay[s.dateKey] =
          (countByDay[s.dateKey] ?? 0) + 1;
    }

    // Group reflections by dateKey
    final reflectionsByDay = <String, ReflectionModel>{};
    for (final r in reflections) {
      reflectionsByDay[r.dateKey] = r;
    }

    // Build one entry per day in the week
    final result = <DailyMinutes>[];
    DateTime current = weekStart;

    while (!current.isAfter(weekEnd)) {
      final key = _dateKey(current);
      result.add(DailyMinutes(
        dateKey: key,
        date: current,
        minutes: minutesByDay[key] ?? 0,
        sessionCount: countByDay[key] ?? 0,
        hasReflection: reflectionsByDay.containsKey(key),
        moodScore: reflectionsByDay[key]?.moodScore,
      ));
      current = current.add(const Duration(days: 1));
    }

    return result;
  }

  String _dateKey(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);
}