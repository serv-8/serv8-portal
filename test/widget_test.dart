// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

// Serv8:Portal smoke test.
//
// The portal bootstraps through `fetchRuntimeContext`, which has no network
// under the test harness, so `PortalApp` renders its fail-closed error
// scaffold. That path is the assertion: an unresolvable host must never render
// a guessed instance.
//
// The client tests prove the wire contract: a requester reads the ticket
// service through the proxy, a submit is an intake POST to the portal channel,
// and a refusal surfaces as a permission, not a generic failure.

import 'package:flutter_test/flutter_test.dart';

import 'package:serv8_portal/app.dart';
import 'package:serv8_portal/bff_transport.dart';
import 'package:serv8_portal/models.dart';
import 'package:serv8_portal/portal_client.dart';

/// A transport that records requests and answers from a lookup table.
class _FakeTransport {
  final List<String> calls = [];
  final Map<String, BffResult> answers;

  _FakeTransport(this.answers);

  BffTransport call({
    required String bffBaseUrl,
    required String serviceName,
    String? csrfToken,
    String? correlationId,
  }) =>
      _FakeClient(this, serviceName);
}

class _FakeClient implements BffTransport {
  _FakeClient(this._owner, this._service);

  final _FakeTransport _owner;
  final String _service;

  @override
  Future<BffResult> get(String path, {Map<String, String>? query}) async {
    _owner.calls.add('GET /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> post(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('POST /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> put(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PUT /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> delete(String path) async {
    _owner.calls.add('DELETE /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> patch(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PATCH /proxy/$_service$path');
    return _answer(path);
  }

  BffResult _answer(String path) =>
      _owner.answers[path] ?? const BffResult(200, <dynamic>[]);
}

void main() {
  testWidgets('PortalApp fails closed when the host is not an instance', (
    tester,
  ) async {
    await tester.pumpWidget(const PortalApp());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('not an enrolled'), findsOneWidget);
    expect(find.textContaining('Starting Serv8:Portal'), findsNothing);
  });

  test('the ticket list is read for the caller only, through the proxy',
      () async {
    final fake = _FakeTransport({
      '/v1/incidents': BffResult(200, [
        {
          'id': '11111111-1111-1111-1111-111111111111',
          'ticket_type': 'incident',
          'state': 'triaged',
          'title': 'Printer offline',
          'body': 'b',
          'channel': 'portal',
          'opened_at': '2026-11-28T09:00:00Z',
        },
      ]),
    });
    final client = PortalClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final tickets = await client.listMyTickets();
    expect(tickets, hasLength(1));
    expect(tickets.first.state, 'triaged');
    expect(fake.calls.single, startsWith('GET /proxy/ticket/v1/incidents'));
  });

  test('submitting demand posts to the portal intake channel', () async {
    final fake = _FakeTransport({
      '/v1/intake/portal': const BffResult(201, {
        'id': '22222222-2222-2222-2222-222222222222',
        'created': true,
        'requester_known': true,
      }),
    });
    final client = PortalClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final id = await client.submitDemand(
      channel: 'portal',
      subject: 'Cannot log in',
      body: 'The login page rejects my password.',
      isRequest: false,
      externalId: 'portal-1',
    );
    expect(id, '22222222-2222-2222-2222-222222222222');
    expect(fake.calls.single, 'POST /proxy/ticket/v1/intake/portal');
  });

  test('the catalogue narrows to live items', () async {
    final fake = _FakeTransport({
      '/v1/items': BffResult(200, [
        {'id': 'a', 'code': 'LAPTOP', 'name': 'Laptop', 'lifecycle': 'live'},
        {
          'id': 'b',
          'code': 'OLD',
          'name': 'Retired thing',
          'lifecycle': 'retired'
        },
      ]),
    });
    final client = PortalClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final items = await client.listRequestableItems();
    expect(items, hasLength(2));
    expect(items.where((i) => i.requestable), hasLength(1));
  });

  test('a 403 is a permission, not a generic failure', () async {
    final fake = _FakeTransport({
      '/v1/items': const BffResult(403, {'error': 'forbidden'}),
    });
    final client = PortalClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await expectLater(
      client.listRequestableItems(),
      throwsA(isA<PortalApiException>()
          .having((e) => e.isForbidden, 'isForbidden', isTrue)),
    );
  });

  test('only a live item is requestable', () {
    final live = CatalogItem.fromJson(
        {'id': 'a', 'code': 'X', 'name': 'X', 'lifecycle': 'live'});
    final retired = CatalogItem.fromJson(
        {'id': 'b', 'code': 'Y', 'name': 'Y', 'lifecycle': 'retired'});
    expect(live.requestable, isTrue);
    expect(retired.requestable, isFalse);
  });
}
