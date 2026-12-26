// Finds registration and lifecycle. A find belongs to a recorded context in an open trench, has a unique
// find number, and moves registered -> catalogued -> conserved. External taxon matches and literature
// references are attached with their source and retrieval time, never typed over.
singleton Class constructor()

Function categories() : Collection
	return ["ceramic"; "lithic"; "bone"; "metal"; "glass"; "organic"; "coin"]

Function register($ctx : 4D.Entity; $researcher : 4D.Entity; $code : Text; $category : Text; $material : Text; $weight : Real; $taxon : Text; $description : Text) : Object
	return cs.Db.me.atomic(Formula(cs.FindService.me._register($ctx; $researcher; $code; $category; $material; $weight; $taxon; $description)))

Function _register($ctx : 4D.Entity; $researcher : 4D.Entity; $code : Text; $category : Text; $material : Text; $weight : Real; $taxon : Text; $description : Text) : Object
	If ($ctx=Null)
		return {success: False; message: "Choose the context in which the find was made."}
	End if
	If (Not(($ctx.trench.status="open")))
		return {success: False; message: "Trench "+$ctx.trench.code+" is "+$ctx.trench.status+"; finds are registered only in open trenches."}
	End if
	If (Not(($ctx.status="signed-off")))
		return {success: False; message: $ctx.code+" is not signed off yet. Sign off the context before registering its finds."}
	End if
	If ($researcher=Null)
		return {success: False; message: "Choose the researcher who registers the find."}
	End if
	var $code2 : Text:=Trim($code)
	If (Length($code2)=0)
		return {success: False; message: "A find needs a find number, for example F-2026-0101."}
	End if
	var $existing : 4D.Entity:=ds.Find.query("code = :1"; $code2).first()
	If ($existing#Null)
		If ($existing.contextID=$ctx.ID)
			return {success: True; skipped: True; id: $existing.ID; message: $code2+" is already registered: the operation was not repeated."}
		End if
		return {success: False; message: "Find number "+$code2+" is already used for another context."}
	End if
	If (This.categories().indexOf($category)<0)
		return {success: False; message: "Unknown find category '"+$category+"'."}
	End if
	If (Length(Trim($material))=0)
		return {success: False; message: "Record the material of the find."}
	End if
	If ($weight<0)
		return {success: False; message: "The weight cannot be negative."}
	End if
	var $find : 4D.Entity:=ds.Find.new()
	$find.code:=$code2
	$find.context:=$ctx
	$find.registeredBy:=$researcher
	$find.category:=$category
	$find.material:=Trim($material)
	$find.weightG:=$weight
	$find.taxonName:=Trim($taxon)
	$find.description:=Trim($description)
	$find.status:="registered"
	$find.registeredAt:=cs.Clock.me.stamp()
	var $status : Object:=cs.Db.me.check($find.save(); "find")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Find"; $code2; "registered"; $category+" "+$material+" from "+$ctx.code)
	return {success: True; id: $find.ID; message: "Find "+$code2+" registered in "+$ctx.code+"."}

Function catalogue($find : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.FindService.me._advance($find; "registered"; "catalogued")))

Function conserve($find : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.FindService.me._advance($find; "catalogued"; "conserved")))

Function _advance($find : 4D.Entity; $from : Text; $to : Text) : Object
	If ($find#Null)
		$find.reload()
	End if
	If ($find=Null)
		return {success: False; message: "Select a find."}
	End if
	If ($find.status=$to)
		return {success: True; skipped: True; message: $find.code+" is already "+$to+"."}
	End if
	If ($find.status#$from)
		return {success: False; message: $find.code+" is "+$find.status+"; it must be "+$from+" before it can be "+$to+"."}
	End if
	$find.status:=$to
	var $status : Object:=cs.Db.me.check($find.save(); "find status")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Find"; $find.code; $to; "Status "+$from+" to "+$to)
	return {success: True; message: $find.code+" is now "+$to+"."}

// Attaches a GBIF backbone match to the find (name, usageKey) and records it as a reference with provenance.
Function attachTaxon($find : 4D.Entity; $match : Object) : Object
	return cs.Db.me.atomic(Formula(cs.FindService.me._attachTaxon($find; $match)))

Function _attachTaxon($find : 4D.Entity; $match : Object) : Object
	If ($find#Null)
		$find.reload()
	End if
	If ($find=Null) || ($match.status#"matched")
		return {success: False; message: "No GBIF match to attach."}
	End if
	$find.taxonName:=$match.canonicalName
	$find.gbifKey:=$match.usageKey
	var $status : Object:=cs.Db.me.check($find.save(); "taxon")
	If ($status.success#True)
		return $status
	End if
	var $ref : Object:={source: "GBIF"; externalId: "gbif:"+String($match.usageKey); title: $match.canonicalName+" ("+$match.rank+", "+$match.acceptance+")"; year: 0; retrievedAt: $match.retrievedAt}
	This._addReference($find; $ref)
	cs.Db.me.audit("Find"; $find.code; "taxon"; $match.canonicalName+" from GBIF, key "+String($match.usageKey))
	return {success: True; message: $find.code+" matched to "+$match.canonicalName+" (GBIF key "+String($match.usageKey)+")."}

// Adds a literature or taxonomy reference once per external identifier.
Function attachReference($find : 4D.Entity; $ref : Object) : Object
	return cs.Db.me.atomic(Formula(cs.FindService.me._attachReference($find; $ref)))

Function _attachReference($find : 4D.Entity; $ref : Object) : Object
	If ($find=Null)
		return {success: False; message: "Select a find first."}
	End if
	If (ds.Reference.query("findID = :1 and externalId = :2"; $find.ID; String($ref.externalId)).length>0)
		return {success: True; skipped: True; message: "That reference is already attached to "+$find.code+"."}
	End if
	return This._addReference($find; $ref)

Function _addReference($find : 4D.Entity; $ref : Object) : Object
	var $row : 4D.Entity:=ds.Reference.new()
	$row.find:=$find
	$row.source:=String($ref.source)
	$row.externalId:=String($ref.externalId)
	$row.title:=String($ref.title)
	$row.year:=Num($ref.year)
	$row.retrievedAt:=String($ref.retrievedAt)
	var $status : Object:=cs.Db.me.check($row.save(); "reference")
	If ($status.success#True)
		return $status
	End if
	return {success: True; message: "Reference attached to "+$find.code+"."}
