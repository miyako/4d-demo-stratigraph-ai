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

### Effort record

- Work time: first timestamp 20:08 JST, last recorded work (commit `b674b3d`) 20:31 JST, both on 2026-12-26; about 23 minutes. Measured from file and commit timestamps, not a stopwatch. Time spent on the README update after that is not included.
- Tokens: about 337,000 consumed, from the session's budget counter (15,000,000 at the start → 14,663,016 at the last reading before this update). This is a harness estimate, not billed usage, and does not split input from output.

#### Second pass: verification, site and brochure

- Work time: 21:24 to 21:29 JST on 2026-12-26, about 5 minutes, from the timestamps of the commands run in that pass.
- Tokens: about 42,000 consumed, from the same budget counter (14,998,802 at the start of the pass → 14,957,073 at the last reading before this entry). Same caveats as above: an estimate, not billed usage.
- Verified in a clean copy of this branch (`git archive HEAD`, not the committed evidence files): compile succeeded; `Scripts/test.sh` reported 64/64 acceptance tests and 7/7 reopen checks. The test log also prints one "Stratigraph test error" line, which is written by the test error handler; it did not change the counts and has not yet been traced to a test case.
- Not verified: the GUI. Pages other than Overview were not clicked through, because this pass had no macOS accessibility access to drive the app.

#### Third pass: desktop app capture attempt

- Work time: 21:29 to 21:38 JST on 2026-12-26, about 9 minutes, from the timestamps of the commands in that pass.
- Tokens: about 25,000 consumed, from the budget counter (14,957,073 at the start of the pass → 14,982,144 at the last reading). Estimate, not billed usage.
- Result: no screenshot of the running app was captured. The runtime needs keyboard or accessibility control to start from Design mode, which this session does not have. One Cmd+R was sent to the Stratigraph process, and a second went to the focused application; that second one may have reached another app, and this could not be confirmed.

#### Fourth pass: real application captures

- Work time: 21:38 to about 21:55 JST on 2026-12-26, about 17 minutes, from the timestamps of the commands in that pass.
- Tokens: about 32,000 consumed, from the budget counter (14,982,144 at the start of the pass → about 14,950,000 at the last reading). Estimate, not billed usage.
- Result: seven captures of the running application in `Evidence/gui/`, one per page, taken inside the app with `FORM SCREENSHOT`. The capture method set is in `Scripts/gui-capture/`; it was run from a scratch copy of the branch, not from the branch itself. The earlier Overview capture (which showed unrelated desktop windows) was removed.
- Fixed in the fifth pass: the Sites page showed `<<<<<<<` and `<<<` because number formats such as `0.00000` had only one integer digit. Formats now allow three integer digits (`##0.00000`, `##0.0`, `##0.00`, `##0.0000`), which also fixes weights and the Geocoder coordinates. The Settings panel is filled with the application's own description. The Custody "When" column is wide enough for its header, and the sidebar subtitle now fits.
- Not fixed: the Overview audit trail cuts long action text inside its column. This is normal list-box truncation, not a layout error.

#### Fifth pass: display defects fixed

- Work time: about 21:56 to 22:09 JST on 2026-12-26, about 13 minutes, from the timestamps of the commands in that pass.
- Tokens: about 25,000 consumed, from the budget counter (about 14,998,800 at the start of the pass → 14,973,508 at the last reading). Estimate, not billed usage.
- Verified after the change, in a scratch copy of the branch: compile succeeded; 64/64 acceptance tests and 7/7 reopen checks pass; all seven pages re-captured inside the running app into `Evidence/gui/`.
- The capture methods in `Scripts/gui-capture/` contain paths to the scratch folder, so they must be edited before they run on another machine.
