// User preferences live outside the business database, in the user's preferences folder.
// Tests redirect them with use() so that they never touch a person's settings.
property file : 4D.File
property defaults : Object

singleton Class constructor()
	This.file:=Folder(fk user preferences folder).folder("Stratigraph").file("preferences.json")
	This.defaults:={theme: "light"; landingPage: 0; density: "comfortable"; savedSearches: []}

Function use($file : 4D.File)
	This.file:=$file

// Stored values override the defaults; unknown keys are kept so that newer settings survive.
Function data() : Object
	var $data : Object:=OB Copy(This.defaults)
	If (This.file.exists)
		var $stored : Object:=JSON Parse(This.file.getText())
		If (Value type($stored)=Is object)
			var $key : Text
			For each ($key; $stored)
				$data[$key]:=$stored[$key]
			End for each
		End if
	End if
	return $data

Function set($key : Text; $value : Variant)
	var $data : Object:=This.data()
	$data[$key]:=$value
	This.file.parent.create()
	This.file.setText(JSON Stringify($data; *))
