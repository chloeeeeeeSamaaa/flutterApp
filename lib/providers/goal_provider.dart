import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/app_constants.dart';

class GoalProvider extends ChangeNotifier {
  int _dailyGoalMinutes = 120;
  bool _isSaving = false;
  String? _errorMessage;

  int get dailyGoalMinutes => _dailyGoalMinutes;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;

  // Goal options users can pick from
  static const List<GoalOption> goalOptions = [
    GoalOption(minutes: 30, label: '30 min', emoji: '🌱',
        description: 'Light — just getting started'),
    GoalOption(minutes: 60, label: '1 hour', emoji: '⚡',
        description: 'Moderate — building the habit'),
    GoalOption(minutes: 90, label: '1.5 hours', emoji: '🔥',
        description: 'Solid — daily deep work'),
    GoalOption(minutes: 120, label: '2 hours', emoji: '💪',
        description: 'Strong — serious focus'),
    GoalOption(minutes: 180, label: '3 hours', emoji: '🚀',
        description: 'Intense — deep work master'),
    GoalOption(minutes: 240, label: '4 hours', emoji: '💎',
        description: 'Elite — peak performance'),
    GoalOption(minutes: 300, label: '5 hours', emoji: '👑',
        description: 'Legendary — top 1%'),
  ];

  // Load goal from user data
  void loadFromUser(int goalMinutes) {
    _dailyGoalMinutes = goalMinutes;
    notifyListeners();
  }

  // Save goal to Firestore
  Future<bool> saveGoal({
    required String uid,
    required int goalMinutes,
  }) async {
    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await FirebaseFirestore.instance
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .update({'dailyGoalMinutes': goalMinutes});

      _dailyGoalMinutes = goalMinutes;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to save goal.';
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

class GoalOption {
  final int minutes;
  final String label;
  final String emoji;
  final String description;

  const GoalOption({
    required this.minutes,
    required this.label,
    required this.emoji,
    required this.description,
  });
}