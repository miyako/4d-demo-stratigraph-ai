// Second launch on the same data file: what TEST_Run committed must still be there, unchanged.
var $report : Object:={results: []; failed: 0}
var $mark : Object:=JSON Parse(File("/PACKAGE/Evidence/reopen-mark.json").getText())
TEST_Check($report; "reopen: context count unchanged"; ds.Context.all().length=$mark.contexts; String(ds.Context.all().length))
TEST_Check($report; "reopen: find count unchanged"; ds.Find.all().length=$mark.finds; String(ds.Find.all().length))
TEST_Check($report; "reopen: custody event count unchanged"; ds.CustodyEvent.all().length=$mark.events; String(ds.CustodyEvent.all().length))
var $sample : 4D.Entity:=ds.Sample.query("sampleNo = :1"; $mark.returnedSample).first()
TEST_Check($report; "reopen: returned sample still returned and closed"; ($sample#Null) && ($sample.status="returned") && (($sample.status="returned") || ($sample.status="destroyed")); $mark.returnedSample)
var $rec : 4D.Entity:=ds.Report.query("docNo = :1"; $mark.report).first()
TEST_Check($report; "reopen: issued report still matches its digest"; ($rec#Null) && cs.ReportService.me.verify($rec); $mark.report)
TEST_Check($report; "reopen: a second seed run changes nothing"; cs.Seeder.me.run().skipped=True; "")
TEST_Check($report; "reopen: context count still unchanged after seeding"; ds.Context.all().length=$mark.contexts; "")
$report.total:=$report.results.length
$report.passed:=$report.total-$report.failed
File("/PACKAGE/Evidence/reopen-results.json").setText(JSON Stringify($report; *))
LOG EVENT(Into system standard outputs; "Stratigraph reopen: "+String($report.passed)+"/"+String($report.total)+" passed\n")
QUIT 4D(($report.failed=0) ? 0 : 1)
