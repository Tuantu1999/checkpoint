import '../../../core/constants/app_constants.dart';
import '../../../core/services/local_store.dart';
import '../domain/salary_scenario.dart';

abstract class SalaryScenarioRepository {
  Future<List<SalaryScenario>> getAll();
  Future<void> save(SalaryScenario scenario);
  Future<void> delete(String id);
}

class MockSalaryScenarioRepository implements SalaryScenarioRepository {
  final LocalStore store;
  MockSalaryScenarioRepository(this.store);

  @override
  Future<List<SalaryScenario>> getAll() async {
    final raw = await store.readJson(AppConstants.keyScenarios);
    if (raw is List) {
      return raw.map((e) => SalaryScenario.fromJson((e as Map).cast<String, dynamic>())).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    }
    return const [];
  }

  @override
  Future<void> save(SalaryScenario scenario) async {
    final all = await getAll();
    final idx = all.indexWhere((s) => s.id == scenario.id);
    if (idx >= 0) {
      all[idx] = scenario;
    } else {
      all.add(scenario);
    }
    await store.writeJson(AppConstants.keyScenarios, all.map((e) => e.toJson()).toList());
  }

  @override
  Future<void> delete(String id) async {
    final all = await getAll();
    all.removeWhere((s) => s.id == id);
    await store.writeJson(AppConstants.keyScenarios, all.map((e) => e.toJson()).toList());
  }
}
