import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../attendance/domain/attendance_day_record.dart';
import '../../leave/domain/leave_record.dart';

enum InsightRange { week, month, quarter, year, custom }

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key});
  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  InsightRange _range = InsightRange.month;
  DateTimeRange? _custom;

  DateTimeRange _resolveRange() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    switch (_range) {
      case InsightRange.week:
        final start = today.subtract(Duration(days: today.weekday - DateTime.monday));
        return DateTimeRange(start: start, end: start.add(const Duration(days: 6)));
      case InsightRange.month:
        final start = DateTime(now.year, now.month, 1);
        final end = DateTime(now.year, now.month + 1, 0);
        return DateTimeRange(start: start, end: end);
      case InsightRange.quarter:
        final qStartMonth = ((now.month - 1) ~/ 3) * 3 + 1;
        final start = DateTime(now.year, qStartMonth, 1);
        final end = DateTime(now.year, qStartMonth + 3, 0);
        return DateTimeRange(start: start, end: end);
      case InsightRange.year:
        return DateTimeRange(start: DateTime(now.year, 1, 1), end: DateTime(now.year, 12, 31));
      case InsightRange.custom:
        return _custom ?? DateTimeRange(start: DateTime(now.year, now.month, 1), end: today);
    }
  }

  @override
  Widget build(BuildContext context) {
    final range = _resolveRange();
    final month = DateTime(range.start.year, range.start.month);
    final attendanceAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            title: 'Filters',
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Wrap(spacing: 8, runSpacing: 8, children: InsightRange.values.map((r) {
                final label = switch (r) { InsightRange.week => 'Week', InsightRange.month => 'Month', InsightRange.quarter => 'Quarter', InsightRange.year => 'Year', InsightRange.custom => 'Custom' };
                return ChoiceChip(label: Text(label), selected: _range == r, onSelected: (_) async {
                  if (r == InsightRange.custom) {
                    final picked = await showDateRangePicker(context: context, firstDate: DateTime(2024), lastDate: DateTime(2030), initialDateRange: range);
                    if (picked != null) setState(() { _custom = picked; _range = r; });
                  } else {
                    setState(() => _range = r);
                  }
                });
              }).toList()),
              const SizedBox(height: 8),
              Text('${Formatters.date(range.start)} - ${Formatters.date(range.end)}', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          const SizedBox(height: AppSpacing.lg),
          attendanceAsync.when(
            loading: () => const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
            error: (e, _) => Text('Error: $e'),
            data: (days) {
              final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
              final filtered = days.where((d) => !d.date.isBefore(range.start) && !d.date.isAfter(range.end)).toList();
              return _buildMetrics(context, filtered, leaves, range);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMetrics(BuildContext context, List<AttendanceDayRecord> days, List<LeaveRecord> leaves, DateTimeRange range) {
    final configAsync = ref.watch(salaryConfigProvider);
    final config = configAsync.valueOrNull;

    int worked = 0, lateDays = 0, lateMinutes = 0, earlyDays = 0, earlyMinutes = 0, otMinutes = 0, out20 = 0, out30 = 0;
    Duration totalOut = Duration.zero;
    final outDurations = <double>[];

    for (final d in days) {
      if (d.checkIn != null) worked++;
      final outMins = d.totalOutDuration.inMinutes;
      totalOut += d.totalOutDuration;
      if (outMins > 0) outDurations.add(outMins.toDouble());
      for (final s in d.outSessions) {
        final mins = s.duration.inMinutes;
        if (mins >= 20) out20++;
        if (mins >= 30) out30++;
      }
      if (config != null && d.checkIn != null) {
        final start = _parseTime(d.date, config.startTime);
        final lm = d.checkIn!.timestamp.difference(start).inMinutes;
        if (lm > 0) { lateDays++; lateMinutes += lm; }
        if (d.checkOut != null) {
          final end = _parseTime(d.date, config.endTime);
          final em = end.difference(d.checkOut!.timestamp).inMinutes;
          if (em > 0) { earlyDays++; earlyMinutes += em; }
          final ot = d.checkOut!.timestamp.difference(end).inMinutes;
          if (ot > 0) otMinutes += ot;
        }
      }
    }

    double paidLeave = 0, unpaidLeave = 0;
    for (final l in leaves) {
      if (l.date.isBefore(range.start) || l.date.isAfter(range.end)) continue;
      if (l.type.isPaid) paidLeave += l.type.dayValue; else unpaidLeave += l.type.dayValue;
    }
    final avgOut = outDurations.isEmpty ? 0.0 : outDurations.reduce((a,b)=>a+b) / outDurations.length;
    final attendanceRate = days.isEmpty ? 0.0 : (worked / days.where((d)=>d.date.weekday < 6).length.clamp(1, 999)) * 100;

    return Column(children: [
      GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.5,
        children: [
          StatTile(label: 'Working days', value: '$worked', icon: Icons.work_outline, color: AppColors.primary),
          StatTile(label: 'Attendance rate', value: '${attendanceRate.toStringAsFixed(0)}%', icon: Icons.pie_chart_outline, color: AppColors.success),
          StatTile(label: 'Paid leave', value: paidLeave.toStringAsFixed(paidLeave%1==0?0:1), icon: Icons.beach_access_outlined, color: AppColors.success),
          StatTile(label: 'Unpaid leave', value: unpaidLeave.toStringAsFixed(unpaidLeave%1==0?0:1), icon: Icons.event_busy_outlined, color: AppColors.warning),
          StatTile(label: 'Late days', value: '$lateDays', icon: Icons.schedule_outlined, color: AppColors.warning),
          StatTile(label: 'Late minutes', value: '${lateMinutes}m', icon: Icons.timer_outlined, color: AppColors.warning),
          StatTile(label: 'Early leave days', value: '$earlyDays', icon: Icons.directions_run_outlined, color: AppColors.warning),
          StatTile(label: 'Early minutes', value: '${earlyMinutes}m', icon: Icons.timelapse_outlined, color: AppColors.warning),
          StatTile(label: 'Total Out', value: Formatters.hm(totalOut), icon: Icons.directions_walk_outlined, color: AppColors.info),
          StatTile(label: 'Avg Out', value: '${avgOut.toStringAsFixed(0)}m', icon: Icons.av_timer_outlined, color: AppColors.info),
          StatTile(label: 'Out >=20m', value: '$out20', icon: Icons.warning_amber_outlined, color: AppColors.warning),
          StatTile(label: 'Out >=30m', value: '$out30', icon: Icons.error_outline, color: AppColors.danger),
          StatTile(label: 'Overtime', value: Formatters.minutes(otMinutes), icon: Icons.more_time, color: AppColors.primary),
        ],
      ),
      const SizedBox(height: AppSpacing.lg),
      SectionCard(title: 'Check-in trend (minute of day)', child: SizedBox(height: 220, child: _checkInChart(days))),
      const SizedBox(height: AppSpacing.lg),
      SectionCard(title: 'Total Out duration (minutes)', child: SizedBox(height: 220, child: _outChart(days))),
    ]);
  }

  Widget _checkInChart(List<AttendanceDayRecord> days) {
    final points = <FlSpot>[];
    for (int i = 0; i < days.length; i++) {
      final d = days[i];
      if (d.checkIn == null) continue;
      final t = d.checkIn!.timestamp;
      points.add(FlSpot(i.toDouble(), (t.hour * 60 + t.minute).toDouble()));
    }
    if (points.isEmpty) return const Center(child: Text('No check-in data'));
    return LineChart(LineChartData(
      minY: 420, // 07:00
      maxY: 660, // 11:00
      gridData: const FlGridData(show: true),
      titlesData: FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 40, getTitlesWidget: (v, _) => Text('${(v~/60).toString().padLeft(2,'0')}:${(v%60).toInt().toString().padLeft(2,'0')}', style: const TextStyle(fontSize: 10)))),
        bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      lineBarsData: [LineChartBarData(spots: points, isCurved: true, color: AppColors.primary, barWidth: 3, dotData: const FlDotData(show: true))],
    ));
  }

  Widget _outChart(List<AttendanceDayRecord> days) {
    final bars = <BarChartGroupData>[];
    for (int i = 0; i < days.length; i++) {
      final mins = days[i].totalOutDuration.inMinutes.toDouble();
      if (mins <= 0) continue;
      bars.add(BarChartGroupData(x: i, barRods: [BarChartRodData(toY: mins, color: AppColors.warning, width: 10, borderRadius: BorderRadius.circular(4))]));
    }
    if (bars.isEmpty) return const Center(child: Text('No Out data'));
    return BarChart(BarChartData(
      gridData: const FlGridData(show: true),
      titlesData: const FlTitlesData(
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28)),
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      barGroups: bars,
    ));
  }

  DateTime _parseTime(DateTime date, String hm) {
    final parts = hm.split(':');
    return DateTime(date.year, date.month, date.day, int.parse(parts[0]), int.parse(parts[1]));
  }
}
