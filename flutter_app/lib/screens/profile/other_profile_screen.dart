import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:provider/provider.dart';
import '../../models/models.dart';
import '../../providers/auth_provider.dart';
import '../../providers/session_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../chat/chat_screen.dart';
import 'buddy_requests_screen.dart';
import 'package:playbuddy/providers/notification_provider.dart';

class OtherProfileScreen extends StatefulWidget {
  final int userId;
  const OtherProfileScreen({super.key, required this.userId});
  @override
  State<OtherProfileScreen> createState() => _OtherProfileScreenState();
}

class _OtherProfileScreenState extends State<OtherProfileScreen> {
  UserModel? _user;
  List<RatingModel> _ratings = [];
  bool _loading = true;
  bool _submittingRating = false;
  bool _buddyLoading = false;

  // "none" | "pending_sent" | "pending_received" | "accepted"
  String _buddyStatus = 'none';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final api = ApiService();
      final results = await Future.wait([
        api.getUser(widget.userId),
        api.getUserRatings(widget.userId),
        api.getBuddyStatus(widget.userId),
      ]);
      if (mounted) {
        setState(() {
          _user = results[0] as UserModel;
          _ratings = results[1] as List<RatingModel>;
          _buddyStatus = results[2] as String;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load profile: $e')));
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _sendBuddyRequest() async {
    setState(() => _buddyLoading = true);
    try {
      await ApiService().sendBuddyRequest(widget.userId);
      if (mounted) {
        context.read<NotificationProvider>().fetchNotifications();
        setState(() => _buddyStatus = 'pending_sent');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send request: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    if (mounted) setState(() => _buddyLoading = false);
  }

  Future<void> _startDirectChat() async {
    setState(() => _buddyLoading = true);
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    final sessionProvider = context.read<SessionProvider>();

    try {
      developer.log('--> startDirectChat buddyId=${widget.userId}', name: 'Chat');
      final session = await ApiService().startDirectChat(widget.userId);
      developer.log('<-- session id=${session.id} title="${session.title}"', name: 'Chat');

      if (session.id == 0) {
        developer.log('ERROR: received session.id == 0', name: 'Chat');
        messenger.showSnackBar(const SnackBar(
          content: Text('Server returned an invalid session. Please try again.'),
        ));
        return;
      }

      // Immediately call getMessages(sessionId) to prime the chat screen
      developer.log('--> fetching initial messages for session ${session.id}', name: 'Chat');
      await sessionProvider.fetchMessages(session.id);

      if (mounted) {
        developer.log('--> navigating to ChatScreen(id: ${session.id})', name: 'Chat');
        nav.push(MaterialPageRoute(
            builder: (_) => ChatScreen(session: session, chatBuddy: _user)));
      }
    } catch (e) {
      developer.log('Failed to start chat: $e', name: 'Chat', error: e);
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to start chat: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    if (mounted) setState(() => _buddyLoading = false);
  }

  void _showRatingSheet() {
    double ratingScore = 3;
    final commentCtrl = TextEditingController();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
          left: 24, right: 24, top: 24,
        ),
        child: StatefulBuilder(
          builder: (ctx, setModalState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                    color: AppColors.divider, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 16),
              Text('Rate ${_user!.name}',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              const SizedBox(height: 16),
              RatingBar.builder(
                initialRating: ratingScore,
                minRating: 1,
                itemCount: 5,
                itemBuilder: (_, __) =>
                    const Icon(Icons.star_rounded, color: Colors.amber),
                onRatingUpdate: (r) => setModalState(() => ratingScore = r),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: commentCtrl,
                decoration: const InputDecoration(
                  labelText: 'Comment (optional)',
                  prefixIcon: Icon(Icons.comment_outlined),
                ),
                maxLines: 2,
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    setState(() => _submittingRating = true);
                    try {
                      await ApiService().submitRating(
                        ratedUserId: widget.userId,
                        score: ratingScore.round(),
                        comment: commentCtrl.text.trim().isEmpty
                            ? null
                            : commentCtrl.text.trim(),
                      );
                      await _load();
                    } catch (e) {
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Failed to submit rating: $e')));
                      }
                    }
                    if (mounted) setState(() => _submittingRating = false);
                  },
                  child: const Text('Submit Rating'),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  String _onlineStatus(String? lastActive) {
    if (lastActive == null) return 'Offline';
    final dt = DateTime.tryParse(lastActive);
    if (dt == null) return 'Offline';
    final diff = DateTime.now().toUtc().difference(dt.toUtc());
    if (diff.inMinutes < 5) return 'Online';
    if (diff.inMinutes < 60) return 'Active ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Active ${diff.inHours}h ago';
    return 'Active ${diff.inDays}d ago';
  }

  Color _onlineColor(String status) {
    if (status == 'Online') return AppColors.success;
    if (status.startsWith('Active')) return Colors.amber;
    return AppColors.textSecondary;
  }

  String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
          body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }
    if (_user == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('User not found')));
    }

    final status = _onlineStatus(_user!.lastActive);
    final statusColor = _onlineColor(status);
    final myId = context.read<AuthProvider>().user?.id;
    final isMe = myId == widget.userId;

    return Scaffold(
      appBar: AppBar(
        title: Text(_user!.name),
        actions: [
          if (!isMe)
            IconButton(
              icon: const Icon(Icons.star_outline),
              onPressed: _showRatingSheet,
              tooltip: 'Rate this player',
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Header ──────────────────────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryDark],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  UserAvatar(user: _user!, size: 80),
                  const SizedBox(height: 12),
                  Text(
                    [_user!.name, if (_user!.lastName != null) _user!.lastName!].join(' '),
                    style: const TextStyle(
                        color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 4),
                  // Online status
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 8, height: 8,
                        decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(status,
                          style: TextStyle(
                              color: statusColor, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (_user!.city != null)
                    Text('📍 ${_user!.city}',
                        style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SkillBadge(level: _user!.skillLevel),
                      const SizedBox(width: 12),
                      const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                      Text(
                        ' ${_user!.avgRating.toStringAsFixed(1)} (${_user!.totalRatings} ratings)',
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Stats
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statBadge('${_user!.buddyCount}', 'Buddies', Icons.group_outlined),
                      Container(width: 1, height: 32, color: Colors.white30),
                      _statBadge('${_user!.successfulMeetingsCount}', 'Meetups', Icons.sports_outlined),
                    ],
                  ),
                ],
              ),
            ),

            // ── Action Buttons ───────────────────────────────────────────────
            if (!isMe)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _buddyLoading
                    ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                    : Row(
                        children: [
                          // Add Buddy / Status button
                          Expanded(child: _buddyButton()),
                          // Start Chat — only for accepted buddies
                          if (_buddyStatus == 'accepted') ...[
                            const SizedBox(width: 10),
                            Expanded(
                              child: ElevatedButton.icon(
                                icon: const Icon(Icons.chat_bubble_outline),
                                label: const Text('Chat'),
                                onPressed: _startDirectChat,
                              ),
                            ),
                          ],
                        ],
                      ),
              ),

            // ── Bio & details ────────────────────────────────────────────────
            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_user!.bio != null && _user!.bio!.isNotEmpty) ...[
                    const Text('About',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 6),
                    Text(_user!.bio!,
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 20),
                  ],

                  // Info chips
                  if (_user!.age != null || _user!.gender != null)
                    Wrap(
                      spacing: 10, runSpacing: 8,
                      children: [
                        if (_user!.age != null)
                          _infoPill(Icons.cake_outlined, '${_user!.age} yrs'),
                        if (_user!.gender != null)
                          _infoPill(Icons.wc_outlined, _capitalise(_user!.gender!)),
                      ],
                    ),
                  if (_user!.age != null || _user!.gender != null) const SizedBox(height: 16),

                  if (_user!.sports.isNotEmpty) ...[
                    const Text('Sports',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8, runSpacing: 8,
                      children: _user!.sports
                          .map((s) => SportChip(sport: s, selected: true))
                          .toList(),
                    ),
                    const SizedBox(height: 20),
                  ],

                  Row(
                    children: [
                      const Text('Ratings',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      const SizedBox(width: 8),
                      if (_submittingRating)
                        const SizedBox(
                            height: 14, width: 14,
                            child: CircularProgressIndicator(
                                color: AppColors.primary, strokeWidth: 2)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (_ratings.isEmpty)
                    const Text('No ratings yet',
                        style: TextStyle(color: AppColors.textSecondary))
                  else
                    ..._ratings.take(5).map((r) => _ratingTile(r)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buddyButton() {
    switch (_buddyStatus) {
      case 'accepted':
        return OutlinedButton.icon(
          icon: const Icon(Icons.check_circle, color: AppColors.success),
          label: const Text('Buddies', style: TextStyle(color: AppColors.success)),
          style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.success),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: null,
        );
      case 'pending_sent':
        return OutlinedButton.icon(
          icon: const Icon(Icons.hourglass_top_outlined, color: AppColors.warning),
          label: const Text('Request Sent', style: TextStyle(color: AppColors.warning)),
          style: OutlinedButton.styleFrom(
              side: const BorderSide(color: AppColors.warning),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
          onPressed: null,
        );
      case 'pending_received':
        return ElevatedButton.icon(
          icon: const Icon(Icons.person_add),
          label: const Text('Accept Request'),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const BuddyRequestsScreen()),
          ),
        );
      default: // none
        return ElevatedButton.icon(
          icon: const Icon(Icons.person_add_outlined),
          label: const Text('Add Buddy'),
          onPressed: _sendBuddyRequest,
        );
    }
  }

  Widget _statBadge(String value, String label, IconData icon) => Column(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(height: 4),
          Text(value,
              style: const TextStyle(
                  color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      );

  Widget _infoPill(IconData icon, String label) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.primary.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.primary),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 13, color: AppColors.primary, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _ratingTile(RatingModel r) => Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.divider),
        ),
        child: Row(
          children: [
            Column(
              children: List.generate(
                5,
                (i) => Icon(
                  i < r.score ? Icons.star_rounded : Icons.star_outline_rounded,
                  size: 14,
                  color: Colors.amber,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                r.comment ?? '(No comment)',
                style: TextStyle(
                  fontSize: 13,
                  color: r.comment != null ? AppColors.textPrimary : AppColors.textSecondary,
                  fontStyle: r.comment == null ? FontStyle.italic : null,
                ),
              ),
            ),
          ],
        ),
      );
}
