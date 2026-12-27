class SalaryBreakdown {
  final double monthlySalary;
  final int scheduledWorkingDays;
  final int actualWorkingDays;
  final double paidLeaveDays;
  final double unpaidLeaveDays;
  final int missingDays;
  final double dailyRate;
  final double earnedBase;
  final double paidLeavePay;
  final double unpaidLeaveDeduction;
  final double allowances;
  final double bonus;
  final double overtimePay;
  final int lateMinutes;
  final int earlyLeaveMinutes;
  final double lateDeduction;
  final double earlyLeaveDeduction;
  final double otherDeductions;
  final double estimatedTotal;

  const SalaryBreakdown({
    required this.monthlySalary,
    required this.scheduledWorkingDays,
    required this.actualWorkingDays,
    required this.paidLeaveDays,
    required this.unpaidLeaveDays,
    required this.missingDays,
    required this.dailyRate,
    required this.earnedBase,
    required this.paidLeavePay,
    required this.unpaidLeaveDeduction,
    required this.allowances,
    required this.bonus,
    required this.overtimePay,
    required this.lateMinutes,
    required this.earlyLeaveMinutes,
    required this.lateDeduction,
    required this.earlyLeaveDeduction,
    required this.otherDeductions,
    required this.estimatedTotal,
  });
}
