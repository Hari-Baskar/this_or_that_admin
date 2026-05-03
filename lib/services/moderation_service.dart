import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:rxdart/rxdart.dart';

import '../models/report_model.dart';
import 'notification_service.dart';

class ModerationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;

  // Fetch User Profile
  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _firestore.collection('users').doc(uid).get();
    return doc.data();
  }

  // Fetch Pending Opinion Reports
  Stream<List<OpinionReport>> getPendingOpinionReports() {
    return _firestore
        .collection('opinion_reports')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => OpinionReport.fromFirestore(doc))
              .toList(),
        );
  }

  // Fetch Pending Battle Reports
  Stream<List<BattleReport>> getPendingBattleReports() {
    return _firestore
        .collection('battle_reports')
        .where('status', isEqualTo: 'pending')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((doc) => BattleReport.fromFirestore(doc))
              .toList(),
        );
  }

  // Fetch All Pending Reports (Combined)
  Stream<List<BaseReport>> getAllPendingReports() {
    return CombineLatestStream.combine2<List<OpinionReport>, List<BattleReport>, List<BaseReport>>(
      getPendingOpinionReports(),
      getPendingBattleReports(),
      (List<OpinionReport> opinions, List<BattleReport> battles) {
        final List<BaseReport> combined = [...opinions, ...battles];
        combined.sort((a, b) => b.timestamp.compareTo(a.timestamp));
        return combined;
      },
    );
  }

  // Fetch Opinion Content
  Future<Map<String, dynamic>?> getOpinionContent(String opinionId) async {
    final doc = await _firestore.collection('opinions').doc(opinionId).get();
    return doc.data();
  }

  // Fetch Battle Content
  Future<Map<String, dynamic>?> getBattleContent(String battleId) async {
    final doc = await _firestore.collection('battles').doc(battleId).get();
    return doc.data();
  }

  // Action: Log Activity
  Future<void> _logActivity({
    required String toUserId,
    required String title,
    required String body,
    required String type,
    Map<String, dynamic>? extraData,
  }) async {
    await _firestore.collection('activities').add({
      'toUserId': toUserId,
      'fromUserId': 'system',
      'fromUserName': 'System',
      'fromUserProfilePic': null, // System doesn't have a profile pic
      'title': title,
      'body': body,
      'type': type,
      'isRead': false,
      'createdAt': FieldValue.serverTimestamp(),
      if (extraData != null) ...extraData,
    });
  }

  // Action: Delete Opinion
  Future<void> deleteOpinion({
    required String opinionId,
    required String reportId,
    required String adminUserId,
    required String reason,
  }) async {
    // 1. Check report status to prevent duplicate actions
    final reportDoc = await _firestore.collection('opinion_reports').doc(reportId).get();
    if (!reportDoc.exists || reportDoc.data()?['status'] != 'pending') {
      return; // Already processed
    }

    final opinionDoc = await getOpinionContent(opinionId);
    if (opinionDoc == null) return;

    final batch = _firestore.batch();

    // Delete from opinions and posts
    batch.delete(_firestore.collection('opinions').doc(opinionId));
    batch.delete(_firestore.collection('posts').doc(opinionId));

    // Update Report Status
    batch.update(_firestore.collection('opinion_reports').doc(reportId), {
      'status': 'reviewed',
      'action': 'deleted',
      'actionBy': adminUserId,
      'actionAt': FieldValue.serverTimestamp(),
      'adminReason': reason,
    });

    await batch.commit();

    final postImage = (opinionDoc['imageUrls'] as List?)?.isNotEmpty == true ? (opinionDoc['imageUrls'] as List)[0] : '';

    // 1. Log Activity for Poster
    await _logActivity(
      toUserId: opinionDoc['userId'] as String,
      title: 'Content Deleted',
      body: 'Your opinion "${opinionDoc['title']}" was deleted. Reason: $reason',
      type: 'moderation_delete',
      extraData: {
        'postId': opinionId,
        'contentType': 'opinion',
        'isOpinion': true,
        'commentText': reason,
        'postImage': postImage,
      },
    );

    // 2. Delete Images from Storage
    final imageUrls = List<String>.from(opinionDoc['imageUrls'] ?? []);
    for (var url in imageUrls) {
      if (url.isNotEmpty) {
        try {
          await _storage.refFromURL(url).delete();
        } catch (e) {
          print('Error deleting image: $e');
        }
      }
    }

    // 3. (Handled by Cloud Function automatically)
  }

  // Action: Delete Battle
  Future<void> deleteBattle({
    required String battleId,
    required String reportId,
    required String adminUserId,
    required String reason,
  }) async {
    // 1. Check report status to prevent duplicate actions
    final reportDoc = await _firestore.collection('battle_reports').doc(reportId).get();
    if (!reportDoc.exists || reportDoc.data()?['status'] != 'pending') {
      return; // Already processed
    }

    final battleDoc = await getBattleContent(battleId);
    if (battleDoc == null) return;

    final batch = _firestore.batch();

    // Delete from battles and posts
    batch.delete(_firestore.collection('battles').doc(battleId));
    batch.delete(_firestore.collection('posts').doc(battleId));

    // Update Report Status
    batch.update(_firestore.collection('battle_reports').doc(reportId), {
      'status': 'reviewed',
      'action': 'deleted',
      'actionBy': adminUserId,
      'actionAt': FieldValue.serverTimestamp(),
      'adminReason': reason,
    });

    await batch.commit();

    // 1. Log Activities for Posters
    final posters = [battleDoc['userAId'], battleDoc['userBId']];
    final postImage = battleDoc['imageA'] ?? '';
    for (var uid in posters) {
      if (uid != null) {
        await _logActivity(
          toUserId: uid as String,
          title: 'Battle Deleted',
          body: 'Your battle was deleted. Reason: $reason',
          type: 'moderation_delete',
          extraData: {
            'postId': battleId,
            'contentType': 'battle',
            'isBattle': true,
            'commentText': reason,
            'postImage': postImage,
          },
        );
      }
    }

    // 2. Delete Images from Storage
    final images = [battleDoc['imageA'], battleDoc['imageB']];
    for (var url in images) {
      if (url != null && url is String && url.isNotEmpty) {
        try {
          await _storage.refFromURL(url).delete();
        } catch (e) {
          print('Error deleting image: $e');
        }
      }
    }

    // 3. (Handled by Cloud Function automatically)
  }

  // Action: Mark as Fake Report
  Future<void> markAsFakeReport({
    required String reportId,
    required String contentId,
    required String reporterId,
    required String adminUserId,
    required String reason,
    required bool isOpinion,
  }) async {
    final collection = isOpinion ? 'opinion_reports' : 'battle_reports';
    
    // 1. Fetch report to check current status and prevent duplicate actions
    final reportDoc = await _firestore.collection(collection).doc(reportId).get();
    if (!reportDoc.exists || reportDoc.data()?['status'] != 'pending') {
      return; // Already processed
    }

    // 2. Fetch content to get image
    final content = isOpinion 
        ? await getOpinionContent(contentId) 
        : await getBattleContent(contentId);
    
    String postImage = '';
    if (content != null) {
      if (isOpinion) {
        postImage = (content['imageUrls'] as List?)?.isNotEmpty == true ? (content['imageUrls'] as List)[0] : '';
      } else {
        postImage = content['imageA'] ?? '';
      }
    }

    await _firestore.collection(collection).doc(reportId).update({
      'status': 'dismissed',
      'action': 'fake_report',
      'actionBy': adminUserId,
      'actionAt': FieldValue.serverTimestamp(),
      'adminReason': reason,
    });

    // 1. Log Activity for Reporter
    await _logActivity(
      toUserId: reporterId,
      title: 'Report Warning',
      body: 'Your recent report was marked as fake/misleading. Please use the reporting tool responsibly.',
      type: 'fake_report_warning',
      extraData: {
        'commentText': reason,
        'postId': contentId,
        'postImage': postImage,
        'isOpinion': isOpinion,
        'isBattle': !isOpinion,
      },
    );

    // 2. (Handled by Cloud Function automatically)
  }


  // Action: Dismiss Opinion Report
  Future<void> dismissOpinionReport(String reportId) async {
    await _firestore.collection('opinion_reports').doc(reportId).update({
      'status': 'dismissed',
    });
  }

  // Action: Dismiss Battle Report
  Future<void> dismissBattleReport(String reportId) async {
    await _firestore.collection('battle_reports').doc(reportId).update({
      'status': 'dismissed',
    });
  }

  // Fetch Stats
  Future<Map<String, int>> getStats() async {
    final usersCount = await _firestore.collection('users').count().get();
    final opinionsCount = await _firestore.collection('opinions').count().get();
    final battlesCount = await _firestore.collection('battles').count().get();

    return {
      'users': usersCount.count ?? 0,
      'opinions': opinionsCount.count ?? 0,
      'battles': battlesCount.count ?? 0,
    };
  }
}
