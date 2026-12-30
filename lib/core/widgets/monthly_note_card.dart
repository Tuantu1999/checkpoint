import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';

/// Free-text note for a calendar month, persisted locally and shared across
/// Calendar and Salary screens.
class MonthlyNoteCard extends ConsumerStatefulWidget {
  final DateTime month;
  const MonthlyNoteCard({super.key, required this.month});

  @override
  ConsumerState<MonthlyNoteCard> createState() => _MonthlyNoteCardState();
}

class _MonthlyNoteCardState extends ConsumerState<MonthlyNoteCard> {
  late final TextEditingController _controller;
  bool _saved = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController();
    _load();
  }

  @override
  void didUpdateWidget(MonthlyNoteCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.month != widget.month) _load();
  }

  Future<void> _load() async {
    final text = await ref.read(monthlyNoteRepositoryProvider).get(widget.month.year, widget.month.month);
    if (!mounted) return;
    _controller.text = text;
    setState(() => _saved = false);
  }

  void _onChanged(String value) {
    ref.read(monthlyNoteRepositoryProvider).save(widget.month.year, widget.month.month, value);
    ref.invalidate(monthlyNoteProvider(widget.month));
    if (!_saved && mounted) setState(() => _saved = true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = ref.watch(l10nProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          maxLines: 5,
          minLines: 2,
          textInputAction: TextInputAction.newline,
          onChanged: _onChanged,
          decoration: InputDecoration(
            hintText: l10n.t('monthly_note_placeholder'),
            border: const OutlineInputBorder(),
            contentPadding: const EdgeInsets.all(12),
          ),
        ),
        if (_saved) ...[
          const SizedBox(height: 6),
          Text(l10n.t('monthly_note_saved'), style: Theme.of(context).textTheme.bodySmall),
        ],
      ],
    );
  }
}
