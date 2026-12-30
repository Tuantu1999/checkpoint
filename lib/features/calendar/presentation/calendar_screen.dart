import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/enums.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../../core/widgets/monthly_note_card.dart';
import '../../attendance/domain/attendance_day_record.dart';
import '../../leave/domain/leave_record.dart';

class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});
  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  late DateTime _month;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _month = DateTime(now.year, now.month);
  }

  void _changeMonth(int delta) {
    setState(() => _month = DateTime(_month.year, _month.month + delta));
  }

  @override
  Widget build(BuildContext context) {
    final monthDaysAsync = ref.watch(monthAttendanceProvider(_month));
    final leavesAsync = ref.watch(monthLeavesProvider(_month));
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('calendar')),
        actions: [
          IconButton(onPressed: () => setState(() => _month = DateTime(DateTime.now().year, DateTime.now().month)), icon: const Icon(Icons.today_outlined), tooltip: l10n.t('this_month')),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.lg),
        children: [
          SectionCard(
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(onPressed: () => _changeMonth(-1), icon: const Icon(Icons.chevron_left)),
                    Expanded(child: Center(child: Text(Formatters.monthYear(_month), style: Theme.of(context).textTheme.titleMedium))),
                    IconButton(onPressed: () => _changeMonth(1), icon: const Icon(Icons.chevron_right)),
                  ],
                ),
                const SizedBox(height: 8),
                _weekdayHeader(context),
                const SizedBox(height: 8),
                monthDaysAsync.when(
                  loading: () => const Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
                  error: (e, _) => Text('${l10n.t('error')}: $e'),
                  data: (days) {
                    final leaves = leavesAsync.valueOrNull ?? <LeaveRecord>[];
                    return _buildGrid(context, days, leaves);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          _legend(context),
          const SizedBox(height: AppSpacing.lg),
          SectionCard(
            title: l10n.t('monthly_note'),
            subtitle: l10n.t('tap_day_hint'),
            child: MonthlyNoteCard(month: _month),
          ),
        ],
      ),
    );
  }

  Widget _weekdayHeader(BuildContext context) {
    final l10n = ref.read(l10nProvider);
    final labels = List.generate(7, (i) => l10n.weekdayShort(i + 1));
    return Row(children: labels.map((l) => Expanded(child: Center(child: Text(l, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600))))).toList());
  }

  Widget _buildGrid(BuildContext context, List<AttendanceDayRecord> days, List<LeaveRecord> leaves) {
    final first = DateTime(_month.year, _month.month, 1);
    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final leading = first.weekday - DateTime.monday; // 0-based
    final totalCells = ((leading + daysInMonth) / 7).ceil() * 7;
    final today = DateTime.now();

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: totalCells,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6, childAspectRatio: 0.85),
      itemBuilder: (context, index) {
        final dayNum = index - leading + 1;
        if (dayNum < 1 || dayNum > daysInMonth) return const SizedBox.shrink();
        final date = DateTime(_month.year, _month.month, dayNum);
        final record = days.firstWhereOrNull((d) => d.date.day == dayNum) ?? AttendanceDayRecord.empty(date);
        final leave = leaves.firstWhereOrNull((l) => l.date.year == date.year && l.date.month == date.month && l.date.day == date.day);
        final style = _dayStyle(date, record, leave, today);
        final isToday = date.year == today.year && date.month == today.month && date.day == today.day;

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _showDayDetail(date, record, leave),
          child: Container(
            decoration: BoxDecoration(
              color: style.bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: isToday ? Theme.of(context).colorScheme.primary : style.border, width: isToday ? 2 : 1.5),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('$dayNum', style: TextStyle(fontWeight: FontWeight.w600, color: style.fg, fontSize: 13)),
                if (style.label != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(style.label!, style: TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: style.fg)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  _DayStyle _dayStyle(DateTime date, AttendanceDayRecord record, LeaveRecord? leave, DateTime today) {
    final isFuture = date.isAfter(DateTime(today.year, today.month, today.day));
    final isWeekend = date.weekday == DateTime.saturday || date.weekday == DateTime.sunday;

    // High-contrast, clearly distinct palette for every status.
    const paid = _DayStyle(bg: Color(0xFFB9F6CA), border: Color(0xFF00C853), fg: Color(0xFF1B5E20));
    const paidHalf = _DayStyle(bg: Color(0xFFA7FFEB), border: Color(0xFF00BFA5), fg: Color(0xFF004D40), label: '1/2');
    const unpaid = _DayStyle(bg: Color(0xFFFFE0B2), border: Color(0xFFFF9800), fg: Color(0xFFE65100));
    const unpaidHalf = _DayStyle(bg: Color(0xFFFFE0B2), border: Color(0xFFFF9800), fg: Color(0xFFE65100), label: '1/2');
    const inProgress = _DayStyle(bg: Color(0xFFBBDEFB), border: Color(0xFF2979FF), fg: Color(0xFF0D47A1));
    const missing = _DayStyle(bg: Color(0xFFFFCDD2), border: Color(0xFFD50000), fg: Color(0xFFB71C1C), label: '!');
    const missingNoLabel = _DayStyle(bg: Color(0xFFFFCDD2), border: Color(0xFFD50000), fg: Color(0xFFB71C1C));
    const futureOrWeekend = _DayStyle(bg: Color(0xFFF5F5F5), border: Color(0xFFBDBDBD), fg: Color(0xFF757575));

    if (leave != null) {
      if (leave.type == LeaveType.paidFull) return paid;
      if (leave.type.isHalfDay && leave.type.isPaid) return paidHalf;
      return leave.type.isHalfDay ? unpaidHalf : unpaid;
    }

    if (record.checkIn != null && record.checkOut != null) {
      return paid;
    }
    if (record.checkIn != null && record.checkOut == null) {
      // in progress or missing checkout (past)
      if (!isFuture && !isWeekend && !(date.year == today.year && date.month == today.month && date.day == today.day)) {
        return missing;
      }
      return inProgress;
    }
    if (isFuture || isWeekend) {
      return futureOrWeekend;
    }
    // past working day, no attendance, no leave
    return missingNoLabel;
  }

  void _showDayDetail(DateTime date, AttendanceDayRecord record, LeaveRecord? leave) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        minChildSize: 0.4,
        maxChildSize: 0.92,
        builder: (context, scrollController) => _DayDetailSheet(
          date: date,
          record: record,
          leave: leave,
          scrollController: scrollController,
          onChanged: () {
            ref.invalidate(monthAttendanceProvider(_month));
            ref.invalidate(monthLeavesProvider(_month));
            ref.invalidate(todayAttendanceProvider);
          },
        ),
      ),
    );
  }

  Widget _legend(BuildContext context) {
    Widget item(Color color, String label, {String? marker}) {
      return Row(mainAxisSize: MainAxisSize.min, children: [
        Container(width: 14, height: 14, decoration: BoxDecoration(color: color.withOpacity(0.35), border: Border.all(color: color, width: 1.5), borderRadius: BorderRadius.circular(4))),
        const SizedBox(width: 6),
        Text(label, style: Theme.of(context).textTheme.bodySmall),
      ]);
    }
    final l10n = ref.read(l10nProvider);
    return Wrap(spacing: 16, runSpacing: 8, children: [
      item(const Color(0xFF00C853), l10n.t('legend_completed_paid')),
      item(const Color(0xFFFF9800), l10n.t('legend_unpaid')),
      item(const Color(0xFFD50000), l10n.t('legend_missing')),
      item(const Color(0xFF2979FF), l10n.t('legend_in_progress')),
    ]);
  }
}

