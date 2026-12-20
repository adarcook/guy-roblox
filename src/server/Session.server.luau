local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage")
local Game = require(shared:WaitForChild("Game"))
local Progress = require(shared:WaitForChild("Progress"))
local Simulator = require(shared:WaitForChild("Simulator"))
local Recognition = require(shared:WaitForChild("Recognition"))
local Config = require(shared:WaitForChild("SimulatorConfig"))
local Island = require(script.Parent:WaitForChild("RunningIsland"))
local Village = require(script.Parent:WaitForChild("Village"))

Players.CharacterAutoLoads = false
Players.RespawnTime = 2.5
local lighting = game:GetService("Lighting")
lighting.ClockTime, lighting.Brightness = 14.25, 2
lighting.OutdoorAmbient = Color3.fromHex("b1c4db")
local island, spawn, eggPrompt, gatePrompt = Island.build(Config)
Island.decorateEnvironment()
local coinParts, wordParts = island.Coins:GetChildren(), island.Words:GetChildren()
local chestFolder = island.Scenery:WaitForChild("TreasureChests")
local castleGate = island.Scenery:WaitForChild("Castle"):WaitForChild("Gate")
local firstPickup = Config.coins[1]
local islandOrigin = island.Coins:FindFirstChild("1").Position
    - Vector3.new(firstPickup[1], 2.25, firstPickup[2])
local cloud = island.ForestCloud.Center
local shower = island.StarShower
local showerStars = shower.Stars:GetChildren()
Village.registerCollisionGroups(castleGate)
local village = Village.start(island, islandOrigin, cloud.Position, shower.Center.Position)
local store = if game.GameId ~= 0 and not RunService:IsStudio()
    then game:GetService("DataStoreService"):GetDataStore("GuyCollection_v1") else nil
local sessions = {}
local cue = Instance.new("RemoteEvent")
cue.Name, cue.Parent = "SimulatorCue", shared

local function save(player, session)
    if not store or session.saving or session.saved == session.version then return end
    session.saving = true
    local version = session.version
    local earned = table.clone(session.state.bag)
    local simulator = Simulator.restore(session.simulator)
    local ok = pcall(function()
        store:UpdateAsync(tostring(player.UserId), function(old)
            old = if type(old) == "table" then old else {}
            local record = Progress.merge(old, earned)
            record._simulator = Simulator.merge(old._simulator, simulator)
            return record
        end)
    end)
    session.saving = false
    if ok then
        session.saved = version
    else
        warn("Guy collection write failed")
    end
    session.state.offline = session.loadFailed or not ok
end

local function updatePlayer(player, session)
    local state = session.simulator
    local speed = Simulator.speed(state)
    if player:GetAttribute("GuyMounted") == true and session.mountSeat then
        speed += Simulator.camelSpeedBonus(state.camelLevel)
    end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.WalkSpeed = speed end
    player:SetAttribute("GuySpeed", speed)
    player:SetAttribute("GuyCoins", Simulator.coins(state))
    player:SetAttribute("GuyEggs", state.eggs)
    player:SetAttribute("GuyLionLevel", state.lionLevel)
    player:SetAttribute("GuyBalloonLevel", state.balloonLevel)
    player:SetAttribute("GuyCamelLevel", state.camelLevel)
    player:SetAttribute("GuyWorldOneComplete", state.rewards[Config.rewardIds.worldOne] == true)
    if player:GetAttribute("GuyMounted") == nil then player:SetAttribute("GuyMounted", false) end
end

local function dismount(player, session, humanoid)
    local seat = session.mountSeat
    session.mountSeat = nil
    if seat then seat:Destroy() end
    if humanoid and humanoid.Parent then humanoid.Sit = false end
    player:SetAttribute("GuyMounted", false)
    updatePlayer(player, session)
end

local function setAdventure(player, session, active)
    session.adventure = active
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored = active end
    player:SetAttribute("GuyAdventure", active)
end

