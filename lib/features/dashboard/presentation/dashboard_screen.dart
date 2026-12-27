import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/constants/enums.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import 'package:collection/collection.dart';
import '../../leave/domain/leave_record.dart';
import '../../attendance/domain/attendance_day_record.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});
  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Timer? _ticker;
  DateTime _now = DateTime.now();
  bool _actionLoading = false;
  String? _actionLabel;

  @override
  void initState() {
    super.initState();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    // Reconcile notifications on resume/start.
    Future.microtask(() => ref.read(attendanceActionServiceProvider).reconcileOnResume());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  Future<void> _handleAction(AttendanceEventType type) async {
    if (_actionLoading) return;
    setState(() { _actionLoading = true; _actionLabel = type.label; });
    try {
      final svc = ref.read(attendanceActionServiceProvider);
      final result = await svc.perform(type: type);
      ref.invalidate(todayAttendanceProvider);
      ref.invalidate(monthAttendanceProvider(DateTime(_now.year, _now.month)));
      if (!mounted) return;
      _showResultSheet(type, result.gps.status, result.gps.message, result.gps.isMocked, result.gps.distanceToOfficeMeters);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString()), backgroundColor: AppColors.danger));
    } finally {
      if (mounted) setState(() { _actionLoading = false; _actionLabel = null; });
    }
  }

  void _showResultSheet(AttendanceEventType type, GpsVerificationStatus gps, String? message, bool isMocked, double? distance) {
    final color = _gpsColor(gps);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Icon(_gpsIcon(gps), color: color),
                const SizedBox(width: 8),
                Text('${type.label} ${ref.read(l10nProvider).isVi ? "đã ghi nhận" : "recorded"}', style: Theme.of(context).textTheme.titleMedium),
              ]),
              const SizedBox(height: 12),
              StatusChip(label: gps.label, color: color, icon: _gpsIcon(gps)),
              if (isMocked) ...[
                const SizedBox(height: 8),
                StatusChip(label: ref.read(l10nProvider).isVi ? 'GPS mô phỏng (demo)' : 'Simulated GPS (demo mode)', color: AppColors.info, icon: Icons.science_outlined),
              ],
              if (distance != null) ...[
                const SizedBox(height: 12),
                Text('Distance to office: ${distance.toStringAsFixed(0)} m', style: Theme.of(context).textTheme.bodyMedium),
              ],
              if (message != null) ...[
                const SizedBox(height: 8),
                Text(message, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
              ],
              const SizedBox(height: 16),
              SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(context), child: Text(ref.read(l10nProvider).isVi ? 'Xong' : 'Done'))),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final todayAsync = ref.watch(todayAttendanceProvider);
    final month = DateTime(_now.year, _now.month);
    final monthAsync = ref.watch(monthAttendanceProvider(month));
    final leavesAsync = ref.watch(monthLeavesProvider(month));
    final salaryConfigAsync = ref.watch(salaryConfigProvider);
    final officeAsync = ref.watch(officeConfigProvider);
    final useMockGps = ref.watch(useMockLocationProvider);
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Checkpoint'),
            Text(Formatters.date(_now), style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        actions: [
          if (useMockGps)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Center(child: StatusChip(label: 'Mock GPS', color: AppColors.info, icon: Icons.science_outlined)),
            ),
          IconButton(onPressed: () { ref.invalidate(todayAttendanceProvider); ref.invalidate(monthAttendanceProvider(month)); }, icon: const Icon(Icons.refresh)),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(todayAttendanceProvider);
          ref.invalidate(monthAttendanceProvider(month));
          ref.invalidate(monthLeavesProvider(month));
        },
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            _buildClockCard(context),
            const SizedBox(height: AppSpacing.lg),
            todayAsync.when(
              data: (record) => _buildStatusAndActions(context, record),
              loading: () => const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))),
              error: (e, _) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Text('Failed to load today: $e'))),
            ),
            const SizedBox(height: AppSpacing.lg),
            _buildMonthlySummary(context, monthAsync, leavesAsync, salaryConfigAsync),
            const SizedBox(height: AppSpacing.lg),
            officeAsync.when(
              data: (office) => SectionCard(
                title: l10n.t('office_gps'),
                subtitle: l10n.t('gps_tap_only'),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _infoRow(context, Icons.business_outlined, l10n.isVi ? 'Văn phòng' : 'Office', office.name),
                    const SizedBox(height: 8),
                    _infoRow(context, Icons.radar_outlined, l10n.isVi ? 'Geofence' : 'Geofence', '${office.geofenceRadiusMeters.toStringAsFixed(0)} m'),
                    const SizedBox(height: 8),
                    _infoRow(context, Icons.gps_fixed_outlined, l10n.isVi ? 'Ngưỡng chính xác' : 'Accuracy threshold', '${office.accuracyThresholdMeters.toStringAsFixed(0)} m'),
                    const SizedBox(height: 8),
                    _infoRow(context, Icons.privacy_tip_outlined, l10n.isVi ? 'Riêng tư' : 'Privacy', l10n.isVi ? 'Không theo dõi GPS liên tục/nền.' : 'No continuous or background GPS tracking.'),
                  ],
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(
              title: l10n.t('this_month'),
              child: Row(
                children: [
                  Expanded(child: OutlinedButton.icon(onPressed: () => context.go('/app/calendar'), icon: const Icon(Icons.calendar_month_outlined), label: Text(l10n.t('calendar')))),
                  const SizedBox(width: 12),
                  Expanded(child: OutlinedButton.icon(onPressed: () => context.push('/app/monthly-review/${_now.year}-${_now.month.toString().padLeft(2,'0')}'), icon: const Icon(Icons.lock_outline), label: Text(l10n.t('review_lock')))),
                ],
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildClockCard(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Current time', style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
          const SizedBox(height: 4),
          Text(Formatters.time(_now), style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white, fontSize: 36, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(Formatters.date(_now), style: theme.textTheme.bodyMedium?.copyWith(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _buildStatusAndActions(BuildContext context, AttendanceDayRecord record) {
    final status = record.status;
    final outOpen = record.outSessions.where((s) => s.isOpen).firstOrNull;
    final outMinutes = outOpen == null ? 0 : _now.difference(outOpen.outAt).inMinutes;
    final isWarning = outOpen != null && outMinutes >= AppConstants.outWarningAmberMinutes;
    final isDanger = outOpen != null && outMinutes >= AppConstants.outWarningRedMinutes;

    final lastGps = record.sortedEvents.isNotEmpty ? record.sortedEvents.last.gpsStatus : GpsVerificationStatus.unverified;

    return SectionCard(
      title: 'Today\'s attendance',
      trailing: StatusChip(label: status.label, color: _statusColor(status), icon: _statusIcon(status)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _miniStat('Check-in', record.checkIn == null ? '--:--' : Formatters.time(record.checkIn!.timestamp)),
              _miniStat('Check-out', record.checkOut == null ? '--:--' : Formatters.time(record.checkOut!.timestamp)),
              _miniStat('Working', Formatters.hm(record.totalWorkingDuration)),
              _miniStat('Total Out', Formatters.hm(record.totalOutDuration)),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          if (outOpen != null) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: (isDanger ? AppColors.danger : isWarning ? AppColors.warning : AppColors.info).withOpacity(0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: (isDanger ? AppColors.danger : isWarning ? AppColors.warning : AppColors.info).withOpacity(0.25)),
              ),
              child: Row(
                children: [
                  Icon(isDanger ? Icons.warning_amber_rounded : Icons.timer_outlined, color: isDanger ? AppColors.danger : isWarning ? AppColors.warning : AppColors.info),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Currently Out: ${Formatters.minutes(outMinutes)}', style: TextStyle(fontWeight: FontWeight.w700, color: isDanger ? AppColors.danger : isWarning ? AppColors.warning : AppColors.info)),
                      const SizedBox(height: 2),
                      Text(
                        isDanger
                            ? 'You\'ve been out for 30+ minutes. Please check In.'
                            : isWarning
                                ? 'You\'ve been out for 20+ minutes.'
                                : 'Out session is active.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ]),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(children: [
            Icon(_gpsIcon(lastGps), size: 16, color: _gpsColor(lastGps)),
            const SizedBox(width: 6),
            Text('${ref.read(l10nProvider).isVi ? "GPS cuối" : "Last GPS"}: ${lastGps.label}', style: Theme.of(context).textTheme.bodySmall),
          ]),
          const SizedBox(height: AppSpacing.lg),
          Text(ref.read(l10nProvider).t('quick_actions'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(ref.read(l10nProvider).t('gps_tap_only'), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: AppSpacing.md),
          _buildActionButtons(context, status),
          if (_actionLoading) ...[
            const SizedBox(height: AppSpacing.md),
            Row(children: [const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)), const SizedBox(width: 10), Text(ref.read(l10nProvider).isVi ? 'Đang lấy vị trí cho $_actionLabel...' : 'Capturing location for $_actionLabel...')]),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, AttendanceStatus status) {
    final sm = ref.watch(attendanceStateMachineProvider);
    final allowed = sm.allowedActions(status);
    Widget btn(AttendanceEventType type, {bool primary = false}) {
      final enabled = allowed.contains(type) && !_actionLoading;
      final icon = switch (type) {
        AttendanceEventType.checkIn => Icons.login,
        AttendanceEventType.out => Icons.logout,
        AttendanceEventType.inEvent => Icons.login,
        AttendanceEventType.checkOut => Icons.logout,
      };
      final label = type.label;
      final child = Row(mainAxisSize: MainAxisSize.min, children: [Icon(icon, size: 18), const SizedBox(width: 8), Text(label)]);
      if (primary) {
        return FilledButton(onPressed: enabled ? () => _handleAction(type) : null, child: child);
      }
      return OutlinedButton(onPressed: enabled ? () => _handleAction(type) : null, child: child);
    }

    if (status == AttendanceStatus.notCheckedIn) {
      return SizedBox(width: double.infinity, child: btn(AttendanceEventType.checkIn, primary: true));
    }
    if (status == AttendanceStatus.working) {
      return Row(children: [
        Expanded(child: btn(AttendanceEventType.out)),
        const SizedBox(width: 12),
        Expanded(child: btn(AttendanceEventType.checkOut, primary: true)),
      ]);
    }
    if (status == AttendanceStatus.out) {
      return SizedBox(width: double.infinity, child: btn(AttendanceEventType.inEvent, primary: true));
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: AppColors.success.withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
      child: Row(children: [const Icon(Icons.check_circle, color: AppColors.success), const SizedBox(width: 8), Expanded(child: Text(ref.read(l10nProvider).isVi ? 'Hôm nay bạn đã hoàn thành. Làm tốt lắm!' : 'You\'re done for today. Great work!'))]),
    );
  }

  Widget _buildMonthlySummary(BuildContext context, AsyncValue<List<AttendanceDayRecord>> monthAsync, AsyncValue<List<dynamic>> leavesAsync, AsyncValue salaryConfigAsync) {
    return SectionCard(
      title: ref.read(l10nProvider).t('monthly_summary'),
      subtitle: '${Formatters.monthYear(_now)}',
      child: monthAsync.when(
        loading: () => const Padding(padding: EdgeInsets.all(16), child: Center(child: CircularProgressIndicator())),
        error: (e, _) => Text('Could not load summary: $e'),
        data: (days) {
          final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
          final config = salaryConfigAsync.valueOrNull;
          final worked = days.where((d) => d.checkIn != null).length;
          final missing = days.where((d) {
            final isPast = d.date.isBefore(DateTime(_now.year, _now.month, _now.day));
            final isWeekday = d.date.weekday != DateTime.saturday && d.date.weekday != DateTime.sunday;
            final hasLeave = leaves.any((l) => l.date.year == d.date.year && l.date.month == d.date.month && l.date.day == d.date.day);
            return isPast && isWeekday && d.checkIn == null && !hasLeave;
          }).length;
          double paidLeave = 0;
          double unpaidLeave = 0;
          for (final l in leaves) {
            if (l.type.isPaid) paidLeave += l.type.dayValue; else unpaidLeave += l.type.dayValue;
          }
          final totalOut = days.fold<Duration>(Duration.zero, (p, d) => p + d.totalOutDuration);
          final overtimeHours = days.fold<int>(0, (p, d) {
            final co = d.checkOut?.timestamp;
            if (co == null) return p;
            // rough: after 17:30
            final end = DateTime(d.date.year, d.date.month, d.date.day, 17, 30);
            final diff = co.difference(end).inMinutes;
            return p + (diff > 0 ? diff : 0);
          });

          // Estimated salary (simple)
          String est = '--';
          if (config != null) {
            final calc = ref.read(salaryCalculatorProvider);
            final b = calc.computeForMonth(year: _now.year, month: _now.month, config: config, attendanceDays: days, leaves: leaves.cast());
            est = Formatters.currency(b.estimatedTotal);
          }

          return Column(
            children: [
              Row(children: [
                Expanded(child: StatTile(label: 'Working days', value: '$worked', icon: Icons.work_outline, color: AppColors.primary)),
                const SizedBox(width: 12),
                Expanded(child: StatTile(label: 'Missing', value: '$missing', icon: Icons.error_outline, color: missing > 0 ? AppColors.danger : AppColors.success)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: StatTile(label: 'Paid leave', value: paidLeave.toStringAsFixed(paidLeave % 1 == 0 ? 0 : 1), icon: Icons.beach_access_outlined, color: AppColors.success)),
                const SizedBox(width: 12),
                Expanded(child: StatTile(label: 'Unpaid leave', value: unpaidLeave.toStringAsFixed(unpaidLeave % 1 == 0 ? 0 : 1), icon: Icons.event_busy_outlined, color: AppColors.warning)),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: StatTile(label: 'Overtime', value: Formatters.minutes(overtimeHours), icon: Icons.timelapse_outlined, color: AppColors.info)),
                const SizedBox(width: 12),
                Expanded(child: StatTile(label: 'Total Out', value: Formatters.hm(totalOut), icon: Icons.directions_walk_outlined, color: AppColors.warning)),
              ]),
              const SizedBox(height: AppSpacing.md),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.success.withOpacity(0.15)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet_outlined, color: AppColors.success),
                    const SizedBox(width: 10),
                    Expanded(child: Text('Estimated salary', style: Theme.of(context).textTheme.bodyMedium)),
                    Text(est, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: AppColors.success, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _miniStat(String label, String value) {
    return SizedBox(
      width: 140,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
      ]),
    );
  }

  Widget _infoRow(BuildContext context, IconData icon, String label, String value) {
    return Row(children: [
      Icon(icon, size: 18, color: Theme.of(context).colorScheme.onSurfaceVariant),
      const SizedBox(width: 8),
      Text('$label: ', style: Theme.of(context).textTheme.bodySmall),
      Expanded(child: Text(value, style: Theme.of(context).textTheme.bodyMedium)),
    ]);
  }

  Color _statusColor(AttendanceStatus s) => switch (s) {
        AttendanceStatus.notCheckedIn => AppColors.warning,
        AttendanceStatus.working => AppColors.success,
        AttendanceStatus.out => AppColors.warning,
        AttendanceStatus.checkedOut => AppColors.primary,
      };
  IconData _statusIcon(AttendanceStatus s) => switch (s) {
        AttendanceStatus.notCheckedIn => Icons.schedule,
        AttendanceStatus.working => Icons.work,
        AttendanceStatus.out => Icons.directions_walk,
        AttendanceStatus.checkedOut => Icons.check_circle,
      };

  Color _gpsColor(GpsVerificationStatus s) => switch (s) {
        GpsVerificationStatus.verified => AppColors.success,
        GpsVerificationStatus.manualOverride => AppColors.info,
        GpsVerificationStatus.outsideGeofence => AppColors.danger,
        GpsVerificationStatus.lowAccuracy => AppColors.warning,
        GpsVerificationStatus.permissionDenied => AppColors.danger,
        GpsVerificationStatus.gpsDisabled => AppColors.danger,
        GpsVerificationStatus.timeout => AppColors.warning,
        GpsVerificationStatus.unverified => AppColors.textSecondary,
      };
  IconData _gpsIcon(GpsVerificationStatus s) => switch (s) {
        GpsVerificationStatus.verified => Icons.verified_outlined,
        GpsVerificationStatus.manualOverride => Icons.edit_location_alt_outlined,
        GpsVerificationStatus.outsideGeofence => Icons.location_off_outlined,
        GpsVerificationStatus.lowAccuracy => Icons.gps_not_fixed_outlined,
        GpsVerificationStatus.permissionDenied => Icons.location_disabled_outlined,
        GpsVerificationStatus.gpsDisabled => Icons.gps_off_outlined,
        GpsVerificationStatus.timeout => Icons.timer_off_outlined,
        GpsVerificationStatus.unverified => Icons.location_searching_outlined,
      };
}

