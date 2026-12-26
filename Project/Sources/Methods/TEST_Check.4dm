// Records one assertion. $r.results holds every outcome; failures are counted, never hidden.
#DECLARE($r : Object; $name : Text; $ok : Boolean; $detail : Text)
$r.results.push({name: $name; passed: $ok; detail: $detail})
If (Not($ok))
	$r.failed:=$r.failed+1
End if
