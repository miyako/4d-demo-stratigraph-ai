// Outbound HTTP for the external reference services (GBIF, OpenStreetMap Nominatim, Crossref), using the
// built-in 4D HTTP client. Every call is a real request. A failure is returned, never hidden: callers decide
// whether a cached copy may be used, and no business rule depends on the answer.
property timeout : Integer
property userAgent : Text

singleton Class constructor()
	This.timeout:=15
	This.userAgent:="4D-Stratigraph-Demo/1.0 (desktop demonstration)"

// Returns {success; status; text; message}. text is the raw response body, cached as received.
Function fetch($url : Text) : Object
	var $request : 4D.HTTPRequest
	Try
		var $options : Object:={method: "GET"; dataType: "text"; timeout: This.timeout; headers: {}}
		$options.headers["User-Agent"]:=This.userAgent
		$options.headers["Accept"]:="application/json"
		$request:=4D.HTTPRequest.new($url; $options).wait(This.timeout+5)
		If ($request.response=Null)
			return {success: False; status: 0; text: ""; message: "No response from "+This.host($url)+"."}
		End if
		If ($request.response.status#200)
			return {success: False; status: $request.response.status; text: ""; message: "HTTP "+String($request.response.status)+" from "+This.host($url)+"."}
		End if
		return {success: True; status: 200; text: String($request.response.body); message: ""}
	Catch
		return {success: False; status: 0; text: ""; message: "Request to "+This.host($url)+" failed: "+Last errors[0].message}
	End try

Function host($url : Text) : Text
	var $parts : Collection:=Split string($url; "/")
	return ($parts.length>2) ? $parts[2] : $url

// Percent-encodes a query value (spaces and reserved characters).
Function encode($value : Text) : Text
	return Replace string(Replace string(Replace string(Replace string($value; "%"; "%25"); " "; "%20"); "&"; "%26"); "+"; "%2B")

// Cache-first resource read. Order: fresh cache, live request, stale cache (flagged), otherwise a failure
// that says so. The caller always learns which copy it was given and when it was retrieved.
Function resource($key : Text; $source : Text; $url : Text; $maxAgeSec : Integer) : Object
	var $cached : Object:=cs.Cache.me.get($key; $maxAgeSec)
	If ($cached#Null) && ($cached.fresh)
		return {success: True; text: $cached.text; retrievedAt: $cached.retrievedAt; fromCache: True; stale: False; source: $source; message: ""}
	End if
	var $response : Object:=This.fetch($url)
	If ($response.success)
		var $stamp : Text:=cs.Clock.me.stamp()
		cs.Cache.me.put($key; $source; $response.text)
		return {success: True; text: $response.text; retrievedAt: $stamp; fromCache: False; stale: False; source: $source; message: ""}
	End if
	If ($cached#Null)
		return {success: True; text: $cached.text; retrievedAt: $cached.retrievedAt; fromCache: True; stale: True; source: $source; message: "Live service unavailable ("+$response.message+"); showing the copy retrieved "+$cached.retrievedAt+"."}
	End if
	return {success: False; text: ""; source: $source; message: $response.message+" No cached copy exists yet, so nothing was added."}
