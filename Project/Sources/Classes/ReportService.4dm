// Field documentation. A report is built from persisted records at the moment it is issued, stored as an
// immutable snapshot (payload plus SHA-256 digest) and numbered per subject and kind. Reprints and PDFs render the
// snapshot, so later changes to the records never rewrite a report that was already issued.
singleton Class constructor()

Function kinds() : Collection
	return ["excavation-report"; "specimen-catalogue"; "custody-record"]

Function titleOf($kind : Text) : Text
	Case of
		: ($kind="excavation-report")
			return "Excavation report"
		: ($kind="specimen-catalogue")
			return "Specimen catalogue"
		: ($kind="custody-record")
			return "Sample chain-of-custody record"
		Else
			return $kind
	End case

// Issues a report for a site, or for a sample when $kind is custody-record.
Function issue($site : 4D.Entity; $kind : Text; $sample : 4D.Entity) : Object
	return cs.Db.me.atomic(Formula(cs.ReportService.me._issue($site; $kind; $sample)))

Function _issue($site : 4D.Entity; $kind : Text; $sample : 4D.Entity) : Object
	If (This.kinds().indexOf($kind)<0)
		return {success: False; message: "Unknown report kind '"+$kind+"'."}
	End if
	var $subject : Text
	var $subjectSite : 4D.Entity:=$site
	If ($kind="custody-record")
		If ($sample=Null)
			return {success: False; message: "Select a sample to issue its custody record."}
		End if
		$subject:=$sample.sampleNo
		$subjectSite:=$sample.context.trench.site
	Else
		If ($site=Null)
			return {success: False; message: "Choose the site the report covers."}
		End if
		$subject:=$site.code
	End if
	var $version : Integer:=ds.Report.query("kind = :1 and subject = :2"; $kind; $subject).length+1
	var $number : Text:=cs.Db.me.nextCode("RPT")
	var $doc : Object:=This.build($kind; $subjectSite; $sample; $number; $version)
	var $payload : Text:=JSON Stringify($doc)
	var $rec : 4D.Entity:=ds.Report.new()
	$rec.docNo:=$number
	$rec.kind:=$kind
	$rec.site:=$subjectSite
	$rec.subject:=$subject
	$rec.version:=$version
	$rec.issuedAt:=$doc.issuedAt
	$rec.payload:=$payload
	$rec.contentHash:=Generate digest($payload; SHA256 digest)
	var $status : Object:=cs.Db.me.check($rec.save(); "issued report")
	If ($status.success#True)
		return $status
	End if
	cs.Db.me.audit("Report"; $number; "issued"; This.titleOf($kind)+" v"+String($version)+" for "+$subject)
	return {success: True; id: $rec.ID; docNo: $number; version: $version; message: $number+" issued: "+This.titleOf($kind)+", "+$subject+", version "+String($version)+"."}

// True when the stored payload still matches the digest recorded at issue time.
Function verify($rec : 4D.Entity) : Boolean
	return (Generate digest($rec.payload; SHA256 digest)=$rec.contentHash)

// Content model: rows are {kind: h|th|tr|n; c1..c4}. The same model feeds the PDF renderer.
Function build($kind : Text; $site : 4D.Entity; $sample : 4D.Entity; $number : Text; $version : Integer) : Object
	var $subject : Text:=($kind="custody-record") ? $sample.sampleNo : $site.code
	var $doc : Object:={kind: $kind; title: This.titleOf($kind); number: $number; version: $version; issuedAt: cs.Clock.me.stamp(); subject: $subject; siteName: $site.name+" · "+$site.region; rows: []; notes: []; footer: "Stratigraph field documentation. Every figure is computed from persisted records at issue time."}
	Case of
		: ($kind="excavation-report")
			This._excavation($site; $doc)
		: ($kind="specimen-catalogue")
			This._catalogue($site; $doc)
		: ($kind="custody-record")
			This._custody($sample; $doc)
	End case
	return $doc

Function _excavation($site : 4D.Entity; $doc : Object)
	$doc.rows.push({kind: "h"; c1: "Trenches and sign-off"})
	$doc.rows.push({kind: "th"; c1: "Trench"; c2: "Label"; c3: "Status"; c4: "Contexts"})
	var $t : 4D.Entity
	For each ($t; $site.trenches.orderBy("code asc"))
		$doc.rows.push({kind: "tr"; c1: $t.code; c2: $t.label; c3: $t.status; c4: String($t.contexts.length)})
		var $signed : Integer:=$t.contexts.query("status = :1"; "signed-off").length
		$doc.rows.push({kind: "tr"; c1: "   signed off"; c2: String($signed)+" of "+String($t.contexts.length); c3: "relations"; c4: String(ds.ContextRelation.query("upper.trench.ID = :1"; $t.ID).length)})
	End for each
	$doc.rows.push({kind: "h"; c1: "Finds by category"})
	$doc.rows.push({kind: "th"; c1: "Category"; c2: "Finds"; c3: "Weight (g)"; c4: "Catalogued"})
	var $cat : Text
	For each ($cat; cs.FindService.me.categories())
		var $finds : 4D.EntitySelection:=ds.Find.query("context.trench.site.ID = :1 and category = :2"; $site.ID; $cat)
		If ($finds.length>0)
			$doc.rows.push({kind: "tr"; c1: $cat; c2: String($finds.length); c3: String($finds.sum("weightG"); "#,##0.0"); c4: String($finds.query("status # :1"; "registered").length)})
		End if
	End for each
	$doc.rows.push({kind: "h"; c1: "Samples and custody"})
	$doc.rows.push({kind: "th"; c1: "Status"; c2: "Samples"; c3: ""; c4: ""})
	var $st : Text
	For each ($st; New collection("held"; "at-lab"; "analysed"; "returned"))
		$doc.rows.push({kind: "tr"; c1: $st; c2: String(ds.Sample.query("context.trench.site.ID = :1 and status = :2"; $site.ID; $st).length); c3: ""; c4: ""})
	End for each
	$doc.notes.push({kind: "n"; c1: "Contexts are signed off by the site director; a signed-off description is locked and changes only through a recorded revision."})

Function _catalogue($site : 4D.Entity; $doc : Object)
	$doc.rows.push({kind: "h"; c1: "Registered finds"})
	$doc.rows.push({kind: "th"; c1: "Find"; c2: "Category · material"; c3: "Context"; c4: "Status"})
	var $finds : 4D.EntitySelection:=ds.Find.query("context.trench.site.ID = :1"; $site.ID).orderBy("code asc")
	var $f : 4D.Entity
	For each ($f; $finds)
		$doc.rows.push({kind: "tr"; c1: $f.code; c2: $f.category+" · "+$f.material; c3: $f.context.code; c4: $f.status})
	End for each
	For each ($f; $finds.query("gbifKey > 0"))
		$doc.notes.push({kind: "n"; c1: $f.code+": taxon "+$f.taxonName+" (GBIF usage key "+String($f.gbifKey)+"). Source: GBIF species match; retrieved when attached."})
	End for each

Function _custody($sample : 4D.Entity; $doc : Object)
	$doc.rows.push({kind: "h"; c1: "Sample"})
	$doc.rows.push({kind: "tr"; c1: "Sample number"; c2: $sample.sampleNo; c3: "Kind"; c4: $sample.kind})
	$doc.rows.push({kind: "tr"; c1: "Context"; c2: $sample.context.code; c3: "Weight (g)"; c4: String($sample.weightG; "##0.0")})
	$doc.rows.push({kind: "tr"; c1: "Current holder"; c2: $sample.holder.name; c3: "Status"; c4: $sample.status})
	$doc.rows.push({kind: "h"; c1: "Custody events (appended, never edited)"})
	$doc.rows.push({kind: "th"; c1: "Event"; c2: "From"; c3: "To"; c4: "When"})
	var $e : 4D.Entity
	For each ($e; ds.CustodyEvent.query("sampleID = :1"; $sample.ID).orderBy("seq asc"))
		$doc.rows.push({kind: "tr"; c1: String($e.seq)+". "+$e.action+" · "+$e.location; c2: ($e.fromHolder#Null) ? $e.fromHolder.name : "-"; c3: ($e.toHolder#Null) ? $e.toHolder.name : "-"; c4: $e.at})
	End for each
	$doc.notes.push({kind: "n"; c1: "The holder and status above are the outcome of the last event in this chain."})
