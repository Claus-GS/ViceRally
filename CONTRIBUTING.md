# Contributing to ViceRally

Drive it and say how it feels: [open an issue](../../issues/new/choose) with the stage, the car, your runner and
ViceHook version, your pad, and the `ViceRally` lines from `ViceHook.log`. For a pace note that is wrong, missing, too
early or too late, say on which stage, in which direction and roughly how far in. A short clip says the most.

Pull requests are welcome. `mod/main.lua` is the mod, `mod/notes.lua` its pace notes, `mod/stage.lua` the stages,
`mod/hud.lua` the display and `mod/config.lua` its settings; `tests/` drives it offline in ViceHook's stand-in game
(`tools/fake-game.lua`). Add or change a test for what you change and keep `scripts/build.sh` passing (Lua 5.4,
luacheck, zip). `docs/HOW-IT-WORKS.md` says why things are done the way they are.

Two files are written by tools, so change the tool and run it again:

- `mod/stage-ac-*.lua` by `lua5.4 tools/make-premade.lua`, after a change to how notes are drafted;
- `mod/make-voice.ps1` by `lua5.4 tools/make-voice-script.lua`, after a change to the notes' words.

Three rules the mod keeps: it changes nothing about how a car drives (no force, no speed limit, no camera), it costs no
frame rate you could notice, and no place on the map is made up.

The version is in `mod/manifest.ini`, `mod/main.lua`, `mod/README.md` and `CHANGELOG.md` (the build checks they agree).
The **Release** workflow (or a `v<version>` tag) builds, tests and publishes the zip.
