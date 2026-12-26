// Test fixture for rollback: writes a context, then reports failure. The atomic wrapper must cancel the write.
#DECLARE() : Object
var $trench : 4D.Entity:=ds.Trench.query("code = :1"; "NFR-T1").first()
var $ctx : 4D.Entity:=ds.Context.new()
$ctx.trench:=$trench
$ctx.code:="SU-ROLLBACK"
$ctx.kind:="layer"
$ctx.depth:=0
$ctx.description:="This context must not survive the rollback."
$ctx.status:="recorded"
$ctx.revision:=1
$ctx.recordedAt:="2026-06-15T09:00:00"
$ctx.save()
return {success: False; message: "Deliberate failure after a write."}
