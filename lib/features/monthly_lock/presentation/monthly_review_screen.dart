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
    final configAsync = ref.watch(salaryConfigProvider(month));
    final lockAsync = ref.watch(monthlyLockProvider(month));
    final user = ref.watch(authStateProvider).valueOrNull;
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('monthly_review_lock'))),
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
                if (b.missingDays > 0) warnings.add(l10n.tf('warning_missing_days', {'count': '${b.missingDays}'}));
                final openOut = days.any((d) => d.hasOpenOut);
                if (openOut) warnings.add(l10n.t('warning_open_out'));
                final missingCheckout = days.any((d) => d.checkIn != null && d.checkOut == null && !d.hasOpenOut && d.date.isBefore(DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day)));
                if (missingCheckout) warnings.add(l10n.t('warning_missing_checkout'));
                final unverified = days.any((d) => d.events.any((e) => !e.gpsStatus.isOk && e.gpsStatus != GpsVerificationStatus.manualOverride));
                if (unverified) warnings.add(l10n.t('warning_unverified_gps'));
                // overtime incomplete: none tracked separately in demo
                if (b.actualWorkingDays == 0) warnings.add(l10n.t('warning_no_worked_days'));

                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionCard(
                    title: Formatters.monthYear(month),
                    trailing: lock?.isLocked == true ? StatusChip(label: l10n.t('locked'), color: AppColors.danger, icon: Icons.lock) : StatusChip(label: l10n.t('open'), color: AppColors.success, icon: Icons.lock_open),
                    child: Column(children: [
                      _row(context, l10n.t('working_days'), '${b.actualWorkingDays} / ${b.scheduledWorkingDays}'),
                      _row(context, l10n.t('paid_leave'), b.paidLeaveDays.toStringAsFixed(b.paidLeaveDays%1==0?0:1)),
                      _row(context, l10n.t('unpaid_leave'), b.unpaidLeaveDays.toStringAsFixed(b.unpaidLeaveDays%1==0?0:1)),
                      _row(context, l10n.t('missing_attendance'), '${b.missingDays}'),
                      _row(context, l10n.t('late_early'), '${b.lateMinutes}m / ${b.earlyLeaveMinutes}m'),
                      _row(context, l10n.t('overtime_pay'), Formatters.currency(b.overtimePay)),
                      _row(context, l10n.t('allowances'), Formatters.currency(b.allowances)),
                      _row(context, l10n.t('bonus'), Formatters.currency(b.bonus)),
                      const Divider(height: 20),
                      _row(context, l10n.t('estimated_salary'), Formatters.currency(b.estimatedTotal), bold: true),
                    ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  SectionCard(
                    title: l10n.t('warnings'),
                    child: warnings.isEmpty
                        ? Row(children: [const Icon(Icons.check_circle, color: AppColors.success), const SizedBox(width: 8), Expanded(child: Text(l10n.t('no_warnings')))])
                        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            for (final w in warnings)
                              Padding(padding: const EdgeInsets.only(bottom: 8), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [const Icon(Icons.warning_amber_rounded, color: AppColors.warning, size: 18), const SizedBox(width: 8), Expanded(child: Text(w))])),
                          ]),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (lock?.isLocked == true) ...[
                    SectionCard(title: l10n.t('lock_snapshot'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('${l10n.t('locked_at')}: ${lock!.lockedAt == null ? '-' : Formatters.dateTime(lock.lockedAt!)}'),
                      Text('${l10n.t('locked_by')}: ${lock.lockedBy ?? '-'}'),
                      const SizedBox(height: 8),
                      Text(l10n.tf('snapshot_mock', {'data': '${lock.snapshot ?? {}}'}), style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 8),
                      Text(l10n.t('locked_edit_disabled'), style: const TextStyle(color: AppColors.danger)),
                    ])),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: () => _unlock(context, month, user?.name ?? l10n.t('user')),
                      icon: const Icon(Icons.lock_open),
                      label: Text(l10n.t('unlock_month')),
                    ),
                  ] else ...[
                    SectionCard(title: l10n.t('confirm_lock'), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _confirmed,
                        onChanged: (v) => setState(() => _confirmed = v ?? false),
                        title: Text(l10n.t('confirm_reviewed')),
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
                          await ref.read(monthlyLockRepositoryProvider).lock(year: widget.year, month: widget.month, actor: user?.name ?? l10n.t('user'), snapshot: snapshot);
                          ref.invalidate(monthlyLockProvider(month));
                          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('month_locked_msg'))));
                        },
                        icon: const Icon(Icons.lock),
                        label: Text(l10n.t('lock_month')),
                      ),
                    ])),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  SectionCard(
                    title: l10n.t('audit_history'),
                    child: (lock?.audit.isEmpty ?? true)
                        ? Text(l10n.t('no_audit_actions'))
                        : Column(children: [
                            for (final a in lock!.audit.reversed) ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(a.action == 'LOCK' ? Icons.lock : Icons.lock_open, color: a.action == 'LOCK' ? AppColors.danger : AppColors.success),
                              title: Text(l10n.lockActionLabel(a.action)),
                              subtitle: Text('${Formatters.dateTime(a.at)} • ${a.actor}${a.reason != null ? '\n${l10n.t('reason_label')}: ${a.reason}' : ''}'),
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
    final l10n = ref.read(l10nProvider);
    final ctrl = TextEditingController();
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(l10n.t('unlock_month')),
      content: TextField(controller: ctrl, decoration: InputDecoration(labelText: l10n.t('unlock_reason'))),
      actions: [
        TextButton(onPressed: ()=>Navigator.pop(context,false), child: Text(l10n.t('cancel'))),
        FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(l10n.t('unlock'))),
      ],
    ));
    if (ok != true) return;
    if (ctrl.text.trim().isEmpty) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('reason_required'))));
      return;
    }
    await ref.read(monthlyLockRepositoryProvider).unlock(year: widget.year, month: widget.month, actor: actor, reason: ctrl.text.trim());
    ref.invalidate(monthlyLockProvider(month));
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('month_unlocked_msg'))));
  }

  Widget _row(BuildContext context, String label, String value, {bool bold = false}) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Expanded(child: Text(label)), Text(value, style: TextStyle(fontWeight: bold ? FontWeight.w700 : FontWeight.w600))]),
  );
}

