import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/intention_model.dart';
import '../models/session_model.dart';
import '../utils/app_constants.dart';
import '../models/reflection_model.dart';
import '../models/streak_model.dart';
import '../models/challenge_model.dart';
class FirestoreService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Intentions ────────────────────────────────────────────

  // Save or update today's intention
  Future<IntentionModel> saveIntention({
    required String uid,
    required String text,
    required String dateKey,
    String? existingId,
  }) async {
    final data = {
      'uid': uid,
      'text': text,
      'date': Timestamp.fromDate(DateTime.now()),
      'isCompleted': false,
    };

    if (existingId != null) {
      // Update existing intention
      await _db
          .collection(AppConstants.intentionsCollection)
          .doc(existingId)
          .update({'text': text});

      return IntentionModel.fromMap(data, existingId);
    } else {
      // Create new intention — use dateKey as doc ID so one per day
      final docId = '${uid}_$dateKey';
      await _db
          .collection(AppConstants.intentionsCollection)
          .doc(docId)
          .set(data);

      return IntentionModel.fromMap(data, docId);
    }
  }

  // Fetch today's intention for a user
  Future<IntentionModel?> fetchTodayIntention({
    required String uid,
    required String dateKey,
  }) async {
    final docId = '${uid}_$dateKey';
    final doc = await _db
        .collection(AppConstants.intentionsCollection)
        .doc(docId)
        .get();

    if (!doc.exists || doc.data() == null) return null;
    return IntentionModel.fromMap(doc.data()!, doc.id);
  }

  // Mark intention as completed
  Future<void> completeIntention(String intentionId) async {
    await _db
        .collection(AppConstants.intentionsCollection)
        .doc(intentionId)
        .update({'isCompleted': true});
  }

  // ── Sessions ──────────────────────────────────────────────

  // Save a completed focus session
  // Update saveSession to accept notes and tags:
