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

local function ovalPart(parent, name, color, x, y, z, width, depth, height, solid, material)
    local item = part(parent, name, color, point(x, y, z), Vector(height, width, depth), solid, Enum.PartType.Cylinder, material)
    item.CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    return item
end

local function landShelf(parent, name, x, z, width, depth, surfaceY, material, color)
    ovalPart(parent, name .. "Rock", "718397", x, surfaceY - 2.5, z, width + 2, depth + 2, 5, true, Enum.Material.Slate)
    ovalPart(parent, name, color, x, surfaceY + .06, z, width, depth, .12, true, material)
    return surfaceY + .12
end

local function ramp(parent, name, a, b, width, lowY, highY)
    local direction = Vector(b[1] - a[1], 0, b[2] - a[2])
    local middle = point((a[1] + b[1]) / 2, (lowY + highY) / 2, (a[2] + b[2]) / 2)
    local item = part(parent, name, "b9a58a", middle, Vector(width, highY - lowY, direction.Magnitude + 1), true, Enum.PartType.Wedge, Enum.Material.Cobblestone)
    item.CFrame = CFrame.lookAt(middle, middle - direction.Unit)
    return item
end

local function trailPath(parent, points, width, y, colour)
    for index = 2, #points do
        local a, b = points[index - 1], points[index]
        line(parent, point(a[1], y, a[2]), point(b[1], y, b[2]), width, colour or trail)
    end
end

local function sign(parent, caption, x, z, color, width, y, groundY)
    y = y or 5.5
    groundY = groundY or 0
    plate(parent, "SignPost", wood, x, groundY + y / 2, z, .55, y, .55)
    local board = plate(parent, "Sign", color, x, groundY + y, z, width, 2.65, .62)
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

