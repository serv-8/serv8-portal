# Serv8:Portal - Detailed Design Document

## 1. Scope & Context

**Owned by the portal:** the requester UX (raise, track, reply, self-help), the
client-side contract layer (`lib/models.dart`), and the BFF call surface
(`lib/portal_client.dart`).

**Explicitly NOT owned:**

| Concern | Owner |
|---|---|
| Intake idempotency, requester-address matching, ticket lifecycle | `serv8-ticket` |
| Catalogue lifecycle, requestable items | `serv8-catalog` |
| Known-error publication and similarity lookup | `serv8-problem` |
| Token custody, CSRF, proxy | Sentin8:BFF |
| Identity, sign-up policy | Sentin8:Auth |

## 2. Runtime Architecture

```mermaid
graph TD
    subgraph boot["Bootstrap (fail closed)"]
        RC["fetchRuntimeContext"] --> AUTH["BffAuthProvider.init"]
        AUTH --> CTX["PortalContext"]
    end
    subgraph ui["UI"]
        SHELL["PortalShell<br/>NavigationBar"]
        HOME["HomePage"]
        HELP["HelpPage"]
    end
    subgraph io["I/O"]
        CLIENT["PortalClient"] --> TRANS["BffTransport"]
    end
    CTX --> SHELL --> HOME & HELP --> CLIENT
    TRANS -->|"/proxy/{service}/v1/..."| BFF["Sentin8:BFF"]
```

## 3. Data Model

The portal owns no tables and caches nothing. A cached ticket is a ticket whose
state may already have moved.

## 4. API Surface

| Method | Proxy path | Purpose |
|---|---|---|
| POST | `/proxy/ticket/v1/intake/portal` | raise demand |
| GET | `/proxy/ticket/v1/incidents` | own tickets (narrowed server-side) |
| GET | `/proxy/ticket/v1/incidents/{id}` | one ticket |
| GET/POST | `/proxy/ticket/v1/incidents/{id}/messages` | the thread |
| POST | `/proxy/ticket/v1/incidents/{id}/transition` | confirm a fix |
| GET | `/proxy/catalog/v1/items?state=live` | requestable items |
| POST | `/proxy/problem/v1/known-errors/lookup` | self-help search |

## 5. Cross-Cutting Concerns

- **Authentication.** Cookie-only on the browser; the CSRF token rides mutations
  from `BffAuthProvider`.
- **Platform seam.** The sign-in redirect goes through `web_redirect.dart`
  (conditional import), so the widget tree loads on the VM for tests.
- **Errors.** `PortalApiException` carries the status; `AsyncView` renders a
  403 as a permission and a 5xx as a retryable failure.

## 6. Failure Modes & Recovery

| Failure | Behaviour |
|---|---|
| Unknown instance host | Fail-closed scaffold |
| No session | Landing page with sign-in and sign-up |
| KEDB lookup degraded | The page shows the degraded reason; submitting still works |
| Submit 409 (already ingested) | Reported as already submitted; no duplicate |

## 7. Concurrency & Performance Model

The home page fans out two reads (own tickets, live items) in parallel; each is
its own `AsyncView`, so a slow catalogue does not block the ticket list. The KEDB
search is on demand, never on mount, so the page does not search for nothing.

## 8. Invariants

1. No token in the client.
2. Own-record narrowing is server-side.
3. A double submit opens one ticket (idempotent intake).
4. A bounded answer is shown as bounded.
5. Bootstrap fails closed.

## 9. Testing Strategy

- **Widget:** `PortalApp` with no network renders the fail-closed scaffold.
- **Client:** a fake transport proves intake, own-ticket read, the live-item
  narrowing, and a `403` surfacing as a permission.
- **Model:** `CatalogItem.requestable` is unit tested.

## 10. Open Questions

- **Attachments.** A requester often has a screenshot. Attachments would ride
  Sentin8:Storage; deferred until the ticket service declares the contract.
- **Status notifications.** The portal could subscribe to ticket events through
  the BFF SSE tier; deferred.