local function join(player)
    if sessions[player] then return end
    local session = {version = 0, saved = 0, adventure = false, battle = {}}
    sessions[player] = session
    local ok, data = false, nil
    if store then
        ok, data = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
    end
    if session.closing or player.Parent ~= Players then return end
    local saved = if ok and type(data) == "table" then data else {}
    session.state = Game.new(Progress.merge(saved, {}))
    session.simulator = Simulator.restore(saved._simulator)
    player:SetAttribute("GuyRescuedPet", session.simulator.lastPet)
    session.loadFailed = not ok
    session.state.offline = not ok
    player:SetAttribute("GuyAdventure", false)
    session.battle.won = session.simulator.rewards[Config.rewardIds.guardianVictory] == true
    player:SetAttribute("GuyGuardianWon", session.battle.won)
    player:SetAttribute("GuyMounted", false)
    player:SetAttribute("GuyFoundAnimal", next(session.simulator.words) ~= nil)
    for id, record in session.simulator.learning do
        if record.completed then player:SetAttribute("GuySolved_" .. id, true) end
    end
    for id in session.simulator.collected do player:SetAttribute("GuyCoin" .. id, true) end
    for id in session.simulator.rewards do player:SetAttribute("GuyStarReward_" .. id, true) end
    for _, chest in Config.chests do
        player:SetAttribute("GuyChest_" .. chest.id, session.simulator.rewards[chest.rewardId] == true)
    end
    player.RespawnLocation = spawn
    player.CharacterAdded:Connect(function(character)
        Village.trackCharacter(player, character)
        if session.mountSeat then session.mountSeat:Destroy(); session.mountSeat = nil end
        player:SetAttribute("GuyMounted", false)
        local root = character:WaitForChild("HumanoidRootPart")
        local humanoid = character:WaitForChild("Humanoid")
        root.Anchored = session.adventure
        updatePlayer(player, session)
        humanoid.Died:Connect(function()
            task.delay(Players.RespawnTime, function()
                if player.Parent == Players and player.Character == character and not session.closing then
                    player:LoadCharacterAsync()
                end
            end)
        end)
    end)
    updatePlayer(player, session)
    player:LoadCharacterAsync()
end

local function activeAvatar(player, session)
    if not session or not session.state or session.closing or session.adventure then return nil end
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if not humanoid or humanoid.Health <= 0 then return nil end
    return character:FindFirstChild("HumanoidRootPart")
end

local function padContains(pad, position, x, z)
    local delta = position - pad.Position
    return math.abs(delta.Y) < 6 and math.abs(delta.X) <= x and math.abs(delta.Z) <= z
end

local function syncChallenge(player, session)
    cue:FireClient(player, "challengeSync", session.challenge, session.challengeToken)
end

local function clearChallenge(player, session)
    if session.challenge == nil and session.chest == nil then return end
    Recognition.clear(session)
    session.chest = nil
    syncChallenge(player, session)
end

local function challengeContains(session, id, root)
    if session.finalActive then
        return (root.Position - castleGate.Position).Magnitude <= 9
    end
    if session.chest then
        local chest = chestFolder:FindFirstChild(session.chest)
        return chest ~= nil and (chest.Position - root.Position).Magnitude <= 8
    end
    local pad = island.Words:FindFirstChild(id)
    return pad ~= nil and padContains(pad, root.Position, 10, 10)
end

local function grantStarReward(player, session, id)
    if not Simulator.reward(session.simulator, id) then return false end
    session.version += 1
    player:SetAttribute("GuyStarReward_" .. id, true)
    updatePlayer(player, session)
    task.defer(save, player, session)
    cue:FireClient(player, "starReward", id, Config.starRewards[id].value)
    return true
end

local function newCloudBattle()
    return {hits = 0, fighters = {}, npc = {hits = 0}}
end

