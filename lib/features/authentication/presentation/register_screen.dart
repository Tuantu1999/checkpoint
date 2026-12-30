import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _loading = false;
  bool _obscure = true;

  @override
  void dispose() { _name.dispose(); _email.dispose(); _password.dispose(); _confirm.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authStateProvider.notifier).register(name: _name.text, email: _email.text, password: _password.text);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.t('create_account'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(l10n.t('start_tracking_time'), style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: AppSpacing.xs),
                Text(l10n.t('create_demo_account_desc'), style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant)),
                const SizedBox(height: AppSpacing.xl),
                TextFormField(controller: _name, decoration: InputDecoration(labelText: l10n.t('full_name'), prefixIcon: const Icon(Icons.person_outline)), validator: (v) => (v==null||v.trim().isEmpty)?l10n.t('name_required'):null),
                const SizedBox(height: AppSpacing.md),
                TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: InputDecoration(labelText: l10n.t('email'), prefixIcon: const Icon(Icons.mail_outline)), validator: (v) => (v==null||!v.contains('@'))?l10n.t('valid_email'):null),
                const SizedBox(height: AppSpacing.md),
                TextFormField(controller: _password, obscureText: _obscure, decoration: InputDecoration(labelText: l10n.t('password'), prefixIcon: const Icon(Icons.lock_outline), suffixIcon: IconButton(icon: Icon(_obscure?Icons.visibility_outlined:Icons.visibility_off_outlined), onPressed: ()=>setState(()=>_obscure=!_obscure))), validator: (v) => (v==null||v.length<6)?l10n.t('password_min_6'):null),
                const SizedBox(height: AppSpacing.md),
                TextFormField(controller: _confirm, obscureText: _obscure, decoration: InputDecoration(labelText: l10n.t('confirm_password'), prefixIcon: const Icon(Icons.lock_outline)), validator: (v) => v!=_password.text ? l10n.t('passwords_not_match') : null),
                const SizedBox(height: AppSpacing.xl),
                FilledButton(onPressed: _loading?null:_submit, child: _loading? const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)) : Text(l10n.t('create_account'))),
                const SizedBox(height: AppSpacing.md),
                TextButton(onPressed: ()=> context.go('/login'), child: Text(l10n.t('already_have_account'))),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
