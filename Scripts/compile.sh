#!/bin/sh
# Compiles the whole project with tool4d and prints every error and warning from the compiler report.
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL4D="${TOOL4D:-/Applications/4D 21.3 LTS (100715)/tool4d.app/Contents/MacOS/tool4d}"
rm -f "$ROOT/Evidence/compile.json"
"$TOOL4D" --project "$ROOT/Project/Stratigraph.4DProject" --startup-method=DEV_Compile --dataless --skip-onstartup >/dev/null 2>&1
python3 -c 'import json,sys
r=json.load(open(sys.argv[1]))
for e in r.get("errors",[]):
    c=e.get("code",{})
    print(e.get("lineInFile"), c.get("className","")+"/"+c.get("functionName",c.get("methodName","")), ("ERROR" if e.get("isError") else "WARN"), e.get("message"))
print("compile:", "success" if r.get("success") else "FAILED")
sys.exit(0 if r.get("success") else 1)' "$ROOT/Evidence/compile.json"
