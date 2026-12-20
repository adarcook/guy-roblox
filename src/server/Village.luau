local Players = game:GetService("Players")
local PhysicsService = game:GetService("PhysicsService")

local Village = {}
local actorGroup, villagerGroup = "GuyCharacters", "GuyVillagers"
local routes = {
    {name = "Noa", label = "נועה", shirt = "7551ad", skin = "bd8966", ground = .22, showerX = -5,
        stops = {{-14, 30}, {-14, 17}, {-8, 10}}, hair = "727320877", hat = "1678340845", jacket = 8516612751, pants = 398634487},
    {name = "Eitan", label = "איתן", shirt = "d2773d", skin = "e5b588", ground = .22, showerX = 5,
        stops = {{10, 33}, {16, 20}, {15, 11}}, hair = "62692030", face = 7074764, jacket = 6984765766, pants = 382538503},
    {name = "Yael", label = "יעל", shirt = "328d8d", skin = "d6a17c", ground = .16,
        stops = {{-49, 13}, {-51, -1}, {-57, -21}}, hat = "228449997", jacket = 8516609675, pants = 382537950},
    {name = "Omer", label = "עומר", shirt = "536cc3", skin = "a77456", ground = 3.12, helper = true,
        stops = {{-112, -32}, {-119, -48}, {-110, -55}}, hat = "273377471", face = 86487700, jacket = 6984767443, pants = 398633812},
}

-- Roblox's default R15 motion clips, played by the server-owned NPC Animator.
local clips = {
    walk = {913402848, Enum.AnimationPriority.Movement, true},
    run = {913376220, Enum.AnimationPriority.Movement, true},
    jump = {507765000, Enum.AnimationPriority.Action},
    wave = {507770239, Enum.AnimationPriority.Action},
    cheer = {507770677, Enum.AnimationPriority.Action},
}

local castleGroup, graduateGroup = "GuyCastleGate", "GuyCastleGraduates"

function Village.registerCollisionGroups(gate)
    PhysicsService:RegisterCollisionGroup(actorGroup)
    PhysicsService:RegisterCollisionGroup(villagerGroup)
    PhysicsService:RegisterCollisionGroup(castleGroup)
    PhysicsService:RegisterCollisionGroup(graduateGroup)
    PhysicsService:CollisionGroupSetCollidable(actorGroup, villagerGroup, false)
    PhysicsService:CollisionGroupSetCollidable(villagerGroup, villagerGroup, false)
    PhysicsService:CollisionGroupSetCollidable(graduateGroup, villagerGroup, false)
    PhysicsService:CollisionGroupSetCollidable(graduateGroup, castleGroup, false)
    gate.CollisionGroup, gate.CanCollide = castleGroup, true
end

function Village.trackCharacter(player, character)
    local function assign(part)
        if part:IsA("BasePart") then
            part.CollisionGroup = if player:GetAttribute("GuyWorldOneComplete") then graduateGroup else actorGroup
        end
    end
    local function refresh()
        for _, part in character:GetDescendants() do assign(part) end
    end
    character.DescendantAdded:Connect(assign)
    local changed = player:GetAttributeChangedSignal("GuyWorldOneComplete"):Connect(refresh)
    character.Destroying:Once(function() changed:Disconnect() end)
    refresh()
end

local function starMarker(head)
    local gui = Instance.new("BillboardGui")
    gui.Name, gui.Size = "PracticeStar", UDim2.fromOffset(34, 34)
    gui.StudsOffset, gui.MaxDistance, gui.Enabled = Vector3.new(0, 3, 0), 36, false
    gui.Parent = head
    local star = Instance.new("TextLabel")
    star.Size, star.BackgroundTransparency = UDim2.fromScale(1, 1), 1
    star.Text, star.TextScaled, star.Font = "★", true, Enum.Font.GothamBold
    star.TextColor3, star.TextStrokeTransparency = Color3.fromHex("ffe17c"), .35
    star.Parent = gui
    return gui
end

