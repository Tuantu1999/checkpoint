import 'dart:convert';

import '../../../core/constants/app_constants.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/l10n/app_strings.dart';
import '../../../core/services/local_store.dart';
import '../domain/app_user.dart';
import 'auth_repository.dart';

class MockAuthRepository implements AuthRepository {
  final LocalStore store;
  MockAuthRepository(this.store);

  AppUser get _demoUser {
    final l10n = AppStrings.current;
    return AppUser(
      id: 'u_demo_1',
      name: 'Alex Nguyen',
      email: AppConstants.demoEmail,
      jobTitle: l10n.t('demo_job_title'),
      department: l10n.t('demo_department'),
    );
  }

  @override
  Future<AppUser?> getCurrentUser() async {
    final raw = await store.readSecure(AppConstants.keySession);
    if (raw == null) return null;
    return AppUser.fromJson((jsonDecode(raw) as Map).cast<String, dynamic>());
  }

  @override
  Future<AppUser> login({required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final normalized = email.trim().toLowerCase();
    if (normalized == AppConstants.demoEmail && password == AppConstants.demoPassword) {
      await _persist(_demoUser);
      return _demoUser;
    }
    // Allow any locally "registered" user for demo convenience.
    final registered = await store.readJson('registered_user');
    if (registered is Map && registered['email'] == normalized && registered['password'] == password) {
      final user = AppUser(
        id: registered['id'] as String,
        name: registered['name'] as String,
        email: registered['email'] as String,
      );
      await _persist(user);
      return user;
    }
    throw ValidationException(AppStrings.current.t('auth_invalid_credentials'));
  }

  @override
  Future<AppUser> register({required String name, required String email, required String password}) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final normalized = email.trim().toLowerCase();
    if (normalized == AppConstants.demoEmail) {
      throw ValidationException(AppStrings.current.t('auth_account_exists'));
    }
    final user = AppUser(id: 'u_${DateTime.now().millisecondsSinceEpoch}', name: name.trim(), email: normalized);
    await store.writeJson('registered_user', {
      'id': user.id,
      'name': user.name,
      'email': user.email,
      'password': password,
    });
    await _persist(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    if (email.trim().isEmpty) {
      throw ValidationException(AppStrings.current.t('email_required'));
    }
    // Mock: no-op success.
  }

  @override
  Future<void> logout() async {
    await store.deleteSecure(AppConstants.keySession);
  }

  @override
  Future<AppUser> updateProfile(AppUser user) async {
    await _persist(user);
    return user;
  }

  Future<void> _persist(AppUser user) async {
    await store.writeSecure(AppConstants.keySession, jsonEncode(user.toJson()));
  }
}
