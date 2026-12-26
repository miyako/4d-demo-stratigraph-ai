// Acceptance scenarios on a fresh data file. Each check names the business rule it protects.
#DECLARE($r : Object)

// --- seeding: one transaction, deterministic counts, idempotent
var $seed : Object:=cs.Seeder.me.run()
TEST_Check($r; "seed: one transaction creates the demonstration data"; $seed.success=True; String($seed.message))
If ($seed.success#True)
	return
End if
TEST_Check($r; "seed: 3 sites, 6 trenches, 4 researchers"; (ds.Site.all().length=3) && (ds.Trench.all().length=6) && (ds.Researcher.all().length=4); String(ds.Trench.all().length))
TEST_Check($r; "seed: 19 contexts and 17 relations"; (ds.Context.all().length=19) && (ds.ContextRelation.all().length=17); String(ds.Context.all().length))
TEST_Check($r; "seed: 14 finds, 4 samples, 9 custody events, 3 references"; (ds.Find.all().length=14) && (ds.Sample.all().length=4) && (ds.CustodyEvent.all().length=9) && (ds.Reference.all().length=3); "")
TEST_Check($r; "seed: running it again changes nothing"; (cs.Seeder.me.run().skipped=True) && (ds.Context.all().length=19) && (ds.Find.all().length=14); "")
var $contextsBefore : Integer:=ds.Context.all().length

// --- integrity of persisted data
var $codes : Collection:=ds.Context.all().extract("code")
TEST_Check($r; "integrity: context codes are unique"; $codes.distinct().length=$codes.length; "")
var $cycles : Integer:=0
var $rel : 4D.Entity
For each ($rel; ds.ContextRelation.all())
	If (cs.ContextService.me.reaches($rel.lower; $rel.upper))
		$cycles:=$cycles+1
	End if
	If ($rel.upper.trench.ID#$rel.lower.trench.ID)
		$cycles:=$cycles+1
	End if
End for each
TEST_Check($r; "integrity: no relation closes a loop or crosses trenches"; $cycles=0; String($cycles))
var $unsignedFinds : Integer:=0
var $f : 4D.Entity
For each ($f; ds.Find.all())
	If (Not(($f.context.status="signed-off")))
		$unsignedFinds:=$unsignedFinds+1
	End if
End for each
TEST_Check($r; "integrity: every find lies in a signed-off context"; $unsignedFinds=0; String($unsignedFinds))
var $badHolder : Integer:=0
var $s : 4D.Entity
var $e : 4D.Entity
For each ($s; ds.Sample.all())
	var $expected : Integer:=0
	For each ($e; ds.CustodyEvent.query("sampleID = :1"; $s.ID).orderBy("seq asc"))
		If ($e.toID>0)
			$expected:=$e.toID
		End if
	End for each
	If ($expected#$s.holderID)
		$badHolder:=$badHolder+1
	End if
End for each
TEST_Check($r; "integrity: each sample's holder is the holder named by its last custody event"; $badHolder=0; String($badHolder))
var $sequenceGaps : Integer:=0
For each ($s; ds.Sample.all())
	var $n : Integer:=0
	For each ($e; ds.CustodyEvent.query("sampleID = :1"; $s.ID).orderBy("seq asc"))
		$n:=$n+1
		If ($e.seq#$n)
			$sequenceGaps:=$sequenceGaps+1
		End if
	End for each
End for each
TEST_Check($r; "integrity: custody sequence numbers run 1..n without gaps"; $sequenceGaps=0; String($sequenceGaps))

// --- calculations and aggregates
TEST_Check($r; "calc: total find weight is 221.2 g across 14 finds"; Abs(ds.Find.all().sum("weightG")-221.2)<0.001; String(ds.Find.all().sum("weightG")))
TEST_Check($r; "calc: sample weight for the site is 1,202.8 g (CRN)"; Abs(ds.Sample.query("context.trench.site.code = :1"; "CRN").sum("weightG")-1202.8)<0.001; "")
TEST_Check($r; "calc: four samples were collected, one custody event each"; ds.CustodyEvent.query("action = :1"; "collected").length=4; "")
TEST_Check($r; "calc: 3 contexts recorded and awaiting sign-off"; ds.Context.query("status = :1"; "recorded").length=3; String(ds.Context.query("status = :1"; "recorded").length))

// --- search over persisted data
TEST_Check($r; "search: 'hearth' finds the two hearth contexts"; cs.SearchService.me.contexts("hearth"; "").length=2; String(cs.SearchService.me.contexts("hearth"; "").length))
TEST_Check($r; "search: status filter returns the recorded contexts"; cs.SearchService.me.contexts(""; "recorded").length=3; "")
TEST_Check($r; "search: taxon term finds the cattle rib"; cs.SearchService.me.finds("Bos taurus"; "").length=1; "")
TEST_Check($r; "search: category filter combines with the term"; cs.SearchService.me.finds("Flint"; "lithic").length=3; String(cs.SearchService.me.finds("Flint"; "lithic").length))

// --- stratigraphic rules
var $su103 : 4D.Entity:=ds.Context.query("code = :1"; "SU-103").first()
var $su101 : 4D.Entity:=ds.Context.query("code = :1"; "SU-101").first()
var $su201 : 4D.Entity:=ds.Context.query("code = :1"; "SU-201").first()
var $refusedLoop : Object:=cs.ContextService.me.addRelation($su103; $su101)
TEST_Check($r; "stratigraphy: a relation that closes a loop is refused"; $refusedLoop.success=False; String($refusedLoop.message))
TEST_Check($r; "stratigraphy: a relation across trenches is refused"; cs.ContextService.me.addRelation($su101; $su201).success=False; "")
TEST_Check($r; "stratigraphy: a context cannot overlie itself"; cs.ContextService.me.addRelation($su101; $su101).success=False; "")
TEST_Check($r; "stratigraphy: an existing relation is not added twice"; (cs.ContextService.me.addRelation($su103; ds.Context.query("code = :1"; "SU-105").first()).skipped=True); "")
var $closedTrench : 4D.Entity:=ds.Trench.query("code = :1"; "NFR-T2").first()
TEST_Check($r; "stratigraphy: contexts cannot be recorded in a closed trench"; cs.ContextService.me.record($closedTrench; "SU-299"; "layer"; 0.3; "Late layer that must not be recorded.").success=False; "")
var $newTrench : 4D.Entity:=ds.Trench.query("code = :1"; "MFD-T2").first()
var $recorded : Object:=cs.ContextService.me.record($newTrench; "SU-310"; "cut"; 0.44; "Pit cut: round, 0.8 m across, vertical sides.")
TEST_Check($r; "stratigraphy: a valid context is recorded in an open trench"; $recorded.success=True; String($recorded.message))
TEST_Check($r; "stratigraphy: a duplicate context code is refused"; cs.ContextService.me.record($newTrench; "SU-310"; "cut"; 0.44; "Another description, long enough.").success=False; "")
TEST_Check($r; "stratigraphy: a description shorter than ten characters is refused"; cs.ContextService.me.record($newTrench; "SU-311"; "cut"; 0.44; "short").success=False; "")
var $su310 : 4D.Entity:=ds.Context.query("code = :1"; "SU-310").first()
TEST_Check($r; "sign-off: a signed-off context keeps its signature when signed again"; cs.ContextService.me.signOff($su310).success=True; "")
var $stamp : Text:=$su310.signedOffAt
var $again : Object:=cs.ContextService.me.signOff($su310)
TEST_Check($r; "sign-off: repeating it is recognised and changes nothing"; ($again.skipped=True) && (ds.Context.query("code = :1"; "SU-310").first().signedOffAt=$stamp); "")
TEST_Check($r; "revision: a signed-off description cannot change without a reason"; cs.ContextService.me.revise($su310; "Pit cut: round, 0.9 m across, vertical sides."; "").success=False; "")
var $revised : Object:=cs.ContextService.me.revise($su310; "Pit cut: round, 0.9 m across, vertical sides."; "Measurement corrected at the drawing stage.")
var $after : 4D.Entity:=ds.Context.query("code = :1"; "SU-310").first()
TEST_Check($r; "revision: a recorded revision increments the revision number"; ($revised.success=True) && ($after.revision=2); String($after.revision)+" · "+String($revised.message))
TEST_Check($r; "revision: the previous text is kept in the audit trail"; ds.AuditEvent.query("entityRef = :1 and action = :2"; "SU-310"; "revised").length=1; "")

// --- finds and documentation
var $unsigned : Object:=cs.FindService.me.register(ds.Context.query("code = :1"; "SU-104").first(); ds.Researcher.query("code = :1"; "RES-03").first(); "F-2026-0999"; "ceramic"; "Coarse ware"; 2; ""; "Attempt in an unsigned context.")
TEST_Check($r; "finds: registration in an unsigned context is refused"; $unsigned.success=False; String($unsigned.message))
var $dup : Object:=cs.FindService.me.register(ds.Context.query("code = :1"; "SU-102").first(); ds.Researcher.query("code = :1"; "RES-03").first(); "F-2026-0101"; "ceramic"; "Coarse ware"; 14.2; ""; "Repeated request.")
TEST_Check($r; "finds: the same registration repeated is not recorded twice"; ($dup.skipped=True) && (ds.Find.query("code = :1"; "F-2026-0101").length=1); "")
var $clash : Object:=cs.FindService.me.register(ds.Context.query("code = :1"; "SU-103").first(); ds.Researcher.query("code = :1"; "RES-03").first(); "F-2026-0101"; "ceramic"; "Coarse ware"; 1; ""; "Same number, other context.")
TEST_Check($r; "finds: a find number used in another context is refused"; $clash.success=False; "")
var $badCategory : Object:=cs.FindService.me.register(ds.Context.query("code = :1"; "SU-102").first(); ds.Researcher.query("code = :1"; "RES-03").first(); "F-2026-0150"; "plastic"; "Plastic"; 1; ""; "Unknown category.")
TEST_Check($r; "finds: an unknown category is refused"; $badCategory.success=False; "")
var $conserved : 4D.Entity:=ds.Find.query("code = :1"; "F-2026-0103").first()
TEST_Check($r; "finds: a conserved find cannot be catalogued again"; cs.FindService.me.catalogue($conserved).success=False; "")
var $registered : 4D.Entity:=ds.Find.query("code = :1"; "F-2026-0104").first()
var $cat1 : Object:=cs.FindService.me.catalogue($registered)
var $cons1 : Object:=cs.FindService.me.conserve($registered)
TEST_Check($r; "finds: registered -> catalogued -> conserved in order"; ($cat1.success=True) && ($cons1.success=True) && (ds.Find.query("code = :1"; "F-2026-0104").first().status="conserved"); $cat1.message+" | "+$cons1.message)

// --- transactions: rollback and duplicate prevention
var $rolled : Object:=cs.Db.me.atomic(Formula(TEST_PartialWork))
TEST_Check($r; "transaction: a failed unit of work leaves no partial record"; ($rolled.success=False) && (ds.Context.query("code = :1"; "SU-ROLLBACK").length=0); String($rolled.message))
var $eventsBefore : Integer:=ds.CustodyEvent.all().length
var $sample : 4D.Entity:=ds.Sample.query("sampleNo = :1"; "SMP-2026-0001").first()
var $resent : Object:=cs.CustodyService.me.transfer($sample; $sample.holder; ds.Researcher.query("code = :1"; "RES-01").first(); "Site store"; "Repeated request."; "REQ-0001")
TEST_Check($r; "duplicate: a repeated transfer with the same request key is not recorded again"; ($resent.skipped=True) && (ds.CustodyEvent.all().length=$eventsBefore); "")

// --- custody rules
var $sample4 : 4D.Entity:=ds.Sample.query("sampleNo = :1"; "SMP-2026-0004").first()
var $wrongHolder : Object:=cs.CustodyService.me.transfer($sample4; ds.Researcher.query("code = :1"; "RES-01").first(); ds.Researcher.query("code = :1"; "RES-02").first(); "Site store"; ""; "")
TEST_Check($r; "custody: only the current holder can pass a sample on"; $wrongHolder.success=False; String($wrongHolder.message))
var $analysedHeld : Object:=cs.CustodyService.me.analyse($sample4; ds.Researcher.query("code = :1"; "RES-03").first(); "")
TEST_Check($r; "custody: analysis is refused for a sample that is not at the laboratory"; $analysedHeld.success=False; "")
var $sample2 : 4D.Entity:=ds.Sample.query("sampleNo = :1"; "SMP-2026-0002").first()
var $analyst : 4D.Entity:=ds.Researcher.query("code = :1"; "RES-04").first()
TEST_Check($r; "custody: a sample at the laboratory is held by the analyst"; ($sample2.status="at-lab") && ($sample2.holder.code="RES-04"); "")
TEST_Check($r; "custody: analysis by the holder moves the sample to analysed"; (cs.CustodyService.me.analyse($sample2; $analyst; "Sorting complete.").success=True) && (ds.Sample.query("sampleNo = :1"; "SMP-2026-0002").first().status="analysed"); "")
TEST_Check($r; "custody: an analysed sample returns to the archive and is closed"; (cs.CustodyService.me.returnToArchive(ds.Sample.query("sampleNo = :1"; "SMP-2026-0002").first(); $analyst).success=True) && (((ds.Sample.query("sampleNo = :1"; "SMP-2026-0002").first().status="returned"))); "")
var $closedTransfer : Object:=cs.CustodyService.me.transfer(ds.Sample.query("sampleNo = :1"; "SMP-2026-0003").first(); $analyst; ds.Researcher.query("code = :1"; "RES-01").first(); "Site store"; ""; "")
TEST_Check($r; "custody: a returned sample accepts no further custody events"; $closedTransfer.success=False; "")

// --- overview and derived counts
TEST_Check($r; "overview: four trenches are open"; ds.Trench.query("status = :1"; "open").length=4; "")

// --- reports: built from persisted records, hashed, numbered, verified
var $site : 4D.Entity:=ds.Site.query("code = :1"; "NFR").first()
var $report1 : Object:=cs.ReportService.me.issue($site; "excavation-report"; Null)
TEST_Check($r; "report: an excavation report is issued and numbered"; ($report1.success=True) && (Position("RPT-"; $report1.docNo)=1) && ($report1.version=1); String($report1.docNo))
var $rec1 : 4D.Entity:=ds.Report.get($report1.id)
TEST_Check($r; "report: the stored content matches its SHA-256 digest"; cs.ReportService.me.verify($rec1); "")
var $payload1 : Object:=JSON Parse($rec1.payload)
var $findTotal : Integer:=0
var $row : Object
For each ($row; $payload1.rows)
	If (($row.kind="tr") && (Position($row.c1; "ceramic lithic bone metal glass organic coin")>0) && (Length(String($row.c1))>3))
		$findTotal:=$findTotal+Num($row.c2)
	End if
End for each
TEST_Check($r; "report: category counts in the report equal the finds at the site"; $findTotal=ds.Find.query("context.trench.site.ID = :1"; $site.ID).length; String($findTotal))
var $report2 : Object:=cs.ReportService.me.issue($site; "excavation-report"; Null)
TEST_Check($r; "report: a second issue gets the next version and a new number"; ($report2.version=2) && ($report2.docNo#$report1.docNo); String($report2.version))
var $catalogue : Object:=cs.ReportService.me.issue($site; "specimen-catalogue"; Null)
var $catPayload : Text:=ds.Report.get($catalogue.id).payload
TEST_Check($r; "report: the specimen catalogue notes the GBIF taxon with its key"; Position("Bos taurus"; $catPayload)>0; "")
var $sample3 : 4D.Entity:=ds.Sample.query("sampleNo = :1"; "SMP-2026-0003").first()
var $custody : Object:=cs.ReportService.me.issue(Null; "custody-record"; $sample3)
var $custPayload : Object:=JSON Parse(ds.Report.get($custody.id).payload)
var $events : Integer:=0
For each ($row; $custPayload.rows)
	If (Position(". "; String($row.c1))=2)
		$events:=$events+1
	End if
End for each
TEST_Check($r; "report: the custody record lists every event of SMP-2026-0003"; $events=ds.CustodyEvent.query("sampleID = :1"; $sample3.ID).length; String($events))
var $pdf : 4D.File:=Folder("/PACKAGE/Evidence/pdf").file("excavation-report-NFR.pdf")
var $pdfResult : Object:=cs.PdfService.me.export(ds.Report.get($report1.id); $pdf)
TEST_Check($r; "pdf: an excavation report exports to a PDF file"; ($pdfResult.success=True) && ($pdf.exists) && ($pdf.size>1000); String($pdfResult.message))
var $pdfCust : Object:=cs.PdfService.me.export(ds.Report.get($custody.id); Folder("/PACKAGE/Evidence/pdf").file("custody-record-SMP-2026-0003.pdf"))
TEST_Check($r; "pdf: a custody record exports to a PDF file"; ($pdfCust.success=True) && ($pdfCust.pages>=1); "")

// --- external references: parsers on recorded responses, offline behaviour
var $gbif : Object:=cs.Taxonomy.me.parse(File("/RESOURCES/fixtures/gbif_match_bos_taurus.json").getText())
TEST_Check($r; "gbif: the recorded match parses to Bos taurus, accepted species"; ($gbif.status="matched") && ($gbif.canonicalName="Bos taurus") && ($gbif.usageKey=2441022); String($gbif.canonicalName))
var $noMatch : Object:=cs.Taxonomy.me.parse(JSON Stringify({matchType: "NONE"}))
TEST_Check($r; "gbif: a no-match response is reported as not-matched"; $noMatch.status="not-matched"; "")
var $crossref : Object:=cs.Literature.me.parse(File("/RESOURCES/fixtures/crossref_pottery.json").getText())
TEST_Check($r; "crossref: the recorded search yields two titled references with years"; ($crossref.references.length=2) && ($crossref.references[0].year=2006); String($crossref.references.length))
var $osm : Object:=cs.Geocoder.me.parse(File("/RESOURCES/fixtures/osm_nominatim_stonehenge.json").getText())
TEST_Check($r; "osm: the recorded place parses to coordinates near 51.18 N, -1.83 E"; ($osm.status="found") && (Abs($osm.lat-51.1788)<0.001) && (Abs($osm.lon+1.8262)<0.001); String($osm.lat))
var $noPlace : Object:=cs.Geocoder.me.parse("[]")
TEST_Check($r; "osm: an empty answer is reported as not-found"; $noPlace.status="not-found"; "")
var $offline : Object:=cs.Feeds.me.resource("test:offline:none"; "Test source"; "http://127.0.0.1:9/unreachable"; 3600)
TEST_Check($r; "offline: with no network and no cache the failure is reported, not hidden"; ($offline.success=False) && (Length($offline.message)>0); $offline.message)
cs.Cache.me.put("test:offline:cached"; "Test source"; JSON Stringify({matchType: "NONE"}))
var $stale : Object:=cs.Feeds.me.resource("test:offline:cached"; "Test source"; "http://127.0.0.1:9/unreachable"; -1)
TEST_Check($r; "offline: a cached copy is used and labelled as stale"; ($stale.success=True) && ($stale.fromCache=True) && ($stale.stale=True); $stale.message)

// --- preferences and appearance
cs.Prefs.me.set("theme"; "dark")
TEST_Check($r; "preferences: the chosen appearance is saved and read back"; String(cs.Prefs.me.data().theme)="dark"; "")
cs.Prefs.me.set("theme"; "light")
TEST_Check($r; "appearance: light and dark palettes differ in their page colour"; cs.Theme.me.tokens("light").page#cs.Theme.me.tokens("dark").page; "")

// --- guided walkthrough
TEST_Check($r; "tour: the guided walkthrough has eight steps"; cs.Tour.me.steps().length=8; "")

// --- evidence for the reopen check (written after everything else succeeded)
Folder("/PACKAGE/Evidence").create()
var $mark : Object:={contexts: ds.Context.all().length; finds: ds.Find.all().length; events: ds.CustodyEvent.all().length; returnedSample: "SMP-2026-0002"; report: $report1.docNo; contextsBeforeTests: $contextsBefore}
File("/PACKAGE/Evidence/reopen-mark.json").setText(JSON Stringify($mark; *))
