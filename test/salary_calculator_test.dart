import 'package:flutter_test/flutter_test.dart';
import 'package:checkpoint_app/features/salary/domain/salary_calculator.dart';
import 'package:checkpoint_app/features/salary/domain/salary_config.dart';

void main() {
  const calc = SalaryCalculator();
  const config = SalaryConfig.defaultConfig;

  test('simulation computes estimated total deterministically', () {
    final b = calc.simulate(
      config: config,
      scheduledWorkingDays: 22,
      actualWorkingDays: 20,
      paidLeaveDays: 1,
      unpaidLeaveDays: 1,
      lateMinutes: 30,
      earlyLeaveMinutes: 0,
      weekdayOvertimeHours: 2,
      saturdayOvertimeHours: 0,
      sundayOvertimeHours: 0,
      holidayOvertimeHours: 0,
      allowances: 1500000,
      bonus: 500000,
      otherDeductions: 0,
    );
    expect(b.dailyRate, closeTo(config.monthlySalary / 22, 0.01));
    expect(b.earnedBase, closeTo(b.dailyRate * 20, 0.01));
    expect(b.paidLeavePay, closeTo(b.dailyRate * 1, 0.01));
    expect(b.lateDeduction, 30 * config.lateDeductionPerMinute);
    expect(b.estimatedTotal, greaterThan(0));
  });

  test('simulation does not depend on external state', () {
    final a = calc.simulate(config: config, scheduledWorkingDays: 22, actualWorkingDays: 22, paidLeaveDays: 0, unpaidLeaveDays: 0, lateMinutes: 0, earlyLeaveMinutes: 0, weekdayOvertimeHours: 0, saturdayOvertimeHours: 0, sundayOvertimeHours: 0, holidayOvertimeHours: 0, allowances: 0, bonus: 0, otherDeductions: 0);
    final b = calc.simulate(config: config, scheduledWorkingDays: 22, actualWorkingDays: 22, paidLeaveDays: 0, unpaidLeaveDays: 0, lateMinutes: 0, earlyLeaveMinutes: 0, weekdayOvertimeHours: 0, saturdayOvertimeHours: 0, sundayOvertimeHours: 0, holidayOvertimeHours: 0, allowances: 0, bonus: 0, otherDeductions: 0);
    expect(a.estimatedTotal, b.estimatedTotal);
  });
}
