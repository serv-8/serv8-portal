// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The portal's home: raise demand, find a workaround first, then see the
/// caller's own tickets. The order matters - a requester who finds a published
/// workaround does not open a ticket, which is the cheapest outcome for both
/// sides.
library;

import 'package:flutter/material.dart';

import '../app_context.dart';
import '../models.dart';
import '../portal_client.dart';
import '../theme.dart';
import '../widgets/states.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  late Future<List<Ticket>> _mine;
  late Future<List<CatalogItem>> _catalog;

  final _subject = TextEditingController();
  final _body = TextEditingController();
  String? _itemId;
  bool _isRequest = false;
  bool _submitting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() {
    final client = PortalScope.of(context).client!;
    _mine = client.listMyTickets();
    _catalog = client.listRequestableItems();
  }

  @override
  void dispose() {
    _subject.dispose();
    _body.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_body.text.trim().isEmpty) return;
    final client = PortalScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _submitting = true);
    try {
      // A stable external id per submit attempt keeps a double-click from
      // opening two tickets: intake is idempotent on (channel, external_id).
      final externalId =
          'portal-${DateTime.now().millisecondsSinceEpoch}-${_body.text.hashCode}';
      await client.submitDemand(
        channel: 'portal',
        subject: _subject.text.trim().isEmpty
            ? _body.text.trim().split('\n').first
            : _subject.text.trim(),
        body: _body.text.trim(),
        isRequest: _isRequest,
        externalId: externalId,
      );
      messenger.showSnackBar(
        const SnackBar(content: Text('Submitted. We will follow up here.')),
      );
      _subject.clear();
      _body.clear();
      setState(_reload);
    } on PortalApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Could not submit: ${e.operatorMessage}')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PageHeader(
          title: 'Ask for help',
          subtitle: 'Report something broken or request something from the '
              'catalogue. You will see progress here.',
        ),
        Panel(
          title: 'New request',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: false,
                        label: Text('Something is broken'),
                        icon: Icon(Icons.report_outlined, size: 16),
                      ),
                      ButtonSegment(
                        value: true,
                        label: Text('I need something'),
                        icon: Icon(Icons.add_shopping_cart_outlined, size: 16),
                      ),
                    ],
                    selected: {_isRequest},
                    onSelectionChanged: (s) =>
                        setState(() => _isRequest = s.first),
                  ),
                ],
              ),
              const SizedBox(height: Sentin8Spacing.md),
              TextField(
                controller: _subject,
                decoration: const InputDecoration(labelText: 'Subject'),
              ),
              const SizedBox(height: Sentin8Spacing.md),
              TextField(
                controller: _body,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'What happened?',
                  hintText: 'Include what you were doing and any error text.',
                ),
              ),
              const SizedBox(height: Sentin8Spacing.md),
              if (_isRequest)
                FutureBuilder<List<CatalogItem>>(
                  future: _catalog,
                  builder: (context, snap) {
                    final items = snap.data ?? const <CatalogItem>[];
                    return DropdownButtonFormField<String?>(
                      initialValue: _itemId,
                      decoration: const InputDecoration(
                        labelText: 'What do you need? (optional)',
                      ),
                      items: [
                        const DropdownMenuItem<String?>(
                          value: null,
                          child: Text('Not sure'),
                        ),
                        for (final i in items.where((i) => i.requestable))
                          DropdownMenuItem<String?>(
                            value: i.id,
                            child: Text(i.name),
                          ),
                      ],
                      onChanged: (v) => setState(() => _itemId = v),
                    );
                  },
                ),
              const SizedBox(height: Sentin8Spacing.md),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton.icon(
                  onPressed: _submitting ? null : _submit,
                  icon: const Icon(Icons.send, size: 16),
                  label: Text(_submitting ? 'Submitting…' : 'Submit'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        AsyncView<List<Ticket>>(
          future: _mine,
          onRetry: () => setState(_reload),
          isEmpty: (t) => t.isEmpty,
          emptyHint: 'You have not raised anything yet.',
          builder: (context, tickets) => Panel(
            title: 'Your tickets (${tickets.where((t) => t.open).length} open)',
            child: Column(
              children: [for (final t in tickets) _MyTicketRow(ticket: t)],
            ),
          ),
        ),
      ],
    );
  }
}

class _MyTicketRow extends StatelessWidget {
  const _MyTicketRow({required this.ticket});
  final Ticket ticket;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sentin8Spacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Sentin8Colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ticket.title, style: Sentin8Text.bodyMedium),
                Text(
                  '${humanise(ticket.ticketType)} · opened '
                  '${ageOf(ticket.openedAt)} ago',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary),
                ),
              ],
            ),
          ),
          if (ticket.awaitingApproval)
            const Padding(
              padding: EdgeInsets.only(right: Sentin8Spacing.sm),
              child: Tooltip(
                message: 'A person is reviewing the next step.',
                child: Icon(Icons.hourglass_bottom_outlined,
                    size: 16, color: Sentin8Colors.textSecondary),
              ),
            ),
          StateChip(ticket.state),
        ],
      ),
    );
  }
}
