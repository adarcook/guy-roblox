-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end
local p = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage")
local world = workspace:WaitForChild("RunningIsland")
local reply = shared:WaitForChild("GuySmokeReply")
local gui = p:WaitForChild("PlayerGui"):WaitForChild("RunningIslandHUD")
local function waitFor(label, finder)
    local limit = os.clock() + 8
    repeat local value = finder(); if value then return value end; task.wait(.05) until os.clock() > limit
    error("Client timed out: " .. label)
end
local function answer(id)
    waitFor(id .. " challenge", function() return gui.Recognition.Visible end)
    shared.RecognitionAnswer:FireServer(id, id)
    waitFor(id .. " answer", function() return p:GetAttribute("GuySolved_" .. id) end)
end
local function verify(phase)
    if phase == "betLocked" then
        assert(not p:GetAttribute("GuyGuardianWon") and not gui.Recognition.Visible)
    elseif phase == "aleph" then
        answer("lion")
    elseif phase == "lion" then
        local pet = waitFor("lion follower", function() return world:FindFirstChild("lion") end)
        waitFor("lion near player", function() return (pet:GetPivot().Position - p.Character.HumanoidRootPart.Position).Magnitude < 14 end)
    elseif phase == "battle" then
        assert(not p:GetAttribute("GuyGuardianWon"))
        assert(world:FindFirstChild("Guardian"))
    elseif phase == "victory" then
        assert(p:GetAttribute("GuyGuardianWon"))
    elseif phase == "bet" then
        answer("balloon")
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
