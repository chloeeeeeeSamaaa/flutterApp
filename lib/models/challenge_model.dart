import 'package:cloud_firestore/cloud_firestore.dart';

// The challenge itself (created by admin or seeded)
class ChallengeModel {
  final String id;
  final String title;
  final String description;
  final String emoji;           // Visual icon e.g. "🔥"
  final int goalMinutes;        // Target total focus minutes
  final int durationDays;       // How many days the challenge runs
  final DateTime startDate;
  final DateTime endDate;
  final bool isActive;
  final int participantCount;
  final String category;        // "Focus", "Consistency", "Endurance"

  ChallengeModel({
    required this.id,
    required this.title,
    required this.description,
    required this.emoji,
    required this.goalMinutes,
    required this.durationDays,
    required this.startDate,
    required this.endDate,
    required this.isActive,
    required this.participantCount,
    required this.category,
  });

  factory ChallengeModel.fromMap(
      Map<String, dynamic> map, String docId) {
    return ChallengeModel(
      id: docId,
      title: map['title'] ?? '',
      description: map['description'] ?? '',
      emoji: map['emoji'] ?? '🎯',
      goalMinutes: map['goalMinutes'] ?? 0,
      durationDays: map['durationDays'] ?? 7,
      startDate: (map['startDate'] as Timestamp).toDate(),
      endDate: (map['endDate'] as Timestamp).toDate(),
      isActive: map['isActive'] ?? true,
      participantCount: map['participantCount'] ?? 0,
      category: map['category'] ?? 'Focus',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'emoji': emoji,
      'goalMinutes': goalMinutes,
      'durationDays': durationDays,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
      'isActive': isActive,
      'participantCount': participantCount,
      'category': category,
    };
  }

  // Days remaining until challenge ends
  int get daysRemaining {
    final now = DateTime.now();
    if (now.isAfter(endDate)) return 0;
    return endDate.difference(now).inDays + 1;
  }

  bool get hasEnded => DateTime.now().isAfter(endDate);
}

// A user's membership/progress in a challenge
class ChallengeMember {
  final String id;
  final String challengeId;
  final String uid;
  final String displayName;
  final int minutesLogged;      // Total focus minutes toward goal
  final DateTime joinedAt;
  final DateTime lastUpdatedAt;
  final bool isCompleted;

  ChallengeMember({
    required this.id,
    required this.challengeId,
    required this.uid,
    required this.displayName,
    required this.minutesLogged,
    required this.joinedAt,
    required this.lastUpdatedAt,
    required this.isCompleted,
  });

  factory ChallengeMember.fromMap(
      Map<String, dynamic> map, String docId) {
    return ChallengeMember(
      id: docId,
      challengeId: map['challengeId'] ?? '',
      uid: map['uid'] ?? '',
      displayName: map['displayName'] ?? 'Anonymous',
      minutesLogged: map['minutesLogged'] ?? 0,
      joinedAt: (map['joinedAt'] as Timestamp).toDate(),
      lastUpdatedAt: (map['lastUpdatedAt'] as Timestamp).toDate(),
      isCompleted: map['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'challengeId': challengeId,
      'uid': uid,
      'displayName': displayName,
      'minutesLogged': minutesLogged,
      'joinedAt': Timestamp.fromDate(joinedAt),
      'lastUpdatedAt': Timestamp.fromDate(lastUpdatedAt),
      'isCompleted': isCompleted,
    };
  }

  double progressPercent(int goalMinutes) {
    if (goalMinutes == 0) return 0;
    return (minutesLogged / goalMinutes).clamp(0.0, 1.0);
  }
}