local cloudBattle, cloudResetAt = newCloudBattle(), 0
local cloudArrivalAt, cloudEndsAt, cloudVictoryEndsAt = 0, 0, 0
local cloudCaption = cloud.Status.Caption
local cloudName = "הענן השובב"
local function updateCloudLabel()
    cloudCaption.Text = if cloudBattle.won then "ניצחון! ✨" else cloudName .. "\n" .. string.rep("♥ ", Config.cloud.hits - cloudBattle.hits)
end
local function finishCloud(now)
    village.assisting = false
    cloudResetAt = now + Config.cloud.reset
    cloud:SetAttribute("Phase", "idle")
    cloudCaption.Text = "☁"
    cloudBattle = newCloudBattle()
end
cloud:SetAttribute("Phase", "idle")
cloudCaption.Text = "☁"

task.spawn(function()
    local fighters, watchers = {}, {}
    local showerStartsAt, showerEndsAt = os.clock() + Config.shower.firstDelay, 0
    while task.wait(.2) do
        local now = os.clock()
        table.clear(watchers)
        table.clear(fighters)
        local activePlayers = false
        for player, session in sessions do
            local root = activeAvatar(player, session)
            if not root then continue end
            activePlayers = true
            if village.showerActive and now < showerEndsAt then
                for _, star in showerStars do
                    if not session.simulator.rewards[star.Name] and (root.Position - star.Position).Magnitude <= Config.shower.radius then
                        grantStarReward(player, session, star.Name)
                    end
                end
            end
            if now < cloudResetAt or cloudBattle.won then continue end
            local distance = (root.Position - cloud.Position).Magnitude
            if distance <= Config.cloud.watchRadius then
                watchers[player] = true
                if distance <= Config.cloud.radius and not session.challenge and not session.finalActive then
                    local state = session.simulator
                    if Simulator.hasLion(state) and state.lastPet == "lion" then
                        fighters[player] = state
                    elseif now >= (session.cloudHintAt or 0) then
                        session.cloudHintAt = now + 8
                        cue:FireClient(player, "cloudGuide", Simulator.hasLion(state))
                    end
                end
            end
        end
        if village.showerActive and now >= showerEndsAt then
            village.showerActive = false
            shower:SetAttribute("Active", false)
            showerStartsAt = now + Config.shower.interval
        elseif not village.showerActive and activePlayers and now >= showerStartsAt then
            village.showerActive, showerEndsAt = true, now + Config.shower.duration
            shower:SetAttribute("Active", true)
        end

        local phase = cloud:GetAttribute("Phase")
        if phase == "victory" then
            if now >= cloudVictoryEndsAt then finishCloud(now) end
        elseif phase == "idle" then
            if next(watchers) then
                cloud:SetAttribute("Phase", "arrival")
                updateCloudLabel()
                village.assisting = true
                cloudArrivalAt, cloudEndsAt = now + Config.cloud.arrival, now + Config.cloud.duration
            end
        elseif not next(watchers) or now >= cloudEndsAt then
            finishCloud(now)
        elseif now >= cloudArrivalAt then
            if phase == "arrival" then cloud:SetAttribute("Phase", "battle") end
            local helper = village.helper
            local npcReady = helper ~= nil and (helper.Position - village.assistPosition).Magnitude < 5
            local attacks, npcStruck = Simulator.cooperativeStep(cloudBattle, fighters, npcReady, now)
            if npcStruck then village.cheer:Play() end
            if attacks or npcStruck then
                updateCloudLabel()
                cloud.Color = Color3.fromHex(if cloudBattle.won then "ffe494" else "ddd1ff")
                task.delay(.25, function() cloud.Color = Color3.fromHex("9e8be3") end)
            end
            if attacks then
                local strikers = {}
                for _, player in attacks do
                    cue:FireClient(player, "cloudStrike")
                    table.insert(strikers, player.UserId)
                end
                for player in watchers do cue:FireClient(player, "cloudTeamStrike", strikers) end
            end
            if cloudBattle.won then
                village.assisting = false
                cloudVictoryEndsAt = now + Config.cloud.victory
                cloud:SetAttribute("Phase", "victory")
                if village.cheer then village.cheer:Play() end
                for player, fighter in cloudBattle.fighters do
                    if fighter.contributed and fighters[player] then
                        if not grantStarReward(player, sessions[player], Config.cloud.rewardId) then
                            cue:FireClient(player, "cloudVictory")
                        end
                    end
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(.12) do
        for player, session in sessions do
            local root = activeAvatar(player, session)
            if not root then continue end
            local position = root.Position
            for _, part in ipairs(coinParts) do
                if (part.Position - position).Magnitude <= 3.7 and Simulator.collect(session.simulator, part.Name) then
                    session.version += 1
                    player:SetAttribute("GuyCoin" .. part.Name, true)
                    updatePlayer(player, session)
                    cue:FireClient(player, "coin", part.Name)
                end
            end
            local secretPosition = islandOrigin + Vector3.new(Config.secretStar.position[1], 0, Config.secretStar.position[2])
            local secretDelta = position - secretPosition
            if math.abs(secretDelta.Y) < 8 and Vector3.new(secretDelta.X, 0, secretDelta.Z).Magnitude <= Config.secretStar.radius then
                grantStarReward(player, session, Config.rewardIds.secretStar)
            end
            if Simulator.hasLearned(session.simulator, "balloon") then
                local skySpec = Config.skyTreasure.position
                local skyPosition = islandOrigin + Vector3.new(skySpec[1], skySpec[2], skySpec[3])
                if (position - skyPosition).Magnitude <= 8 then
                    grantStarReward(player, session, Config.rewardIds.skyTreasure)
                end
            end
            if Simulator.hasLearned(session.simulator, "camel") then
                local desertSpec = Config.desertTreasure.position
                local desertPosition = islandOrigin + Vector3.new(desertSpec[1], desertSpec[2], desertSpec[3])
                if (position - desertPosition).Magnitude <= Config.desertTreasure.radius then
                    grantStarReward(player, session, Config.rewardIds.desertTreasure)
                end
            end
            local visited
            for _, part in ipairs(wordParts) do
                if padContains(part, position, 10, 10) then
                    visited = part.Name
                    break
                end
            end
            local nearbyChest
            for _, spec in Config.chests do
                local chestPart = chestFolder:FindFirstChild(spec.id)
                if chestPart and (chestPart.Position - position).Magnitude <= 8 then
                    nearbyChest = spec
                    break
                end
            end
            local atCastle = (position - castleGate.Position).Magnitude <= 9
            if session.challenge and not challengeContains(session, session.challenge, root) then
                clearChallenge(player, session)
            end
            if not atCastle then session.finalActive, session.finalIndex = false, nil end
            local aleph = island.Words.lion
            local arena = aleph.Position + Vector3.new(Config.guardian.offset, 2.7, 0)
            local nearby = (Vector3.new(position.X, arena.Y, position.Z) - arena).Magnitude <= Config.guardian.radius
                and math.abs(position.Y - arena.Y) < 8
            local event, hits = Simulator.guardianStep(session.simulator, session.battle, nearby, os.clock())
            if event == "locked" or (visited == "balloon" and not session.battle.won and not nearby) then
                if os.clock() >= (session.guardianHintAt or 0) then
                    session.guardianHintAt = os.clock() + 5
                    local hint = if Simulator.hasLion(session.simulator) then "guardianGuide"
                        elseif event == "locked" then "guardianLocked" else "betLocked"
                    cue:FireClient(player, hint)
                end
            elseif event then
                cue:FireClient(player, "guardianBattle", event, hits)
                if event == "won" then
                    player:SetAttribute("GuyGuardianWon", true)
                    grantStarReward(player, session, Config.rewardIds.guardianVictory)
                end
            end
            if visited == "camel" and not Simulator.hasLearned(session.simulator, "balloon") then
                if os.clock() >= (session.heroGateHintAt or 0) then
                    session.heroGateHintAt = os.clock() + 4
                    cue:FireClient(player, "heroLocked", "camel")
                end
                clearChallenge(player, session)
                session.visited = "camel"
                continue
            end
            if visited == "balloon" and not session.battle.won then
                clearChallenge(player, session)
                session.visited = nil
                continue
            end
            if nearbyChest and not session.simulator.rewards[nearbyChest.rewardId] then
                if not Simulator.hasLearned(session.simulator, nearbyChest.letter) then
                    if os.clock() >= (session.chestHintAt or 0) then
                        session.chestHintAt = os.clock() + 5
                        cue:FireClient(player, "chestLocked", nearbyChest.letter)
                    end
                else
                    if session.challenge ~= nearbyChest.letter or session.chest ~= nearbyChest.id then
                        session.chest, session.visited = nearbyChest.id, nil
                        local token = Recognition.issue(session, nearbyChest.letter)
                        cue:FireClient(player, "chest", nearbyChest.id, nearbyChest.letter, token)
                    end
                end
                continue
            end
            if visited and visited ~= session.visited and not Simulator.hasLearned(session.simulator, visited) then
                session.chest = nil
                local token = Recognition.issue(session, visited)
                cue:FireClient(player, "word", visited, token)
            end
            if not visited and not nearbyChest and not atCastle then
                clearChallenge(player, session)
                session.finalActive, session.finalIndex = false, nil
            end
            session.visited = visited

            if atCastle and not session.simulator.rewards[Config.rewardIds.worldOne] then
                if Simulator.canEnterCastle(session.simulator) then
                    if not session.finalActive then
                        session.finalActive, session.finalIndex = true, 1
                        local token = Recognition.issue(session, "lion")
                        cue:FireClient(player, "finalQuestion", "lion", token)
                    end
                elseif os.clock() >= (session.castleHintAt or 0) then
                    session.castleHintAt = os.clock() + 5
                    local missing = if not Simulator.hasLearned(session.simulator, "lion") then "lion"
                        elseif not session.simulator.rewards[Config.rewardIds.guardianVictory] then "guardian"
                        elseif not session.simulator.worldProgress.balloonUsed or not session.simulator.rewards[Config.rewardIds.skyTreasure] then "balloon"
                        elseif not Simulator.hasLearned(session.simulator, "camel") or not session.simulator.worldProgress.camelRode or not session.simulator.rewards[Config.rewardIds.desertTreasure] then "camel"
                        else "letters"
                    cue:FireClient(player, "castleLocked", missing)
                end
            end
        end
    end
end)

