std = "lua54"
max_line_length = 120
globals = { "vh" }
files["tests/"] = { globals = { "fake", "test", "eq", "ok", "fails", "near" }, max_line_length = 140 }
files["tools/"] = { ignore = { "." } }
exclude_files = { "tools/natives.lua", "tools/vh.d.lua", "tools/fake-game.lua", "tools/vh.lua", "dist/", "build/",
                  "mod/stage-*.lua" }
