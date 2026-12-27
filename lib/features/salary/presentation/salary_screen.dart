import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../leave/domain/leave_record.dart';

class SalaryScreen extends ConsumerWidget {
  const SalaryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final configAsync = ref.watch(salaryConfigProvider);
    final attendanceAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));

    return Scaffold(
      appBar: AppBar(title: const Text('Salary')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          configAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (config) {
              return attendanceAsync.when(
                loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
                error: (e, _) => Text('Error: $e'),
                data: (days) {
                  final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
                  final calc = ref.read(salaryCalculatorProvider);
                  final b = calc.computeForMonth(year: now.year, month: now.month, config: config, attendanceDays: days, leaves: leaves);

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        decoration: BoxDecoration(color: Theme.of(context).colorScheme.primary, borderRadius: BorderRadius.circular(20)),
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('Estimated salary • ${Formatters.monthYear(now)}', style: const TextStyle(color: Colors.white70)),
                          const SizedBox(height: 8),
                          Text(Formatters.currency(b.estimatedTotal), style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 8),
                          Text('${config.salaryType.name.toUpperCase()} • ${b.actualWorkingDays} worked / ${b.scheduledWorkingDays} scheduled days', style: const TextStyle(color: Colors.white70)),
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      SectionCard(
                        title: 'Summary',
                        child: Column(children: [
                          _row(context, 'Monthly salary', Formatters.currency(config.monthlySalary)),
                          _row(context, 'Earned base', Formatters.currency(b.earnedBase)),
                          _row(context, 'Paid leave', '+ ${Formatters.currency(b.paidLeavePay)}', valueColor: AppColors.success),
                          _row(context, 'Unpaid/missing deduction', '- ${Formatters.currency(b.unpaidLeaveDeduction)}', valueColor: AppColors.danger),
                          _row(context, 'Allowances', '+ ${Formatters.currency(b.allowances)}', valueColor: AppColors.success),
                          _row(context, 'Bonus', '+ ${Formatters.currency(b.bonus)}', valueColor: AppColors.success),
                          _row(context, 'Overtime', '+ ${Formatters.currency(b.overtimePay)}', valueColor: AppColors.success),
                          _row(context, 'Late/early deductions', '- ${Formatters.currency(b.lateDeduction + b.earlyLeaveDeduction)}', valueColor: AppColors.danger),
                          const Divider(height: 20),
                          _row(context, 'Estimated total', Formatters.currency(b.estimatedTotal), bold: true),
                        ]),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      Row(children: [
                        Expanded(child: FilledButton.icon(onPressed: () => context.push('/app/salary/breakdown'), icon: const Icon(Icons.receipt_long_outlined), label: const Text('Breakdown'))),
                        const SizedBox(width: 12),
                        Expanded(child: OutlinedButton.icon(onPressed: () => context.push('/app/salary/simulator'), icon: const Icon(Icons.calculate_outlined), label: const Text('Simulator'))),
                      ]),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(onPressed: () => context.push('/app/settings/salary-config'), icon: const Icon(Icons.tune_outlined), label: const Text('Salary configuration')),
                      const SizedBox(height: AppSpacing.lg),
                      SectionCard(
                        title: 'Notes',
                        child: Text('This is an estimate based on current attendance, leave, and your salary configuration. Use Salary Simulator to explore what-if scenarios without changing real records.', style: Theme.of(context).textTheme.bodySmall),
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _row(BuildContext context, String label, String value, {Color? valueColor, bool bold = false}) {
    final style = Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Expanded(child: Text(label, style: style)),
        Text(value, style: style?.copyWith(fontWeight: bold ? FontWeight.w700 : FontWeight.w600, color: valueColor)),
      ]),
    );
  }
}
