import 'package:cloud_firestore/cloud_firestore.dart';



class UserModel {
  final String uid;
  final String email;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime lastActiveAt;
  final int totalFocusMinutes;
  final int currentStreak;
  final int longestStreak;
  final int dailyGoalMinutes;

  UserModel({
    required this.uid,
    required this.email,
    required this.displayName,
    this.photoUrl,
    required this.createdAt,
    required this.lastActiveAt,
    this.totalFocusMinutes = 0,
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.dailyGoalMinutes = 120,
  });

  // Convert Firestore document → UserModel
  factory UserModel.fromMap(Map<String, dynamic> map) {
    return UserModel(
      
      uid: map['uid'] ?? '',
      email: map['email'] ?? '',
      displayName: map['displayName'] ?? '',
      photoUrl: map['photoUrl'],
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      lastActiveAt: (map['lastActiveAt'] as Timestamp).toDate(),
      totalFocusMinutes: map['totalFocusMinutes'] ?? 0,
      currentStreak: map['currentStreak'] ?? 0,
      longestStreak: map['longestStreak'] ?? 0,
      dailyGoalMinutes: map['dailyGoalMinutes'] ?? 120,
    );
  }

  // Convert UserModel → Firestore document
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'email': email,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'createdAt': Timestamp.fromDate(createdAt),
      'lastActiveAt': Timestamp.fromDate(lastActiveAt),
      'totalFocusMinutes': totalFocusMinutes,
      'currentStreak': currentStreak,
      'longestStreak': longestStreak,
      'dailyGoalMinutes': dailyGoalMinutes,
    };
  }

  // Create a copy with updated fields
  UserModel copyWith({
    String? displayName,
    String? photoUrl,
    DateTime? lastActiveAt,
    int? totalFocusMinutes,
    int? currentStreak,
    int? longestStreak,
    int? dailyGoalMinutes,
  }) {
    return UserModel(
      uid: uid,
      email: email,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      createdAt: createdAt,
      lastActiveAt: lastActiveAt ?? this.lastActiveAt,
      totalFocusMinutes: totalFocusMinutes ?? this.totalFocusMinutes,
      currentStreak: currentStreak ?? this.currentStreak,
      longestStreak: longestStreak ?? this.longestStreak,
      dailyGoalMinutes: dailyGoalMinutes ?? this.dailyGoalMinutes,
    );
  }
}