class _DayStyle {
  final Color bg;
  final Color border;
  final Color fg;
  final String? label;
  const _DayStyle({required this.bg, required this.border, required this.fg, this.label});
}

class _DayDetailSheet extends ConsumerWidget {
  final DateTime date;
  final AttendanceDayRecord record;
  final LeaveRecord? leave;
  final ScrollController scrollController;
  final VoidCallback onChanged;
  const _DayDetailSheet({required this.date, required this.record, required this.leave, required this.scrollController, required this.onChanged});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final events = record.sortedEvents;
    final l10n = ref.watch(l10nProvider);
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Text(Formatters.date(date), style: theme.textTheme.titleLarge),
        const SizedBox(height: 4),
        Text(_weekdayName(l10n, date.weekday), style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        if (leave != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: (leave!.type.isPaid ? AppColors.success : AppColors.textSecondary).withOpacity(0.08), borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Icon(Icons.event_note_outlined, color: leave!.type.isPaid ? AppColors.success : AppColors.textSecondary),
              const SizedBox(width: 8),
              Expanded(child: Text(l10n.leaveLabel(leave!.type.name), style: theme.textTheme.bodyMedium)),
              IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await _confirmAndDeleteLeave(context, ref); }),
            ]),
          ),
        const SizedBox(height: 12),
        SectionCard(
          title: l10n.t('attendance_timeline'),
          child: events.isEmpty
              ? Text(l10n.t('no_attendance_events'), style: theme.textTheme.bodySmall)
              : Column(children: [
                  for (int i = 0; i < events.length; i++) _eventTile(context, ref, events[i], isLast: i == events.length - 1),
                ]),
        ),
        const SizedBox(height: 12),
        SectionCard(
          title: l10n.t('day_summary'),
          child: Column(children: [
            _row(context, l10n.t('check_in'), record.checkIn == null ? '--' : Formatters.time(record.checkIn!.timestamp)),
            _row(context, l10n.t('check_out'), record.checkOut == null ? '--' : Formatters.time(record.checkOut!.timestamp)),
            _row(context, l10n.t('total_working'), Formatters.hm(record.totalWorkingDuration)),
            _row(context, l10n.t('total_out'), Formatters.hm(record.totalOutDuration)),
            _row(context, l10n.t('out_sessions'), '${record.outSessions.length}'),
            _row(context, l10n.t('gps_last'), events.isEmpty ? '--' : l10n.gpsLabel(events.last.gpsStatus.name)),
            _row(context, l10n.t('leave'), leave == null ? l10n.t('none') : l10n.leaveLabel(leave!.type.name)),
          ]),
        ),
        const SizedBox(height: 16),
        Text(l10n.t('actions'), style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(onPressed: () => _addLeave(context, ref), icon: const Icon(Icons.beach_access_outlined), label: Text(l10n.t('add_leave'))),
          OutlinedButton.icon(onPressed: () => _addCorrection(context, ref), icon: const Icon(Icons.edit_calendar_outlined), label: Text(l10n.t('correction'))),
        ]),
        const SizedBox(height: 8),
        Text(l10n.t('correction_note'), style: theme.textTheme.bodySmall),
      ],
    );
  }

  Widget _eventTile(BuildContext context, WidgetRef ref, dynamic e, {required bool isLast}) {
    final event = e; // AttendanceEvent
    final theme = Theme.of(context);
    final color = _eventColor(event.type);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Column(children: [
          Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
          if (!isLast) Container(width: 2, height: 44, color: Theme.of(context).colorScheme.outline),
        ]),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Text(ref.read(l10nProvider).eventLabel(event.type.name), style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
              const Spacer(),
              Text(Formatters.time(event.timestamp), style: theme.textTheme.bodySmall),
            ]),
            const SizedBox(height: 2),
            Text('GPS: ${ref.read(l10nProvider).gpsLabel(event.gpsStatus.name)}${event.distanceToOfficeMeters != null ? ' • ${event.distanceToOfficeMeters!.toStringAsFixed(0)}m' : ''}', style: theme.textTheme.bodySmall),
            if (event.manualOverrideReason != null) Text('${ref.read(l10nProvider).t('reason')}: ${event.manualOverrideReason}', style: theme.textTheme.bodySmall),
          ]),
        ),
        if (event.type == AttendanceEventType.checkIn || event.type == AttendanceEventType.checkOut)
          IconButton(
            icon: const Icon(Icons.edit_outlined, size: 18),
            tooltip: ref.read(l10nProvider).t('edit'),
            onPressed: () => _editEvent(context, ref, event),
          ),
        IconButton(
          icon: const Icon(Icons.delete_outline, size: 18),
          tooltip: ref.read(l10nProvider).t('remove'),
          onPressed: () => _confirmDeleteEvent(context, ref, event.id),
        ),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)), Text(value, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600))]),
    );
  }

  Color _eventColor(AttendanceEventType type) => switch (type) {
        AttendanceEventType.checkIn => AppColors.success,
        AttendanceEventType.out => AppColors.warning,
        AttendanceEventType.inEvent => AppColors.info,
        AttendanceEventType.checkOut => AppColors.primary,
      };

  Future<void> _addLeave(BuildContext context, WidgetRef ref) async {
    final l10n = ref.read(l10nProvider);
    LeaveType selected = LeaveType.paidFull;
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setS) {
        return AlertDialog(
          title: Text(l10n.t('add_leave')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            DropdownButtonFormField<LeaveType>(
              value: selected,
              decoration: InputDecoration(labelText: l10n.t('leave_type')),
              items: LeaveType.values.map((t) => DropdownMenuItem(value: t, child: Text(l10n.leaveLabel(t.name), style: const TextStyle(fontSize: 13)))).toList(),
              onChanged: (v) => setS(() => selected = v ?? selected),
            ),
            const SizedBox(height: 12),
            TextField(controller: reasonCtrl, decoration: InputDecoration(labelText: l10n.t('reason_optional'))),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('save'))),
          ],
        );
      }),
    );
    if (ok != true) return;
    final id = leave?.id ?? 'leave_${date.millisecondsSinceEpoch}';
    await ref.read(leaveRepositoryProvider).saveLeave(LeaveRecord(id: id, date: date, type: selected, reason: reasonCtrl.text.trim().isEmpty ? null : reasonCtrl.text.trim()));
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _addCorrection(BuildContext context, WidgetRef ref) async {
    final l10n = ref.read(l10nProvider);
    AttendanceEventType type = AttendanceEventType.checkIn;
    final timeCtrl = TextEditingController(text: '08:30');
    final reasonCtrl = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(builder: (context, setS) => AlertDialog(
        title: Text(l10n.t('attendance_correction')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          DropdownButtonFormField<AttendanceEventType>(
            value: type,
            decoration: InputDecoration(labelText: l10n.t('event_type')),
            items: [AttendanceEventType.checkIn, AttendanceEventType.checkOut]
                .map((t) => DropdownMenuItem(value: t, child: Text(l10n.eventLabel(t.name))))
                .toList(),
            onChanged: (v) => setS(() => type = v ?? type),
          ),
          const SizedBox(height: 12),
          TextField(controller: timeCtrl, decoration: InputDecoration(labelText: l10n.t('time_hhmm'))),
          const SizedBox(height: 12),
          TextField(controller: reasonCtrl, decoration: InputDecoration(labelText: l10n.t('reason'))),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('save'))),
        ],
      )),
    );
    if (ok != true) return;
    if (reasonCtrl.text.trim().isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('reason_required'))));
      return;
    }
    final parts = timeCtrl.text.split(':');
    final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '') ?? 8;
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '') ?? 0;
    final ts = DateTime(date.year, date.month, date.day, hour, minute);
    await ref.read(attendanceRepositoryProvider).addManualCorrection(date: date, type: type, timestamp: ts, reason: reasonCtrl.text.trim());
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _editEvent(BuildContext context, WidgetRef ref, dynamic event) async {
    // Only check-in/check-out are editable. Out/In remain unchanged.
    if (event.type != AttendanceEventType.checkIn && event.type != AttendanceEventType.checkOut) {
      return;
    }
    final l10n = ref.read(l10nProvider);
    final timeCtrl = TextEditingController(text: Formatters.time(event.timestamp));
    final reasonCtrl = TextEditingController(text: event.manualOverrideReason ?? '');
    final title = event.type == AttendanceEventType.checkIn ? l10n.t('edit_check_in') : l10n.t('edit_check_out');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: timeCtrl,
              decoration: InputDecoration(labelText: l10n.t('time_hhmm')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonCtrl,
              decoration: InputDecoration(labelText: l10n.t('reason')),
            ),
            const SizedBox(height: 8),
            Text(l10n.t('edit_checkin_checkout_only'), style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('save'))),
        ],
      ),
    );
    if (ok != true) return;
    if (reasonCtrl.text.trim().isEmpty) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('reason_required'))));
      return;
    }
    final parts = timeCtrl.text.trim().split(':');
    final hour = int.tryParse(parts.isNotEmpty ? parts[0] : '');
    final minute = int.tryParse(parts.length > 1 ? parts[1] : '');
    if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.t('invalid_time'))));
      return;
    }
    final ts = DateTime(date.year, date.month, date.day, hour, minute);
    await ref.read(attendanceRepositoryProvider).updateEvent(date: date, eventId: event.id as String, timestamp: ts, reason: reasonCtrl.text.trim());
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _confirmDeleteEvent(BuildContext context, WidgetRef ref, String eventId) async {
    final l10n = ref.read(l10nProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('remove_event_title')),
        content: Text(l10n.t('remove_event_body')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('remove'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(attendanceRepositoryProvider).deleteEvent(date: date, eventId: eventId);
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  Future<void> _confirmAndDeleteLeave(BuildContext context, WidgetRef ref) async {
    final l10n = ref.read(l10nProvider);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('remove_leave_title')),
        content: Text(l10n.t('remove_leave_body')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.t('cancel'))),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(l10n.t('remove'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(leaveRepositoryProvider).deleteLeave(leave!.id);
    onChanged();
    if (context.mounted) Navigator.pop(context);
  }

  String _weekdayName(AppStrings l10n, int weekday) => l10n.weekdayLong(weekday);
}

