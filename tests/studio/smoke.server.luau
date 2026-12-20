-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end
local players = game:GetService("Players")
local shared = game:GetService("ReplicatedStorage")
local studio = game:GetService("StudioTestService")
local reply = Instance.new("RemoteEvent")
reply.Name, reply.Parent = "GuySmokeReply", shared
local replies = {}
reply.OnServerEvent:Connect(function(player, phase, result) replies[player] = {phase, result} end)
players.PlayerRemoving:Connect(function(player) replies[player] = nil end)
local function waitFor(label, finder, timeout)
    local limit = os.clock() + (timeout or 12)
    repeat local value = finder(); if value then return value end; task.wait(.06) until os.clock() > limit
    error("Timed out: " .. label)
end
local function run()
    local map = waitFor("island", function() return workspace:FindFirstChild("RunningIsland") end)
    local player = waitFor("player", function() return players:GetPlayers()[1] end)
    local avatar = waitFor("avatar", function() return player.Character end)
    local multiplayer = studio:GetTestArgs() == "multiplayer"
    local other
    if multiplayer then
        other = waitFor("second client", function()
            for _, candidate in players:GetPlayers() do
                if candidate ~= player and candidate.Character then return candidate end
            end
        end, 30)
        print("GUY_STUDIO_PASS", "twoClients", player.UserId, other.UserId)
    end
    local function visit(position, target)
        local character = if target then target.Character else avatar
        character:PivotTo(CFrame.new(position + Vector3.new(0, 3, 0)))
        task.wait(.5)
    end
    local function phase(name, target)
        target = target or player
        replies[target] = nil
        target:SetAttribute("GuySmokePhase", name)
        local result = waitFor(name, function()
            local response = replies[target]
            return response and response[1] == name and response
        end, if name == "gimel" then 45 else 12)
        assert(result[2] == "ok", tostring(result[2]))
        print("GUY_STUDIO_PASS", name, target.UserId)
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
    for _, villager in villagers:GetChildren() do
        local description = villager.Humanoid:GetAppliedDescription()
        assert(villager.Humanoid.RigType == Enum.HumanoidRigType.R15 and description.Pants > 0)
        assert(villager:FindFirstChildOfClass("Accessory"), "Missing accessories on " .. villager.Name)
        local jacket = false
        for _, accessory in villager:GetChildren() do
            if accessory:IsA("Accessory") and accessory.AccessoryType == Enum.AccessoryType.Jacket then jacket = true end
        end
        assert(jacket, "Missing layered jacket on " .. villager.Name)
        description:Destroy()
    end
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
    if other then
        visit(map.Words.lion.Position + Vector3.new(2, 0, 0), other)
        phase("challengeOpened", other)
    end
    phase("aleph")
    waitFor("lion learned", function() return player:GetAttribute("GuySolved_lion") end)
    phase("lion")
    local beforePractice = player:GetAttribute("GuyCoins")
    phase("practice")
    assert(player:GetAttribute("GuyCoins") == beforePractice, "Immediate practice duplicated stars")
    if other then
        assert(not other:GetAttribute("GuySolved_lion") and other:GetAttribute("GuyCoins") == 0)
        phase("challengeStillOpen", other)
        phase("aleph", other)
        assert(other:GetAttribute("GuySolved_lion"))
        print("GUY_STUDIO_PASS", "independentRecognition")
    end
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
    local otherBeforeBattle
    if other then
        studio:AddPlayers(1)
        local newcomer = waitFor("late client", function()
            for _, candidate in players:GetPlayers() do
                if candidate ~= player and candidate ~= other and candidate.Character then return candidate end
            end
        end, 20)
        assert(cloud:GetAttribute("Phase") == "battle")
        visit(cloud.Position + Vector3.new(2, -2, 0), newcomer)
        assert(not newcomer:GetAttribute("GuyStarReward_" .. config.cloud.rewardId))
        phase("leave", newcomer)
        waitFor("late client disconnected", function() return newcomer.Parent ~= players end)
        otherBeforeBattle = other:GetAttribute("GuyCoins")
        visit(cloud.Position + Vector3.new(2, -2, 0), other)
    end
    visit(cloud.Position + Vector3.new(0, -2, 0))
    waitFor("cloud victory", function() return player:GetAttribute("GuyStarReward_" .. config.cloud.rewardId) end, 14)
    assert(player:GetAttribute("GuyCoins") == beforeBattle + config.starRewards[config.cloud.rewardId].value)
    if other then
        assert(other:GetAttribute("GuyCoins") == otherBeforeBattle + config.starRewards[config.cloud.rewardId].value)
    end
    phase("cloudVictory")
    waitFor("cloud cleanup", function() return cloud:GetAttribute("Phase") == "idle" end, config.cloud.victory + 2)

    local shower = map.StarShower
    waitFor("star shower starts", function() return shower:GetAttribute("Active") end, config.shower.firstDelay + config.shower.interval)
    local showerStar = shower.Stars.shower_west
    local beforeShower = player:GetAttribute("GuyCoins")
    visit(showerStar.Position - Vector3.new(0, 3, 0))
    assert(player:GetAttribute("GuyCoins") == beforeShower + config.shower.value)
    if other then
        assert(not other:GetAttribute("GuyStarReward_" .. showerStar.Name))
        visit(showerStar.Position - Vector3.new(0, 3, 0), other)
        assert(other:GetAttribute("GuyStarReward_" .. showerStar.Name))
    end
    task.wait(.8)
    assert(player:GetAttribute("GuyCoins") == beforeShower + config.shower.value)
    waitFor("shower cleanup", function() return not shower:GetAttribute("Active") end, config.shower.duration + 2)
    print("GUY_STUDIO_PASS", "personalShowerStarsAndCleanup")

    visit(map.Words.lion.Position + Vector3.new(config.guardian.offset, 2.7, 0))
    phase("battle")
    waitFor("guardian victory", function() return player:GetAttribute("GuyGuardianWon") end, 15)
    phase("victory")
    phase("upgradeLion")
    assert(player:GetAttribute("GuyLionLevel") == 2)
    if other then assert(other:GetAttribute("GuyLionLevel") == 1 and not other:GetAttribute("GuyGuardianWon")) end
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
    assert(not game:GetService("PhysicsService"):CollisionGroupsAreCollidable(gate.CollisionGroup, avatar.HumanoidRootPart.CollisionGroup))
    if other then
        assert(not other:GetAttribute("GuyWorldOneComplete"))
        assert(game:GetService("PhysicsService"):CollisionGroupsAreCollidable(gate.CollisionGroup, other.Character.HumanoidRootPart.CollisionGroup))
    end
end
local ok, err = pcall(run)
if not ok then warn("GUY_STUDIO_FAIL", err) end
studio:EndTest(if ok then "PASS" else tostring(err))
