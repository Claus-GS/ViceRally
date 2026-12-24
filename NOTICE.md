# Third-party material

ViceRally's own code is MIT (`LICENSE`). The release zip holds that code and the eight stage files below.

## The stages' lines

The eight stages that come with the mod (`mod/stage-ac-*.lua`) are made by `tools/make-premade.lua` from
`tools/premade/tracks.tsv`. That file holds the tracks of GTA VI's eight Animal Crackers off-road races: for each
point the middle of the track, the track's width and its two edges there, the side tracks that leave the main line
and join it again, and the race's checkpoints. The stage files' checkpoints (the dots on the minimap) are the
race's own. The pace notes' junction calls come from the side tracks, "narrows" from the width and "bad camber"
from the edges' heights (which four of the eight files have). `tools/premade/from-trackdata.py` wrote it from the game's own track files, one per race
(`<layout>_trackdata`, in `story000.rpf` of build 1.0.2.1), read from a copy of the game with
[vicerpf](https://github.com/0x000NULL/vicerpf) 0.11.0 (MIT), which needs that copy's own executable to open the
archives. Nothing of vicerpf is in the mod.

| Stage | Layout the track file belongs to | The file's name hash |
| --- | --- | --- |
| Wetlands Circuit | `vehicleracinglummoxcountyoffroad03` | `628acaf91a9c54a6` |
| Landfill | `vehicleracinglummoxcountytrashmound` | `3c4dcb469eb819a2` |
| Red Canyon Run | `vehicleracingkellycountyrouteg` | `87bbb4b800b13d67` |
| Farm Tour | `vehicleracingkellycountyroutec` | `505b53ed88d3de64` |
| Golf Tour | `vehicleracingkellycountyroutek` | `a93581f389848d35` |
| Log Jam | `vehicleracinglummoxcountywooden` | `451000375ef89136` |
| Strip Mine | `vehicleracinglummoxcountycoalsilo` | `57a6d53e643edbef` |
| Mountainside | `vehicleracinglummoxcountyroutec` | `84c0b534f6caea7d` |

Which track is which race is the game's own word: its off-road race script (program `3b87e6a5`) gives each layout
the text keys of its name and its kind, and the game's English text table has "Strip Mine", "Single-Lap Race" and
so on under those keys. The layouts' names and the track files' name hashes were found with the
[Florinida Research Library](https://github.com/ItsMK1/florinida-research-library) (commit
`16f01929cabc6d831a48a288f70e051cd66316a7`), which lists them without their contents. That Wetlands Circuit is two
laps is from IGN's list of the game's races; the game's text only says "Multi-Lap Race".

We claim and grant no rights over the game's assets. The positions are facts about Rockstar Games' map, used here
so that a timed line lies where the game's own races run, and nothing else of the game is in the mod.

Take the stage files out of a copy you pass on if you would rather not carry them: the mod runs without, and every
stage can be recorded by driving it.

## The test tools

The source folder also holds these, for the offline tests (`tools/`), unchanged from ViceHook's Lua template as
Vice Shift's repository carries them:

- `tools/fake-game.lua`, `tools/test.lua`, `tools/vh.lua` and `tools/vh.d.lua` come from
  [ViceHook](https://github.com/0x000NULL/vicehook) (Copyright (c) 2026 Ethan Aldrich, MIT).
- `tools/natives.lua` and the native names in `tools/vh.d.lua` list GTA VI natives with their argument types.
  ViceHook makes them from its `sdk/inc/natives.h`, which is adapted from the GTA VI NativeDB of ScriptHook VI,
  licensed under [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The licence grants nothing over GTA VI or
  other Rockstar Games / Take-Two material.

The names of the game's weather types and the way to hold one (`MISC::SET_WEATHER_TYPE`) are as ViceHook's cookbook
and its menu give them. The code that uses them is our own.

The stage names (Wetlands Circuit, Landfill, Red Canyon Run, Farm Tour, Golf Tour, Log Jam, Strip Mine,
Mountainside), "Animal Crackers" and the groups' names (Big Pine, Grayson, Ranchers, Redshaw's) are the names the
game gives its races and are used as labels. Apart from the stages' lines above, ViceRally holds no game data: no
models, sounds, text or scripts from the game.

ViceRally is a fan-made mod. It is not made by, endorsed by or affiliated with Rockstar Games or Take-Two
Interactive. Grand Theft Auto and GTA are their trademarks.
