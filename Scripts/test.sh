#!/bin/sh
# Compile, run the acceptance tests on a fresh data file, then reopen that file and check it.
# Usage: Scripts/test.sh   (override the runtime with TOOL4D=/path/to/tool4d)
set -e
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
TOOL4D="${TOOL4D:-/Applications/4D 21.3 LTS (100715)/tool4d.app/Contents/MacOS/tool4d}"
P="$ROOT/Project/Stratigraph.4DProject"
"$ROOT/Scripts/compile.sh"
rm -rf "$ROOT/Data/test"; mkdir -p "$ROOT/Data/test"
"$TOOL4D" --project "$P" --data "$ROOT/Data/test/test.4DD" --create-data --startup-method=TEST_Run --skip-onstartup
"$TOOL4D" --project "$P" --data "$ROOT/Data/test/test.4DD" --startup-method=TEST_Reopen --skip-onstartup
