# Serv8:Portal - Requester Self-Service App

**Website: [serv.sentin8.dev](https://serv.sentin8.dev/)** - the product pages, the design of record per service, and the security model.

## Summary

Serv8:Portal is the requester's surface for the serv8 vertical: raise an
incident or a standard request, follow your own tickets, reply to the desk, and
search the known-error database for a workaround before opening a ticket. It
reads the same records the desk does through the Sentin8:BFF proxy, narrowed to
the caller's own requester subject by the service.

## Motivation

Most demand arrives through a channel the requester already uses, and most of it
is either a question a published workaround answers or a record the requester
then has to phone in to follow. The portal removes both costs: a search that can
close the request without a ticket, and a follow-up view that needs no call.
Intake is machine-readable at the moment it arrives, so triage does not start by
retyping what the requester wrote.

## Architecture & High-Level Design

```mermaid
graph TD
    subgraph app["Serv8:Portal (Flutter web)"]
        SHELL["PortalShell<br/>two destinations"]
        HOME["HomePage<br/>raise + track"]
        HELP["HelpPage<br/>KEDB search"]
        CLIENT["PortalClient"]
        TRANS["BffTransport"]
    end
    BFF["Sentin8:BFF"]
    TKT["serv8-ticket"]
    CAT["serv8-catalog"]
    PRB["serv8-problem"]
    SHELL --> HOME & HELP --> CLIENT --> TRANS --> BFF
    BFF --> TKT & CAT & PRB
```

## Key Traits and Data Structures

- `PortalContext` - runtime, auth and the typed client, rebuilt on session
  change so mutations carry the current CSRF token.
- `PortalClient` - `submitDemand` (intake), `listMyTickets`, `reply`,
  `confirmFixed`, `listRequestableItems`, `lookupKnownErrors`.
- Models: `Ticket` (requester view), `PortalMessage`, `CatalogItem` (with
  `requestable`), `KnownErrorLookup` (with `bounded`).
- `AsyncView<T>` - loading, empty, refused, failed.

## Rationale, Trade-offs, and Alternatives

**Why intake, not a ticket POST.** The requester surface raises demand the same
way every other channel does - through `POST /v1/intake/{channel}` - so the
portal is one more authenticating adapter rather than a privileged path. That
gives idempotency and requester-address matching for free.

**Why the portal filters nothing client-side.** The service narrows the list to
the caller's own records. A client filter is a filter the client can skip; a
server narrowing is a guarantee.

**Why sign-up is offered.** A requester may be creating their first account;
the SDK's `allowSignup` decides whether the landing page offers it.

## Security & Compliance

- No token in the client; the BFF attaches the credential.
- The portal requests the requester scopes only (`service-registration.json`):
  create, read own, intake, message, catalogue read, KEDB lookup. It holds no
  desk scope.
- Bootstrap fails closed; the requester's own records are narrowed server-side.

## Run it

```bash
make start   # backend deps up, then the Flutter web dev server on :3200
make test    # widget + client tests
make build   # the web bundle
```
