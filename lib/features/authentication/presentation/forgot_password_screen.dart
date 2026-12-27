import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _loading = false;
  bool _sent = false;

  @override
  void dispose() { _email.dispose(); super.dispose(); }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(authRepositoryProvider).sendPasswordReset(_email.text.trim());
      setState(() => _sent = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Reset password')),
      body: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: _sent
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppSpacing.xl),
                  Icon(Icons.mark_email_read_outlined, size: 48, color: theme.colorScheme.primary),
                  const SizedBox(height: AppSpacing.lg),
                  Text('Check your email', style: theme.textTheme.titleLarge),
                  const SizedBox(height: AppSpacing.sm),
                  Text('If an account exists for ${_email.text}, a reset link was sent (demo: no email is actually sent).', style: theme.textTheme.bodyMedium),
                  const SizedBox(height: AppSpacing.xl),
                  FilledButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Back to sign in')),
                ],
              )
            : Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Forgot your password?', style: theme.textTheme.titleLarge),
                    const SizedBox(height: AppSpacing.sm),
                    Text('Enter your email and we\'ll send a reset link.', style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: AppSpacing.xl),
                    TextFormField(controller: _email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.mail_outline)), validator: (v)=> (v==null||!v.contains('@'))?'Enter a valid email':null),
                    const SizedBox(height: AppSpacing.xl),
                    FilledButton(onPressed: _loading?null:_submit, child: _loading? const SizedBox(height:20,width:20,child:CircularProgressIndicator(strokeWidth:2)) : const Text('Send reset link')),
                  ],
                ),
              ),
      ),
    );
  }
}
