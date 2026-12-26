# Domain model: Stratigraph

## Actors
- **Site director**: owns a site, signs off contexts, issues excavation reports.
- **Field supervisor**: records contexts, collects samples, transfers custody.
- **Finds specialist**: registers finds, catalogues and conserves them.
- **Laboratory analyst**: receives samples, records analysis, returns them to the archive.

## Entities and relations (catalog)
| Table | Key | Relations |
|---|---|---|
| Site | code (unique) | 1 → many Trench, Report |
| Trench | code (unique) | many → 1 Site; 1 → many Context |
| Context | code (unique) | many → 1 Trench; 1 → many Find, Sample, ContextRelation (as upper and as lower) |
| ContextRelation | upper, lower | "upper overlies lower"; both in the same trench |
| Researcher | code (unique) | 1 → many Find (registeredBy), Sample (holder), CustodyEvent (from/to) |
| Find | code (unique) | many → 1 Context, Researcher; 1 → many Reference |
| Reference | — | many → 1 Find; source, externalId, title, year, retrievedAt |
| Sample | sampleNo (unique) | many → 1 Context, Researcher (current holder); 1 → many CustodyEvent |
| CustodyEvent | requestKey (indexed) | many → 1 Sample; from/to Researcher; append-only, sequence `seq` |
| Report | docNo (unique) | many → 1 Site; subject (site code or sample number); version; payload; contentHash |
| Counter, AuditEvent, ApiCache | — | numbering, append-only audit trail, external response cache |

## Lifecycles
- **Trench**: `open` → `closed`. Only open trenches accept contexts, finds and samples.
- **Context**: `recorded` → `signed-off`. Signed-off descriptions are locked; a change needs a reason, increments `revision`, and keeps the previous text in the audit trail.
- **Find**: `registered` → `catalogued` → `conserved`.
- **Sample**: `held` ⇄ `at-lab` (transfer) → `analysed` (analysis by the holder) → `returned` (closed). `returned` accepts no further events.

## Rules enforced in services (all inside one transaction each)
- Contexts only in open trenches; codes unique; descriptions at least ten characters.
- Sign-off requires a description; repeating it is recognised and changes nothing.
- "Overlies" relations: same trench, no duplicates, **no loops** (a graph walk refuses a relation when the lower context already lies above the upper one).
- Finds and samples only from signed-off contexts in open trenches.
- Find numbers unique; a repeated registration in the same context is recognised, not duplicated.
- Custody: only the current holder can transfer, analyse or return a sample; a transfer with a repeated `requestKey` is not recorded twice.
- Derived holder/status of a sample is the outcome of its latest event; the seeded chains are checked against this rule.

## Documents
Reports are built from persisted records when issued, stored as a payload with a SHA-256 digest, numbered per subject and kind, and re-verified on display. Three kinds: excavation report (per site), specimen catalogue (per site, with GBIF taxa as notes), sample chain-of-custody record (per sample).

## Stored derivations (justified)
- `Sample.holder` and `Sample.status`: kept on the sample so that "who has it now" is a single lookup. They are only written together with an appended `CustodyEvent`, and the test suite checks they agree with the chain.
- `Context.status`, `Context.revision`: lifecycle state; the audit trail holds the history.
- Counts and totals on reports are not stored; they are computed at issue time and frozen in the payload.
