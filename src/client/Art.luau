local Art = {}
local V, at, rot = Vector3.new, CFrame.new, CFrame.Angles
local cream, ink, gold = "fff0c1","30223c","ffb434"
local colors = {"ff546f","25d9d0","ae78ff","ffd645"}
Art.colors = colors

function Art.heroScale(level, baseScale)
    return (baseScale or 1) * (1 + (level - 1) * .14)
end

function Art.model(parent,name)
    local m = Instance.new("Model")
    m.Name = name
    m.WorldPivot = at()
    m.Parent = parent
    return m
end

function Art.part(m,color,x,y,z,w,h,d,angle,kind,glow)
    local p = Instance.new("Part")
    p.Anchored = true
    p.CanCollide, p.CanTouch, p.CanQuery = false,false,false
    p.Shape = kind or Enum.PartType.Block
    if not kind then
        local mesh = Instance.new("SpecialMesh")
        mesh.MeshType = Enum.MeshType.Sphere
        mesh.Parent = p
    end
    p.Material = if glow then Enum.Material.Neon else Enum.Material.SmoothPlastic
    p.Color = Color3.fromHex(color)
    p.Size = V(w,h,d)
    p.CFrame = at(x,y,z)*(angle or at())
    p.Parent = m
    return p
end
local ball = Art.part
local function box(m,c,x,y,z,w,h,d,r,lit)
    return ball(m,c,x,y,z,w,h,d,r,Enum.PartType.Block,lit)
end
local function disc(m,c,x,y,z,w,h,d)
    local p = box(m,c,x,y,z,w,h,d)
    Instance.new("CylinderMesh",p)
    return p
end
local function ring(m,x,y,z,r,c)
    for i=1,24 do
        local a = i*math.pi/12
        box(m,c,x+r*math.cos(a),y+r*math.sin(a),z,.32,.28*r,.35,rot(0,0,a),true)
    end
end

local function face(m,y,z,spacing)
    for _, side in {-1,1} do
        local x = side*spacing
        ball(m,ink,x,y,z,.32,.44,.25)
        ball(m,"ffffff",x-.05,y+.09,z+.11,.105,.11,.08)
        ball(m,"ff9481",x*1.42,y-.24,z-.09,.35,.14,.14)
    end
end

-- One low-part-count lion model feeds both the recognition card and companion.
-- Keep the face toward +Z; the follower, upgrade effects and combat all reuse it.
local function lion(m)
    ball(m, gold, 0, 1.15, -.12, 2.35, 1.65, 2.65)
    ball(m, cream, 0, 1.12, .68, 1.55, 1.13, 1.15)

    for _, side in {-1, 1} do
        ball(m, gold, side * .79, .52, .63, .86, 1.02, .92, rot(0, 0, side * .08))
        ball(m, "9c4c27", side * .79, .24, .77, .62, .25, .74)
        ball(m, gold, side * .89, 1.63, -.73, .91, .9, .87)
        ball(m, "8e4927", side * .89, 1.66, -.29, .56, .53, .53)
    end

    -- Layered mane and cheeks frame the bright face at card size.
    ball(m, "d85c24", 0, 2.72, -.05, 3.05, 3.12, 1.8)
    for i = 1, 10 do
        local a = (i - 1) * math.pi / 5
        ball(m, if i % 2 == 0 then "ed762d" else "c95022",
            1.34 * math.cos(a), 2.71 + 1.38 * math.sin(a), -.02,
            .66, .68, 1.7)
    end
    ball(m, gold, 0, 2.73, .79, 1.82, 1.91, 1.3)
    for _, side in {-1, 1} do
        ball(m, "e7a34b", side * .75, 3.69, .54, .55, .53, .56)
        ball(m, "8e4927", side * .75, 3.7, .79, .31, .3, .2)
        ball(m, ink, side * .39, 2.98, 1.38, .2, .26, .16)
        ball(m, "ffffff", side * .43 - .04, 3.04, 1.46, .07, .08, .05)
        ball(m, cream, side * .37, 2.3, 1.35, .58, .46, .35)
    end
    ball(m, cream, 0, 2.4, 1.46, .72, .43, .38)
    ball(m, ink, 0, 2.57, 1.69, .34, .21, .16)
    ball(m, "6f352a", 0, 2.17, 1.59, .12, .24, .08)

    -- A curved, tapered tail ends in the dark tuft associated with a lion.
    ball(m, gold, -1.12, 1.61, -.94, .42, .36, .42, rot(0, 0, -.3))
    ball(m, gold, -1.42, 1.86, -1.08, .35, .58, .35, rot(0, 0, -.48))
    ball(m, ink, -1.63, 2.14, -1.14, .39, .44, .4)
end

