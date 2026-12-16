local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local shared = game:GetService("ReplicatedStorage")
local Game = require(shared:WaitForChild("Game"))
local Progress = require(shared:WaitForChild("Progress"))
local Simulator = require(shared:WaitForChild("Simulator"))
local Config = require(shared:WaitForChild("SimulatorConfig"))
local Island = require(script.Parent:WaitForChild("RunningIsland"))

Players.CharacterAutoLoads = false
Players.RespawnTime = 2.5
local lighting = game:GetService("Lighting")
lighting.ClockTime, lighting.Brightness = 14.25, 2
lighting.OutdoorAmbient = Color3.fromHex("b1c4db")
local island, spawn, eggPrompt, gatePrompt = Island.build(Config)
local coinParts, wordParts, flagParts = island.Coins:GetChildren(), island.Words:GetChildren(), island.Flags:GetChildren()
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
    local character = player.Character
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    if humanoid then humanoid.WalkSpeed = speed end
    player:SetAttribute("GuySpeed", speed)
    player:SetAttribute("GuyCoins", Simulator.coins(state))
    player:SetAttribute("GuyEggs", state.eggs)
end

local function setAdventure(player, session, active)
    session.adventure = active
    local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if root then root.Anchored = active end
    player:SetAttribute("GuyAdventure", active)
end

local function join(player)
    if sessions[player] then return end
    local session = {version = 0, saved = 0, flag = 1, adventure = false}
    sessions[player] = session
    local ok, data = false, nil
    if store then
        ok, data = pcall(function() return store:GetAsync(tostring(player.UserId)) end)
    end
    if session.closing or player.Parent ~= Players then return end
    local saved = if ok and type(data) == "table" then data else {}
    session.state = Game.new(Progress.merge(saved, {}))
    session.simulator = Simulator.restore(saved._simulator)
    session.loadFailed = not ok
    session.state.offline = not ok
    player:SetAttribute("GuyAdventure", false)
    player:SetAttribute("GuyFoundAnimal", next(session.simulator.words) ~= nil)
    for id in session.simulator.collected do player:SetAttribute("GuyCoin" .. id, true) end
    player.RespawnLocation = spawn
    player.CharacterAdded:Connect(function(character)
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

task.spawn(function()
    while task.wait(.12) do
        for player, session in sessions do
            local root = activeAvatar(player, session)
            if not root then continue end
            local position = root.Position
            for _, part in ipairs(flagParts) do
                if padContains(part, position, part.Size.X / 2, part.Size.Z / 2 + .5) then
                    local nextFlag = Simulator.train(session.simulator, tonumber(part.Name), session.flag)
                    if nextFlag then
                        session.flag = nextFlag
                        session.version += 1
                        updatePlayer(player, session)
                        cue:FireClient(player, "train", if session.simulator.training < Config.maxTraining then nextFlag else 0)
                    end
                end
            end
            for _, part in ipairs(coinParts) do
                if (part.Position - position).Magnitude <= 3.7 and Simulator.collect(session.simulator, part.Name) then
                    session.version += 1
                    player:SetAttribute("GuyCoin" .. part.Name, true)
                    updatePlayer(player, session)
                    cue:FireClient(player, "coin")
                end
            end
            local visited
            for _, part in ipairs(wordParts) do
                if padContains(part, position, 10, 10) then
                    visited = part.Name
                    break
                end
            end
            if visited and visited ~= session.visited then
                local earned = Simulator.discover(session.simulator, visited) ~= nil
                if earned then
                    session.version += 1
                    updatePlayer(player, session)
                end
                session.challenge = visited
                player:SetAttribute("GuyFoundAnimal", true)
                cue:FireClient(player, "word", visited, earned, not (session.simulator.learning[visited] and session.simulator.learning[visited].completed))
            end
            session.visited = visited
        end
    end
end)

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
        setAdventure(player, session, true)
    end
end)

local answer = Instance.new("RemoteEvent")
answer.Name = "RecognitionAnswer"
answer.OnServerEvent:Connect(function(player, id, choice)
    local session = sessions[player]
    if not activeAvatar(player, session) or id ~= session.challenge then return end
    local result = Simulator.answer(session.simulator, id, choice)
    if result == nil then return end
    session.version += 1
    if result then session.challenge = nil; updatePlayer(player, session) end
    cue:FireClient(player, "answer", result)
end)
answer.Parent = shared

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
