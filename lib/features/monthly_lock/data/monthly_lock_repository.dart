import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/local_store.dart';
import '../domain/monthly_lock_record.dart';

abstract class MonthlyLockRepository {
  Future<MonthlyLockRecord> get(int year, int month);
  Future<MonthlyLockRecord> lock({
    required int year,
    required int month,
    required String actor,
    required Map<String, dynamic> snapshot,
  });
  Future<MonthlyLockRecord> unlock({
    required int year,
    required int month,
    required String actor,
    required String reason,
  });
}

class MockMonthlyLockRepository implements MonthlyLockRepository {
  final LocalStore store;
  MockMonthlyLockRepository(this.store);

  String _key(int y, int m) => '$y-${m.toString().padLeft(2, '0')}';

  Future<Map<String, dynamic>> _loadAll() async {
    final raw = await store.readJson(AppConstants.keyMonthlyLocks);
    if (raw is Map) return raw.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  Future<void> _saveAll(Map<String, dynamic> all) => store.writeJson(AppConstants.keyMonthlyLocks, all);

  @override
  Future<MonthlyLockRecord> get(int year, int month) async {
    final all = await _loadAll();
    final raw = all[_key(year, month)];
    if (raw is Map) return MonthlyLockRecord.fromJson(raw.cast<String, dynamic>());
    return MonthlyLockRecord.open(year, month);
  }

  @override
  Future<MonthlyLockRecord> lock({required int year, required int month, required String actor, required Map<String, dynamic> snapshot}) async {
    final all = await _loadAll();
    final current = await get(year, month);
    final next = current.copyWith(
      isLocked: true,
      lockedAt: DateTime.now(),
      lockedBy: actor,
      snapshot: snapshot,
      audit: [
        ...current.audit,
        MonthlyLockAuditEntry(action: 'LOCK', at: DateTime.now(), actor: actor, reason: AppStrings.current.t('lock_reason_confirmed')),
      ],
    );
    all[_key(year, month)] = next.toJson();
    await _saveAll(all);
    return next;
  }

  @override
  Future<MonthlyLockRecord> unlock({required int year, required int month, required String actor, required String reason}) async {
    final all = await _loadAll();
    final current = await get(year, month);
    final next = current.copyWith(
      isLocked: false,
      audit: [
        ...current.audit,
        MonthlyLockAuditEntry(action: 'UNLOCK', at: DateTime.now(), actor: actor, reason: reason),
      ],
    );
    all[_key(year, month)] = next.toJson();
    await _saveAll(all);
    return next;
  }
}
