// Deterministic demonstration data for a fresh data file. Every record is created through the same services the
// application uses, so the seed obeys the same rules. The whole seed is one transaction: it is complete or absent.
// A Counter named "seed" marks the data file; running the seed again changes nothing.
// Literature and taxonomy references come from responses recorded from the live services (Resources/fixtures).
singleton Class constructor()

Function run() : Object
	If (ds.Counter.query("key = :1"; "seed").length>0)
		return {success: True; skipped: True; message: "Demonstration data is already present; nothing was changed."}
	End if
	var $result : Object:=cs.Db.me.atomic(Formula(cs.Seeder.me._run()))
	cs.Clock.me.unfreeze()
	return $result

Function _run() : Object
	var $r : Object
	cs.Clock.me.freeze("2026-02-16T08:00:00")
	var $row : Object
	For each ($row; This.researchers())
		var $p : 4D.Entity:=ds.Researcher.new()
		$p.code:=$row.code
		$p.name:=$row.name
		$p.role:=$row.role
		$p.institution:=$row.institution
		$r:=cs.Db.me.check($p.save(); "researcher")
		If ($r.success#True)
			return $r
		End if
	End for each
	For each ($row; This.sites())
		var $site : 4D.Entity:=ds.Site.new()
		$site.code:=$row.code
		$site.name:=$row.name
		$site.region:=$row.region
		$site.country:=$row.country
		$site.lat:=$row.lat
		$site.lon:=$row.lon
		$site.status:="active"
		$r:=cs.Db.me.check($site.save(); "site")
		If ($r.success#True)
			return $r
		End if
	End for each
	For each ($row; This.trenches())
		cs.Clock.me.freeze($row.opened+"T08:30:00")
		var $trench : 4D.Entity:=ds.Trench.new()
		$trench.site:=ds.Site.query("code = :1"; $row.site).first()
		$trench.code:=$row.code
		$trench.label:=$row.label
		$trench.status:="open"
		$trench.openedDate:=Date($row.opened)
		$trench.sqm:=$row.sqm
		$r:=cs.Db.me.check($trench.save(); "trench")
		If ($r.success#True)
			return $r
		End if
	End for each
	For each ($row; This.contexts())
		cs.Clock.me.freeze($row.day+"T10:00:00")
		$r:=cs.ContextService.me._record(ds.Trench.query("code = :1"; $row.trench).first(); $row.code; $row.kind; $row.depth; $row.description)
		If ($r.success#True)
			return $r
		End if
		If ($row.signed)
			cs.Clock.me.freeze($row.day+"T16:00:00")
			$r:=cs.ContextService.me._signOff(ds.Context.get($r.id))
			If ($r.success#True)
				return $r
			End if
		End if
	End for each
	var $rel : Collection
	For each ($rel; This.relations())
		cs.Clock.me.freeze("2026-03-20T09:00:00")
		$r:=cs.ContextService.me._addRelation(ds.Context.query("code = :1"; $rel[0]).first(); ds.Context.query("code = :1"; $rel[1]).first())
		If ($r.success#True)
			return $r
		End if
	End for each
	For each ($row; This.finds())
		cs.Clock.me.freeze($row.day+"T11:00:00")
		var $ctx : 4D.Entity:=ds.Context.query("code = :1"; $row.context).first()
		var $who : 4D.Entity:=ds.Researcher.query("code = :1"; $row.researcher).first()
		$r:=cs.FindService.me._register($ctx; $who; $row.code; $row.category; $row.material; $row.weight; $row.taxon; $row.description)
		If ($r.success#True)
			return $r
		End if
		var $find : 4D.Entity:=ds.Find.query("code = :1"; $row.code).first()
		If ($row.step>=1)
			$r:=cs.FindService.me._advance($find; "registered"; "catalogued")
			If ($r.success#True)
				return $r
			End if
		End if
		If ($row.step>=2)
			$r:=cs.FindService.me._advance($find; "catalogued"; "conserved")
			If ($r.success#True)
				return $r
			End if
		End if
	End for each
	$r:=This._references()
	If ($r.success#True)
		return $r
	End if
	For each ($row; This.samples())
		cs.Clock.me.freeze($row.day+"T12:00:00")
		var $sctx : 4D.Entity:=ds.Context.query("code = :1"; $row.context).first()
		var $collector : 4D.Entity:=ds.Researcher.query("code = :1"; $row.collector).first()
		$r:=cs.CustodyService.me._collect($sctx; $collector; $row.kind; $row.weight)
		If ($r.success#True)
			return $r
		End if
		var $sample : 4D.Entity:=ds.Sample.query("sampleNo = :1"; $r.sampleNo).first()
		var $step : Object
		For each ($step; $row.steps)
			cs.Clock.me.freeze($row.day+"T"+$step.time+":00")
			var $actor : 4D.Entity:=ds.Researcher.query("code = :1"; $step.actor).first()
			Case of
				: ($step.action="transfer")
					$r:=cs.CustodyService.me._transfer($sample; $actor; ds.Researcher.query("code = :1"; $step.to).first(); $step.location; $step.note; $step.key)
				: ($step.action="analysed")
					$r:=cs.CustodyService.me._analyse($sample; $actor; $step.note)
				: ($step.action="returned")
					$r:=cs.CustodyService.me._returnToArchive($sample; $actor)
			End case
			If ($r.success#True)
				return $r
			End if
		End for each
	End for each
	// Closed trenches stay closed only after all their records exist.
	For each ($row; This.trenches())
		If ($row.status="closed")
			var $closed : 4D.Entity:=ds.Trench.query("code = :1"; $row.code).first()
			$closed.status:="closed"
			$r:=cs.Db.me.check($closed.save(); "trench status")
			If ($r.success#True)
				return $r
			End if
		End if
	End for each
	cs.Clock.me.freeze("2026-06-15T09:00:00")
	var $marker : 4D.Entity:=ds.Counter.new()
	$marker.key:="seed"
	$marker.value:=1
	$r:=cs.Db.me.check($marker.save(); "seed marker")
	If ($r.success#True)
		return $r
	End if
	cs.Db.me.audit("Database"; "seed"; "seeded"; "Demonstration data created: 3 sites, 6 trenches, 19 contexts, 14 finds, 4 samples.")
	return {success: True; message: "Demonstration data created: 3 sites, 6 trenches, 19 contexts, 14 finds, 4 samples."}

// Recorded responses (fixtures captured from the live services) are attached with their provenance.
Function _references() : Object
	var $taxon : Object:=cs.Taxonomy.me.parse(File("/RESOURCES/fixtures/gbif_match_bos_taurus.json").getText())
	$taxon.retrievedAt:="2026-12-26T20:10 (recorded GBIF response)"
	$taxon.acceptance:="ACCEPTED"
	$taxon.rank:="SPECIES"
	var $find : 4D.Entity:=ds.Find.query("code = :1"; "F-2026-0102").first()
	var $r : Object:=cs.FindService.me._attachTaxon($find; $taxon)
	If ($r.success#True)
		return $r
	End if
	var $lit : Object:=cs.Literature.me.parse(File("/RESOURCES/fixtures/crossref_pottery.json").getText())
	var $ref : Object
	var $found : 4D.Entity:=ds.Find.query("code = :1"; "F-2026-0101").first()
	For each ($ref; $lit.references)
		$ref.source:="Crossref (recorded response)"
		$ref.retrievedAt:="2026-12-26T20:10 (recorded Crossref response)"
		$r:=cs.FindService.me._attachReference($found; $ref)
		If ($r.success#True)
			return $r
		End if
	End for each
	return {success: True}

Function researchers() : Collection
	return [\
		{code: "RES-01"; name: "Elena Varga"; role: "Site director"; institution: "Field institute (demo)"}; \
		{code: "RES-02"; name: "Tomasz Okafor"; role: "Field supervisor"; institution: "Field institute (demo)"}; \
		{code: "RES-03"; name: "Priya Lindqvist"; role: "Finds specialist"; institution: "Field institute (demo)"}; \
		{code: "RES-04"; name: "Sam Adeyemi"; role: "Laboratory analyst"; institution: "Conservation laboratory (demo)"}]

Function sites() : Collection
	return [\
		{code: "NFR"; name: "Northfield Ridge"; region: "Wiltshire, England"; country: "GB"; lat: 51.42; lon: -1.85}; \
		{code: "MFD"; name: "Marsh Ford"; region: "Somerset Levels, England"; country: "GB"; lat: 51.10; lon: -2.84}; \
		{code: "CRN"; name: "Cragside Reach"; region: "Northumberland, England"; country: "GB"; lat: 55.23; lon: -1.99}]

Function trenches() : Collection
	return [\
		{code: "NFR-T1"; site: "NFR"; label: "Ridge cutting east"; status: "open"; opened: "2026-03-02"; sqm: 24}; \
		{code: "NFR-T2"; site: "NFR"; label: "Ridge cutting west"; status: "closed"; opened: "2025-08-11"; sqm: 18.5}; \
		{code: "MFD-T1"; site: "MFD"; label: "Causeway section"; status: "open"; opened: "2026-05-18"; sqm: 12}; \
		{code: "MFD-T2"; site: "MFD"; label: "Pit alignment"; status: "open"; opened: "2026-06-01"; sqm: 9}; \
		{code: "CRN-T1"; site: "CRN"; label: "Hearth cluster"; status: "open"; opened: "2026-04-07"; sqm: 16}; \
		{code: "CRN-T2"; site: "CRN"; label: "Enclosure ditch"; status: "closed"; opened: "2025-10-20"; sqm: 30}]

// Contexts in recording order. A signed context is recorded and signed off on the same day; SU-104 is still
// awaiting sign-off, so finds and samples cannot yet be taken from it.
Function contexts() : Collection
	return [\
		{trench: "NFR-T1"; code: "SU-101"; kind: "layer"; depth: 0.10; signed: True; day: "2026-03-03"; description: "Topsoil: dark grey-brown loam with modern root disturbance and occasional worked flint."}; \
		{trench: "NFR-T1"; code: "SU-102"; kind: "layer"; depth: 0.35; signed: True; day: "2026-03-03"; description: "Subsoil: mid-brown clay-loam with charcoal flecks and fired clay fragments."}; \
		{trench: "NFR-T1"; code: "SU-103"; kind: "cut"; depth: 0.62; signed: True; day: "2026-03-04"; description: "Ditch cut: steep western edge, flat base, aligned north-south, sealed beneath SU-102."}; \
		{trench: "NFR-T1"; code: "SU-104"; kind: "fill"; depth: 0.58; signed: False; day: "2026-03-05"; description: "Primary fill: grey silt with water-lain flint, sterile of finds on the base."}; \
		{trench: "NFR-T1"; code: "SU-105"; kind: "natural"; depth: 0.85; signed: True; day: "2026-03-04"; description: "Natural chalk: pale, unweathered, with solution hollows at the top."}; \
		{trench: "NFR-T2"; code: "SU-201"; kind: "layer"; depth: 0.20; signed: True; day: "2025-08-12"; description: "Plough soil: mixed dark loam, heavily truncated by ploughing."}; \
		{trench: "NFR-T2"; code: "SU-202"; kind: "structure"; depth: 0.45; signed: True; day: "2025-08-13"; description: "Post-hole: circular, 0.30 m across, packed with chalk rubble and charcoal."}; \
		{trench: "NFR-T2"; code: "SU-203"; kind: "natural"; depth: 0.70; signed: True; day: "2025-08-13"; description: "Natural chalk, pale and firm."}; \
		{trench: "MFD-T1"; code: "SU-301"; kind: "layer"; depth: 0.15; signed: True; day: "2026-05-19"; description: "Peat cap: black, humic and waterlogged below 0.20 m; organic preservation is good."}; \
		{trench: "MFD-T1"; code: "SU-302"; kind: "layer"; depth: 0.40; signed: True; day: "2026-05-19"; description: "Alluvial silt: laminated grey silts with a thin sand band."}; \
		{trench: "MFD-T1"; code: "SU-303"; kind: "structure"; depth: 0.62; signed: True; day: "2026-05-21"; description: "Causeway surface: laid timbers and brushwood, level and compacted."}; \
		{trench: "MFD-T1"; code: "SU-304"; kind: "natural"; depth: 0.90; signed: False; day: "2026-05-21"; description: "Gravel terrace: rounded river gravels in a sandy matrix."}; \
		{trench: "CRN-T1"; code: "SU-401"; kind: "layer"; depth: 0.12; signed: True; day: "2026-04-08"; description: "Turf and topsoil: dark sandy loam with grass roots."}; \
		{trench: "CRN-T1"; code: "SU-402"; kind: "fill"; depth: 0.35; signed: True; day: "2026-04-08"; description: "Hearth fill: black charcoal-rich silt with burnt stone and animal bone."}; \
		{trench: "CRN-T1"; code: "SU-403"; kind: "structure"; depth: 0.48; signed: True; day: "2026-04-09"; description: "Hearth base: fire-reddened clay in a shallow scoop, about 0.9 m across."}; \
		{trench: "CRN-T1"; code: "SU-404"; kind: "natural"; depth: 0.80; signed: False; day: "2026-04-09"; description: "Sandstone bedrock: weathered at the surface and fractured to the north-east."}; \
		{trench: "CRN-T2"; code: "SU-501"; kind: "layer"; depth: 0.10; signed: True; day: "2025-10-21"; description: "Modern made ground: rubble and clinker, removed by machine."}; \
		{trench: "CRN-T2"; code: "SU-502"; kind: "cut"; depth: 0.50; signed: True; day: "2025-10-22"; description: "Enclosure ditch: V-profile, 1.8 m wide, with tip lines of silt and gravel."}; \
		{trench: "CRN-T2"; code: "SU-503"; kind: "natural"; depth: 0.95; signed: True; day: "2025-10-22"; description: "Glacial till: stiff, mixed clay with stones."}]

// Pairs are {upper; lower}: the upper context overlies the lower one.
Function relations() : Collection
	return [["SU-101"; "SU-102"]; ["SU-102"; "SU-103"]; ["SU-102"; "SU-104"]; ["SU-103"; "SU-105"]; ["SU-104"; "SU-105"]; \
		["SU-201"; "SU-202"]; ["SU-201"; "SU-203"]; ["SU-202"; "SU-203"]; \
		["SU-301"; "SU-302"]; ["SU-302"; "SU-303"]; ["SU-303"; "SU-304"]; \
		["SU-401"; "SU-402"]; ["SU-402"; "SU-403"]; ["SU-403"; "SU-404"]; \
		["SU-501"; "SU-502"]; ["SU-502"; "SU-503"]; ["SU-501"; "SU-503"]]

// step: 0 registered, 1 catalogued, 2 conserved.
Function finds() : Collection
	return [\
		{code: "F-2026-0101"; context: "SU-102"; category: "ceramic"; material: "Coarse ware"; weight: 14.2; taxon: ""; description: "Body sherd, sandy fabric with grog, reddish-brown."; researcher: "RES-03"; day: "2026-04-02"; step: 0}; \
		{code: "F-2026-0102"; context: "SU-102"; category: "bone"; material: "Animal bone"; weight: 36.5; taxon: "Bos taurus"; description: "Cattle rib fragment with butchery marks on the shaft."; researcher: "RES-03"; day: "2026-04-02"; step: 1}; \
		{code: "F-2026-0103"; context: "SU-102"; category: "lithic"; material: "Flint"; weight: 9.8; taxon: ""; description: "Retouched flake with secondary working on the left edge."; researcher: "RES-03"; day: "2026-04-02"; step: 2}; \
		{code: "F-2026-0104"; context: "SU-103"; category: "ceramic"; material: "Samian ware"; weight: 6.4; taxon: ""; description: "Rim sherd in red gloss; the stamp is unreadable."; researcher: "RES-03"; day: "2026-03-18"; step: 0}; \
		{code: "F-2026-0105"; context: "SU-103"; category: "metal"; material: "Iron"; weight: 22; taxon: ""; description: "Nail shank, heavily corroded, from the ditch silt."; researcher: "RES-02"; day: "2026-03-18"; step: 0}; \
		{code: "F-2026-0106"; context: "SU-105"; category: "lithic"; material: "Flint"; weight: 3.1; taxon: ""; description: "Natural flint nodule with cortex; unworked."; researcher: "RES-03"; day: "2026-03-19"; step: 0}; \
		{code: "F-2026-0201"; context: "SU-202"; category: "organic"; material: "Charred wood"; weight: 4; taxon: ""; description: "Timber fragment from the post-pipe fill."; researcher: "RES-03"; day: "2025-08-14"; step: 0}; \
		{code: "F-2026-0301"; context: "SU-301"; category: "organic"; material: "Wood"; weight: 11; taxon: ""; description: "Waterlogged willow twig, identified in the field."; researcher: "RES-03"; day: "2026-05-20"; step: 1}; \
		{code: "F-2026-0302"; context: "SU-303"; category: "ceramic"; material: "Coarse ware"; weight: 27.5; taxon: ""; description: "Flat pot base from the causeway surface."; researcher: "RES-03"; day: "2026-05-22"; step: 0}; \
		{code: "F-2026-0303"; context: "SU-303"; category: "bone"; material: "Animal bone"; weight: 18; taxon: ""; description: "Horse metapodial, sawn at the distal end."; researcher: "RES-03"; day: "2026-05-22"; step: 0}; \
		{code: "F-2026-0401"; context: "SU-402"; category: "bone"; material: "Animal bone"; weight: 52; taxon: ""; description: "Pig mandible showing wear, from the hearth fill."; researcher: "RES-03"; day: "2026-04-08"; step: 0}; \
		{code: "F-2026-0402"; context: "SU-402"; category: "lithic"; material: "Flint"; weight: 4.6; taxon: ""; description: "Burnt flint fragment, crazed by heat."; researcher: "RES-03"; day: "2026-04-08"; step: 0}; \
		{code: "F-2026-0403"; context: "SU-403"; category: "ceramic"; material: "Fired clay"; weight: 8.9; taxon: ""; description: "Lining fragment with a grass impression."; researcher: "RES-03"; day: "2026-04-09"; step: 0}; \
		{code: "F-2026-0501"; context: "SU-502"; category: "coin"; material: "Copper alloy"; weight: 3.2; taxon: ""; description: "Worn coin; the legend is illegible."; researcher: "RES-03"; day: "2025-10-23"; step: 0}]

// Samples with their custody steps. SMP-0003 completes the whole chain: collection, transfer to the laboratory,
// analysis by the holder, and return to the archive. SMP-0004 is still held in the field.
Function samples() : Collection
	return [\
		{context: "SU-102"; kind: "charcoal"; weight: 4.2; collector: "RES-02"; day: "2026-03-06"; steps: [{action: "transfer"; actor: "RES-02"; to: "RES-01"; location: "Site store"; note: "Handover to the site director."; key: "REQ-0001"; time: "16:00"}]}; \
		{context: "SU-402"; kind: "soil flotation"; weight: 1200; collector: "RES-02"; day: "2026-04-09"; steps: [{action: "transfer"; actor: "RES-02"; to: "RES-04"; location: "Laboratory"; note: "Flotation residue for sorting."; key: "REQ-0002"; time: "15:00"}]}; \
		{context: "SU-402"; kind: "charcoal"; weight: 2.8; collector: "RES-02"; day: "2026-04-09"; steps: [{action: "transfer"; actor: "RES-02"; to: "RES-04"; location: "Laboratory"; note: "Radiocarbon submission."; key: "REQ-0003"; time: "15:30"}; {action: "analysed"; actor: "RES-04"; note: "Pretreatment and combustion logged."; time: "17:00"}; {action: "returned"; actor: "RES-04"; time: "17:30"}]}; \
		{context: "SU-301"; kind: "pollen"; weight: 0.5; collector: "RES-03"; day: "2026-05-20"; steps: []}]
