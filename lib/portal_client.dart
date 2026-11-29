// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Serv8:Portal's typed BFF client.
///
/// The portal is a requester surface. It raises demand (`POST /v1/intake` or a
/// standard request), reads its own tickets, browses the catalogue, and asks
/// the KEDB for a workaround before a ticket is opened. It never reads the
/// desk's queues and never reaches a governance endpoint, which is why the app
/// requests a narrower scope set than the desk does (`service-registration.json`).
library;

import 'bff_transport.dart';
import 'models.dart';

/// The services the portal reads.
class PortalClient {
  PortalClient({
    required String bffBaseUrl,
    String? csrfToken,
    String? correlationId,
    TransportFactory? transport,
  })  : _bffBaseUrl = bffBaseUrl,
        _csrf = csrfToken,
        _correlationId = correlationId,
        _transport = transport ?? defaultTransport;

  final String _bffBaseUrl;
  final String? _csrf;
  final String? _correlationId;
  final TransportFactory _transport;

  BffTransport _svc(String name) => _transport(
        bffBaseUrl: _bffBaseUrl,
        serviceName: name,
        csrfToken: _csrf,
        correlationId: _correlationId,
      );

  // ── ticket ───────────────────────────────────────────────────────────────

  /// `GET /v1/incidents` - the service narrows to the caller's own records.
  Future<List<Ticket>> listMyTickets({int limit = 100}) async {
    final r = await _svc('ticket')
        .get('/v1/incidents', query: {'limit': '$limit'});
    return _list(r, Ticket.fromJson);
  }

  /// `GET /v1/incidents/{id}`
  Future<Ticket> getTicket(String id) async {
    final r = await _svc('ticket').get('/v1/incidents/$id');
    return Ticket.fromJson(_one(r));
  }

  /// `POST /v1/intake/{channel}` - raise demand from the portal.
  ///
  /// Intake is idempotent per `(channel, external_id)`, so the portal supplies
  /// a stable id derived from the submit action, not a fresh one per retry.
  Future<String> submitDemand({
    required String channel,
    required String subject,
    required String body,
    required bool isRequest,
    required String externalId,
  }) async {
    final r = await _svc('ticket').post('/v1/intake/$channel', body: {
      'external_id': externalId,
      'sender': _requesterHint,
      'subject': subject,
      'body': body,
      'is_request': isRequest,
    });
    final obj = _one(r);
    return obj['id']?.toString() ?? '';
  }

  /// `GET /v1/incidents/{id}/messages`
  Future<List<PortalMessage>> listMessages(String id) async {
    final r = await _svc('ticket').get('/v1/incidents/$id/messages');
    return _list(r, PortalMessage.fromJson);
  }

  /// `POST /v1/incidents/{id}/messages` - the requester replies.
  Future<void> reply(String id, String body) async {
    final r = await _svc('ticket').post('/v1/incidents/$id/messages', body: {
      'body': body,
      'author_kind': 'human',
      'internal': false,
    });
    _ensureOk(r);
  }

  /// A requester confirming a fix. The requester never resolves a ticket -
  /// closing is the desk's act - so the portal only offers "this is fixed now",
  /// which moves the record to `awaiting_customer` and back.
  Future<void> confirmFixed(String id) async {
    final r = await _svc('ticket').post('/v1/incidents/$id/transition', body: {
      'to': 'in_progress',
    });
    _ensureOk(r);
  }

  // ── catalog ──────────────────────────────────────────────────────────────

  /// `GET /v1/items?state=live` - what the requester may request from.
  Future<List<CatalogItem>> listRequestableItems() async {
    final r = await _svc('catalog').get('/v1/items', query: {'state': 'live'});
    return _list(r, CatalogItem.fromJson);
  }

  // ── problem ──────────────────────────────────────────────────────────────

  /// `POST /v1/known-errors/lookup` - self-service advice before a ticket.
  Future<KnownErrorLookup> lookupKnownErrors({
    required String text,
    String? itemId,
    double minSimilarity = 0.2,
  }) async {
    final r = await _svc('problem').post('/v1/known-errors/lookup', body: {
      'text': text,
      if (itemId != null) 'item_id': itemId,
      'min_similarity': minSimilarity,
    });
    return KnownErrorLookup.fromJson(_one(r));
  }
}

/// The sender the portal asserts at intake. The service matches it against the
/// requester-address register; an unmatched sender becomes a pending-identity
/// ticket, which is why this is a hint and not an identity claim.
const _requesterHint = 'portal-user';

void _ensureOk(BffResult r) {
  if (r.ok) return;
  final body = r.body;
  final message =
      body is Map ? (body['message'] ?? body['error'] ?? '$body') : '$body';
  throw PortalApiException('$message', r.status);
}

List<T> _list<T>(BffResult r, T Function(Map<String, dynamic>) build) {
  _ensureOk(r);
  final body = r.body;
  final raw = body is List
      ? body
      : body is Map
          ? (body['items'] ?? body['rows'] ?? body['data'])
          : null;
  if (raw is! List) return const [];
  return raw.whereType<Map<String, dynamic>>().map(build).toList();
}

Map<String, dynamic> _one(BffResult r) {
  _ensureOk(r);
  final body = r.body;
  if (body is Map<String, dynamic>) {
    final inner = body['data'];
    if (inner is Map<String, dynamic>) return inner;
    return body;
  }
  throw PortalApiException('expected one object, got ${body.runtimeType}', r.status);
}

/// A refused or failed call.
class PortalApiException implements Exception {
  final String message;
  final int status;

  const PortalApiException(this.message, this.status);

  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;

  String get operatorMessage => isForbidden
      ? 'You do not have access to this. Ask your administrator if you think '
          'you should.'
      : message;

  @override
  String toString() => 'PortalApiException($status): $message';
}
