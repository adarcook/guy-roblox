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
    for hero, upgrades in Config.heroUpgrades do
        local level = state[hero .. "Level"] or 1
        for i = 2, level do balance -= upgrades[i].cost end
    end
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
        balloonLevel = 1,
        camelLevel = 1,
        learning = {},
        worldProgress = knownSet(saved.worldProgress, Config.worldProgress),
        lastPet = if saved.lastPet == "lion" or saved.lastPet == "balloon" or saved.lastPet == "camel" then saved.lastPet else nil,
    }
    if type(saved.learning) == "table" then
        for id in Config.words do
            local record = saved.learning[id]
            if type(record) == "table" then
                state.learning[id] = {
                    attempts = count(record.attempts, 10000),
                    firstCorrect = record.firstCorrect == true,
                    completed = record.completed == true,
                    repeats = count(record.repeats, 1000000),
                    repeatReadyAt = count(record.repeatReadyAt, 9007199254740991),
                }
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
    for hero, upgrades in Config.heroUpgrades do
        if Simulator.hasLearned(state, hero) then
            for i = 2, count(saved[hero .. "Level"], #upgrades) do
                if Simulator.coins(state) < upgrades[i].cost then break end
                state[hero .. "Level"] = i
            end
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
            prior.repeatReadyAt = math.max(prior.repeatReadyAt or 0, record.repeatReadyAt or 0)
            prior.firstCorrect = prior.firstCorrect and record.firstCorrect
        end
    end
    result.lastPet = earned.lastPet or result.lastPet
    for id in earned.worldProgress do result.worldProgress[id] = true end
    result.training = math.max(result.training, earned.training)
    result.eggs = math.max(result.eggs, earned.eggs)
    result.lionLevel = math.max(result.lionLevel, earned.lionLevel)
    for hero in Config.heroUpgrades do result[hero .. "Level"] = math.max(result[hero .. "Level"], earned[hero .. "Level"]) end
    return Simulator.restore(result)
end

function Simulator.canEnterCastle(state)
    return Simulator.hasLearned(state, "lion")
        and Simulator.hasLearned(state, "balloon")
        and Simulator.hasLearned(state, "camel")
        and state.rewards[Config.rewardIds.guardianVictory] == true
        and state.worldProgress.balloonUsed == true
        and state.rewards[Config.rewardIds.skyTreasure] == true
        and state.worldProgress.camelRode == true
        and state.rewards[Config.rewardIds.desertTreasure] == true
end

function Simulator.canCompleteWorldOne(state)
    if not Simulator.canEnterCastle(state) or state.rewards[Config.rewardIds.worldOne] then return false end
    return true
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

function Simulator.answer(state, id, choice, now)
    if type(id) ~= "string" or not Config.words[id] or type(choice) ~= "string" or not Config.words[choice] then return nil end
    local record = state.learning[id]
    if not record then
        record = {attempts = 0, firstCorrect = false, completed = false, repeats = 0, repeatReadyAt = 0}
        state.learning[id] = record
    end
    record.attempts = math.min(record.attempts + 1, 10000)
    local correct = choice == id
    if record.attempts == 1 then record.firstCorrect = correct end
    local rewarded = correct and not record.completed
    if correct then
        now = if type(now) == "number" then now else os.time()
        if not record.completed then
            record.repeatReadyAt = now + Config.repeatLearningCooldown
        else
            if now >= (record.repeatReadyAt or 0) and record.repeats < 1000000 then
                record.repeats += 1
                record.repeatReadyAt = now + Config.repeatLearningCooldown
                rewarded = true
            end
        end
        record.completed = true
    end
    return correct, rewarded
end

-- Only learning the letter unlocks the guardian encounter, not buying an egg.
function Simulator.hasLearned(state, id)
    local record = state.learning[id]
    return record ~= nil and record.completed == true
end

function Simulator.hasHero(state, id)
    if type(id) ~= "string" then return false end
    if Simulator.hasLearned(state, id) or state.lastPet == id then return true end
    for i = 1, state.eggs do if Config.eggs[i].pet == id then return true end end
    return false
end

function Simulator.hasLion(state)
    return Simulator.hasLearned(state, "lion")
end

function Simulator.nextHero(state, current)
    local heroes = Config.heroes
    local start = table.find(heroes, current) or 0
    for offset = 1, #heroes do
        local hero = heroes[(start + offset - 1) % #heroes + 1]
        if Simulator.hasHero(state, hero) then return hero end
    end
    return nil
end

-- One attack clock per fighter. Both encounters use the same timed strike rule.
local function advanceBattle(battle, fighter, now, interval, totalHits)
    if not fighter.nextHit then
        fighter.nextHit = now + interval
        return "start"
    end
    if now < fighter.nextHit then return nil end
    fighter.nextHit = now + interval
    battle.hits += 1
    battle.won = battle.hits >= totalHits
    return if battle.won then "won" else "hit"
end

function Simulator.guardianStep(state, battle, nearby, now)
    if battle.won then return nil end
    if not nearby then
        battle.nextHit, battle.hits = nil, 0
        return nil
    end
    if not Simulator.hasLion(state) then return "locked" end
    battle.hits = battle.hits or 0
    local event = advanceBattle(battle, battle, now, Simulator.guardianInterval(state), Config.guardian.hits)
    if event then return event, battle.hits end
    return nil
end

-- The optional encounter shares health across the NPC and all nearby lions.
-- Only fighters who struck and stayed in the arena are eligible for a reward.
function Simulator.cooperativeStep(battle, nearbyFighters, npcReady, now)
    if battle.won then return nil end
    local spec = Config.cloud
    local fighters = battle.fighters
    for id in fighters do
        local state = nearbyFighters[id]
        if not state or not Simulator.hasLion(state) or state.lastPet ~= "lion" then fighters[id] = nil end
    end
    local npcStruck = false
    if npcReady and battle.npc.hits < spec.npcHits and battle.hits < spec.hits - 1 then
        npcStruck = advanceBattle(battle, battle.npc, now, Config.guardian.interval, spec.hits) == "hit"
        if npcStruck then battle.npc.hits += 1 end
    end
    local attacks
    for id, state in nearbyFighters do
        if not Simulator.hasLion(state) or state.lastPet ~= "lion" then continue end
        local fighter = fighters[id] or {}
        fighters[id] = fighter
        local event = advanceBattle(battle, fighter, now, Simulator.guardianInterval(state), spec.hits)
        if event == "hit" or event == "won" then
            fighter.contributed = true
            attacks = attacks or {}
            table.insert(attacks, id)
            if battle.won then break end
        end
    end
    return attacks, npcStruck
end

-- Only learning Aleph grants access. Server checks each purchase and deducts
-- the price through the single derived balance in Simulator.coins.
function Simulator.upgradeLion(state)
    return Simulator.upgradeHero(state, "lion")
end

function Simulator.upgradeHero(state, hero)
    if hero == "lion" then
        if not Simulator.hasLion(state) then return nil, "locked" end
    elseif not Simulator.hasHero(state, hero) then
        return nil, "locked"
    end
    local upgrades = if hero == "lion" then Config.lionUpgrades else Config.heroUpgrades[hero]
    if not upgrades then return nil, "invalid" end
    local levelKey = hero .. "Level"
    local nextLevel = state[levelKey] + 1
    local upgrade = upgrades[nextLevel]
    if not upgrade then return nil, "complete" end
    if Simulator.coins(state) < upgrade.cost then return nil, "short" end
    state[levelKey] = nextLevel
    return nextLevel
end

function Simulator.guardianInterval(state)
    return math.max(.65, Config.guardian.interval - (state.lionLevel - 1) * .22)
end

function Simulator.balloonLift(level)
    return 62 + (level - 1) * 12
end

function Simulator.camelSpeedBonus(level)
    return 8 + (level - 1) * 2
end

function Simulator.camelSeatHeight(level)
    return ({1.6, 1.96, 2.14})[level] or 1.6
end

function Simulator.hatch(state)
    local egg = Config.eggs[state.eggs + 1]
    if not egg then return nil, "complete" end
    if not Simulator.hasLearned(state, egg.pet) then return nil, "locked" end
    if Simulator.coins(state) < egg.cost then return nil, "short" end
    state.eggs += 1
    return egg.pet
end

return Simulator
