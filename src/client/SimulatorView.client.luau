local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local player = Players.LocalPlayer
local Config = require(ReplicatedStorage:WaitForChild("SimulatorConfig"))
local Simulator = require(ReplicatedStorage:WaitForChild("Simulator"))
local Levels = require(ReplicatedStorage:WaitForChild("Levels"))
local Audio = require(script.Parent:WaitForChild("Audio"))
local Art = require(script.Parent:WaitForChild("Art"))
local NarrationChapters = require(script.Parent:WaitForChild("NarrationChapters"))
local world = workspace:WaitForChild("RunningIsland")
local cue = ReplicatedStorage:WaitForChild("SimulatorCue")
local landmarks = world:WaitForChild("Words")
local pickups = world:WaitForChild("Coins")
local chestFolder = world:WaitForChild("Scenery"):WaitForChild("TreasureChests")
local eggPrompt = world:WaitForChild("Scenery"):WaitForChild("Nest"):WaitForChild("ProximityPrompt")
local castleGate = world.Scenery:WaitForChild("Castle"):WaitForChild("Gate")
local function updateCastleGate()
    castleGate.LocalTransparencyModifier = if player:GetAttribute("GuyWorldOneComplete") then .7 else 0
end
player:GetAttributeChangedSignal("GuyWorldOneComplete"):Connect(updateCastleGate)
updateCastleGate()
for _, id in Config.heroes do
    local prompt = landmarks:WaitForChild(id):WaitForChild("Practice")
    local attribute = "GuySolved_" .. id
    local function updatePracticePrompt()
        prompt.Enabled = player:GetAttribute(attribute) == true and not player:GetAttribute("GuyAdventure")
    end
    player:GetAttributeChangedSignal(attribute):Connect(updatePracticePrompt)
    player:GetAttributeChangedSignal("GuyAdventure"):Connect(updatePracticePrompt)
    updatePracticePrompt()
end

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
local pets = label("Pets", UDim2.fromScale(.19, 0), UDim2.new(.29, 0, 0, 44), "674782", 24, true)
pets.Text = "↻"
pets.TextXAlignment = Enum.TextXAlignment.Right
local selectedPreview = Instance.new("ViewportFrame")
selectedPreview.Name, selectedPreview.Position, selectedPreview.Size = "SelectedHeroPreview", UDim2.fromOffset(5, 2), UDim2.fromOffset(42, 40)
selectedPreview.BackgroundTransparency, selectedPreview.Active, selectedPreview.Parent = 1, false, pets
local panel = Instance.new("Frame")
panel.Name, panel.AnchorPoint = "HeroEvolutionPanel", Vector2.new(1, 0)
panel.Position, panel.Size = UDim2.new(1, -14, 0, 92), UDim2.fromOffset(300, 210)
panel.BackgroundColor3, panel.BackgroundTransparency = Color3.fromHex("fff2cf"), .05
panel.Visible, panel.Parent = false, root
Instance.new("UICorner", panel).CornerRadius = UDim.new(0, 18)
local stroke = Instance.new("UIStroke", panel)
stroke.Color, stroke.Thickness = Color3.fromHex("d99b38"), 3
local function panelText(name, text, position, size, color, fontSize)
    local item = Instance.new("TextLabel")
    item.Name, item.Text = name, text
    item.Position, item.Size = position, size
    item.BackgroundTransparency, item.TextColor3 = 1, Color3.fromHex(color)
    item.Font, item.TextScaled = Enum.Font.GothamBold, true
    item.TextDirection, item.Parent = Enum.TextDirection.RightToLeft, panel
    local constraint = Instance.new("UITextSizeConstraint", item)
    constraint.MinTextSize, constraint.MaxTextSize = 11, fontSize
    return item
end
local panelTitle = panelText("Title", "האריה שלי", UDim2.fromOffset(7, 3), UDim2.new(1, -14, 0, 29), "533b64", 23)
local currentView = Instance.new("ViewportFrame")
currentView.Name, currentView.Position, currentView.Size = "CurrentLion", UDim2.fromOffset(18, 37), UDim2.fromOffset(100, 82)
currentView.BackgroundColor3, currentView.Parent = Color3.fromHex("f9df9b"), panel
local nextView = Instance.new("ViewportFrame")
nextView.Name, nextView.Position, nextView.Size = "NextLion", UDim2.fromOffset(182, 37), UDim2.fromOffset(100, 82)
nextView.BackgroundColor3, nextView.Parent = Color3.fromHex("e3d3ff"), panel
for _, view in {currentView, nextView} do Instance.new("UICorner", view).CornerRadius = UDim.new(0, 12) end
local currentName = panelText("CurrentLevel", "שלב 1", UDim2.fromOffset(10, 112), UDim2.fromOffset(116, 23), "533b64", 16)
local nextName = panelText("NextLevel", "הבא", UDim2.fromOffset(174, 112), UDim2.fromOffset(116, 23), "533b64", 16)
local progressBack = Instance.new("Frame")
progressBack.Name, progressBack.Position, progressBack.Size = "StarProgress", UDim2.fromOffset(18, 139), UDim2.new(1, -36, 0, 12)
progressBack.BackgroundColor3, progressBack.Parent = Color3.fromHex("decfac"), panel
Instance.new("UICorner", progressBack).CornerRadius = UDim.new(1, 0)
local progressFill = Instance.new("Frame")
progressFill.Name, progressFill.Size = "Fill", UDim2.fromScale(0, 1)
progressFill.BackgroundColor3, progressFill.Parent = Color3.fromHex("f4bb35"), progressBack
Instance.new("UICorner", progressFill).CornerRadius = UDim.new(1, 0)
local upgrade = Instance.new("TextButton")
upgrade.Name, upgrade.Position, upgrade.Size = "HeroUpgrade", UDim2.fromOffset(16, 155), UDim2.new(1, -32, 0, 48)
upgrade.BackgroundColor3, upgrade.TextColor3 = Color3.fromHex("7953a3"), Color3.fromHex("fff8e5")
upgrade.Text, upgrade.Font, upgrade.TextScaled = "⭐ שדרוג", Enum.Font.GothamBlack, true
upgrade.Parent = panel
Instance.new("UICorner", upgrade).CornerRadius = UDim.new(0, 13)
local abilityButton = label("HeroAbility", UDim2.new(.5, 0, 1, -74), UDim2.fromOffset(190, 58), "2d7895", 20, true)
abilityButton.AnchorPoint = Vector2.new(.5, 1)
abilityButton.Visible = false
abilityButton.Active = true
local abilityButtonColor = abilityButton.BackgroundColor3
local abilityCoolingDown = false
local upgradeConstraint = Instance.new("UITextSizeConstraint", upgrade)
upgradeConstraint.MinTextSize, upgradeConstraint.MaxTextSize = 14, 22
local upgradeScale = Instance.new("UIScale", upgrade)
local pulseRunning = false
local previews = {}
local previewLevels = {}
local function preview(view, hero, level)
    local key = hero .. ":" .. level
    if previewLevels[view] == key then return end
    local prior = previews[view]
    if prior then prior:Destroy() end
    local oldCamera = view:FindFirstChildWhichIsA("Camera")
    if oldCamera then oldCamera:Destroy() end
    local worldModel = Instance.new("WorldModel", view)
    view.Ambient, view.LightColor, view.LightDirection = Color3.fromHex("fff2cf"), Color3.fromHex("ffffff"), Vector3.new(-1, -1, -1)
    previews[view] = worldModel
    local model = Art.item(worldModel, hero, 1)
    Art.evolveHero(model, hero, level)
    model:ScaleTo(Art.heroScale(level))
    model:PivotTo(CFrame.new(0, -1.6, 0))
    local camera = Instance.new("Camera", view)
    view.CurrentCamera = camera
    camera.CFrame = CFrame.lookAt(Vector3.new(0, 2.1, 6.5), Vector3.new(0, 2.1, 0))
    previewLevels[view] = key
