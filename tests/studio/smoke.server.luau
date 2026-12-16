-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end

local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local studio = game:GetService("StudioTestService")
local reply = Instance.new("RemoteEvent")
reply.Name, reply.Parent = "GuySmokeReply", shared
local log = {}
local current, detail
reply.OnServerEvent:Connect(function(_, phase, result)
    current, detail = phase, result
end)

local function waitFor(label, finder)
    local limit = os.clock() + 12
    repeat
        local value = finder()
        if value then return value end
        task.wait(.06)
    until os.clock() > limit
    error("Timed out: " .. label)
end

local function run()
    assert(game.PlaceId == 0 and game.GameId == 0)
    local map = waitFor("island", function() return workspace:FindFirstChild("RunningIsland") end)
    local player = waitFor("player", function() return players:GetPlayers()[1] end)
    local avatar = waitFor("avatar", function() return player.Character end)
    local humanoid = avatar:WaitForChild("Humanoid", 10)
    local root = avatar:WaitForChild("HumanoidRootPart", 10)
    local function visit(part, extra)
        avatar:PivotTo(CFrame.new(part.Position + Vector3.new(0, 3, extra or 0)))
        task.wait(.32)
    end
    local function phase(name)
        player:SetAttribute("GuySmokePhase", name)
        waitFor(name, function() return current == name end)
        assert(detail == "ok", tostring(detail))
    end
    local function balance(expected)
        assert(player:GetAttribute("GuyCoins") == expected, "Expected coins " .. expected)
    end
    local function eggs(expected)
        waitFor("hatch " .. expected, function() return player:GetAttribute("GuyEggs") == expected end)
    end

    assert((root.Position - map.IslandSpawn.Position).Magnitude < 10 and humanoid.WalkSpeed == 16)
    balance(0)
    phase("spawn")
    table.insert(log, "spawn and counters")

    visit(map.Scenery.Nest, 7)
    phase("short")
    assert(player:GetAttribute("GuyEggs") == 0)
    balance(0)
    table.insert(log, "unaffordable egg")

    visit(map.Flags["1"])
    assert(humanoid.WalkSpeed == 17)
    visit(map.Flags["1"])
    assert(humanoid.WalkSpeed == 17)
    visit(map.Flags["2"])
    assert(humanoid.WalkSpeed == 18)
    table.insert(log, "blue and orange flags, duplicate rejected")

    for i = 1, 16 do visit(map.Coins[tostring(i)]) end
    balance(32)
    visit(map.Coins["16"])
    balance(32)
    visit(map.Words.lion)
    balance(32)
    phase("word")
    balance(40)
    visit(map.Words.lion)
    balance(40)
    table.insert(log, "16 coin pickups, Hebrew lion cue, reward once")

    visit(map.Scenery.Nest, 7)
    phase("hatch1")
    eggs(1)
    balance(30)
    assert(humanoid.WalkSpeed == 21)
    phase("hatch2")
    eggs(2)
    balance(8)
    assert(humanoid.WalkSpeed == 25)
    phase("pet")
    table.insert(log, "both prompt purchases, 2 pets, total speed 25")

    visit(map.Scenery.AdventureGate, -7)
    phase("adventure")
    assert(player:GetAttribute("GuyAdventure") and root.Anchored)
    phase("legacy")
    assert(not player:GetAttribute("GuyAdventure") and not root.Anchored)
    balance(8)
    assert(humanoid.WalkSpeed == 25)
    table.insert(log, "purple gate, original lion adventure, return")
end

local ok, err = pcall(run)
for _, message in log do print("GUY_STUDIO_PASS", message) end
if not ok then warn("GUY_STUDIO_FAIL", err) end
studio:EndTest(if ok then "PASS" else tostring(err))
