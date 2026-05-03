import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/report_model.dart';
import '../services/moderation_service.dart';
import '../providers/moderation_provider.dart';
import 'package:intl/intl.dart';

class ReportCard extends ConsumerStatefulWidget {
  final BaseReport report;

  const ReportCard({
    super.key,
    required this.report,
  });

  @override
  ConsumerState<ReportCard> createState() => _ReportCardState();
}

class _ReportCardState extends ConsumerState<ReportCard> {
  bool get isOpinion => widget.report.type == 'opinion';
  String get contentId => isOpinion 
      ? (widget.report as OpinionReport).opinionId 
      : (widget.report as BattleReport).battleId;


  @override
  void dispose() {
    super.dispose();
  }

  void _showFullScreenImage(BuildContext context, String url) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(
                  url,
                  fit: BoxFit.contain,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return const Center(child: CircularProgressIndicator(color: Colors.white));
                  },
                ),
              ),
            ),
            Positioned(
              top: 40,
              right: 20,
              child: CircleAvatar(
                backgroundColor: Colors.black54,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final moderationService = ref.watch(moderationServiceProvider);
    final reporterId = widget.report.reporterId;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        title: Text(
          isOpinion ? 'Opinion Report' : 'Battle Report',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          'Reason: ${widget.report.reason}',
          style: const TextStyle(color: Colors.redAccent, fontSize: 13),
        ),
        children: [
          FutureBuilder<List<dynamic>>(
            future: Future.wait([
              isOpinion
                  ? moderationService.getOpinionContent(contentId)
                  : moderationService.getBattleContent(contentId),
              moderationService.getUserProfile(reporterId),
            ]),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Center(child: CircularProgressIndicator()),
                );
              }
              if (!snapshot.hasData || snapshot.data![0] == null) {
                return const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('Content not found (already deleted)'),
                );
              }

              final content = snapshot.data![0] as Map<String, dynamic>;
              final reporter = snapshot.data![1] as Map<String, dynamic>?;
              final posterId = isOpinion ? content['userId'] as String? : (content['userAId'] as String? ?? content['userBId'] as String?);

              return FutureBuilder<Map<String, dynamic>?>(
                future: posterId != null ? moderationService.getUserProfile(posterId) : Future.value(null),
                builder: (context, posterSnapshot) {
                  final poster = posterSnapshot.data;

                  return Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // --- CONTENT SECTION ---
                        const Text('CONTENT DETAILS', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: Colors.grey)),
                        const Divider(),
                        if (isOpinion) ...[
                          Text(content['title'] ?? 'No Title', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          const Text('DESCRIPTION', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Text(content['description'] ?? 'No description provided.', style: const TextStyle(fontSize: 14)),
                          const SizedBox(height: 16),
                          if (content['imageUrls'] != null && (content['imageUrls'] as List).isNotEmpty) ...[
                            const Text('IMAGES', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.grey)),
                            const SizedBox(height: 8),
                            SizedBox(
                              height: 200,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: (content['imageUrls'] as List).length,
                                itemBuilder: (context, index) => Padding(
                                  padding: const EdgeInsets.only(right: 8.0),
                                  child: GestureDetector(
                                    onTap: () => _showFullScreenImage(context, content['imageUrls'][index] as String),
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(8),
                                      child: Image.network(
                                        content['imageUrls'][index],
                                        width: 300,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                          ],
                        ]
 else ...[
                          Row(
                            children: [
                              _BattleImage(
                                url: content['imageA'], 
                                label: 'Side A',
                                onTap: (url) => _showFullScreenImage(context, url),
                              ),
                              const SizedBox(width: 8),
                              _BattleImage(
                                url: content['imageB'], 
                                label: 'Side B',
                                onTap: (url) => _showFullScreenImage(context, url),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text('Category: ${content['category']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          Text('Gender: ${content['gender']}'),
                        ],

                        const SizedBox(height: 24),
                        // --- USERS SECTION ---
                        Row(
                          children: [
                            Expanded(child: _UserMiniProfile(title: 'POSTED BY', user: poster)),
                            const SizedBox(width: 16),
                            Expanded(child: _UserMiniProfile(title: 'REPORTED BY', user: reporter)),
                          ],
                        ),

                        const SizedBox(height: 12),

                        const SizedBox(height: 24),
                        // --- ACTIONS SECTION ---
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Text(
                                  DateFormat('MMM dd, HH:mm').format(widget.report.timestamp),
                                  style: const TextStyle(color: Colors.grey, fontSize: 12),
                                ),
                                const Spacer(),
                              ],
                            ),
                            const SizedBox(height: 12),
                            ElevatedButton.icon(
                              onPressed: () => _handleMarkAsFake(context, moderationService, reporterId),
                              icon: const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 18),
                              label: const Text('FAKE REPORT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.orange,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                            const SizedBox(height: 8),
                            ElevatedButton.icon(
                              onPressed: () => _handleDelete(context, moderationService),
                              icon: const Icon(Icons.delete_forever, color: Colors.white, size: 18),
                              label: const Text('DELETE CONTENT', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                padding: const EdgeInsets.symmetric(vertical: 12),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  void _handleMarkAsFake(BuildContext context, ModerationService service, String reporterId) async {
    final _dialogReasonController = TextEditingController();

    final String? reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark as Fake Report?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason why this report is considered fake. The reporter will be warned.'),
            const SizedBox(height: 16),
            TextField(
              controller: _dialogReasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Admin Action Reason',
                hintText: 'Enter reason here...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () {
              if (_dialogReasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a reason')));
                return;
              }
              Navigator.pop(context, _dialogReasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('PROCEED', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (reason == null) return;

    await service.markAsFakeReport(
      reportId: widget.report.id,
      contentId: contentId,
      reporterId: reporterId,
      adminUserId: 'admin_user',
      reason: reason,
      isOpinion: isOpinion,
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Report marked as fake')));
    }
  }

  void _handleDelete(BuildContext context, ModerationService service) async {
    final _dialogReasonController = TextEditingController();

    final String? reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('This will permanently delete the content, notify the user, and log the activity.'),
            const SizedBox(height: 16),
            TextField(
              controller: _dialogReasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Admin Action Reason',
                hintText: 'Enter reason for deletion...',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('CANCEL')),
          ElevatedButton(
            onPressed: () {
              if (_dialogReasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Please enter a reason')));
                return;
              }
              Navigator.pop(context, _dialogReasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('DELETE', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (reason == null) return;

    if (isOpinion) {
      await service.deleteOpinion(
        opinionId: (widget.report as OpinionReport).opinionId,
        reportId: widget.report.id,
        adminUserId: 'admin_user',
        reason: reason,
      );
    } else {
      await service.deleteBattle(
        battleId: (widget.report as BattleReport).battleId,
        reportId: widget.report.id,
        adminUserId: 'admin_user',
        reason: reason,
      );
    }

    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Content deleted')));
    }
  }
}

class _BattleImage extends StatelessWidget {
  final String? url;
  final String label;
  final Function(String) onTap;
  const _BattleImage({required this.url, required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          GestureDetector(
            onTap: () => url != null ? onTap(url!) : null,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                url ?? '',
                height: 150,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => Container(
                  height: 150,
                  color: Colors.grey[300],
                  child: const Icon(Icons.broken_image),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class _UserMiniProfile extends StatelessWidget {
  final String title;
  final Map<String, dynamic>? user;

  const _UserMiniProfile({required this.title, required this.user});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 10, color: Colors.grey)),
        const SizedBox(height: 8),
        Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundImage: user?['profilePicUrl'] != null ? NetworkImage(user!['profilePicUrl']) : null,
              child: user?['profilePicUrl'] == null ? const Icon(Icons.person, size: 16) : null,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    user?['name'] ?? 'Unknown User',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    user?['email'] ?? '',
                    style: const TextStyle(fontSize: 10, color: Colors.grey),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

