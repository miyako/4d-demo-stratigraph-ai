// Persistence helpers. Every business operation runs through atomic(): when the work returns
// success=False or raises, the whole transaction is cancelled and no partial data remains.
singleton Class constructor()

// $work is a 4D.Function returning {success; message; ...}. Services expose a public wrapper that
// calls atomic(), and an internal _operation that assumes an open transaction.
Function atomic($work : 4D.Function) : Object
	var $result : Object:={success: False; message: "No outcome"}
	ds.startTransaction()
	Try
		$result:=$work.call()
		If ($result=Null)
			$result:={success: False; message: "The operation returned no outcome."}
		End if
		If ($result.success=True)
			ds.validateTransaction()
		Else
			ds.cancelTransaction()
		End if
	Catch
		ds.cancelTransaction()
		$result:={success: False; message: "Database error: "+Last errors[0].message}
	End try
	return $result

// Turns a save outcome into a service result. Use inside atomic() work.
Function check($status : Object; $what : Text) : Object
	If ($status.success=True)
		return {success: True}
	End if
	return {success: False; message: "Could not save "+$what+": "+String($status.statusText)}

// Next value of a named counter, e.g. "DOC" → 1, 2, 3 (used inside a transaction).
Function nextNumber($key : Text) : Integer
	var $counter : 4D.Entity:=ds.Counter.query("key = :1"; $key).first()
	If ($counter=Null)
		$counter:=ds.Counter.new()
		$counter.key:=$key
		$counter.value:=0
	End if
	$counter.value:=$counter.value+1
	var $status : Object:=$counter.save()
	If ($status.success#True)
		throw(1001; "Counter "+$key+" could not be saved: "+String($status.statusText))
	End if
	return $counter.value

// A business code such as DOC-2026-0031.
Function nextCode($prefix : Text) : Text
	return $prefix+"-"+String(Year of(cs.Clock.me.day()); "0000")+"-"+String(This.nextNumber($prefix); "0000")

// Append-only audit trail. Corrections are new events; history is never rewritten.
Function audit($entity : Text; $ref : Text; $action : Text; $detail : Text) : Object
	var $event : 4D.Entity:=ds.AuditEvent.new()
	$event.entity:=$entity
	$event.entityRef:=$ref
	$event.action:=$action
	$event.detail:=$detail
	$event.at:=cs.Clock.me.stamp()
	return This.check($event.save(); "audit event")
