import 'package:flutter/material.dart';
import '../models/challenge_model.dart';
import '../services/firestore_service.dart';
import '../utils/helpers.dart';

class ChallengeProvider extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  List<ChallengeModel> _challenges = [];
  List<ChallengeMember> _userMemberships = [];
  List<ChallengeMember> _leaderboard = [];
  ChallengeModel? _selectedChallenge;

  bool _isLoading = false;
  bool _isLoadingLeaderboard = false;
  bool _isJoining = false;
  String? _errorMessage;

  // Getters
  List<ChallengeModel> get challenges => _challenges;
  List<ChallengeMember> get userMemberships => _userMemberships;
  List<ChallengeMember> get leaderboard => _leaderboard;
  ChallengeModel? get selectedChallenge => _selectedChallenge;
  bool get isLoading => _isLoading;
  bool get isLoadingLeaderboard => _isLoadingLeaderboard;
  bool get isJoining => _isJoining;
  String? get errorMessage => _errorMessage;

  // Active challenges only
  List<ChallengeModel> get activeChallenges =>
      _challenges.where((c) => c.isActive && !c.hasEnded).toList();

  // Past challenges
  List<ChallengeModel> get pastChallenges =>
      _challenges.where((c) => c.hasEnded).toList();

  // Check if user has joined a challenge
  bool isJoined(String challengeId) {
    return _userMemberships.any(
        (m) => m.challengeId == challengeId);
  }

  // Get user's membership for a challenge
  ChallengeMember? getMembership(String challengeId) {
    try {
      return _userMemberships.firstWhere(
          (m) => m.challengeId == challengeId);
    } catch (_) {
      return null;
    }
  }

  // Load all challenges and user memberships
  Future<void> loadChallenges(String uid) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      // Seed default challenges if Firestore is empty
      await _firestoreService.seedChallengesIfEmpty();

      // Fetch challenges and memberships in parallel
      final results = await Future.wait([
        _firestoreService.fetchAllChallenges(),
        _firestoreService.fetchUserMemberships(uid),
      ]);

      _challenges = results[0] as List<ChallengeModel>;
      _userMemberships = results[1] as List<ChallengeMember>;
    } catch (e) {
      _errorMessage = 'Failed to load challenges.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Join a challenge
  Future<bool> joinChallenge({
    required String challengeId,
    required String uid,
    required String displayName,
  }) async {
    _isJoining = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final membership = await _firestoreService.joinChallenge(
        challengeId: challengeId,
        uid: uid,
        displayName: displayName,
      );

      _userMemberships.add(membership);

      // Update participant count locally
      final index =
          _challenges.indexWhere((c) => c.id == challengeId);
      if (index != -1) {
        final updated = ChallengeModel.fromMap(
          {
            ..._challenges[index].toMap(),
            'participantCount':
                _challenges[index].participantCount + 1,
          },
          challengeId,
        );
        _challenges[index] = updated;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to join challenge.';
      notifyListeners();
      return false;
    } finally {
      _isJoining = false;
      notifyListeners();
    }
  }

  // Leave a challenge
  Future<bool> leaveChallenge({
    required String challengeId,
    required String uid,
  }) async {
    _errorMessage = null;

    try {
      await _firestoreService.leaveChallenge(
        challengeId: challengeId,
        uid: uid,
      );

      _userMemberships
          .removeWhere((m) => m.challengeId == challengeId);

      // Update count locally
      final index =
          _challenges.indexWhere((c) => c.id == challengeId);
      if (index != -1) {
        final updated = ChallengeModel.fromMap(
          {
            ..._challenges[index].toMap(),
            'participantCount':
                (_challenges[index].participantCount - 1)
                    .clamp(0, 999999),
          },
          challengeId,
        );
        _challenges[index] = updated;
      }

      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Failed to leave challenge.';
      notifyListeners();
      return false;
    }
  }

  // Load leaderboard for a challenge
  Future<void> loadLeaderboard(String challengeId) async {
    _isLoadingLeaderboard = true;
    notifyListeners();

    try {
      _leaderboard =
          await _firestoreService.fetchLeaderboard(challengeId);
    } catch (e) {
      _errorMessage = 'Failed to load leaderboard.';
    } finally {
      _isLoadingLeaderboard = false;
      notifyListeners();
    }
  }

  // Select a challenge to view
  void selectChallenge(ChallengeModel challenge) {
    _selectedChallenge = challenge;
    notifyListeners();
  }

  // Sync all joined challenges with latest session data
  Future<void> syncProgress({
    required String uid,
    required int totalMinutesAllTime,
  }) async {
    try {
      for (final membership in _userMemberships) {
        final challenge = _challenges.firstWhere(
          (c) => c.id == membership.challengeId,
          orElse: () => _challenges.first,
        );

        // Fetch sessions within this challenge's date range
        final sessions =
            await _firestoreService.fetchSessionsInRange(
          uid: uid,
          fromDateKey: _dateKey(challenge.startDate),
          toDateKey: _dateKey(challenge.endDate),
        );

        final totalMinutes = sessions.fold(
            0, (sum, s) => sum + s.durationMinutes);

        await _firestoreService.updateChallengeProgress(
          challengeId: membership.challengeId,
          uid: uid,
          minutesLogged: totalMinutes,
          goalMinutes: challenge.goalMinutes,
        );
      }

      // Reload memberships to reflect updated progress
      _userMemberships =
          await _firestoreService.fetchUserMemberships(uid);
      notifyListeners();
    } catch (e) {
      _errorMessage = 'Failed to sync progress.';
      notifyListeners();
    }
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  String _dateKey(DateTime date) {
    return Helpers.todayKey().substring(0, 10) ==
            '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}'
        ? Helpers.todayKey()
        : '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }
}