// Verification-only: walks the seven pages of the running Shell window and saves each one.
ON ERR CALL("CaptureErr")
var $w : Integer:=Storage.capture.window
CaptureLog("run window "+String($w))
var $n : Integer
DELAY PROCESS(Current process; 180)
For ($n; 1; 7)
	CaptureLog("page "+String($n))
	CALL FORM($w; "CaptureGo"; $n)
	DELAY PROCESS(Current process; 90)
	CALL FORM($w; "CaptureSnap"; $n)
End for
CALL FORM($w; "CaptureQuit")
CaptureLog("run done")