end
local availableAnnounced
local note = label("Tip", UDim2.new(.5, 0, 0, 53), UDim2.new(.83, 0, 0, 47), "284964", 25)
local replay = label("Replay", UDim2.new(.5, 0, 0, 107), UDim2.new(.42, 0, 0, 48), "674782", 22, true)
local replayKeys = {}
local storyPlayed = {}
local function narrateStory(chapter, events, fallback, onceKey, tail)
    if onceKey and storyPlayed[onceKey] then return false end
    if onceKey then storyPlayed[onceKey] = true end
    local configured = NarrationChapters[chapter]
    local keys, allConfigured = {}, configured ~= nil
    for _, event in events do
        local key = configured and configured[event]
        if not key then allConfigured = false; break end
        table.insert(keys, key)
    end
    local ready = allConfigured
    if ready then
        for _, key in keys do if not Audio.has(key) then ready = false; break end end
    end
    if not ready then keys = fallback or {} end
    local usable = {}
    for _, key in keys do if Audio.has(key) then table.insert(usable, key) end end
    for _, key in tail or {} do if Audio.has(key) then table.insert(usable, key) end end
    if #usable == 0 then return false end
    replayKeys, replay.Visible = usable, true
    replay.Text = "שמע שוב 🔊"
    Audio.sequence(usable, 3)
    return true
end
local function chapterForHero(hero)
    return if hero == "balloon" then "sky_islands" elseif hero == "camel" then "treasure_desert" else "forest"
end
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
        local banner = Instance.new("BillboardGui")
        banner.Size = UDim2.fromOffset(88, 88)
        banner.StudsOffsetWorldSpace = Vector3.new(0, 5.5, 0)
        banner.MaxDistance, banner.AlwaysOnTop = 180, true
        banner.Parent = marker
        local letter = Instance.new("TextLabel")
        letter.Size, letter.BackgroundColor3 = UDim2.fromScale(1, 1), Color3.fromHex("674782")
        letter.TextColor3, letter.Text = Color3.fromHex("fff8e5"), level.letter
        letter.TextScaled, letter.Font = true, Enum.Font.GothamBold
        local rounding = Instance.new("UICorner")
        rounding.CornerRadius = UDim.new(.4, 0)
        rounding.Parent = letter
        local glow = Instance.new("UIStroke")
        glow.Color, glow.Thickness, glow.Transparency = Color3.fromHex("ffe899"), 4, .2
        glow.Parent = letter
        letter.Parent = banner
    end
end
for _, spec in Config.chests do
    local chest = chestFolder:WaitForChild(spec.id)
    local function chestVisibility()
        local hint = chest:FindFirstChild("ChestHint")
        if hint then hint.Enabled = player:GetAttribute("GuyChest_" .. spec.id) ~= true end
        local lid = chestFolder:FindFirstChild(spec.id .. "_Lid")
        if lid and player:GetAttribute("GuyChest_" .. spec.id) == true then
            lid.Color = Color3.fromHex("ffd36e")
        end
    end
    player:GetAttributeChangedSignal("GuyChest_" .. spec.id):Connect(chestVisibility)
    chestVisibility()
end
local coinVisuals = {}
local function starVisual(name, position, pixels, distance)
    local carrier = Instance.new("Part")
    carrier.Name, carrier.Size, carrier.Position = name, Vector3.one, position
    carrier.Anchored, carrier.Transparency = true, 1
    carrier.CanCollide, carrier.CanTouch, carrier.CanQuery = false, false, false
    carrier.Parent = world
    local billboard = Instance.new("BillboardGui")
    billboard.Name, billboard.Size = "GoldenStar", UDim2.fromOffset(pixels, pixels)
    billboard.StudsOffsetWorldSpace = Vector3.new(0, 0, 0)
    billboard.MaxDistance, billboard.AlwaysOnTop, billboard.Parent = distance, false, carrier
    local glyph = Instance.new("TextLabel")
    glyph.Name, glyph.Size, glyph.BackgroundTransparency = "Glyph", UDim2.fromScale(1, 1), 1
    glyph.Text, glyph.TextColor3 = "★", Color3.fromHex("ffe05b")
    glyph.TextStrokeColor3, glyph.TextStrokeTransparency = Color3.fromHex("b96326"), .12
    glyph.TextScaled, glyph.Font = true, Enum.Font.GothamBlack
    glyph.Parent = billboard
    local outline = Instance.new("UIStroke")
    outline.Color, outline.Thickness, outline.Transparency = Color3.fromHex("fff4b6"), 1.5, .08
    outline.Parent = glyph
    local light = Instance.new("PointLight")
    light.Color, light.Brightness, light.Range = Color3.fromHex("ffd65a"), 1.25, 10
    light.Parent = carrier
    local burst = Instance.new("ParticleEmitter")
    burst.Name, burst.Texture, burst.Rate = "StarBurst", "rbxasset://textures/particles/sparkles_main.dds", 0
    burst.Color = ColorSequence.new(Color3.fromHex("fff0a1"), Color3.fromHex("ffb636"))
    burst.Lifetime, burst.Speed, burst.SpreadAngle = NumberRange.new(.45, .8), NumberRange.new(4, 8), Vector2.new(180, 180)
    burst.LightEmission, burst.Size = .8, NumberSequence.new(.34, .04)
    burst.Parent = carrier
    return {part = carrier, label = glyph, light = light, burst = burst, base = position}
end

for index in ipairs(Config.coins) do
    local coin = pickups:WaitForChild(tostring(index))
    local visual = starVisual("StarPickup", coin.Position, 66, 55)
    coin.LocalTransparencyModifier = 1
    local attribute = "GuyCoin" .. coin.Name
    local function visibility()
        local collected = player:GetAttribute(attribute) == true
        visual.label.Visible, visual.light.Enabled = not collected, not collected
        if collected and visual.part.Parent then
            visual.burst:Emit(14)
            visual.part.Parent = nil
        end
    end
    player:GetAttributeChangedSignal(attribute):Connect(visibility)
    visibility()
    table.insert(coinVisuals, {visual = visual, index = index, attribute = attribute})
end

local firstPickup = Config.coins[1]
local islandOrigin = pickups:WaitForChild("1").Position - Vector3.new(firstPickup[1], 2.25, firstPickup[2])
local secretBase = islandOrigin + Vector3.new(Config.secretStar.position[1], 3, Config.secretStar.position[2])
local giantStar = starVisual("GiantSecretStar", secretBase + Vector3.new(0, 4, 0), 172, 120)
giantStar.light.Brightness, giantStar.light.Range = 3, 28
giantStar.part:SetAttribute("RewardId", Config.rewardIds.secretStar)
local function secretVisibility()
    local found = player:GetAttribute("GuyStarReward_" .. Config.rewardIds.secretStar) == true
    giantStar.label.Visible, giantStar.light.Enabled = not found, not found
    if found then giantStar.part.Parent = nil end
end
player:GetAttributeChangedSignal("GuyStarReward_" .. Config.rewardIds.secretStar):Connect(secretVisibility)
secretVisibility()

local skySpec = Config.skyTreasure.position
local skyTreasure = starVisual("SkyTreasure", islandOrigin + Vector3.new(skySpec[1], skySpec[2], skySpec[3]), 92, 100)
skyTreasure.part:SetAttribute("RewardId", Config.rewardIds.skyTreasure)
local function skyTreasureVisibility()
    local found = player:GetAttribute("GuyStarReward_" .. Config.rewardIds.skyTreasure) == true
    skyTreasure.label.Visible, skyTreasure.light.Enabled = not found, not found
    if found then skyTreasure.part.Parent = nil end
