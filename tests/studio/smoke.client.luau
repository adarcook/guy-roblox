-- This driver runs only in the local Studio test copy.
if not game:GetService("RunService"):IsStudio() or game.PlaceId ~= 0 or game.GameId ~= 0 then return end
local p = game:GetService("Players").LocalPlayer
local shared = game:GetService("ReplicatedStorage")
local world = workspace:WaitForChild("RunningIsland")
local reply = shared:WaitForChild("GuySmokeReply")
local gui = p:WaitForChild("PlayerGui"):WaitForChild("RunningIslandHUD")
local soundService = game:GetService("SoundService")
local voices = require(script.Parent:WaitForChild("Voices"))
local narrationChapters = require(script.Parent:WaitForChild("NarrationChapters"))
local function waitFor(label, finder, timeout)
    local limit = os.clock() + (timeout or 8)
    repeat local value = finder(); if value then return value end; task.wait(.05) until os.clock() > limit
    error("Client timed out: " .. label)
end
local function waitForNarration(key)
    local soundId = voices[key]
    assert(soundId, "Missing narration asset: " .. key)
    soundId = "rbxassetid://" .. soundId
    local sound = waitFor(key .. " narration start", function()
        for _, candidate in soundService:GetChildren() do
            if candidate:IsA("Sound") and candidate.SoundId == soundId and candidate.IsLoaded and candidate.IsPlaying then
                return candidate
            end
        end
    end, 45)
    local before = sound.TimePosition
    task.wait(.3)
    local after = sound.TimePosition
    assert(after > before, string.format("Narration TimePosition did not advance for %s: %s -> %s", key, before, after))
    print("GUY_NARRATION_ADVANCED", key, soundId, before, after, sound.TimeLength)
    local deadline = os.clock() + 45
    while sound.IsPlaying and os.clock() < deadline do task.wait(.05) end
    assert(not sound.IsPlaying, "Narration did not finish: " .. key)
    print("GUY_NARRATION_FINISHED", key)
end
local function answer(id)
    waitFor(id .. " challenge", function() return gui.Recognition.Visible end)
    local token = gui.Recognition:GetAttribute("ChallengeToken")
    assert(type(token) == "number", "Missing current challenge token for " .. id)
    shared.RecognitionAnswer:FireServer(id, if id == "lion" then "balloon" else "lion", token)
    waitFor(id .. " incorrect-answer retry", function()
        return string.find(gui.Recognition.TextLabel.Text, "♡", 1, true) ~= nil
    end)
    shared.RecognitionAnswer:FireServer(id, id, token)
    shared.RecognitionAnswer:FireServer(id, id, token)
    waitFor(id .. " answer", function() return p:GetAttribute("GuySolved_" .. id) end)
end
local function answerFinal(id)
    local letter = ({lion="א", balloon="ב", camel="ג"})[id]
    waitFor("castle " .. id .. " challenge", function()
        return gui.Recognition.Visible and string.find(gui.Recognition.TextLabel.Text, letter, 1, true) ~= nil
    end)
    local token = gui.Recognition:GetAttribute("ChallengeToken")
    assert(type(token) == "number", "Missing castle challenge token for " .. id)
    shared.RecognitionAnswer:FireServer(id, id, token)
end
local function verify(phase)
    if phase == "islandSpawn" then
        local letterWorld = p.PlayerGui:WaitForChild("LetterWorld")
        assert(p:GetAttribute("GuyAdventure") == false and gui.Enabled and not letterWorld.Enabled)
    elseif phase == "adventureGate" then
        local letterWorld = p.PlayerGui.LetterWorld
        local prompt = world.Scenery.AdventureGate.ProximityPrompt
        prompt:InputHoldBegin()
        task.wait(prompt.HoldDuration + .15)
        prompt:InputHoldEnd()
        waitFor("adventure GUI", function() return p:GetAttribute("GuyAdventure") and letterWorld.Enabled and not gui.Enabled end)
        assert(shared.Adventure:InvokeServer(0, "island"))
        waitFor("island GUI", function() return not p:GetAttribute("GuyAdventure") and not letterWorld.Enabled and gui.Enabled end)
    elseif phase == "betLocked" then
        assert(not p:GetAttribute("GuyGuardianWon") and not gui.Recognition.Visible)
    elseif phase == "challengeOpened" or phase == "challengeStillOpen" then
        assert(gui.Recognition.Visible, "Letter challenge did not open")
    elseif phase == "challengeClosed" then
        waitFor("challenge to close after leaving the pad", function() return not gui.Recognition.Visible end)
    elseif phase == "aleph" then
        answer("lion")
    elseif phase == "practice" then
        local prompt = world.Words.lion.Practice
        assert(prompt.Enabled)
        prompt:InputHoldBegin()
        task.wait(.15)
        prompt:InputHoldEnd()
        answer("lion")
        waitFor("egg reveal", function() return gui.PracticeEgg.Visible and gui.PracticeEgg.ViewportFrame.Visible end)
    elseif phase == "upgradeLion" then
        shared.UpgradeHero:FireServer("lion")
        waitFor("lion level two", function() return p:GetAttribute("GuyLionLevel") == 2 end)
    elseif phase == "leave" then
        local studio = game:GetService("StudioTestService")
        assert(studio:CanLeaveTest())
        task.delay(.5, function() studio:LeaveTest() end)
    elseif phase == "lion" then
        local pet = waitFor("lion follower", function() return world:FindFirstChild("lion") end)
        waitFor("lion near player", function() return (pet:GetPivot().Position - p.Character.HumanoidRootPart.Position).Magnitude < 14 end)
    elseif phase == "cloudVictory" then
        assert(not p:GetAttribute("GuyGuardianWon"))
        assert(not gui.Recognition.Visible)
        assert(world.ForestCloud.Center.Status.Caption.Text == "ניצחון! ✨")
    elseif phase == "battle" then
        assert(not p:GetAttribute("GuyGuardianWon"))
        assert(world:FindFirstChild("Guardian"))
    elseif phase == "victory" then
        assert(p:GetAttribute("GuyGuardianWon"))
    elseif phase == "bet" then
        answer("balloon")
    elseif phase == "balloonFlight" then
        local root = p.Character.HumanoidRootPart
        local startY = root.Position.Y
        shared.HeroAbility:FireServer()
        waitFor("balloon lift", function() return p.Character.HumanoidRootPart.Position.Y > startY + 2 end)
    elseif phase == "skyTreasure" then
        assert(p:GetAttribute("GuyStarReward_sky_island_treasure"))
    elseif phase == "gimel" then
        for _, event in {"introduction", "objective", "letter"} do
            waitForNarration(narrationChapters.treasure_desert[event])
        end
        waitForNarration("camel_question")
        answer("camel")
    elseif phase == "camelRide" then
        task.wait(2.6)
        shared.HeroAbility:FireServer()
        waitFor("camel ride", function() return p:GetAttribute("GuyMounted") end)
    elseif phase == "desertTreasure" then
        assert(p:GetAttribute("GuyStarReward_desert_oasis_treasure"))
    elseif phase == "castle" then
        local letters = {"lion", "balloon", "camel"}
        for index, id in ipairs(letters) do
            answerFinal(id)
            if index < #letters then task.wait(1.1) end
        end
    elseif phase == "complete" then
        assert(p:GetAttribute("GuyWorldOneComplete"))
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
