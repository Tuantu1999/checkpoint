import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:checkpoint_app/app/providers.dart';
import 'package:checkpoint_app/core/l10n/app_strings.dart';
import 'package:checkpoint_app/core/services/local_store.dart';
import 'package:checkpoint_app/features/salary/domain/salary_config.dart';
import 'package:checkpoint_app/features/salary/presentation/salary_config_screen.dart';
import 'package:checkpoint_app/features/settings/data/settings_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('add configuration and select saved config work without late-init errors', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = MockSettingsRepository(LocalStore(const FlutterSecureStorage()));
    await settings.saveSalaryConfig(SalaryConfig.defaultConfig.copyWith(
      id: 'cfg_2026',
      effectiveFrom: SalaryConfig.monthKey(2026, 1),
      effectiveTo: SalaryConfig.monthKey(2026, 3),
    ));

    tester.view.physicalSize = const Size(1200, 2200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        l10nProvider.overrideWithValue(const AppStrings(Locale('en'))),
      ],
      child: const MaterialApp(home: SalaryConfigScreen()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Add configuration'), findsOneWidget);
    await tester.tap(find.text('Add configuration'));
    await tester.pumpAndSettle();

    // Selecting an existing config previously hit the same late-final reassignment.
    await tester.tap(find.textContaining('From Jan 2026'));
    await tester.pumpAndSettle();

    // Toggle the end-month switch on/off as well.
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
  });

  testWidgets('salary input shows dot thousand separators and saves the exact amount', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final settings = MockSettingsRepository(LocalStore(const FlutterSecureStorage()));
    await settings.saveSalaryConfig(SalaryConfig.defaultConfig);

    tester.view.physicalSize = const Size(1200, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(ProviderScope(
      overrides: [
        settingsRepositoryProvider.overrideWithValue(settings),
        l10nProvider.overrideWithValue(const AppStrings(Locale('en'))),
      ],
      child: const MaterialApp(home: SalaryConfigScreen()),
    ));
    await tester.pumpAndSettle();

    final salaryDecorator = find.byWidgetPredicate((w) => w is InputDecorator && w.decoration.labelText == 'Monthly salary (VND)');
    final salaryField = find.descendant(of: salaryDecorator, matching: find.byType(EditableText));
    expect(salaryField, findsOneWidget);
    await tester.ensureVisible(salaryField);
    await tester.pumpAndSettle();
    await tester.tap(salaryField);
    await tester.enterText(salaryField, '25500000');
    await tester.pumpAndSettle();
    expect(find.text('25.500.000'), findsOneWidget);

    final saveButton = find.text('Save configuration');
    await tester.ensureVisible(saveButton);
    await tester.pumpAndSettle();
    await tester.tap(saveButton);
    await tester.pumpAndSettle();

    final saved = await settings.getSalaryConfigFor(
      year: DateTime.now().year,
      month: DateTime.now().month,
    );
    expect(saved.monthlySalary, 25500000);
  });
}