end
player:GetAttributeChangedSignal("GuyStarReward_" .. Config.rewardIds.skyTreasure):Connect(skyTreasureVisibility)
skyTreasureVisibility()

local desertSpec = Config.desertTreasure.position
local desertTreasure = starVisual("DesertTreasure", islandOrigin + Vector3.new(desertSpec[1], desertSpec[2], desertSpec[3]), 100, 105)
local physicalDesertStar = world:WaitForChild("Scenery"):WaitForChild("DesertTreasure")
physicalDesertStar.LocalTransparencyModifier = 1
desertTreasure.part:SetAttribute("RewardId", Config.rewardIds.desertTreasure)
local function desertTreasureVisibility()
    local found = player:GetAttribute("GuyStarReward_" .. Config.rewardIds.desertTreasure) == true
    desertTreasure.label.Visible, desertTreasure.light.Enabled = not found, not found
    if found then desertTreasure.part.Parent = nil end
end
player:GetAttributeChangedSignal("GuyStarReward_" .. Config.rewardIds.desertTreasure):Connect(desertTreasureVisibility)
desertTreasureVisibility()

local guardian = Instance.new("Part")
guardian.Name, guardian.Shape = "Guardian", Enum.PartType.Ball
guardian.Size = Vector3.new(5, 5, 5)
guardian.Color = Color3.fromHex("7862bc")
guardian.Anchored, guardian.CanCollide, guardian.CanTouch, guardian.CanQuery = true, false, false, false
guardian.Position = landmarks:WaitForChild("lion").Position + Vector3.new(Config.guardian.offset, 2.7, 0)
guardian.Parent = world
guardian.Transparency = 1
local guardianModel = ReplicatedStorage:WaitForChild("Guardian"):Clone()
guardianModel:ScaleTo(guardianModel:GetScale() * 5 / guardianModel:GetExtentsSize().Y)
for _, part in guardianModel:GetDescendants() do
    if part:IsA("BasePart") then
        part.Anchored = true
        part.CanCollide, part.CanTouch, part.CanQuery = false, false, false
    end
end
guardianModel.Parent = world
local face = Instance.new("BillboardGui")
face.Size, face.StudsOffsetWorldSpace = UDim2.fromOffset(110, 55), Vector3.new(0, 3.4, 0)
face.AlwaysOnTop, face.MaxDistance = true, 60
face.Parent = guardian
local health = Instance.new("TextLabel")
health.Size, health.BackgroundTransparency = UDim2.fromScale(1, 1), 1
health.Text, health.TextScaled, health.TextColor3 = string.rep("♥ ", Config.guardian.hits), true, Color3.fromHex("ff788b")
health.Parent = face
local eyes = Instance.new("BillboardGui")
eyes.Size, eyes.AlwaysOnTop = UDim2.fromOffset(65, 45), true
eyes.MaxDistance, eyes.Parent = 60, guardian
local expression = Instance.new("TextLabel")
expression.Size, expression.BackgroundTransparency = UDim2.fromScale(1, 1), 1
expression.Text, expression.TextScaled = "• ᴗ •", true
expression.Parent = eyes
local function guardianVisibility()
    local won = player:GetAttribute("GuyGuardianWon")
    guardianModel.Parent = if won then nil else world
    face.Enabled, eyes.Enabled = not won, false
end
player:GetAttributeChangedSignal("GuyGuardianWon"):Connect(guardianVisibility)
guardianVisibility()
local attackUntil = 0
local attackTarget = guardian
local forestCloud = world:WaitForChild("ForestCloud"):WaitForChild("Center")
local shower = world:WaitForChild("StarShower")
local showerStars = {}
for id in Config.shower.stars do
    local anchor = shower.Stars:WaitForChild(id)
    local visual = starVisual("ShowerStar", anchor.Position, 88, 90)
    visual.light:Destroy()
    showerStars[id] = visual
end
local guardianHome = guardian.Position
local lastWord, follower, followPose
local followerGroundParams = RaycastParams.new()
followerGroundParams.FilterType = Enum.RaycastFilterType.Exclude
followerGroundParams.RespectCanCollide = true
local followerGroundCharacter
local camelGroundCharacter, camelGroundOffset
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

local function rewardCelebration()
    local tweenService = game:GetService("TweenService")
    local debris = game:GetService("Debris")
    for i = 1, 18 do
        local star = Instance.new("TextLabel")
        star.Name, star.AnchorPoint = "RewardSparkle", Vector2.new(.5, .5)
        star.Position, star.Size = UDim2.fromScale(.5, .45), UDim2.fromOffset(math.random(20, 38), math.random(20, 38))
        star.BackgroundTransparency, star.Text = 1, if i % 3 == 0 then "✦" else "★"
        star.TextColor3 = if i % 2 == 0 then Color3.fromHex("ffe472") else Color3.fromHex("fff4bc")
        star.TextScaled, star.Font, star.Parent = true, Enum.Font.GothamBlack, root
        star.ZIndex = 10
        local target = UDim2.fromScale(math.random(12, 88) / 100, math.random(10, 82) / 100)
        tweenService:Create(star, TweenInfo.new(1.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
            Position = target,
            Rotation = math.random(-150, 150),
            TextTransparency = 1,
            TextStrokeTransparency = 1,
        }):Play()
        debris:AddItem(star, 1.4)
    end
end
local function speak(id)
    local level = byId[id]
    lastWord = id
    replayKeys = {id}
    replay.Visible = Audio.has(id)
    speechUntil = os.clock() + 2.5
    Audio.play(id)
    return level.letter .. "  •  " .. level.word
end