local function animal(m,id)
    local lion, elephant = id=="lion", id=="elephant"
    local coat = if lion then gold elseif elephant then "96b6ed" else "a85836"
    ball(m,coat,0,1,0,2.2,2,1.9)
    ball(m,cream,0,.96,.65,1.4,1.45,.6)
    for _,s in {-1,1} do
        ball(m,coat,s*.8,.39,.72,.86,.76,1.1)
        ball(m,cream,s*.8,.41,1.18,.53,.39,.24)
        local x = s*(if elephant then 1.55 else 1.23)
        local size = if elephant then 2.1 else 1.05
        ball(m,coat,x,3,.1,size,size,.85)
        ball(m,"ffad98",x,3,.49,size*.73,size*.75,.24)
    end
    if lion then
        for i=1,13 do
            local a = 2*math.pi*i/13
            ball(m,if i%2==0 then "dc5924" else "ed7029",1.43*math.cos(a),2.67+1.4*math.sin(a),0,1.28,1.34,1.45)
        end
    end
    ball(m,coat,0,2.65,.34,3.14,2.8,2.42)
    if id=="monkey" then
        for _,s in {-1,1} do ball(m,cream,s*.48,2.7,1.19,1.55,1.75,.81) end
        ball(m,coat,.2,4,.24,.55,.87,.68,rot(0,0,-.6))
    end
    face(m,2.88,if id=="monkey" then 1.59 else 1.46,.62)
    if elephant then
        for i=0,7 do ball(m,coat,.016*i*i,2.48-.23*i+.0016*i^3,1.52+.11*i,.78-.04*i,.71,.75) end
    else
        for _,s in {-1,1} do ball(m,cream,s*.32,2.22,1.51,.93,.74,.51) end
        ball(m,ink,0,2.47,1.8,.52,.32,.25)
        ball(m,"fa6977",0,1.9,1.57,.36,.34,.22)
    end
end

local function camel(m)
    local coat = "e29a4e"
    ball(m,coat,0,1.65,0,3.8,1.78,1.65)
    ball(m,coat,-.4,2.22,0,1.67,1.55,1.46)
    ball(m,"d33c69",-.4,2.39,0,2.12,1.34,1.93)
    for _,s in {-1,1} do
        for _,t in {-1,1} do
            ball(m,coat,1.2*s,.86,.49*t,.5,1.7,.52,rot(0,0,s*.16))
            ball(m,"793d33",1.31*s,.19,.49*t,.68,.38,.56)
        end
        ball(m,coat,1.62,4.14,.45*s,.36,.84,.36,rot(.42*s,0,.3))
    end
    ball(m,coat,1.52,2.57,0,1,2.78,1.13,rot(0,0,-.36))
    ball(m,coat,2,3.72,0,1.84,1.56,1.62)
    ball(m,cream,2.62,3.48,.25,1.38,.91,1.36)
    ball(m,ink,2.97,3.61,.82,.19,.14,.16)
    ball(m,ink,2,3.96,.78,.32,.4,.22)
    ball(m,"ffffff",2.06,4.04,.87,.1,.1,.1)
    ball(m,"27cccc",1.72,3,0,1.23,.42,1.34)
end

function Art.item(parent,id,index)
    local m = Art.model(parent,id)
    if id=="lion" then
        lion(m)
    elseif id=="balloon" then
        for i=1,8 do
            box(m,cream,.15*math.sin(i*.78),.17*i,0,.048,.25,.05,rot(0,0,-.51*math.cos(i*.78)))
        end
        local c = colors[index or 1]
        ball(m,c,0,2.97,0,2.94,3.52,2.94)
        ball(m,c,0,1.2,0,.38,.4,.38)
        ball(m,"fffafa",-.64,3.81,1.09,.38,.72,.15,rot(0,-.4,-.5))
        face(m,2.89,1.38,.49)
    elseif id=="camel" then
        camel(m)
    elseif id=="portal" then
        disc(m,gold,0,.18,0,5,.37,3)
        ball(m,"6944bc",0,2.65,0,4.87,4.96,.65)
        ring(m,0,2.65,.26,2.48,colors[index])
        for i=-2,2 do ball(m,cream,i*.74,4.68-.17*i*i,.67,.19,.19,.19) end
    elseif id=="chest" then
        box(m,"a9492c",0,.8,0,3,1.5,2)
        ball(m,"e77535",0,1.46,0,3.46,1.51,2.36)
        for _,x in {-1.07,1.07} do box(m,gold,x,.95,0,.29,1.93,2.1) end
        box(m,gold,0,1.32,1.19,3.18,.24,.21)
        box(m,cream,0,1.12,1.36,.61,.62,.23,rot(0,0,.785),true)
    else
        animal(m,id)
    end
    return m
end

