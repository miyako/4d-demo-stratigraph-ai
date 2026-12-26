#DECLARE($line : Text)
var $f : 4D.File:=File("/private/tmp/claude-501/s/328941103644/scratchpad/capture-log.txt"; fk posix path)
var $old : Text:=$f.exists ? $f.getText() : ""
$f.setText($old+$line+"\n")
