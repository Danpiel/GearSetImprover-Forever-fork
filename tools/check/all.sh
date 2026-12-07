#!/usr/bin/env bash
# Every check of the repository, the same ones CI runs (.github/workflows/ci.yml). Run it before each commit:
#   bash tools/check/all.sh
# On Windows run it in WSL. Needs lua5.1 and luac5.1, luacheck, node and python3.
set -euo pipefail
cd "$(dirname "$0")/../.."

step() { printf '\n== %s\n' "$1"; }

step "Lua 5.1 syntax"
find . -name '*.lua' -not -path './.git/*' -not -path './dist/*' -not -path './tools/simweights/wowsims/*' -print0 \
  | xargs -0 -n 100 luac5.1 -p
echo ok

step "luacheck"
luacheck . -q

step "The addon loads: TOC, libraries, locales, weights (tools/check/load.lua)"
lua5.1 tools/check/load.lua

step "The window: every tab builds, fills and its buttons click (tools/check/ui.lua)"
lua5.1 tools/check/ui.lua

step "Layers: no new reference to a layer above (tools/check/layers.js)"
node tools/check/layers.js

step "Generated weights are what the sim results give (tools/weights/update.js --check)"
node tools/weights/update.js --check

step "Line endings: LF only"
if grep -rlI $'\r' --exclude-dir=.git --exclude-dir=dist --exclude-dir=wowsims --exclude-dir=cache . ; then
  echo "the files above have CR line endings" >&2
  exit 1
fi
echo ok

step "Release contents: the TOC, what it loads, the assets (tools/release_curseforge.py)"
out="$(mktemp -d)"
trap 'rm -rf "$out"' EXIT
python3 tools/release_curseforge.py --dry-run --out-dir "$out"

printf '\nAll checks passed.\n'
