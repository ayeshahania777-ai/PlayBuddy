import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/notification_provider.dart';
import '../../models/models.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../chat/chat_screen.dart';
import '../profile/buddy_requests_screen.dart';
import '../session/session_detail_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<NotificationProvider>().fetchNotifications();
    });
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<NotificationProvider>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          if (prov.notifications.any((n) => !n.isRead))
            TextButton(
              onPressed: () async {
                for (final n in prov.notifications.where((n) => !n.isRead)) {
                  await prov.markRead(n.id);
                }
              },
              child: const Text('Mark all read',
                  style: TextStyle(color: AppColors.primary)),
            ),
        ],
      ),
      body: prov.loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : prov.notifications.isEmpty
              ? const EmptyState(
                  emoji: '🔔',
                  title: 'No Notifications',
                  subtitle: 'You\'re all caught up! New alerts will appear here.',
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => prov.fetchNotifications(),
                  child: ListView.builder(
                    itemCount: prov.notifications.length,
                    itemBuilder: (_, i) =>
                        _NotifTile(notif: prov.notifications[i]),
                  ),
                ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final NotificationModel notif;
  const _NotifTile({required this.notif});

  IconData get _icon {
    switch (notif.type) {
      case 'join_request': return Icons.person_add_outlined;
      case 'buddy_request': return Icons.people_outline;
      case 'accepted': return Icons.check_circle_outline;
      case 'declined':
      case 'rejected': return Icons.cancel_outlined;
      case 'message': return Icons.chat_bubble_outline;
      case 'rating': return Icons.star_outline;
      default: return Icons.notifications_outlined;
    }
  }

  Color get _color {
    switch (notif.type) {
      case 'join_request':
      case 'buddy_request': return AppColors.warning;
      case 'accepted': return AppColors.success;
      case 'declined':
      case 'rejected': return AppColors.error;
      case 'message': return AppColors.primary;
      case 'rating': return Colors.amber;
      default: return AppColors.textSecondary;
    }
  }

  void _handleTap(BuildContext context) async {
    final prov = context.read<NotificationProvider>();
    await prov.markRead(notif.id);

    if (!context.mounted) return;

    final refId = notif.referenceId;
    if (refId == null) return;

    try {
      if (notif.type == 'buddy_request') {
        Navigator.push(context, MaterialPageRoute(builder: (_) => const BuddyRequestsScreen()));
      } else if (notif.type == 'message') {
        final session = await ApiService().getSession(refId);
        if (context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(session: session)));
        }
      } else if (['join_request', 'accepted', 'declined'].contains(notif.type)) {
        final session = await ApiService().getSession(refId);
        if (context.mounted) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => SessionDetailScreen(session: session)));
        }
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not open details: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(notif.createdAt);
    final timeStr = dt != null ? DateFormat('d MMM · h:mm a').format(dt.toLocal()) : '';
    return InkWell(
      onTap: () => _handleTap(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: notif.isRead ? null : _color.withOpacity(0.05),
          border: const Border(bottom: BorderSide(color: AppColors.divider)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _color.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(_icon, size: 20, color: _color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(notif.title,
                      style: TextStyle(
                        fontWeight:
                            notif.isRead ? FontWeight.w500 : FontWeight.w700,
                        fontSize: 14,
                      )),
                  const SizedBox(height: 2),
                  Text(notif.body,
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(timeStr,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (!notif.isRead)
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(color: _color, shape: BoxShape.circle),
              ),
          ],
        ),
      ),
    );
  }
}
