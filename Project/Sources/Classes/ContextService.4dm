// Stratigraphic recording. A context is recorded in an open trench, described, and signed off by the
// supervisor. "Overlies" relations form the stratigraphic sequence; they must never contain a cycle.
// Every public function is one transaction: it either completes entirely or changes nothing.
singleton Class constructor()

Function kinds() : Collection
	return ["layer"; "cut"; "fill"; "structure"; "surface"; "natural"]

Function record($trench : 4D.Entity; $code : Text; $kind : Text; $depth : Real; $description : Text) : Object
	return cs.Db.me.atomic(Formula(cs.ContextService.me._record($trench; $code; $kind; $depth; $description)))

Function _record($trench : 4D.Entity; $code : Text; $kind : Text; $depth : Real; $description : Text) : Object
	If ($trench=Null)
		return {success: False; message: "Choose the trench in which the context was recorded."}
	End if
	If (Not(($trench.status="open")))
		return {success: False; message: "Trench "+$trench.code+" is "+$trench.status+". Contexts can only be recorded in an open trench."}
	End if
	var $code2 : Text:=Trim($code)
	If (Length($code2)=0)
		return {success: False; message: "A context needs a code, for example SU-215."}
	End if
	If (This.kinds().indexOf($kind)<0)
		return {success: False; message: "Unknown context kind '"+$kind+"'."}
	End if
	If (ds.Context.query("code = :1"; $code2).length>0)
		return {success: False; message: "Context "+$code2+" already exists. Each context code is used once."}
	End if
	If (Length(Trim($description))<10)
		return {success: False; message: "Describe the context in at least ten characters before recording it."}
	End if
	If ($depth<0)
		return {success: False; message: "Depth below datum cannot be negative."}
	End if
	var $ctx : 4D.Entity:=ds.Context.new()
	$ctx.trench:=$trench
	$ctx.code:=$code2
	$ctx.kind:=$kind
	$ctx.depth:=$depth
	$ctx.description:=Trim($description)
	$ctx.status:="recorded"
	$ctx.revision:=1
	$ctx.recordedAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($ctx.save(); "context")
	If ($status.success#True)
		return $status
	End if
	var $audit : Object:=cs.Db.me.audit("Context"; $code2; "recorded"; $kind+" in "+$trench.code)
	If ($audit.success#True)
		return $audit
	End if
	return {success: True; id: $ctx.ID; message: "Context "+$code2+" recorded in "+$trench.code+"."}

// Sign-off locks the description. Repeating the sign-off is harmless (skipped), so a double click cannot
// create a second signature.
Function signOff($ctx : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.ContextService.me._signOff($ctx)))

Function _signOff($ctx : 4D.Entity) : Object
	If ($ctx#Null)
		$ctx.reload()
	End if
	If ($ctx=Null)
		return {success: False; message: "Select a context to sign off."}
	End if
	If (($ctx.status="signed-off"))
		return {success: True; skipped: True; message: $ctx.code+" was already signed off."}
	End if
	If (Length(Trim(String($ctx.description)))<10)
		return {success: False; message: $ctx.code+" has no adequate description and cannot be signed off."}
	End if
	$ctx.status:="signed-off"
	$ctx.signedOffAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($ctx.save(); "sign-off")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Context"; $ctx.code; "signed-off"; "Description locked.")
	return {success: True; message: $ctx.code+" signed off. Its description is now locked."}

// Changes a description. Before sign-off the text is simply edited. After sign-off a reason is required and
// the previous text is kept in the audit trail, with the revision number incremented.
Function revise($ctx : 4D.Entity; $description : Text; $reason : Text) : Object
	return cs.Db.me.atomic(Formula(cs.ContextService.me._revise($ctx; $description; $reason)))

Function _revise($ctx : 4D.Entity; $description : Text; $reason : Text) : Object
	If ($ctx#Null)
		$ctx.reload()
	End if
	If ($ctx=Null)
		return {success: False; message: "Select a context to revise."}
	End if
	var $new : Text:=Trim($description)
	If (Length($new)<10)
		return {success: False; message: "A description needs at least ten characters."}
	End if
	If ($new=Trim(String($ctx.description)))
		return {success: True; skipped: True; message: "The description is unchanged."}
	End if
	var $old : Text:=String($ctx.description)
	If (($ctx.status="signed-off"))
		If (Length(Trim($reason))<5)
			return {success: False; message: $ctx.code+" is signed off. Give the reason for the revision (at least five characters)."}
		End if
		$ctx.revision:=$ctx.revision+1
		cs.Db.me.audit("Context"; $ctx.code; "revised"; "Revision "+String($ctx.revision)+". Reason: "+Trim($reason)+". Previous text: "+$old)
	End if
	$ctx.description:=$new
	var $status : Object:=cs.Db.me.check($ctx.save(); "description")
	If ($status.success#True)
		return $status
	End if
	If (Not(($ctx.status="signed-off")))
		cs.Db.me.audit("Context"; $ctx.code; "edited"; "Description edited before sign-off.")
	End if
	return {success: True; message: $ctx.code+" description saved (revision "+String($ctx.revision)+")."}

// Adds "upper overlies lower". Both contexts must be in the same trench, the pair must be new, and the
// relation must not close a loop in the sequence (lower may not already overlie upper).
Function addRelation($upper : 4D.Entity; $lower : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.ContextService.me._addRelation($upper; $lower)))

Function _addRelation($upper : 4D.Entity; $lower : 4D.Entity) : Object
	If (($upper=Null) || ($lower=Null))
		return {success: False; message: "Select the upper and the lower context."}
	End if
	If ($upper.ID=$lower.ID)
		return {success: False; message: "A context cannot overlie itself."}
	End if
	If ($upper.trench.ID#$lower.trench.ID)
		return {success: False; message: $upper.code+" and "+$lower.code+" are in different trenches; the sequence is kept per trench."}
	End if
	If (ds.ContextRelation.query("upperID = :1 and lowerID = :2"; $upper.ID; $lower.ID).length>0)
		return {success: True; skipped: True; message: $upper.code+" already overlies "+$lower.code+"."}
	End if
	If (This.reaches($lower; $upper))
		return {success: False; message: "Refused: "+$lower.code+" already lies above "+$upper.code+" through the existing sequence, so this relation would create a loop."}
	End if
	var $rel : 4D.Entity:=ds.ContextRelation.new()
	$rel.upper:=$upper
	$rel.lower:=$lower
	$rel.recordedAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($rel.save(); "relation")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("ContextRelation"; $upper.code+">"+$lower.code; "related"; $upper.code+" overlies "+$lower.code)
	return {success: True; message: $upper.code+" now overlies "+$lower.code+"."}

// True when $to can be reached from $from by following "overlies" relations downward.
Function reaches($from : 4D.Entity; $to : 4D.Entity) : Boolean
	var $frontier : Collection:=[$from.ID]
	var $seen : Collection:=[$from.ID]
	While ($frontier.length>0)
		var $id : Integer:=$frontier[0]
		$frontier.remove(0)
		If ($id=$to.ID)
			return True
		End if
		var $rel : 4D.Entity
		For each ($rel; ds.ContextRelation.query("upperID = :1"; $id))
			If ($seen.indexOf($rel.lowerID)<0)
				$seen.push($rel.lowerID)
				$frontier.push($rel.lowerID)
			End if
		End for each
	End while
	return False

// Plain-language relations of one context, used by the relation explorer.
Function relationsText($ctx : 4D.Entity) : Text
	var $text : Text:=""
	var $rel : 4D.Entity
	var $above : Collection:=[]
	var $below : Collection:=[]
	For each ($rel; ds.ContextRelation.query("lowerID = :1"; $ctx.ID))
		$above.push($rel.upper.code)
	End for each
	For each ($rel; ds.ContextRelation.query("upperID = :1"; $ctx.ID))
		$below.push($rel.lower.code)
	End for each
	$text:="Lies directly beneath: "+(($above.length>0) ? $above.join(", ") : "nothing recorded")+Char(Carriage return)
	$text:=$text+"Lies directly above: "+(($below.length>0) ? $below.join(", ") : "nothing recorded")+Char(Carriage return)
	return $text

// Sequence of a trench as text, from the top down, with the number of relations of each context.
Function sequenceText($trench : 4D.Entity) : Text
	var $lines : Collection:=[]
	var $ctx : 4D.Entity
	For each ($ctx; $trench.contexts.orderBy("depth asc"))
		$lines.push($ctx.code+"  "+$ctx.kind+"  "+String($ctx.depth; "##0.00")+" m  "+$ctx.status)
	End for each
	return $lines.join(Char(Carriage return))

// Every context, by code. Used by the contexts list.
Function contextsOrdered() : 4D.EntitySelection
	return ds.Context.all().orderBy("code asc")
