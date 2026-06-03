import 'package:cloud_firestore/cloud_firestore.dart';

class BeaconModel {
  final String id;
  final String hostUid;
  final String hostName;
  final int hostAvatarIndex;
  final String location;
  final String status;
  final String tag;
  final bool active;
  final DateTime createdAt;

  BeaconModel({
    required this.id,
    required this.hostUid,
    required this.hostName,
    required this.hostAvatarIndex,
    required this.location,
    required this.status,
    required this.tag,
    required this.active,
    required this.createdAt,
  });

  factory BeaconModel.fromMap(Map<String, dynamic> map, String documentId) {
    return BeaconModel(
      id: documentId,
      hostUid: map['hostUid'] ?? '',
      hostName: map['hostName'] ?? '',
      hostAvatarIndex: map['hostAvatarIndex'] ?? 0,
      location: map['location'] ?? '',
      status: map['status'] ?? '',
      tag: map['tag'] ?? '',
      active: map['active'] ?? true,
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'hostUid': hostUid,
      'hostName': hostName,
      'hostAvatarIndex': hostAvatarIndex,
      'location': location,
      'status': status,
      'tag': tag,
      'active': active,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
