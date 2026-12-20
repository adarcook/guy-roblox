local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local place = roblox.deserializePlace(fs.readFile("build/playtest.rbxl"))
for _, row in {
    {"Script", "GuySmokeServer", "tests/studio/smoke.server.luau", place.ServerScriptService},
    {"LocalScript", "GuySmokeClient", "tests/studio/smoke.client.luau", place.StarterPlayer.StarterPlayerScripts},
} do
    local source = fs.readFile(row[3])
    luau.compile(source)
    local script = roblox.Instance.new(row[1])
    script.Name, script.Source, script.Parent = row[2], source, row[4]
end
fs.writeFile("build/studio-smoke.rbxl", roblox.serializePlace(place))
print("Compiled both Studio smoke drivers and built build/studio-smoke.rbxl")
