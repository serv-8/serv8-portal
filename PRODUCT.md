# Serv8:Portal - requester self-service

The person who needs something fixed or requested, without a phone call.

## What it demonstrates

- **Raise demand without a form tree.** One screen: describe what happened,
  attach the catalogue item if you know it, submit. Intake is idempotent on
  `(channel, external_id)`, so a double submit opens one ticket, not two.
- **Fix it yourself first.** Before a ticket is opened, the portal searches the
  known-error database for a published workaround and shows it. The lookup is
  bounded and the page says so, rather than presenting "no match" as "nothing
  has ever matched".
- **Follow your own tickets.** The service narrows the list to the caller's own
  records; the portal applies no client-side filter, because a filter the client
  applies is a filter the client can skip.
- **Reply to the desk.** The requester can add to the thread; internal notes
  are hidden by the service, not by the portal.

## Who it serves

| Role | What they do |
|---|---|
| Requester / end user | Report a problem, request a catalogue item, track progress |
| Customer | The same, against their organisation's services |
| Service desk agent | Reads the same tickets from Serv8:Desk |

## What it never does

- It never resolves or closes a ticket; closing is the desk's act. The portal
  lets a requester confirm a fix, which is a state the desk still owns.
- It never reads another requester's tickets; the narrowing is server-side.
- It never holds a token.

## Full documentation

- `DESIGN.md` - the architecture and the BFF contract
- `BUSINESS.md` - the requirements
- `SECURITY.md` - the platform security model this app inherits
