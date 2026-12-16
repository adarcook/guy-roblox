-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end

local p = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage")
local world = workspace:WaitForChild("RunningIsland")
local cue = shared:WaitForChild("SimulatorCue")
local reply = shared:WaitForChild("GuySmokeReply")
local gui = p:WaitForChild("PlayerGui")
local simulator = gui:WaitForChild("RunningIslandHUD")
local legacy = gui:WaitForChild("LetterWorld")
local result
cue.OnClientEvent:Connect(function(kind, detail) result = {kind, detail} end)

local function waitFor(label, finder)
    local limit = os.clock() + 7
    repeat
        local value = finder()
        if value then return value end
        task.wait(.05)
    until os.clock() > limit
    error("Client timed out: " .. label)
end

local function trigger(prompt)
    task.wait(.4)
    prompt:InputHoldBegin()
    task.wait(.11)
    prompt:InputHoldEnd()
end

local function verify(phase)
    local egg = world.Scenery.Nest.ProximityPrompt
    if phase == "spawn" then
        assert(simulator.Enabled and simulator.Speed.Text:find("16", 1, true))
    elseif phase == "short" or phase == "hatch1" or phase == "hatch2" then
        result = nil
        trigger(egg)
        waitFor(phase .. " result", function() return result ~= nil end)
        if phase == "short" then
            assert(result[1] == "short" and result[2] == 10)
        else
            assert(result[1] == "pet" and result[2] == (if phase == "hatch1" then "lion" else "camel"))
        end
    elseif phase == "word" then
        assert(result and result[1] == "word" and result[2] == "lion")
        waitFor("recognition challenge", function() return simulator.Recognition.Visible end)
        assert(not world.Words.lion:FindFirstChild("SolvedItem"))
        result = nil
        shared.RecognitionAnswer:FireServer("lion", "camel")
        waitFor("wrong answer", function() return result and result[1] == "answer" end)
        assert(result[2] == false and not p:GetAttribute("GuySolved_lion"))
        assert(p:GetAttribute("GuyCoins") == 32 and not world.Words.lion:FindFirstChild("SolvedItem"))
        result = nil
        shared.RecognitionAnswer:FireServer("lion", "lion")
        waitFor("correct answer", function() return result and result[1] == "answer" end)
        assert(result[2] == true)
        waitFor("revealed animal", function() return world.Words.lion:FindFirstChild("SolvedItem") end)
    elseif phase == "pet" then
        local pet = waitFor("following camel", function() return world:FindFirstChild("camel") end)
        assert((pet:GetPivot().Position - p.Character.HumanoidRootPart.Position).Magnitude < 14)
    elseif phase == "adventure" then
        local gate = world.Scenery.AdventureGate
        local camera = workspace.CurrentCamera
        local root = p.Character.HumanoidRootPart
        camera.CameraType = Enum.CameraType.Scriptable
        camera.CFrame = CFrame.lookAt(root.Position + Vector3.new(0, 5, -9), gate.Position + Vector3.new(0, 2, 0))
        trigger(gate.ProximityPrompt)
        print("GUY_STUDIO_GATE", (gate.Position - root.Position).Magnitude, p:GetAttribute("GuyAdventure"))
        waitFor("letter camera", function() return legacy.Enabled and not simulator.Enabled end)
    elseif phase == "legacy" then
        local rpc = shared:WaitForChild("Adventure")
        local s = rpc:InvokeServer(0, "sync")
        assert(s.phase == "home")
        s = rpc:InvokeServer(s.round, "start", 1)
        assert(s.phase == "find")
        task.wait(.12)
        s = rpc:InvokeServer(s.round, "pick", "lion")
        assert(s.phase == "play")
        task.wait(.12)
        s = rpc:InvokeServer(s.round, "touch", 1)
        assert(s.phase == "won" and s.bag.lion)
        s = rpc:InvokeServer(s.round, "island")
        assert(s.phase == "home")
        waitFor("avatar camera", function() return simulator.Enabled and not legacy.Enabled end)
    end
end

local function handle()
    local phase = p:GetAttribute("GuySmokePhase")
    if not phase then return end
    local ok, err = pcall(verify, phase)
    reply:FireServer(phase, if ok then "ok" else tostring(err))
end
p:GetAttributeChangedSignal("GuySmokePhase"):Connect(handle)
handle()
