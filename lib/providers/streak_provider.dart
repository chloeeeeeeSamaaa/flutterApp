import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/streak_model.dart';
import '../models/session_model.dart';
import '../models/reflection_model.dart';
import '../services/firestore_service.dart';
import '../services/streak_service.dart';

class StreakProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final StreakService _streakService = StreakService();

  StreakModel? _streak;
  List<WeekDay> _weekData = [];
  bool _isLoading = false;
  bool _isRecalculating = false;
  String? _errorMessage;

  StreakModel? get streak => _streak;
  List<WeekDay> get weekData => _weekData;
  bool get isLoading => _isLoading;
  bool get isRecalculating => _isRecalculating;
  String? get errorMessage => _errorMessage;

  int get currentStreak => _streak?.currentStreak ?? 0;
  int get longestStreak => _streak?.longestStreak ?? 0;
  int get totalMinutes => _streak?.totalFocusMinutes ?? 0;
  int get totalSessions => _streak?.totalSessions ?? 0;
  int get totalReflections => _streak?.totalReflections ?? 0;
  double get totalHours => totalMinutes / 60;

  // Load streak from Firestore
  Future<void> loadStreak(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      _streak = await _firestoreService.fetchStreak(uid) ??
          StreakModel.empty(uid);
    } catch (e) {
      _errorMessage = 'Failed to load streak.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Full recalculation — fetches all data and recomputes
  // Call this after saving a session or reflection
  Future<void> recalculate({
    required String uid,
    required List<SessionModel> recentSessions,
    required List<ReflectionModel> recentReflections,
  }) async {
    _isRecalculating = true;
    notifyListeners();

    try {
      // Fetch all-time data for accurate streak/total calc
      final fromKey = '2024-01-01';
      final toKey = DateFormat('yyyy-MM-dd')
          .format(DateTime.now());

      final allSessions =
          await _firestoreService.fetchSessionsInRange(
        uid: uid,
        fromDateKey: fromKey,
        toDateKey: toKey,
      );

      final allReflections =
          await _firestoreService.fetchReflectionsInRange(
        uid: uid,
        fromDateKey: fromKey,
        toDateKey: toKey,
      );

      // Build summaries and compute streaks
      final summaries = _streakService.buildDaySummaries(
        sessions: allSessions,
        reflections: allReflections,
      );

      final existing =
          _streak ?? StreakModel.empty(uid);

      final updated = _streakService.computeUpdatedStreak(
        existing: existing,
        allSummaries: summaries,
        totalSessions: allSessions.length,
        totalReflections: allReflections.length,
      );

      // Build weekly bar chart data
      _weekData = _streakService.buildWeekData(summaries);

      // Save to Firestore
      await _firestoreService.saveStreak(updated);

      // Also update the user document so Today screen badge is fresh
      await _firestoreService.updateUserStreak(
        uid: uid,
        currentStreak: updated.currentStreak,
        longestStreak: updated.longestStreak,
        totalFocusMinutes: updated.totalFocusMinutes,
      );

      _streak = updated;
    } catch (e) {
      _errorMessage = 'Failed to recalculate streak.';
    } finally {
      _isRecalculating = false;
      notifyListeners();
    }
  }

  // Load weekly bar data (lighter — no full recalc)
  Future<void> loadWeekData({
    required String uid,
  }) async {
    try {
      final fromKey = DateFormat('yyyy-MM-dd')
          .format(DateTime.now().subtract(const Duration(days: 6)));
      final toKey = DateFormat('yyyy-MM-dd')
          .format(DateTime.now());

      final sessions =
          await _firestoreService.fetchSessionsInRange(
        uid: uid,
        fromDateKey: fromKey,
        toDateKey: toKey,
      );

      final reflections =
          await _firestoreService.fetchReflectionsInRange(
        uid: uid,
        fromDateKey: fromKey,
        toDateKey: toKey,
      );

      final summaries = _streakService.buildDaySummaries(
        sessions: sessions,
        reflections: reflections,
      );

      _weekData = _streakService.buildWeekData(summaries);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to load week data.';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}