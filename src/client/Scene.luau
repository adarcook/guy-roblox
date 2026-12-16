local Art = require(script.Parent:WaitForChild("Art"))
local ui = require(script.Parent:WaitForChild("UI"))
local scene = {}
local V, at, rot = Vector3.new,CFrame.new,CFrame.Angles
local light = game:GetService("Lighting")
local bloom = Instance.new("BloomEffect")
bloom.Intensity, bloom.Size, bloom.Threshold = .26,22,1.18
bloom.Enabled = false
bloom.Parent = light
local world = Art.model(workspace,"Kingdom")
local islands, actors = {},{}
local focus = V(0,3.25,0)
local eye = V(0,10,26)
local active = false
local avatarFov, islandLight

function scene.setActive(enabled)
    if active == enabled then return end
    active = enabled
    bloom.Enabled = enabled
    local camera = workspace.CurrentCamera
    if enabled then
        islandLight = {light.ClockTime, light.Brightness, light.Ambient, light.OutdoorAmbient}
        light.ClockTime, light.Brightness = 14, 2
        light.Ambient = Color3.fromHex("c7b5d8")
        light.OutdoorAmbient = Color3.fromHex("bdcdea")
        avatarFov = camera.FieldOfView
        camera.CameraType = Enum.CameraType.Scriptable
    else
        light.ClockTime, light.Brightness, light.Ambient, light.OutdoorAmbient = table.unpack(islandLight)
        camera.FieldOfView = avatarFov
        camera.CameraType = Enum.CameraType.Custom
        local character = game:GetService("Players").LocalPlayer.Character
        if character then camera.CameraSubject = character:FindFirstChildOfClass("Humanoid") end
    end
end
local clouds = {}
for i=1,13 do
    local cloud = Art.model(world,"Cloud")
    for j=-2,2 do
        Art.part(cloud,"fffaff",j*2,0,0,5,5-math.abs(j)*1.6,5)
    end
    clouds[i] = cloud
end
function scene.island(theme,number)
    if not islands[theme] then
        local m = Art.island(world,theme)
        for _,side in {-1,1} do
            local x = side*6.8
            Art.part(m,"9478c1",x,2,-16,5.2,3.8,4.5)
            Art.part(m,"5dc99a",x,3.27,-16,5.7,1.6,4.7)
            Art.part(m,"ffe38a",x,4.64,-16,1.4,2.05,1.33)
            Art.part(m,"f47695",x,5.66,-16,2.2,1.25,2)
            Art.part(m,"63ccea",x,-2.3,-14.6,.62,10,.62,nil,Enum.PartType.Block)
        end
        m:PivotTo(at(number*54,0,0))
        islands[theme] = m
    end
    focus = V(number*54,3.25,0)
end
function scene.clear()
    for _,a in actors do a.model:Destroy() end
    table.clear(actors)
    ui.layer:ClearAllChildren()
end
function scene.add(id,x,index,caption,callback)
    local model = Art.item(world,id,index)
    local a = {model=model,x=x,y=.1,z=0,angle=0}
    if callback then
        a.hit = ui.button("",0,0,.2,.34,nil,callback)
        a.hit.AutoButtonColor = false
        a.caption = ui.label(a.hit,caption,.5,if id=="portal" then .49 else .98,
            .94,if id=="portal" then .56 else .23,if id=="portal" then nil else "533c91")
    end
    table.insert(actors,a)
    return a
end

game:GetService("RunService"):BindToRenderStep("LetterCamera",Enum.RenderPriority.Camera.Value+1,function(dt)
    if not active then return end
    local camera = workspace.CurrentCamera
    local t = os.clock()
    local size = camera.ViewportSize
    local width = math.max(1,size.X)
    local h = math.max(1,size.Y)
    local distance = math.max(1,1.34*h/width)
    local target = focus + V(0,6.75,26)*distance
    eye = eye:Lerp(target,1-math.exp(-dt*7))
    camera.FieldOfView = 36
    camera.CFrame = CFrame.lookAt(eye,eye-V(0,6.75,26))
    camera.Focus = at(focus)
    for i,m in clouds do
        m:PivotTo(at(eye.X+(i-7)*6+2*math.sin(t*.15+i),5+4*math.sin(i*17),-23-i%3*6))
    end
    for i,a in actors do
        local bob = .09*math.sin(t*2+i)
        local p = V(focus.X+a.x,a.y+.1+bob,a.z)
        a.model:PivotTo(at(p)*rot(0,a.angle+.09*math.sin(t+i),a.tilt or 0))
        if a.hit then
            local xy, visible = camera:WorldToViewportPoint(p+V(0,2.38,0))
            a.hit.Visible = visible and (eye-target).Magnitude<2
            a.hit.Position = UDim2.fromOffset(xy.X,xy.Y)
            a.hit.Size = UDim2.fromOffset(math.min(width*.29,h*.32/distance),h*.36/distance)
        end
    end
end)
return scene
