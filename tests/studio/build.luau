local fs = require("@lune/fs")
local roblox = require("@lune/roblox")
local place = roblox.deserializePlace(fs.readFile("build/playtest.rbxl"))
for _, row in {
    {"Script", "GuySmokeServer", "tests/studio/smoke.server.luau", place.ServerScriptService},
    {"LocalScript", "GuySmokeClient", "tests/studio/smoke.client.luau", place.StarterPlayer.StarterPlayerScripts},
} do
    local script = roblox.Instance.new(row[1])
    script.Name, script.Source, script.Parent = row[2], fs.readFile(row[3]), row[4]
end
fs.writeFile("build/studio-smoke.rbxl", roblox.serializePlace(place))
