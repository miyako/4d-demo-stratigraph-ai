# External references

All calls use the built-in 4D HTTP client (`4D.HTTPRequest`) through `cs.Feeds`. Every response is cached in `ApiCache` with its source and retrieval time. A failed live call falls back to a cached copy, which is labelled as stale; with no cache the failure is shown and nothing is added to the records.

| Service | Use in the app | Endpoint | Cache lifetime | Parser (pure, tested) |
|---|---|---|---|---|
| GBIF species match | match a find's taxon to the backbone (usage key stored on the find) | `api.gbif.org/v1/species/match?name=` | 30 days | `cs.Taxonomy.parse` |
| OpenStreetMap Nominatim | locate a site (note stored with licence; surveyed coordinates are not replaced) | `nominatim.openstreetmap.org/search?format=jsonv2&limit=1` | 30 days | `cs.Geocoder.parse` |
| Crossref works | literature references for a find (DOI, title, year) | `api.crossref.org/works?query.bibliographic=&rows=` | 7 days | `cs.Literature.parse` |

Open Library was considered and not implemented; Crossref covers the literature need.

Recorded responses used by the seed and the parser tests are in `Resources/fixtures/` (captured from the live services; the seed labels them as recorded responses). Nominatim asks for at most one request per second; the app makes one request per user action.