local function tree(parent, x, z, scale, color, groundY)
    -- Creator Store: Fantasy Voxel Trees Pack by silestiarii (118286549704362).
    local templates = game:GetService("ReplicatedStorage"):WaitForChild("FantasyTrees")
    local names = {"AncientTree_M", "BlossomTree_M", "CloudTree_M", "CrystalTree_M", "FairyTree_M", "MushroomTree_M"}
    local name = names[(math.abs(x * 3 + z) % #names) + 1]
    local tree = templates:FindFirstChild(name):Clone()
    tree.Name = "FantasyTree"
    local _, originalSize = tree:GetBoundingBox()
    tree:ScaleTo(tree:GetScale() * (14 * scale / originalSize.Y))
    local bounds, size = tree:GetBoundingBox()
    tree:PivotTo(tree:GetPivot() + (point(x, (groundY or 0) + size.Y / 2, z) - bounds.Position))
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
    -- The expanded island keeps water below its four new shore routes.
    for _, spec in {{-220, -5, 110, 480}, {220, -5, 110, 480}, {0, 178, 480, 110}, {0, -205, 480, 110}} do
        terrain:FillBlock(CFrame.new(point(spec[1], -7, spec[2])), Vector(spec[3], 4, spec[4]), Enum.Material.Water)
    end
    for _, spec in {{-253, -62, 42}, {257, -72, 46}, {-205, 180, 36}, {205, 172, 38}, {0, -288, 56}} do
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
    plate(map, "Sea", "4fadc5", 0, -10, -5, 650, 2, 650)
    plate(map, "Hedge", green, -83, 1, -70, 2.5, 2.2, 40)
    plate(map, "Hedge", green, -83, 1, 23.5, 2.5, 2.2, 99)
    plate(map, "Hedge", green, 83, 1, -79, 2.5, 2.2, 22)
    plate(map, "Hedge", green, 83, 1, 15.5, 2.5, 2.2, 115)
    plate(map, "Hedge", green, 19.25, 1, -90, 17.5, 2.2, 2.8)
    plate(map, "Hedge", green, 68.75, 1, -90, 29.5, 2.2, 2.8)
    for _, x in {-46.25, 46.25} do
        plate(map, "Hedge", green, x, 1, 72, 72.5, 2.2, 2.8)
    end

    -- Four connected shelves bring walkable ground to about three times the original meadow.
    local forest = group(map, "ForestReach")
    local forestY = landShelf(forest, "ForestShelf", -157, -42, 108, 140, 3, Enum.Material.Grass, "689f60")
    ramp(map, "ForestRamp", {-77, -38}, {-103, -38}, 14, 0, forestY)
    trailPath(map, {{-57, -34}, {-71, -37}, {-78, -38}}, 6, .16)
    trailPath(forest, {{-103, -38}, {-117, -19}, {-145, -9}, {-176, -17}, {-194, -39}, {-189, -62}, {-166, -82}, {-139, -76}, {-118, -59}, {-103, -38}}, 6, forestY + .08)
    trailPath(forest, {{-145, -9}, {-158, -3}, {-168, -2}, {-178, -3}}, 5, forestY + .08)

    local desert = group(map, "DesertReach")
    local desertY = landShelf(desert, "DesertShelf", 157, -51, 108, 140, 2.4, Enum.Material.Sand, "dfc57e")
    ramp(map, "DesertRamp", {77, -56}, {103, -56}, 14, 0, desertY)
    trailPath(map, {{54, -54}, {65, -55}, {77, -56}}, 6, .16)
    trailPath(desert, {{103, -56}, {115, -36}, {143, -28}, {172, -38}, {192, -58}, {183, -81}, {155, -99}, {128, -88}, {110, -67}, {103, -56}}, 6, desertY + .08, "c4a66e")

    local ridge = group(map, "CastleRidge")
    local ridgeY = landShelf(ridge, "RidgeShelf", 0, -177, 180, 110, 2.1, Enum.Material.Grass, "668c62")
    ramp(map, "RidgeRamp", {40, -91}, {40, -122}, 12, 0, ridgeY)
    trailPath(map, {{20, -76}, {28, -84}, {40, -91}}, 6, .16)
    trailPath(ridge, {{40, -122}, {60, -139}, {65, -160}, {46, -180}, {16, -185}, {-14, -175}, {-42, -154}, {-34, -129}, {0, -122}, {40, -122}}, 6, ridgeY + .08)

    local coast = group(map, "CoastalReach")
    local coastY = landShelf(coast, "CoastalShelf", 0, 164, 180, 130, 1.5, Enum.Material.Sand, "d8c28c")
    ramp(map, "CoastalRamp", {0, 74}, {0, 100}, 16, 0, coastY)
    trailPath(map, {{0, 64}, {0, 74}}, 6, .16)
    trailPath(coast, {{0, 100}, {-22, 108}, {-38, 132}, {-42, 160}, {-26, 185}, {0, 202}, {29, 187}, {43, 160}, {38, 134}, {20, 108}, {0, 100}}, 6, coastY + .08, "c5ae85")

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
    for _, treeSpec in {{-111, -12, 1.2}, {-123, -9, 1.05}, {-146, -17, 1.45}, {-157, -38, 1.25}, {-149, -61, 1.35}, {-125, -80, 1.1}, {-111, -70, 1.35}, {-188, -10, 1.2}, {-199, -54, 1.15}, {-176, -100, 1.25}, {-132, -101, .95}} do
        tree(forest, treeSpec[1], treeSpec[2], treeSpec[3], "4f965e", forestY)
    end
    for _, treeSpec in {{-72, 131, 1.1}, {-71, 179, 1.2}, {70, 177, 1.1}, {73, 130, 1.25}, {-43, 202, 1.1}, {45, 205, 1.05}} do
        tree(coast, treeSpec[1], treeSpec[2], treeSpec[3], "5c9d67", coastY)
    end
    for _, treeSpec in {{-58, -163, 1.15}, {58, -164, 1.3}, {-40, -177, .95}, {-76, -203, 1.15}, {76, -204, 1.2}} do
        tree(ridge, treeSpec[1], treeSpec[2], treeSpec[3], "5a8e63", ridgeY)
    end
    for _, crystal in {{-166, -23, 11, "8ae9e1"}, {-173, -30, 7, "bd9aff"}, {-160, -33, 5, "b5f5ef"}} do
        local x, z, height, color = crystal[1], crystal[2], crystal[3], crystal[4]
        part(forest, "GroveCrystal", color, point(x, forestY + height / 2, z), Vector(2.2, height, 2.2), false, Enum.PartType.Wedge, Enum.Material.SmoothPlastic)
    end
    for _, peak in {{-65, -151, 18, 24}, {65, -153, 20, 27}, {0, -177, 16, 22}, {-76, -217, 18, 29}, {76, -217, 20, 31}, {0, -222, 17, 25}} do
        part(ridge, "RidgePeak", "8493aa", point(peak[1], ridgeY + peak[4] / 2 - .2, peak[2]), Vector(peak[3], peak[4], peak[3] * .82), false, Enum.PartType.Ball, Enum.Material.Slate)
    end

    -- A small crystal grotto sits just off the forest loop.
    local secret = config.secretStar.position
    local grotto = group(forest, "HiddenGrotto")
    plate(grotto, "GrottoFloor", "625f91", secret[1], forestY + .13, secret[2], 13, .26, 12).Material = Enum.Material.Slate
    for _, side in {-1, 1} do
        part(grotto, "GrottoPillar", "8177a6", point(secret[1] + side * 5.3, forestY + 2.65, secret[2]),
            Vector(1.8, 5.1, 2.2), false, nil, Enum.Material.Slate)
        part(grotto, "GrottoCrystal", "bd8aff", point(secret[1] + side * 3.4, forestY + 2.25, secret[2] - 3.4),
            Vector(.9, 3.4, .9), false, Enum.PartType.Wedge, Enum.Material.SmoothPlastic)
    end
    for _, side in {-1, 1} do
        part(grotto, "GrottoArch", "a49ac1", point(secret[1] + side * 3.45, forestY + 5.45, secret[2]),
            Vector(4.1, 1.1, 2.2), false, nil, Enum.Material.Slate)
        part(grotto, "GrottoTrim", "d7a3ff", point(secret[1] + side * 3.45, forestY + 6.05, secret[2]),
            Vector(3.2, .2, 2.3), false, nil, Enum.Material.SmoothPlastic)
    end
    part(grotto, "GrottoGlow", "a66cff", point(secret[1], forestY + .3, secret[2]),
        Vector(.2, 7, 6), false, Enum.PartType.Cylinder, Enum.Material.Neon).CFrame *= CFrame.Angles(0, 0, math.pi / 2)
    plate(map, "Pond", "66c6df", -16, .055, -43, 20, .11, 15)
    for i = 1, 6 do
        local x, z = -25 + 2.5 * i, -45 + 3 * math.sin(i)
        part(map, "LilyPad", "69af70", point(x, .17, z), Vector(1.4, .18, 1.4), false, Enum.PartType.Ball)
    end

    -- The existing castle crowns Castle Ridge as the final destination.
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
        tower(side * 19, -79, 30, 12)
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
    for _, item in castle:GetChildren() do
        if item:IsA("BasePart") then item.Position += Vector(0, 0, -98) end
    end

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
    sign(map, "איי השמיים", 7, -36, dark, 11)
    sign(forest, "האריה והאות א׳", -113, -31, dark, 12, 5.5, forestY)
    sign(desert, "הגמל והאות ג׳", 190, -20, dark, 12, 5.5, desertY)
    sign(ridge, "רכס הטירה", 45, -142, dark, 10, 5.5, ridgeY)
    sign(coast, "חוף המגדלור", 65, 115, dark, 12, 5.5, coastY)
    local beaconX, beaconZ = 0, 130
    local beaconCap = part(coast, "BeaconCap", "7955b8", point(beaconX, coastY + 16.8, beaconZ), Vector(4, 2.2, 4), false, Enum.PartType.Ball)
    ovalPart(coast, "CoastBeacon", "f4e4c5", beaconX, coastY + 8, beaconZ, 6.5, 6.5, 16, false, Enum.Material.Marble)
    ovalPart(coast, "BeaconBand", "d47ea9", beaconX, coastY + 8, beaconZ, 6.7, 6.7, 1.2, false, Enum.Material.SmoothPlastic)
    part(coast, "BeaconWindow", "91e8f0", point(beaconX, coastY + 11, beaconZ), Vector(4, 3.5, 4), false, Enum.PartType.Ball, Enum.Material.Neon)
    local glow = Instance.new("PointLight")
    glow.Color, glow.Range, glow.Brightness = Color3.fromHex("93e8f2"), 28, 1.2
    glow.Parent = beaconCap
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
        local x, y, z = pos[1], pos[2], pos[3]
        local pad = plate(words, id, "e9d1ff", x, y, z, 6.5, .48, 6.5)
        pad.CanCollide = false
        local practice = prompt(pad, "🥚  לתרגל שוב")
        practice.Name, practice.MaxActivationDistance = "Practice", 9
        for _, side in {-1, 1} do
            plate(map, "DiscoveryStone", "a986d1", x + side * 3.7, y + .36, z + 1.4, .84, 1.2, .84)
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
    for _, dune in {{122, -45, 18, 5}, {137, -55, 20, 6}, {120, -67, 18, 5}, {141, -73, 14, 4}, {202, -82, 16, 4}, {181, -108, 19, 5}, {128, -109, 15, 4}} do
        local x, z, width, height = dune[1], dune[2], dune[3], dune[4]
        local mound = part(desert, "DuneRidge", "e5c67b", point(x, desertY + height / 2 - .1, z), Vector(width, height, width * .72), false, Enum.PartType.Ball, Enum.Material.Sand)
        mound.Transparency = .08
    end
    for _, palm in {{121, -39}, {141, -45}, {132, -68}, {198, -40}, {185, -103}, {112, -83}} do
        local x, z = palm[1], palm[2]
        part(desert, "PalmTrunk", "79543b", point(x, desertY + 2.2, z), Vector(.65, 4.4, .65), false)
        part(desert, "PalmFrond", "53a65e", point(x, desertY + 4.7, z), Vector(4.6, .45, 1), false, Enum.PartType.Ball)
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

    local clouds = group(island, "ForestCloud")
    local cloudCenter = offset + Vector(table.unpack(config.cloud.position))
    local cloud = part(clouds, "Center", "9e8be3", cloudCenter, Vector(6, 4.2, 4.8), false, Enum.PartType.Ball)
    for _, side in {-1, 1} do
        part(clouds, "Puff", "b0a0ec", cloudCenter + Vector(side * 2.5, -.5, 0), Vector(3.4, 3.1, 3.8), false, Enum.PartType.Ball)
    end
    local status = Instance.new("BillboardGui")
    status.Name, status.Size = "Status", UDim2.fromOffset(155, 55)
    status.StudsOffsetWorldSpace, status.MaxDistance = Vector(0, 3.3, 0), 41
    status.AlwaysOnTop, status.Parent = true, cloud
    local caption = Instance.new("TextLabel")
    caption.Name, caption.Size = "Caption", UDim2.fromScale(1, 1)
    caption.BackgroundTransparency, caption.Font = 1, Enum.Font.GothamBold
    caption.TextColor3, caption.TextStrokeTransparency = Color3.fromHex("fff2c7"), .2
    caption.TextScaled, caption.Parent = true, status
    local face = Instance.new("BillboardGui")
    face.Name = "Face"
    face.Size, face.MaxDistance, face.Parent = UDim2.fromOffset(56, 34), 41, cloud
    face.AlwaysOnTop = true
    local eyes = Instance.new("TextLabel")
    eyes.Size, eyes.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    eyes.Text, eyes.TextScaled, eyes.Font = "• ᴗ •", true, Enum.Font.GothamBold
    eyes.TextColor3, eyes.Parent = Color3.fromHex("332452"), face

    local shower = group(island, "StarShower")
    shower:SetAttribute("Active", false)
    local showerCenter = part(shower, "Center", "ffe05b", point(table.unpack(config.shower.center)), Vector(1, 1, 1), false)
    showerCenter.Transparency = 1
    local showerStars = group(shower, "Stars")
    for id, position in config.shower.stars do
        local star = part(showerStars, id, "ffe05b", point(table.unpack(position)), Vector(1, 1, 1), false)
        star.Transparency = 1
    end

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
