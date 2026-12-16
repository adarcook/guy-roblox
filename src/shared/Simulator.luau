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
    for id in state.rewards do balance += Config.starRewards[id].value end
    for _ in state.words do balance += Config.wordReward end
    for _, record in state.learning do if record.completed then balance += Config.learningReward * (1 + record.repeats) end end
    for i = 1, state.eggs do balance -= Config.eggs[i].cost end
    for i = 2, state.lionLevel do balance -= Config.lionUpgrades[i].cost end
    return balance
end

function Simulator.restore(saved)
    saved = if type(saved) == "table" then saved else {}
    local state = {
        training = count(saved.training, Config.maxTraining),
        collected = knownSet(saved.collected, Config.coins),
        rewards = knownSet(saved.rewards, Config.starRewards),
        words = knownSet(saved.words, Config.words),
        eggs = 0,
        lionLevel = 1,
        learning = {},
        lastPet = if saved.lastPet == "lion" or saved.lastPet == "camel" then saved.lastPet else nil,
    }
    if type(saved.learning) == "table" then
        for id in Config.words do
            local record = saved.learning[id]
            if type(record) == "table" then
                state.learning[id] = {attempts = count(record.attempts, 10000), firstCorrect = record.firstCorrect == true, completed = record.completed == true, repeats = count(record.repeats, 1000000)}
            end
        end
    end
    for i = 1, count(saved.eggs, #Config.eggs) do
        if Simulator.coins(state) < Config.eggs[i].cost then break end
        state.eggs = i
    end
    -- Upgrade levels are derived from saved progress; never trust a negative balance.
    if state.learning.lion and state.learning.lion.completed then
        for i = 2, count(saved.lionLevel, #Config.lionUpgrades) do
            if Simulator.coins(state) < Config.lionUpgrades[i].cost then break end
            state.lionLevel = i
        end
    end
    return state
end

-- Coin and word IDs earn once. Each egg costs a fixed amount and unlocks in order.
-- A union of discoveries and the highest egg tier preserve both concurrent saves.
function Simulator.merge(old, earned)
    local result = Simulator.restore(old)
    for id in earned.collected do result.collected[id] = true end
    for id in earned.rewards do
        if Config.starRewards[id] then result.rewards[id] = true end
    end
    for id in earned.words do result.words[id] = true end
    for id, record in earned.learning do
        local prior = result.learning[id]
        if not prior then
            result.learning[id] = table.clone(record)
        else
            prior.attempts = math.max(prior.attempts, record.attempts)
            prior.completed = prior.completed or record.completed
            prior.repeats = math.max(prior.repeats, record.repeats)
            prior.firstCorrect = prior.firstCorrect and record.firstCorrect
        end
    end
    result.lastPet = earned.lastPet or result.lastPet
    result.training = math.max(result.training, earned.training)
    result.eggs = math.max(result.eggs, earned.eggs)
    result.lionLevel = math.max(result.lionLevel, earned.lionLevel)
    return Simulator.restore(result)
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

-- Reward IDs are whitelisted and remembered in the same derived balance as pickups.
function Simulator.reward(state, id)
    if type(id) ~= "string" or not Config.starRewards[id] or state.rewards[id] then return false end
    state.rewards[id] = true
    return true
end

function Simulator.discover(state, id)
    if not Config.words[id] or state.words[id] then return nil end
    state.words[id] = true
    return id
end

function Simulator.answer(state, id, choice)
    if type(id) ~= "string" or not Config.words[id] or type(choice) ~= "string" or not Config.words[choice] then return nil end
    local record = state.learning[id]
    if not record then
        record = {attempts = 0, firstCorrect = false, completed = false, repeats = 0}
        state.learning[id] = record
    end
    record.attempts = math.min(record.attempts + 1, 10000)
    local correct = choice == id
    if record.attempts == 1 then record.firstCorrect = correct end
    if correct then
        if record.completed then record.repeats = math.min(record.repeats + 1, 1000000) end
        record.completed = true
    end
    return correct
end

-- Only learning the letter unlocks the guardian encounter, not buying an egg.
function Simulator.hasLion(state)
    local record = state.learning.lion
    return record ~= nil and record.completed == true
end

-- Encounter state is session-local; time and proximity are supplied by the server.
function Simulator.guardianStep(state, battle, nearby, now)
    if battle.won then return nil end
    if not nearby then
        battle.nextHit, battle.hits = nil, 0
        return nil
    end
    if not Simulator.hasLion(state) then return "locked" end
    if not battle.nextHit then
        battle.nextHit = now + Simulator.guardianInterval(state)
        battle.hits = 0
        return "start", 0
    end
    if now < battle.nextHit then return nil end
    battle.hits += 1
    battle.nextHit = now + Simulator.guardianInterval(state)
    battle.won = battle.hits >= Config.guardian.hits
    return if battle.won then "won" else "hit", battle.hits
end

-- Only learning Aleph grants access. Server checks each purchase and deducts
-- the price through the single derived balance in Simulator.coins.
function Simulator.upgradeLion(state)
    if not Simulator.hasLion(state) then return nil, "locked" end
    local nextLevel = state.lionLevel + 1
    local upgrade = Config.lionUpgrades[nextLevel]
    if not upgrade then return nil, "complete" end
    if Simulator.coins(state) < upgrade.cost then return nil, "short" end
    state.lionLevel = nextLevel
    return nextLevel
end

function Simulator.guardianInterval(state)
    return math.max(.65, Config.guardian.interval - (state.lionLevel - 1) * .22)
end

function Simulator.hatch(state)
    local egg = Config.eggs[state.eggs + 1]
    if not egg then return nil, "complete" end
    if Simulator.coins(state) < egg.cost then return nil, "short" end
    state.eggs += 1
    return egg.pet
end

return Simulator