local function stats()
    speed.Text = "⚡ " .. (player:GetAttribute("GuySpeed") or Config.baseSpeed)
    coins.Text = "★ " .. (player:GetAttribute("GuyCoins") or 0)
    local hatched = player:GetAttribute("GuyEggs") or 0
    local selectedHero = player:GetAttribute("GuyRescuedPet")
    local heroIcon = if selectedHero == "lion" then "🦁" elseif selectedHero == "balloon" then "🎈" elseif selectedHero == "camel" then "🐪" else "🐾"
    pets.Text = heroIcon .. "  ↻"
    abilityButton.Visible = root.Enabled and (selectedHero == "balloon" or selectedHero == "camel")
    abilityButton.Text = if abilityCoolingDown then "⌛  רגע…" else if selectedHero == "balloon" then "🎈  ⬆" else if player:GetAttribute("GuyMounted") then "🐪  לרדת" else "🐪  לרכוב"
    abilityButton.BackgroundColor3 = if abilityCoolingDown then Color3.fromHex("6f7e86") else abilityButtonColor
    abilityButton.AutoButtonColor = not abilityCoolingDown
    local hero = if selectedHero == "lion" or selectedHero == "balloon" or selectedHero == "camel" then selectedHero else "lion"
    local heroKey = string.upper(string.sub(hero, 1, 1)) .. string.sub(hero, 2)
    local level = player:GetAttribute("Guy" .. heroKey .. "Level") or 1
    local upgrades = if hero == "lion" then Config.lionUpgrades else Config.heroUpgrades[hero]
    local nextUpgrade = upgrades and upgrades[level + 1]
    local balance = player:GetAttribute("GuyCoins") or 0
    local unlocked = player:GetAttribute("GuySolved_" .. hero) == true
    panel.Visible = root.Enabled and unlocked
    upgrade.Active = nextUpgrade ~= nil and balance >= nextUpgrade.cost
    upgrade.AutoButtonColor = upgrade.Active
    upgrade.Text = if nextUpgrade then (if upgrade.Active then "⭐ שדרוג!  " else "⭐ חסרים " .. (nextUpgrade.cost - balance) .. "  ") .. tostring(nextUpgrade.cost) else "הגיבור בשיאו!"
    upgrade.BackgroundColor3 = Color3.fromHex(if upgrade.Active then "e39a28" else "8b8991")
    if upgrade.Active and not pulseRunning then
        pulseRunning = true
        task.spawn(function()
            local tweenService = game:GetService("TweenService")
            while upgrade.Active and panel.Visible do
                tweenService:Create(upgradeScale, TweenInfo.new(.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Scale = 1.08}):Play()
                task.wait(.5)
                tweenService:Create(upgradeScale, TweenInfo.new(.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut), {Scale = 1}):Play()
                task.wait(.5)
            end
            upgradeScale.Scale, pulseRunning = 1, false
        end)
    end
    upgradeConstraint.MaxTextSize = if upgrade.Active then 22 else 17
    local labelNames = {
        lion = {"גור צעיר", "אריה חזק", "אריה משוריין", "אריה קסום", "אריה מלכותי"},
        balloon = {"בלון חבר", "בלון חזק", "בלון קסום"},
        camel = {"גמל חבר", "גמל מהיר", "גמל שומר אוצר"},
    }
    panelTitle.Text = if hero == "lion" then "האריה שלי" elseif hero == "balloon" then "הבלון שלי" else "הגמל שלי"
    currentName.Text = labelNames[hero][level] .. "  ⭐ " .. level
    nextName.Text = if nextUpgrade then labelNames[hero][level + 1] else "סיימנו!"
    preview(currentView, hero, level)
    preview(nextView, hero, if nextUpgrade then level + 1 else level)
    preview(selectedPreview, hero, level)
    local ratio = if nextUpgrade then math.clamp(balance / nextUpgrade.cost, 0, 1) else 1
    progressFill.Size = UDim2.fromScale(ratio, 1)
    local availableKey = hero .. ":" .. level
    if unlocked and nextUpgrade and balance >= nextUpgrade.cost and availableAnnounced ~= availableKey then
        availableAnnounced = availableKey
        announce(if hero == "lion" then "אפשר לחזק את האריה! ⭐" elseif hero == "balloon" then "אפשר לחזק את הבלון! ⭐" else "אפשר לחזק את הגמל! ⭐", 4)
        narrateStory(chapterForHero(hero), {"upgrade_ready"}, {"reward"}, "upgrade-ready-" .. availableKey)
    elseif not nextUpgrade then
        nextName.Text = "הגיבור בשיאו!"
    end
    local nextEgg = Config.eggs[hatched + 1]
    eggPrompt.Enabled = nextEgg ~= nil and root.Enabled and player:GetAttribute("GuySolved_" .. nextEgg.pet) == true
    if nextEgg then eggPrompt.ObjectText = nextEgg.cost .. " מטבעות" end
end
local function updatePet()
    if follower then follower:Destroy() end
    follower, followPose = nil, nil
    local egg = Config.eggs[player:GetAttribute("GuyEggs") or 0]
    local pet = if player:GetAttribute("GuySolved_lion") and not player:GetAttribute("GuyGuardianWon") then "lion" else player:GetAttribute("GuyRescuedPet") or (egg and egg.pet)
    if pet and root.Enabled then
        follower = Art.item(workspace, pet, 1)
        local heroKey = string.upper(string.sub(pet, 1, 1)) .. string.sub(pet, 2)
        local level = player:GetAttribute("Guy" .. heroKey .. "Level") or 1
        Art.evolveHero(follower, pet, level)
        follower:ScaleTo(Art.heroScale(level, .52))
        if pet == "lion" and level >= 3 then
            local shine = Instance.new("Highlight")
            shine.Name = "LionUpgradeGlow"
            shine.FillTransparency = .85
            shine.OutlineColor = if level >= 5 then Color3.fromHex("ffe37a") elseif level == 4 then Color3.fromHex("b68cff") else Color3.fromHex("ff9b55")
            shine.FillColor = shine.OutlineColor
            shine.Parent = follower
        end
    end
end
local function mode()
    root.Enabled = not player:GetAttribute("GuyAdventure")
    updatePet()
    if root.Enabled then announce("רצים בעקבות המטבעות!", 4) end
end
for _, name in {"GuySpeed", "GuyCoins", "GuyEggs", "GuyLionLevel", "GuyBalloonLevel", "GuyCamelLevel", "GuySolved_lion", "GuySolved_balloon", "GuySolved_camel", "GuyRescuedPet", "GuyMounted"} do
    player:GetAttributeChangedSignal(name):Connect(stats)
