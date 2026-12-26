#DECLARE($n : Integer)
ON ERR CALL("CaptureErr")
var $pic : Picture
var $blob : Blob
FORM SCREENSHOT($pic)
PICTURE TO BLOB($pic; $blob; ".png")
var $file : 4D.File:=File(Storage.capture.dir+"page-"+String($n; "00")+".png"; fk posix path)
$file.setContent($blob)
CaptureLog("snap "+String($n)+" blob "+String(BLOB size($blob))+" exists "+String($file.exists))
