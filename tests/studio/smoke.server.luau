-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end
local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local studio = game:GetService("StudioTestService")
local reply = Instance.new("RemoteEvent")
reply.Name, reply.Parent = "GuySmokeReply", shared
local current, detail
reply.OnServerEvent:Connect(function(_, phase, result) current, detail = phase, result end)
local function waitFor(label, finder, timeout)
    local limit = os.clock() + (timeout or 12)
    repeat local value = finder(); if value then return value end; task.wait(.06) until os.clock() > limit
    error("Timed out: " .. label)
end
local function run()
    local map = waitFor("island", function() return workspace:FindFirstChild("RunningIsland") end)
    local player = waitFor("player", function() return players:GetPlayers()[1] end)
    local avatar = waitFor("avatar", function() return player.Character end)
    local function visit(position) avatar:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0))); task.wait(.5) end
    local function phase(name)
        player:SetAttribute("GuySmokePhase", name)
        waitFor(name, function() return current == name end, if name == "gimel" then 45 else 12)
        assert(detail == "ok", tostring(detail))
        print("GUY_STUDIO_PASS", name)
    end
    assert(not map:FindFirstChild("Flags"))
    phase("islandSpawn")
    visit(map.Scenery.AdventureGate.Position)
    phase("adventureGate")
    local villagers = waitFor("four friendly villagers", function()
        local folder = map:FindFirstChild("Villagers")
        return folder and #folder:GetChildren() == 4 and folder
    end)
    local startingPosition = villagers.Noa:GetPivot().Position
    waitFor("villager patrol movement", function()
        return (villagers.Noa:GetPivot().Position - startingPosition).Magnitude > 5
    end, 8)
    print("GUY_STUDIO_PASS", "villagersPatrol")

    visit(map.Words.balloon.Position)
    phase("betLocked")
    visit(map.Words.lion.Position)
    phase("challengeOpened")
    visit(map.Words.lion.Position + Vector3.new(18, 0, 0))
    phase("challengeClosed")
    visit(map.Words.lion.Position)
    phase("aleph")
    waitFor("lion learned", function() return player:GetAttribute("GuySolved_lion") end)
    phase("lion")
    local config = require(shared.SimulatorConfig)
    local cloud = map.ForestCloud.Center
    local beforeBattle = player:GetAttribute("GuyCoins")
    visit(cloud.Position + Vector3.new(0, -2, 21))
    waitFor("villager starts cloud battle", function()
        return string.find(cloud.Status.Caption.Text, string.rep("♥ ", config.cloud.hits - config.cloud.npcHits), 1, true)
            and not string.find(cloud.Status.Caption.Text, string.rep("♥ ", config.cloud.hits - config.cloud.npcHits + 1), 1, true)
    end, 18)
    assert(player:GetAttribute("GuyCoins") == beforeBattle)
    print("GUY_STUDIO_PASS", "villagerStartsCloudBattle")
    visit(cloud.Position + Vector3.new(0, -2, 0))
    waitFor("cloud victory", function() return player:GetAttribute("GuyStarReward_" .. config.cloud.rewardId) end, 14)
    assert(player:GetAttribute("GuyCoins") == beforeBattle + config.starRewards[config.cloud.rewardId].value)
    phase("cloudVictory")

    visit(map.Words.lion.Position + Vector3.new(config.guardian.offset, 2.7, 0))
    phase("battle")
    waitFor("guardian victory", function() return player:GetAttribute("GuyGuardianWon") end, 15)
    phase("victory")
    local origin = Vector3.new(
        map.Words.balloon.Position.X - config.words.balloon[1],
        map.Words.balloon.Position.Y - config.words.balloon[2],
        map.Words.balloon.Position.Z - config.words.balloon[3]
    )
    visit(map.Words.balloon.Position)
    phase("bet")
    waitFor("Bet learned", function() return player:GetAttribute("GuySolved_balloon") end)

    phase("balloonFlight")
    local skyPosition = origin + Vector3.new(table.unpack(config.skyTreasure.position))
    visit(skyPosition)
    waitFor("sky treasure", function() return player:GetAttribute("GuyStarReward_" .. config.rewardIds.skyTreasure) end)
    phase("skyTreasure")

    visit(map.Words.camel.Position)
    phase("gimel")
    waitFor("Gimel learned", function() return player:GetAttribute("GuySolved_camel") end)
    phase("camelRide")
    waitFor("camel mounted", function() return player:GetAttribute("GuyMounted") end)

    local desertPosition = origin + Vector3.new(table.unpack(config.desertTreasure.position))
    visit(desertPosition)
    waitFor("desert treasure", function() return player:GetAttribute("GuyStarReward_" .. config.rewardIds.desertTreasure) end)
    phase("desertTreasure")

    local gate = map.Scenery.Castle.Gate
    visit(gate.Position + Vector3.new(0, 0, -6))
    phase("castle")
    waitFor("world completion", function() return player:GetAttribute("GuyWorldOneComplete") end, 15)
    phase("complete")
end
local ok, err = pcall(run)
if not ok then warn("GUY_STUDIO_FAIL", err) end
studio:EndTest(if ok then "PASS" else tostring(err))
