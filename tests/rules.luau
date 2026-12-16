local Game = require("../src/shared/Game")
local levels = require("../src/shared/Levels")
local Progress = require("../src/shared/Progress")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local place = roblox.deserializePlace(fs.readFile("build/playtest.rbxl"))
local scripts = 0
for _,obj in place:GetDescendants() do
    if obj:IsA("LuaSourceContainer") then
        luau.compile(obj.Source)
        scripts += 1
    end
end
assert(place.StarterPlayer.StarterPlayerScripts.Main:IsA("LocalScript"))
assert(place.ServerScriptService.Session:IsA("Script"))
print("Compiled",scripts,"packaged scripts")

local lines = require("@lune/serde").decode("json",fs.readFile("voice.json")).clips
local expected = {home=true, locked=true, collection=true}
for _,level in levels do
    for _,phase in {"find","play","retry","won"} do
        local key = level.id.."_"..phase
        assert(not expected[key],key)
        expected[key] = true
    end
end
for key in expected do assert(lines[key],"Missing narration "..key) end
for key, clip in lines do assert(expected[key] or clip.phonemes,"Unknown narration "..key) end
for key,id in require("../src/client/Voices") do
    assert(lines[key] and type(id)=="string" and id:match("^[1-9]%d*$"),key)
end

local s,other = Game.new({}),Game.new({})
local n = 0
local function step(verb,value,expect)
    local round = s.round
    local actual = Game.step(s,round,verb,value)
    assert(actual==(expect or "ok"),verb.." returned "..actual)
    assert(s.round==round+((actual=="ok" or actual=="reward") and 1 or 0))
    n+=1
end
step("start",3,"invalid")
step("start",-1,"invalid")
step("start","1","invalid")
step("reward","lion","invalid")
step("start",1)
step("home")
step("touch",1,"invalid")
for i,l in levels do
    assert(string.sub(l.word,1,#l.letter)==l.letter)
    assert(table.find(l.choices,l.id) and #l.choices==3)
    step("start",i)
    assert(s.phase=="find" and s.target==i)
    assert(Game.step(s,s.round-1,"pick",l.id)=="invalid")
    step("pick","unknown","invalid")
    for _,id in s.options do
        if id~=l.id then step("pick",id,"again") end
    end
    step("pick",l.id)
    assert(s.phase=="play")
    -- RemoteFunction arrays must stay dense even when the middle balloon goes first.
    assert(#s.used==l.count)
    for k=1,l.count do assert(s.used[k]==false) end
    step("touch",0,"invalid")
    step("touch",.5,"invalid")
    if l.action=="ride" then step("touch",2,"invalid") end
    for j=1,l.count do
        local index = if l.action=="release" then j%l.count+1 else j
        step("touch",index,if i==1 and j==l.count then "reward" else "ok")
        assert(#s.used==l.count and s.used[index]==true)
        step("touch",index,"invalid")
    end
    if i>1 then
        assert(s.phase=="review" and s.target<i and not s.bag[l.id])
        step("pick",levels[s.target].id,"reward")
    end
    assert(s.phase=="won" and s.bag[l.id] and not other.bag[l.id])
    s = Game.new(Progress.merge(s.bag,{}))
    assert(s.bag[l.id])
end
step("start",1)
assert(not Progress.open(levels,other.bag,2))
local merged = Progress.merge({lion=true},{balloon=true,camel=false})
assert(merged.lion and merged.balloon and not merged.camel)
print("Passed",n,"transitions, replay, isolation, save merge and restore")
