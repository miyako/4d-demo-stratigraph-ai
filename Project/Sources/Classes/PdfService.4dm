// Renders an issued report's stored snapshot to PDF through the native print engine (Print form, A4).
// Pagination is computed from the row heights of the document forms, so no band is cut across pages.
singleton Class constructor()

Function export($rec : 4D.Entity; $file : 4D.File) : Object
	var $doc : Object:=JSON Parse($rec.payload)
	If (Value type($doc)#Is object)
		return {success: False; message: "The stored report cannot be read."}
	End if
	If ($file.exists)
		$file.delete()
	End if
	$file.parent.create()
	var $pages : Collection:=This._paginate($doc)
	Try
		SET PRINT OPTION(Paper option; "A4")
		SET PRINT OPTION(Destination option; 3; $file.platformPath)
		OPEN PRINTING JOB
		If (OK=0)
			return {success: False; message: "No printing job could be opened for the PDF."}
		End if
		var $n : Integer
		For ($n; 0; $pages.length-1)
			Print form("DocHead"; {title: $doc.title; number: $doc.number; meta: "Version "+String($doc.version)+" · issued "+$doc.issuedAt; subject: $doc.subject+" · "+$doc.siteName; pageLabel: "Page "+String($n+1)+" of "+String($pages.length)})
			var $row : Object
			For each ($row; $pages[$n])
				Case of
					: ($row.kind="h")
						Print form("DocSection"; {c1: $row.c1})
					: ($row.kind="n")
						Print form("DocNote"; {c1: $row.c1})
					Else
						Print form("DocRow"; $row)
				End case
			End for each
			If ($n=($pages.length-1))
				Print form("DocNote"; {c1: $doc.footer})
				Print form("DocNote"; {c1: "Content hash (SHA-256): "+$rec.contentHash})
			End if
			Print form("DocFoot"; {pageLabel: "Page "+String($n+1)+" of "+String($pages.length); docNo: $doc.number})
			If ($n<($pages.length-1))
				PAGE BREAK(>)
			End if
		End for
		CLOSE PRINTING JOB
	Catch
		return {success: False; message: "PDF export failed: "+Last errors[0].message}
	End try
	If (Not($file.exists))
		return {success: False; message: "The PDF file was not written."}
	End if
	return {success: True; pages: $pages.length; path: $file.platformPath; bytes: $file.size}

// Splits rows into pages. A page holds at most 560 points of body (sections 28, rows 20, notes 34).
// The notes and the closing hash stay with the last page.
Function _paginate($doc : Object) : Collection
	var $pages : Collection:=[[]]
	var $used : Integer:=0
	var $row : Object
	For each ($row; $doc.rows)
		var $h : Integer:=($row.kind="h") ? 28 : 20
		If ($used+$h>560)
			$pages.push([])
			$used:=0
		End if
		$pages[$pages.length-1].push($row)
		$used:=$used+$h
	End for each
	var $note : Object
	For each ($note; $doc.notes)
		If ($used+34>560)
			$pages.push([])
			$used:=0
		End if
		$pages[$pages.length-1].push($note)
		$used:=$used+34
	End for each
	return $pages

// Plain-text preview of a stored report: the same rows the PDF prints, for the on-screen viewer.
Function preview($rec : 4D.Entity) : Text
	var $doc : Object:=JSON Parse($rec.payload)
	If (Value type($doc)#Is object)
		return "The stored report cannot be read."
	End if
	var $lines : Collection:=[]
	$lines.push(String($doc.title)+" · "+String($doc.number)+" · version "+String($doc.version))
	$lines.push(String($doc.subject)+" · "+String($doc.siteName))
	$lines.push("Issued "+String($doc.issuedAt))
	$lines.push("SHA-256 "+String($rec.contentHash))
	$lines.push("")
	var $row : Object
	For each ($row; $doc.rows)
		If ($row.kind="h")
			$lines.push("")
			$lines.push(String($row.c1))
		Else
			$lines.push(String($row.c1)+"    "+String($row.c2)+"    "+String($row.c3)+"    "+String($row.c4))
		End if
	End for each
	var $note : Object
	For each ($note; $doc.notes)
		$lines.push("· "+String($note.c1))
	End for each
	return $lines.join(Char(Carriage return))
