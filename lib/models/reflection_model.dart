import 'package:cloud_firestore/cloud_firestore.dart';

class ReflectionModel {
  final String id;
  final String uid;
  final String dateKey;        // "2026-04-25"
  final int moodScore;         // 1–5 (1=terrible, 5=great)
  final String moodLabel;      // "Great", "Good", etc.
  final String journalText;    // Free-write reflection
  final String? highlight;     // Best moment of the day
  final String? improvement;   // What to do better tomorrow
  final int totalFocusMinutes; // Snapshot of day's total
  final int sessionCount;      // Snapshot of session count
  final DateTime createdAt;
  final DateTime? updatedAt;

  ReflectionModel({
    required this.id,
    required this.uid,
    required this.dateKey,
    required this.moodScore,
    required this.moodLabel,
    required this.journalText,
    this.highlight,
    this.improvement,
    required this.totalFocusMinutes,
    required this.sessionCount,
    required this.createdAt,
    this.updatedAt,
  });

  factory ReflectionModel.fromMap(Map<String, dynamic> map, String docId) {
    return ReflectionModel(
      id: docId,
      uid: map['uid'] ?? '',
      dateKey: map['dateKey'] ?? '',
      moodScore: map['moodScore'] ?? 3,
      moodLabel: map['moodLabel'] ?? 'Okay',
      journalText: map['journalText'] ?? '',
      highlight: map['highlight'],
      improvement: map['improvement'],
      totalFocusMinutes: map['totalFocusMinutes'] ?? 0,
      sessionCount: map['sessionCount'] ?? 0,
      createdAt: (map['createdAt'] as Timestamp).toDate(),
      updatedAt: map['updatedAt'] != null
          ? (map['updatedAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'dateKey': dateKey,
      'moodScore': moodScore,
      'moodLabel': moodLabel,
      'journalText': journalText,
      'highlight': highlight,
      'improvement': improvement,
      'totalFocusMinutes': totalFocusMinutes,
      'sessionCount': sessionCount,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt':
          updatedAt != null ? Timestamp.fromDate(updatedAt!) : null,
    };
  }

  ReflectionModel copyWith({
    int? moodScore,
    String? moodLabel,
    String? journalText,
    String? highlight,
    String? improvement,
    DateTime? updatedAt,
  }) {
    return ReflectionModel(
      id: id,
      uid: uid,
      dateKey: dateKey,
      moodScore: moodScore ?? this.moodScore,
      moodLabel: moodLabel ?? this.moodLabel,
      journalText: journalText ?? this.journalText,
      highlight: highlight ?? this.highlight,
      improvement: improvement ?? this.improvement,
      totalFocusMinutes: totalFocusMinutes,
      sessionCount: sessionCount,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
} 