import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/constants/enums.dart';
import '../../leave/domain/leave_record.dart';

class MonthlyReviewScreen extends ConsumerStatefulWidget {
  final int year;
  final int month;
  const MonthlyReviewScreen({super.key, required this.year, required this.month});

  @override
  ConsumerState<MonthlyReviewScreen> createState() => _MonthlyReviewScreenState();
}

class _MonthlyReviewScreenState extends ConsumerState<MonthlyReviewScreen> {
  bool _confirmed = false;

  @override
  Widget build(BuildContext context) {
    final month = DateTime(widget.year, widget.month);
    final attendanceAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));
    final configAsync = ref.watch(salaryConfigProvider);
    final lockAsync = ref.watch(monthlyLockProvider(month));
    final user = ref.watch(authStateProvider).valueOrNull;

    return Scaffold(
      appBar: AppBar(title: const Text('Monthly review & lock')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          configAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, _) => Text('$e'),
            data: (config) => attendanceAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Text('$e'),
              data: (days) {
                final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
                final b = ref.read(salaryCalculatorProvider).computeForMonth(year: widget.year, month: widget.month, config: config, attendanceDays: days, leaves: leaves);
                final lock = lockAsync.valueOrNull;

                final warnings = <String>[];
                if (b.missingDays > 0) warnings.add('${b.missingDays} missing attendance day(s).');
                final openOut = days.any((d) => d.hasOpenOut);
                if (openOut) warnings.add('There is an open Out session.');
                final missingCheckout = days.any((d) => d.checkIn != null && d.checkOut == null && !d.hasOpenOut && d.date.isBefore(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)));
                if (missingCheckout) warnings.add('Some days are missing Check-out.');
                final unverified = days.any((d) => d.events.any((e) => !e.gpsStatus.isOk && e.gpsStatus != GpsVerificationStatus.manualOverride));
                if (unverified) warnings.add('Some events have unverified GPS.');
                // overtime incomplete: none tracked separately in demo
                if (b.actualWorkingDays == 0) warnings.add('No completed working days found.');

                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionCard(
                    title: Formatters.monthYear(month),
                    trailing: lock?.isLocked == true ? const StatusChip(label: 'LOCKED', color: AppColors.danger, icon: Icons.lock) : const StatusChip(label: 'OPEN', color: AppColors.success, icon: Icons.lock_open),
                    child: Column(children: [
                      _row(context, 'Working days', '${b.actualWorkingDays} / ${b.scheduledWorkingDays}'),
                      _row(context, 'Paid leave', b.paidLeaveDays.toStringAsFixed(b.paidLeaveDays%1==0?0:1)),
                      _row(context, 'Unpaid leave', b.unpaidLeaveDays.toStringAsFixed(b.unpaidLeaveDays%1==0?0:1)),
                      _row(context, 'Missing attendance', '${b.missingDays}'),
                      _row(context, 'Late / early', '${b.lateMinutes}m / ${b.earlyLeaveMinutes}m'),
                      _row(context, 'Overtime pay', Formatters.currency(b.overtimePay)),
                      _row(context, 'Allowances', Formatters.currency(b.allowances)),
                      _row(context, 'Bonus', Formatters.currency(b.bonus)),
                      const Divider(height: 20),
                      _row(context, 'Estimated salary', Formatters.currency(b.estimatedTotal), bold: true),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionCard(
                    title: 'Warnings',
                    child: warnings.isEmpty
                        ? const Row(children: [Icon(Icons.check_circle, color: AppColors.success), SizedBox(width: 8), Expanded(child: Text('No blocking warnings detected.'))])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            for (final w in warnings)
                              Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18), const SizedBox(width: 8), Expanded(child: Text(w))])),
                          ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (lock?.isLocked == true) ...[
                    SectionCard(title: 'Lock snapshot', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Locked at: ${lock!.lockedAt == null ? '-' : Formatters.dateTime(lock.lockedAt!)}'),
                      Text('Locked by: ${lock.lockedBy ?? '-'}'),
                      const SizedBox(height: 8),
                      Text('Snapshot (mock): ${lock.snapshot ?? {}}', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      const Text('Normal editing is disabled while locked. Unlock requires a reason.', style: TextStyle(color: AppColors.danger)),
                    ])),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _unlock(context, month, user?.name ?? 'User'),
                      icon: const Icon(Icons.lock_open),
                      label: const Text('Unlock month'),
                    ),
                  ] else ...[
                    SectionCard(title: 'Confirm & lock', child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _confirmed,
                        onChanged: (v) => setState(() => _confirmed = v ?? false),
                        title: const Text('I have reviewed this month\'s attendance and salary summary.'),
                        controlAffinity: ListTileControlAffinity.leading,
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: !_confirmed ? null : () async {
                          final snapshot = {
                            'workingDays': b.actualWorkingDays,
                            'scheduledDays': b.scheduledWorkingDays,
                            'paidLeave': b.paidLeaveDays,
                            'unpaidLeave': b.unpaidLeaveDays,
                            'missingDays': b.missingDays,
                            'estimatedTotal': b.estimatedTotal,
                          };
                          await ref.read(monthlyLockRepositoryProvider).lock(year: widget.year, month: widget.month, actor: user?.name ?? 'User', snapshot: snapshot);
                          ref.invalidate(monthlyLockProvider(month));
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Month locked (mock snapshot saved).')));
                        },
                        icon: const Icon(Icons.lock),
                        label: const Text('Lock month'),
                      ),
                    ])),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SectionCard(
                    title: 'Audit history',
                    child: (lock?.audit.isEmpty ?? true)
                        ? const Text('No lock/unlock actions yet.')
                        : Column(children: [
                            for (final a in lock!.audit.reversed) ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(a.action == 'LOCK' ? Icons.lock : Icons.lock_open, color: a.action == 'LOCK' ? AppColors.danger : AppColors.success),
                              title: Text(a.action),
                              subtitle: Text('${Formatters.dateTime(a.at)} • ${a.actor}${a.reason != null ? '\nReason: ${a.reason}' : ''}'),
                            ),
                          ]),
                  ),
                ]);
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _unlock(BuildContext context, DateTime month, String actor) async {
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Unlock month'),
      content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Reason for unlock (required)')),
      actions: [
        TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')),
        FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Unlock')),
      ],
    ));
    if (ok != true) return;
    if (ctrl.text.trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Reason is required.')));
      return;
    }
    await ref.read(monthlyLockRepositoryProvider).unlock(year: widget.year, month: widget.month, actor: actor, reason: ctrl.text.trim());
    ref.invalidate(monthlyLockProvider(month));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Month unlocked.')));
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Expanded(child: Text(label)), Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600))]),
  );
}

