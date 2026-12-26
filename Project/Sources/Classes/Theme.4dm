// Every screen colour comes from here. Printed documents keep their own fixed palette (see Doc* forms).
singleton Class constructor()

Function names() : Collection
	return ["light"; "dark"]

// Design tokens: a mineral palette (ochre accent, slate ink, trench-section neutrals).
Function tokens($theme : Text) : Object
	var $t : Object:={accent: "#A9552C"; accentText: "#FFFFFF"; side: "#24302B"; sideText: "#F4EFE6"; sideMuted: "#A9B3AC"}
	If ($theme="dark")
		$t.page:="#161A18"
		$t.card:="#1F2622"
		$t.ink:="#EEE8DC"
		$t.muted:="#A3ADA6"
		$t.line:="#354039"
		$t.side:="#111714"
	Else
		$t.page:="#F3EFE7"
		$t.card:="#FFFFFF"
		$t.ink:="#1E2A26"
		$t.muted:="#66726D"
		$t.line:="#DDD6C8"
	End if
	$t.good:="#3C7D55"
	$t.warn:="#A8731A"
	$t.bad:="#B53F34"
	return $t
