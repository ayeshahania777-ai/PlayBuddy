import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../providers/auth_provider.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../auth/login_screen.dart';
import 'buddy_requests_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _editing = false;
  final _nameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _addressAreaCtrl = TextEditingController();
  final _addressStreetCtrl = TextEditingController();
  final _addressStateCtrl = TextEditingController();
  final _addressCountryCtrl = TextEditingController();
  String _skillLevel = 'beginner';
  String? _gender;
  Set<String> _sports = {};
  bool _loading = false;
  bool _avatarUploading = false;
  bool _initialLoad = true;
  String? _errorMsg;

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<void> _fetchProfile() async {
    setState(() {
      _initialLoad = true;
      _errorMsg = null;
    });
    final prov = context.read<AuthProvider>();
    final success = await prov.refreshUser();
    if (mounted) {
      setState(() {
        _initialLoad = false;
        if (!success) {
          _errorMsg = prov.error ?? 'Failed to load profile. Please try again.';
        } else {
          _loadUser();
        }
      });
    }
  }

  void _loadUser() {
    final user = context.read<AuthProvider>().user;
    if (user == null) return;
    _nameCtrl.text = user.name;
    _lastNameCtrl.text = user.lastName ?? '';
    _bioCtrl.text = user.bio ?? '';
    _cityCtrl.text = user.city ?? '';
    _phoneCtrl.text = user.phone ?? '';
    _ageCtrl.text = user.age?.toString() ?? '';
    _addressAreaCtrl.text = user.addressArea ?? '';
    _addressStreetCtrl.text = user.addressStreet ?? '';
    _addressStateCtrl.text = user.addressState ?? '';
    _addressCountryCtrl.text = user.addressCountry ?? '';
    _skillLevel = user.skillLevel;
    _gender = user.gender;
    _sports = Set.from(user.sports);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lastNameCtrl.dispose();
    _bioCtrl.dispose();
    _cityCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _addressAreaCtrl.dispose();
    _addressStreetCtrl.dispose();
    _addressStateCtrl.dispose();
    _addressCountryCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickAvatar() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null || !mounted) return;
    setState(() => _avatarUploading = true);
    try {
      final url = await ApiService().uploadAvatar(picked.path);
      await context.read<AuthProvider>().updateProfile({'avatar_url': url});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to upload photo: $e'), backgroundColor: AppColors.error),
        );
      }
    }
    if (mounted) setState(() => _avatarUploading = false);
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    final age = int.tryParse(_ageCtrl.text.trim());
    final ok = await context.read<AuthProvider>().updateProfile({
      'name': _nameCtrl.text.trim(),
      if (_lastNameCtrl.text.trim().isNotEmpty) 'last_name': _lastNameCtrl.text.trim(),
      'bio': _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
      'city': _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
      'phone': _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      if (age != null) 'age': age,
      if (_gender != null) 'gender': _gender,
      if (_addressAreaCtrl.text.trim().isNotEmpty) 'address_area': _addressAreaCtrl.text.trim(),
      if (_addressStreetCtrl.text.trim().isNotEmpty) 'address_street': _addressStreetCtrl.text.trim(),
      if (_addressStateCtrl.text.trim().isNotEmpty) 'address_state': _addressStateCtrl.text.trim(),
      if (_addressCountryCtrl.text.trim().isNotEmpty) 'address_country': _addressCountryCtrl.text.trim(),
      'skill_level': _skillLevel,
      'preferred_sports': _sports.join(','),
    });
    if (!mounted) return;
    setState(() { _loading = false; _editing = false; });
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<AuthProvider>().error ?? 'Update failed'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  Future<void> _logout() async {
    await context.read<AuthProvider>().logout();
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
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

  @override
  Widget build(BuildContext context) {
    if (_initialLoad) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primary)));
    }
    if (_errorMsg != null) {
      return Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: AppColors.error, size: 48),
                const SizedBox(height: 16),
                Text(_errorMsg!, textAlign: TextAlign.center, style: const TextStyle(color: AppColors.error)),
                const SizedBox(height: 24),
                ElevatedButton(onPressed: _fetchProfile, child: const Text('Retry')),
                const SizedBox(height: 16),
                TextButton(onPressed: _logout, child: const Text('Log Out', style: TextStyle(color: AppColors.error))),
              ],
            ),
          ),
        ),
      );
    }

    final user = context.watch<AuthProvider>().user;
    if (user == null) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No user data found.', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              TextButton(onPressed: _logout, child: const Text('Log Out', style: TextStyle(color: AppColors.error))),
            ],
          ),
        ),
      );
    }

    final status = _onlineStatus(user.lastActive);
    final statusColor = _onlineColor(status);

    return Scaffold(
      body: SingleChildScrollView(
        child: Column(
          children: [
            // ── Profile Header ────────────────────────────────────────────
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
                  // Avatar with camera overlay
                  Stack(
                    children: [
                      _avatarUploading
                          ? const SizedBox(
                              width: 80, height: 80,
                              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
                            )
                          : UserAvatar(user: user, size: 80),
                      Positioned(
                        right: 0, bottom: 0,
                        child: GestureDetector(
                          onTap: _pickAvatar,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(Icons.camera_alt, size: 14, color: AppColors.primary),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Name
                  Text(
                    [user.name, if (user.lastName != null) user.lastName!].join(' '),
                    style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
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
                      Text(status, style: TextStyle(color: statusColor, fontSize: 12, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (user.city != null)
                    Text('📍 ${user.city}', style: const TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 12),
                  // Rating & skill
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SkillBadge(level: user.skillLevel),
                      const SizedBox(width: 12),
                      Row(
                        children: [
                          const Icon(Icons.star_rounded, color: Colors.amber, size: 16),
                          Text(
                            ' ${user.avgRating.toStringAsFixed(1)} (${user.totalRatings})',
                            style: const TextStyle(color: Colors.white, fontSize: 13),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Stats row
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _statBadge('${user.buddyCount}', 'Buddies', Icons.group_outlined),
                      Container(width: 1, height: 32, color: Colors.white30),
                      _statBadge('${user.successfulMeetingsCount}', 'Meetups', Icons.sports_outlined),
                    ],
                  ),
                ],
              ),
            ),

            // ── Buddy Requests Button ──────────────────────────────────────
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: OutlinedButton.icon(
                icon: const Icon(Icons.people_alt_outlined, color: AppColors.primary),
                label: const Text('Buddy Requests', style: TextStyle(color: AppColors.primary)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.primary),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () => Navigator.push(
                  context, MaterialPageRoute(builder: (_) => const BuddyRequestsScreen()),
                ),
              ),
            ),

            // ── Sports chips ───────────────────────────────────────────────
            if (user.sports.isNotEmpty)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8, runSpacing: 8,
                  children: user.sports.map((s) => SportChip(sport: s, selected: true)).toList(),
                ),
              ),

            // ── Edit / View sections ───────────────────────────────────────
            _editing ? _editForm(user) : _viewForm(user),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _editing
            ? (_loading ? null : _save)
            : () => setState(() { _editing = true; _loadUser(); }),
        backgroundColor: AppColors.primary,
        label: _loading
            ? const SizedBox(
                height: 18, width: 18,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
            : Text(_editing ? 'Save Changes' : 'Edit Profile',
                style: const TextStyle(color: Colors.white)),
        icon: _editing
            ? const Icon(Icons.check, color: Colors.white)
            : const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }

  Widget _statBadge(String value, String label, IconData icon) => Column(
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      );

  Widget _viewForm(user) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (user.bio != null && user.bio!.isNotEmpty) ...[
            const Text('About', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 6),
            Text(user.bio!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
            const SizedBox(height: 16),
          ],
          _profileTile(Icons.email_outlined, 'Email', user.email),
          if (user.phone != null) _profileTile(Icons.phone_outlined, 'Phone', user.phone!),
          if (user.age != null) _profileTile(Icons.cake_outlined, 'Age', '${user.age} years'),
          if (user.gender != null) _profileTile(Icons.wc_outlined, 'Gender', _capitalise(user.gender!)),
          if (user.city != null) _profileTile(Icons.location_city_outlined, 'City', user.city!),
          if (user.addressArea != null) _profileTile(Icons.map_outlined, 'Area', user.addressArea!),
          if (user.addressState != null) _profileTile(Icons.flag_outlined, 'State', user.addressState!),
          if (user.addressCountry != null) _profileTile(Icons.public_outlined, 'Country', user.addressCountry!),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              icon: const Icon(Icons.logout, color: AppColors.error),
              label: const Text('Sign Out', style: TextStyle(color: AppColors.error)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.error),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: _logout,
            ),
          ),
        ],
      ),
    );
  }

  Widget _editForm(user) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _editField('First Name', _nameCtrl, Icons.person_outline),
          const SizedBox(height: 12),
          _editField('Last Name', _lastNameCtrl, Icons.person_outline),
          const SizedBox(height: 12),
          _editField('Bio', _bioCtrl, Icons.info_outline, maxLines: 3),
          const SizedBox(height: 12),
          _editField('Age', _ageCtrl, Icons.cake_outlined, keyboardType: TextInputType.number),
          const SizedBox(height: 12),
          // Gender picker
          const Text('Gender', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          Row(
            children: ['male', 'female', 'other'].map((g) {
              final sel = _gender == g;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _gender = g),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? AppColors.primary : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sel ? AppColors.primary : AppColors.divider),
                    ),
                    child: Text(
                      _capitalise(g),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: sel ? Colors.white : AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          _editField('City', _cityCtrl, Icons.location_city_outlined),
          const SizedBox(height: 12),
          _editField('Phone', _phoneCtrl, Icons.phone_outlined, keyboardType: TextInputType.phone),
          const SizedBox(height: 12),
          _editField('Area / Neighborhood', _addressAreaCtrl, Icons.map_outlined),
          const SizedBox(height: 12),
          _editField('Street', _addressStreetCtrl, Icons.signpost_outlined),
          const SizedBox(height: 12),
          _editField('State / Province', _addressStateCtrl, Icons.flag_outlined),
          const SizedBox(height: 12),
          _editField('Country', _addressCountryCtrl, Icons.public_outlined),
          const SizedBox(height: 16),
          const Text('Skill Level', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: AppConstants.skillLevels.map((level) {
              final sel = _skillLevel == level;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _skillLevel = level),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    decoration: BoxDecoration(
                      color: sel ? AppConstants.skillColor(level) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppConstants.skillColor(level)),
                    ),
                    child: Text(
                      level[0].toUpperCase() + level.substring(1),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: sel ? Colors.white : AppConstants.skillColor(level),
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 16),
          const Text('Sports', style: TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: AppConstants.sports.map((sport) {
              final sel = _sports.contains(sport);
              return SportChip(
                sport: sport,
                selected: sel,
                onTap: () => setState(() {
                  if (sel) _sports.remove(sport);
                  else _sports.add(sport);
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  String _capitalise(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  Widget _profileTile(IconData icon, String label, String value) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Row(
          children: [
            Icon(icon, size: 18, color: AppColors.textSecondary),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              ],
            ),
          ],
        ),
      );

  Widget _editField(String label, TextEditingController ctrl, IconData icon,
      {TextInputType? keyboardType, int? maxLines}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        alignLabelWithHint: maxLines != null && maxLines > 1,
      ),
    );
  }
}
