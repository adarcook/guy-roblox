local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("SimulatorConfig"))
local Levels = require(ReplicatedStorage:WaitForChild("Levels"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Art = require(script.Parent:WaitForChild("Art"))
local world = workspace:WaitForChild("RunningIsland")
local cue = ReplicatedStorage:WaitForChild("SimulatorCue")
local landmarks = world:WaitForChild("Words")
local pickups = world:WaitForChild("Coins")
local eggPrompt = world:WaitForChild("Scenery"):WaitForChild("Nest"):WaitForChild("ProximityPrompt")

local root = Instance.new("ScreenGui")
root.Name = "RunningIslandHUD"
root.ResetOnSpawn = false
root.ScreenInsets = Enum.ScreenInsets.CoreUISafeInsets
root.Parent = player:WaitForChild("PlayerGui")

local function label(name, position, size, color, limit, button)
    local item = Instance.new(if button then "TextButton" else "TextLabel")
    item.Name = name
    item.AnchorPoint = Vector2.new(.5, 0)
    item.Position, item.Size = position, size
    item.BackgroundColor3 = Color3.fromHex(color)
    item.TextColor3 = Color3.fromHex("fff8e5")
    item.Font, item.TextScaled = Enum.Font.GothamBold, true
    item.TextDirection, item.AutoLocalize = Enum.TextDirection.RightToLeft, false
    item.BorderSizePixel = 0
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 13)
    corner.Parent = item
    local bounds = Instance.new("UITextSizeConstraint")
    bounds.MinTextSize, bounds.MaxTextSize = 12, limit
    bounds.Parent = item
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 7), UDim.new(0, 7)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 5), UDim.new(0, 5)
    pad.Parent = item
    item.Parent = root
    return item
end

local speed = label("Speed", UDim2.fromScale(.81, 0), UDim2.new(.29, 0, 0, 44), "284964", 24)
local coins = label("Coins", UDim2.fromScale(.5, 0), UDim2.new(.29, 0, 0, 44), "80511f", 24)
local pets = label("Pets", UDim2.fromScale(.19, 0), UDim2.new(.29, 0, 0, 44), "674782", 24)
local note = label("Tip", UDim2.new(.5, 0, 0, 53), UDim2.new(.83, 0, 0, 47), "284964", 25)
local replay = label("Replay", UDim2.new(.5, 0, 0, 107), UDim2.new(.42, 0, 0, 48), "674782", 22, true)
for _, entry in {speed, coins, pets, note, replay} do
    local size = Instance.new("UISizeConstraint")
    size.MaxSize = Vector2.new(if entry == note then 460 elseif entry == replay then 150 else 220, 100)
    size.Parent = entry
end
-- Keep the three counters together on wide displays.
local function layout()
    local width = math.min(root.AbsoluteSize.X * .31, 226)
    for index, entry in {pets, coins, speed} do
        entry.Position = UDim2.new(.5, (index - 2) * width, 0, 0)
        entry.Size = UDim2.fromOffset(math.max(0, width - 7), 44)
    end
end
root:GetPropertyChangedSignal("AbsoluteSize"):Connect(layout)
layout()

local byId = {}
for index, level in Levels do
    byId[level.id] = level
    local marker = if Config.words[level.id] then landmarks:WaitForChild(level.id) else nil
    if marker then
        local item = Art.item(marker, level.id, index)
        item:PivotTo(CFrame.new(marker.Position + Vector3.new(0, .28, 0)))
        local banner = Instance.new("BillboardGui")
        banner.Size = UDim2.fromOffset(54, 54)
        banner.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
        banner.MaxDistance, banner.AlwaysOnTop = 35, true
        banner.Parent = marker
        local letter = Instance.new("TextLabel")
        letter.Size, letter.BackgroundColor3 = UDim2.fromScale(1, 1), Color3.fromHex("674782")
        letter.TextColor3, letter.Text = Color3.fromHex("fff8e5"), level.letter
        letter.TextScaled, letter.Font = true, Enum.Font.GothamBold
        local rounding = Instance.new("UICorner")
        rounding.CornerRadius = UDim.new(.4, 0)
        rounding.Parent = letter
        letter.Parent = banner
    end
