import 'package:cloud_firestore/cloud_firestore.dart';

enum ReportStatus { pending, reviewed, dismissed }

abstract class BaseReport {
  final String id;
  final String reporterId;
  final String targetUserId;
  final String reason;
  final ReportStatus status;
  final DateTime timestamp;
  final String type; // 'opinion' or 'battle'

  BaseReport({
    required this.id,
    required this.reporterId,
    required this.targetUserId,
    required this.reason,
    required this.status,
    required this.timestamp,
    required this.type,
  });

  static ReportStatus parseStatus(String? status) {
    switch (status) {
      case 'reviewed':
        return ReportStatus.reviewed;
      case 'dismissed':
        return ReportStatus.dismissed;
      case 'pending':
      default:
        return ReportStatus.pending;
    }
  }
}

class OpinionReport extends BaseReport {
  final String opinionId;

  OpinionReport({
    required super.id,
    required this.opinionId,
    required super.reporterId,
    required super.targetUserId,
    required super.reason,
    required super.status,
    required super.timestamp,
  }) : super(type: 'opinion');

  factory OpinionReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return OpinionReport(
      id: doc.id,
      opinionId: data['opinionId'] ?? '',
      reporterId: data['reporterId'] ?? '',
      targetUserId: data['targetUserId'] ?? '',
      reason: data['reason'] ?? '',
      status: BaseReport.parseStatus(data['status']),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class BattleReport extends BaseReport {
  final String battleId;

  BattleReport({
    required super.id,
    required this.battleId,
    required super.reporterId,
    required super.targetUserId,
    required super.reason,
    required super.status,
    required super.timestamp,
  }) : super(type: 'battle');

  factory BattleReport.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BattleReport(
      id: doc.id,
      battleId: data['battleId'] ?? '',
      reporterId: data['reporterId'] ?? '',
      targetUserId: data['targetUserId'] ?? '',
      reason: data['reason'] ?? '',
      status: BaseReport.parseStatus(data['status']),
      timestamp: (data['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}
