local player = game:GetService("Players").LocalPlayer
local root = Instance.new("ScreenGui")
root.ResetOnSpawn = false
root.Name = "LetterWorld"
root.Enabled = false
root.ScreenInsets = Enum.ScreenInsets.None
root.Parent = player:WaitForChild("PlayerGui")
local ui = {root=root}
local scale, pos = UDim2.fromScale, UDim2.fromOffset
local tween = game:GetService("TweenService")
local function label(parent,caption,x,y,w,h,color,callback)
    local b = Instance.new(if callback then "TextButton" else "TextLabel")
    b.AnchorPoint = Vector2.new(.5,.5)
    b.Position, b.Size = scale(x,y),scale(w,h)
    b.Text = caption
    b.TextColor3 = Color3.fromHex("ffffff")
    b.Font = Enum.Font.GothamBold
    b.TextScaled = true
    local pad = Instance.new("UIPadding")
    pad.PaddingLeft, pad.PaddingRight = UDim.new(.04,0),UDim.new(.04,0)
    pad.PaddingTop, pad.PaddingBottom = UDim.new(.08,0),UDim.new(.08,0)
    if caption ~= "" then pad.Parent = b end
    b.TextDirection = Enum.TextDirection.RightToLeft
    b.AutoLocalize = false
    b.BackgroundTransparency = if color then .05 else 1
    b.BackgroundColor3 = Color3.fromHex(color or "ffffff")
    b.BorderSizePixel = 0
    local edge = Instance.new("UICorner")
    edge.CornerRadius = UDim.new(.4,0)
    edge.Parent = b
    local stroke = Instance.new("UIStroke")
    stroke.Color = Color3.fromHex("332450")
    stroke.Thickness = 2
    stroke.Parent = b
    if callback then b.Activated:Connect(callback) end
    b.Parent = parent
    return b
end
ui.label = label
ui.title = label(root,"ממלכת האותיות",.5,.143,.58,.097,"382967")
ui.prompt = label(root,"רק רגע…",.5,.242,.51,.072,"176075")
ui.footer = label(root,"",.5,.886,.58,.087,"382967")
ui.warning = label(root,"",.5,.962,.55,.04)
ui.layer = Instance.new("Frame")
ui.layer.Size = scale(1,1)
ui.layer.BackgroundTransparency = 1
ui.layer.Parent = root
function ui.button(text,x,y,w,h,color,callback)
    return label(ui.layer,text,x,y,w,h,color,callback)
end
function ui.pop()
    local s = Instance.new("UIScale")
    s.Scale = .55
    s.Parent = ui.title
    tween:Create(s,TweenInfo.new(.45,Enum.EasingStyle.Back),{Scale=1}):Play()
    game:GetService("Debris"):AddItem(s,.6)
end
function ui.stars(x,y)
    for i=1,14 do
        local a = i*math.pi/7
        local star = label(root,"★",0,0,.048,.069)
        star.TextColor3 = Color3.fromHex(if i%2==0 then "ffdf58" else "fff5c4")
        star.Position = pos(x,y)
        star.ZIndex = 5
        local distance = root.AbsoluteSize.Y*(.16+.08*(i%3))
        tween:Create(star,TweenInfo.new(1),{Position=pos(x+math.cos(a)*distance,y+math.sin(a)*distance),
            Rotation=145,Size=scale(0,0)}):Play()
        game:GetService("Debris"):AddItem(star,1)
    end
end
return ui