-- Every hero purchase uses the same authoritative star balance and save path.
local function upgradeHero(player, hero)
    local session = sessions[player]
    local root = activeAvatar(player, session)
    if not root or hero ~= session.simulator.lastPet then return end
    local level, reason = Simulator.upgradeHero(session.simulator, hero)
    if level then
        session.version += 1
        updatePlayer(player, session)
        task.defer(save, player, session)
    end
    cue:FireClient(player, "heroUpgrade", hero, level, reason)
end

local upgradeLion = Instance.new("RemoteEvent")
upgradeLion.Name = "UpgradeLion"
upgradeLion.OnServerEvent:Connect(function(player)
    upgradeHero(player, "lion")
end)
upgradeLion.Parent = shared

local upgradeSelectedHero = Instance.new("RemoteEvent")
upgradeSelectedHero.Name = "UpgradeHero"
upgradeSelectedHero.OnServerEvent:Connect(function(player, hero)
    if type(hero) == "string" then upgradeHero(player, hero) end
end)
upgradeSelectedHero.Parent = shared

local heroAbility = Instance.new("RemoteEvent")
heroAbility.Name = "HeroAbility"
heroAbility.OnServerEvent:Connect(function(player)
    local session = sessions[player]
    local root = activeAvatar(player, session)
    if not root or os.clock() < (session.abilityReadyAt or 0) then return end
    local hero = session.simulator.lastPet
    if not Simulator.hasHero(session.simulator, hero) then return end
    session.abilityReadyAt = os.clock() + 2.5
    if hero == "balloon" then
        root.AssemblyLinearVelocity = Vector3.new(root.AssemblyLinearVelocity.X, Simulator.balloonLift(session.simulator.balloonLevel), root.AssemblyLinearVelocity.Z)
        session.simulator.worldProgress.balloonUsed = true
    elseif hero == "camel" then
        local character = player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            if session.mountSeat and session.mountSeat.Parent then
                dismount(player, session, humanoid)
            else
                local seat = Instance.new("Seat")
                local seatHeight = Simulator.camelSeatHeight(session.simulator.camelLevel)
                seat.Name, seat.Size = "CamelSeat", Vector3.new(2.2, seatHeight, 2.2)
                seat.CFrame, seat.Transparency = root.CFrame * CFrame.new(0, -1.3, 0), 1
                seat.CanCollide, seat.CanTouch, seat.Massless = true, false, true
                seat.Parent = character
                session.mountSeat = seat
                seat:Sit(humanoid)
                player:SetAttribute("GuyMounted", true)
                updatePlayer(player, session)
                seat:GetPropertyChangedSignal("Occupant"):Connect(function()
                    if session.mountSeat == seat and seat.Parent and seat.Occupant ~= humanoid then
                        dismount(player, session, humanoid)
                    end
                end)
                session.simulator.worldProgress.camelRode = true
                session.version += 1
                task.defer(save, player, session)
            end
        end
    elseif hero == "lion" then
        -- Lion's practical ability is the faster, automatic guardian attack cadence.
    else
        return
    end
    cue:FireClient(player, "heroAbility", hero)
    session.version += 1
    task.defer(save, player, session)
end)
heroAbility.Parent = shared