function Art.island(parent,theme)
    local m = Art.model(parent,theme)
    local sand = theme=="desert"
    local top = if sand then "ffd585" elseif theme=="savanna" then "cddc65" else "74dfa3"
    ball(m,"76528e",0,-5.5,0,31,10,18)
    disc(m,"bb7393",0,-1.62,0,32,2,19)
    disc(m,top,0,-.48,0,33,1,20)
    for _,s in {-1,1} do
        for i=1,4 do
            local x,z = s*(8+i*1.67),-6+i*1.6
            local y = 4+i%3
            ball(m,top,x,-.7,z,6,1.7,5)
            ball(m,"895e92",x,-1.8,z,5.8,3.3,4.9)
            box(m,"9b5442",x,y/2,z,.67,y,.64,rot(0,0,.1*s))
            for j=1,5 do
                local a=j*math.pi*.4
                ball(m,if j%2==0 then "118f81" else "43c783",x+1.26*math.sin(a),y+.3,z+1.26*math.cos(a),
                    if sand then 1.1 else 3,if theme=="garden" then 3.8 else 1.2,4,rot(.37,a,0))
            end
        end
        for i=1,12 do
            local x,z = s*(6+i*.56),6.5-i*.28+math.sin(i*3)
            ball(m,"42b673",x,.19,z,1.2,.87,1.1)
            ball(m,colors[i%4+1],x,.63,z,.53,.54,.55)
            ball(m,cream,x,.73,z+.21,.24,.23,.26)
        end
        for i=1,3 do
            local x = s*(5+i)
            box(m,if i==2 then "8bfafa" else "44c8ed",x,-8,8.3-i*.61,1.09,16,1)
            ball(m,"caffff",x,0,8.24-i*.61,1.47,.68,1.6)
        end
    end
    return m
end

-- Evolution is layered onto the shared lion so previews and the companion
-- always use the same face, orientation, and base proportions.
function Art.evolveLion(model, level)
    local function gem(color, x, y, z, size)
        local p = ball(model, color, x, y, z, size, size, size, nil, Enum.PartType.Ball, true)
        p.Name = "LionEvolution"
    end
    if level >= 2 then
        for _, side in {-1, 1} do
            box(model, "d9a744", side * .82, 1.05, .93, .72, .5, .28).Name = "LionEvolution"
        end
        box(model, "ffd447", 0, 1.15, 1.38, 1.05, .88, .22).Name = "LionEvolution"
        ball(model, "b84b2e", 0, 1.18, 1.54, .34, .34, .16).Name = "LionEvolution"
    end
    if level >= 3 then
        for _, side in {-1, 1} do
            local armor = box(model, "8291a4", side * .8, 1.1, .9, .86, .82, .38)
            armor.Name = "LionEvolution"
            local rearPlate = box(model, "8291a4", side * .8, 1.22, -1.18, .82, .86, .3)
            rearPlate.Name = "LionEvolution"
            gem("d9edf5", side * .8, 1.25, 1.13, .2)
        end
    end
    if level >= 4 then
        ring(model, 0, 2.45, -1.62, 1.78, "a978ff")
    end
    if level >= 5 then
        for i = -1, 1 do
            local spike = box(model, "ffd447", i * .53, 4.42 + (1 - math.abs(i)) * .28, .57, .35, .86, .34, rot(0, 0, i * -.25))
            spike.Name = "LionEvolution"
            local rearSpike = box(model, "ffd447", i * .53, 4.42 + (1 - math.abs(i)) * .28, -.78, .35, .86, .34, rot(0, 0, i * -.25))
            rearSpike.Name = "LionEvolution"
        end
        box(model, "d99c28", 0, 1.1, 1.02, 2.05, .34, .32).Name = "LionEvolution"
        box(model, "d99c28", 0, 1.1, -1.34, 2.05, .34, .32).Name = "LionEvolution"
    end
    return model
end

-- Shared hero evolution layers feed cards, previews and the following companion.
function Art.evolveHero(model, hero, level)
    if hero == "lion" then return Art.evolveLion(model, level) end
    if hero == "balloon" then
        if level >= 2 then
            ring(model, 0, 2.9, -1.67, 1.72, "ffd36e")
            ball(model, "ffd36e", 0, 1.1, .08, .55, .48, .5, nil, Enum.PartType.Ball, true)
            ball(model, "ffd447", 0, 1.86, 1.38, .66, .66, .2).Name = "BalloonEvolution"
            ball(model, "fff1a2", 0, 1.86, 1.51, .3, .3, .1).Name = "BalloonEvolution"
        end
        if level >= 3 then
            ring(model, 0, 3.2, -1.82, 2.0, "b68cff")
            ball(model, "fff1a2", -.54, 3.73, .91, .35, .35, .25, nil, Enum.PartType.Ball, true)
            ball(model, "fff1a2", .54, 3.73, .91, .35, .35, .25, nil, Enum.PartType.Ball, true)
        end
    elseif hero == "camel" then
        if level >= 2 then
            box(model, "d99c28", -.42, 3.15, -.08, 2.28, .27, 2.05)
            box(model, "8c55a4", -.42, 3.31, -.06, 1.7, .18, 1.52)
            for _, side in {-1, 1} do box(model, "ffd36e", side * 1.45, 1.63, -.48, .4, .72, .52) end
            box(model, "ffd447", 1.77, 3.15, .49, .42, .68, .72).Name = "CamelEvolution"
            ball(model, "fff1a2", 1.82, 3.16, .88, .28, .3, .16).Name = "CamelEvolution"
        end
        if level >= 3 then
            ball(model, "ffd36e", 1.98, 4.78, .12, .9, .32, .82, nil, Enum.PartType.Ball, true)
            ball(model, "b68cff", -.42, 3.53, -.08, 1.08, .38, .92, nil, Enum.PartType.Ball, true)
        end
    end
    return model
end

return Art
