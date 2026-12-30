import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/money_input.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../salary/domain/salary_breakdown.dart';
import '../../salary/domain/salary_config.dart';
import '../domain/salary_scenario.dart';

class SalarySimulatorScreen extends ConsumerStatefulWidget {
  const SalarySimulatorScreen({super.key});
  @override
  ConsumerState<SalarySimulatorScreen> createState() => _SalarySimulatorScreenState();
}

class _SalarySimulatorScreenState extends ConsumerState<SalarySimulatorScreen> {
  final _workingDays = TextEditingController(text: '22');
  final _paidLeave = TextEditingController(text: '1');
  final _unpaidLeave = TextEditingController(text: '0');
  final _lateMinutes = TextEditingController(text: '0');
  final _earlyMinutes = TextEditingController(text: '0');
  final _otWeekday = TextEditingController(text: '0');
  final _otSat = TextEditingController(text: '0');
  final _otSun = TextEditingController(text: '0');
  final _otHoliday = TextEditingController(text: '0');
  final _allowances = TextEditingController(text: '0');
  final _bonus = TextEditingController(text: '0');
  final _otherDeductions = TextEditingController(text: '0');

  SalaryBreakdown? _result;
  SalaryBreakdown? _baseline;
  List<SalaryScenario> _scenarios = [];
  bool _loadedScenarios = false;
  String? _compareA;
  String? _compareB;

  @override
  void dispose() {
    for (final c in [_workingDays,_paidLeave,_unpaidLeave,_lateMinutes,_earlyMinutes,_otWeekday,_otSat,_otSun,_otHoliday,_allowances,_bonus,_otherDeductions]) { c.dispose(); }
    super.dispose();
  }

  double _d(TextEditingController c) => double.tryParse(c.text.trim()) ?? 0;
  double _money(TextEditingController c) => ThousandsSeparatorFormatter.parse(c.text);
  int _i(TextEditingController c) => int.tryParse(c.text.trim()) ?? 0;

  Future<void> _loadScenarios() async {
    final list = await ref.read(salaryScenarioRepositoryProvider).getAll();
    if (mounted) setState(() { _scenarios = list; _loadedScenarios = true; });
  }

  void _prefillFromActual(SalaryConfig config) async {
    final now = DateTime.now();
    final month = DateTime(now.year, now.month);
    final days = await ref.read(attendanceRepositoryProvider).getMonth(month.year, month.month);
    final leaves = await ref.read(leaveRepositoryProvider).getMonth(month.year, month.month);
    final b = ref.read(salaryCalculatorProvider).computeForMonth(year: now.year, month: now.month, config: config, attendanceDays: days, leaves: leaves);
    setState(() {
      _workingDays.text = b.actualWorkingDays.toString();
      _paidLeave.text = b.paidLeaveDays.toString();
      _unpaidLeave.text = b.unpaidLeaveDays.toString();
      _lateMinutes.text = b.lateMinutes.toString();
      _earlyMinutes.text = b.earlyLeaveMinutes.toString();
      _allowances.text = ThousandsSeparatorFormatter.format(b.allowances.toStringAsFixed(0));
      _bonus.text = ThousandsSeparatorFormatter.format(b.bonus.toStringAsFixed(0));
      _otherDeductions.text = ThousandsSeparatorFormatter.format(b.otherDeductions.toStringAsFixed(0));
      _baseline = b;
      _result = null;
    });
  }

  void _calculate(SalaryConfig config) {
    final calc = ref.read(salaryCalculatorProvider);
    final scheduled = calc.scheduledWorkingDaysInMonth(DateTime.now().year, DateTime.now().month, config);
    final result = calc.simulate(
      config: config,
      scheduledWorkingDays: scheduled,
      actualWorkingDays: _i(_workingDays),
      paidLeaveDays: _d(_paidLeave),
      unpaidLeaveDays: _d(_unpaidLeave),
      lateMinutes: _i(_lateMinutes),
      earlyLeaveMinutes: _i(_earlyMinutes),
      weekdayOvertimeHours: _d(_otWeekday),
      saturdayOvertimeHours: _d(_otSat),
      sundayOvertimeHours: _d(_otSun),
      holidayOvertimeHours: _d(_otHoliday),
      allowances: _money(_allowances),
      bonus: _money(_bonus),
      otherDeductions: _money(_otherDeductions),
    );
    setState(() => _result = result);
  }

