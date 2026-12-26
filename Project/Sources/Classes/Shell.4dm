// Controller of the application window. Business rules live in the services; this class gathers the user's choice,
// calls the services and reports the outcome in plain words. Every message says what happened and why.
property title; crumb; status; globalText; siteline; tourTitle; tourText; page; tourStep : Variant
property tile1; tile2; tile3; tile4; work; workItem; audit; auditItem; extText : Variant
property sites; site; trenches; trench; planText; siteInfo; geoMessage : Variant
property contexts; context; contextInfo; contextRelations; ddRelLower; ddCtxTrench; ctxCode; ddCtxKind; ctxDepth; ctxDesc; ctxReason; contextMessage : Variant
property findSearch; ddFindCategory; finds; find; findInfo; ddFContext; ddFResearcher; fCode; ddFCategory; fMaterial; fWeight; fTaxon; fDesc : Variant
property references; reference; findMessage : Variant
property samples; sample; custody; custodyEvent; sampleInfo; ddToResearcher; ddCustLocation; custNote; custodyMessage; chainText : Variant
property reports; report; ddReportKind; ddReportSite; reportInfo; reportMessage : Variant
property ddTheme; ddLanding; settingsMessage; aboutText : Variant

Class constructor()
	This.page:=1
	This.tourStep:=-1
	This.title:=""
	This.crumb:=""
	This.status:=""
	This.globalText:=""
	This.siteline:=""
	This.findSearch:=""
	This.tourTitle:=""
	This.tourText:=""
	This.tile1:="0"
	This.tile2:="0"
	This.tile3:="0"
	This.tile4:="0"
	This.work:=[]
	This.audit:=[]
	This.extText:=""
	This.sites:=[]
	This.trenches:=[]
	This.planText:=""
	This.siteInfo:=""
	This.geoMessage:=""
	This.contexts:=[]
	This.contextInfo:=""
	This.contextRelations:=""
	This.contextMessage:=""
	This.finds:=[]
	This.findInfo:=""
	This.findMessage:=""
	This.references:=[]
	This.samples:=[]
	This.custody:=[]
	This.sampleInfo:=""
	This.custodyMessage:=""
	This.chainText:=""
	This.reports:=[]
	This.reportInfo:=""
	This.reportMessage:=""
	This.settingsMessage:=""
	This.aboutText:="Stratigraph records sites, trenches, contexts, finds, samples with chain of custody, and issued documents.\r\rThe data file holds every record and the audit trail. Preferences (appearance, start page, saved file location) are stored in the user preferences folder.\r\rThe demonstration data is created once, in an empty data file only. An existing data file is never overwritten."

// --------------------------------------------------------------- events
Function onFormEvent($event : Object)
	var $name : Text:=String($event.objectName)
	Case of
		: ($event.code=On Load)
			This.start()
		: ($event.code=On Timer)
			SET TIMER(0)
		: ($event.code=On Close Box)
			CANCEL
		: ($event.code=On Clicked)
			This.clicked($name)
		: ($event.code=On Selection Change)
			This.selected($name)
		: ($event.code=On Double Clicked)
			This.opened($name)
	End case

Function start()
	var $prefs : Object:=cs.Prefs.me.data()
	This.ddTheme:=This.drop(cs.Theme.me.names(); String($prefs.theme))
	This.ddLanding:=This.drop(This.pageNames(); This.pageNames()[Num($prefs.landingPage)])
	This.siteline:="Field research · demo"
	This.applyTheme()
	This.reloadAll()
	This.go(Num($prefs.landingPage)+1)

Function pageNames() : Collection
	return ["Overview"; "Sites"; "Contexts"; "Finds"; "Custody"; "Reports"; "Settings"]

// Builds a drop-down value: the list, the selected index and its value.
Function drop($values : Collection; $current : Variant) : Object
	var $i : Integer:=$values.indexOf($current)
	$i:=($i<0) ? 0 : $i
	return {values: $values; index: $i; currentValue: ($values.length>0) ? $values[$i] : ""}

