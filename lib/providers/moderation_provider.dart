import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/report_model.dart';
import '../services/moderation_service.dart';

final moderationServiceProvider = Provider((ref) => ModerationService());

final pendingOpinionReportsProvider = StreamProvider<List<OpinionReport>>((ref) {
  return ref.watch(moderationServiceProvider).getPendingOpinionReports();
});

final pendingBattleReportsProvider = StreamProvider<List<BattleReport>>((ref) {
  return ref.watch(moderationServiceProvider).getPendingBattleReports();
});

final combinedPendingReportsProvider = StreamProvider<List<BaseReport>>((ref) {
  return ref.watch(moderationServiceProvider).getAllPendingReports();
});
