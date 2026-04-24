import 'dart:developer' as developer;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/session_provider.dart';
import '../../models/models.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../../services/api_service.dart';
import 'chat_screen.dart';

class ChatsListScreen extends StatefulWidget {
  const ChatsListScreen({super.key});
  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<SessionProvider>().fetchMyChats();
    });
  }

  void _showBuddySelection(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => const _BuddySelectionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final myChats = context.watch<SessionProvider>().myChats;
    final loading = context.watch<SessionProvider>().loading;

    return Scaffold(
      body: loading && myChats.isEmpty
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : myChats.isEmpty
              ? const EmptyState(
                  emoji: '💬',
                  title: 'No Chats Yet',
                  subtitle: 'Start a chat with a buddy or create a session.',
                )
              : RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => context.read<SessionProvider>().fetchMyChats(),
                  child: ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: myChats.length,
                    itemBuilder: (_, i) => _ChatListTile(session: myChats[i]),
                  ),
                ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showBuddySelection(context),
        icon: const Icon(Icons.chat_bubble_outline),
        label: const Text('Start Chat'),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Chat list tile
// ─────────────────────────────────────────────────────────────────────────────

class _ChatListTile extends StatelessWidget {
  final SessionModel session;
  const _ChatListTile({required this.session});

  @override
  Widget build(BuildContext context) {
    final dt = DateTime.tryParse(session.dateTime);
    final dateStr = dt != null ? DateFormat('d MMM').format(dt.toLocal()) : '';
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Center(
            child: Text(AppConstants.sportEmoji(session.sport),
                style: const TextStyle(fontSize: 24)),
          ),
        ),
        title: Text(
          session.sport == 'Direct Message' && session.title == 'Direct Message'
              ? 'Direct Message'
              : session.title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
        ),
        subtitle: Text(
          session.sport == 'Direct Message'
              ? 'Private Chat'
              : '📅 $dateStr · ${session.participantCount} players',
          style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
        ),
        trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => ChatScreen(session: session)),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Buddy selection bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _BuddySelectionSheet extends StatefulWidget {
  const _BuddySelectionSheet();
  @override
  State<_BuddySelectionSheet> createState() => _BuddySelectionSheetState();
}

class _BuddySelectionSheetState extends State<_BuddySelectionSheet> {
  final _api = ApiService();
  List<UserModel> _buddies = [];
  bool _loading = true;
  bool _chatLoading = false;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _fetchBuddies();
  }

  Future<void> _fetchBuddies() async {
    setState(() => _loading = true);
    try {
      _buddies = await _api.getBuddies(_query.isEmpty ? null : _query);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load buddies: $e')),
        );
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _startChat(UserModel buddy) async {
    if (_chatLoading) return; // guard against double-tap
    setState(() => _chatLoading = true);

    // !! Capture navigator and messenger BEFORE the async gap.
    // After Navigator.pop() the sheet's context is detached, so any
    // navigation must go through the root navigator captured here.
    final nav = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final sessionProvider = context.read<SessionProvider>();

    try {
      developer.log('--> startDirectChat buddyId=${buddy.id}', name: 'Chat');

      final session = await _api.startDirectChat(buddy.id);

      developer.log(
        '<-- session id=${session.id} title="${session.title}"',
        name: 'Chat',
      );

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

      // Close the sheet first (context is still valid here)
      nav.pop();

      // Refresh chat list in background (non-blocking)
      sessionProvider.fetchMyChats();

      // Navigate onto the root navigator (captured before pop)
      developer.log('--> navigating to ChatScreen(id: ${session.id})', name: 'Chat');
      nav.push(MaterialPageRoute(
        builder: (_) => ChatScreen(session: session, chatBuddy: buddy),
      ));
    } on ApiException catch (e) {
      developer.log('API error: ${e.message} (${e.statusCode})', name: 'Chat');
      messenger.showSnackBar(SnackBar(
        content: Text(e.message),
        backgroundColor: AppColors.error,
      ));
    } catch (e, st) {
      developer.log('Unexpected error: $e', name: 'Chat', error: e, stackTrace: st);
      messenger.showSnackBar(SnackBar(
        content: Text('Failed to start chat: $e'),
        backgroundColor: AppColors.error,
      ));
    } finally {
      if (mounted) setState(() => _chatLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            // Handle bar
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 4),
              child: Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('Start a Chat',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ),

            // Search field
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search buddies...',
                  prefixIcon: Icon(Icons.search),
                  contentPadding: EdgeInsets.symmetric(horizontal: 16),
                ),
                onChanged: (val) {
                  _query = val;
                  _fetchBuddies();
                },
              ),
            ),
            const SizedBox(height: 10),

            // Buddy list
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                  : _buddies.isEmpty
                      ? const Center(
                          child: Text('No buddies yet.\nAdd a buddy first!',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary)))
                      : ListView.builder(
                          itemCount: _buddies.length,
                          itemBuilder: (_, i) {
                            final b = _buddies[i];
                            return ListTile(
                              leading: UserAvatar(user: b, size: 44),
                              title: Text(b.name,
                                  style: const TextStyle(fontWeight: FontWeight.w600)),
                              subtitle: Text(b.city ?? '',
                                  style: const TextStyle(
                                      fontSize: 12, color: AppColors.textSecondary)),
                              trailing: _chatLoading
                                  ? const SizedBox(
                                      width: 20, height: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: AppColors.primary))
                                  : const Icon(Icons.chevron_right,
                                      color: AppColors.textSecondary),
                              onTap: _chatLoading ? null : () => _startChat(b),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}
