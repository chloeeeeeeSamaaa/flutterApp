import 'dart:async';
import 'package:flutter/material.dart';
import '../models/session_model.dart';
import '../services/firestore_service.dart';
import '../services/notification_service.dart';
import '../utils/helpers.dart';
import '../utils/app_constants.dart';

// Which phase the timer is in
enum TimerPhase { focus, shortBreak, longBreak }

// What the timer is doing right now
enum TimerState { idle, running, paused, completed }

class SessionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();
  final NotificationService _notificationService = NotificationService();

  // ── Today's sessions ──────────────────────────────────────
  List<SessionModel> _todaySessions = [];
  bool _isLoading = false;
  String? _errorMessage;

  List<SessionModel> get todaySessions => _todaySessions;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  int get totalMinutesToday =>
      _todaySessions.fold(0, (sum, s) => sum + s.durationMinutes);

  int get sessionCountToday => _todaySessions.length;

  double progressTowardGoal(int goalMinutes) {
    if (goalMinutes == 0) return 0;
    return (totalMinutesToday / goalMinutes).clamp(0.0, 1.0);
  }

  // ── Timer state ───────────────────────────────────────────
  TimerPhase _phase = TimerPhase.focus;
  TimerState _timerState = TimerState.idle;
  Timer? _ticker;
  int _secondsRemaining = AppConstants.defaultFocusMinutes * 60;
  int _totalSeconds = AppConstants.defaultFocusMinutes * 60;
  int _completedFocusSessions = 0;
  DateTime? _sessionStartedAt;
  String _sessionLabel = 'Deep Work';
  int _selectedFocusMinutes = AppConstants.defaultFocusMinutes;

  // Getters for timer
  TimerPhase get phase => _phase;
  TimerState get timerState => _timerState;
  int get secondsRemaining => _secondsRemaining;
  int get totalSeconds => _totalSeconds;
  int get completedFocusSessions => _completedFocusSessions;
  String get sessionLabel => _sessionLabel;
  int get selectedFocusMinutes => _selectedFocusMinutes;
  bool get isRunning => _timerState == TimerState.running;
  bool get isPaused => _timerState == TimerState.paused;
  bool get isIdle => _timerState == TimerState.idle;
  bool get isCompleted => _timerState == TimerState.completed;

  // Progress 0.0 → 1.0 (counts DOWN)
  double get timerProgress {
    if (_totalSeconds == 0) return 0;
    return 1 - (_secondsRemaining / _totalSeconds);
  }

  // ── Timer controls ────────────────────────────────────────

  void setLabel(String label) {
    _sessionLabel = label;
    notifyListeners();
  }

  void setFocusMinutes(int minutes) {
    _selectedFocusMinutes = minutes;
    if (_timerState == TimerState.idle && _phase == TimerPhase.focus) {
      _secondsRemaining = minutes * 60;
      _totalSeconds = minutes * 60;
      notifyListeners();
    }
  }

  void startTimer() {
    if (_timerState == TimerState.running) return;

    if (_timerState == TimerState.idle) {
      _sessionStartedAt = DateTime.now();
    }

    _timerState = TimerState.running;
    notifyListeners();

    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_secondsRemaining > 0) {
        _secondsRemaining--;
        notifyListeners();
      } else {
        _onTimerComplete();
      }
    });
  }

  void pauseTimer() {
    _ticker?.cancel();
    _timerState = TimerState.paused;
    notifyListeners();
  }

  void resumeTimer() => startTimer();

  // Reset current phase back to full time
  void resetTimer() {
    _ticker?.cancel();
    _timerState = TimerState.idle;
    _secondsRemaining = _phaseSeconds(_phase);
    _totalSeconds = _secondsRemaining;
    _sessionStartedAt = null;
    notifyListeners();
  }

  // Skip to next phase without saving
  void skipPhase() {
    _ticker?.cancel();
    _advancePhase(save: false);
  }

  // Called when timer hits zero
  Future<void> _onTimerComplete() async {
    _ticker?.cancel();
    _timerState = TimerState.completed;
    notifyListeners();

    if (_phase == TimerPhase.focus) {
      _completedFocusSessions++;
      await _notificationService.showSessionCompleteNotification(
        label: _sessionLabel,
        durationMinutes: _selectedFocusMinutes,
      );
    } else {
      await _notificationService.showBreakCompleteNotification();
    }
  }

  // Save session to Firestore and advance to break
 Future<bool> saveAndContinue({
  required String uid,
  String? intentionId,
  String? notes,              // NEW
  List<String> tags = const [], // NEW
}) async {
  if (_phase != TimerPhase.focus) {
    _advancePhase(save: false);
    return true;
  }

  final success = await saveSession(
    uid: uid,
    label: _sessionLabel,
    durationMinutes: _selectedFocusMinutes,
    startedAt: _sessionStartedAt ?? DateTime.now(),
    intentionId: intentionId,
    notes: notes,             // NEW
    tags: tags,               // NEW
  );

  if (success) {
    _advancePhase(save: true);
  }
  return success;
}

  // Move to next phase (focus → break → focus)
  void _advancePhase({required bool save}) {
    if (_phase == TimerPhase.focus) {
      // After 4 focus sessions → long break
      final isLongBreak = _completedFocusSessions %
              AppConstants.sessionsBeforeLongBreak ==
          0;
      _phase =
          isLongBreak ? TimerPhase.longBreak : TimerPhase.shortBreak;
    } else {
      _phase = TimerPhase.focus;
    }

    _timerState = TimerState.idle;
    _secondsRemaining = _phaseSeconds(_phase);
    _totalSeconds = _secondsRemaining;
    _sessionStartedAt = null;
    notifyListeners();
  }

  int _phaseSeconds(TimerPhase phase) {
    switch (phase) {
      case TimerPhase.focus:
        return _selectedFocusMinutes * 60;
      case TimerPhase.shortBreak:
        return AppConstants.defaultShortBreakMinutes * 60;
      case TimerPhase.longBreak:
        return AppConstants.defaultLongBreakMinutes * 60;
    }
  }

  // Fully reset everything when leaving timer screen
  void resetAll() {
    _ticker?.cancel();
    _phase = TimerPhase.focus;
    _timerState = TimerState.idle;
    _secondsRemaining = _selectedFocusMinutes * 60;
    _totalSeconds = _secondsRemaining;
    _completedFocusSessions = 0;
    _sessionStartedAt = null;
    notifyListeners();
  }

  // ── Firestore session methods ─────────────────────────────

  Future<void> loadTodaySessions(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      _todaySessions = await _firestoreService.fetchSessionsForDay(
        uid: uid,
        dateKey: Helpers.todayKey(),
      );
    } catch (e) {
      _errorMessage = 'Failed to load sessions.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

 Future<bool> saveSession({
  required String uid,
  required String label,
  required int durationMinutes,
  required DateTime startedAt,
  String? intentionId,
  String? notes,              // NEW
  List<String> tags = const [], // NEW
}) async {
  try {
    final session = await _firestoreService.saveSession(
      uid: uid,
      label: label,
      durationMinutes: durationMinutes,
      startedAt: startedAt,
      dateKey: Helpers.todayKey(),
      intentionId: intentionId,
      notes: notes,           // NEW
      tags: tags,             // NEW
    );
    _todaySessions.add(session);
    notifyListeners();
    return true;
  } catch (e) {
    _errorMessage = 'Failed to save session.';
    notifyListeners();
    return false;
  }
}

  Future<void> deleteSession(String sessionId) async {
    try {
      await _firestoreService.deleteSession(sessionId);
      _todaySessions.removeWhere((s) => s.id == sessionId);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to delete session.';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}