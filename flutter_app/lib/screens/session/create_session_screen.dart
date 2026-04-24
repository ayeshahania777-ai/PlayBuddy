import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../providers/session_provider.dart';
import '../../providers/auth_provider.dart';
import '../../utils/constants.dart';
import '../../widgets/widgets.dart';

class CreateSessionScreen extends StatefulWidget {
  const CreateSessionScreen({super.key});
  @override
  State<CreateSessionScreen> createState() => _CreateSessionScreenState();
}

class _CreateSessionScreenState extends State<CreateSessionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _locationCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  String _sport = AppConstants.sports[0];
  String _skillLevel = 'beginner';
  DateTime? _dateTime;
  int _maxPlayers = 10;
  bool _loading = false;

  @override
  void dispose() {
    _titleCtrl.dispose(); _descCtrl.dispose();
    _locationCtrl.dispose(); _cityCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (date == null) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(primary: AppColors.primary),
        ),
        child: child!,
      ),
    );
    if (time == null) return;
    setState(() {
      _dateTime = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    if (_dateTime == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please pick a date & time'), backgroundColor: AppColors.error),
      );
      return;
    }
    setState(() => _loading = true);
    final city = _cityCtrl.text.trim().isEmpty
        ? context.read<AuthProvider>().user?.city
        : _cityCtrl.text.trim();

    final session = await context.read<SessionProvider>().createSession(
      title: _titleCtrl.text.trim(),
      sport: _sport,
      description: _descCtrl.text.trim().isEmpty ? null : _descCtrl.text.trim(),
      city: city,
      location: _locationCtrl.text.trim().isEmpty ? null : _locationCtrl.text.trim(),
      dateTime: _dateTime!,
      maxPlayers: _maxPlayers,
      skillLevel: _skillLevel,
    );
    if (!mounted) return;
    setState(() => _loading = false);
    if (session != null) {
      _formKey.currentState!.reset();
      _titleCtrl.clear(); _descCtrl.clear();
      _locationCtrl.clear(); _cityCtrl.clear();
      setState(() { _dateTime = null; _maxPlayers = 10; });
      _showSuccess();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.read<SessionProvider>().error ?? 'Failed to create'),
          backgroundColor: AppColors.error,
        ),
      );
    }
  }

  void _showSuccess() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🎉', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 12),
            const Text('Session Created!',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            const Text('Players can now find and join your session.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary)),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Great!'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),
              const Text('Create Session',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const Text('Gather players for your sport',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              const SizedBox(height: 24),

              // Sport selector
              const Text('Sport', style: TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              SizedBox(
                height: 50,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: AppConstants.sports.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final s = AppConstants.sports[i];
                    return SportChip(
                      sport: s,
                      selected: _sport == s,
                      onTap: () => setState(() => _sport = s),
                    );
                  },
                ),
              ),
              const SizedBox(height: 18),

              TextFormField(
                controller: _titleCtrl,
                decoration: InputDecoration(
                  labelText: 'Session Title',
                  hintText: 'e.g. Weekend Cricket at HICC',
                  prefixIcon: Text(AppConstants.sportEmoji(_sport),
                      style: const TextStyle(fontSize: 20)),
                ),
                validator: (v) => v == null || v.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _descCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Description (optional)',
                  hintText: 'Any details about the session...',
                  prefixIcon: Icon(Icons.description_outlined),
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 14),

              // Date & time picker
              GestureDetector(
                onTap: _pickDateTime,
                child: AbsorbPointer(
                  child: TextFormField(
                    decoration: InputDecoration(
                      labelText: 'Date & Time',
                      hintText: 'Tap to pick',
                      prefixIcon: const Icon(Icons.event),
                      suffixIcon: const Icon(Icons.arrow_drop_down),
                    ),
                    controller: TextEditingController(
                      text: _dateTime != null
                          ? DateFormat('EEE, d MMM yyyy · h:mm a').format(_dateTime!)
                          : '',
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),

              TextFormField(
                controller: _locationCtrl,
                decoration: const InputDecoration(
                  labelText: 'Venue / Location',
                  hintText: 'e.g. Gachibowli Stadium',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _cityCtrl,
                decoration: const InputDecoration(
                  labelText: 'City (leave blank to use profile city)',
                  prefixIcon: Icon(Icons.location_city_outlined),
                ),
              ),
              const SizedBox(height: 18),

              // Max players
              Row(
                children: [
                  const Expanded(
                    child: Text('Max Players',
                        style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                  ),
                  IconButton(
                    onPressed: () => setState(() => _maxPlayers = (_maxPlayers - 1).clamp(2, 50)),
                    icon: const Icon(Icons.remove_circle_outline, color: AppColors.primary),
                  ),
                  Text('$_maxPlayers',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                  IconButton(
                    onPressed: () => setState(() => _maxPlayers = (_maxPlayers + 1).clamp(2, 50)),
                    icon: const Icon(Icons.add_circle_outline, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 18),

              // Skill level
              const Text('Skill Level Required',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 10),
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
                          color: sel
                              ? AppConstants.skillColor(level)
                              : AppConstants.skillColor(level).withOpacity(0.08),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                              color: AppConstants.skillColor(level),
                              width: sel ? 2 : 1),
                        ),
                        child: Text(
                          level[0].toUpperCase() + level.substring(1),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: sel ? Colors.white : AppConstants.skillColor(level),
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 32),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('Create Session'),
                  onPressed: _loading ? null : _create,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
