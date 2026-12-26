// Deterministic acceptance tests on a fresh data file. See Scripts/test.sh.
var $report : Object:={results: []; failed: 0}
ON ERR CALL("TEST_OnError")
cs.Prefs.me.use(Folder(fk logs folder).file("test-preferences.json"))
TEST_Scenarios($report)
ON ERR CALL("")
$report.total:=$report.results.length
$report.passed:=$report.total-$report.failed
$report.version:=Application version
Folder("/PACKAGE/Evidence").create()
File("/PACKAGE/Evidence/test-results.json").setText(JSON Stringify($report; *))
LOG EVENT(Into system standard outputs; "Stratigraph tests: "+String($report.passed)+"/"+String($report.total)+" passed\n")
QUIT 4D(($report.failed=0) ? 0 : 1)
