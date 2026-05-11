import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/session_model.dart';
import '../models/reflection_model.dart';
import '../models/intention_model.dart';
import '../services/firestore_service.dart';

// Holds all data for a single calendar day
class DayLog {
  final String dateKey;
  final DateTime date;
  final List<SessionModel> sessions;
  final ReflectionModel? reflection;
  final IntentionModel? intention;

  DayLog({
    required this.dateKey,
    required this.date,
    required this.sessions,
    this.reflection,
    this.intention,
  });

  // Total focus minutes for the day
  int get totalMinutes =>
      sessions.fold(0, (sum, s) => sum + s.durationMinutes);

  // Whether this day has any logged data
  bool get hasData =>
      sessions.isNotEmpty || reflection != null || intention != null;

  // Whether this day counts as a valid streak day
  bool get isStreakDay => totalMinutes >= 10;
}

class HistoryProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  // All loaded day logs keyed by dateKey "yyyy-MM-dd"
  Map<String, DayLog> _dayLogs = {};

  // Currently focused month for the calendar
  DateTime _focusedMonth = DateTime.now();

  // Selected day (tapped on calendar)
  DateTime? _selectedDay;

  // Loading states
  bool _isLoadingMonth = false;
  bool _isLoadingDay = false;
  String? _errorMessage;

  // Getters
  Map<String, DayLog> get dayLogs => _dayLogs;
  DateTime get focusedMonth => _focusedMonth;
  DateTime? get selectedDay => _selectedDay;
  bool get isLoadingMonth => _isLoadingMonth;
  bool get isLoadingDay => _isLoadingDay;
  String? get errorMessage => _errorMessage;

  DayLog? get selectedDayLog =>
      _selectedDay != null ? _dayLogs[_dateKey(_selectedDay!)] : null;

  // Load all logs for the currently focused month
  Future<void> loadMonth({required String uid, DateTime? month}) async {
    final target = month ?? _focusedMonth;
    _focusedMonth = target;
    _isLoadingMonth = true;
    notifyListeners();

    try {
      // Build date range for the full month
      final firstDay = DateTime(target.year, target.month, 1);
      final lastDay = DateTime(target.year, target.month + 1, 0);
      final fromKey = _dateKey(firstDay);
      final toKey = _dateKey(lastDay);

      // Fetch sessions and reflections in parallel
      final results = await Future.wait([
        _firestoreService.fetchSessionsInRange(
          uid: uid,
          fromDateKey: fromKey,
          toDateKey: toKey,
        ),
        _firestoreService.fetchReflectionsInRange(
          uid: uid,
          fromDateKey: fromKey,
          toDateKey: toKey,
        ),
      ]);

      final sessions = results[0] as List<SessionModel>;
      final reflections = results[1] as List<ReflectionModel>;

      // Group sessions by dateKey
      final sessionsByDay = <String, List<SessionModel>>{};
      for (final s in sessions) {
        sessionsByDay.putIfAbsent(s.dateKey, () => []).add(s);
      }

      // Group reflections by dateKey
      final reflectionsByDay = <String, ReflectionModel>{};
      for (final r in reflections) {
        reflectionsByDay[r.dateKey] = r;
      }

      // Build DayLog for every day that has data
      final allKeys = {
        ...sessionsByDay.keys,
        ...reflectionsByDay.keys,
      };

      for (final key in allKeys) {
        _dayLogs[key] = DayLog(
          dateKey: key,
          date: _parseKey(key),
          sessions: sessionsByDay[key] ?? [],
          reflection: reflectionsByDay[key],
          intention: null, // loaded on demand in loadDayDetail
        );
      }
    } catch (e) {
      _errorMessage = 'Failed to load history.';
    } finally {
      _isLoadingMonth = false;
      notifyListeners();
    }
  }

  // Load full detail for a specific day including intention
  Future<void> loadDayDetail({
  required String uid,
  required DateTime day,
}) async {
  final key = _dateKey(day);
  _selectedDay = day;
  _isLoadingDay = true;
  notifyListeners();

  try {
    // Load BOTH intention AND sessions for this day
    final results = await Future.wait([
      _firestoreService.fetchTodayIntention(
        uid: uid,
        dateKey: key,
      ),
      _firestoreService.fetchSessionsForDay(
        uid: uid,
        dateKey: key,
      ),
      _firestoreService.fetchReflection(
        uid: uid,
        dateKey: key,
      ),
    ]);

    final intention = results[0] as IntentionModel?;
    final sessions = results[1] as List<SessionModel>;
    final reflection = results[2] as ReflectionModel?;

    _dayLogs[key] = DayLog(
      dateKey: key,
      date: day,
      sessions: sessions,
      reflection: reflection,
      intention: intention,
    );
  } catch (e) {
    _errorMessage = 'Failed to load day detail.';
  } finally {
    _isLoadingDay = false;
    notifyListeners();
  }
}

  // Change the calendar's focused month
  void setFocusedMonth(DateTime month) {
    _focusedMonth = month;
    notifyListeners();
  }

  // Select a day on the calendar
  void selectDay(DateTime day) {
    _selectedDay = day;
    notifyListeners();
  }

  // Check if a day has any logged sessions (for dot indicators)
  bool dayHasSessions(DateTime day) {
    final log = _dayLogs[_dateKey(day)];
    return log != null && log.sessions.isNotEmpty;
  }

  // Check if a day has a reflection
  bool dayHasReflection(DateTime day) {
    final log = _dayLogs[_dateKey(day)];
    return log != null && log.reflection != null;
  }

  // Get mood score for a day (for calendar color coding)
  int? dayMoodScore(DateTime day) {
    return _dayLogs[_dateKey(day)]?.reflection?.moodScore;
  }

  // Clear selected day
  void clearSelection() {
    _selectedDay = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────

  String _dateKey(DateTime date) =>
      DateFormat('yyyy-MM-dd').format(date);

  DateTime _parseKey(String key) =>
      DateFormat('yyyy-MM-dd').parse(key);
}