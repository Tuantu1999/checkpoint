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
    final configAsync = ref.watch(salaryConfigProvider);
    final attendanceAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));

    return Scaffold(
      appBar: AppBar(title: const Text('Salary breakdown')),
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
                SectionCard(title: 'Period', subtitle: Formatters.monthYear(now), child: Column(children: [
                  _row(context, 'Salary type', config.salaryType.name.toUpperCase()),
                  _row(context, 'Monthly salary', Formatters.currency(b.monthlySalary)),
                  _row(context, 'Scheduled working days', '${b.scheduledWorkingDays}'),
                  _row(context, 'Daily rate', Formatters.currency(b.dailyRate)),
                ])),
                const SizedBox(height: AppSpacing.lg),
                SectionCard(title: 'Attendance', child: Column(children: [
                  _row(context, 'Actual working days', '${b.actualWorkingDays}'),
                  _row(context, 'Paid leave days', b.paidLeaveDays.toStringAsFixed(b.paidLeaveDays % 1 == 0 ? 0 : 1)),
                  _row(context, 'Unpaid leave days', b.unpaidLeaveDays.toStringAsFixed(b.unpaidLeaveDays % 1 == 0 ? 0 : 1)),
                  _row(context, 'Missing days', '${b.missingDays}'),
                  _row(context, 'Late minutes', '${b.lateMinutes} min'),
                  _row(context, 'Early leave minutes', '${b.earlyLeaveMinutes} min'),
                ])),
                const SizedBox(height: AppSpacing.lg),
                SectionCard(title: 'Earnings & deductions', child: Column(children: [
                  _row(context, 'Earned base', Formatters.currency(b.earnedBase)),
                  _row(context, 'Paid leave pay', '+ ${Formatters.currency(b.paidLeavePay)}', color: AppColors.success),
                  _row(context, 'Unpaid/missing deduction', '- ${Formatters.currency(b.unpaidLeaveDeduction)}', color: AppColors.danger),
                  _row(context, 'Allowances', '+ ${Formatters.currency(b.allowances)}', color: AppColors.success),
                  _row(context, 'Bonus', '+ ${Formatters.currency(b.bonus)}', color: AppColors.success),
                  _row(context, 'Overtime pay', '+ ${Formatters.currency(b.overtimePay)}', color: AppColors.success),
                  _row(context, 'Late deduction', '- ${Formatters.currency(b.lateDeduction)}', color: AppColors.danger),
                  _row(context, 'Early leave deduction', '- ${Formatters.currency(b.earlyLeaveDeduction)}', color: AppColors.danger),
                  _row(context, 'Other deductions', '- ${Formatters.currency(b.otherDeductions)}', color: AppColors.danger),
                  const Divider(height: 20),
                  _row(context, 'Estimated total', Formatters.currency(b.estimatedTotal), bold: true),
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
