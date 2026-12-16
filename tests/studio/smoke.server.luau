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
        waitFor(name, function() return current == name end)
        assert(detail == "ok", tostring(detail))
        print("GUY_STUDIO_PASS", name)
    end
    assert(not map:FindFirstChild("Flags"))
    visit(map.Words.balloon.Position)
    phase("betLocked")
    visit(map.Words.lion.Position)
    phase("aleph")
    waitFor("lion learned", function() return player:GetAttribute("GuySolved_lion") end)
    phase("lion")
    local config = require(shared.SimulatorConfig)
    visit(map.Words.balloon.Position + Vector3.new(-config.guardian.offset, 0, 0))
    phase("battle")
    waitFor("guardian victory", function() return player:GetAttribute("GuyGuardianWon") end, 15)
    phase("victory")
    visit(map.Words.balloon.Position)
    phase("bet")
    waitFor("Bet learned", function() return player:GetAttribute("GuySolved_balloon") end)
end
local ok, err = pcall(run)
if not ok then warn("GUY_STUDIO_FAIL", err) end
studio:EndTest(if ok then "PASS" else tostring(err))
