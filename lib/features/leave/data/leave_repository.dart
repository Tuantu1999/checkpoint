import '../../../core/constants/app_constants.dart';
import '../../../core/services/local_store.dart';
import '../../../core/constants/enums.dart';
import '../../../core/l10n/app_strings.dart';
import '../domain/leave_record.dart';

abstract class LeaveRepository {
  Future<List<LeaveRecord>> getMonth(int year, int month);
  Future<void> saveLeave(LeaveRecord record);
  Future<void> deleteLeave(String id);
}

class MockLeaveRepository implements LeaveRepository {
  final LocalStore store;
  MockLeaveRepository(this.store);

  Future<List<LeaveRecord>> _loadAll() async {
    final raw = await store.readJson(AppConstants.keyLeaveRecords);
    if (raw is List) {
      return raw.map((e) => LeaveRecord.fromJson((e as Map).cast<String, dynamic>())).toList();
    }
    // seed a couple of demo leaves
    final now = DateTime.now();
    final l10n = AppStrings.current;
    final seeded = <LeaveRecord>[
      LeaveRecord(id: 'leave_seed_1', date: DateTime(now.year, now.month, 6), type: LeaveType.paidFull, reason: l10n.t('leave_reason_personal')),
      LeaveRecord(id: 'leave_seed_2', date: DateTime(now.year, now.month, 19), type: LeaveType.unpaidFull, reason: l10n.t('leave_reason_family')),
    ];
    await store.writeJson(AppConstants.keyLeaveRecords, seeded.map((e) => e.toJson()).toList());
    return seeded;
  }

  Future<void> _saveAll(List<LeaveRecord> items) async {
    await store.writeJson(AppConstants.keyLeaveRecords, items.map((e) => e.toJson()).toList());
  }

  @override
  Future<List<LeaveRecord>> getMonth(int year, int month) async {
    final all = await _loadAll();
    return all.where((l) => l.date.year == year && l.date.month == month).toList();
  }

  @override
  Future<void> saveLeave(LeaveRecord record) async {
    final all = await _loadAll();
    final idx = all.indexWhere((l) => l.id == record.id || _sameDay(l.date, record.date));
    if (idx >= 0) {
      all[idx] = record;
    } else {
      all.add(record);
    }
    await _saveAll(all);
  }

  @override
  Future<void> deleteLeave(String id) async {
    final all = await _loadAll();
    all.removeWhere((l) => l.id == id);
    await _saveAll(all);
  }

  bool _sameDay(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;
}