local function patrol(model, folder, origin, spec, village)
    local root, humanoid = model.HumanoidRootPart, model.Humanoid
    local stops = {}
    for i, stop in spec.stops do stops[i] = origin + Vector3.new(stop[1], spec.ground, stop[2]) end
    model.Name, humanoid.DisplayName = spec.name, spec.label .. " · דמות משחק"
    humanoid.NameDisplayDistance, humanoid.HealthDisplayType = 30, Enum.HumanoidHealthDisplayType.AlwaysOff
    humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.Subject
    for _, part in model:GetDescendants() do
        if part:IsA("BasePart") then
            part.CollisionGroup, part.CanTouch = villagerGroup, false
        end
    end
    local start = stops[1] + Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0)
    model:PivotTo(CFrame.new(start))
    model.Parent = folder
    root:SetNetworkOwner(nil)

    local animator = humanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", humanoid)
    local tracks = {}
    for key, clip in clips do
        local asset = Instance.new("Animation")
        asset.AnimationId, asset.Parent = "rbxassetid://" .. clip[1], model
        local track = animator:LoadAnimation(asset)
        track.Priority, track.Looped = clip[2], clip[3] == true
        tracks[key] = track
    end
    local stride
    humanoid.Running:Connect(function(speed)
        local nextStride = if speed >= 11 then tracks.run elseif speed > 1 then tracks.walk else nil
        if stride == nextStride then return end
        if stride then stride:Stop(.15) end
        stride = nextStride
        if stride then stride:Play(.15) end
    end)
    local marker = starMarker(model.Head)
    if spec.helper then village.helper, village.cheer = root, tracks.cheer end
    local showerStop = spec.showerX and village.showerPosition + Vector3.new(spec.showerX, -2.5, 2)

    local index, laps, waitUntil, greetAt = 1, 0, 0, 0
    local target, reached, moveAt
    while model.Parent do
        task.wait(.35)
        local now = os.clock()
        local helping = spec.helper and village.assisting
        local watchingShower = showerStop and village.showerActive
        local reacting = helping or watchingShower
        local nextTarget = if helping then village.assistPosition elseif watchingShower then showerStop else stops[index]
        if target ~= nextTarget then
            marker.Enabled = false
            target, reached, moveAt = nextTarget, false, now
            humanoid.WalkSpeed = if reacting or index == 3 then 14 else 8
            if not reacting and index == 2 and laps % 2 == 1 then
                humanoid.Jump = true
                tracks.jump:Play()
            end
            humanoid:MoveTo(target)
        elseif not reached then
            local delta = root.Position - target
            if Vector3.new(delta.X, 0, delta.Z).Magnitude < 2.5 and math.abs(delta.Y) < 5 then
                reached, waitUntil = true, now + 1.8
                if watchingShower then
                    tracks.cheer:Play()
                elseif not reacting and index == 3 then
                    marker.Enabled = true
                    tracks.cheer:Play()
                end
            elseif now - moveAt > 7 then
                -- Recover a villager from scenery or a fall without affecting the player.
                model:PivotTo(CFrame.new(start))
                target = nil
                if not reacting then index = 1 end
            end
        elseif not reacting and now >= waitUntil then
            index = index % #stops + 1
            if index == 1 then laps += 1 end
        end
        if reached and not reacting and now >= greetAt then
            for _, player in Players:GetPlayers() do
                local avatar = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
                if avatar and player:GetAttribute("GuyAdventure") == false and (avatar.Position - root.Position).Magnitude <= 9 then
                    tracks.wave:Play()
                    greetAt = now + 12
                    break
                end
            end
        end
    end
end

local function createAvatar(spec)
    local description = Instance.new("HumanoidDescription")
    local skin = Color3.fromHex(spec.skin)
    description.HeadColor, description.LeftArmColor, description.RightArmColor = skin, skin, skin
    description.TorsoColor = Color3.fromHex(spec.shirt)
    description.LeftLegColor, description.RightLegColor = Color3.fromHex("334763"), Color3.fromHex("334763")
    -- Roblox catalog clothing and accessories, assembled without using player outfits.
    description.HairAccessory, description.HatAccessory = spec.hair or "", spec.hat or ""
    description.Face, description.Pants = spec.face or 0, spec.pants
    description:SetAccessories({{
        AssetId = spec.jacket, AccessoryType = Enum.AccessoryType.Jacket, Order = 1,
    }}, false)
    local ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R15)
    if not ok then
        warn("Unable to dress Guy villager", spec.name, model)
        description.HairAccessory, description.HatAccessory, description.Pants, description.Face = "", "", 0, 0
        description:SetAccessories({}, true)
        ok, model = pcall(Players.CreateHumanoidModelFromDescriptionAsync, Players, description, Enum.HumanoidRigType.R15)
    end
    description:Destroy()
    if ok then return model end
    warn("Unable to create Guy villager", spec.name, model)
    return nil
end

function Village.start(island, origin, cloudPosition, showerPosition)
    local village = {assistPosition = cloudPosition + Vector3.new(4, -2.9, -4), showerPosition = showerPosition}
    local folder = Instance.new("Folder")
    folder.Name, folder.Parent = "Villagers", island
    for _, spec in routes do
        task.spawn(function()
            local model = createAvatar(spec)
            if model then patrol(model, folder, origin, spec, village) end
        end)
    end
    return village
end

return Village
