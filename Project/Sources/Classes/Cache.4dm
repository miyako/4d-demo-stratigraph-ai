// Response cache for external reference services. Each entry keeps the raw body, the source and the
// retrieval time, so that any figure shown to a user can be traced to where and when it was obtained.
singleton Class constructor()

// Returns Null when nothing is cached; otherwise {text; source; retrievedAt; ageSec; fresh}.
Function get($key : Text; $maxAgeSec : Integer) : Object
	var $row : 4D.Entity:=ds.ApiCache.query("cacheKey = :1"; $key).first()
	If ($row=Null)
		return Null
	End if
	var $age : Integer:=cs.Clock.me.ageSec($row.fetchedSec)
	return {text: $row.body; source: $row.source; retrievedAt: $row.retrievedAt; ageSec: $age; fresh: ($age<=$maxAgeSec)}

Function put($key : Text; $source : Text; $text : Text) : Object
	var $row : 4D.Entity:=ds.ApiCache.query("cacheKey = :1"; $key).first()
	If ($row=Null)
		$row:=ds.ApiCache.new()
		$row.cacheKey:=$key
	End if
	$row.source:=$source
	$row.retrievedAt:=cs.Clock.me.stamp()
	$row.fetchedSec:=cs.Clock.me.nowSec()
	$row.body:=$text
	return cs.Db.me.check($row.save(); "cache entry")
