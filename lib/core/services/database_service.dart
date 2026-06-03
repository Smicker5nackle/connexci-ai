import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connexci_ai/models/user_model.dart';
import 'package:connexci_ai/models/beacon_model.dart';
import 'package:connexci_ai/models/message_model.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // --- USER OPERATIONS ---

  // Get user profile
  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _db.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        return UserModel.fromMap(doc.data()!, doc.id);
      }
      return null;
    } catch (e) {
      return null;
    }
  }

  // Create or Update user profile
  Future<void> createUserProfile(UserModel user) async {
    try {
      await _db.collection('users').doc(user.uid).set(user.toMap());
    } catch (e) {
      rethrow;
    }
  }

  // --- BEACON OPERATIONS ---

  // Stream all active Beacons (campus broadcasts)
  Stream<List<BeaconModel>> streamActiveBeacons() {
    return _db
        .collection('beacons')
        .where('active', isEqualTo: true)
        .snapshots()
        .map((snapshot) {
      final beacons = snapshot.docs
          .map((doc) => BeaconModel.fromMap(doc.data(), doc.id))
          .toList();
      // Sort in-memory by createdAt descending to bypass composite index requirement
      beacons.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return beacons;
    });
  }

  // Create a new active Beacon
  Future<void> createBeacon(BeaconModel beacon) async {
    try {
      await _db.collection('beacons').doc(beacon.id).set(beacon.toMap());
    } catch (e) {
      rethrow;
    }
  }

  // Deactivate a Beacon (when host terminates or timer expires)
  Future<void> deactivateBeacon(String beaconId) async {
    try {
      await _db.collection('beacons').doc(beaconId).update({'active': false});
    } catch (e) {
      rethrow;
    }
  }

  // --- CHAT OPERATIONS ---

  // Stream real-time messages for a specific Beacon chatroom
  Stream<List<MessageModel>> streamMessages(String beaconId) {
    return _db
        .collection('beacons')
        .doc(beaconId)
        .collection('messages')
        .orderBy('timestamp', descending: false)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
          .toList();
    });
  }

  // Send a message inside a Beacon chatroom
  Future<void> sendMessage(String beaconId, MessageModel message) async {
    try {
      await _db
          .collection('beacons')
          .doc(beaconId)
          .collection('messages')
          .doc(message.id)
          .set(message.toMap());
    } catch (e) {
      rethrow;
    }
  }
}