Future<SessionModel> saveSession({
  required String uid,
  required String label,
  required int durationMinutes,
  required DateTime startedAt,
  required String dateKey,
  String? intentionId,
  String? notes,              // NEW
  List<String> tags = const [], // NEW
}) async {
  final now = DateTime.now();
  final data = {
    'uid': uid,
    'intentionId': intentionId,
    'label': label,
    'durationMinutes': durationMinutes,
    'startedAt': Timestamp.fromDate(startedAt),
    'completedAt': Timestamp.fromDate(now),
    'dateKey': dateKey,
    'notes': notes,           // NEW
    'tags': tags,             // NEW
  };

  final docRef = await _db
      .collection(AppConstants.sessionsCollection)
      .add(data);

  return SessionModel.fromMap(data, docRef.id);
}
  // Fetch all sessions for a specific day
  Future<List<SessionModel>> fetchSessionsForDay({
    required String uid,
    required String dateKey,
  }) async {
    final snapshot = await _db
        .collection(AppConstants.sessionsCollection)
        .where('uid', isEqualTo: uid)
        .where('dateKey', isEqualTo: dateKey)
        .orderBy('startedAt', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => SessionModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Fetch sessions between two date keys (for history/streaks)
  Future<List<SessionModel>> fetchSessionsInRange({
    required String uid,
    required String fromDateKey,
    required String toDateKey,
  }) async {
    final snapshot = await _db
        .collection(AppConstants.sessionsCollection)
        .where('uid', isEqualTo: uid)
        .where('dateKey', isGreaterThanOrEqualTo: fromDateKey)
        .where('dateKey', isLessThanOrEqualTo: toDateKey)
        .orderBy('dateKey', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => SessionModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Delete a session
  Future<void> deleteSession(String sessionId) async {
    await _db
        .collection(AppConstants.sessionsCollection)
        .doc(sessionId)
        .delete();
  }
// ── Reflections ───────────────────────────────────────────

  // Save or update a reflection — one per day per user
  Future<ReflectionModel> saveReflection({
    required String uid,
    required String dateKey,
    required int moodScore,
    required String moodLabel,
    required String journalText,
    required int totalFocusMinutes,
    required int sessionCount,
    String? highlight,
    String? improvement,
    String? existingId,
  }) async {
    final docId = existingId ?? '${uid}_$dateKey';
    final now = DateTime.now();

    final data = {
      'uid': uid,
      'dateKey': dateKey,
      'moodScore': moodScore,
      'moodLabel': moodLabel,
      'journalText': journalText,
      'highlight': highlight,
      'improvement': improvement,
      'totalFocusMinutes': totalFocusMinutes,
      'sessionCount': sessionCount,
      'updatedAt': Timestamp.fromDate(now),
    };

    if (existingId != null) {
      // Update existing reflection
      await _db
          .collection(AppConstants.reflectionsCollection)
          .doc(docId)
          .update(data);
    } else {
      // Create new — set createdAt only on first save
      data['createdAt'] = Timestamp.fromDate(now);
      await _db
          .collection(AppConstants.reflectionsCollection)
          .doc(docId)
          .set(data);
    }

    return ReflectionModel.fromMap(
      {...data, 'createdAt': data['createdAt'] ?? Timestamp.fromDate(now)},
      docId,
    );
  }

  // Fetch a specific day's reflection
  Future<ReflectionModel?> fetchReflection({
    required String uid,
    required String dateKey,
  }) async {
    final docId = '${uid}_$dateKey';
    final doc = await _db
        .collection(AppConstants.reflectionsCollection)
        .doc(docId)
        .get();

    if (!doc.exists || doc.data() == null) return null;
    return ReflectionModel.fromMap(doc.data()!, doc.id);
  }

  // Fetch reflections in a date range (for history)
  Future<List<ReflectionModel>> fetchReflectionsInRange({
    required String uid,
    required String fromDateKey,
    required String toDateKey,
  }) async {
    final snapshot = await _db
        .collection(AppConstants.reflectionsCollection)
        .where('uid', isEqualTo: uid)
        .where('dateKey', isGreaterThanOrEqualTo: fromDateKey)
        .where('dateKey', isLessThanOrEqualTo: toDateKey)
        .orderBy('dateKey', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ReflectionModel.fromMap(doc.data(), doc.id))
        .toList();
  }


// ── Streaks ───────────────────────────────────────────────

  // Fetch the streak document for a user
  Future<StreakModel?> fetchStreak(String uid) async {
    final doc = await _db
        .collection(AppConstants.streaksCollection)
        .doc(uid)
        .get();

    if (!doc.exists || doc.data() == null) return null;
    return StreakModel.fromMap(doc.data()!);
  }

  // Save or update streak document
  Future<void> saveStreak(StreakModel streak) async {
    await _db
        .collection(AppConstants.streaksCollection)
        .doc(streak.uid)
        .set(streak.toMap(), SetOptions(merge: true));
  }

  // Update user document with latest streak numbers
  Future<void> updateUserStreak({
    required String uid,
    required int currentStreak,
    required int longestStreak,
    required int totalFocusMinutes,
  }) async {
    await _db
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update({
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalFocusMinutes': totalFocusMinutes,
      'lastActiveAt': Timestamp.now(),
    });
  }

  // ── Challenges ─────────────────────────────────────────────

  // Fetch all active challenges
  Future<List<ChallengeModel>> fetchActiveChallenges() async {
    final snapshot = await _db
        .collection(AppConstants.challengesCollection)
        .where('isActive', isEqualTo: true)
        .orderBy('startDate', descending: false)
        .get();

    return snapshot.docs
        .map((doc) => ChallengeModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Fetch all challenges (active and past)
  Future<List<ChallengeModel>> fetchAllChallenges() async {
    final snapshot = await _db
        .collection(AppConstants.challengesCollection)
        .orderBy('startDate', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => ChallengeModel.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Join a challenge — creates a member document
  Future<ChallengeMember> joinChallenge({
    required String challengeId,
    required String uid,
    required String displayName,
  }) async {
    final now = DateTime.now();
    final docId = '${challengeId}_$uid';

    // If membership already exists (e.g. from a prior partial write), return it
    final existing = await _db
        .collection(AppConstants.challengeMembersCollection)
        .doc(docId)
        .get();
    if (existing.exists && existing.data() != null) {
      return ChallengeMember.fromMap(existing.data()!, docId);
    }

    final data = {
      'challengeId': challengeId,
      'uid': uid,
      'displayName': displayName,
      'minutesLogged': 0,
      'joinedAt': Timestamp.fromDate(now),
      'lastUpdatedAt': Timestamp.fromDate(now),
      'isCompleted': false,
    };

    await _db
        .collection(AppConstants.challengeMembersCollection)
        .doc(docId)
        .set(data);

    // Participant count is best-effort — don't let it fail the join
    try {
      await _db
          .collection(AppConstants.challengesCollection)
          .doc(challengeId)
          .update({
        'participantCount': FieldValue.increment(1),
      });
    } catch (_) {}

    return ChallengeMember.fromMap(data, docId);
  }

  // Leave a challenge
  Future<void> leaveChallenge({
    required String challengeId,
    required String uid,
  }) async {
    final docId = '${challengeId}_$uid';

    await _db
        .collection(AppConstants.challengeMembersCollection)
        .doc(docId)
        .delete();

    // Decrement participant count
    await _db
        .collection(AppConstants.challengesCollection)
        .doc(challengeId)
        .update({
      'participantCount': FieldValue.increment(-1),
    });
  }

  // Check if user is a member of a challenge
  Future<ChallengeMember?> fetchMembership({
    required String challengeId,
    required String uid,
  }) async {
    final docId = '${challengeId}_$uid';
    final doc = await _db
        .collection(AppConstants.challengeMembersCollection)
        .doc(docId)
        .get();

    if (!doc.exists || doc.data() == null) return null;
    return ChallengeMember.fromMap(doc.data()!, doc.id);
  }

  // Fetch all memberships for a user
  Future<List<ChallengeMember>> fetchUserMemberships(
      String uid) async {
    final snapshot = await _db
        .collection(AppConstants.challengeMembersCollection)
        .where('uid', isEqualTo: uid)
        .get();

    return snapshot.docs
        .map((doc) =>
            ChallengeMember.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Fetch leaderboard for a challenge (top 50)
  Future<List<ChallengeMember>> fetchLeaderboard(
      String challengeId) async {
    final snapshot = await _db
        .collection(AppConstants.challengeMembersCollection)
        .where('challengeId', isEqualTo: challengeId)
        .orderBy('minutesLogged', descending: true)
        .limit(50)
        .get();

    return snapshot.docs
        .map((doc) =>
            ChallengeMember.fromMap(doc.data(), doc.id))
        .toList();
  }

  // Update a user's progress in a challenge
  Future<void> updateChallengeProgress({
    required String challengeId,
    required String uid,
    required int minutesLogged,
    required int goalMinutes,
  }) async {
    final docId = '${challengeId}_$uid';
    final isCompleted = minutesLogged >= goalMinutes;

    await _db
        .collection(AppConstants.challengeMembersCollection)
        .doc(docId)
        .update({
      'minutesLogged': minutesLogged,
      'lastUpdatedAt': Timestamp.now(),
      'isCompleted': isCompleted,
    });
  }

  // Seed default challenges if none exist
  Future<void> seedChallengesIfEmpty() async {
    final snapshot = await _db
        .collection(AppConstants.challengesCollection)
        .limit(1)
        .get();

    if (snapshot.docs.isNotEmpty) return;

    final now = DateTime.now();
    final challenges = [
      {
        'title': '7-Day Focus Starter',
        'description':
            'Log at least 25 minutes of deep work every day for 7 consecutive days. Perfect for building the habit.',
        'emoji': '🌱',
        'goalMinutes': 175,
        'durationDays': 7,
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(
            now.add(const Duration(days: 7))),
        'isActive': true,
        'participantCount': 0,
        'category': 'Consistency',
      },
      {
        'title': '10-Hour Deep Work Sprint',
        'description':
            'Accumulate 10 hours (600 minutes) of focused deep work within 14 days. A serious challenge for serious people.',
        'emoji': '⚡',
        'goalMinutes': 600,
        'durationDays': 14,
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(
            now.add(const Duration(days: 14))),
        'isActive': true,
        'participantCount': 0,
        'category': 'Endurance',
      },
      {
        'title': '30-Day Consistency King',
        'description':
            'Log a focus session every single day for 30 days without breaking the chain. The ultimate test of discipline.',
        'emoji': '👑',
        'goalMinutes': 750,
        'durationDays': 30,
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(
            now.add(const Duration(days: 30))),
        'isActive': true,
        'participantCount': 0,
        'category': 'Consistency',
      },
      {
        'title': 'Weekend Warrior',
        'description':
            'Log 3 hours of deep work across this weekend. Prove that weekends are for growth too.',
        'emoji': '🛡️',
        'goalMinutes': 180,
        'durationDays': 2,
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(
            now.add(const Duration(days: 2))),
        'isActive': true,
        'participantCount': 0,
        'category': 'Focus',
      },
      {
        'title': 'Deep Work Month',
        'description':
            'Log 20 hours of focused work in a single month. For those who are serious about mastery.',
        'emoji': '💎',
        'goalMinutes': 1200,
        'durationDays': 30,
        'startDate': Timestamp.fromDate(now),
        'endDate': Timestamp.fromDate(
            now.add(const Duration(days: 30))),
        'isActive': true,
        'participantCount': 0,
        'category': 'Endurance',
      },
    ];

    final batch = _db.batch();
    for (final challenge in challenges) {
      final ref =
          _db.collection(AppConstants.challengesCollection).doc();
      batch.set(ref, challenge);
    }
    await batch.commit();
  }
}
