import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/utils/formatters.dart';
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
      _allowances.text = b.allowances.toStringAsFixed(0);
      _bonus.text = b.bonus.toStringAsFixed(0);
      _otherDeductions.text = b.otherDeductions.toStringAsFixed(0);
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
      allowances: _d(_allowances),
      bonus: _d(_bonus),
      otherDeductions: _d(_otherDeductions),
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
      allowances: _d(_allowances),
      bonus: _d(_bonus),
      otherDeductions: _d(_otherDeductions),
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
    _allowances.text = s.allowances.toStringAsFixed(0);
    _bonus.text = s.bonus.toStringAsFixed(0);
    _otherDeductions.text = s.otherDeductions.toStringAsFixed(0);
    setState(() {});
  }

  Future<void> _saveScenario() async {
    final nameCtrl = TextEditingController(text: 'Scenario ${_scenarios.length + 1}');
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Save scenario'),
      content: TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Scenario name')),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Save'))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).save(_currentAsScenario(nameCtrl.text.trim().isEmpty ? 'Scenario' : nameCtrl.text.trim()));
    await _loadScenarios();
  }

  Future<void> _renameScenario(SalaryScenario s) async {
    final ctrl = TextEditingController(text: s.name);
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Rename scenario'),
      content: TextField(controller: ctrl, decoration: const InputDecoration(labelText: 'Name')),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Rename'))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).save(s.copyWith(name: ctrl.text.trim()));
    await _loadScenarios();
  }

  Future<void> _deleteScenario(SalaryScenario s) async {
    final ok = await showDialog<bool>(context: context, builder: (context) => AlertDialog(
      title: const Text('Delete scenario?'),
      content: Text('Delete "${s.name}"?'),
      actions: [TextButton(onPressed: ()=>Navigator.pop(context,false), child: const Text('Cancel')), FilledButton(onPressed: ()=>Navigator.pop(context,true), child: const Text('Delete'))],
    ));
    if (ok != true) return;
    await ref.read(salaryScenarioRepositoryProvider).delete(s.id);
    await _loadScenarios();
  }

  Future<void> _duplicateScenario(SalaryScenario s) async {
    final copy = s.copyWith(id: 'sc_${DateTime.now().microsecondsSinceEpoch}', name: '${s.name} (copy)', createdAt: DateTime.now());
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
    final configAsync = ref.watch(salaryConfigProvider);
    if (!_loadedScenarios) _loadScenarios();

    return Scaffold(
      appBar: AppBar(title: const Text('Salary simulator'), actions: [
        IconButton(onPressed: _reset, icon: const Icon(Icons.restart_alt), tooltip: 'Reset'),
      ]),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (config) => ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            SectionCard(
              title: 'What-if simulation',
              subtitle: 'This simulation does not modify actual attendance or salary records.',
              child: Column(children: [
                Wrap(spacing: 8, runSpacing: 8, children: [
                  OutlinedButton.icon(onPressed: () => _prefillFromActual(config), icon: const Icon(Icons.download_outlined), label: const Text('Load actual baseline')),
                ]),
              ]),
            ),
            const SizedBox(height: AppSpacing.lg),
            SectionCard(title: 'Inputs', child: Column(children: [
              _field(_workingDays, 'Working days (actual)'),
              _field(_paidLeave, 'Paid leave days'),
              _field(_unpaidLeave, 'Unpaid leave days'),
              _field(_lateMinutes, 'Late minutes'),
              _field(_earlyMinutes, 'Early departure minutes'),
              _field(_otWeekday, 'Weekday overtime (hours)'),
              _field(_otSat, 'Saturday overtime (hours)'),
              _field(_otSun, 'Sunday overtime (hours)'),
              _field(_otHoliday, 'Holiday overtime (hours)'),
              _field(_allowances, 'Allowances (VND)'),
              _field(_bonus, 'Bonuses (VND)'),
              _field(_otherDeductions, 'Other deductions (VND)'),
            ])),
            const SizedBox(height: AppSpacing.md),
            Row(children: [
              Expanded(child: FilledButton.icon(onPressed: () => _calculate(config), icon: const Icon(Icons.calculate_outlined), label: const Text('Calculate'))),
              const SizedBox(width: 12),
              Expanded(child: OutlinedButton.icon(onPressed: _saveScenario, icon: const Icon(Icons.save_outlined), label: const Text('Save scenario'))),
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

  Widget _field(TextEditingController c, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(controller: c, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: InputDecoration(labelText: label)),
  );

  Widget _resultCard(BuildContext context, SalaryConfig config, SalaryBreakdown r) {
    final baseline = _baseline;
    final diff = baseline == null ? null : r.estimatedTotal - baseline.estimatedTotal;
    final pct = (baseline == null || baseline.estimatedTotal == 0) ? null : (diff! / baseline.estimatedTotal) * 100;
    return SectionCard(
      title: 'Result',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(Formatters.currency(r.estimatedTotal), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: AppColors.success)),
        const SizedBox(height: 8),
        if (diff != null) ...[
          Text('Difference vs baseline: ${diff >= 0 ? '+' : ''}${Formatters.currency(diff)} (${pct!.toStringAsFixed(1)}%)',
              style: TextStyle(color: diff >= 0 ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
        ],
        const Divider(),
        _row(context, 'Earned base', Formatters.currency(r.earnedBase)),
        _row(context, 'Paid leave pay', Formatters.currency(r.paidLeavePay)),
        _row(context, 'Unpaid/missing deduction', '- ${Formatters.currency(r.unpaidLeaveDeduction)}'),
        _row(context, 'Overtime pay', Formatters.currency(r.overtimePay)),
        _row(context, 'Late deduction', '- ${Formatters.currency(r.lateDeduction)}'),
        _row(context, 'Early deduction', '- ${Formatters.currency(r.earlyLeaveDeduction)}'),
        _row(context, 'Allowances', Formatters.currency(r.allowances)),
        _row(context, 'Bonus', Formatters.currency(r.bonus)),
        _row(context, 'Other deductions', '- ${Formatters.currency(r.otherDeductions)}'),
      ]),
    );
  }

  Widget _scenariosCard(BuildContext context, SalaryConfig config) {
    return SectionCard(
      title: 'Saved scenarios',
      subtitle: 'Save, rename, duplicate, delete, or compare scenarios.',
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (_scenarios.isEmpty) Text('No saved scenarios yet.', style: Theme.of(context).textTheme.bodySmall),
        for (final s in _scenarios)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(s.name),
            subtitle: Text('Worked ${s.actualWorkingDays}d • Paid ${s.paidLeaveDays} • Unpaid ${s.unpaidLeaveDays}'),
            onTap: () { _applyScenario(s); _calculate(config); },
            trailing: PopupMenuButton<String>(
              onSelected: (v) {
                switch (v) {
                  case 'rename': _renameScenario(s); break;
                  case 'duplicate': _duplicateScenario(s); break;
                  case 'delete': _deleteScenario(s); break;
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(value: 'rename', child: Text('Rename')),
                PopupMenuItem(value: 'duplicate', child: Text('Duplicate')),
                PopupMenuItem(value: 'delete', child: Text('Delete')),
              ],
            ),
          ),
        if (_scenarios.length >= 2) ...[
          const Divider(),
          Text('Compare scenarios', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: _compareA, decoration: const InputDecoration(labelText: 'Scenario A'), items: _scenarios.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(), onChanged: (v)=>setState(()=>_compareA=v)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(value: _compareB, decoration: const InputDecoration(labelText: 'Scenario B'), items: _scenarios.map((s) => DropdownMenuItem(value: s.id, child: Text(s.name))).toList(), onChanged: (v)=>setState(()=>_compareB=v)),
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
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Theme.of(context).colorScheme.surfaceContainerHighest, borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('${a.name}: ${Formatters.currency(ba.estimatedTotal)}'),
        const SizedBox(height: 4),
        Text('${b.name}: ${Formatters.currency(bb.estimatedTotal)}'),
        const SizedBox(height: 8),
        Text('Difference (B - A): ${diff >= 0 ? '+' : ''}${Formatters.currency(diff)}', style: TextStyle(fontWeight: FontWeight.w700, color: diff >= 0 ? AppColors.success : AppColors.danger)),
      ]),
    );
  }

  Widget _row(BuildContext context, String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Row(children: [Expanded(child: Text(label)), Text(value, style: const TextStyle(fontWeight: FontWeight.w600))]),
  );
}

