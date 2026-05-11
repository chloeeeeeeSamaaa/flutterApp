import 'package:flutter/material.dart';
import '../models/intention_model.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';

class IntentionProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  IntentionModel? _todayIntention;
  bool _isLoading = false;
  String? _errorMessage;

  IntentionModel? get todayIntention => _todayIntention;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasIntention => _todayIntention != null;

  // Load today's intention from Firestore
  Future<void> loadTodayIntention(String uid) async {
    _isLoading = true;
    notifyListeners();

    try {
      _todayIntention = await _firestoreService.fetchTodayIntention(
        uid: uid,
        dateKey: Helpers.todayKey(),
      );
    } catch (e) {
      _errorMessage = 'Failed to load intention.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Save or update today's intention
  Future<bool> saveIntention({
    required String uid,
    required String text,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      _todayIntention = await _firestoreService.saveIntention(
        uid: uid,
        text: text,
        dateKey: Helpers.todayKey(),
        existingId: _todayIntention?.id,
      );
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save intention.';
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Mark today's intention as done
  Future<void> completeIntention() async {
    if (_todayIntention == null) return;
    try {
      await _firestoreService.completeIntention(_todayIntention!.id);
      _todayIntention = _todayIntention!.copyWith(isCompleted: true);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to update intention.';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }


// Fetch intention for any specific day (used by history)
  Future<IntentionModel?> fetchIntentionForDay({
    required String uid,
    required String dateKey,
  }) async {
    try {
      return await _firestoreService.fetchTodayIntention(
        uid: uid,
        dateKey: dateKey,
      );
    } catch (e) {
      return null;
    }
  }





}