end
for index in ipairs(Config.coins) do
    local coin = pickups:WaitForChild(tostring(index))
    local attribute = "GuyCoin" .. coin.Name
    local function visibility()
        coin.LocalTransparencyModifier = if player:GetAttribute(attribute) then 1 else 0
    end
    player:GetAttributeChangedSignal(attribute):Connect(visibility)
    visibility()
end

local lastWord, follower, followPose
local noteVersion = 0
local speechUntil = 0
local function announce(text, duration)
    noteVersion += 1
    local version = noteVersion
    note.Text, note.Visible = text, true
    task.delay(duration, function()
        if noteVersion == version then note.Visible = false end
    end)
end
local function speak(id)
    local level = byId[id]
    lastWord = id
    replay.Visible = Audio.has(id)
    speechUntil = os.clock() + 2.5
    if Audio.has(id) then Audio.play(id) else Audio.feedback(true) end
    return level.letter .. "  •  " .. level.word
end

local function stats()
    speed.Text = "מהירות " .. (player:GetAttribute("GuySpeed") or Config.baseSpeed)
    coins.Text = "מטבעות " .. (player:GetAttribute("GuyCoins") or 0)
    local hatched = player:GetAttribute("GuyEggs") or 0
    pets.Text = "חיות " .. hatched .. "/" .. #Config.eggs
    local nextEgg = Config.eggs[hatched + 1]
    eggPrompt.Enabled = nextEgg ~= nil and root.Enabled
    if nextEgg then eggPrompt.ObjectText = nextEgg.cost .. " מטבעות" end
end
local function updatePet()
    if follower then follower:Destroy() end
    follower, followPose = nil, nil
    local egg = Config.eggs[player:GetAttribute("GuyEggs") or 0]
    if egg and root.Enabled then
        follower = Art.item(workspace, egg.pet, 1)
        follower:ScaleTo(.52)
    end
end
local function mode()
    root.Enabled = not player:GetAttribute("GuyAdventure")
    updatePet()
    if root.Enabled then announce("רצים בעקבות המטבעות!", 4) end
end
for _, name in {"GuySpeed", "GuyCoins", "GuyEggs"} do
    player:GetAttributeChangedSignal(name):Connect(stats)
end
player:GetAttributeChangedSignal("GuyEggs"):Connect(updatePet)
player:GetAttributeChangedSignal("GuyAdventure"):Connect(mode)
stats()
mode()
replay.Text, replay.Visible = "שמע שוב", false
replay.Activated:Connect(function()
    if lastWord then announce(speak(lastWord), 3) end
end)

-- A persistent world marker follows the first coin, then the lion.
local guide = Instance.new("BillboardGui")
guide.Name, guide.Size = "Guide", UDim2.fromOffset(80, 80)
guide.StudsOffsetWorldSpace = Vector3.new(0, 5, 0)
guide.AlwaysOnTop, guide.MaxDistance = true, 1000
guide.Parent = root
local arrow = Instance.new("TextLabel")
arrow.Size, arrow.BackgroundTransparency = UDim2.fromScale(1, 1), 1
arrow.Text, arrow.TextColor3, arrow.TextScaled = "⬇", Color3.fromHex("ffe34a"), true
arrow.TextStrokeTransparency = 0
arrow.Parent = guide
local function updateGuide()
    if player:GetAttribute("GuyFoundAnimal") then guide.Enabled = false; return end
    guide.Enabled = true
    guide.Adornee = if not player:GetAttribute("GuyCoin1") then pickups:FindFirstChild("1") else landmarks:FindFirstChild("lion")
end
player:GetAttributeChangedSignal("GuyCoin1"):Connect(updateGuide)
player:GetAttributeChangedSignal("GuyFoundAnimal"):Connect(updateGuide)
updateGuide()

