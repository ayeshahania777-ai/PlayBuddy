import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/notification_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../chat/chat_screen.dart';
import '../profile/other_profile_screen.dart';

class SessionDetailScreen extends StatefulWidget {
  final SessionModel session;
  const SessionDetailScreen({super.key, required this.session});
  @override
  State<SessionDetailScreen> createState() => _SessionDetailScreenState();
}

class _SessionDetailScreenState extends State<SessionDetailScreen> {
  List<ParticipantModel> _participants = [];
  bool _loading = false;
  bool _joining = false;
  bool _hasJoined = false;
  bool _completing = false;

  @override
  void initState() {
    super.initState();
    _loadParticipants();
  }

  Future<void> _loadParticipants() async {
    setState(() => _loading = true);
    final prov = context.read<SessionProvider>();
    await prov.fetchParticipants(widget.session.id);
    if (mounted) {
      setState(() {
        _participants = prov.participants;
        final me = context.read<AuthProvider>().user;
        _hasJoined = me != null && _participants.any((p) => p.userId == me.id);
        _loading = false;
      });
    }
  }

  Future<void> _join() async {
    setState(() => _joining = true);
    final ok = await context.read<SessionProvider>().joinSession(widget.session.id);
    if (!mounted) return;
    setState(() => _joining = false);
    if (ok) {
      if (mounted) context.read<NotificationProvider>().fetchNotifications();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Join request sent! Waiting for organiser approval.'),
          backgroundColor: AppColors.success,
        ),
      );
      _loadParticipants();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<SessionProvider>().error ?? 'Failed to join'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _updateStatus(ParticipantModel p, String status) async {
    await context.read<SessionProvider>().updateParticipantStatus(
        widget.session.id, p.userId, status);
    if (mounted) context.read<NotificationProvider>().fetchNotifications();
    _loadParticipants();
  }

  Future<void> _complete() async {
    setState(() => _completing = true);
    final ok = await context.read<SessionProvider>().completeSession(widget.session.id);
    if (!mounted) return;
    setState(() => _completing = false);
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Session marked as completed! 🏅'), backgroundColor: AppColors.success),
      );
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final me = context.watch<AuthProvider>().user;
    final isOrganiser = me?.id == widget.session.organizerId;
    final dt = DateTime.tryParse(widget.session.dateTime);
    final dateStr = dt != null ? DateFormat('EEEE, d MMMM yyyy').format(dt.toLocal()) : '';
    final timeStr = dt != null ? DateFormat('h:mm a').format(dt.toLocal()) : '';

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.session.sport),
        actions: [
          if (!isOrganiser)
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => ChatScreen(session: widget.session)),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.only(bottom: 100),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Hero header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [AppColors.primary, AppColors.primaryDark],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(AppConstants.sportEmoji(widget.session.sport),
                          style: const TextStyle(fontSize: 48)),
                      const SizedBox(height: 10),
                      Text(widget.session.title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          SkillBadge(level: widget.session.skillLevel),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${widget.session.participantCount}/${widget.session.maxPlayers} players',
                              style: const TextStyle(color: Colors.white, fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Info tiles
                      _infoTile(Icons.calendar_today, 'Date', dateStr),
                      _infoTile(Icons.access_time, 'Time', timeStr),
                      if (widget.session.location != null)
                        _infoTile(Icons.location_on, 'Location', widget.session.location!),
                      if (widget.session.city != null)
                        _infoTile(Icons.location_city, 'City', widget.session.city!),
                      if (widget.session.description != null &&
                          widget.session.description!.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        _infoTile(Icons.info_outline, 'About', widget.session.description!),
                      ],

                      const SizedBox(height: 20),
                      const Text('Organiser',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      GestureDetector(
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => OtherProfileScreen(userId: widget.session.organizerId),
                          ),
                        ),
                        child: Row(
                          children: [
                            UserAvatar(user: widget.session.organizer, size: 44),
                            const SizedBox(width: 12),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(widget.session.organizer.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600, fontSize: 15)),
                                Row(
                                  children: [
                                    const Icon(Icons.star_rounded,
                                        color: Colors.amber, size: 14),
                                    Text(
                                      ' ${widget.session.organizer.avgRating.toStringAsFixed(1)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const Spacer(),
                            const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),
                      const Text('Participants',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                      const SizedBox(height: 10),
                      if (_loading)
                        const Center(
                            child: CircularProgressIndicator(color: AppColors.primary))
                      else if (_participants.isEmpty)
                        const Text('No participants yet.',
                            style: TextStyle(color: AppColors.textSecondary))
                      else
                        ..._participants.map((p) => _participantRow(p, isOrganiser, me)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Bottom action bar
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              color: Colors.white,
              child: SafeArea(
                child: isOrganiser
                    ? Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.chat),
                              label: const Text('Chat'),
                              onPressed: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => ChatScreen(session: widget.session)),
                              ),
                            ),
                          ),
                          if (!widget.session.isCompleted) ...[
                            const SizedBox(width: 12),
                            Expanded(
                              child: OutlinedButton.icon(
                                icon: _completing 
                                  ? const SizedBox(height: 16, width: 16, child: CircularProgressIndicator(strokeWidth: 2))
                                  : const Icon(Icons.check_circle_outline),
                                label: const Text('Complete'),
                                onPressed: _completing ? null : _complete,
                                style: OutlinedButton.styleFrom(foregroundColor: AppColors.success),
                              ),
                            ),
                          ],
                        ],
                      )
                    : _hasJoined
                        ? OutlinedButton(
                            onPressed: null,
                            child: const Text('Request Sent ✅'),
                          )
                        : ElevatedButton(
                            onPressed: _joining ? null : _join,
                            child: _joining
                                ? const SizedBox(
                                    height: 18, width: 18,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2))
                                : const Text('Request to Join'),
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primary.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 11, color: AppColors.textSecondary, fontWeight: FontWeight.w500)),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 14, fontWeight: FontWeight.w500, color: AppColors.textPrimary)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _participantRow(ParticipantModel p, bool isOrganiser, UserModel? me) {
    Color statusColor;
    switch (p.status) {
      case 'accepted': statusColor = AppColors.success; break;
      case 'declined': statusColor = AppColors.error; break;
      default: statusColor = AppColors.warning;
    }
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          UserAvatar(user: p.user, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(p.user.name,
                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                Text(p.status.toUpperCase(),
                    style: TextStyle(
                        color: statusColor, fontSize: 10, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          if (isOrganiser && p.status == 'pending') ...[
            IconButton(
              icon: const Icon(Icons.check_circle_outline, color: AppColors.success),
              onPressed: () => _updateStatus(p, 'accepted'),
              tooltip: 'Accept',
            ),
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: AppColors.error),
              onPressed: () => _updateStatus(p, 'declined'),
              tooltip: 'Decline',
            ),
          ],
        ],
      ),
    );
  }
}
