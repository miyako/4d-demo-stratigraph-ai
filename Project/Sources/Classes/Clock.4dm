// Application clock. Business timestamps are stored as text (ISO-like) for display and as whole seconds
// since 1 Jan 2000 for age comparisons. The seeder and the tests freeze the clock so results are deterministic.
property frozen : Text

singleton Class constructor()
	This.frozen:=""

Function freeze($stamp : Text)
	This.frozen:=$stamp

Function unfreeze()
	This.frozen:=""

Function stamp() : Text
	If (This.frozen#"")
		return This.frozen
	End if
	return cs.Clock.me.isoDate(Current date)+"T"+Time string(Current time)

Function day() : Date
	If (This.frozen#"")
		return Add to date(!00-00-00!; Num(Substring(This.frozen; 1; 4)); Num(Substring(This.frozen; 6; 2)); Num(Substring(This.frozen; 9; 2)))
	End if
	return Current date

Function nowSec() : Integer
	If (This.frozen#"")
		return ((This.day()-!2000-01-01!)*86400)
	End if
	return ((Current date-!2000-01-01!)*86400)+Num(Current time)

Function ageSec($fetchedSec : Integer) : Integer
	return This.nowSec()-$fetchedSec

Function isoDate($d : Date) : Text
	return String(Year of($d); "0000")+"-"+String(Month of($d); "00")+"-"+String(Day of($d); "00")