Function choice($drop : Object) : Text
	If ($drop=Null) || ($drop.index<0) || ($drop.index>=$drop.values.length)
		return ""
	End if
	return String($drop.values[$drop.index])

Function go($n : Integer)
	This.page:=$n
	FORM GOTO PAGE($n)
	This.title:=This.pageNames()[$n-1]
	This.crumb:="Stratigraph › "+This.pageNames()[$n-1]
	This.reloadPage()
	This.applyTheme()

Function reloadAll()
	This.reloadOverview()
	This.reloadSites()
	This.reloadContexts()
	This.reloadFinds()
	This.reloadCustody()
	This.reloadReports()

Function reloadPage()
	Case of
		: (This.page=1)
			This.reloadOverview()
		: (This.page=2)
			This.reloadSites()
		: (This.page=3)
			This.reloadContexts()
		: (This.page=4)
			This.reloadFinds()
		: (This.page=5)
			This.reloadCustody()
		: (This.page=6)
			This.reloadReports()
	End case

// --------------------------------------------------------------- navigation and actions
Function clicked($name : Text)
	Case of
		: (Position("nav_"; $name)=1)
			This.go(Num(Substring($name; 5)))
		: ($name="btn_tour")
			This.tour(0)
		: ($name="btn_tournext")
			This.tour(This.tourStep+1)
		: ($name="btn_tourback")
			This.tour(This.tourStep-1)
		: ($name="btn_tourend")
			This.tour(-1)
		: ($name="btn_global")
			This.globalSearch()
		: ($name="btn_signoff")
			This.signOff()
		: ($name="btn_addrel")
			This.addRelation()
		: ($name="btn_recordctx")
			This.recordContext()
		: ($name="btn_revise")
			This.reviseContext()
		: ($name="btn_findSearch")
			This.reloadFinds()
		: ($name="btn_register")
			This.registerFind()
		: ($name="btn_gbif")
			This.matchTaxon()
		: ($name="btn_crossref")
			This.searchLiterature()
		: ($name="btn_transfer")
			This.transferSample()
		: ($name="btn_analyse")
			This.analyseSample()
		: ($name="btn_return")
			This.returnSample()
		: ($name="btn_geocode")
			This.locateSite()
		: ($name="btn_issue")
			This.issueReport()
		: ($name="btn_pdf")
			This.exportPdf()
		: ($name="btn_savesettings")
			This.saveSettings()
	End case

Function selected($name : Text)
	Case of
		: ($name="lb_sites")
			This.reloadTrenches()
		: ($name="lb_contexts")
			This.showContext()
		: ($name="lb_finds")
			This.showFind()
		: ($name="lb_samples")
			This.showSample()
		: ($name="lb_reports")
			This.showReport()
		: ($name="lb_work")
			This.openWorkItem()
	End case

Function opened($name : Text)
	If ($name="lb_work")
		This.openWorkItem()
	End if

Function tour($step : Integer)
	var $steps : Collection:=cs.Tour.me.steps()
	If ($step<0) || ($step>=$steps.length)
		This.tourStep:=-1
		This.tourTitle:=""
		This.tourText:="Guided walkthrough ended. Press 'Guided walkthrough' to start again."
		return
	End if
	This.tourStep:=$step
	var $s : Object:=$steps[$step]
	This.tourTitle:=$s.title
	This.tourText:=$s.text
	This.go($s.page)

Function globalSearch()
	var $term : Text:=Trim(String(This.globalText))
	If (Length($term)<2)
		This.status:="Type at least two characters to search contexts, finds and samples."
		return
	End if
	var $rows : Collection:=cs.SearchService.me.global($term)
	This.findSearch:=$term
	This.status:=String($rows.length)+" matching records for '"+$term+"' (contexts, finds and samples; first 15 of each)."
	This.go(4)

