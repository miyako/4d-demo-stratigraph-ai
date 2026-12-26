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
- Runtime screenshot of the Overview page: `Evidence/runtime/overview-gui-screenshot.png` (the desktop is visible around the window).
- Sample PDFs: `Evidence/pdf/`.

### Documents
- `docs/DOMAIN.md`: model, lifecycles, rules and stored derivations.
- `docs/API.md`: external services, caching and offline behaviour.
- `docs/LIMITATIONS.md`: what was not achieved or verified.

### Showcase site

Source: [`site/`](site/). Build with `cd site && npm install && npm run build`; output is in `site/dist/`.

The page shows the Stratigraph domain on a synthetic, deterministic dataset in [`site/src/data/fieldbook.json`](site/src/data/fieldbook.json): site plan with trench status, stratigraphic relationships (above/below per context), a specimen catalogue, chain-of-custody trails and excavation reports.

Published as a private artifact: https://claude.ai/artifact/B1jG5d7VtbPwQgVaCUQ9tM

### Scope and limitations

- The Astro site is static and unchanged in this branch. It does not call GBIF, OpenStreetMap or Crossref; the live integrations are in the 4D application, not the site.
- The 4D application (see the top of this README and `docs/LIMITATIONS.md`) is built on this branch and has automated acceptance tests, which pass 64/64 on a fresh data file.
- No OpenRouter generation was used; neither the brief nor INSTRUCTIONS.md calls for an AI step.

### Effort record

- Work time: first timestamp 20:08 JST, last recorded work (commit `b674b3d`) 20:31 JST, both on 2026-12-26; about 23 minutes. Measured from file and commit timestamps, not a stopwatch. Time spent on the README update after that is not included.
- Tokens: about 337,000 consumed, from the session's budget counter (15,000,000 at the start → 14,663,016 at the last reading before this update). This is a harness estimate, not billed usage, and does not split input from output.