  SalaryScenario _currentAsScenario(String name, {String? id}) {
    return SalaryScenario(
      id: id ?? 'sc_${DateTime.now().microsecondsSinceEpoch}',
      name: name,
      createdAt: DateTime.now(),
      scheduledWorkingDays: int.tryParse(_workingDays.text) ?? 0,
      actualWorkingDays: _i(_workingDays),
      paidLeaveDays: _d(_paidLeave),
      unpaidLeaveDays: _d(_unpaidLeave),
      lateMinutes: _i(_lateMinutes),
      earlyLeaveMinutes: _i(_earlyMinutes),
      weekdayOvertimeHours: _d(_otWeekday),
      saturdayOvertimeHours: _d(_otSat),
      sundayOvertimeHours: _d(_otSun),
      holidayOvertimeHours: _d(_otHoliday),
      allowances: _money(_allowances),
      bonus: _money(_bonus),
      otherDeductions: _money(_otherDeductions),
    );
  }

  void _applyScenario(SalaryScenario s) {
    _workingDays.text = s.actualWorkingDays.toString();
    _paidLeave.text = s.paidLeaveDays.toString();
    _unpaidLeave.text = s.unpaidLeaveDays.toString();
    _lateMinutes.text = s.lateMinutes.toString();
    _earlyMinutes.text = s.earlyLeaveMinutes.toString();
    _otWeekday.text = s.weekdayOvertimeHours.toString();
    _otSat.text = s.saturdayOvertimeHours.toString();
    _otSun.text = s.sundayOvertimeHours.toString();
    _otHoliday.text = s.holidayOvertimeHours.toString();
    _allowances.text = ThousandsSeparatorFormatter.format(s.allowances.toStringAsFixed(0));
    _bonus.text = ThousandsSeparatorFormatter.format(s.bonus.toStringAsFixed(0));
    _otherDeductions.text = ThousandsSeparatorFormatter.format(s.otherDeductions.toStringAsFixed(0));
    setState(() {});
  }

