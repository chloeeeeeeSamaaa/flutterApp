import 'package:cloud_firestore/cloud_firestore.dart';

class SessionModel {
  final String id;
  final String uid;
  final String? intentionId;
  final String label;
  final int durationMinutes;
  final DateTime startedAt;
  final DateTime completedAt;
  final String dateKey;
  final String? notes;          // NEW — optional session notes
  final List<String> tags;      // NEW — e.g. ['#work', '#coding']

  SessionModel({
    required this.id,
    required this.uid,
    this.intentionId,
    required this.label,
    required this.durationMinutes,
    required this.startedAt,
    required this.completedAt,
    required this.dateKey,
    this.notes,
    this.tags = const [],
  });

  factory SessionModel.fromMap(
      Map<String, dynamic> map, String docId) {
    return SessionModel(
      id: docId,
      uid: map['uid'] ?? '',
      intentionId: map['intentionId'],
      label: map['label'] ?? 'Focus Session',
      durationMinutes: map['durationMinutes'] ?? 0,
      startedAt: (map['startedAt'] as Timestamp).toDate(),
      completedAt: (map['completedAt'] as Timestamp).toDate(),
      dateKey: map['dateKey'] ?? '',
      notes: map['notes'],
      tags: map['tags'] != null
          ? List<String>.from(map['tags'])
          : [],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'intentionId': intentionId,
      'label': label,
      'durationMinutes': durationMinutes,
      'startedAt': Timestamp.fromDate(startedAt),
      'completedAt': Timestamp.fromDate(completedAt),
      'dateKey': dateKey,
      'notes': notes,
      'tags': tags,
    };
  }
}