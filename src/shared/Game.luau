local levels = require(if script then script.Parent:WaitForChild("Levels") else "./Levels")
local progress = require(if script then script.Parent:WaitForChild("Progress") else "./Progress")
local Game = {}

function Game.new(bag)
    return {phase="home", bag=progress.merge(nil, bag), round=0, index=0}
end

local function question(s, index)
    s.target = index
    s.options = table.clone(levels[index].choices)
    for i = #s.options, 2, -1 do
        local j = math.random(i)
        s.options[i], s.options[j] = s.options[j], s.options[i]
    end
end

function Game.step(s, round, verb, value)
    if s.round ~= round then return "invalid" end
    local level = levels[s.index]
    if verb == "home" then
        s.phase = "home"
    elseif verb == "start" and (s.phase == "home" or s.phase == "won")
        and type(value) == "number" and progress.open(levels,s.bag,value) then
        s.index, s.phase, s.used, s.steps = value, "find", table.create(levels[value].count,false), 0
        question(s,value)
    elseif verb == "pick" and (s.phase == "find" or s.phase == "review")
        and table.find(s.options,value) then
        if value ~= levels[s.target].id then return "again" end
        s.phase = if s.phase == "review" then "won" else "play"
    elseif verb == "touch" and s.phase == "play" and type(value) == "number"
        and value >= 1 and value <= level.count and value % 1 == 0 and not s.used[value]
        and (level.action ~= "ride" or value == s.steps+1) then
        s.used[value] = true
        s.steps += 1
        if s.steps == level.count then
            if s.index > 1 then
                s.phase = "review"
                question(s, math.random(1,s.index-1))
            else
                s.phase = "won"
            end
        end
    else
        return "invalid"
    end
    s.round += 1
    if s.phase == "won" then
        s.bag[level.id] = true
        return "reward"
    end
    return "ok"
end
return Game


