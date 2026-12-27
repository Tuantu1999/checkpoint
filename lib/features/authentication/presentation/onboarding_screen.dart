import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_tokens.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;

  final _pages = const [
    (Icons.access_time_filled_rounded, 'Track attendance with confidence', 'Check in, check out, and manage Out/In breaks with a clear daily timeline.'),
    (Icons.location_on_rounded, 'GPS verification on tap only', 'Location is captured only when you tap an attendance action. No continuous tracking.'),
    (Icons.payments_rounded, 'Understand your salary', 'See monthly estimates, breakdowns, and simulate scenarios without changing real records.'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        actions: [TextButton(onPressed: () => context.go('/login'), child: const Text('Skip'))],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            children: [
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _pages.length,
                  onPageChanged: (i) => setState(() => _index = i),
                  itemBuilder: (context, i) {
                    final p = _pages[i];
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
                children: List.generate(_pages.length, (i) => AnimatedContainer(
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
                    if (_index < _pages.length - 1) {
                      _controller.nextPage(duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
                    } else {
                      context.go('/login');
                    }
                  },
                  child: Text(_index < _pages.length - 1 ? 'Next' : 'Get started'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
