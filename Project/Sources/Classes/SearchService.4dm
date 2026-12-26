// Search over persisted records. Terms match codes, descriptions, materials and taxa; filters narrow by status
// or category. Results are entity selections, so the interface can open the record it finds.
singleton Class constructor()

Function contexts($term : Text; $status : Text) : 4D.EntitySelection
	var $pattern : Text:="@"+Trim($term)+"@"
	If ($status="") || ($status="All statuses")
		return ds.Context.query("code = :1 or description = :1 or kind = :1"; $pattern).orderBy("code asc")
	End if
	return ds.Context.query("(code = :1 or description = :1 or kind = :1) and status = :2"; $pattern; $status).orderBy("code asc")

Function finds($term : Text; $category : Text) : 4D.EntitySelection
	var $pattern : Text:="@"+Trim($term)+"@"
	If ($category="") || ($category="All categories")
		return ds.Find.query("code = :1 or material = :1 or description = :1 or taxonName = :1"; $pattern).orderBy("code asc")
	End if
	return ds.Find.query("(code = :1 or material = :1 or description = :1 or taxonName = :1) and category = :2"; $pattern; $category).orderBy("code asc")

Function samples($term : Text) : 4D.EntitySelection
	var $pattern : Text:="@"+Trim($term)+"@"
	return ds.Sample.query("sampleNo = :1 or kind = :1 or status = :1"; $pattern).orderBy("sampleNo asc")

// One list across the three record types, for the global search field. Each row names its kind and key.
Function global($term : Text) : Collection
	var $rows : Collection:=[]
	var $c : 4D.Entity
	For each ($c; This.contexts($term; "").slice(0; 15))
		$rows.push({kind: "Context"; code: $c.code; text: $c.kind+" · "+$c.status+" · "+$c.trench.code})
	End for each
	var $f : 4D.Entity
	For each ($f; This.finds($term; "").slice(0; 15))
		$rows.push({kind: "Find"; code: $f.code; text: $f.category+" · "+$f.material+" · "+$f.context.code})
	End for each
	var $s : 4D.Entity
	For each ($s; This.samples($term).slice(0; 15))
		$rows.push({kind: "Sample"; code: $s.sampleNo; text: $s.kind+" · "+$s.status+" · held by "+$s.holder.name})
	End for each
	return $rows
