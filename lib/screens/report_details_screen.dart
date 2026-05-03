import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/moderation_service.dart';
import '../providers/moderation_provider.dart';

class ReportDetailsScreen extends ConsumerWidget {
  final String reportId;
  final String type; // 'opinion' or 'battle'

  const ReportDetailsScreen({
    super.key,
    required this.reportId,
    required this.type,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isOpinion = type == 'opinion';
    final moderationService = ref.watch(moderationServiceProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('${isOpinion ? 'Opinion' : 'Battle'} Report Details'),
      ),
      body: FutureBuilder<Map<String, dynamic>?>(
        future: _fetchReportAndContent(moderationService),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Error loading report details'));
          }

          final data = snapshot.data!;
          final report = data['report'] as Map<String, dynamic>;
          final content = data['content'] as Map<String, dynamic>?;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _SectionHeader(title: 'Report Info'),
                Text('Reason: ${report['reason']}'),
                Text('Status: ${report['status']}'),
                const SizedBox(height: 24),
                _SectionHeader(title: 'Content Info'),
                if (content == null)
                  const Text('Content not found or deleted.')
                else ...[
                  if (isOpinion) ...[
                    Text(content['title'] ?? 'No Title', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('DESCRIPTION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.grey)),
                    const SizedBox(height: 4),
                    Text(content['description'] ?? 'No description provided.', style: const TextStyle(fontSize: 14)),
                    const SizedBox(height: 16),
                  ] else ...[
                    Text('Category: ${content['category']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Gender: ${content['gender']}'),
                  ],
                ],
                const SizedBox(height: 32),
                if (report['status'] == 'pending')
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () => _handleDismiss(context, moderationService),
                        icon: const Icon(Icons.check_circle_outline),
                        label: const Text('Dismiss Report'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        onPressed: () => _handleMarkAsFake(context, moderationService, report['reporterId'], data['contentId']),
                        icon: const Icon(Icons.warning_amber_rounded),
                        label: const Text('Mark as Fake Report'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => _handleDelete(
                          context,
                          moderationService,
                          data['contentId'],
                        ),
                        icon: const Icon(Icons.delete_forever),
                        label: const Text('Delete Content'),
                      ),
                    ],
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<Map<String, dynamic>> _fetchReportAndContent(
    ModerationService service,
  ) async {
    final collection = isOpinion ? 'opinion_reports' : 'battle_reports';
    final reportDoc = await FirebaseFirestore.instance
        .collection(collection)
        .doc(reportId)
        .get();

    if (!reportDoc.exists) {
      throw Exception('Report not found');
    }

    final reportData = reportDoc.data()!;
    final contentId = isOpinion
        ? reportData['opinionId']
        : reportData['battleId'];

    final content = isOpinion
        ? await service.getOpinionContent(contentId)
        : await service.getBattleContent(contentId);

    return {
      'report': {...reportData, 'id': reportId},
      'content': content,
      'contentId': contentId, // Pass this along for deletion
    };
  }

  bool get isOpinion => type == 'opinion';

  void _handleDismiss(BuildContext context, ModerationService service) async {
    if (isOpinion) {
      await service.dismissOpinionReport(reportId);
    } else {
      await service.dismissBattleReport(reportId);
    }
    if (context.mounted) Navigator.pop(context);
  }

  void _handleMarkAsFake(BuildContext context, ModerationService service, String? reporterId, String contentId) async {
    if (reporterId == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reporter ID not found')));
      return;
    }

    final _reasonController = TextEditingController();

    final String? reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Fake?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason why this report is considered fake. The reporter will be notified.'),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Admin Action Reason',
                hintText: 'e.g., Reporting harmless content as hate speech.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () {
              if (_reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a reason')));
                return;
              }
              Navigator.pop(context, _reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('PROCEED', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (reason == null) return;

    await service.markAsFakeReport(
      reportId: reportId,
      contentId: contentId,
      reporterId: reporterId,
      adminUserId: 'admin_user',
      reason: reason,
      isOpinion: isOpinion,
    );

    if (context.mounted) Navigator.pop(context);
  }

  void _handleDelete(
    BuildContext context,
    ModerationService service,
    String contentId,
  ) async {
    final _reasonController = TextEditingController();

    final String? reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Deletion'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Please provide a reason for deleting this content. This will be shown to the user.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Admin Action Reason',
                hintText:
                    'e.g., Violates community guidelines regarding hate speech.',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            onPressed: () {
              if (_reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a reason')),
                );
                return;
              }
              Navigator.pop(context, _reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (reason == null) return;

    const adminId = 'admin_user'; // Should come from auth state

    if (isOpinion) {
      await service.deleteOpinion(
        opinionId: contentId,
        reportId: reportId,
        adminUserId: adminId,
        reason: reason,
      );
    } else {
      await service.deleteBattle(
        battleId: contentId,
        reportId: reportId,
        adminUserId: adminId,
        reason: reason,
      );
    }
    if (context.mounted) Navigator.pop(context);
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }
}
