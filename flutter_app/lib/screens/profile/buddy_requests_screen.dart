import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/notification_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import 'other_profile_screen.dart';

class BuddyRequestsScreen extends StatefulWidget {
  const BuddyRequestsScreen({super.key});

  @override
  State<BuddyRequestsScreen> createState() => _BuddyRequestsScreenState();
}

class _BuddyRequestsScreenState extends State<BuddyRequestsScreen> {
  final _api = ApiService();
  List<Map<String, dynamic>> _requests = [];
  bool _loading = true;
  // Tracks which requestId is being acted on
  final Set<int> _actioning = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final raw = await _api.getBuddyRequests();
      if (mounted) {
        setState(() {
          _requests = raw.cast<Map<String, dynamic>>();
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load requests: $e'), backgroundColor: AppColors.error),
        );
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _accept(int requestId) async {
    setState(() => _actioning.add(requestId));
    try {
      await _api.acceptBuddyRequest(requestId);
      if (mounted) {
        context.read<NotificationProvider>().fetchNotifications();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Buddy request accepted! 🎉'), backgroundColor: AppColors.success),
        );
        await _load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to accept: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    if (mounted) setState(() => _actioning.remove(requestId));
  }

  Future<void> _reject(int requestId) async {
    setState(() => _actioning.add(requestId));
    try {
      await _api.rejectBuddyRequest(requestId);
      if (mounted) {
        context.read<NotificationProvider>().fetchNotifications();
        setState(() => _requests.removeWhere((r) => r['id'] == requestId));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Request declined.')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reject: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    if (mounted) setState(() => _actioning.remove(requestId));
  }

  @override
  Widget build(BuildContext context) {
    final pending = _requests.where((r) => r['status'] == 'pending').toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Buddy Requests'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load, tooltip: 'Refresh'),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : pending.isEmpty
              ? const EmptyState(
                  emoji: '🤝',
                  title: 'No Pending Requests',
                  subtitle: 'When someone sends you a buddy request, it will appear here.',
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: _load,
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: pending.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _RequestCard(
                      request: pending[i],
                      isActioning: _actioning.contains(pending[i]['id']),
                      onAccept: () => _accept(pending[i]['id']),
                      onReject: () => _reject(pending[i]['id']),
                    ),
                  ),
                ),
    );
  }
}

class _RequestCard extends StatelessWidget {
  final Map<String, dynamic> request;
  final bool isActioning;
  final VoidCallback onAccept;
  final VoidCallback onReject;

  const _RequestCard({
    required this.request,
    required this.isActioning,
    required this.onAccept,
    required this.onReject,
  });

  @override
  Widget build(BuildContext context) {
    final senderData = request['sender'] as Map<String, dynamic>?;
    final sender = senderData != null ? UserModel.fromJson(senderData) : null;
    final senderId = request['sender_id'] as int?;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            // Avatar — tappable to open profile
            GestureDetector(
              onTap: senderId != null
                  ? () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => OtherProfileScreen(userId: senderId)))
                  : null,
              child: sender != null
                  ? UserAvatar(user: sender, size: 48)
                  : const CircleAvatar(radius: 24, child: Icon(Icons.person)),
            ),
            const SizedBox(width: 12),

            // Name & meta
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    sender?.name ?? 'Unknown',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                  ),
                  if (sender?.city != null)
                    Text(
                      '📍 ${sender!.city}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                    ),
                  if (sender != null && sender.sports.isNotEmpty)
                    Text(
                      sender.sports.join(' · '),
                      style: const TextStyle(fontSize: 12, color: AppColors.primary),
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Actions
            if (isActioning)
              const SizedBox(
                width: 24, height: 24,
                child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primary),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Reject
                  IconButton(
                    icon: const Icon(Icons.close, color: AppColors.error),
                    tooltip: 'Decline',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.error.withOpacity(0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onReject,
                  ),
                  const SizedBox(width: 6),
                  // Accept
                  IconButton(
                    icon: const Icon(Icons.check, color: AppColors.success),
                    tooltip: 'Accept',
                    style: IconButton.styleFrom(
                      backgroundColor: AppColors.success.withOpacity(0.1),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    onPressed: onAccept,
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
