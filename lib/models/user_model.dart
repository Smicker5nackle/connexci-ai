import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String major;
  final String year;
  final int avatarIndex;
  final List<String> tags;
  final DateTime createdAt;

  UserModel({
    required this.uid,
    required this.name,
    required this.major,
    required this.year,
    required this.avatarIndex,
    required this.tags,
    required this.createdAt,
  });

  factory UserModel.fromMap(Map<String, dynamic> map, String documentId) {
    return UserModel(
      uid: documentId,
      name: map['name'] ?? '',
      major: map['major'] ?? '',
      year: map['year'] ?? '',
      avatarIndex: map['avatarIndex'] ?? 0,
      tags: List<String>.from(map['tags'] ?? []),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'major': major,
      'year': year,
      'avatarIndex': avatarIndex,
      'tags': tags,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
