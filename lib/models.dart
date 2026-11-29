// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Wire models for Serv8:Portal.
///
/// The portal is the requester's own view: their tickets, the catalogue they
/// can request from, and the known errors triage would apply. It reads the same
/// records the desk does through the same services, narrowed to the caller's
/// own requester subject by the backend, never by a client-side filter - a
/// filter the client applies is a filter the client can skip.
library;

double? _num(dynamic v) => v is num ? v.toDouble() : null;
int? _int(dynamic v) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
bool _bool(dynamic v) => v == true;
String _str(dynamic v) => v == null ? '' : v.toString();

// ---------------------------------------------------------------------------
// ticket (serv8-ticket)
// ---------------------------------------------------------------------------

/// A ticket as the requester sees it.
class Ticket {
  final String id;
  final String ticketType;
  final String state;
  final String title;
  final String body;
  final int? priority;
  final String channel;
  final DateTime? nextEscalationAt;
  final bool awaitingApproval;
  final bool clockPaused;
  final bool ttoPassed;
  final bool ttuPassed;
  final bool ttrPassed;
  final DateTime? openedAt;

  const Ticket({
    required this.id,
    required this.ticketType,
    required this.state,
    required this.title,
    required this.body,
    required this.priority,
    required this.channel,
    required this.nextEscalationAt,
    required this.awaitingApproval,
    required this.clockPaused,
    required this.ttoPassed,
    required this.ttuPassed,
    required this.ttrPassed,
    required this.openedAt,
  });

  factory Ticket.fromJson(Map<String, dynamic> j) => Ticket(
        id: _str(j['id']),
        ticketType: _str(j['ticket_type']),
        state: _str(j['state']),
        title: _str(j['title']),
        body: _str(j['body']),
        priority: _int(j['priority']),
        channel: _str(j['channel']),
        nextEscalationAt: DateTime.tryParse(_str(j['next_escalation_at'])),
        awaitingApproval: _bool(j['awaiting_approval']),
        clockPaused: _bool(j['clock_paused']),
        ttoPassed: _bool(j['tto_passed']),
        ttuPassed: _bool(j['ttu_passed']),
        ttrPassed: _bool(j['ttr_passed']),
        openedAt: DateTime.tryParse(_str(j['opened_at'])),
      );

  bool get breached => ttoPassed || ttuPassed || ttrPassed;
  bool get open => state != 'closed' && state != 'rejected';
  bool get resolved => state == 'resolved';
}

/// One message the requester can read (internal notes are hidden by the
/// service, so the portal never filters them itself).
class PortalMessage {
  final int seq;
  final String authorKind;
  final String body;
  final DateTime? at;

  const PortalMessage({
    required this.seq,
    required this.authorKind,
    required this.body,
    required this.at,
  });

  factory PortalMessage.fromJson(Map<String, dynamic> j) => PortalMessage(
        seq: _int(j['seq']) ?? 0,
        authorKind: _str(j['author_kind']),
        body: _str(j['body']),
        at: DateTime.tryParse(_str(j['at'])),
      );
}

// ---------------------------------------------------------------------------
// catalog (serv8-catalog)
// ---------------------------------------------------------------------------

/// A catalogue item the requester can raise demand against.
class CatalogItem {
  final String id;
  final String code;
  final String name;
  final String lifecycle;
  final String? ownerGroup;
  final String? parentId;

  const CatalogItem({
    required this.id,
    required this.code,
    required this.name,
    required this.lifecycle,
    required this.ownerGroup,
    required this.parentId,
  });

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: _str(j['id']),
        code: _str(j['code']),
        name: _str(j['name']),
        lifecycle: _str(j['lifecycle']),
        ownerGroup: j['owner_group'] as String?,
        parentId: j['parent_id'] as String?,
      );

  /// Only a live item may be requested; a retired one is shown but disabled.
  bool get requestable => lifecycle == 'live';
}

// ---------------------------------------------------------------------------
// problem (serv8-problem)
// ---------------------------------------------------------------------------

/// A known-error candidate the portal surfaces as self-service advice.
class KnownErrorCandidate {
  final String knownErrorId;
  final double similarity;
  final String workaround;

  const KnownErrorCandidate({
    required this.knownErrorId,
    required this.similarity,
    required this.workaround,
  });

  factory KnownErrorCandidate.fromJson(Map<String, dynamic> j) =>
      KnownErrorCandidate(
        knownErrorId: _str(j['known_error_id']),
        similarity: _num(j['similarity']) ?? 0,
        workaround: _str(j['workaround']),
      );
}

/// A known-error lookup answer.
class KnownErrorLookup {
  final String path;
  final bool bounded;
  final int scanned;
  final String? degradedReason;
  final List<KnownErrorCandidate> candidates;

  const KnownErrorLookup({
    required this.path,
    required this.bounded,
    required this.scanned,
    required this.degradedReason,
    required this.candidates,
  });

  factory KnownErrorLookup.fromJson(Map<String, dynamic> j) {
    final raw = j['candidates'] ?? j['candidate'];
    final list =
        raw is List ? raw : (raw is Map ? [raw] : const <dynamic>[]);
    return KnownErrorLookup(
      path: _str(j['path']),
      bounded: _bool(j['bounded']),
      scanned: _int(j['scanned']) ?? 0,
      degradedReason: j['degraded_reason'] as String?,
      candidates: list
          .whereType<Map<String, dynamic>>()
          .map(KnownErrorCandidate.fromJson)
          .toList(),
    );
  }
}
