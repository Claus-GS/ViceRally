#!/usr/bin/env bash
# Checks ViceRally and makes the release zip. Linux, WSL or MSYS2.
#
#   scripts/build.sh            lint, test, make dist/ViceRally-<version>.zip
#   scripts/build.sh --no-lint  without luacheck
#
# Needs: lua5.4 (or lua 5.4 as `lua`), zip, and luacheck unless --no-lint.
set -euo pipefail
cd "$(dirname "$0")/.."

LINT=1
for a in "$@"; do
  case "$a" in
    --no-lint) LINT=0 ;;
    *) echo "unknown option: $a" >&2; exit 2 ;;
  esac
done

LUA=$(command -v lua5.4 || command -v lua || true)
[ -n "$LUA" ] || { echo "no lua 5.4 found" >&2; exit 1; }
"$LUA" -v 2>&1 | grep -q "Lua 5.4" || { echo "$LUA isn't Lua 5.4" >&2; exit 1; }

# ---- one version everywhere
VERSION=$(sed -n 's/^version *= *\([0-9.]*\).*/\1/p' mod/manifest.ini)
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "mod/manifest.ini: no version" >&2; exit 1; }
grep -q "^local TAG, VERSION = \"ViceRally\", \"$VERSION\"" mod/main.lua ||
  { echo "mod/main.lua's VERSION isn't $VERSION" >&2; exit 1; }
grep -q "^# ViceRally $VERSION" mod/README.md || { echo "mod/README.md isn't for $VERSION" >&2; exit 1; }
grep -q "^## $VERSION" CHANGELOG.md || { echo "CHANGELOG.md has no '## $VERSION' section" >&2; exit 1; }
echo "== ViceRally $VERSION"

# ---- the voice script is the one the notes' words make
cp mod/make-voice.ps1 /tmp/vicerally-make-voice.before
"$LUA" tools/make-voice-script.lua > /dev/null
cmp -s mod/make-voice.ps1 /tmp/vicerally-make-voice.before ||
  { echo "mod/make-voice.ps1 was out of date: it is written again, look at it and build again" >&2; exit 1; }
rm -f /tmp/vicerally-make-voice.before

# ---- the stages that come with the mod are the ones the recorded lines make
PREMADE=$("$LUA" -e 'local t = assert(loadfile("tools/make-premade.lua"))("--return")
  local ids = {}
  for id, text in pairs(t) do
    ids[#ids + 1] = id
    local f = io.open("mod/stage-" .. id .. ".lua", "rb")
    local have = f and f:read("a")
    if f then f:close() end
    if have ~= text then io.stderr:write("mod/stage-" .. id .. ".lua is not what tools/make-premade.lua makes\n") os.exit(1) end
  end
  table.sort(ids)
  print(table.concat(ids, " "))')
[ -n "$PREMADE" ] || echo "   (no stage comes with the mod: every course is recorded by driving it)"

# ---- lint and test
if [ "$LINT" = 1 ]; then
  echo "== luacheck"
  luacheck . --no-color --quiet
fi
echo "== tests"
"$LUA" tools/test.lua | tail -n 1  # pipefail: a failed test stops the build

# ---- the zip: a ViceHook mod package (docs/PACKAGE.md in ViceHook). `install.bat -Mod <zip>` installs it; by hand,
# scripts/vice-rally goes into the mods folder's scripts folder.
echo "== zip"
ID=vice-rally
STAGE=build/stage
rm -rf "$STAGE" && mkdir -p "$STAGE/scripts/$ID" dist
cat > "$STAGE/vicemod.json" <<JSON
{
  "id": "$ID",
  "name": "ViceRally",
  "version": "$VERSION",
  "author": "Claus",
  "game_build": "1.0.2.1",
  "needs": { "vicehook": "0.24.0" }
}
JSON
for f in main.lua stage.lua geom.lua notes.lua rally.lua hud.lua perf.lua courses.lua config.lua manifest.ini \
         make-voice.ps1 README.md; do
  cp "mod/$f" "$STAGE/scripts/$ID/"
done
cp LICENSE "$STAGE/scripts/$ID/LICENSE.txt"
cp NOTICE.md "$STAGE/scripts/$ID/NOTICE.txt"
# The stages that come with the mod, and no other: a release never carries a course a player recorded, a voice or
# anything else a player's folder gathers.
KEEP=""
for id in $PREMADE; do
  cp "mod/stage-$id.lua" "$STAGE/scripts/$ID/"
  KEEP="$KEEP|stage-$id\\.lua"
done
if ls mod | grep -E '^(stage-|voice\.lua$|v-)' | grep -v -E "^(${KEEP#|})\$" ; then
  echo "mod/ holds a recorded course or a voice: they are not part of a release (and were left out)" >&2
fi
for f in "$STAGE/scripts/$ID"/*.lua; do
  "$LUA" -e "assert(loadfile('$f'))" < /dev/null
done
ZIP="dist/ViceRally-$VERSION.zip"
rm -f "$ZIP"
# the same bytes for the same source: fixed times, sorted names
find "$STAGE" -exec touch -d '2026-01-01 00:00:00 UTC' {} +
(cd "$STAGE" && find . -type f | sed 's|^\./||' | LC_ALL=C sort | TZ=UTC zip -q -X -@ "../../$ZIP")
unzip -l "$ZIP" | tail -n +4 | sed '$d' | sed '$d' | awk '{print "   " $4 "  " $1}'
echo "== $ZIP ($(wc -c < "$ZIP") bytes)"
