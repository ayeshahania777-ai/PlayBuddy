import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';
import '../home/main_nav.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _formKey2 = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  String _gender = 'Other';
  final _cityCtrl = TextEditingController();
  final _addressAreaCtrl = TextEditingController();
  final _addressStreetCtrl = TextEditingController();
  final _addressStateCtrl = TextEditingController();
  final _addressCountryCtrl = TextEditingController();
  final _availabilityCtrl = TextEditingController();
  String _skillLevel = 'beginner';
  final Set<String> _selectedSports = {};
  bool _obscure = true;
  bool _loading = false;
  int _step = 0; // 0 = basic info, 1 = demographics & address, 2 = sports prefs

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lastNameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _phoneCtrl.dispose();
    _ageCtrl.dispose();
    _cityCtrl.dispose();
    _addressAreaCtrl.dispose();
    _addressStreetCtrl.dispose();
    _addressStateCtrl.dispose();
    _addressCountryCtrl.dispose();
    _availabilityCtrl.dispose();
    super.dispose();
  }

  Future<void> _register() async {
    setState(() => _loading = true);
    final auth = context.read<AuthProvider>();
    final ok = await auth.register(
      name: _nameCtrl.text.trim(),
      lastName: _lastNameCtrl.text.trim().isEmpty ? null : _lastNameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passCtrl.text,
      phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
      age: int.tryParse(_ageCtrl.text.trim()),
      gender: _gender,
      city: _cityCtrl.text.trim().isEmpty ? null : _cityCtrl.text.trim(),
      addressArea: _addressAreaCtrl.text.trim().isEmpty ? null : _addressAreaCtrl.text.trim(),
      addressStreet: _addressStreetCtrl.text.trim().isEmpty ? null : _addressStreetCtrl.text.trim(),
      addressState: _addressStateCtrl.text.trim().isEmpty ? null : _addressStateCtrl.text.trim(),
      addressCountry: _addressCountryCtrl.text.trim().isEmpty ? null : _addressCountryCtrl.text.trim(),
      availability: _availabilityCtrl.text.trim().isEmpty ? null : _availabilityCtrl.text.trim(),
      sports: _selectedSports.join(','),
      skillLevel: _skillLevel,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (ok) {
      Navigator.pushReplacement(
          context, MaterialPageRoute(builder: (_) => const MainNav()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(auth.error ?? 'Registration failed'),
            backgroundColor: AppColors.error),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_step == 0 ? 'Create Account' : _step == 1 ? 'More Details' : 'Your Sports'),
        leading: IconButton(
          icon: Icon(_step == 0 ? Icons.close : Icons.arrow_back),
          onPressed: () => _step == 0 ? Navigator.pop(context) : setState(() => _step--),
        ),
      ),
      body: SafeArea(
        child: _step == 0 ? _buildStep0() : _step == 1 ? _buildStep1() : _buildStep2(),
      ),
    );
  }

  Widget _buildStep0() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Tell us about yourself',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('We\'ll use this to find your perfect teammates',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 28),
            _field('First Name', _nameCtrl, Icons.person_outline,
                validator: (v) => v == null || v.isEmpty ? 'Required' : null),
            const SizedBox(height: 14),
            _field('Last Name', _lastNameCtrl, Icons.person_outline),
            const SizedBox(height: 14),
            _field('Email Address', _emailCtrl, Icons.email_outlined,
                keyboardType: TextInputType.emailAddress,
                validator: (v) => v == null || !v.contains('@') ? 'Invalid email' : null),
            const SizedBox(height: 14),
            _field('Phone (optional)', _phoneCtrl, Icons.phone_outlined,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState!.validate()) setState(() => _step = 1);
                },
                child: const Text('Next: Security & Details'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey2,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Security & Personal Details',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Set a strong password to protect your account',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 24),
            TextFormField(
              controller: _passCtrl,
              obscureText: _obscure,
              onChanged: (_) => setState(() {}), // Trigger live hint update
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ),
              validator: _validatePassword,
            ),
            const SizedBox(height: 8),
            _buildPasswordHints(),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: _field('Age', _ageCtrl, Icons.cake_outlined,
                      keyboardType: TextInputType.number,
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Required';
                        final age = int.tryParse(v);
                        if (age == null || age < 18) return 'Must be 18+';
                        return null;
                      }),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _gender,
                    decoration: const InputDecoration(labelText: 'Gender', prefixIcon: Icon(Icons.person)),
                    items: ['Male', 'Female', 'Other'].map((g) => DropdownMenuItem(value: g, child: Text(g))).toList(),
                    onChanged: (v) => setState(() => _gender = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _field('City', _cityCtrl, Icons.location_city_outlined),
            const SizedBox(height: 14),
            _field('Area / Neighborhood', _addressAreaCtrl, Icons.map_outlined),
            const SizedBox(height: 14),
            _field('Street', _addressStreetCtrl, Icons.signpost_outlined),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: _field('State', _addressStateCtrl, Icons.terrain_outlined)),
                const SizedBox(width: 14),
                Expanded(child: _field('Country', _addressCountryCtrl, Icons.flag_outlined)),
              ],
            ),
            const SizedBox(height: 14),
            _field('Availability (e.g. Weekends, Evenings)', _availabilityCtrl, Icons.schedule_outlined),
            const SizedBox(height: 28),
            SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  if (_formKey2.currentState!.validate()) setState(() => _step = 2);
                },
                child: const Text('Next: Choose Sports'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStep2() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Which sports do you play?',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
          const Text('Select all that apply',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          const SizedBox(height: 24),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: AppConstants.sports.map((sport) {
              final sel = _selectedSports.contains(sport);
              return SportChip(
                sport: sport,
                selected: sel,
                onTap: () => setState(() {
                  if (sel) _selectedSports.remove(sport);
                  else _selectedSports.add(sport);
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 28),
          const Text('Skill Level',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
          const SizedBox(height: 12),
          Row(
            children: AppConstants.skillLevels.map((level) {
              final sel = _skillLevel == level;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _skillLevel = level),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: sel ? AppConstants.skillColor(level) : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: AppConstants.skillColor(level),
                          width: sel ? 2 : 1),
                    ),
                    child: Column(
                      children: [
                        Text(
                          level == 'beginner' ? '🌱' : level == 'intermediate' ? '⚡' : '🏆',
                          style: const TextStyle(fontSize: 20),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          level[0].toUpperCase() + level.substring(1),
                          style: TextStyle(
                            color: sel ? Colors.white : AppConstants.skillColor(level),
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 36),
          SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _loading ? null : _register,
              child: _loading
                  ? const SizedBox(
                      height: 20, width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Create Account 🎉'),
            ),
          ),
        ],
      ),
    );
  }

  String? _validatePassword(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 8) return 'Minimum 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(v)) return 'Needs an uppercase letter';
    if (!RegExp(r'[a-z]').hasMatch(v)) return 'Needs a lowercase letter';
    if (!RegExp(r'[0-9]').hasMatch(v)) return 'Needs a number';
    if (!RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(v)) return 'Needs a special character';
    return null;
  }

  Widget _buildPasswordHints() {
    final v = _passCtrl.text;
    return Column(
      children: [
        _hintRow('8+ characters', v.length >= 8),
        _hintRow('Uppercase & Lowercase', RegExp(r'[A-Z]').hasMatch(v) && RegExp(r'[a-z]').hasMatch(v)),
        _hintRow('At least one number', RegExp(r'[0-9]').hasMatch(v)),
        _hintRow('Special character', RegExp(r'[!@#$%^&*(),.?":{}|<>]').hasMatch(v)),
      ],
    );
  }

  Widget _hintRow(String text, bool met) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Row(
        children: [
          Icon(met ? Icons.check_circle : Icons.circle_outlined,
              size: 14, color: met ? AppColors.success : AppColors.textSecondary),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(fontSize: 12, color: met ? AppColors.success : AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon,
      {TextInputType? keyboardType, String? Function(String?)? validator}) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
      ),
      validator: validator,
    );
  }
}
