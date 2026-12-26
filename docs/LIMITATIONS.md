# Limitations

- **Interface captured, not exercised.** All seven pages were captured as rendered (`Evidence/gui/`), but none were clicked or typed into. The acceptance tests call the services directly, not the forms.
- **Overview audit trail**: long action text is truncated inside its column (list-box truncation).
- **Site plan is schematic.** The plan is text-based: each trench is a bar whose length follows its area. There is no drawn plan with coordinates.
- **Stratigraphic explorer is a list.** The sequence is shown as text per trench, not as a Harris-matrix diagram.
- **No demonstration reset.** Only an idempotent seed exists; there is no reset facility.
- **Single-user.** Entity stamps guard against stale saves, but no multi-user conflict workflow was built or tested.
- **Open Library not used.** Crossref supplies literature references.
- **Documents**: the PDF renders the stored snapshot through the native print engine. Only one A4 layout is provided; no charts.
- **Preferences**: appearance (light/dark), start page and saved file location are stored outside the data file. Saved searches and dashboard configuration are not implemented.
- **Printed documents** use a fixed palette (Doc* forms) and do not follow the screen theme; this is by design but was not exported in dark mode.
- **Seeded external data** comes from recorded responses, so the seed is reproducible offline; live calls were only exercised by the network-free path in the tests (offline fallback), plus the manual captures recorded in Resources/fixtures.
