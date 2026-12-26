# 4d-demo-stratigraph-ai

## Native 4D application: Stratigraph

A native 4D desktop application for an archaeological institute: sites, trenches, stratigraphic contexts and their relations, finds, samples with chain of custody, cross-reference to GBIF, OpenStreetMap and Crossref, and three hashed, exportable field documents. Built with 4D 21.3 LTS; no Web Server, SQL, Qodly, Write Pro, View Pro or plug-ins.

### Install and launch
1. Install 4D 21.3 LTS (tool4d and 4D.app).
2. Open `Project/Stratigraph.4DProject` in 4D and run. On an empty data file the demonstration data is created once; an existing data file is never overwritten.
3. Command line (headless): `Scripts/compile.sh` compiles; `Scripts/test.sh` compiles, runs the acceptance tests on a fresh data file, then reopens that file and checks it.

### Workflows
- **Overview**: counts, open work (contexts awaiting sign-off, samples at the laboratory, empty open trenches, registered finds) and the audit trail. Double-click a work item to open it.
- **Sites**: sites and trenches, a schematic plan, and "Locate site" (OpenStreetMap, cached).
- **Contexts**: record a context in an open trench, sign it off (locks the description), revise a signed-off description with a reason, add an "overlies" relation (loops are refused).
- **Finds**: search, register a find in a signed-off context, match its taxon (GBIF), search Crossref literature.
- **Custody**: collect is done on samples; transfer by the current holder only, record analysis at the laboratory, return to archive.
- **Reports**: issue an excavation report, specimen catalogue or custody record; verify digest; export PDF to `~/Documents/Stratigraph Reports/`.
- **Settings**: appearance (light/dark) and start page, saved to the user preferences folder.
- **Guided walkthrough**: eight steps on the seeded records (sidebar).

### Acceptance
- Compile: `Evidence/compile.json` (success, 0 errors).
- Tests: `Evidence/test-results.json` (64/64 on a fresh data file).
- Reopen: `Evidence/reopen-results.json` (7/7 on the same data file after the first run).
- Runtime captures of every page: `Evidence/gui/` (taken with `FORM SCREENSHOT` from `Scripts/gui-capture/`, a verification method set that is not compiled into the product).
- Sample PDFs: `Evidence/pdf/`.

### Documents
- `docs/DOMAIN.md`: model, lifecycles, rules and stored derivations.
- `docs/API.md`: external services, caching and offline behaviour.
- `docs/LIMITATIONS.md`: what was not achieved or verified.

### Showcase site and brochure

- Site: [`site/`](site/). Astro, one static page describing the application (workflows, rules, lifecycles, documents, external services, verification, limitations). Build with `cd site && npm install && npm run build`; output in `site/dist/`.
- Brochure: [`docs/Stratigraph-brochure.pdf`](docs/Stratigraph-brochure.pdf), A4, three pages, generated from [`docs/brochure.html`](docs/brochure.html) with headless Chrome (`--print-to-pdf`).

Both describe the application as built on this branch. The site and brochure show real captures of the running application in `Evidence/gui/`, one per page (Overview, Sites, Contexts, Finds, Custody, Reports, Settings). They were taken by the app itself with 4D's `FORM SCREENSHOT`, not by screen capture, so no other windows appear in them.

### Scope and limitations

- The Astro site and brochure are static. They do not call GBIF, OpenStreetMap or Crossref; the live integrations are in the 4D application only.
- The 4D application (see the top of this README and `docs/LIMITATIONS.md`) is built on this branch and has automated acceptance tests, which pass 64/64 on a fresh data file.
- No OpenRouter generation was used; neither the brief nor INSTRUCTIONS.md calls for an AI step.

### Effort total

- Work time: about 69 minutes in total.
- Tokens: about 61.5 million in total (61,506,572), across three sessions:
  - Stratigraph application build (4D session): 16,076,388.
  - Astro site build (earlier session): 3,216,458.
  - Setup, site, verification, screenshots and merge (this session): 42,213,726.
- Breakdown across all three: input 590, cache writes 684,265, cache reads 60,479,512, output 342,205.

These are totals from the usage records in each session transcript, with each response counted once. Cache reads are most of the total. They are estimates, not billed usage. Work time is the sum of the timestamped spans of each session. Time and tokens spent before the first session's work began are not included.
