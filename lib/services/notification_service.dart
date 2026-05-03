import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class NotificationService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // IMPORTANT: Replace with your actual FCM Server Key (Legacy)
  static const String _fcmUrl = 'https://fcm.googleapis.com/fcm/send';
  static const String _serverKey = 'YOUR_FCM_SERVER_KEY_HERE';

  /// Sends a notification to all registered admins.
  static Future<void> notifyAllAdmins({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final adminSnapshot = await _firestore
          .collection('admin')
          .where('role', isEqualTo: 'admin')
          .get();

      final List<String> tokens = adminSnapshot.docs
          .map((doc) => doc.data()['fcmToken'] as String?)
          .where((token) => token != null && token.isNotEmpty)
          .cast<String>()
          .toList();

      if (tokens.isEmpty) return;

      await _sendMulticast(tokens, title, body, null, data);
    } catch (e) {
      debugPrint("Error notifying admins: $e");
    }
  }

  /// Sends a notification to a specific user.
  static Future<void> notifyUser({
    required String userId,
    required String title,
    required String body,
    String? imageUrl,
    Map<String, dynamic>? data,
  }) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final String? token = userDoc.data()?['fcmToken'];

      if (token == null || token.isEmpty) return;

      await _sendMulticast([token], title, body, imageUrl, data);
    } catch (e) {
      debugPrint("Error notifying user $userId: $e");
    }
  }

  static Future<void> _sendMulticast(
    List<String> tokens,
    String title,
    String body,
    String? imageUrl,
    Map<String, dynamic>? data,
  ) async {
    final payload = {
      'registration_ids': tokens,
      'notification': {
        'title': title,
        'body': body,
        'sound': 'default',
        'badge': '1',
        if (imageUrl != null && imageUrl.isNotEmpty) 'image': imageUrl,
      },
      'data': {
        'title': title,
        'body': body,
        ...?data,
        if (imageUrl != null && imageUrl.isNotEmpty) 'imageUrl': imageUrl,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
      'priority': 'high',
    };

    final response = await http.post(
      Uri.parse(_fcmUrl),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'key=$_serverKey',
      },
      body: jsonEncode(payload),
    );

    if (response.statusCode != 200) {
      debugPrint("FCM Error: ${response.body}");
    }
  }
}
