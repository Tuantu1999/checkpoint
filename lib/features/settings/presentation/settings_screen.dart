import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../location/data/location_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authStateProvider).valueOrNull;
    final themeMode = ref.watch(themeModeProvider);
    final notifAsync = ref.watch(notificationPrefsProvider);
    final useMock = ref.watch(useMockLocationProvider);
    final mockMode = ref.watch(mockGpsModeProvider);
    final locale = ref.watch(localeProvider);
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('settings'))),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            child: ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1), child: Text((user?.name.isNotEmpty == true ? user!.name[0] : 'U').toUpperCase())),
              title: Text(user?.name ?? 'User'),
              subtitle: Text(user?.email ?? ''),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/app/settings/profile'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: 'Configuration', child: Column(children: [
            _tile(context, Icons.payments_outlined, 'Salary configuration', 'Salary, schedule, allowances, deductions', () => context.push('/app/settings/salary-config')),
            const Divider(),
            _tile(context, Icons.location_on_outlined, 'Office location & geofence', 'Office coordinates, radius, GPS accuracy', () => context.push('/app/settings/office-location')),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: 'Notifications', child: notifAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
            data: (prefs) => Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Out warning (20 minutes)'),
                subtitle: const Text('Notify when you have been Out for 20 minutes'),
                value: prefs.outWarning20,
                onChanged: (v) async { await ref.read(settingsRepositoryProvider).saveNotificationPrefs(prefs.copyWith(outWarning20: v)); ref.invalidate(notificationPrefsProvider); },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Out warning (30 minutes)'),
                subtitle: const Text('Notify when you have been Out for 30 minutes'),
                value: prefs.outWarning30,
                onChanged: (v) async { await ref.read(settingsRepositoryProvider).saveNotificationPrefs(prefs.copyWith(outWarning30: v)); ref.invalidate(notificationPrefsProvider); },
              ),
            ]),
          )),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('language'), child: Column(children: [
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: 'en',
              groupValue: locale.languageCode,
              onChanged: (v) => ref.read(localeProvider.notifier).setLocale(const Locale('en')),
              title: Text(l10n.t('english')),
            ),
            RadioListTile<String>(
              contentPadding: EdgeInsets.zero,
              value: 'vi',
              groupValue: locale.languageCode,
              onChanged: (v) => ref.read(localeProvider.notifier).setLocale(const Locale('vi')),
              title: Text(l10n.t('vietnamese')),
            ),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('appearance'), child: Column(children: [
            RadioListTile<ThemeMode>(contentPadding: EdgeInsets.zero, value: ThemeMode.system, groupValue: themeMode, onChanged: (v) => ref.read(themeModeProvider.notifier).setMode(v!), title: Text(l10n.t('system'))),
            RadioListTile<ThemeMode>(contentPadding: EdgeInsets.zero, value: ThemeMode.light, groupValue: themeMode, onChanged: (v) => ref.read(themeModeProvider.notifier).setMode(v!), title: Text(l10n.t('light'))),
            RadioListTile<ThemeMode>(contentPadding: EdgeInsets.zero, value: ThemeMode.dark, groupValue: themeMode, onChanged: (v) => ref.read(themeModeProvider.notifier).setMode(v!), title: Text(l10n.t('dark'))),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: 'GPS (Demo mode)', subtitle: 'Mock mode is enabled by default for demo stability. GPS is captured only on tap.', child: Column(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Use simulated GPS'),
              subtitle: const Text('Disable to use real device GPS (requires permission).'),
              value: useMock,
              onChanged: (v) => ref.read(useMockLocationProvider.notifier).state = v,
            ),
            if (useMock) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<MockGpsMode>(
                value: mockMode,
                decoration: const InputDecoration(labelText: 'Simulated GPS scenario'),
                items: MockGpsMode.values.map((m) => DropdownMenuItem(value: m, child: Text(m.name))).toList(),
                onChanged: (v) => ref.read(mockGpsModeProvider.notifier).state = v ?? MockGpsMode.insideGeofence,
              ),
            ],
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: 'Data & privacy', child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: const Text('Privacy'),
              subtitle: const Text('Location is captured only when you tap Check-in/Out/In/Check-out. No continuous or background tracking.'),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.download_outlined),
              title: const Text('Export data (demo)'),
              subtitle: const Text('Exports are not connected to a backend in mock mode.'),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo mode: data export will be available when backend is connected.'))),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: const Text('Reset demo data'),
              subtitle: const Text('Restore seeded attendance/leave demo records.'),
              onTap: () async {
                final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
                  title: const Text('Reset demo data?'),
                  content: const Text('This resets mock attendance and leave records to the demo seed.'),
                  actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Reset'))],
                ));
                if (ok != true) return;
                await ref.read(attendanceRepositoryProvider).resetDemoData();
                ref.invalidate(todayAttendanceProvider);
                ref.invalidate(monthAttendanceProvider(DateTime(DateTime.now().year, DateTime.now().month)));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Demo data reset.')));
              },
            ),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: 'About', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${AppConstants.appName} v1.0.0', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(AppConstants.slogan, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Text('Frontend demo build. Mock repositories are used; API integration is prepared via repository interfaces.', style: Theme.of(context).textTheme.bodySmall),
          ])),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.tonalIcon(
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
            },
            icon: const Icon(Icons.logout),
            label: const Text('Log out'),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _tile(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) {
    return ListTile(contentPadding: EdgeInsets.zero, leading: Icon(icon), title: Text(title), subtitle: Text(subtitle), trailing: const Icon(Icons.chevron_right), onTap: onTap);
  }
}