local challenge = Instance.new("Frame")
challenge.Name, challenge.Size = "Recognition", UDim2.new(.8, 0, 0, 190)
challenge.Position, challenge.AnchorPoint = UDim2.new(.5, 0, .5, 0), Vector2.new(.5, .5)
challenge.BackgroundColor3, challenge.Visible = Color3.fromHex("493d77"), false
challenge.Parent = root
local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(520, 190)
constraint.Parent = challenge
local heading = Instance.new("TextLabel")
heading.Size, heading.BackgroundTransparency = UDim2.new(1, -45, 0, 55), 1
heading.TextColor3, heading.TextScaled, heading.Font = Color3.new(1, 1, 1), true, Enum.Font.GothamBold
heading.Parent = challenge
local close = Instance.new("TextButton")
close.Size, close.Position = UDim2.fromOffset(44, 44), UDim2.new(1, -44, 0, 0)
close.Text, close.TextScaled = "×", true
close.Parent = challenge
close.Activated:Connect(function() challenge.Visible = false end)
local choices = {}
local challengeId
for i = 1, 3 do
    local button = Instance.new("TextButton")
    button.Size, button.Position = UDim2.new(1/3, -10, 0, 120), UDim2.new((i-1)/3, 5, 0, 60)
    button.BackgroundColor3, button.Text = Color3.fromHex("f9e8c7"), ""
    button.Parent = challenge
    local view = Instance.new("ViewportFrame")
    view.Size, view.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    view.Parent = button
    local camera = Instance.new("Camera")
    camera.Parent, view.CurrentCamera = view, camera
    local model = Instance.new("WorldModel")
    model.Parent = view
    choices[i] = {button = button, model = model, camera = camera}
    button.Activated:Connect(function()
        if challenge.Visible and choices[i].id and challengeId then
            ReplicatedStorage:WaitForChild("RecognitionAnswer"):FireServer(challengeId, choices[i].id)
        end
    end)
end
local function showChallenge(id)
    challengeId = id
    local order = {"lion", "balloon", "camel"}
    for i = #order, 2, -1 do local j = math.random(i); order[i], order[j] = order[j], order[i] end
    heading.Text = byId[id].letter .. "  ❔"
    for i, choice in choices do
        choice.model:ClearAllChildren()
        choice.id = order[i]
        local item = Art.item(choice.model, choice.id, i)
        item:PivotTo(CFrame.new())
        local center, size = item:GetBoundingBox()
        local distance = math.max(size.X, size.Y, size.Z) * 1.7
        choice.camera.CFrame = CFrame.lookAt(center.Position + Vector3.new(distance, distance * .5, distance), center.Position)
    end
    challenge.Visible = true
end

local eggHintAt = 0
cue.OnClientEvent:Connect(function(kind, detail, earned, eligible)
    if not root.Enabled then return end
    if kind == "coin" then
        if os.clock() >= speechUntil then Audio.feedback(false) end
    elseif kind == "train" then
        Audio.feedback(false)
        local next = if detail == 1 then "לדגל הכחול!" elseif detail == 2 then "לדגל הכתום!" else "הגעת לשיא המהירות!"
        announce("+1 מהירות   •   " .. next, 3)
    elseif kind == "word" then
        local word = speak(detail)
        announce(if earned then word .. "   +" .. Config.wordReward else word, 6)
        if eligible then showChallenge(detail) end
    elseif kind == "answer" then
        Audio.feedback(detail)
        if detail then challenge.Visible = false; announce("⭐ +" .. Config.learningReward, 4) else heading.Text = byId[challengeId].letter .. "  ♡" end
    elseif kind == "pet" then
        announce("חבר חדש!   " .. speak(detail), 4)
    elseif os.clock() >= eggHintAt then
        eggHintAt = os.clock() + 1
        announce(if kind == "short" then "לביצה צריך " .. detail .. " מטבעות" else "כל החיות איתך!", 3)
    end
end)

RunService.RenderStepped:Connect(function(dt)
    if not follower then return end
    local character = player.Character
    local torso = character and character:FindFirstChild("HumanoidRootPart")
    if not torso or torso.Position.Y < -5 then
        follower.Parent = nil
        followPose = nil
        return
    end
    if follower.Parent ~= world then follower.Parent = world end
    local target = torso.CFrame * CFrame.new(3.1, -2.4 + .32 * math.sin(os.clock() * 6), 3)
        * CFrame.Angles(0, math.pi, 0)
    followPose = if followPose then followPose:Lerp(target, 1 - math.exp(-dt * 9)) else target
    follower:PivotTo(followPose)
end)
