// Opens the application window in its own process. Demonstration data is created only in an empty data file.
var $name : Text:=Current process name
If ($name#"Stratigraph")
	var $id : Integer:=New process("APP_Start"; 0; "Stratigraph"; *)
	BRING TO FRONT($id)
	return
End if
var $result : Object:=cs.Seeder.me.run()
If (Not($result.success))
	ALERT("The demonstration data could not be created:\n"+$result.message)
	return
End if
var $window : Integer:=Open form window("Shell"; Plain form window; Horizontally centered; Vertically centered)
DIALOG("Shell"; cs.Shell.new())
CLOSE WINDOW($window)
