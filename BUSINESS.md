# Serv8:Portal - Business Requirements & Functionality

> Audience: product owners, service-desk leads, and anyone evaluating what
> Serv8:Portal **does for the business**.

## 1. Business Purpose

- Let a requester raise demand and follow it without a phone call or an email
  thread, in a form the ticket service can classify directly.
- Close the cheapest requests without a ticket, by surfacing a published
  workaround before the submit button.
- Keep the requester's view to the requester's own records, narrowed server-side.

## 2. Scope

**In scope:** raise an incident or a standard request; list and read your own
tickets; reply on a thread; search the known-error database; browse the live
catalogue.

**Out of scope:** resolving or closing tickets (the desk's act); any desk,
governance or operations surface.

## 3. Users and What They Need

| Role | Need | Portal capability |
|---|---|---|
| End user | Report a problem quickly | One-screen submit to intake |
| End user | Track progress | Own-ticket list and thread |
| End user | Avoid a ticket if it is a known issue | KEDB search before submit |
| Customer | Request a catalogue item | Live-item picker on a request |

## 4. Functional Requirements

| ID | Requirement |
|---|---|
| BR-PORTAL-01 | A submit calls `POST /v1/intake/portal` with a stable external id so a double submit opens one ticket. |
| BR-PORTAL-02 | Before submit, a symptom search returns published workarounds. |
| BR-PORTAL-03 | The requester list is narrowed to the caller's own records by the service, not the client. |
| BR-PORTAL-04 | A reply is a message on the ticket thread, visible to the requester. |
| BR-PORTAL-05 | Only a `live` catalogue item is requestable. |
| BR-PORTAL-06 | A bounded KEDB answer is shown as bounded, not as "no match". |
| BR-PORTAL-07 | Every read renders loading, empty, refused and failed distinctly. |

## 5. Non-Functional Requirements

| ID | Requirement |
|---|---|
| NFR-PORTAL-01 | Bootstrap fails closed on an unknown host. |
| NFR-PORTAL-02 | No client-held token; every call rides the BFF proxy. |
| NFR-PORTAL-03 | The app requests the requester scopes only. |
| NFR-PORTAL-04 | Widget and client tests cover the fail-closed path and each wire path. |

## 6. Traceability

| Requirement | FitSM process / serv8 service |
|---|---|
| BR-PORTAL-01..04 | ISRM / `serv8-ticket` (intake, ticket, message) |
| BR-PORTAL-05 | SPM / `serv8-catalog` |
| BR-PORTAL-06 | PM / `serv8-problem` |
| BR-PORTAL-07 | Cross-cutting (BFF, Shield) |

## 7. Success Criteria

| KPI | Target |
|---|---|
| Demand that arrives machine-classifiable | 100 percent (no retyping at triage) |
| Requests closed by a workaround without a ticket | measured upward per release |
| Client-held tokens | zero |
