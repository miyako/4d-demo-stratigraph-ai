// OpenStreetMap Nominatim geocoding for sites. The coordinates are a location aid, not survey data: the
// site keeps its surveyed grid position, and the OSM result is stored with its licence and retrieval time.
// Nominatim asks for at most one request per second; this application sends one per user action.
singleton Class constructor()

Function locate($query : Text) : Object
	var $clean : Text:=Trim($query)
	If (Length($clean)<3)
		return {success: False; status: "invalid"; message: "Enter a place name of at least three characters."}
	End if
	var $source : Text:="OpenStreetMap Nominatim (nominatim.openstreetmap.org)"
	var $r : Object:=cs.Feeds.me.resource("osm:search:"+Lowercase($clean); $source; "https://nominatim.openstreetmap.org/search?q="+cs.Feeds.me.encode($clean)+"&format=jsonv2&limit=1"; 30*86400)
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

// Pure parser. Returns {success; status: found|not-found; lat; lon; displayName; osmType; licence}.
Function parse($text : Text) : Object
	var $items : Collection:=JSON Parse($text)
	If (Value type($items)#Is collection)
		return {success: False; status: "unavailable"; message: "The OpenStreetMap response is not a list."}
	End if
	If ($items.length=0)
		return {success: True; status: "not-found"; message: "OpenStreetMap has no place with that name."}
	End if
	var $first : Object:=$items[0]
	return {success: True; status: "found"; lat: Num(String($first.lat)); lon: Num(String($first.lon)); displayName: String($first.display_name); osmType: String($first.osm_type); osmId: Num($first.osm_id); licence: String($first.licence); message: ""}

// Stores the OpenStreetMap location as a note on the site, with its licence and retrieval time. The surveyed
// grid coordinates of the site are never replaced by a web result.
Function attach($site : 4D.Entity; $result : Object) : Object
	return cs.Db.me.atomic(Formula(cs.Geocoder.me._attach($site; $result)))

Function _attach($site : 4D.Entity; $result : Object) : Object
	If ($site=Null) || ($result.status#"found")
		return {success: False; message: "No location to store."}
	End if
	$site.geoSource:="OpenStreetMap: "+$result.displayName+" ("+String($result.lat; "##0.0000")+", "+String($result.lon; "##0.0000")+"); licence "+$result.licence
	$site.geoRetrievedAt:=$result.retrievedAt
	var $status : Object:=cs.Db.me.check($site.save(); "site location")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Site"; $site.code; "located"; $site.geoSource)
	return {success: True; message: $site.code+" located: "+$result.displayName+"."}
