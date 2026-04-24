import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/session_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../models/models.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../session/session_detail_screen.dart';
import '../profile/other_profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  late TabController _tabCtrl;
  String? _selectedSport;
  List<UserModel> _suggestions = [];
  bool _loadingSuggestions = false;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _loadSuggestions();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSuggestions() async {
    setState(() => _loadingSuggestions = true);
    try {
      _suggestions = await ApiService().getMatchSuggestions();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to load suggestions: $e')));
    }
    if (mounted) setState(() => _loadingSuggestions = false);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Sport filter chips
        Container(
          color: Colors.white,
          child: Column(
            children: [
              TabBar(
                controller: _tabCtrl,
                tabs: const [
                  Tab(text: 'Sessions'),
                  Tab(text: 'Find Players'),
                ],
                labelColor: AppColors.primary,
                unselectedLabelColor: AppColors.textSecondary,
                indicatorColor: AppColors.primary,
              ),
            ],
          ),
        ),
        Expanded(
          child: TabBarView(
            controller: _tabCtrl,
            children: [
              _SessionsTab(
                selectedSport: _selectedSport,
                onSportSelected: (sport) {
                  setState(() => _selectedSport = sport == _selectedSport ? null : sport);
                  context.read<SessionProvider>().setFilter(sport: _selectedSport);
                },
              ),
              _PlayersTab(suggestions: _suggestions, loading: _loadingSuggestions),
            ],
          ),
        ),
      ],
    );
  }
}

class _SessionsTab extends StatelessWidget {
  final String? selectedSport;
  final ValueChanged<String> onSportSelected;
  const _SessionsTab({required this.selectedSport, required this.onSportSelected});

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<SessionProvider>();
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () => prov.fetchSessions(),
      child: CustomScrollView(
        slivers: [
          // Sport filter
          SliverToBoxAdapter(
            child: SizedBox(
              height: 56,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: AppConstants.sports.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final sport = AppConstants.sports[i];
                  return SportChip(
                    sport: sport,
                    selected: selectedSport == sport,
                    onTap: () => onSportSelected(sport),
                  );
                },
              ),
            ),
          ),
          if (prov.loading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.primary)),
            )
          else if (prov.sessions.isEmpty)
            SliverFillRemaining(
              child: EmptyState(
                emoji: '🏟️',
                title: 'No sessions yet',
                subtitle: 'Be the first to create a sports session in your area!',
                action: ElevatedButton(
                  onPressed: () => prov.fetchSessions(),
                  child: const Text('Refresh'),
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, i) => SessionCard(
                  session: prov.sessions[i],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => SessionDetailScreen(session: prov.sessions[i]),
                    ),
                  ),
                ),
                childCount: prov.sessions.length,
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 20)),
        ],
      ),
    );
  }
}

class _PlayersTab extends StatelessWidget {
  final List<UserModel> suggestions;
  final bool loading;
  const _PlayersTab({required this.suggestions, required this.loading});

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Center(child: CircularProgressIndicator(color: AppColors.primary));
    }
    if (suggestions.isEmpty) {
      return const EmptyState(
        emoji: '🤝',
        title: 'No suggestions yet',
        subtitle: 'Add your preferred sports in your profile to get matched!',
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: suggestions.length,
      itemBuilder: (_, i) => _PlayerCard(user: suggestions[i]),
    );
  }
}

class _PlayerCard extends StatelessWidget {
  final UserModel user;
  const _PlayerCard({required this.user});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => OtherProfileScreen(userId: user.id)),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: AppColors.cardShadow, blurRadius: 10)],
        ),
        child: Row(
          children: [
            UserAvatar(user: user, size: 52),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(user.name,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                  const SizedBox(height: 2),
                  if (user.city != null)
                    Text('📍 ${user.city}',
                        style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    children: user.sports.take(3).map((s) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${AppConstants.sportEmoji(s)} $s',
                        style: const TextStyle(fontSize: 11, color: AppColors.primaryDark, fontWeight: FontWeight.w500),
                      ),
                    )).toList(),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                SkillBadge(level: user.skillLevel),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.star_rounded, size: 14, color: Colors.amber),
                    Text(' ${user.avgRating.toStringAsFixed(1)}',
                        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class UserSearchDelegate extends SearchDelegate<UserModel?> {
  final _api = ApiService();

  @override
  String get searchFieldLabel => 'Search users...';

  @override
  List<Widget>? buildActions(BuildContext context) {
    return [
      if (query.isNotEmpty)
        IconButton(
          icon: const Icon(Icons.clear),
          onPressed: () => query = '',
        ),
    ];
  }

  @override
  Widget? buildLeading(BuildContext context) {
    return IconButton(
      icon: const Icon(Icons.arrow_back),
      onPressed: () => close(context, null),
    );
  }

  @override
  Widget buildResults(BuildContext context) {
    if (query.trim().isEmpty) return const SizedBox();
    return FutureBuilder<List<UserModel>>(
      future: _api.searchUsers(query),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(child: Text('Error: ${snapshot.error}'));
        }
        final users = snapshot.data ?? [];
        if (users.isEmpty) {
          return const Center(child: Text('No users found.'));
        }
        return ListView.builder(
          itemCount: users.length,
          itemBuilder: (context, i) {
            final u = users[i];
            return ListTile(
              leading: UserAvatar(user: u, size: 40),
              title: Text(u.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(u.city ?? ''),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => OtherProfileScreen(userId: u.id)));
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return const Center(child: Text('Search for users by name'));
  }
}
