import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final _name = TextEditingController();
  final _jobTitle = TextEditingController();
  final _department = TextEditingController();
  bool _loaded = false;
  bool _saving = false;

  @override
  void dispose() { _name.dispose(); _jobTitle.dispose(); _department.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).valueOrNull;
    if (user != null && !_loaded) {
      _name.text = user.name;
      _jobTitle.text = user.jobTitle ?? '';
      _department.text = user.department ?? '';
      _loaded = true;
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          Center(child: CircleAvatar(radius: 36, child: Text((user?.name.isNotEmpty == true ? user!.name[0] : 'U').toUpperCase(), style: const TextStyle(fontSize: 24)))),
          const SizedBox(height: 16),
          Text(user?.email ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
          const SizedBox(height: 24),
          TextField(controller: _name, decoration: const InputDecoration(labelText: 'Full name')),
          const SizedBox(height: 12),
          TextField(controller: _jobTitle, decoration: const InputDecoration(labelText: 'Job title')),
          const SizedBox(height: 12),
          TextField(controller: _department, decoration: const InputDecoration(labelText: 'Department')),
          const SizedBox(height: 20),
          FilledButton(
            onPressed: user == null || _saving ? null : () async {
              setState(() => _saving = true);
              await ref.read(authStateProvider.notifier).updateProfile(user.copyWith(name: _name.text.trim(), jobTitle: _jobTitle.text.trim(), department: _department.text.trim()));
              if (mounted) { setState(() => _saving = false); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Profile updated.'))); }
            },
            child: _saving ? const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Save profile'),
          ),
        ],
      ),
    );
  }
}
