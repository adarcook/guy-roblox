local Island = {}
local Vector = Vector3.new
local offset = Vector(0, 0, 520)
local cream, dark = "fff2c7", "25405d"
local grass, trail, green = "609b59", "b9a58a", "397b59"
local wood, rock = "a26746", "7897ab"

local function point(x, y, z)
    return offset + Vector(x, y, z)
end

local function part(parent, name, color, pos, size, solid, shape, material)
    local item = Instance.new("Part")
    item.Name, item.Color = name, Color3.fromHex(color)
    item.Position, item.Size = pos, size
    item.Anchored, item.CanCollide = true, solid == true
    item.CanTouch, item.CanQuery = false, solid == true
    item.TopSurface, item.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
    item.Shape = shape or Enum.PartType.Block
    item.Material = material or Enum.Material.SmoothPlastic
    item.Parent = parent
    return item
end

local function plate(parent, name, color, x, y, z, width, height, depth)
    return part(parent, name, color, point(x, y, z), Vector(width, height, depth), true)
end

local function line(parent, a, b, width, colour)
    local middle = (a + b) * .5
    local item = part(parent, "Path", colour, middle, Vector(width, .12, (a - b).Magnitude + width * .36))
    item.CFrame = CFrame.lookAt(middle, b)
    item.Material = Enum.Material.Cobblestone
end

local function sign(parent, caption, x, z, color, width, y)
    y = y or 5.5
    plate(parent, "SignPost", wood, x, y / 2, z, .55, y, .55)
    local board = plate(parent, "Sign", color, x, y, z, width, 2.65, .62)
    board.CanCollide, board.CanQuery = false, false
    for _, face in {Enum.NormalId.Front, Enum.NormalId.Back} do
        local gui = Instance.new("SurfaceGui")
        gui.Face = face
        gui.CanvasSize = Vector2.new(640, 165)
        gui.Parent = board
        local text = Instance.new("TextLabel")
        text.Size, text.BackgroundTransparency = UDim2.fromScale(1, 1), 1
        text.Text, text.TextColor3 = caption, Color3.fromHex(cream)
        text.TextScaled, text.Font = true, Enum.Font.GothamBold
        text.TextDirection, text.AutoLocalize = Enum.TextDirection.RightToLeft, false
        text.Parent = gui
    end
end

