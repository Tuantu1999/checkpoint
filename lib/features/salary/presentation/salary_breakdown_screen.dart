import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../leave/domain/leave_record.dart';

class SalaryBreakdownScreen extends ConsumerWidget {
  const SalaryBreakdownScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final configAsync = ref.watch(salaryConfigProvider(month));
    final attendanceAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('salary_breakdown'))),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (config) => attendanceAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Center(child: Text('$e')),
          data: (days) {
            final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
            final b = ref.read(salaryCalculatorProvider).computeForMonth(year: now.year, month: now.month, config: config, attendanceDays: days, leaves: leaves);
            return ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                SectionCard(title: l10n.t('period'), subtitle: Formatters.monthYear(now), child: Column(children: [
                  _row(context, l10n.t('salary_type'), config.salaryType.name.toUpperCase()),
                  _row(context, l10n.t('monthly_salary'), Formatters.currency(b.monthlySalary)),
                  _row(context, l10n.t('scheduled_working_days'), '${b.scheduledWorkingDays}'),
                  _row(context, l10n.t('daily_rate'), Formatters.currency(b.dailyRate)),
                ])),
                const SizedBox(height: AppSpacing.lg),
                SectionCard(title: l10n.t('attendance_section'), child: Column(children: [
                  _row(context, l10n.t('actual_working_days'), '${b.actualWorkingDays}'),
                  _row(context, l10n.t('paid_leave_days'), b.paidLeaveDays.toStringAsFixed(b.paidLeaveDays % 1 == 0 ? 0 : 1)),
                  _row(context, l10n.t('unpaid_leave_days'), b.unpaidLeaveDays.toStringAsFixed(b.unpaidLeaveDays % 1 == 0 ? 0 : 1)),
                  _row(context, l10n.t('missing_days'), '${b.missingDays}'),
                  _row(context, l10n.t('late_minutes'), '${b.lateMinutes}${l10n.t('min')}'),
                  _row(context, l10n.t('early_minutes'), '${b.earlyLeaveMinutes}${l10n.t('min')}'),
                ])),
                const SizedBox(height: AppSpacing.lg),
                SectionCard(title: l10n.t('earnings_deductions'), child: Column(children: [
                  _row(context, l10n.t('earned_base'), Formatters.currency(b.earnedBase)),
                  _row(context, l10n.t('paid_leave_pay'), '+ ${Formatters.currency(b.paidLeavePay)}', color: AppColors.success),
                  _row(context, l10n.t('unpaid_missing_deduction'), '- ${Formatters.currency(b.unpaidLeaveDeduction)}', color: AppColors.danger),
                  _row(context, l10n.t('allowances'), '+ ${Formatters.currency(b.allowances)}', color: AppColors.success),
                  _row(context, l10n.t('bonus'), '+ ${Formatters.currency(b.bonus)}', color: AppColors.success),
                  _row(context, l10n.t('overtime_pay'), '+ ${Formatters.currency(b.overtimePay)}', color: AppColors.success),
                  _row(context, l10n.t('late_deduction'), '- ${Formatters.currency(b.lateDeduction)}', color: AppColors.danger),
                  _row(context, l10n.t('early_deduction'), '- ${Formatters.currency(b.earlyLeaveDeduction)}', color: AppColors.danger),
                  _row(context, l10n.t('other_deductions'), '- ${Formatters.currency(b.otherDeductions)}', color: AppColors.danger),
                  const Divider(height: 20),
                  _row(context, l10n.t('estimated_total'), Formatters.currency(b.estimatedTotal), bold: true),
                ])),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {Color? color, bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
        Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: color)),
      ]),
    );
  }
}
