import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/enums.dart';
import '../../../core/widgets/common_widgets.dart';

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
              title: Text(user?.name ?? l10n.t('user')),
              subtitle: Text(user?.email ?? ''),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/app/settings/profile'),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('configuration'), child: Column(children: [
            _tile(context, Icons.payments_outlined, l10n.t('salary_configuration'), l10n.t('config_salary_sub'), () => context.push('/app/settings/salary-config')),
            const Divider(),
            _tile(context, Icons.location_on_outlined, l10n.t('office_location'), l10n.t('config_office_sub'), () => context.push('/app/settings/office-location')),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('notifications'), child: notifAsync.when(
            loading: () => const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
            data: (prefs) => Column(children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('out_warning_20_title')),
                subtitle: Text(l10n.t('out_warning_20_sub')),
                value: prefs.outWarning20,
                onChanged: (v) async { await ref.read(settingsRepositoryProvider).saveNotificationPrefs(prefs.copyWith(outWarning20: v)); ref.invalidate(notificationPrefsProvider); },
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.t('out_warning_30_title')),
                subtitle: Text(l10n.t('out_warning_30_sub')),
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
          SectionCard(title: l10n.t('mock_gps'), subtitle: l10n.t('mock_gps_sub'), child: Column(children: [
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(l10n.t('use_simulated_gps')),
              subtitle: Text(l10n.t('use_simulated_gps_sub')),
              value: useMock,
              onChanged: (v) => ref.read(useMockLocationProvider.notifier).state = v,
            ),
            if (useMock) ...[
              const SizedBox(height: 8),
              DropdownButtonFormField<MockGpsMode>(
                value: mockMode,
                decoration: InputDecoration(labelText: l10n.t('simulated_gps_scenario')),
                items: MockGpsMode.values.map((m) => DropdownMenuItem(value: m, child: Text(l10n.mockGpsLabel(m.name)))).toList(),
                onChanged: (v) => ref.read(mockGpsModeProvider.notifier).state = v ?? MockGpsMode.insideGeofence,
              ),
            ],
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('data_privacy'), child: Column(children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.privacy_tip_outlined),
              title: Text(l10n.t('privacy')),
              subtitle: Text(l10n.t('privacy_sub')),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.download_outlined),
              title: Text(l10n.t('export_data')),
              subtitle: Text(l10n.t('export_data_sub')),
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('export_demo_msg')))),
            ),
            const Divider(),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.delete_outline, color: AppColors.danger),
              title: Text(l10n.t('reset_demo_data')),
              subtitle: Text(l10n.t('restore_demo_data')),
              onTap: () async {
                final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
                  title: Text(l10n.t('reset_demo_title')),
                  content: Text(l10n.t('reset_demo_body')),
                  actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: Text(l10n.t('cancel'))), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(l10n.t('reset')))],
                ));
                if (ok != true) return;
                await ref.read(attendanceRepositoryProvider).resetDemoData();
                ref.invalidate(todayAttendanceProvider);
                ref.invalidate(monthAttendanceProvider(DateTime(DateTime.now().year, DateTime.now().month)));
                if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('demo_data_reset'))));
              },
            ),
          ])),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(title: l10n.t('about'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${l10n.t('app_name')} v1.0.0', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(l10n.t('slogan'), style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 8),
            Text(l10n.t('about_demo_desc'), style: Theme.of(context).textTheme.bodySmall),
          ])),
          const SizedBox(height: AppSpacing.lg),
          FilledButton.tonalIcon(
            onPressed: () async {
              await ref.read(authStateProvider.notifier).logout();
            },
            icon: const Icon(Icons.logout),
            label: Text(l10n.t('logout')),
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
