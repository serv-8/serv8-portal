// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Self-service advice: describe the symptom, read a published workaround.
///
/// The lookup is bounded by design (`bounded` in the answer), so the page says
/// so rather than presenting "no match" as "nothing has ever matched"
/// (OSS research item 10 / `serv8-problem` DESIGN §4).
library;

import 'package:flutter/material.dart';

import '../app_context.dart';
import '../models.dart';
import '../portal_client.dart';
import '../theme.dart';
import '../widgets/states.dart';

class HelpPage extends StatefulWidget {
  const HelpPage({super.key});

  @override
  State<HelpPage> createState() => _HelpPageState();
}

class _HelpPageState extends State<HelpPage> {
  final _query = TextEditingController();
  KnownErrorLookup? _answer;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final text = _query.text.trim();
    if (text.isEmpty) return;
    final client = PortalScope.of(context).client!;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final answer = await client.lookupKnownErrors(text: text);
      if (mounted) setState(() => _answer = answer);
    } on PortalApiException catch (e) {
      if (mounted) setState(() => _error = e.operatorMessage);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Fix it yourself',
          subtitle: 'Many problems already have a known workaround. Search '
              'before you raise a ticket.',
        ),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _query,
                      onSubmitted: (_) => _search(),
                      decoration: const InputDecoration(
                        hintText: 'What is going wrong?',
                        prefixIcon: Icon(Icons.search),
                      ),
                    ),
                  ),
                  const SizedBox(width: Sentin8Spacing.sm),
                  FilledButton(
                    onPressed: _busy ? null : _search,
                    child: Text(_busy ? 'Searching…' : 'Search'),
                  ),
                ],
              ),
              if (_error != null) ...[
                const SizedBox(height: Sentin8Spacing.sm),
                Text(_error!,
                    style: Sentin8Text.labelSmall
                        .copyWith(color: Sentin8Colors.error)),
              ],
              if (_answer != null) ...[
                const SizedBox(height: Sentin8Spacing.lg),
                _AdviceList(answer: _answer!),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _AdviceList extends StatelessWidget {
  const _AdviceList({required this.answer});
  final KnownErrorLookup answer;

  @override
  Widget build(BuildContext context) {
    if (answer.candidates.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('No workaround found.',
              style: Sentin8Text.bodyMedium),
          const SizedBox(height: Sentin8Spacing.xs),
          Text(
            answer.bounded
                ? 'This search covered recent known errors only. If nothing '
                    'helps, raise a ticket and the desk will look further.'
                : 'Raise a ticket and the desk will look into it.',
            style: Sentin8Text.labelSmall
                .copyWith(color: Sentin8Colors.textSecondary),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Suggested fixes',
            style: Sentin8Text.bodyMedium
                .copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: Sentin8Spacing.sm),
        for (final c in answer.candidates)
          Container(
            margin: const EdgeInsets.only(bottom: Sentin8Spacing.sm),
            padding: const EdgeInsets.all(Sentin8Spacing.md),
            decoration: BoxDecoration(
              color: Sentin8Colors.success.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(10),
              border:
                  Border.all(color: Sentin8Colors.success.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(Icons.lightbulb_outline,
                        size: 16, color: Sentin8Colors.success),
                    const SizedBox(width: Sentin8Spacing.xs),
                    Text(
                      '${(c.similarity * 100).toStringAsFixed(0)}% match',
                      style: Sentin8Text.labelSmall
                          .copyWith(color: Sentin8Colors.success),
                    ),
                  ],
                ),
                const SizedBox(height: Sentin8Spacing.xs),
                Text(c.workaround, style: Sentin8Text.bodyMedium),
              ],
            ),
          ),
      ],
    );
  }
}
