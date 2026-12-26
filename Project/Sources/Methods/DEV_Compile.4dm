// Whole-project compiler gate, run dataless with tool4d (see Scripts/compile.sh).
var $result : Object:=Compile project({targets: ["arm64_macOS_lib"; "x86_64_generic"]})
Folder("/PACKAGE/Evidence").create()
File("/PACKAGE/Evidence/compile.json").setText(JSON Stringify($result; *))
QUIT 4D(($result.success) ? 0 : 1)
