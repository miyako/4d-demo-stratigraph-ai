# 4d-demo-stratigraph-ai
## Featured site (Astro)

Source: [`site/`](site/). Build with `cd site && npm install && npm run build`; output is in `site/dist/`.

The page shows the Stratigraph domain on a synthetic, deterministic dataset in [`site/src/data/fieldbook.json`](site/src/data/fieldbook.json): site plan with trench status, stratigraphic relationships (above/below per context), a specimen catalogue, chain-of-custody trails and excavation reports.

Published as a private artifact: https://claude.ai/artifact/B1jG5d7VtbPwQgVaCUQ9tM

### Scope and limitations

- The brief and INSTRUCTIONS.md describe a native 4D desktop application. That application is **not** built in this pass. Only the Astro showcase site was produced.
- The site is static. It does not call GBIF, OpenStreetMap, Open Library or Crossref; those integrations are not implemented.
- No OpenRouter image or text generation was used, because the brief does not call for AI-generated graphics.
- No automated tests were written.

### Effort record

- Work time: about 20:05 to 20:10 JST on 2026-12-26 (measured from the first timestamp this session took; earlier setup time is not included).
- Tokens: about 96k of context budget consumed, as reported by the session's budget counter (15,000,000 → 14,903,558). This is an estimate, not billed usage.
