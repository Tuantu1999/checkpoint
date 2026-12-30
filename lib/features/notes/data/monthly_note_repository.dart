import '../../../core/constants/app_constants.dart';
import '../../../core/services/local_store.dart';

abstract class MonthlyNoteRepository {
  Future<String> get(int year, int month);
  Future<void> save(int year, int month, String text);
}

/// Stores free-text notes per calendar month, keyed by `yyyy-MM`.
class MockMonthlyNoteRepository implements MonthlyNoteRepository {
  final LocalStore store;
  MockMonthlyNoteRepository(this.store);

  static const _storageKey = AppConstants.keyMonthlyNotes;

  String _key(int year, int month) => '${year}-${month.toString().padLeft(2, '0')}';

  Future<Map<String, dynamic>> _loadAll() async {
    final raw = await store.readJson(_storageKey);
    if (raw is Map) return raw.cast<String, dynamic>();
    return <String, dynamic>{};
  }

  @override
  Future<String> get(int year, int month) async {
    final all = await _loadAll();
    return all[_key(year, month)] as String? ?? '';
  }

  @override
  Future<void> save(int year, int month, String text) async {
    final all = await _loadAll();
    final trimmed = text.trimRight();
    final key = _key(year, month);
    if (trimmed.isEmpty) {
      all.remove(key);
    } else {
      all[key] = trimmed;
    }
    await store.writeJson(_storageKey, all);
  }
}
