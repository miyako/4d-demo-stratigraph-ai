// GBIF backbone taxonomy: name matching for finds (fauna, flora). The GBIF usageKey is kept on the find as
// the external identifier, with the retrieval time in its reference record. Free and unauthenticated.
singleton Class constructor()

Function match($name : Text) : Object
	var $clean : Text:=Replace string($name; "  "; " ")
	If (Length($clean)<3)
		return {success: False; status: "invalid"; message: "Enter a taxon name of at least three characters."}
	End if
	var $source : Text:="GBIF species match (api.gbif.org)"
	var $r : Object:=cs.Feeds.me.resource("gbif:match:"+Lowercase($clean); $source; "https://api.gbif.org/v1/species/match?name="+cs.Feeds.me.encode($clean); 30*86400)
	If ($r.success#True)
		return {success: False; status: "unavailable"; source: $source; message: $r.message}
	End if
	var $result : Object:=This.parse($r.text)
	$result.source:=$source
	$result.retrievedAt:=$r.retrievedAt
	$result.fromCache:=$r.fromCache
	$result.stale:=$r.stale
	$result.message:=$r.message
	return $result

// Pure parser (used by tests with recorded responses). Returns {success; status: matched|not-matched; ...}.
Function parse($text : Text) : Object
	var $body : Object:=JSON Parse($text)
	If (Value type($body)#Is object)
		return {success: False; status: "unavailable"; message: "The GBIF response is not a JSON object."}
	End if
	If (String($body.matchType)="NONE") || (Num($body.usageKey)=0)
		return {success: True; status: "not-matched"; canonicalName: ""; message: "No GBIF backbone match."}
	End if
	return {success: True; status: "matched"; usageKey: Num($body.usageKey); canonicalName: String($body.canonicalName); rank: String($body.rank); acceptance: String($body.status); kingdom: String($body.kingdom); matchType: String($body.matchType); confidence: Num($body.confidence); message: ""}