local selectHero = Instance.new("RemoteEvent")
selectHero.Name = "SelectHero"
selectHero.OnServerEvent:Connect(function(player)
    local session = sessions[player]
    if not activeAvatar(player, session) then return end
    local nextHero = Simulator.nextHero(session.simulator, session.simulator.lastPet)
    if not nextHero or nextHero == session.simulator.lastPet then return end
    if session.mountSeat then
        local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
        dismount(player, session, humanoid)
    end
    session.simulator.lastPet = nextHero
    session.version += 1
    player:SetAttribute("GuyRescuedPet", nextHero)
    task.defer(save, player, session)
end)
selectHero.Parent = shared

eggPrompt.Triggered:Connect(function(player)
    local session = sessions[player]
    local root = activeAvatar(player, session)
    if not root or (root.Position - eggPrompt.Parent.Position).Magnitude > eggPrompt.MaxActivationDistance + 1 then return end
    local pet, result = Simulator.hatch(session.simulator)
    if pet then
        session.version += 1
        updatePlayer(player, session)
    end
    local nextEgg = Config.eggs[session.simulator.eggs + 1]
    cue:FireClient(player, if pet then "pet" else result, pet or (nextEgg and nextEgg.cost))
end)

gatePrompt.Triggered:Connect(function(player)
    local session = sessions[player]
    local root = activeAvatar(player, session)
    if root and (root.Position - gatePrompt.Parent.Position).Magnitude <= gatePrompt.MaxActivationDistance + 1 then
        clearChallenge(player, session)
        session.finalActive, session.finalIndex, session.visited = false, nil, nil
        setAdventure(player, session, true)
    end
end)

