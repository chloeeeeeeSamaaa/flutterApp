import 'package:flutter/material.dart';
import '../models/reflection_model.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';

class ReflectionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  ReflectionModel? _todayReflection;
  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;

  ReflectionModel? get todayReflection => _todayReflection;
  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  bool get hasReflection => _todayReflection != null;

  // Load today's reflection
  Future<void> loadTodayReflection(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      _todayReflection = await _firestoreService.fetchReflection(
        uid: uid,
        dateKey: Helpers.todayKey(),
      );
    } catch (e) {
      _errorMessage = 'Failed to load reflection.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Save or update today's reflection
  Future<bool> saveReflection({
    required String uid,
    required int moodScore,
    required String moodLabel,
    required String journalText,
    required int totalFocusMinutes,
    required int sessionCount,
    String? highlight,
    String? improvement,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _todayReflection = await _firestoreService.saveReflection(
        uid: uid,
        dateKey: Helpers.todayKey(),
        moodScore: moodScore,
        moodLabel: moodLabel,
        journalText: journalText,
        totalFocusMinutes: totalFocusMinutes,
        sessionCount: sessionCount,
        highlight: highlight,
        improvement: improvement,
        existingId: _todayReflection?.id,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save reflection.';
      notifyListeners();
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}