local function tree(parent, x, z, scale, color)
    -- Creator Store: Fantasy Voxel Trees Pack by silestiarii (118286549704362).
    local templates = game:GetService("ReplicatedStorage"):WaitForChild("FantasyTrees")
    local names = {"AncientTree_M", "BlossomTree_M", "CloudTree_M", "CrystalTree_M", "FairyTree_M", "MushroomTree_M"}
    local name = names[(math.abs(x * 3 + z) % #names) + 1]
    local tree = templates:FindFirstChild(name):Clone()
    tree.Name = "FantasyTree"
    local _, originalSize = tree:GetBoundingBox()
    tree:ScaleTo(tree:GetScale() * (14 * scale / originalSize.Y))
    local bounds, size = tree:GetBoundingBox()
    tree:PivotTo(tree:GetPivot() + (point(x, size.Y / 2, z) - bounds.Position))
    for _, item in tree:GetDescendants() do
        if item:IsA("BasePart") then
            item.Anchored = true
            item.CanCollide, item.CanTouch, item.CanQuery = false, false, false
        end
    end
    tree.Parent = parent
end

local function prompt(parent, label)
    local use = Instance.new("ProximityPrompt")
    use.ActionText = label
    use.ClickablePrompt = true
    use.RequiresLineOfSight = false
    use.MaxActivationDistance = 13
    use.Exclusivity = Enum.ProximityPromptExclusivity.OnePerButton
    use.Parent = parent
    return use
end

local function group(parent, name)
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = name, parent
    return folder
end

local function starGuide(parent, position)
    local anchor = Instance.new("Part")
    anchor.Name, anchor.Size, anchor.Position = "TrailStar", Vector(1, 1, 1), position
    anchor.Anchored, anchor.Transparency = true, 1
    anchor.CanCollide, anchor.CanTouch, anchor.CanQuery = false, false, false
    anchor.Parent = parent
    local billboard = Instance.new("BillboardGui")
    -- Tiny scaled glyphs rasterize as yellow rectangular marks at gameplay distance.
    billboard.Size, billboard.StudsOffsetWorldSpace = UDim2.fromOffset(44, 44), Vector(0, 1.4, 0)
    billboard.MaxDistance, billboard.AlwaysOnTop, billboard.Parent = 85, false, anchor
    local glyph = Instance.new("TextLabel")
    glyph.Size, glyph.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    glyph.Text, glyph.TextColor3, glyph.TextStrokeColor3 = "★", Color3.fromHex("ffe79a"), Color3.fromHex("a76527")
    glyph.TextStrokeTransparency, glyph.TextSize, glyph.Font = 1, 38, Enum.Font.GothamBlack
    glyph.Parent = billboard
end

function Island.decorateEnvironment()
    -- Natural scenery outside the existing playable area.
    local terrain = workspace.Terrain
    terrain.WaterColor = Color3.fromHex("37a8b8")
    terrain.WaterTransparency = .25
    terrain.WaterReflectance = .45
    terrain.WaterWaveSize, terrain.WaterWaveSpeed = .18, 12
    -- Four strips leave the island and lookout collision geometry untouched.
    for _, spec in {{-145, -5, 110, 396}, {145, -5, 110, 396}, {0, 140, 180, 120}, {0, -155, 180, 90}} do
        terrain:FillBlock(CFrame.new(point(spec[1], -7, spec[2])), Vector(spec[3], 4, spec[4]), Enum.Material.Water)
    end
    for _, spec in {{-125, -60, 28}, {130, -72, 34}, {-125, 30, 22}, {125, 35, 25}, {0, -145, 38}} do
        terrain:FillBall(point(spec[1], -8, spec[2]), spec[3], Enum.Material.Rock)
        terrain:FillBall(point(spec[1], -4, spec[2]), spec[3] * .82, Enum.Material.Grass)
    end
    local lighting = game:GetService("Lighting")
    lighting.ClockTime, lighting.Brightness = 15.5, 1.5
    lighting.GlobalShadows = true
    lighting.EnvironmentDiffuseScale, lighting.EnvironmentSpecularScale = .45, .65
    local atmosphere = Instance.new("Atmosphere")
    atmosphere.Name = "KingdomAtmosphere"
    atmosphere.Density, atmosphere.Haze, atmosphere.Glare = .24, 1.1, .12
    atmosphere.Color, atmosphere.Decay = Color3.fromHex("dcecff"), Color3.fromHex("a2b9d6")
    atmosphere.Parent = lighting
    local bloom = Instance.new("BloomEffect")
    bloom.Name = "KingdomBloom"
    bloom.Intensity, bloom.Size, bloom.Threshold = .1, 18, 2.5
    bloom.Parent = lighting
    local grade = Instance.new("ColorCorrectionEffect")
    grade.Name = "KingdomGrade"
    grade.Contrast, grade.Saturation = .08, .06
    grade.TintColor = Color3.fromHex("fff5e7")
    grade.Parent = lighting

end

function Island.build(config)
    local island = Instance.new("Model")
    island.Name = "RunningIsland"
    local map = group(island, "Scenery")
    local coins = group(island, "Coins")
    local words = group(island, "Words")
    local starTrail = group(map, "StarTrail")
    plate(map, "IslandRock", rock, 0, -6.5, -9, 166, 9, 164).Material = Enum.Material.Slate
    plate(map, "Meadow", grass, 0, -1.1, -9, 168, 2.2, 166).Material = Enum.Material.Grass
    plate(map, "Sea", "4fadc5", 0, -10, -5, 415, 2, 400)
    for _, x in {-83, 83} do
        plate(map, "Hedge", green, x, 1, -9, 2.5, 2.2, 165)
    end
    plate(map, "Hedge", green, 0, 1, 72, 165, 2.2, 2.8)
    for _, side in {-1, 1} do
        plate(map, "Hedge", green, 47 * side, 1, -90, 73, 2.2, 2.8)
    end

    plate(map, "Plaza", "fce1ab", 0, .11, 23, 43, .22, 30).Material = Enum.Material.Pavement
    -- A garden replaces the obsolete race track; existing pickup routes stay intact.
    plate(map, "GardenCourt", "e8d7b5", -55, .08, -8, 24, .16, 49).Material = Enum.Material.Cobblestone
    for _, x in {-66, -44} do
        for z = -28, 12, 8 do
            part(map, "GardenCrystal", "9be8ff", point(x, 1.5, z), Vector(1.3, 3, 1.3), false, nil, Enum.Material.Neon)
            plate(map, "CrystalBase", "8b83b6", x, .35, z, 2.4, .7, 2.4)
        end
    end
    line(map, point(-20, .06, 23), point(-54, .06, 16), 8, trail)
    line(map, point(20, .06, 23), point(43, .06, 15), 8, trail)
    line(map, point(0, .06, 33), point(0, .06, 58), 9, trail)
    for i = 2, #config.coins do
        local a, b = config.coins[i - 1], config.coins[i]
        line(map, point(a[1], .08, a[2]), point(b[1], .08, b[2]), 7, trail)
        local distance = Vector(a[1] - b[1], 0, a[2] - b[2]).Magnitude
        for step = 1, math.floor(distance / 10) do
            local alpha = step / (math.floor(distance / 10) + 1)
            starGuide(starTrail, point(a[1] + (b[1] - a[1]) * alpha, .15, a[2] + (b[2] - a[2]) * alpha))
        end
    end
    line(map, point(0, .08, 12), point(0, .08, 6), 8, trail)
    line(map, point(40, .08, -7), point(42, .08, 15), 8, trail)
    for _, treeSpec in {
        {-77, 54, 1.5}, {-58, 62, 1.2}, {68, 53, 1.5}, {53, 60, 1.1},
        {-76, 23, 1.2}, {-75, -37, 1.5}, {-70, -62, 1.2}, {-63, -78, 1.5},
        {-16, -80, 1.3}, {21, -81, 1.4}, {71, -75, 1.6}, {75, -34, 1.3},
        {69, -9, 1.2}, {-34, -41, .9}, {-26, -54, 1.2}, {8, -49, 1.1},
        {13, -34, .8}, {-30, 7, .8}, {27, 27, 1.1}, {-14, 56, .8}, {15, 57, .9},
    } do
        tree(map, treeSpec[1], treeSpec[2], treeSpec[3], if treeSpec[2] % 2 == 0 then "408e65" else "5ea85b")
    end

    -- A small crystal grotto is tucked between the outer garden trees.
    local secret = config.secretStar.position
    local grotto = group(map, "HiddenGrotto")
    plate(grotto, "GrottoFloor", "625f91", secret[1], .13, secret[2], 13, .26, 12).Material = Enum.Material.Slate
    for _, side in {-1, 1} do
        part(grotto, "GrottoPillar", "8177a6", point(secret[1] + side * 5.3, 2.65, secret[2]),
            Vector(1.8, 5.1, 2.2), false, nil, Enum.Material.Slate)
        part(grotto, "GrottoCrystal", "bd8aff", point(secret[1] + side * 3.4, 2.25, secret[2] - 3.4),
            Vector(.9, 3.4, .9), false, Enum.PartType.Wedge, Enum.Material.SmoothPlastic)
    end
    for _, side in {-1, 1} do
        part(grotto, "GrottoArch", "a49ac1", point(secret[1] + side * 3.45, 5.45, secret[2]),
            Vector(4.1, 1.1, 2.2), false, nil, Enum.Material.Slate)
        part(grotto, "GrottoTrim", "d7a3ff", point(secret[1] + side * 3.45, 6.05, secret[2]),
            Vector(3.2, .2, 2.3), false, nil, Enum.Material.SmoothPlastic)
    end
    part(grotto, "GrottoGlow", "a66cff", point(secret[1], .3, secret[2]),
        Vector(.2, 7, 6), false, Enum.PartType.Cylinder, Enum.Material.Neon).CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    plate(map, "Pond", "66c6df", -16, .055, -43, 20, .11, 15)
    for i = 1, 6 do
        local x, z = -25 + 2.5 * i, -45 + 3 * math.sin(i)
        part(map, "LilyPad", "69af70", point(x, .17, z), Vector(1.4, .18, 1.4), false, Enum.PartType.Ball)
    end

    -- The castle is a distant landmark, outside the pickup and challenge routes.
    local castle = group(map, "Castle")
    local stone, roof, gold = "b9a6c5", "7955b8", "ffd36e"
    local function tower(x, z, height, diameter)
        local shaft = part(castle, "Tower", stone, point(x, height / 2, z),
            Vector(height, diameter, diameter), false, Enum.PartType.Cylinder, Enum.Material.Marble)
        shaft.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
        local rim = part(castle, "GoldCornice", gold, point(x, height, z),
            Vector(.7, diameter + 1.4, diameter + 1.4), false, Enum.PartType.Cylinder)
        rim.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
        for i = 0, 5 do
            local width = diameter + 2 - i * (diameter + 1) / 6
            local tier = part(castle, "RoofTier", roof, point(x, height + 1 + i * 1.2, z),
                Vector(1.4, width, width), false, Enum.PartType.Cylinder)
            tier.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
        end
        part(castle, "Finial", gold, point(x, height + 8, z), Vector(1.4, 1.4, 1.4), false, Enum.PartType.Ball)
        for y = 6, height - 3, 7 do
            part(castle, "WindowFrame", gold, point(x, y, z + diameter / 2), Vector(2.7, 4.2, .45), false)
            part(castle, "Window", "8bd9f5", point(x, y, z + diameter / 2 + .3), Vector(2, 3.5, .2), false, nil, Enum.Material.Neon)
        end
    end
    part(castle, "Courtyard", "bdad8d", point(0, .12, -82), Vector(27, .24, 12), true, nil, Enum.Material.Marble)
    part(castle, "RearWall", stone, point(0, 8, -89), Vector(30, 16, 1.5), true, nil, Enum.Material.Brick)
    part(castle, "InnerWallLeft", stone, point(-14.3, 8, -82), Vector(1.5, 16, 12), true, nil, Enum.Material.Brick)
    part(castle, "InnerWallRight", stone, point(14.3, 8, -82), Vector(1.5, 16, 12), true, nil, Enum.Material.Brick)
    for _, side in {-1, 1} do
        tower(side * 19, -79, 23, 10)
        part(castle, "Wall", stone, point(side * 10, 8, -76), Vector(15, 16, 4), false)
        for i = 0, 3 do
            part(castle, "Battlement", stone, point(side * (4 + i * 4), 17, -76), Vector(2.4, 2.5, 4), false)
        end
        part(castle, "Banner", "e77eae", point(side * 8, 10, -73.7), Vector(3, 7, .25), false)
    end
    part(castle, "GateFrame", gold, point(0, 5, -73.5), Vector(9, 10, .6), false)
    part(castle, "Gate", roof, point(0, 4.5, -73), Vector(7, 9, .5), false)
    part(castle, "GateArch", gold, point(0, 9.5, -73.4), Vector(9, 4, .7), false, Enum.PartType.Ball)
    part(castle, "GateGem", "a4efff", point(0, 10, -72.9), Vector(2, 2, .6), false, Enum.PartType.Ball, Enum.Material.Neon)

    -- A decorative fountain gives the garden a moving focal point.
    local fountain = group(map, "Fountain")
    local basin = part(fountain, "Basin", "a5a0cf", point(-55, .45, -8), Vector(.9, 10, 10), false, Enum.PartType.Cylinder)
    basin.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    local water = part(fountain, "Water", "66d4ee", point(-55, .95, -8), Vector(.18, 8.7, 8.7), false, Enum.PartType.Cylinder, Enum.Material.Glass)
    water.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    local spout = part(fountain, "Spout", gold, point(-55, 2.4, -8), Vector(1.3, 3, 1.3), false)
    local spray = Instance.new("ParticleEmitter")
    spray.Color = ColorSequence.new(Color3.fromHex("b9f4ff"))
    spray.LightEmission = .4
    spray.Rate = 24
    spray.Lifetime = NumberRange.new(.65, 1)
    spray.Speed = NumberRange.new(9, 12)
    spray.Acceleration = Vector(0, -25, 0)
    spray.SpreadAngle = Vector2.new(25, 25)
    spray.Size = NumberSequence.new(.35, .08)
    spray.Parent = spout
    for _, spec in {{-72, 37}, {65, 38}, {-70, -48}, {74, -58}, {-38, -75}, {38, -80}} do
        part(map, "Hill", "78ba70", point(spec[1], -.5, spec[2]), Vector(18, 7, 15), false, Enum.PartType.Ball)
    end
    for _, spec in {{-24, 29}, {25, 15}, {-35, -20}, {31, -53}, {55, -73}, {-66, 45}, {13, 48}, {-20, -62}} do
        for i = -1, 1 do
            part(map, "Flower", if i == 0 then "ffd46f" else "f48eb4",
                point(spec[1] + i * 1.1, .6, spec[2]), Vector(.9, .9, .9), false, Enum.PartType.Ball)
        end
    end

    sign(map, "גן הקסמים", -12, 10, dark, 8, 6)
    sign(map, "ביצים וחיות", 43, 6, "744484", 12, 7)
    sign(map, "ממלכת האותיות", 0, 62, "674a91", 14, 8)
    sign(map, "מצפור", 0, -83, dark, 9)
    for _, side in {-1, 1} do
        plate(map, "LookoutRail", wood, side * 7, 1.15, -92, .8, 2.3, 14)
    end
    plate(map, "LookoutDeck", wood, 0, -.35, -93, 15, 1.4, 17)
    plate(map, "LookoutRail", wood, 0, 1.15, -101, 15, 2.3, .8)

    local spawn = Instance.new("SpawnLocation")
    spawn.Name, spawn.Position, spawn.Size = "IslandSpawn", point(0, .43, 23), Vector(6.8, .65, 6.8)
    spawn.Anchored, spawn.Neutral, spawn.Duration = true, true, 0
    spawn.Color, spawn.Material = Color3.fromHex("eefcf2"), Enum.Material.SmoothPlastic
    spawn.CFrame = CFrame.lookAt(spawn.Position, point(0, .43, 0))
    spawn.Parent = island

    for i, pos in config.coins do
        local coin = part(coins, tostring(i), "ffca49", point(pos[1], 2.25, pos[2]), Vector(.68, 2.5, 2.5),
            false, Enum.PartType.Cylinder, Enum.Material.Neon)
        coin.CFrame *= CFrame.Angles(0, math.rad(34 + i * 27), 0)
    end
    for id, pos in config.words do
        local x, z = pos[1], pos[2]
        plate(words, id, "e9d1ff", x, .24, z, 6.5, .48, 6.5).CanCollide = false
        for _, side in {-1, 1} do
            plate(map, "DiscoveryStone", "a986d1", x + side * 3.7, .6, z + 1.4, .84, 1.2, .84)
        end
    end

    -- Low, broad stepping islands make Bet's balloon ability immediately useful.
    local sky = group(map, "SkyIslands")
    for _, spec in {{14, 8, -45, 12}, {23, 14, -51, 11}, {31, 20, -56, 12}, {41, 15, -61, 13}} do
        local island = part(sky, "FloatingIsland", "b5a4e6", point(spec[1], spec[2], spec[3]), Vector(spec[4], 2, 9), true, nil, Enum.Material.Slate)
        island.TopSurface, island.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
        part(sky, "IslandGrass", "86c66f", point(spec[1], spec[2] + 1.1, spec[3]), Vector(spec[4] - 1, .28, 8), true, nil, Enum.Material.Grass)
    end

    local chests = group(map, "TreasureChests")
    for _, spec in config.chests do
        local chest = part(chests, spec.id, "d58b4f", point(spec.position[1], spec.position[2], spec.position[3]), Vector(3.5, 2.3, 2.5), true, nil, Enum.Material.Wood)
        chest:SetAttribute("Letter", spec.letter)
        chest:SetAttribute("RewardId", spec.rewardId)
        part(chests, "ChestBand", "ffd36e", chest.Position + Vector(0, .1, 0), Vector(3.7, .35, 2.7), false, nil, Enum.Material.Metal)
        part(chests, spec.id .. "_Lid", "e5ad5e", chest.Position + Vector(0, 1.2, 0), Vector(3.6, .5, 2.6), false, nil, Enum.Material.Wood)
        local prompt = Instance.new("BillboardGui")
        prompt.Name, prompt.Size, prompt.StudsOffset, prompt.AlwaysOnTop = "ChestHint", UDim2.fromOffset(180, 42), Vector(0, 2.2, 0), true
        prompt.Parent = chest
        local text = Instance.new("TextLabel")
        text.Size, text.BackgroundTransparency, text.BackgroundColor3 = UDim2.fromScale(1, 1), .12, Color3.fromHex("674a91")
        text.Text, text.TextScaled, text.Font, text.TextColor3 = "⭐  אוצר!", true, Enum.Font.GothamBold, Color3.fromHex("ffffff")
        text.Parent = prompt
        local corner = Instance.new("UICorner")
        corner.CornerRadius, corner.Parent = UDim.new(0, 12), text
    end

    local oasis = group(map, "DesertOasis")
    plate(oasis, "OasisWater", "4ec5d8", 70, .12, -65, 15, .24, 11).Material = Enum.Material.Glass
    for i = 1, 5 do
        local x = 65 + i * 2.5
        part(oasis, "OasisPalm", "79543b", point(x, 2.3, -70 - (i % 2) * 2), Vector(.6, 4.6, .6), false)
        part(oasis, "PalmFrond", "53a65e", point(x, 4.7, -70 - (i % 2) * 2), Vector(4.2, .4, 1), false, Enum.PartType.Ball)
    end
    for i = 1, 6 do
        local x, z = 56 + i * 6, -49 - (i % 3) * 9
        local dune = part(map, "SandDune", "e4c77c", point(x, 1.2, z), Vector(18, 3.2, 13), false, Enum.PartType.Ball, Enum.Material.Sand)
        dune.Transparency = .08
    end
    local desertStar = part(map, "DesertTreasure", "ffe05b", point(config.desertTreasure.position[1], config.desertTreasure.position[2], config.desertTreasure.position[3]), Vector(2.2, 2.2, 2.2), false, Enum.PartType.Ball, Enum.Material.Neon)
    desertStar.CanQuery = false
    desertStar:SetAttribute("RewardId", config.rewardIds.desertTreasure)
    local gate = castle:FindFirstChild("Gate")
    if gate then gate:SetAttribute("RewardGate", config.rewardIds.worldOne) end

    local nest = plate(map, "Nest", "a876a0", 43, .45, 16, 12, .9, 11)
    for i, color in {"ffdf8f", "b79aff", "82e4d8"} do
        part(map, "Egg", color, point(43 + (i - 2) * 2.8, 2.75, 16 + i % 2),
            Vector(2.55, 3.8, 2.55), false, Enum.PartType.Ball)
    end
    local arch = plate(map, "AdventureGate", "966fcd", 0, .42, 57, 11, .75, 7)
    for _, side in {-1, 1} do
        plate(map, "ArchPillar", "674a91", side * 4.5, 3.35, 58, 1.35, 6.7, 1.5)
        plate(map, "ArchLight", "dda2ff", side * 4.5, 5.4, 58, 1.58, 1.6, 1.65)
    end
    plate(map, "ArchBeam", "966fcd", 0, 6.55, 58, 10, 1, 1.55)
    island.Parent = workspace
    return island, spawn, prompt(nest, "ביצה"), prompt(arch, "נכנסים")
end

return Island
