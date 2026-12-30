import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/enums.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/money_input.dart';
import '../../../core/widgets/common_widgets.dart';
import '../../salary/domain/salary_config.dart';

class SalaryConfigScreen extends ConsumerStatefulWidget {
  const SalaryConfigScreen({super.key});
  @override
  ConsumerState<SalaryConfigScreen> createState() => _SalaryConfigScreenState();
}

class _SalaryConfigScreenState extends ConsumerState<SalaryConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _loaded = false;
  bool _saving = false;
  List<SalaryConfig> _configs = <SalaryConfig>[];
  String? _editingId;

  late final TextEditingController _salary;
  late final TextEditingController _hoursPerDay;
  late final TextEditingController _startTime;
  late final TextEditingController _endTime;
  late final TextEditingController _breakMinutes;
  late final TextEditingController _allowTransport;
  late final TextEditingController _allowMeal;
  late final TextEditingController _allowOther;
  late final TextEditingController _bonus;
  late final TextEditingController _otWeekday;
  late final TextEditingController _otSat;
  late final TextEditingController _otSun;
  late final TextEditingController _otHoliday;
  late final TextEditingController _lateDeduct;
  late final TextEditingController _earlyDeduct;
  late final TextEditingController _note;

  SalaryType _salaryType = SalaryType.gross;
  int _workingDaysPerWeek = 5;
  final Set<int> _weekdays = {1, 2, 3, 4, 5};

  // Effective period selection
  bool _fromAny = false;
  int _fromYear = DateTime.now().year;
  int _fromMonth = DateTime.now().month;
  bool _hasTo = false;
  int _toYear = DateTime.now().year;
  int _toMonth = DateTime.now().month;

  @override
  void initState() {
    super.initState();
    _salary = TextEditingController();
    _hoursPerDay = TextEditingController();
    _startTime = TextEditingController();
    _endTime = TextEditingController();
    _breakMinutes = TextEditingController();
    _allowTransport = TextEditingController();
    _allowMeal = TextEditingController();
    _allowOther = TextEditingController();
    _bonus = TextEditingController();
    _otWeekday = TextEditingController();
    _otSat = TextEditingController();
    _otSun = TextEditingController();
    _otHoliday = TextEditingController();
    _lateDeduct = TextEditingController();
    _earlyDeduct = TextEditingController();
    _note = TextEditingController();
  }

  List<int> get _years => List.generate(11, (i) => DateTime.now().year - 5 + i);

  void _loadInitial(List<SalaryConfig> configs) {
    if (_loaded) return;
    _configs = configs;
    final now = DateTime.now();
    final current = SalaryConfig.resolveFor(configs, now.year, now.month);
    _fillFrom(current);
    _loaded = true;
  }

  void _fillFrom(SalaryConfig c) {
    _editingId = c.id;
    _salary.text =
        ThousandsSeparatorFormatter.format(c.monthlySalary.toStringAsFixed(0));
    _hoursPerDay.text = c.workingHoursPerDay.toString();
    _startTime.text = c.startTime;
    _endTime.text = c.endTime;
    _breakMinutes.text = c.breakMinutes.toString();
    _allowTransport.text = ThousandsSeparatorFormatter.format(
        c.allowanceTransport.toStringAsFixed(0));
    _allowMeal.text =
        ThousandsSeparatorFormatter.format(c.allowanceMeal.toStringAsFixed(0));
    _allowOther.text =
        ThousandsSeparatorFormatter.format(c.allowanceOther.toStringAsFixed(0));
    _bonus.text =
        ThousandsSeparatorFormatter.format(c.bonus.toStringAsFixed(0));
    _otWeekday.text = c.overtimeMultiplierWeekday.toString();
    _otSat.text = c.overtimeMultiplierSaturday.toString();
    _otSun.text = c.overtimeMultiplierSunday.toString();
    _otHoliday.text = c.overtimeMultiplierHoliday.toString();
    _lateDeduct.text = ThousandsSeparatorFormatter.format(
        c.lateDeductionPerMinute.toStringAsFixed(0));
    _earlyDeduct.text = ThousandsSeparatorFormatter.format(
        c.earlyLeaveDeductionPerMinute.toStringAsFixed(0));
    _note.text = c.note ?? '';
    _salaryType = c.salaryType;
    _workingDaysPerWeek = c.workingDaysPerWeek;
    _weekdays
      ..clear()
      ..addAll(c.workingWeekdays);

    _fromAny = c.effectiveFrom == 0;
    if (!_fromAny) {
      _fromYear = c.effectiveFrom ~/ 100;
      _fromMonth = c.effectiveFrom % 100;
    }
    _hasTo = c.effectiveTo != null;
    if (c.effectiveTo != null) {
      _toYear = c.effectiveTo! ~/ 100;
      _toMonth = c.effectiveTo! % 100;
    }
  }

  void _startNewConfig(SalaryConfig base) {
    final now = DateTime.now();
    final lastEnd = _configs.fold<int?>(null, (acc, c) {
      if (c.effectiveTo == null) return acc;
      return acc == null || c.effectiveTo! > acc ? c.effectiveTo! : acc;
    });
    final startKey =
        lastEnd != null && lastEnd >= SalaryConfig.monthKey(now.year, now.month)
            ? lastEnd + 1
            : SalaryConfig.monthKey(now.year, now.month);
    _fillFrom(base.copyWith(
      id: 'cfg_${DateTime.now().microsecondsSinceEpoch}',
      effectiveFrom: startKey,
      effectiveTo: null,
      note: null,
    ));
    _fromYear = startKey ~/ 100;
    _fromMonth = startKey % 100;
    setState(() {});
  }

  @override
  void dispose() {
    for (final c in [
      _salary,
      _hoursPerDay,
      _startTime,
      _endTime,
      _breakMinutes,
      _allowTransport,
      _allowMeal,
      _allowOther,
      _bonus,
      _otWeekday,
      _otSat,
      _otSun,
      _otHoliday,
      _lateDeduct,
      _earlyDeduct,
      _note
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double _d(TextEditingController c, {double fallback = 0}) =>
      double.tryParse(c.text.trim()) ?? fallback;
  double _money(TextEditingController c) =>
      ThousandsSeparatorFormatter.parse(c.text);
  int _i(TextEditingController c, {int fallback = 0}) =>
      int.tryParse(c.text.trim()) ?? fallback;

  String _rangeLabel(AppStrings l10n, SalaryConfig c) {
    final from = c.effectiveFrom == 0
        ? l10n.t('any_time')
        : l10n.monthYear(c.effectiveFrom ~/ 100, c.effectiveFrom % 100);
    final to = c.effectiveTo == null
        ? null
        : l10n.monthYear(c.effectiveTo! ~/ 100, c.effectiveTo! % 100);
    return to == null
        ? l10n.tf('config_range_from', {'month': from})
        : l10n.tf('config_range_between', {'from': from, 'to': to});
  }

  Future<void> _save() async {
    final l10n = ref.read(l10nProvider);
    if (!_formKey.currentState!.validate()) return;
    if (_weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('select_working_weekday'))));
      return;
    }
    final from = _fromAny ? 0 : SalaryConfig.monthKey(_fromYear, _fromMonth);
    final to = _hasTo ? SalaryConfig.monthKey(_toYear, _toMonth) : null;
    if (to != null && to < from) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.t('config_range_invalid'))));
      return;
    }
    setState(() => _saving = true);
    final config = SalaryConfig(
      id: _editingId ?? 'cfg_${DateTime.now().microsecondsSinceEpoch}',
      effectiveFrom: from,
      effectiveTo: to,
      note: _note.text.trim().isEmpty ? null : _note.text.trim(),
      monthlySalary: _money(_salary),
      salaryType: _salaryType,
      workingDaysPerWeek: _workingDaysPerWeek,
      workingWeekdays: _weekdays.toList()..sort(),
      workingHoursPerDay: _i(_hoursPerDay, fallback: 8),
      startTime: _startTime.text.trim(),
      endTime: _endTime.text.trim(),
      breakMinutes: _i(_breakMinutes),
      allowanceTransport: _money(_allowTransport),
      allowanceMeal: _money(_allowMeal),
      allowanceOther: _money(_allowOther),
      bonus: _money(_bonus),
      overtimeMultiplierWeekday: _d(_otWeekday, fallback: 1.5),
      overtimeMultiplierSaturday: _d(_otSat, fallback: 2),
      overtimeMultiplierSunday: _d(_otSun, fallback: 2),
      overtimeMultiplierHoliday: _d(_otHoliday, fallback: 3),
      lateDeductionPerMinute: _money(_lateDeduct),
      earlyLeaveDeductionPerMinute: _money(_earlyDeduct),
    );
    try {
      await ref.read(settingsRepositoryProvider).saveSalaryConfig(config);
      ref.invalidate(salaryConfigsProvider);
      ref.invalidate(salaryConfigProvider);
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(l10n.t('configuration_saved'))));
        Navigator.pop(context);
      }
    } on ValidationException catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _deleteConfig(AppStrings l10n, SalaryConfig c) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.t('delete_config')),
        content: Text(
            l10n.tf('delete_config_body', {'range': _rangeLabel(l10n, c)})),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l10n.t('cancel'))),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l10n.t('delete'))),
        ],
      ),
    );
    if (ok != true) return;
    await ref.read(settingsRepositoryProvider).deleteSalaryConfig(c.id);
    final configs =
        await ref.read(settingsRepositoryProvider).getSalaryConfigs();
    setState(() => _configs = configs);
    ref.invalidate(salaryConfigsProvider);
    ref.invalidate(salaryConfigProvider);
    if (c.id == _editingId) {
      final now = DateTime.now();
      _fillFrom(configs.isEmpty
          ? SalaryConfig.defaultConfig
          : SalaryConfig.resolveFor(configs, now.year, now.month));
      setState(() {});
    }
  }

  Widget _monthDropdown(
      AppStrings l10n, int year, int month, void Function(int, int) onChanged) {
    return Row(children: [
      Expanded(
        child: DropdownButtonFormField<int>(
          value: year,
          decoration: InputDecoration(labelText: l10n.t('year')),
          items: _years
              .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
              .toList(),
          onChanged: (v) => onChanged(v ?? year, month),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: DropdownButtonFormField<int>(
          value: month,
          decoration: InputDecoration(labelText: l10n.t('month')),
          items: List.generate(12, (i) => i + 1)
              .map((m) =>
                  DropdownMenuItem(value: m, child: Text(l10n.monthShort(m))))
              .toList(),
          onChanged: (v) => onChanged(year, v ?? month),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final configsAsync = ref.watch(salaryConfigsProvider);
    final l10n = ref.watch(l10nProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('salary_configuration'))),
      body: configsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (configs) {
          _loadInitial(configs);
          _configs = configs;
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _sectionTitle(context, l10n.t('effective_period')),
                SectionCard(
                  child: Column(children: [
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('any_time')),
                      value: _fromAny,
                      onChanged: (v) => setState(() => _fromAny = v ?? false),
                    ),
                    if (!_fromAny) ...[
                      _monthDropdown(
                          l10n,
                          _fromYear,
                          _fromMonth,
                          (y, m) => setState(() {
                                _fromYear = y;
                                _fromMonth = m;
                              })),
                      const SizedBox(height: 8),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(l10n.t('no_end')),
                      value: !_hasTo,
                      onChanged: (v) => setState(() {
                        _hasTo = !v;
                        if (_hasTo &&
                            SalaryConfig.monthKey(_toYear, _toMonth) <
                                (_fromAny
                                    ? 0
                                    : SalaryConfig.monthKey(
                                        _fromYear, _fromMonth))) {
                          _toYear = _fromYear;
                          _toMonth = _fromMonth;
                        }
                      }),
                    ),
                    if (_hasTo) ...[
                      _monthDropdown(
                          l10n,
                          _toYear,
                          _toMonth,
                          (y, m) => setState(() {
                                _toYear = y;
                                _toMonth = m;
                              })),
                      const SizedBox(height: 8),
                    ],
                    TextFormField(
                      controller: _note,
                      maxLines: 3,
                      decoration:
                          InputDecoration(labelText: l10n.t('config_note')),
                    ),
                  ]),
                ),
                const SizedBox(height: 20),
                _sectionTitle(context, l10n.t('base_salary')),
                _moneyField(_salary, l10n.t('monthly_salary_vnd'),
                    validator: (v) => _money(_salary) <= 0
                        ? l10n.t('enter_valid_salary')
                        : null),
                const SizedBox(height: 12),
                DropdownButtonFormField<SalaryType>(
                    value: _salaryType,
                    decoration:
                        InputDecoration(labelText: l10n.t('salary_type')),
                    items: SalaryType.values
                        .map((e) => DropdownMenuItem(
                            value: e, child: Text(e.name.toUpperCase())))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _salaryType = v ?? _salaryType)),
                const SizedBox(height: 20),
                _sectionTitle(context, l10n.t('work_schedule')),
                DropdownButtonFormField<int>(
                    value: _workingDaysPerWeek,
                    decoration: InputDecoration(
                        labelText: l10n.t('working_days_per_week')),
                    items: [5, 6, 7]
                        .map((e) => DropdownMenuItem(
                            value: e, child: Text('$e ${l10n.t('days')}')))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _workingDaysPerWeek = v ?? 5)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in [1, 2, 3, 4, 5, 6, 7])
                    FilterChip(
                      label: Text(l10n.weekdayShort(d)),
                      selected: _weekdays.contains(d),
                      onSelected: (s) => setState(() {
                        if (s)
                          _weekdays.add(d);
                        else
                          _weekdays.remove(d);
                      }),
                    ),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _hoursPerDay,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                        labelText: l10n.t('working_hours_per_day')),
                    validator: (v) =>
                        _i(_hoursPerDay) <= 0 ? l10n.t('required') : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: _startTime,
                          decoration:
                              InputDecoration(labelText: l10n.t('start_time')),
                          validator: _timeValidator)),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                          controller: _endTime,
                          decoration:
                              InputDecoration(labelText: l10n.t('end_time')),
                          validator: _timeValidator)),
                ]),
                const SizedBox(height: 12),
                TextFormField(
                    controller: _breakMinutes,
                    keyboardType: TextInputType.number,
                    decoration:
                        InputDecoration(labelText: l10n.t('break_duration'))),
                const SizedBox(height: 20),
                _sectionTitle(context, l10n.t('allowances_bonus')),
                _moneyField(_allowTransport, l10n.t('transport_allowance')),
                const SizedBox(height: 12),
                _moneyField(_allowMeal, l10n.t('meal_allowance')),
                const SizedBox(height: 12),
                _moneyField(_allowOther, l10n.t('other_allowance')),
                const SizedBox(height: 12),
                _moneyField(_bonus, l10n.t('bonus_vnd')),
                const SizedBox(height: 20),
                _sectionTitle(context, l10n.t('overtime_multipliers')),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: _otWeekday,
                          keyboardType: TextInputType.number,
                          decoration:
                              InputDecoration(labelText: l10n.t('weekday')))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                          controller: _otSat,
                          keyboardType: TextInputType.number,
                          decoration:
                              InputDecoration(labelText: l10n.t('saturday')))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                      child: TextFormField(
                          controller: _otSun,
                          keyboardType: TextInputType.number,
                          decoration:
                              InputDecoration(labelText: l10n.t('sunday')))),
                  const SizedBox(width: 12),
                  Expanded(
                      child: TextFormField(
                          controller: _otHoliday,
                          keyboardType: TextInputType.number,
                          decoration:
                              InputDecoration(labelText: l10n.t('holiday')))),
                ]),
                const SizedBox(height: 20),
                _sectionTitle(context, l10n.t('late_early_deductions_config')),
                _moneyField(_lateDeduct, l10n.t('late_deduction_per_min')),
                const SizedBox(height: 12),
                _moneyField(_earlyDeduct, l10n.t('early_deduction_per_min')),
                const SizedBox(height: 24),
                FilledButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(l10n.t('save_configuration'))),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      );

  Widget _moneyField(TextEditingController controller, String label,
          {String? Function(String?)? validator}) =>
      TextFormField(
        controller: controller,
        keyboardType: TextInputType.number,
        inputFormatters: const [ThousandsSeparatorFormatter()],
        decoration: InputDecoration(labelText: label),
        validator: validator,
      );

  String? _timeValidator(String? v) {
    final l10n = ref.read(l10nProvider);
    if (v == null || !RegExp(r'^\d{1,2}:\d{2}$').hasMatch(v.trim()))
      return l10n.t('use_hhmm');
    final parts = v.split(':');
    final h = int.tryParse(parts[0]) ?? -1;
    final m = int.tryParse(parts[1]) ?? -1;
    if (h < 0 || h > 23 || m < 0 || m > 59) return l10n.t('invalid_time_short');
    return null;
  }
}