for _, pad in wordParts do
    pad.Practice.Triggered:Connect(function(player)
        local session = sessions[player]
        local root = activeAvatar(player, session)
        local id = pad.Name
        if not root or session.challenge or session.finalActive or not Simulator.hasLearned(session.simulator, id)
            or not padContains(pad, root.Position, 8, 8) then return end
        local token = Recognition.issue(session, id)
        cue:FireClient(player, "practice", id, token)
    end)
end

local answer = Instance.new("RemoteEvent")
answer.Name = "RecognitionAnswer"
answer.OnServerEvent:Connect(function(player, id, choice, token)
    local session = sessions[player]
    local root = activeAvatar(player, session)
    if not root or not Recognition.matches(session, id, token) then
        if session then syncChallenge(player, session) end
        return
    end
    if not challengeContains(session, id, root) then
        clearChallenge(player, session)
        return
    end
    local wasLearned = Simulator.hasLearned(session.simulator, id)
    local result, rewarded = Simulator.answer(session.simulator, id, choice, os.time())
    if result == nil then
        syncChallenge(player, session)
        return
    end
    session.version += 1
    local revealEgg = result and not session.chest and not session.finalActive
    local discovered = false
    if result then
        discovered = Simulator.discover(session.simulator, id) ~= nil
        Recognition.clear(session)
        player:SetAttribute("GuySolved_" .. id, true)
        if session.chest then
            local chestId = session.chest
            for _, chest in Config.chests do
                if chest.id == chestId then
                    grantStarReward(player, session, chest.rewardId)
                    player:SetAttribute("GuyChest_" .. chest.id, true)
                    break
                end
            end
            session.chest = nil
        elseif not wasLearned or session.finalActive then
            player:SetAttribute("GuyFoundAnimal", true)
            session.simulator.lastPet = id
            player:SetAttribute("GuyRescuedPet", id)
        end
        if session.finalActive then
            session.finalIndex += 1
            if session.finalIndex <= 3 then
                local nextLetter = Config.heroes[session.finalIndex]
                local sequence = session.challengeSequence
                task.delay(.8, function()
                    local currentRoot = activeAvatar(player, session)
                    if currentRoot and session.finalActive and session.challengeSequence == sequence
                        and challengeContains(session, nextLetter, currentRoot) then
                        local nextToken = Recognition.issue(session, nextLetter)
                        cue:FireClient(player, "finalQuestion", nextLetter, nextToken)
                    end
                end)
            else
                session.finalActive, session.finalIndex = false, nil
                Recognition.clear(session)
                if Simulator.canCompleteWorldOne(session.simulator) then
                    cue:FireClient(player, "castleComplete")
                    grantStarReward(player, session, Config.rewardIds.worldOne)
                end
            end
        end
        updatePlayer(player, session)
        task.defer(save, player, session)
    end
    cue:FireClient(player, "answer", result, discovered, rewarded, id, token, revealEgg)
end)
answer.Parent = shared

