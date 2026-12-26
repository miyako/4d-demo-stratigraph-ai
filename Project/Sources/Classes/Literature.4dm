// Crossref works search for research references attached to finds. Only bibliographic metadata is kept
// (DOI, title, container, year); each reference records the source and the retrieval time.
singleton Class constructor()

Function search($query : Text; $rows : Integer) : Object
	var $clean : Text:=Trim($query)
	If (Length($clean)<3)
		return {success: False; status: "invalid"; references: []; message: "Enter at least three characters to search the literature."}
	End if
	var $source : Text:="Crossref works (api.crossref.org)"
	var $url : Text:="https://api.crossref.org/works?query.bibliographic="+cs.Feeds.me.encode($clean)+"&rows="+String($rows)+"&select=DOI,title,container-title,published-print,URL"
	var $r : Object:=cs.Feeds.me.resource("crossref:"+Lowercase($clean)+":"+String($rows); $source; $url; 7*86400)
	If ($r.success#True)
		return {success: False; status: "unavailable"; references: []; source: $source; message: $r.message}
	End if
	var $result : Object:=This.parse($r.text)
	$result.source:=$source
	$result.retrievedAt:=$r.retrievedAt
	$result.fromCache:=$r.fromCache
	$result.stale:=$r.stale
	$result.message:=$r.message
	return $result

// Pure parser. Returns {success; status: found|none; references: [{externalId; title; year; container}]}.
Function parse($text : Text) : Object
	var $body : Object:=JSON Parse($text)
	If (Value type($body)#Is object) || (Value type($body.message)#Is object)
		return {success: False; status: "unavailable"; references: []; message: "The Crossref response has no message object."}
	End if
	var $refs : Collection:=[]
	var $item : Object
	var $items : Collection:=(Value type($body.message.items)=Is collection) ? $body.message.items : []
	For each ($item; $items)
		var $title : Text:=(Value type($item.title)=Is collection) ? String($item.title[0]) : ""
		If (Length($title)>0)
			var $year : Integer:=0
			If (Value type($item["published-print"])=Is object)
				var $parts : Collection:=$item["published-print"]["date-parts"]
				If (Value type($parts)=Is collection) && ($parts.length>0) && (Value type($parts[0])=Is collection) && ($parts[0].length>0)
					$year:=Num($parts[0][0])
				End if
			End if
			var $container : Text:=(Value type($item["container-title"])=Is collection) ? String($item["container-title"][0]) : ""
			$refs.push({externalId: "doi:"+String($item.DOI); title: $title; year: $year; container: $container})
		End if
	End for each
	return {success: True; status: ($refs.length>0) ? "found" : "none"; references: $refs; message: ""}
