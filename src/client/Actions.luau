local scene = require(script.Parent:WaitForChild("Scene"))
local ui = require(script.Parent:WaitForChild("UI"))
local Art = require(script.Parent:WaitForChild("Art"))
local Actions = {}
local function animate(seconds,step)
    local elapsed = 0
    while elapsed < seconds do
        elapsed += game:GetService("RunService").Heartbeat:Wait()
        step(math.min(1,elapsed/seconds))
    end
end
function Actions.jump(level,s,touch)
    local a = scene.add(level.id,0,1,"קפוץ!",function() touch(1) end)
    a.model:ScaleTo(1.4)
    return function()
        animate(1,function(u)
            a.y = 3*math.sin(math.pi*u)
            a.tilt = .25*math.sin(2*math.pi*u)
        end)
    end
end
function Actions.release(level,s,touch)
    local items = {}
    for i=1,level.count do
        if not s.used[i] then
            items[i] = scene.add(level.id,(i-2)*6,i,"↑",function() touch(i) end)
        end
    end
    return function(i)
        local a = items[i]
        a.hit.Visible = false
        animate(.85,function(u)
            a.y = 12*u*u
            a.tilt = .35*math.sin(u*6)
        end)
    end
end
function Actions.ride(level,s,touch)
    local a = scene.add(level.id,-7+s.steps*4)
    -- Small explorer on the saddle.
    local p = Art.part
    p(a.model,"129da4",-.47,3.42,0,.96,1.25,1)
    p(a.model,"ffc587",-.42,4.34,0,1.31,1.32,1.3)
    p(a.model,"ff6342",-.42,4.9,0,1.69,.39,1.63)
    p(a.model,"ffb544",-.42,5.1,0,1.13,.51,1.1)
    for _,side in {-1,1} do
        p(a.model,"30223c",-.23+.26*side,4.38,.58,.13,.2,.13)
        p(a.model,"334789",-.16,2.97,.86*side,.54,1,.42)
    end
    local nextStep = s.steps+1
    local star = ui.button("★",.5+(nextStep-2)*.16,.36,.105,.128,"dd7728",function() touch(nextStep) end)
    star.TextColor3 = Color3.fromHex("ffef77")
    return function()
        star.Visible = false
        local start = a.x
        animate(1.15,function(u)
            a.x = start+4*u
            a.y = .35*math.abs(math.sin(u*4*math.pi))
            a.tilt = .08*math.sin(u*4*math.pi)
        end)
    end
end
return Actions
