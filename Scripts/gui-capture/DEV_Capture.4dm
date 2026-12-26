// Verification-only (scratch copy, never committed): opens the Shell window like APP_Start and saves a
// FORM SCREENSHOT of each page to the output folder.
ON ERR CALL("CaptureErr")
CaptureLog("start")
var $result : Object:=cs.Seeder.me.run()
If (Not($result.success))
	return
End if
var $window : Integer:=Open form window("Shell"; Plain form window; Horizontally centered; Vertically centered)
Use(Storage)
	Storage.capture:=New shared object("window"; $window; "dir"; "/private/tmp/claude-501/s/328941103644/scratchpad/gui-fix/")
End use
Folder("/private/tmp/claude-501/s/328941103644/scratchpad/gui-shots").create()
var $pid : Integer:=New process("CaptureRun"; 0; "CaptureRun"; *)
DIALOG("Shell"; cs.Shell.new())
CaptureLog("dialog closed")
CLOSE WINDOW($window)
