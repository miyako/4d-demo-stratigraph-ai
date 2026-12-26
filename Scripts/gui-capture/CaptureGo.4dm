#DECLARE($n : Integer)
ON ERR CALL("CaptureErr")
Form.go($n)
CaptureLog("went "+String($n))