Function openWorkItem()
	var $item : Object:=This.workItem
	If ($item=Null)
		return
	End if
	Case of
		: ($item.kind="Context")
			This.go(3)
		: ($item.kind="Trench")
			This.go(2)
		: ($item.kind="Sample")
			This.go(5)
		: ($item.kind="Find")
			This.go(4)
	End case

// --------------------------------------------------------------- overview
Function reloadOverview()
	This.tile1:=String(ds.Trench.query("status = :1"; "open").length)
	This.tile2:=String(ds.Context.query("status = :1"; "recorded").length)
	This.tile3:=String(ds.Find.query("status = :1"; "registered").length)
	This.tile4:=String(ds.Sample.query("status = :1"; "at-lab").length)
	var $rows : Collection:=[]
	var $c : 4D.Entity
	For each ($c; ds.Context.query("status = :1"; "recorded").orderBy("code asc"))
		$rows.push({id: $c.ID; kind: "Context"; reference: $c.code; state: "recorded in "+$c.trench.code+", awaiting sign-off"})
	End for each
	var $s : 4D.Entity
	For each ($s; ds.Sample.query("status = :1"; "at-lab").orderBy("sampleNo asc"))
		$rows.push({id: $s.ID; kind: "Sample"; reference: $s.sampleNo; state: "at the laboratory with "+$s.holder.name})
	End for each
	var $t : 4D.Entity
	For each ($t; ds.Trench.query("status = :1"; "open").orderBy("code asc"))
		If ($t.contexts.length=0)
			$rows.push({id: $t.ID; kind: "Trench"; reference: $t.code; state: "open, but no context has been recorded"})
		End if
	End for each
	var $f : 4D.Entity
	For each ($f; ds.Find.query("status = :1"; "registered").orderBy("code asc"))
		$rows.push({id: $f.ID; kind: "Find"; reference: $f.code; state: "registered, awaiting cataloguing ("+$f.category+")"})
	End for each
	This.work:=$rows
	var $log : Collection:=[]
	var $a : 4D.Entity
	var $n : Integer:=0
	For each ($a; ds.AuditEvent.all().orderBy("ID desc"))
		If ($n<14)
			$log.push({at: Substring($a.at; 1; 16); action: $a.entity+" "+$a.entityRef+" · "+$a.action})
		End if
		$n:=$n+1
	End for each
	This.audit:=$log
	This.extText:="External references (live when the network allows):\r"+"• GBIF backbone taxonomy: taxon match for finds.\r"+"• OpenStreetMap Nominatim: location of sites.\r"+"• Crossref: literature references for finds.\r\r"+"Responses are cached with their source and retrieval time (cached entries: "+String(ds.ApiCache.all().length)+"). If a service is unreachable the cached copy is shown and labelled; nothing is invented, and no research record depends on these services."
	This.extText:=Replace string(This.extText; "\r"; Char(Carriage return))

