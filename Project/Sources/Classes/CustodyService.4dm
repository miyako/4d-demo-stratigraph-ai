// Chain of custody for samples. A sample has one current holder and a status. Every collection, transfer,
// analysis and return is an appended CustodyEvent (never edited); the holder and status on the sample are the
// outcome of the latest event. Only the current holder may pass a sample on, so custody cannot be forged.
singleton Class constructor()

Function locations() : Collection
	return ["Site store"; "Laboratory"; "Archive"]

Function sampleKinds() : Collection
	return ["charcoal"; "soil flotation"; "pollen"; "sediment"; "bone collagen"]

// Collects a sample from a signed-off context in an open trench. The sample starts with the collector as holder.
Function collect($ctx : 4D.Entity; $collector : 4D.Entity; $kind : Text; $weight : Real) : Object
	return cs.Db.me.atomic(Formula(cs.CustodyService.me._collect($ctx; $collector; $kind; $weight)))

Function _collect($ctx : 4D.Entity; $collector : 4D.Entity; $kind : Text; $weight : Real) : Object
	If ($ctx=Null)
		return {success: False; message: "Choose the context the sample comes from."}
	End if
	If (Not(($ctx.status="signed-off")))
		return {success: False; message: $ctx.code+" is not signed off. Samples are taken only from signed-off contexts."}
	End if
	If (Not(($ctx.trench.status="open")))
		return {success: False; message: "Trench "+$ctx.trench.code+" is "+$ctx.trench.status+"; samples are taken only in open trenches."}
	End if
	If ($collector=Null)
		return {success: False; message: "Choose the researcher who collects the sample."}
	End if
	If (This.sampleKinds().indexOf($kind)<0)
		return {success: False; message: "Unknown sample kind '"+$kind+"'."}
	End if
	If ($weight<=0)
		return {success: False; message: "A sample needs a weight above zero."}
	End if
	var $s : 4D.Entity:=ds.Sample.new()
	$s.sampleNo:=cs.Db.me.nextCode("SMP")
	$s.context:=$ctx
	$s.kind:=$kind
	$s.status:="held"
	$s.holder:=$collector
	$s.weightG:=$weight
	$s.collectedAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($s.save(); "sample")
	If ($status.success#True)
		return $status
	End if
	var $r : Object:=This._event($s; "collected"; Null; $collector; "Site store"; "Collected from "+$ctx.code+"."; "")
	If ($r.success#True)
		return $r
	End if
	return {success: True; id: $s.ID; sampleNo: $s.sampleNo; message: $s.sampleNo+" collected from "+$ctx.code+" and held by "+$collector.name+"."}

// Passes a sample on. $toLab moves it to the laboratory (status at-lab). A repeated request with the same
// requestKey is recognised and not recorded twice.
Function transfer($sample : 4D.Entity; $actor : 4D.Entity; $to : 4D.Entity; $location : Text; $note : Text; $requestKey : Text) : Object
	return cs.Db.me.atomic(Formula(cs.CustodyService.me._transfer($sample; $actor; $to; $location; $note; $requestKey)))

Function _transfer($sample : 4D.Entity; $actor : 4D.Entity; $to : 4D.Entity; $location : Text; $note : Text; $requestKey : Text) : Object
	If ($sample#Null)
		$sample.reload()
	End if
	If ($sample=Null)
		return {success: False; message: "Select a sample to transfer."}
	End if
	If (Length($requestKey)>0) && (ds.CustodyEvent.query("requestKey = :1"; $requestKey).length>0)
		return {success: True; skipped: True; message: "This transfer was already recorded; nothing was repeated."}
	End if
	If ((($sample.status="returned") || ($sample.status="destroyed")))
		return {success: False; message: $sample.sampleNo+" is "+$sample.status+"; it accepts no further custody events."}
	End if
	If (This.locations().indexOf($location)<0)
		return {success: False; message: "Choose where the sample goes: site store, laboratory or archive."}
	End if
	If ($actor=Null) || ($to=Null)
		return {success: False; message: "Choose the researcher who passes the sample on and the one who receives it."}
	End if
	If ($sample.holderID#$actor.ID)
		return {success: False; message: "Refused: "+$sample.sampleNo+" is held by "+$sample.holder.name+", not by "+$actor.name+". Only the holder can pass it on."}
	End if
	If ($to.ID=$actor.ID)
		return {success: False; message: "The sample is already held by "+$actor.name+"."}
	End if
	$sample.holder:=$to
	$sample.status:=($location="Laboratory") ? "at-lab" : "held"
	var $status : Object:=cs.Db.me.check($sample.save(); "sample holder")
	If ($status.success#True)
		return $status
	End if
	var $r : Object:=This._event($sample; "transfer"; $actor; $to; $location; $note; $requestKey)
	If ($r.success#True)
		return $r
	End if
	return {success: True; message: $sample.sampleNo+" passed from "+$actor.name+" to "+$to.name+" ("+$location+")."}

// Records the laboratory analysis. Only a sample at the laboratory, held by the analyst, can be analysed.
Function analyse($sample : 4D.Entity; $analyst : 4D.Entity; $note : Text) : Object
	return cs.Db.me.atomic(Formula(cs.CustodyService.me._analyse($sample; $analyst; $note)))

Function _analyse($sample : 4D.Entity; $analyst : 4D.Entity; $note : Text) : Object
	If ($sample#Null)
		$sample.reload()
	End if
	If ($sample=Null)
		return {success: False; message: "Select a sample to analyse."}
	End if
	If ($sample.status="analysed")
		return {success: True; skipped: True; message: $sample.sampleNo+" was already analysed."}
	End if
	If ($sample.status#"at-lab")
		return {success: False; message: $sample.sampleNo+" is "+$sample.status+"; analysis is recorded only for samples at the laboratory."}
	End if
	If ($analyst=Null) || ($sample.holderID#$analyst.ID)
		return {success: False; message: "Only "+$sample.holder.name+", the current holder, can record the analysis."}
	End if
	$sample.status:="analysed"
	var $status : Object:=cs.Db.me.check($sample.save(); "sample status")
	If ($status.success#True)
		return $status
	End if
	var $r : Object:=This._event($sample; "analysed"; $analyst; $analyst; "Laboratory"; $note; "")
	If ($r.success#True)
		return $r
	End if
	return {success: True; message: $sample.sampleNo+" analysed; the result is recorded in the custody chain."}

// Returns an analysed sample to the archive; the sample is closed afterwards.
Function returnToArchive($sample : 4D.Entity; $holder : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.CustodyService.me._returnToArchive($sample; $holder)))

Function _returnToArchive($sample : 4D.Entity; $holder : 4D.Entity) : Object
	If ($sample#Null)
		$sample.reload()
	End if
	If ($sample=Null)
		return {success: False; message: "Select a sample to return."}
	End if
	If ($sample.status="returned")
		return {success: True; skipped: True; message: $sample.sampleNo+" is already in the archive."}
	End if
	If ($sample.status#"analysed")
		return {success: False; message: $sample.sampleNo+" is "+$sample.status+"; only analysed samples are returned to the archive."}
	End if
	If ($holder=Null) || ($sample.holderID#$holder.ID)
		return {success: False; message: "Only "+$sample.holder.name+", the current holder, can return the sample."}
	End if
	$sample.status:="returned"
	var $status : Object:=cs.Db.me.check($sample.save(); "sample status")
	If ($status.success#True)
		return $status
	End if
	var $r : Object:=This._event($sample; "returned"; $holder; Null; "Archive"; "Closed: archived with its results.")
	If ($r.success#True)
		return $r
	End if
	return {success: True; message: $sample.sampleNo+" returned to the archive. The sample is closed."}

// Appends one event with the next sequence number. Internal: assumes an open transaction.
Function _event($sample : 4D.Entity; $action : Text; $from : 4D.Entity; $to : 4D.Entity; $location : Text; $note : Text; $requestKey : Text) : Object
	var $e : 4D.Entity:=ds.CustodyEvent.new()
	$e.sample:=$sample
	$e.seq:=ds.CustodyEvent.query("sampleID = :1"; $sample.ID).length+1
	$e.action:=$action
	If ($from#Null)
		$e.fromHolder:=$from
	End if
	If ($to#Null)
		$e.toHolder:=$to
	End if
	$e.location:=$location
	$e.at:=cs.Clock.me.stamp()
	$e.requestKey:=$requestKey
	$e.note:=$note
	var $status : Object:=cs.Db.me.check($e.save(); "custody event")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Sample"; $sample.sampleNo; $action; $location+" · "+$note)
	return {success: True}

// The chain of custody as lines, oldest first.
Function chainText($sample : 4D.Entity) : Text
	var $lines : Collection:=[]
	var $e : 4D.Entity
	For each ($e; ds.CustodyEvent.query("sampleID = :1"; $sample.ID).orderBy("seq asc"))
		var $from : Text:=($e.fromHolder#Null) ? $e.fromHolder.name : "-"
		var $to : Text:=($e.toHolder#Null) ? $e.toHolder.name : "-"
		$lines.push(String($e.seq)+". "+$e.action+"  "+$from+" → "+$to+"  "+$e.location+"  "+$e.at)
	End for each
	return $lines.join(Char(Carriage return))