local cancelAnswer = Instance.new("RemoteEvent")
cancelAnswer.Name = "RecognitionCancel"
cancelAnswer.OnServerEvent:Connect(function(player, id, token)
    local session = sessions[player]
    if session and Recognition.matches(session, id, token) then
        Recognition.clear(session)
        session.chest = nil
        syncChallenge(player, session)
    end
end)
cancelAnswer.Parent = shared

local rpc = Instance.new("RemoteFunction")
rpc.Name = "Adventure"
rpc.OnServerInvoke = function(player, round, verb, value)
    local session = sessions[player]
    if not session or not session.state or session.closing or not session.adventure then return nil end
    local state = session.state
    if verb == "island" then
        Game.step(state, state.round, "home")
        setAdventure(player, session, false)
        return state
    end
    if verb == "sync" then return state end
    if os.clock() < (session.next or 0) then return state, "busy" end
    session.next = os.clock() + .09
    local result = Game.step(state, round, verb, value)
    if result == "reward" then
        session.version += 1
        task.defer(save, player, session)
    end
    return state, result
end
rpc.Parent = shared

Players.PlayerAdded:Connect(join)
for _, player in Players:GetPlayers() do task.spawn(join, player) end
task.spawn(function()
    while task.wait(30) do
        for player, session in sessions do task.spawn(save, player, session) end
    end
end)

local function leave(player)
    local session = sessions[player]
    if not session or session.closing then return end
    session.closing = true
    while session.saving do task.wait() end
    if session.state then save(player, session) end
    sessions[player] = nil
end
Players.PlayerRemoving:Connect(leave)
game:BindToClose(function()
    for player in sessions do task.spawn(leave, player) end
    while next(sessions) do task.wait() end
end)