// --------------------------------------------------------------- sites and trenches
Function reloadSites()
	var $rows : Collection:=[]
	var $s : 4D.Entity
	For each ($s; ds.Site.all().orderBy("code asc"))
		$rows.push({id: $s.ID; code: $s.code; name: $s.name; region: $s.region; trenchCount: String($s.trenches.length); geoStatus: ($s.geoSource#"") ? $s.geoSource : "not located yet"})
	End for each
	This.sites:=$rows
	If (This.site=Null) && ($rows.length>0)
		This.site:=$rows[0]
	End if
	var $current : 4D.Entity:=This.currentSite()
	If ($current#Null)
		This.siteInfo:=This.siteText($current)
	End if
	This.reloadTrenches()

Function currentSite() : 4D.Entity
	If (This.site=Null)
		return Null
	End if
	return ds.Site.get(This.site.id)

Function reloadTrenches()
	var $site : 4D.Entity:=This.currentSite()
	var $rows : Collection:=[]
	var $plan : Text:=""
	If ($site=Null)
		This.trenches:=$rows
		This.planText:=""
		return
	End if
	var $t : 4D.Entity
	For each ($t; $site.trenches.orderBy("code asc"))
		$rows.push({id: $t.ID; code: $t.code; label: $t.label; status: $t.status; contextCount: String($t.contexts.length); sqm: String($t.sqm; "##0.0")})
		var $glyph : Text:="░"
		If ($t.status="open")
			$glyph:="█"
		Else
			If ($t.status="closed")
				$glyph:="▒"
			End if
		End if
		var $bar : Text:=""
		var $cell : Integer
		For ($cell; 1; Round($t.sqm/2; 0))
			$bar:=$bar+$glyph
		End for
		$plan:=$plan+$t.code+"  "+$bar+"  "+$t.status+"\r"
	End for each
	This.trenches:=$rows
	This.planText:=$site.code+" · "+$site.name+"   (bar length ∝ trench area; █ open, ▒ closed)\r\r"+$plan
	This.planText:=Replace string(This.planText; "\r"; Char(Carriage return))
	This.siteInfo:=This.siteText($site)

Function siteText($site : 4D.Entity) : Text
	var $finds : Integer:=ds.Find.query("context.trench.site.ID = :1"; $site.ID).length
	var $samples : Integer:=ds.Sample.query("context.trench.site.ID = :1"; $site.ID).length
	var $text : Text:=$site.name+" · "+$site.region+"\r"
	$text:=$text+"Surveyed reference point: "+String($site.lat; "##0.00000")+", "+String($site.lon; "##0.00000")+"\r"
	$text:=$text+"Contexts: "+String(ds.Context.query("trench.site.ID = :1"; $site.ID).length)+"   Finds: "+String($finds)+"   Samples: "+String($samples)+"\r\r"
	$text:=$text+"Location (OpenStreetMap): "+(($site.geoSource#"") ? $site.geoSource : "not yet located")
	return Replace string($text; "\r"; Char(Carriage return))

Function locateSite()
	var $site : 4D.Entity:=This.currentSite()
	If ($site=Null)
		This.geoMessage:="Select a site first."
		return
	End if
	var $result : Object:=cs.Geocoder.me.locate($site.name+", "+$site.region)
	If ($result.success#True)
		This.geoMessage:="Location service unavailable: "+$result.message
		return
	End if
	If ($result.status="not-found")
		This.geoMessage:="OpenStreetMap has no place named '"+$site.name+"'. The surveyed coordinates stay as recorded."
		return
	End if
	var $stored : Object:=cs.Geocoder.me.attach($site; $result)
	This.geoMessage:=$stored.message+"\r"+(($result.fromCache) ? "Shown from the cache (retrieved "+$result.retrievedAt+")." : "Retrieved live "+$result.retrievedAt+".")+(($result.stale) ? "\r"+$result.message : "")
	This.geoMessage:=Replace string(This.geoMessage; "\r"; Char(Carriage return))
	This.reloadSites()

// --------------------------------------------------------------- contexts
Function reloadContexts()
	var $rows : Collection:=[]
	var $c : 4D.Entity
	For each ($c; cs.ContextService.me.contextsOrdered())
		$rows.push({id: $c.ID; code: $c.code; kind: $c.kind; depth: String($c.depth; "##0.00"); status: $c.status; trench: $c.trench.code; revision: String($c.revision)})
	End for each
	This.contexts:=$rows
	This.ddCtxTrench:=This.drop(ds.Trench.all().orderBy("code asc").extract("code"); (This.ddCtxTrench#Null) ? This.choice(This.ddCtxTrench) : "")
	This.ddCtxKind:=This.drop(cs.ContextService.me.kinds(); "layer")
	This.showContext()

Function showContext()
	var $ctx : 4D.Entity:=This.currentContext()
	If ($ctx=Null)
		This.contextInfo:="Select a context to read its description, status and revisions."
		This.contextRelations:=""
		This.ddRelLower:=This.drop([]; "")
		return
	End if
	var $text : Text:=$ctx.code+" · "+$ctx.kind+" · depth "+String($ctx.depth; "##0.00")+" m\r"
	$text:=$text+"Trench "+$ctx.trench.code+" ("+$ctx.trench.status+")\r"
	$text:=$text+"Status: "+$ctx.status+((($ctx.status="signed-off")) ? "  ·  signed off "+$ctx.signedOffAt : "")+"\r"
	$text:=$text+"Revision "+String($ctx.revision)+"  ·  recorded "+$ctx.recordedAt+"\r\r"+$ctx.description+"\r\r"
	$text:=$text+"Finds: "+String($ctx.finds.length)+"   Samples: "+String($ctx.samples.length)
	This.contextInfo:=Replace string($text; "\r"; Char(Carriage return))
	This.contextRelations:=Replace string(cs.ContextService.me.relationsText($ctx)+"\r"+cs.ContextService.me.sequenceText($ctx.trench); "\r"; Char(Carriage return))
	var $lower : Collection:=[]
	var $other : 4D.Entity
	For each ($other; $ctx.trench.contexts.orderBy("code asc"))
		If ($other.ID#$ctx.ID)
			$lower.push($other.code)
		End if
	End for each
	This.ddRelLower:=This.drop($lower; ($lower.length>0) ? $lower[0] : "")

Function currentContext() : 4D.Entity
	If (This.context=Null)
		return Null
	End if
	return ds.Context.get(This.context.id)

Function signOff()
	var $ctx : 4D.Entity:=This.currentContext()
	var $r : Object:=cs.ContextService.me.signOff($ctx)
	This.contextMessage:=$r.message
	This.afterChange()

Function addRelation()
	var $upper : 4D.Entity:=This.currentContext()
	var $lowerCode : Text:=This.choice(This.ddRelLower)
	var $lower : 4D.Entity:=ds.Context.query("code = :1"; $lowerCode).first()
	var $r : Object:=cs.ContextService.me.addRelation($upper; $lower)
	This.contextMessage:=$r.message
	This.afterChange()

Function recordContext()
	var $trench : 4D.Entity:=ds.Trench.query("code = :1"; This.choice(This.ddCtxTrench)).first()
	var $r : Object:=cs.ContextService.me.record($trench; String(This.ctxCode); This.choice(This.ddCtxKind); Num(This.ctxDepth); String(This.ctxDesc))
	This.contextMessage:=$r.message
	This.afterChange()

Function reviseContext()
	var $r : Object:=cs.ContextService.me.revise(This.currentContext(); String(This.ctxDesc); String(This.ctxReason))
	This.contextMessage:=$r.message
	This.afterChange()

// After any change: refresh every list that can show the changed records.
Function afterChange()
	This.reloadAll()
	This.reloadPage()

// --------------------------------------------------------------- finds
Function reloadFinds()
	var $rows : Collection:=[]
	var $f : 4D.Entity
	For each ($f; cs.SearchService.me.finds(String(This.findSearch); This.choice(This.ddFindCategory)))
		$rows.push({id: $f.ID; code: $f.code; category: $f.category; material: $f.material; context: $f.context.code; status: $f.status})
	End for each
	This.finds:=$rows
	This.ddFindCategory:=This.drop(["All categories"].concat(cs.FindService.me.categories()); (This.ddFindCategory#Null) ? This.choice(This.ddFindCategory) : "All categories")
	This.ddFContext:=This.drop(ds.Context.query("trench.status = :1"; "open").orderBy("code asc").extract("code"); "")
	This.ddFResearcher:=This.drop(ds.Researcher.all().orderBy("name asc").extract("name"); "")
	This.ddFCategory:=This.drop(cs.FindService.me.categories(); "ceramic")
	This.showFind()

Function showFind()
	var $f : 4D.Entity:=This.currentFind()
	If ($f=Null)
		This.findInfo:="Select a find to read its record and attached references."
		This.references:=[]
		return
	End if
	var $text : Text:=$f.code+" · "+$f.category+" · "+$f.material+"\r"
	$text:=$text+"Context "+$f.context.code+" in "+$f.context.trench.code+"  ·  weight "+String($f.weightG; "##0.0")+" g\r"
	$text:=$text+"Registered by "+$f.registeredBy.name+" on "+$f.registeredAt+"\r"
	$text:=$text+"Status: "+$f.status+"\r"
	$text:=$text+"Taxon: "+(($f.taxonName#"") ? $f.taxonName : "none recorded")+(($f.gbifKey>0) ? " (GBIF key "+String($f.gbifKey)+")" : "")+"\r\r"
	$text:=$text+$f.description
	This.findInfo:=Replace string($text; "\r"; Char(Carriage return))
	var $rows : Collection:=[]
	var $ref : 4D.Entity
	For each ($ref; $f.references.orderBy("ID asc"))
		$rows.push({source: $ref.source; title: $ref.title; year: ($ref.year>0) ? String($ref.year) : "-"; retrievedAt: $ref.retrievedAt})
	End for each
	This.references:=$rows

Function currentFind() : 4D.Entity
	If (This.find=Null)
		return Null
	End if
	return ds.Find.get(This.find.id)

Function registerFind()
	var $ctx : 4D.Entity:=ds.Context.query("code = :1"; This.choice(This.ddFContext)).first()
	var $who : 4D.Entity:=ds.Researcher.query("name = :1"; This.choice(This.ddFResearcher)).first()
	var $r : Object:=cs.FindService.me.register($ctx; $who; String(This.fCode); This.choice(This.ddFCategory); String(This.fMaterial); Num(This.fWeight); String(This.fTaxon); String(This.fDesc))
	This.findMessage:=$r.message
	This.afterChange()

Function matchTaxon()
	var $f : 4D.Entity:=This.currentFind()
	If ($f=Null)
		This.findMessage:="Select the find to match."
		return
	End if
	var $name : Text:=($f.taxonName#"") ? $f.taxonName : Trim(String(This.fTaxon))
	var $match : Object:=cs.Taxonomy.me.match($name)
	If ($match.success#True)
		This.findMessage:="GBIF unavailable: "+$match.message
		return
	End if
	If ($match.status="not-matched")
		This.findMessage:="GBIF has no backbone match for '"+$name+"'."
		return
	End if
	var $r : Object:=cs.FindService.me.attachTaxon($f; $match)
	This.findMessage:=$r.message+(($match.fromCache) ? " Shown from cache, retrieved "+$match.retrievedAt+"." : " Retrieved live "+$match.retrievedAt+".")
	This.afterChange()

Function searchLiterature()
	var $f : 4D.Entity:=This.currentFind()
	If ($f=Null)
		This.findMessage:="Select the find to attach references to."
		return
	End if
	var $lit : Object:=cs.Literature.me.search($f.material+" "+$f.category; 3)
	If ($lit.success#True)
		This.findMessage:="Crossref unavailable: "+$lit.message
		return
	End if
	var $added : Integer:=0
	var $ref : Object
	For each ($ref; $lit.references)
		$ref.source:="Crossref"
		$ref.retrievedAt:=$lit.retrievedAt
		var $r : Object:=cs.FindService.me.attachReference($f; $ref)
		If ($r.success=True) && (Not(Bool($r.skipped)))
			$added:=$added+1
		End if
	End for each
	This.findMessage:=String($added)+" reference(s) attached from Crossref ("+String($lit.references.length)+" found; source and retrieval time kept)."+(($lit.fromCache) ? " Cached copy." : "")
	This.afterChange()

// --------------------------------------------------------------- custody
Function reloadCustody()
	var $rows : Collection:=[]
	var $s : 4D.Entity
	For each ($s; ds.Sample.all().orderBy("sampleNo asc"))
		$rows.push({id: $s.ID; sampleNo: $s.sampleNo; kind: $s.kind; status: $s.status; holder: $s.holder.name; context: $s.context.code})
	End for each
	This.samples:=$rows
	var $people : Collection:=ds.Researcher.all().orderBy("name asc").extract("name")
	This.ddToResearcher:=This.drop($people; (This.ddToResearcher#Null) ? This.choice(This.ddToResearcher) : "")
	This.ddCustLocation:=This.drop(cs.CustodyService.me.locations(); "Laboratory")
	This.ddReportKind:=This.drop(cs.ReportService.me.kinds(); "excavation-report")
	This.ddReportSite:=This.drop(ds.Site.all().orderBy("code asc").extract("code"); "NFR")
	This.showSample()

Function showSample()
	var $s : 4D.Entity:=This.currentSample()
	If ($s=Null)
		This.sampleInfo:="Select a sample to read its custody chain."
		This.custody:=[]
		This.chainText:=""
		return
	End if
	var $text : Text:=$s.sampleNo+" · "+$s.kind+" · "+String($s.weightG; "##0.0")+" g\r"
	$text:=$text+"From context "+$s.context.code+" in "+$s.context.trench.code+"\r"
	$text:=$text+"Current holder: "+$s.holder.name+"  ·  status "+$s.status+"\r"
	$text:=$text+"Collected "+$s.collectedAt
	This.sampleInfo:=Replace string($text; "\r"; Char(Carriage return))
	var $rows : Collection:=[]
	var $e : 4D.Entity
	For each ($e; $s.custody.orderBy("seq asc"))
		$rows.push({seq: String($e.seq); action: $e.action; from: ($e.fromHolder#Null) ? $e.fromHolder.name : "-"; to: ($e.toHolder#Null) ? $e.toHolder.name : "-"; location: $e.location; at: Substring($e.at; 1; 16)})
	End for each
	This.custody:=$rows
	This.chainText:="Chain of custody (append-only): "+String($rows.length)+" events. The holder above is the outcome of the last event."
	This.chainText:=This.chainText+Char(Carriage return)+cs.CustodyService.me.chainText($s)

Function currentSample() : 4D.Entity
	If (This.sample=Null)
		return Null
	End if
	return ds.Sample.get(This.sample.id)

Function transferSample()
	var $s : 4D.Entity:=This.currentSample()
	If ($s=Null)
		This.custodyMessage:="Select the sample to transfer."
		return
	End if
	var $to : 4D.Entity:=ds.Researcher.query("name = :1"; This.choice(This.ddToResearcher)).first()
	var $location : Text:=This.choice(This.ddCustLocation)
	var $key : Text:=$s.sampleNo+"-"+String($s.custody.length+1)+"-"+(($to#Null) ? $to.code : "none")+"-"+$location
	var $r : Object:=cs.CustodyService.me.transfer($s; $s.holder; $to; $location; String(This.custNote); $key)
	This.custodyMessage:=$r.message
	This.afterChange()

Function analyseSample()
	var $s : 4D.Entity:=This.currentSample()
	var $r : Object:=cs.CustodyService.me.analyse($s; (($s#Null) ? $s.holder : Null); String(This.custNote))
	This.custodyMessage:=$r.message
	This.afterChange()

Function returnSample()
	var $s : 4D.Entity:=This.currentSample()
	var $r : Object:=cs.CustodyService.me.returnToArchive($s; (($s#Null) ? $s.holder : Null))
	This.custodyMessage:=$r.message
	This.afterChange()

// --------------------------------------------------------------- reports
Function reloadReports()
	var $rows : Collection:=[]
	var $r : 4D.Entity
	For each ($r; ds.Report.all().orderBy("docNo asc"))
		$rows.push({id: $r.ID; docNo: $r.docNo; kind: $r.kind; site: $r.subject; version: String($r.version); issuedAt: Substring($r.issuedAt; 1; 16); hash: Substring($r.contentHash; 1; 16)+"…"})
	End for each
	This.reports:=$rows
	This.showReport()

Function showReport()
	var $r : 4D.Entity:=This.currentReport()
	If ($r=Null)
		This.reportInfo:="Issue a report, or select an issued one to read it. Reports are immutable snapshots."
		return
	End if
	var $integrity : Text:=cs.ReportService.me.verify($r) ? "Integrity: the stored content matches its SHA-256 digest." : "Integrity: MISMATCH; the stored content no longer matches its digest."
	This.reportInfo:=$integrity+"\r\r"+cs.PdfService.me.preview($r)
	This.reportInfo:=Replace string(This.reportInfo; "\r"; Char(Carriage return))

Function currentReport() : 4D.Entity
	If (This.report=Null)
		return Null
	End if
	return ds.Report.get(This.report.id)

Function issueReport()
	var $kind : Text:=This.choice(This.ddReportKind)
	var $site : 4D.Entity:=ds.Site.query("code = :1"; This.choice(This.ddReportSite)).first()
	var $r : Object:=cs.ReportService.me.issue($site; $kind; This.currentSample())
	This.reportMessage:=$r.message
	This.reloadReports()
	This.reloadOverview()

Function exportPdf()
	var $r : 4D.Entity:=This.currentReport()
	If ($r=Null)
		This.reportMessage:="Select an issued report to export."
		return
	End if
	var $file : 4D.File:=Folder(fk documents folder).folder("Stratigraph Reports").file($r.docNo+".pdf")
	var $result : Object:=cs.PdfService.me.export($r; $file)
	This.reportMessage:=$result.success ? ("PDF written: "+$result.path+" ("+String($result.pages)+" pages, "+String($result.bytes)+" bytes).") : $result.message

// --------------------------------------------------------------- preferences and appearance
Function saveSettings()
	var $theme : Text:=This.choice(This.ddTheme)
	var $landing : Integer:=This.ddLanding.index
	cs.Prefs.me.set("theme"; $theme)
	cs.Prefs.me.set("landingPage"; $landing)
	This.settingsMessage:="Saved. Appearance: "+$theme+". Start page: "+This.pageNames()[$landing]+"."
	This.applyTheme()

Function applyTheme()
	var $t : Object:=cs.Theme.me.tokens(String(cs.Prefs.me.data().theme))
	ARRAY TEXT($names; 0)
	FORM GET OBJECTS($names)
	var $i : Integer
	For ($i; 1; Size of array($names))
		var $n : Text:=$names{$i}
		var $prefix : Text:=Substring($n; 1; Position("_"; $n))
		Case of
			: ($n="bg_page")
				OBJECT SET RGB COLORS(*; $n; $t.page; $t.page)
			: ($prefix="side_")
				OBJECT SET RGB COLORS(*; $n; $t.side; $t.side)
			: ($prefix="card_")
				OBJECT SET RGB COLORS(*; $n; $t.line; $t.card)
			: ($prefix="navbar_")
				OBJECT SET RGB COLORS(*; $n; $t.accent; $t.accent)
				OBJECT SET VISIBLE(*; $n; $n=("navbar_"+String(This.page)))
			: ($prefix="navt_")
				OBJECT SET RGB COLORS(*; $n; ($n=("navt_"+String(This.page))) ? $t.sideText : $t.sideMuted; "transparent")
			: ($prefix="stx_")
				OBJECT SET RGB COLORS(*; $n; $t.sideText; "transparent")
			: ($prefix="tx_")
				OBJECT SET RGB COLORS(*; $n; $t.ink; "transparent")
			: ($prefix="mu_")
				OBJECT SET RGB COLORS(*; $n; $t.muted; "transparent")
		End case
	End for
