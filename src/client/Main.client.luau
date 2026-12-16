local player = game:GetService("Players").LocalPlayer
local controls = require(player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()
local starterGui = game:GetService("StarterGui")
for _, component in {Enum.CoreGuiType.Chat, Enum.CoreGuiType.PlayerList} do
    pcall(function() starterGui:SetCoreGuiEnabled(component,false) end)
end
local shared = game:GetService("ReplicatedStorage")
local levels = require(shared:WaitForChild("Levels"))
local progress = require(shared:WaitForChild("Progress"))
local ui = require(script.Parent:WaitForChild("UI"))
local scene = require(script.Parent:WaitForChild("Scene"))
local audio = require(script.Parent:WaitForChild("Audio"))
local actions = require(script.Parent:WaitForChild("Actions"))
local rpc = shared:WaitForChild("Adventure")
local state,clip,animation
local busy = false
local draw
local function say(key)
    clip = key
    audio.play(key)
end
local function sparkle(x,y)
    local size = ui.root.AbsoluteSize
    ui.stars(x*size.X,y*size.Y)
end
local function request(verb,value)
    if busy or not ui.root.Enabled then return end
    busy = true
    local ok,new,result = pcall(function()
        return rpc:InvokeServer(if state then state.round else 0,verb,value)
    end)
    if not ok or not new then
        busy = false
        ui.warning.Text = "מתחברים…"
        task.delay(1,function() request("sync") end)
        return
    end
    if verb == "island" then
        state = new
    elseif result=="again" then
        ui.prompt.Text = "ננסה יחד שוב!"
        local retry = levels[state.target].id.."_retry"
        audio.play(if audio.has(retry) then retry else clip)
        task.delay(1.2,function()
            if ui.root.Enabled and state.round==new.round then
                ui.prompt.Text = "איפה ה"..levels[state.target].word.."?"
            end
        end)
    elseif result~="busy" then
        if result=="ok" or result=="reward" then
            audio.feedback(result=="reward")
            if verb=="touch" then
                sparkle(.5,.48)
                animation(value)
            end
        end
        state = new
        draw()
    end
    busy = false
end
local function home() request("home") end
local page = 1
local function visibleLevels(redraw)
    local rows = {}
    local first = 3*(page-1)+1
    for i=first,math.min(first+2,#levels) do rows[i] = levels[i] end
    if #levels>3 then
        ui.button("עוד",.12,.77,.15,.075,"533c91",function()
            if busy or not ui.root.Enabled then return end
            page = page%math.ceil(#levels/3)+1
            redraw()
        end)
    end
    return rows
end
local function collection()
    if busy or not ui.root.Enabled then return end
    scene.clear()
    ui.title.Text = "האוצרות שלי"
    ui.prompt.Text = "נוגעים בחבר כדי לשמוע שוב"
    ui.footer.Text = "מה כבר אספנו?"
    say("collection")
    for i,l in visibleLevels(collection) do
        local found = state.bag[l.id]
        scene.add(if found then l.id else "chest",(1-(i-1)%3)*6,(i-1)%3+1,if found then l.word else "?",function()
            if found then
                ui.footer.Text = l.letter.." כמו "..l.word
                sparkle(.5,.52)
                say(l.id.."_won")
            else
                ui.footer.Text = "נשחק כדי לפתוח את התיבה"
                audio.play("locked")
            end
        end)
    end
end

local function heading(title,prompt,footer,key)
    ui.title.Text,ui.prompt.Text,ui.footer.Text = title,prompt,footer
    if key ~= clip then say(key) end
    ui.pop()
end
draw = function()
    scene.clear()
    local s = state
    local l = levels[s.index]
    ui.warning.Text = if s.offline then "השמירה לא אושרה" else ""
    if s.phase=="home" then
        scene.island("home",0)
        heading("ממלכת האותיות","שלום גיא! לאן נטוס?","נוגעים בשער זוהר","home")
        for i,level in visibleLevels(draw) do
            local open = progress.open(levels,s.bag,i)
            local a = scene.add(if open then "portal" else "chest",(1-(i-1)%3)*6.4,(i-1)%3+1,level.letter,function()
                if open then
                    request("start",i)
                else
                    ui.footer.Text = "קודם נשחק באות "..levels[i-1].letter
                    audio.play("locked")
                end
            end)
            if not open then a.model:ScaleTo(1.35) end
        end
        ui.button("אוסף",.88,.88,.16,.09,"a34076",collection)
        ui.button("אי הריצה",.12,.88,.20,.09,"16725f",function() request("island") end)
    elseif s.phase=="find" or s.phase=="review" then
        scene.island(l.theme,s.index)
        local target = levels[s.target]
        heading(target.letter.."   "..target.name,"איפה ה"..target.word.."?",
            if s.phase=="review" then "מי זוכר?" else "נוגעים בתמונה",target.id.."_find")
        for i,id in s.options do
            local a = scene.add(id,(2-i)*6,i,"",function() request("pick",id) end)
            a.caption.Visible = false
        end
    elseif s.phase=="play" then
        scene.island(l.theme,s.index)
        heading(l.letter.." כמו "..l.word,l.hint,string.rep("★ ",s.steps)..string.rep("☆ ",l.count-s.steps),l.id.."_play")
        animation = actions[l.action](l,s,function(i) request("touch",i) end)
    else
        heading("כל הכבוד גיא!",l.letter.." כמו "..l.word,"בוא נגיד יחד "..l.word.."!",l.id.."_won")
        scene.add(l.id,0,1,l.word,function() audio.play(clip) end)
        sparkle(.5,.48)
        ui.button("שוב",.12,.88,.16,.09,"a34076",function() request("start",s.index) end)
        ui.button(if levels[s.index+1] then "הבא" else "בית",.88,.88,.16,.09,"16725f",function()
            if levels[s.index+1] then request("start",s.index+1) else home() end
        end)
    end
end

ui.label(ui.root,"בית",.117,.149,.155,.085,"533c91",home)
ui.label(ui.root,"שמע",.883,.149,.155,.085,"533c91",function()
    audio.play(clip)
    ui.pop()
    if not audio.has(clip) then
        ui.warning.Text = "הקריינות עדיין לא זמינה"
    end
end)
for i,key in {"music","effects"} do
    local prefix = if i==1 then "♫" else "צליל"
    local volume = audio[key]
    local step = 1
    local b
    b = ui.label(ui.root,prefix.." 1",if i==1 then .117 else .883,.241,.146,.073,"176075",function()
        step = (step+1)%3
        audio[key] = volume*step
        b.Text = prefix.." "..step
        if i==2 then audio.feedback(false) end
    end)
end
local function mode()
    local active = player:GetAttribute("GuyAdventure") == true
    if ui.root.Enabled == active then return end
    ui.root.Enabled = active
    scene.setActive(active)
    if active then
        controls:Disable()
        request("sync")
    else
        scene.clear()
        audio.play(nil)
        clip = nil
        controls:Enable()
    end
end
player:GetAttributeChangedSignal("GuyAdventure"):Connect(mode)
mode()
