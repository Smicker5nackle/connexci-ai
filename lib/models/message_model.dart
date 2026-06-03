import 'package:cloud_firestore/cloud_firestore.dart';

class MessageModel {
  final String id;
  final String senderUid;
  final String senderName;
  final int senderAvatarIndex;
  final String text;
  final DateTime timestamp;

  MessageModel({
    required this.id,
    required this.senderUid,
    required this.senderName,
    required this.senderAvatarIndex,
    required this.text,
    required this.timestamp,
  });

  factory MessageModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MessageModel(
      id: documentId,
      senderUid: map['senderUid'] ?? '',
      senderName: map['senderName'] ?? '',
      senderAvatarIndex: map['senderAvatarIndex'] ?? 0,
      text: map['text'] ?? '',
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'senderUid': senderUid,
      'senderName': senderName,
      'senderAvatarIndex': senderAvatarIndex,
      'text': text,
      'timestamp': Timestamp.fromDate(timestamp),
    };
  }
}