end
player:GetAttributeChangedSignal("GuyEggs"):Connect(updatePet)
for _, name in {"GuyLionLevel", "GuyBalloonLevel", "GuyCamelLevel"} do player:GetAttributeChangedSignal(name):Connect(updatePet) end
player:GetAttributeChangedSignal("GuyRescuedPet"):Connect(updatePet)
player:GetAttributeChangedSignal("GuySolved_lion"):Connect(updatePet)
player:GetAttributeChangedSignal("GuyGuardianWon"):Connect(updatePet)
player:GetAttributeChangedSignal("GuyAdventure"):Connect(mode)
stats()
mode()
narrateStory("forest", {"introduction", "objective"}, {"welcome", "lion_intro"}, "world-start")
upgrade.Activated:Connect(function()
    local hero = player:GetAttribute("GuyRescuedPet")
    if hero and player:GetAttribute("GuySolved_" .. hero) and upgrade.Active then
        ReplicatedStorage:WaitForChild("UpgradeHero"):FireServer(hero)
    end
end)
abilityButton.Activated:Connect(function()
    if not abilityButton.Active then return end
    abilityButton.Active = false
    abilityCoolingDown = true
    stats()
    ReplicatedStorage:WaitForChild("HeroAbility"):FireServer()
    task.delay(2.5, function()
        if abilityButton.Parent then
            abilityButton.Active = true
            abilityCoolingDown = false
            stats()
        end
    end)
end)
replay.Activated:Connect(function()
    if #replayKeys > 0 then
        Audio.sequence(replayKeys, 5)
    elseif lastWord then
        announce(speak(lastWord), 3)
    end
end)
pets.Activated:Connect(function()
    ReplicatedStorage:WaitForChild("SelectHero"):FireServer()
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
local edgeGuide = Instance.new("TextLabel")
edgeGuide.Name, edgeGuide.AnchorPoint = "GuideDirection", Vector2.new(.5, .5)
edgeGuide.Size, edgeGuide.BackgroundColor3 = UDim2.fromOffset(58, 58), Color3.fromHex("674782")
edgeGuide.Text, edgeGuide.TextColor3 = ">", Color3.fromHex("ffe34a")
edgeGuide.Font, edgeGuide.TextScaled, edgeGuide.TextStrokeTransparency = Enum.Font.GothamBlack, true, 0
edgeGuide.Visible, edgeGuide.ZIndex, edgeGuide.Parent = false, 10, root
Instance.new("UICorner", edgeGuide).CornerRadius = UDim.new(1, 0)
local edgeGuideStroke = Instance.new("UIStroke", edgeGuide)
edgeGuideStroke.Color, edgeGuideStroke.Thickness = Color3.fromHex("fff2a8"), 2
local function updateGuide()
    if shower:GetAttribute("Active") then
        for id, visual in showerStars do
            if not player:GetAttribute("GuyStarReward_" .. id) then
                guide.Enabled, guide.Adornee = true, visual.part
                return
            end
        end
    end
    if player:GetAttribute("GuySolved_lion") and not player:GetAttribute("GuyGuardianWon") then
        guide.Enabled, guide.Adornee = true, guardian
        return
    end
    if player:GetAttribute("GuyFoundAnimal") then guide.Enabled = false; return end
    guide.Enabled = true
    guide.Adornee = if not player:GetAttribute("GuyCoin1") then pickups:FindFirstChild("1") else landmarks:FindFirstChild("lion")
end
player:GetAttributeChangedSignal("GuyCoin1"):Connect(updateGuide)
player:GetAttributeChangedSignal("GuyFoundAnimal"):Connect(updateGuide)
player:GetAttributeChangedSignal("GuySolved_lion"):Connect(updateGuide)
player:GetAttributeChangedSignal("GuyGuardianWon"):Connect(updateGuide)
updateGuide()

local challenge = Instance.new("Frame")
challenge.Name, challenge.Size = "Recognition", UDim2.fromScale(.9, .55)
challenge.Position, challenge.AnchorPoint = UDim2.new(.5, 0, .5, 0), Vector2.new(.5, .5)
challenge.BackgroundColor3, challenge.Visible = Color3.fromHex("493d77"), false
challenge.Parent = root
local challengeCorner = Instance.new("UICorner")
challengeCorner.CornerRadius = UDim.new(0, 20)
challengeCorner.Parent = challenge
local challengeStroke = Instance.new("UIStroke")
challengeStroke.Color, challengeStroke.Thickness = Color3.fromHex("f6d880"), 3
challengeStroke.Parent = challenge
local constraint = Instance.new("UISizeConstraint")
constraint.MaxSize = Vector2.new(720, 320)
constraint.Parent = challenge
local heading = Instance.new("TextLabel")
heading.Size, heading.BackgroundTransparency = UDim2.new(1, -45, 0, 55), 1
heading.TextColor3, heading.TextScaled, heading.Font = Color3.new(1, 1, 1), true, Enum.Font.GothamBold
heading.Parent = challenge
local close = Instance.new("TextButton")
close.Name = "Close"
close.Size, close.Position = UDim2.fromOffset(44, 44), UDim2.new(1, -44, 0, 0)
close.Text, close.TextScaled = "×", true
close.Parent = challenge
local choices = {}
local challengeId
local challengeToken
local answerPending = false
local choiceStrokes = {}
local function resetAnswerButtons()
    answerPending = false
    for i, choice in choices do
        choice.button.Active = true
        choiceStrokes[i].Thickness, choiceStrokes[i].Transparency = 0, 1
    end
end
local function hideChallenge()
    challenge.Visible = false
    challenge:SetAttribute("ChallengeToken", nil)
    challengeId, challengeToken = nil, nil
    resetAnswerButtons()
end
close.Activated:Connect(function()
    if challengeId and challengeToken then
        ReplicatedStorage:WaitForChild("RecognitionCancel"):FireServer(challengeId, challengeToken)
    end
    hideChallenge()
end)
local questionReplay = Instance.new("TextButton")
questionReplay.Size, questionReplay.Position = UDim2.fromOffset(48, 48), UDim2.fromOffset(0, 0)
questionReplay.Text, questionReplay.TextScaled = "🔊", true
questionReplay.Parent = challenge
questionReplay.Activated:Connect(function()
    if challenge.Visible and challengeId then Audio.play(challengeId .. "_question") end
end)
for i = 1, 3 do
    local button = Instance.new("TextButton")
    button.Name = "Choice" .. i
    button.Size, button.Position = UDim2.new(1/3, -10, 1, -70), UDim2.new((i-1)/3, 5, 0, 60)
    button.BackgroundColor3, button.Text = Color3.fromHex("f9e8c7"), ""
    button.Parent = challenge
    local corner = Instance.new("UICorner")
    corner.CornerRadius = UDim.new(0, 16)
    corner.Parent = button
    local outline = Instance.new("UIStroke")
    outline.Thickness, outline.Transparency = 0, 1
    outline.Parent = button
    choiceStrokes[i] = outline
    local view = Instance.new("ViewportFrame")
    view.Size, view.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    view.Parent = button
    local camera = Instance.new("Camera")
    camera.FieldOfView = 20
    camera.Parent, view.CurrentCamera = view, camera
    local model = Instance.new("WorldModel")
    model.Parent = view
    choices[i] = {button = button, view = view, model = model, camera = camera}
    button.Activated:Connect(function()
        if not challenge.Visible or answerPending or not choices[i].id or not challengeId or not challengeToken then return end
        answerPending = true
        heading.Text = "בודקים את התשובה…"
        for index, candidate in choices do
            candidate.button.Active = false
            choiceStrokes[index].Thickness = if index == i then 5 else 0
            choiceStrokes[index].Transparency = if index == i then 0 else 1
            choiceStrokes[index].Color = Color3.fromHex("f6d880")
        end
        ReplicatedStorage:WaitForChild("RecognitionAnswer"):FireServer(challengeId, choices[i].id, challengeToken)
    end)
end
local function frameChoice(choice)
    local item = choice.model:FindFirstChildWhichIsA("Model")
    local width, height = choice.view.AbsoluteSize.X, choice.view.AbsoluteSize.Y
    if not item or width < 1 or height < 1 then return end
    -- Frame the visible parts separately, so empty corners of the model's
    -- combined bounding box do not unnecessarily push the camera back.
    local points = {}
    local minimum, maximum = Vector3.new(math.huge, math.huge, math.huge), Vector3.new(-math.huge, -math.huge, -math.huge)
    for _, part in item:GetDescendants() do
        if part:IsA("BasePart") and part.Transparency < 1 then
            for _, x in {-1, 1} do
                for _, y in {-1, 1} do
                    for _, z in {-1, 1} do
                        local point = part.CFrame:PointToWorldSpace(Vector3.new(x * part.Size.X, y * part.Size.Y, z * part.Size.Z) / 2)
                        table.insert(points, point)
                        minimum = minimum:Min(point)
                        maximum = maximum:Max(point)
                    end
                end
            end
        end
    end
    if #points == 0 then return end
    local center = (minimum + maximum) / 2
    local vertical = math.tan(math.rad(choice.camera.FieldOfView) / 2) * .94
    local horizontal = vertical * width / height
    local distance = 0
    for _, point in points do
        local offset = point - center
        distance = math.max(distance, offset.Z + math.abs(offset.X) / horizontal, offset.Z + math.abs(offset.Y) / vertical)
    end
    choice.camera.CFrame = CFrame.lookAt(center + Vector3.new(0, 0, distance), center)
end
for _, choice in choices do
    choice.view:GetPropertyChangedSignal("AbsoluteSize"):Connect(function() frameChoice(choice) end)
end
local eggRevealVersion = 0
local eggReveal = label("PracticeEgg", UDim2.new(.5, 0, .34, 0), UDim2.fromOffset(160, 160), "583d8f", 74)
eggReveal.Visible, eggReveal.ZIndex = false, 11
local eggTextBounds = eggReveal:FindFirstChildOfClass("UITextSizeConstraint")
local eggHero = Instance.new("ViewportFrame")
eggHero.Size, eggHero.Position = UDim2.fromScale(.95, .76), UDim2.fromScale(.025, .015)
eggHero.BackgroundTransparency, eggHero.ZIndex, eggHero.Parent = 1, 12, eggReveal
local eggScale = Instance.new("UIScale", eggReveal)
local function revealPracticeEgg(hero, stars)
    eggRevealVersion += 1
    local version = eggRevealVersion
    eggHero.Visible = false
    eggReveal.Visible, eggReveal.Text = true, "🥚"
    eggTextBounds.MaxTextSize = 74
    eggReveal.TextYAlignment = Enum.TextYAlignment.Center
    eggScale.Scale = .45
    TweenService:Create(eggScale, TweenInfo.new(.42, Enum.EasingStyle.Back), {Scale = 1}):Play()
    task.delay(.5, function()
        if version ~= eggRevealVersion then return end
        local heroKey = string.upper(string.sub(hero, 1, 1)) .. string.sub(hero, 2)
        preview(eggHero, hero, player:GetAttribute("Guy" .. heroKey .. "Level") or 1)
        eggHero.Visible = true
        eggReveal.TextYAlignment = Enum.TextYAlignment.Bottom
        eggTextBounds.MaxTextSize = 24
        eggReveal.Text = if stars > 0 then "⭐ +" .. stars else "✨"
        rewardCelebration()
    end)
    task.delay(1.85, function()
        if version == eggRevealVersion then eggReveal.Visible = false end
    end)
end

local function showChallenge(id, token)
    eggRevealVersion += 1
    eggReveal.Visible = false
    if type(token) ~= "number" then return end
    if challenge.Visible and challengeId == id and challengeToken == token then return end
    challengeId, challengeToken = id, token
    challenge:SetAttribute("ChallengeToken", token)
    resetAnswerButtons()
    replayKeys, replay.Visible = {id .. "_question"}, Audio.has(id .. "_question")
    replay.Text = "שמע שוב 🔊"
    local order = {"lion", "balloon", "camel"}
    for i = #order, 2, -1 do local j = math.random(i); order[i], order[j] = order[j], order[i] end
    heading.Text = byId[id].letter .. "  ❔"
    for i, choice in choices do
        choice.model:ClearAllChildren()
        choice.id = order[i]
        local item = Art.item(choice.model, choice.id, i)
        item:PivotTo(CFrame.new())
        frameChoice(choice)
    end
    challenge.Visible = true
end

local eggHintAt = 0
local abilityNarrated = {}
local function updateShower()
    local active, hasStars = shower:GetAttribute("Active"), false
    for id, visual in showerStars do
        local available = active and not player:GetAttribute("GuyStarReward_" .. id)
        visual.part.Parent = if available then world else nil
        hasStars = hasStars or available
        if available then
            visual.burst:Emit(8)
            visual.part.Position = visual.base + Vector3.new(0, 8, 0)
            TweenService:Create(visual.part, TweenInfo.new(.65, Enum.EasingStyle.Bounce), {Position = visual.base}):Play()
        end
    end
    updateGuide()
    if root.Enabled and hasStars and not challenge.Visible then announce("🌠  ⭐  ↓", 4) end
end
shower:GetAttributeChangedSignal("Active"):Connect(updateShower)
for id, visual in showerStars do
    player:GetAttributeChangedSignal("GuyStarReward_" .. id):Connect(function()
        visual.part.Parent = nil
        updateGuide()
    end)
end
updateShower()

local function updateCloud()
    local phase = forestCloud:GetAttribute("Phase")
    local visible = phase ~= nil and phase ~= "idle"
    forestCloud.Face.Enabled = visible
    for _, part in forestCloud.Parent:GetChildren() do
        if part:IsA("BasePart") then
            part.LocalTransparencyModifier = if visible and phase ~= "arrival" then 0 else 1
            if phase == "arrival" then
                TweenService:Create(part, TweenInfo.new(Config.cloud.arrival), {LocalTransparencyModifier = 0}):Play()
            end
        end
    end
    local avatar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
    if phase == "arrival" and root.Enabled and avatar and not challenge.Visible
        and (avatar.Position - forestCloud.Position).Magnitude <= Config.cloud.watchRadius then
        guide.Adornee, guide.Enabled = forestCloud, true
        announce("☁️  🦁  ⚔️", 3)
        if os.clock() >= speechUntil then
            Audio.play(if player:GetAttribute("GuySolved_lion") then "lion_ability_guide" else "forest_objective")
        end
    elseif phase == "idle" and guide.Adornee == forestCloud then
        updateGuide()
    end
end
forestCloud:GetAttributeChangedSignal("Phase"):Connect(updateCloud)
updateCloud()

cue.OnClientEvent:Connect(function(kind, detail, earned, eligible, answerId, answerToken, revealEgg)
    if not root.Enabled then return end
    if kind == "challengeSync" then
        if detail then
            showChallenge(detail, earned)
        else
            local wasVisible, wasPending = challenge.Visible, answerPending
            hideChallenge()
            if wasVisible then
                announce(if wasPending then "האתגר הסתיים — חזרו לאות כדי לנסות שוב" else "האתגר נסגר", 3)
            end
        end
    elseif kind == "guardianLocked" then
        announce("נמצא את האריה ביער ואז ננצח את השומר! 🦁", 4)
        Audio.play("lion_intro")
        guide.Enabled = true
        guide.Adornee = landmarks:FindFirstChild("lion")
    elseif kind == "betLocked" then
        announce("נמצא את האריה ביער ואז ננצח את השומר! 🦁", 4)
        guide.Enabled = true
        guide.Adornee = landmarks:FindFirstChild("lion")
    elseif kind == "guardianGuide" then
        guide.Enabled, guide.Adornee = true, guardian
    elseif kind == "heroLocked" then
        announce("נלמד קודם את האות ב׳! 🎈", 3)
    elseif kind == "castleLocked" then
        local hint = if detail == "guardian" then "נחזור ליער וננצח עם האריה! 🦁" elseif detail == "balloon" then "נטפס לאיי השמיים עם הבלון! 🎈" elseif detail == "camel" then "נרכב במדבר ונמצא את האוצר! 🐪" else "נלמד את שלוש האותיות ונחזור! ⭐"
        announce(hint, 4)
    elseif kind == "castleComplete" then
        challenge.Visible = false
        Audio.feedback(true)
        narrateStory("final_castle", {"mixed_recognition", "achievement"}, {"reward"}, "world-complete")
        rewardCelebration()
        announce("הצלחת להכיר שלוש אותיות! 🦁🎈🐪🏰", 7)
    elseif kind == "chestLocked" then
        announce("נלמד את האות " .. (byId[detail] and byId[detail].letter or "א׳") .. " ואז נפתח את האוצר! ⭐", 4)
    elseif kind == "chest" then
        local spec
        for _, candidate in Config.chests do if candidate.id == detail then spec = candidate; break end end
        if spec then
            showChallenge(spec.letter, eligible)
            local chapter = chapterForHero(spec.letter)
            narrateStory(chapter, {"letter"}, {spec.letter .. "_intro"}, "chest-question-" .. spec.id, {spec.letter .. "_question"})
            announce("בוא נזהה את האות ונפתח את האוצר! 🧰", 3)
        end
    elseif kind == "finalQuestion" then
        showChallenge(detail, earned)
        if not storyPlayed["castle-introduction"] then
            narrateStory("final_castle", {"introduction", "objective"}, {"welcome"}, "castle-introduction", {detail .. "_question"})
        else
            replayKeys, replay.Visible = {detail .. "_question"}, Audio.has(detail .. "_question")
            replay.Text = "שמע שוב 🔊"
            Audio.play(detail .. "_question", 3)
        end
        announce("נכיר את שלוש האותיות ונפתח את הארמון! 🏰", 4)
    elseif kind == "guardianBattle" then
        challenge.Visible = false
        health.Text = string.rep("♥ ", Config.guardian.hits - earned)
        attackTarget, attackUntil = guardian, os.clock() + 1.1
        announce(if detail == "won" then "🏆 ✨" else "🦁  ⚔️  " .. health.Text, 2)
        guide.Enabled = false
        if detail ~= "start" then
            Audio.feedback(detail == "won")
            local burst = Instance.new("ParticleEmitter")
            burst.Rate = 0
            burst.Lifetime = NumberRange.new(.3, .65)
            burst.Speed = NumberRange.new(5, 12)
            burst.SpreadAngle = Vector2.new(180, 180)
            burst.Color = ColorSequence.new(Color3.fromHex("ffd66b"))
            burst.Parent = guardian
            burst:Emit(if detail == "won" then 60 else 20)
            game:GetService("Debris"):AddItem(burst, 1)
        end
        if detail == "won" then
            narrateStory("forest", {"guardian_win", "transition"}, {"reward", "balloon_intro"}, "forest-transition")
        end
    elseif kind == "cloudGuide" then
        if not challenge.Visible then
            announce(if detail then "נבחר את האריה כדי לעזור לעומר! 🦁" else "אפשר לחזור עם האריה אחרי שנלמד את א׳!", 3)
        end
    elseif kind == "cloudStrike" then
        attackTarget, attackUntil = forestCloud, os.clock() + 1.1
        if os.clock() >= speechUntil then Audio.feedback(false) end
    elseif kind == "cloudTeamStrike" then
        for _, userId in detail do
            local teammate = Players:GetPlayerByUserId(userId)
            local avatar = teammate and teammate.Character and teammate.Character:FindFirstChild("HumanoidRootPart")
            if not avatar then continue end
            local spark = Instance.new("Part")
            spark.Name, spark.Shape, spark.Size = "LionSpark", Enum.PartType.Ball, Vector3.one * .7
            spark.Material, spark.Color = Enum.Material.Neon, Color3.fromHex("ffdb75")
            spark.Anchored, spark.CanCollide, spark.CanTouch, spark.CanQuery = true, false, false, false
            spark.Position, spark.Parent = avatar.Position, world
            TweenService:Create(spark, TweenInfo.new(.24), {Position = forestCloud.Position}):Play()
            Debris:AddItem(spark, .3)
        end
    elseif kind == "cloudVictory" then
        announce("ניצחנו יחד! ✨", 3)
        rewardCelebration()
    elseif kind == "heroUpgrade" or kind == "lionUpgrade" then
        local hero = if kind == "heroUpgrade" then detail else "lion"
        local level = if kind == "heroUpgrade" then earned else detail
        local reason = if kind == "heroUpgrade" then eligible else earned
        if type(level) == "number" then
            Audio.feedback(true)
            announce(if hero == "balloon" then "הבלון שלך התחזק! 🎈⭐" elseif hero == "camel" then "הגמל שלך התחזק! 🐪⭐" else "האריה שלך התחזק! 🦁⭐", 3)
            rewardCelebration()
            narrateStory(chapterForHero(hero), {"upgrade_applied"}, {"reward"}, "upgrade-applied-" .. tostring(hero) .. "-" .. tostring(level))
            local tween = game:GetService("TweenService")
            upgrade.Rotation = -5
            tween:Create(upgrade, TweenInfo.new(.35, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Rotation = 0}):Play()
            updatePet()
            if follower then
                local highlight = Instance.new("Highlight")
                highlight.FillColor, highlight.OutlineColor = Color3.fromHex("ffe37a"), Color3.fromHex("fff8d0")
                highlight.FillTransparency, highlight.OutlineTransparency = .28, 0
                highlight.Parent = follower
                game:GetService("TweenService"):Create(highlight, TweenInfo.new(2.2), {
                    FillTransparency = 1,
                    OutlineTransparency = 1,
                }):Play()
                game:GetService("Debris"):AddItem(highlight, 2.25)
            end
        elseif reason == "short" then
            announce("⭐ עוד כוכבים!", 3)
        elseif reason == "locked" then
            announce("נלמד את האות כדי לפתוח את החבר! ⭐", 3)
        else
            announce("הגיבור כבר בשיאו! ⭐", 3)
        end
    elseif kind == "heroAbility" then
        if detail == "balloon" then
            local character = player.Character
            local body = character and character:FindFirstChild("HumanoidRootPart")
            if body then
                local velocity = body.AssemblyLinearVelocity
                local level = player:GetAttribute("GuyBalloonLevel") or 1
                body.AssemblyLinearVelocity = Vector3.new(velocity.X, math.max(velocity.Y, Simulator.balloonLift(level)), velocity.Z)
            end
        end
        Audio.feedback(true)
        announce(if detail == "balloon" then "הבלון מעלה אותנו לשמיים! 🎈" elseif detail == "camel" then "הגמל רץ מהר! 🐪" else "האריה מוכן לקרב! 🦁", 2.5)
        local abilityChapter = chapterForHero(detail)
        narrateStory(abilityChapter, {"ability_guidance"}, {detail .. "_play"}, "ability-guidance-" .. detail)
    elseif kind == "coin" then
        announce("+" .. Config.coinReward .. " ⭐", 1.5)
        if os.clock() >= speechUntil then Audio.feedback(true) end
    elseif kind == "starReward" then
        if Config.shower.stars[detail] then
            announce("🌠  ⭐ +" .. earned, 2)
            Audio.feedback(true)
            return
        end
        local rewardName = if detail == Config.rewardIds.secretStar then "כוכב סודי!" elseif detail == Config.rewardIds.skyTreasure then "אוצר השמיים!" elseif detail == Config.rewardIds.forestChest or detail == Config.rewardIds.desertChest then "פתחנו את האוצר!" elseif detail == Config.rewardIds.desertTreasure then "אוצר המדבר!" elseif detail == Config.rewardIds.worldOne then "הצלחת להכיר שלוש אותיות!" elseif detail == Config.cloud.rewardId then "ניצחנו יחד!" else "ניצחון על השומר!"
        for _, spec in Config.chests do
            if detail == spec.rewardId then
                local lid = chestFolder:FindFirstChild(spec.id .. "_Lid")
                if lid then
                    local tween = game:GetService("TweenService")
                    tween:Create(lid, TweenInfo.new(.45, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
                        CFrame = lid.CFrame * CFrame.new(0, .7, -.4) * CFrame.Angles(math.rad(-55), 0, 0),
                    }):Play()
                end
            end
        end
        announce(rewardName .. "  ⭐ +" .. tostring(earned), 4)
        Audio.feedback(true)
        if detail == Config.rewardIds.skyTreasure then
            narrateStory("sky_islands", {"treasure", "transition"}, {"balloon_success", "camel_intro"}, "sky-transition")
        elseif detail == Config.rewardIds.desertTreasure then
            narrateStory("treasure_desert", {"treasure", "transition"}, {"camel_success", "reward"}, "desert-transition")
        end
        rewardCelebration()
        local character = player.Character
        local rootPart = character and character:FindFirstChild("HumanoidRootPart")
        if rootPart then
            local rewardStar = if detail == Config.rewardIds.skyTreasure then skyTreasure else giantStar
            rewardStar.burst.Parent = rootPart
            rewardStar.burst:Emit(70)
            task.delay(1, function()
                if rewardStar.burst.Parent == rootPart then rewardStar.burst.Parent = rewardStar.part end
            end)
        end
    elseif kind == "practice" then
        showChallenge(detail, earned)
        Audio.play(detail .. "_question", 3)
    elseif kind == "word" then
        announce(byId[detail].letter, 6)
        showChallenge(detail, earned)
        local chapter = if detail == "lion" then "forest" elseif detail == "balloon" then "sky_islands" else "treasure_desert"
        local events = if detail == "lion" then {"letter"} else {"introduction", "objective", "letter"}
        narrateStory(chapter, events, {detail .. "_intro"}, "chapter-" .. detail, {detail .. "_question"})
    elseif kind == "answer" then
        if answerId ~= challengeId or answerToken ~= challengeToken then return end
        local answeredId = challengeId
        resetAnswerButtons()
        Audio.feedback(detail)
        if detail then
            hideChallenge()
            local chapter = if answeredId == "lion" then "forest" elseif answeredId == "balloon" then "sky_islands" else "treasure_desert"
            narrateStory(chapter, {"hero_rescue"}, {answeredId .. "_success", "reward"}, "rescue-" .. answeredId)
            announce(if eligible then "⭐ +" .. (Config.learningReward + (if earned then Config.wordReward else 0)) else "כל הכבוד! בוא נמשיך לחקור ⭐", 4)
            if revealEgg then revealPracticeEgg(answeredId, if eligible then Config.learningReward + (if earned then Config.wordReward else 0) else 0) end
        else
            Audio.play("retry")
            heading.Text = byId[answeredId].letter .. "  ♡"
        end
    elseif kind == "pet" then
        announce("חבר חדש!   " .. speak(detail), 4)
    elseif os.clock() >= eggHintAt then
        eggHintAt = os.clock() + 1
        announce(if kind == "short" then "לביצה צריך " .. detail .. " מטבעות" else "כל החיות איתך!", 3)
    end
end)

RunService.RenderStepped:Connect(function(dt)
    local now = os.clock()
    local target = guide.Adornee
    local camera = workspace.CurrentCamera
    if guide.Enabled and target and target:IsA("BasePart") and camera then
        local projected, onScreen = camera:WorldToViewportPoint(target.Position + guide.StudsOffsetWorldSpace)
        local size = root.AbsoluteSize
        local center = size / 2
        local point = Vector2.new(projected.X, projected.Y) - root.AbsolutePosition
        local inside = onScreen and point.X >= 0 and point.X <= size.X and point.Y >= 0 and point.Y <= size.Y
        if inside then
            edgeGuide.Visible = false
        else
            local direction = if projected.Z > 0 then point - center
                else Vector2.new(projected.X - camera.ViewportSize.X / 2, camera.ViewportSize.Y / 2 - projected.Y)
            if direction.Magnitude < 1 then direction = Vector2.new(0, -1) end
            direction = direction.Unit
            local margin = edgeGuide.Size.X.Offset + 8
            local distanceX = (center.X - margin) / math.max(math.abs(direction.X), .001)
            local distanceY = (center.Y - margin) / math.max(math.abs(direction.Y), .001)
            local distance = math.min(distanceX, distanceY)
            edgeGuide.Position = UDim2.fromOffset(center.X + direction.X * distance, center.Y + direction.Y * distance)
            edgeGuide.Rotation = math.deg(math.atan2(direction.Y, direction.X))
            edgeGuide.Visible = true
        end
    else
        edgeGuide.Visible = false
    end
    for _, coin in coinVisuals do
        local visual = coin.visual
        if player:GetAttribute(coin.attribute) ~= true then
            visual.part.CFrame = CFrame.new(visual.base + Vector3.new(0, .2 * math.sin(now * 2.3 + coin.index), 0))
            visual.label.Rotation = (now * 95 + coin.index * 31) % 360
            visual.light.Brightness = 1.05 + .45 * math.sin(now * 3 + coin.index)
        end
    end
    if giantStar.label.Visible then
        giantStar.part.CFrame = CFrame.new(giantStar.base + Vector3.new(0, .42 * math.sin(now * 2), 0))
        giantStar.label.Rotation = (now * 54) % 360
        giantStar.light.Brightness = 2.2 + .8 * math.sin(now * 2.5)
    end
    if skyTreasure.label.Visible then
        skyTreasure.part.CFrame = CFrame.new(skyTreasure.base + Vector3.new(0, .3 * math.sin(now * 2.5), 0))
        skyTreasure.label.Rotation = (now * 48) % 360
        skyTreasure.light.Brightness = 1.8 + .5 * math.sin(now * 2)
    end
    if desertTreasure.label.Visible then
        desertTreasure.part.CFrame = CFrame.new(desertTreasure.base + Vector3.new(0, .28 * math.sin(now * 2.5), 0))
        desertTreasure.label.Rotation = (now * 48) % 360
        desertTreasure.light.Brightness = 1.8 + .5 * math.sin(now * 2)
    end
    guardian.Position = guardianHome + Vector3.new(0, .35 * math.sin(now * 4), 0)
    guardianModel:PivotTo(CFrame.new(guardian.Position) * CFrame.Angles(0, math.pi + .08 * math.sin(now * 2), 0))
    local character = player.Character
    local torso = character and character:FindFirstChild("HumanoidRootPart")
    local humanoid = character and character:FindFirstChildOfClass("Humanoid")
    local mounted = player:GetAttribute("GuyMounted") == true
        and player:GetAttribute("GuyRescuedPet") == "camel"
        and humanoid ~= nil
        and humanoid.SeatPart == character:FindFirstChild("CamelSeat")
    if mounted and torso and humanoid then
        if camelGroundCharacter ~= character then
            camelGroundCharacter, camelGroundOffset = character, nil
        end
        if followerGroundCharacter ~= character then
            followerGroundCharacter = character
            followerGroundParams.FilterDescendantsInstances = {character}
        end
        local input = humanoid.MoveDirection
        local direction = Vector3.new(input.X, 0, input.Z)
        local velocity = torso.AssemblyLinearVelocity
        if not challenge.Visible and direction.Magnitude > .05 then
            direction = direction.Unit
            torso.AssemblyLinearVelocity = Vector3.new(
                direction.X * humanoid.WalkSpeed,
                velocity.Y,
                direction.Z * humanoid.WalkSpeed
            )
            local facing = Vector3.new(torso.CFrame.LookVector.X, 0, torso.CFrame.LookVector.Z)
            if facing.Magnitude < .01 or facing.Unit:Dot(direction) < .999 then
                torso.CFrame = CFrame.lookAt(torso.Position, torso.Position + direction)
            end
        else
            torso.AssemblyLinearVelocity = Vector3.new(0, velocity.Y, 0)
        end
        local ground = workspace:Raycast(torso.Position + Vector3.new(0, 4, 0), Vector3.new(0, -32, 0), followerGroundParams)
        if ground then
            camelGroundOffset = camelGroundOffset or (torso.Position.Y - ground.Position.Y)
            local groundY = ground.Position.Y + camelGroundOffset
            if math.abs(torso.Position.Y - groundY) > .04 then
                local rootPosition = Vector3.new(torso.Position.X, groundY, torso.Position.Z)
                local facing = torso.CFrame.LookVector
                local forward = Vector3.new(facing.X, 0, facing.Z)
                if forward.Magnitude < .01 then forward = Vector3.new(0, 0, -1) end
                torso.CFrame = CFrame.lookAt(rootPosition, rootPosition + forward.Unit)
                local currentVelocity = torso.AssemblyLinearVelocity
                torso.AssemblyLinearVelocity = Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
            end
        end
    else
        camelGroundCharacter, camelGroundOffset = nil, nil
    end
    if not follower then return end
    if challenge.Visible then follower.Parent = nil; followPose = nil; return end
    if not torso or torso.Position.Y < -5 then
        follower.Parent = nil
        followPose = nil
        return
    end
    if follower.Parent ~= world then follower.Parent = world end
    local target
    if mounted then
        local ground = workspace:Raycast(torso.Position + Vector3.new(0, 4, 0), Vector3.new(0, -32, 0), followerGroundParams)
        local position = Vector3.new(torso.Position.X, if ground then ground.Position.Y else torso.Position.Y - 2.4, torso.Position.Z)
        local up = if ground then ground.Normal else Vector3.yAxis
        local facing = torso.CFrame.LookVector
        local forward = facing - up * facing:Dot(up)
        if forward.Magnitude < 1e-3 then forward = Vector3.new(0, 0, -1) end
        target = CFrame.lookAt(position, position + forward.Unit, up) * CFrame.Angles(0, math.pi / 2, 0)
    else
        target = torso.CFrame * CFrame.new(3.1, -2.4 + .32 * math.sin(os.clock() * 6), 3)
            * CFrame.Angles(0, math.pi, 0)
        if now < attackUntil then
            local attackPosition = attackTarget.Position + Vector3.new(0, -2, 3)
            target = CFrame.lookAt(attackPosition, attackTarget.Position) * CFrame.Angles(0, math.pi, 0)
        end
    end
    followPose = if followPose then followPose:Lerp(target, 1 - math.exp(-dt * 9)) else target
    follower:PivotTo(followPose)
end)