  Future<void> _saveScenario() async {
    final l10n = ref.read(l10nProvider);
    final defaultName = '${l10n.t('scenario')} ${_scenarios.length + 1}';
    final nameCtrl = TextEditingController(text: defaultName);
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(l10n.t('save_scenario')),
      content: TextField(controller: nameCtrl, decoration: InputDecoration(labelText: l10n.t('scenario_name'))),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: Text(l10n.t('cancel'))), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(l10n.t('save')))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).save(_currentAsScenario(nameCtrl.text.trim().isEmpty ? l10n.t('scenario') : nameCtrl.text.trim()));
    await _loadScenarios();
  }

  Future<void> _renameScenario(SalaryScenario s) async {
    final l10n = ref.read(l10nProvider);
    final ctrl = TextEditingController(text: s.name);
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(l10n.t('rename_scenario')),
      content: TextField(controller: ctrl, decoration: InputDecoration(labelText: l10n.t('name'))),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: Text(l10n.t('cancel'))), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(l10n.t('rename')))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).save(s.copyWith(name: ctrl.text.trim()));
    await _loadScenarios();
  }

  Future<void> _deleteScenario(SalaryScenario s) async {
    final l10n = ref.read(l10nProvider);
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: Text(l10n.t('delete_scenario')),
      content: Text(l10n.tf('delete_scenario_body', {'name': s.name})),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: Text(l10n.t('cancel'))), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: Text(l10n.t('delete')))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).delete(s.id);
    await _loadScenarios();
  }

  Future<void> _duplicateScenario(SalaryScenario s) async {
    final copy = s.copyWith(id: 'sc_${DateTime.now().microsecondsSinceEpoch}', name: '${s.name} (${ref.read(l10nProvider).t('copy')})', createdAt: DateTime.now());
    await ref.read(salaryScenarioRepositoryProvider).save(copy);
    await _loadScenarios();
  }

  void _reset() {
    _workingDays.text = '22';
    _paidLeave.text = '0';
    _unpaidLeave.text = '0';
    _lateMinutes.text = '0';
    _earlyMinutes.text = '0';
    _otWeekday.text = '0';
    _otSat.text = '0';
    _otSun.text = '0';
    _otHoliday.text = '0';
    _allowances.text = '0';
    _bonus.text = '0';
    _otherDeductions.text = '0';
    setState(() => _result = null);
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(salaryConfigProvider(DateTime(DateTime.now().year, DateTime.now().month)));
    if (!_loadedScenarios) _loadScenarios();
    final l10n = ref.watch(l10nProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('salary_simulator')), actions: [
        IconButton(onPressed: _reset, icon: const Icon(Icons.restart_alt), tooltip: l10n.t('reset')),
      ]),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (config) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionCard(
              title: l10n.t('what_if_simulation'),
              subtitle: l10n.t('what_if_sub'),
              child: Column(children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(onPressed: () => _prefillFromActual(config), icon: const Icon(Icons.download_outlined), label: Text(l10n.t('load_actual_baseline'))),
                ]),
              ]),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(title: l10n.t('inputs'), child: Column(children: [
              _field(_workingDays, l10n.t('actual_working_days')),
              _field(_paidLeave, l10n.t('paid_leave_days')),
              _field(_unpaidLeave, l10n.t('unpaid_leave_days')),
              _field(_lateMinutes, l10n.t('late_minutes')),
              _field(_earlyMinutes, l10n.t('early_departure_minutes')),
              _field(_otWeekday, l10n.t('ot_weekday_hours')),
              _field(_otSat, l10n.t('ot_saturday_hours')),
              _field(_otSun, l10n.t('ot_sunday_hours')),
              _field(_otHoliday, l10n.t('ot_holiday_hours')),
              _field(_allowances, l10n.t('allowances_vnd'), money: true),
              _field(_bonus, l10n.t('bonuses_vnd'), money: true),
              _field(_otherDeductions, l10n.t('other_deductions_vnd'), money: true),
            ])),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(child: FilledButton.icon(onPressed: () => _calculate(config), icon: const Icon(Icons.calculate_outlined), label: Text(l10n.t('calculate')))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(onPressed: _saveScenario, icon: const Icon(Icons.save_outlined), label: Text(l10n.t('save_scenario')))),
            ]),
            const SizedBox(height: AppSpacing.lg),
            if (_result != null) _resultCard(context, config, _result!),
            const SizedBox(height: AppSpacing.lg),
            _scenariosCard(context, config),
          ],
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {bool money = false}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: c,
      keyboardType: money ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: money ? const [ThousandsSeparatorFormatter()] : null,
      decoration: InputDecoration(labelText: label),
    ),
  );

  Widget _resultCard(BuildContext context, SalaryConfig config, SalaryBreakdown r) {
    final l10n = ref.read(l10nProvider);
    final baseline = _baseline;
    final diff = baseline == null ? null : r.estimatedTotal - baseline.estimatedTotal;
    final pct = (baseline == null || baseline.estimatedTotal == 0) ? null : (diff! / baseline.estimatedTotal) * 100;
    return SectionCard(
      title: l10n.t('result'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(Formatters.currency(r.estimatedTotal), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.success)),
        const SizedBox(height: 8),
        if (diff != null) ...[
          Text('${l10n.t('diff_vs_baseline')}: ${diff >= 0 ? '+' : ''}${Formatters.currency(diff)} (${pct!.toStringAsFixed(1)}%)',
              style: TextStyle(color: diff >= 0 ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
        ],
        const Divider(),
        _row(context, l10n.t('earned_base'), Formatters.currency(r.earnedBase)),
        _row(context, l10n.t('paid_leave_pay'), Formatters.currency(r.paidLeavePay)),
        _row(context, l10n.t('unpaid_missing_deduction'), '- ${Formatters.currency(r.unpaidLeaveDeduction)}'),
        _row(context, l10n.t('overtime_pay'), Formatters.currency(r.overtimePay)),
        _row(context, l10n.t('late_deduction'), '- ${Formatters.currency(r.lateDeduction)}'),
        _row(context, l10n.t('early_deduction'), '- ${Formatters.currency(r.earlyLeaveDeduction)}'),
        _row(context, l10n.t('allowances'), Formatters.currency(r.allowances)),
        _row(context, l10n.t('bonus'), Formatters.currency(r.bonus)),
        _row(context, l10n.t('other_deductions'), '- ${Formatters.currency(r.otherDeductions)}'),
      ]),
    );
  }

  Widget _scenariosCard(BuildContext context, SalaryConfig config) {
    final l10n = ref.read(l10nProvider);
    return SectionCard(
      title: l10n.t('saved_scenarios'),
      subtitle: l10n.t('saved_scenarios_sub'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_scenarios.isEmpty) Text(l10n.t('no_saved_scenarios'), style: Theme.of(context).textTheme.bodySmall),
        for (final s in _scenarios)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.name),
            subtitle: Text('${l10n.t('worked_short')} ${s.actualWorkingDays}${l10n.t('days')} • ${l10n.t('paid_short')} ${s.paidLeaveDays} • ${l10n.t('unpaid_short')} ${s.unpaidLeaveDays}'),
            onTap: () { _applyScenario(s); _calculate(config); },
            trailing: PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'rename': _renameScenario(s); break;
                  case 'duplicate': _duplicateScenario(s); break;
                  case 'delete': _deleteScenario(s); break;
                }
              },
              itemBuilder: (context) => [
                PopupMenuItem(value: 'rename', child: Text(l10n.t('rename'))),
                PopupMenuItem(value: 'duplicate', child: Text(l10n.t('duplicate'))),
                PopupMenuItem(value: 'delete', child: Text(l10n.t('delete'))),
              ],
            ),
          ),
        if (_scenarios.length >= 2) ...[
          const Divider(),
          Text(l10n.t('compare_scenarios'), style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: _compareA, decoration: InputDecoration(labelText: l10n.t('scenario_a')), items: _scenarios.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(), onChanged: (v)=>setState(()=>_compareA=v)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: _compareB, decoration: InputDecoration(labelText: l10n.t('scenario_b')), items: _scenarios.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(), onChanged: (v)=>setState(()=>_compareB=v)),
          const SizedBox(height: 8),
          if (_compareA != null && _compareB != null && _compareA != _compareB) _compareResult(context, config),
        ],
      ]),
    );
  }

  Widget _compareResult(BuildContext context, SalaryConfig config) {
    final a = _scenarios.where((s) => s.id == _compareA).firstOrNull;
    final b = _scenarios.where((s) => s.id == _compareB).firstOrNull;
    if (a == null || b == null) return const SizedBox.shrink();
    final calc = ref.read(salaryCalculatorProvider);
    final scheduled = calc.scheduledWorkingDaysInMonth(DateTime.now().year, DateTime.now().month, config);
    SalaryBreakdown sim(SalaryScenario s) => calc.simulate(config: config, scheduledWorkingDays: scheduled, actualWorkingDays: s.actualWorkingDays, paidLeaveDays: s.paidLeaveDays, unpaidLeaveDays: s.unpaidLeaveDays, lateMinutes: s.lateMinutes, earlyLeaveMinutes: s.earlyLeaveMinutes, weekdayOvertimeHours: s.weekdayOvertimeHours, saturdayOvertimeHours: s.saturdayOvertimeHours, sundayOvertimeHours: s.sundayOvertimeHours, holidayOvertimeHours: s.holidayOvertimeHours, allowances: s.allowances, bonus: s.bonus, otherDeductions: s.otherDeductions);
    final ba = sim(a);
    final bb = sim(b);
    final diff = bb.estimatedTotal - ba.estimatedTotal;
    final l10n = ref.read(l10nProvider);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${a.name}: ${Formatters.currency(ba.estimatedTotal)}'),
        const SizedBox(height: 4),
        Text('${b.name}: ${Formatters.currency(bb.estimatedTotal)}'),
        const SizedBox(height: 8),
        Text('${l10n.t('diff_b_minus_a')}: ${diff >= 0 ? '+' : ''}${Formatters.currency(diff)}', style: TextStyle(fontWeight: FontWeight.w700, color: diff >= 0 ? AppColors.success : AppColors.danger)),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))]),
  );
}

