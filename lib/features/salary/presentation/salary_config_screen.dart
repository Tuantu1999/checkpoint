import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';
import '../../../core/constants/enums.dart';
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

  SalaryType _salaryType = SalaryType.gross;
  int _workingDaysPerWeek = 5;
  final Set<int> _weekdays = {1,2,3,4,5};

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
  }

  void _load(SalaryConfig c) {
    if (_loaded) return;
    _salary.text = c.monthlySalary.toStringAsFixed(0);
    _hoursPerDay.text = c.workingHoursPerDay.toString();
    _startTime.text = c.startTime;
    _endTime.text = c.endTime;
    _breakMinutes.text = c.breakMinutes.toString();
    _allowTransport.text = c.allowanceTransport.toStringAsFixed(0);
    _allowMeal.text = c.allowanceMeal.toStringAsFixed(0);
    _allowOther.text = c.allowanceOther.toStringAsFixed(0);
    _bonus.text = c.bonus.toStringAsFixed(0);
    _otWeekday.text = c.overtimeMultiplierWeekday.toString();
    _otSat.text = c.overtimeMultiplierSaturday.toString();
    _otSun.text = c.overtimeMultiplierSunday.toString();
    _otHoliday.text = c.overtimeMultiplierHoliday.toString();
    _lateDeduct.text = c.lateDeductionPerMinute.toStringAsFixed(0);
    _earlyDeduct.text = c.earlyLeaveDeductionPerMinute.toStringAsFixed(0);
    _salaryType = c.salaryType;
    _workingDaysPerWeek = c.workingDaysPerWeek;
    _weekdays..clear()..addAll(c.workingWeekdays);
    _loaded = true;
  }

  @override
  void dispose() {
    for (final c in [_salary,_hoursPerDay,_startTime,_endTime,_breakMinutes,_allowTransport,_allowMeal,_allowOther,_bonus,_otWeekday,_otSat,_otSun,_otHoliday,_lateDeduct,_earlyDeduct]) { c.dispose(); }
    super.dispose();
  }

  double _d(TextEditingController c, {double fallback = 0}) => double.tryParse(c.text.trim()) ?? fallback;
  int _i(TextEditingController c, {int fallback = 0}) => int.tryParse(c.text.trim()) ?? fallback;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    if (_weekdays.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Select at least one working weekday.')));
      return;
    }
    setState(() => _saving = true);
    final config = SalaryConfig(
      monthlySalary: _d(_salary),
      salaryType: _salaryType,
      workingDaysPerWeek: _workingDaysPerWeek,
      workingWeekdays: _weekdays.toList()..sort(),
      workingHoursPerDay: _i(_hoursPerDay, fallback: 8),
      startTime: _startTime.text.trim(),
      endTime: _endTime.text.trim(),
      breakMinutes: _i(_breakMinutes),
      allowanceTransport: _d(_allowTransport),
      allowanceMeal: _d(_allowMeal),
      allowanceOther: _d(_allowOther),
      bonus: _d(_bonus),
      overtimeMultiplierWeekday: _d(_otWeekday, fallback: 1.5),
      overtimeMultiplierSaturday: _d(_otSat, fallback: 2),
      overtimeMultiplierSunday: _d(_otSun, fallback: 2),
      overtimeMultiplierHoliday: _d(_otHoliday, fallback: 3),
      lateDeductionPerMinute: _d(_lateDeduct),
      earlyLeaveDeductionPerMinute: _d(_earlyDeduct),
    );
    await ref.read(settingsRepositoryProvider).saveSalaryConfig(config);
    ref.invalidate(salaryConfigProvider);
    if (mounted) {
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Salary configuration saved.')));
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final configAsync = ref.watch(salaryConfigProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Salary configuration')),
      body: configAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (config) {
          _load(config);
          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.all(AppSpacing.lg),
              children: [
                _sectionTitle(context, 'Base salary'),
                TextFormField(controller: _salary, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Monthly salary (VND)'), validator: (v) => (_d(_salary) <= 0) ? 'Enter a valid salary' : null),
                const SizedBox(height: 12),
                DropdownButtonFormField<SalaryType>(value: _salaryType, decoration: const InputDecoration(labelText: 'Salary type'), items: SalaryType.values.map((e) => DropdownMenuItem(value: e, child: Text(e.name.toUpperCase()))).toList(), onChanged: (v) => setState(() => _salaryType = v ?? _salaryType)),
                const SizedBox(height: 20),
                _sectionTitle(context, 'Work schedule'),
                DropdownButtonFormField<int>(value: _workingDaysPerWeek, decoration: const InputDecoration(labelText: 'Working days per week'), items: [5,6,7].map((e) => DropdownMenuItem(value: e, child: Text('$e days'))).toList(), onChanged: (v) => setState(() => _workingDaysPerWeek = v ?? 5)),
                const SizedBox(height: 12),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final d in [1,2,3,4,5,6,7])
                    FilterChip(
                      label: Text(const ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d-1]),
                      selected: _weekdays.contains(d),
                      onSelected: (s) => setState(() { if (s) _weekdays.add(d); else _weekdays.remove(d); }),
                    ),
                ]),
                const SizedBox(height: 12),
                TextFormField(controller: _hoursPerDay, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Working hours per day'), validator: (v) => _i(_hoursPerDay) <= 0 ? 'Required' : null),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: _startTime, decoration: const InputDecoration(labelText: 'Start time (HH:mm)'), validator: _timeValidator)),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _endTime, decoration: const InputDecoration(labelText: 'End time (HH:mm)'), validator: _timeValidator)),
                ]),
                const SizedBox(height: 12),
                TextFormField(controller: _breakMinutes, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Break duration (minutes)')),
                const SizedBox(height: 20),
                _sectionTitle(context, 'Allowances & bonus'),
                TextFormField(controller: _allowTransport, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Transport allowance (VND)')),
                const SizedBox(height: 12),
                TextFormField(controller: _allowMeal, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Meal allowance (VND)')),
                const SizedBox(height: 12),
                TextFormField(controller: _allowOther, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Other allowance (VND)')),
                const SizedBox(height: 12),
                TextFormField(controller: _bonus, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Bonus (VND)')),
                const SizedBox(height: 20),
                _sectionTitle(context, 'Overtime multipliers'),
                Row(children: [
                  Expanded(child: TextFormField(controller: _otWeekday, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Weekday'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _otSat, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Saturday'))),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: TextFormField(controller: _otSun, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Sunday'))),
                  const SizedBox(width: 12),
                  Expanded(child: TextFormField(controller: _otHoliday, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Holiday'))),
                ]),
                const SizedBox(height: 20),
                _sectionTitle(context, 'Late / early deductions'),
                TextFormField(controller: _lateDeduct, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Late deduction per minute (VND)')),
                const SizedBox(height: 12),
                TextFormField(controller: _earlyDeduct, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Early leave deduction per minute (VND)')),
                const SizedBox(height: 24),
                FilledButton(onPressed: _saving ? null : _save, child: _saving ? const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Save configuration')),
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

  String? _timeValidator(String? v) {
    if (v == null || !RegExp(r'^\d{1,2}:\d{2}$').hasMatch(v.trim())) return 'Use HH:mm';
    final parts = v.split(':');
    final h = int.tryParse(parts[0]) ?? -1;
    final m = int.tryParse(parts[1]) ?? -1;
    if (h < 0 || h > 23 || m < 0 || m > 59) return 'Invalid time';
    return null;
  }
}
