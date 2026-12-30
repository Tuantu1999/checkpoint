import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:checkpoint_app/core/errors/app_exception.dart';
import 'package:checkpoint_app/core/services/local_store.dart';
import 'package:checkpoint_app/features/notes/data/monthly_note_repository.dart';
import 'package:checkpoint_app/features/salary/domain/salary_config.dart';
import 'package:checkpoint_app/features/settings/data/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Salary config effective period', () {
    test('resolves config by month and rejects overlaps / invalid ranges', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = MockSettingsRepository(LocalStore(const FlutterSecureStorage()));

      final base = SalaryConfig.defaultConfig;
      final q1 = base.copyWith(
        id: 'cfg_q1',
        effectiveFrom: SalaryConfig.monthKey(2026, 1),
        effectiveTo: SalaryConfig.monthKey(2026, 3),
        monthlySalary: 25000000,
        note: 'Tăng lương Q1',
      );
      final fromMay = base.copyWith(
        id: 'cfg_may',
        effectiveFrom: SalaryConfig.monthKey(2026, 5),
        effectiveTo: null,
        monthlySalary: 30000000,
      );

      await repo.saveSalaryConfig(base);
      await repo.saveSalaryConfig(q1);
      await repo.saveSalaryConfig(fromMay);

      expect((await repo.getSalaryConfigFor(year: 2025, month: 12)).monthlySalary, 20000000);
      expect((await repo.getSalaryConfigFor(year: 2026, month: 2)).monthlySalary, 25000000);
      expect((await repo.getSalaryConfigFor(year: 2026, month: 2)).note, 'Tăng lương Q1');
      expect((await repo.getSalaryConfigFor(year: 2026, month: 4)).monthlySalary, 20000000);
      expect((await repo.getSalaryConfigFor(year: 2026, month: 6)).monthlySalary, 30000000);

      final configs = await repo.getSalaryConfigs();
      expect(configs.length, 3);

      await expectLater(
        repo.saveSalaryConfig(q1.copyWith(id: 'cfg_overlap', effectiveFrom: SalaryConfig.monthKey(2026, 3), effectiveTo: SalaryConfig.monthKey(2026, 6))),
        throwsA(isA<ValidationException>()),
      );
      await expectLater(
        repo.saveSalaryConfig(q1.copyWith(id: 'cfg_invalid', effectiveFrom: SalaryConfig.monthKey(2026, 8), effectiveTo: SalaryConfig.monthKey(2026, 7))),
        throwsA(isA<ValidationException>()),
      );

      // Editing the same config with its own range remains allowed.
      await repo.saveSalaryConfig(q1.copyWith(monthlySalary: 26000000));
      expect((await repo.getSalaryConfigFor(year: 2026, month: 2)).monthlySalary, 26000000);
    });
  });

  group('Monthly free-text note', () {
    test('saves, loads per month and clears when emptied', () async {
      SharedPreferences.setMockInitialValues({});
      final repo = MockMonthlyNoteRepository(LocalStore(const FlutterSecureStorage()));

      expect(await repo.get(2026, 2), '');
      await repo.save(2026, 2, 'Budget review\nLine 2');
      expect(await repo.get(2026, 2), 'Budget review\nLine 2');
      expect(await repo.get(2026, 3), '');
      await repo.save(2026, 2, '   ');
      expect(await repo.get(2026, 2), '');
    });
  });
}
