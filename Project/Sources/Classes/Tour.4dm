// Guided walkthrough. Each step opens a page and names what to look for, using the seeded records.
singleton Class constructor()

Function steps() : Collection
	return [\
		{page: 1; title: "1. The field season at a glance"; text: "Overview counts open trenches, contexts awaiting sign-off, registered finds and samples at the laboratory. Each number is computed from the records."}; \
		{page: 3; title: "2. Stratigraphic sequence"; text: "Select SU-104 in Northfield Ridge (NFR-T1). It is recorded but not signed off, so finds and samples cannot be taken from it yet. Sign off a context to lock its description."}; \
		{page: 3; title: "3. Refused relation"; text: "Try to add a relation that closes a loop: the sequence refuses it and names the existing path. Relations are kept acyclic by a graph check inside a transaction."}; \
		{page: 4; title: "4. Register a find and match its taxon"; text: "F-2026-0102 is a cattle rib matched to the GBIF backbone (Bos taurus). The match, its usage key and retrieval time are stored as a reference, not typed over."}; \
		{page: 4; title: "5. Literature references"; text: "F-2026-0101 carries two Crossref references, attached with their DOI and source. Search literature for a new term; with no network the app keeps the cached copy and says so."}; \
		{page: 5; title: "6. Chain of custody"; text: "SMP-2026-0003 went from collection to laboratory, analysis and archive. Each step is an appended event. Only the current holder can pass a sample on, and a repeated request is recognised."}; \
		{page: 6; title: "7. Reports and PDF"; text: "Issue an excavation report for Northfield Ridge, then export it to PDF. The PDF renders the stored snapshot, and its SHA-256 digest is printed on the last page."}; \
		{page: 7; title: "8. Appearance and start page"; text: "Switch to dark appearance and save. Preferences are stored outside the research records, so changing them never alters a context, find, sample or report."}]
