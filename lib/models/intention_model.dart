import 'package:cloud_firestore/cloud_firestore.dart';

class IntentionModel {
  final String id;
  final String uid;
  final String text;
  final DateTime date;
  final bool isCompleted;

  IntentionModel({
    required this.id,
    required this.uid,
    required this.text,
    required this.date,
    this.isCompleted = false,
  });

  factory IntentionModel.fromMap(Map<String, dynamic> map, String docId) {
    return IntentionModel(
      id: docId,
      uid: map['uid'] ?? '',
      text: map['text'] ?? '',
      date: (map['date'] as Timestamp).toDate(),
      isCompleted: map['isCompleted'] ?? false,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'text': text,
      'date': Timestamp.fromDate(date),
      'isCompleted': isCompleted,
    };
  }

  IntentionModel copyWith({String? text, bool? isCompleted}) {
    return IntentionModel(
      id: id,
      uid: uid,
      text: text ?? this.text,
      date: date,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}