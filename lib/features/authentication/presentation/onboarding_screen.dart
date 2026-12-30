import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/providers.dart';
import '../../../app/theme/app_tokens.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = ref.watch(l10nProvider);
    final pages = [
      (Icons.access_time_filled_rounded, l10n.t('onboarding_title_1'), l10n.t('onboarding_desc_1')),
      (Icons.location_on_rounded, l10n.t('onboarding_title_2'), l10n.t('onboarding_desc_2')),
      (Icons.payments_rounded, l10n.t('onboarding_title_3'), l10n.t('onboarding_desc_3')),
    ];
    return Scaffold(
      appBar: AppBar(
        actions: [TextButton(onPressed: () => context.go('/login'), child: Text(l10n.t('skip')))],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final p = pages[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 120, height: 120,
                          decoration: BoxDecoration(color: theme.colorScheme.primary.withOpacity(0.08), shape: BoxShape.circle),
                          child: Icon(p.$1, size: 56, color: theme.colorScheme.primary),
                        ),
                        const SizedBox(height: AppSpacing.xxxl),
                        Text(p.$2, style: theme.textTheme.headlineSmall, textAlign: TextAlign.center),
                        const SizedBox(height: AppSpacing.md),
                        Text(p.$3, style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant), textAlign: TextAlign.center),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(pages.length, (i) => AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: _index == i ? 20 : 8, height: 8,
                  decoration: BoxDecoration(
                    color: _index == i ? theme.colorScheme.primary : theme.colorScheme.outline,
                    borderRadius: BorderRadius.circular(999),
                  ),
                )),
              ),
              const SizedBox(height: AppSpacing.xl),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () {
                    if (_index < pages.length - 1) {
                      _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                    } else {
                      context.go('/login');
                    }
                  },
                  child: Text(_index < pages.length - 1 ? l10n.t('next') : l10n.t('get_started')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
