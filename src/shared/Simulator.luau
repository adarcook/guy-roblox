local Config = require(if script then script.Parent:WaitForChild("SimulatorConfig") else "./SimulatorConfig")
local Simulator = {}

local function count(value, maximum)
    if type(value) ~= "number" or value ~= value then return 0 end
    return math.clamp(math.floor(value), 0, maximum)
end

local function knownSet(saved, known)
    local result = {}
    if type(saved) ~= "table" then return result end
    for key in known do
        local id = tostring(key)
        if saved[id] == true then result[id] = true end
    end
    return result
end

function Simulator.coins(state)
    local balance = 0
    for _ in state.collected do balance += Config.coinReward end
    for _ in state.words do balance += Config.wordReward end
    for i = 1, state.eggs do balance -= Config.eggs[i].cost end
    return balance
end

function Simulator.restore(saved)
    saved = if type(saved) == "table" then saved else {}
    local state = {
        training = count(saved.training, Config.maxTraining),
        collected = knownSet(saved.collected, Config.coins),
        words = knownSet(saved.words, Config.words),
        eggs = 0,
    }
    for i = 1, count(saved.eggs, #Config.eggs) do
        if Simulator.coins(state) < Config.eggs[i].cost then break end
        state.eggs = i
    end
    return state
end

-- Coin and word IDs earn once. Each egg costs a fixed amount and unlocks in order.
-- A union of discoveries and the highest egg tier preserve both concurrent saves.
function Simulator.merge(old, earned)
    local result = Simulator.restore(old)
    for id in earned.collected do result.collected[id] = true end
    for id in earned.words do result.words[id] = true end
    result.training = math.max(result.training, earned.training)
    result.eggs = math.max(result.eggs, earned.eggs)
    return result
end

function Simulator.speed(state)
    local speed = Config.baseSpeed + state.training
    for i = 1, state.eggs do speed += Config.eggs[i].boost end
    return speed
end

function Simulator.train(state, flag, nextFlag)
    if not Config.flags[flag] or flag ~= nextFlag or state.training >= Config.maxTraining then return nil end
    state.training += 1
    return flag % #Config.flags + 1
end

function Simulator.collect(state, id)
    if type(id) ~= "string" then return false end
    local index = tonumber(id)
    if not index or tostring(index) ~= id or not Config.coins[index] or state.collected[id] then return false end
    state.collected[id] = true
    return true
end

function Simulator.discover(state, id)
    if not Config.words[id] or state.words[id] then return nil end
    state.words[id] = true
    return id
end

function Simulator.hatch(state)
    local egg = Config.eggs[state.eggs + 1]
    if not egg then return nil, "complete" end
    if Simulator.coins(state) < egg.cost then return nil, "short" end
    state.eggs += 1
    return egg.pet
end

return Simulator
