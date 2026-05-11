import 'package:cloud_firestore/cloud_firestore.dart';

class StreakModel {
  final String uid;
  final int currentStreak;      // consecutive days with focus sessions
  final int longestStreak;      // all-time best streak
  final int totalFocusMinutes;  // lifetime total
  final int totalSessions;      // lifetime total sessions
  final int totalReflections;   // lifetime total reflections
  final String? lastActiveDate; // "yyyy-MM-dd" of last logged day
  final DateTime updatedAt;

  StreakModel({
    required this.uid,
    required this.currentStreak,
    required this.longestStreak,
    required this.totalFocusMinutes,
    required this.totalSessions,
    required this.totalReflections,
    this.lastActiveDate,
    required this.updatedAt,
  });

  factory StreakModel.empty(String uid) {
    return StreakModel(
      uid: uid,
      currentStreak: 0,
      longestStreak: 0,
      totalFocusMinutes: 0,
      totalSessions: 0,
      totalReflections: 0,
      lastActiveDate: null,
      updatedAt: DateTime.now(),
    );
  }

  factory StreakModel.fromMap(Map<String, dynamic> map) {
    return StreakModel(
      uid: map['uid'] ?? '',
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      totalFocusMinutes: map['totalFocusMinutes'] ?? 0,
      totalSessions: map['totalSessions'] ?? 0,
      totalReflections: map['totalReflections'] ?? 0,
      lastActiveDate: map['lastActiveDate'],
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'totalFocusMinutes': totalFocusMinutes,
      'totalSessions': totalSessions,
      'totalReflections': totalReflections,
      'lastActiveDate': lastActiveDate,
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }

  StreakModel copyWith({
    int? currentStreak,
    int? longestStreak,
    int? totalFocusMinutes,
    int? totalSessions,
    int? totalReflections,
    String? lastActiveDate,
  }) {
    return StreakModel(
      uid: uid,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      totalFocusMinutes:
          totalFocusMinutes ?? this.totalFocusMinutes,
      totalSessions: totalSessions ?? this.totalSessions,
      totalReflections: totalReflections ?? this.totalReflections,
      lastActiveDate: lastActiveDate ?? this.lastActiveDate,
      updatedAt: DateTime.now(),
    );
  }

  // Convenience getters
  double get totalFocusHours => totalFocusMinutes / 60;
  String get formattedHours =>
      totalFocusHours.toStringAsFixed(1);
}