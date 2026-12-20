local Game = require("../src/shared/Game")
local levels = require("../src/shared/Levels")
local Progress = require("../src/shared/Progress")
local Recognition = require("../src/shared/Recognition")
local roblox = require("@lune/roblox")
local luau = require("@lune/luau")
local fs = require("@lune/fs")
local Art = luau.load(fs.readFile("src/client/Art.luau"), {environment = {
    Vector3=roblox.Vector3, CFrame=roblox.CFrame, Color3=roblox.Color3,
    Enum=roblox.Enum, Instance=roblox.Instance,
}})()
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
assert(place.Workspace.FallenPartsDestroyHeight == -50)
print("Compiled",scripts,"packaged scripts")

local voiceCatalog = require("@lune/serde").decode("json",fs.readFile("voice.json"))
local narrationChapters = require("../src/client/NarrationChapters")
local lines = voiceCatalog.clips
for chapter, events in voiceCatalog.chapters do
    local configured = narrationChapters[chapter]
    assert(configured, "Missing narration chapter mapping " .. chapter)
    for event, key in events do
        assert(configured[event] == key, string.format("Narration mapping mismatch: %s.%s", chapter, event))
    end
end
local expected = {home=true, locked=true, collection=true, welcome=true, retry=true, reward=true}
for _, chapter in voiceCatalog.chapters do
    for _, key in chapter do expected[key] = true end
end
for _,level in levels do
    expected[level.id.."_intro"] = true
    expected[level.id.."_question"] = true
    expected[level.id.."_success"] = true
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

-- Use Rojo's packaged world builder with Lune's Roblox instances. Roblox
-- characters, networking, prompts and device input still require Studio.
local Simulator = require("../src/shared/Simulator")
local Config = require("../src/shared/SimulatorConfig")
local testWorkspace = roblox.Instance.new("Workspace")
-- Lune does not implement Model scaling; Studio covers the imported tree visuals.
local builderSource, treeReplacements = place.ServerScriptService.RunningIsland.Source:gsub(
    "local function tree%(.-\nend\n\nlocal function prompt",
    "local function tree() end\n\nlocal function prompt", 1)
assert(treeReplacements == 1, "Expected to isolate the Studio-only tree builder")
local builder = luau.load(builderSource,{
    environment = {
        Vector3=roblox.Vector3, Vector2=roblox.Vector2, CFrame=roblox.CFrame,
        Color3=roblox.Color3, UDim=roblox.UDim, UDim2=roblox.UDim2, Enum=roblox.Enum,
        ColorSequence=roblox.ColorSequence, NumberSequence=roblox.NumberSequence,
        NumberRange=roblox.NumberRange,
        Instance=roblox.Instance, workspace=testWorkspace,
    },
})()
local island, spawn, eggs, gate = builder.build(Config)
assert(island.Parent == testWorkspace and spawn:IsA("SpawnLocation") and spawn.Neutral)
assert(island.Scenery.Meadow.CanCollide and spawn.Position.Y > island.Scenery.Meadow.Position.Y)
assert(#island.Coins:GetChildren() == #Config.coins)
for _, name in {"ForestReach", "DesertReach", "CastleRidge", "CoastalReach"} do
    assert(island.Scenery:FindFirstChild(name), "Missing expanded route: " .. name)
end
for _, name in {"ForestRamp", "DesertRamp", "RidgeRamp", "CoastalRamp"} do
    local ramp = island.Scenery:FindFirstChild(name, true)
    assert(ramp and ramp.Shape == roblox.Enum.PartType.Wedge and ramp.CanCollide, "Missing walkable ramp: " .. name)
end
local forestShelf = island.Scenery.ForestReach.ForestShelf
local desertShelf = island.Scenery.DesertReach.DesertShelf
local ridgeShelf = island.Scenery.CastleRidge.RidgeShelf
local coastalShelf = island.Scenery.CoastalReach.CoastalShelf
assert(math.abs(forestShelf.Position.X + forestShelf.Size.Y / 2 + 103) < .01, "Forest shelf must meet its ramp crest")
assert(math.abs(desertShelf.Position.X - desertShelf.Size.Y / 2 - 103) < .01, "Desert shelf must meet its ramp crest")
assert(math.abs(ridgeShelf.Position.Z + ridgeShelf.Size.Z / 2 - 398) < .01, "Ridge shelf must meet its ramp crest")
assert(math.abs(coastalShelf.Position.Z - coastalShelf.Size.Z / 2 - 620) <= 1, "Coastal shelf must meet its ramp crest")
local originalArea = island.Scenery.Meadow.Size.X * island.Scenery.Meadow.Size.Z
local playableArea = originalArea
for _, shelf in {forestShelf, desertShelf, ridgeShelf, coastalShelf} do
    playableArea += math.pi * shelf.Size.Y * shelf.Size.Z / 4
end
local expansionRatio = playableArea / originalArea
assert(expansionRatio >= 3 and expansionRatio <= 5, "Playable shelves should add 3 to 5 times the original meadow area")
assert(#island.Scenery.StarTrail:GetChildren() > 0)
local hiddenGrotto = island.Scenery.ForestReach:FindFirstChild("HiddenGrotto")
assert(hiddenGrotto, "Existing secret grotto should be discoverable from the forest route")
local secretStar = Config.secretStar.position
local firstCoin = island.Coins:FindFirstChild("1")
local islandOrigin = roblox.Vector3.new(firstCoin.Position.X - Config.coins[1][1], 0, firstCoin.Position.Z - Config.coins[1][2])
local function onShelf(position, shelf)
    local x = (position.X - shelf.Position.X) / (shelf.Size.Y / 2)
    local z = (position.Z - shelf.Position.Z) / (shelf.Size.Z / 2)
    return x * x + z * z < 1
end
assert(onShelf(island.Words.lion.Position, forestShelf), "Aleph must be in Forest Reach")
assert(onShelf(island.Words.camel.Position, desertShelf), "Gimel must be in Desert Reach")
local balloonMarker = island.Words.balloon
local firstSkyIsland
for _, item in island.Scenery.SkyIslands:GetChildren() do
    if item.Name == "FloatingIsland" and math.abs(item.Position.X - balloonMarker.Position.X) < .01 then
        firstSkyIsland = item
        break
    end
end
assert(firstSkyIsland and balloonMarker.Position.Y > 8, "Bet must begin on the first elevated sky island")
local castleGate = island.Scenery.Castle:FindFirstChild("Gate")
assert(castleGate and onShelf(castleGate.Position, ridgeShelf), "The final gate must stand on Castle Ridge")
assert(onShelf(island.Scenery.TreasureChests.forest_chest.Position, forestShelf))
assert(onShelf(island.Scenery.TreasureChests.desert_chest.Position, desertShelf))
assert(onShelf(island.Scenery.DesertTreasure.Position, desertShelf))
local secretX, secretZ = secretStar[1] - (forestShelf.Position.X - islandOrigin.X), secretStar[2] - (forestShelf.Position.Z - islandOrigin.Z)
local secretShelfRatio = (secretX / (forestShelf.Size.Y / 2)) ^ 2 + (secretZ / (forestShelf.Size.Z / 2)) ^ 2
assert(secretShelfRatio < .7, "Secret star must sit well inside the forest shelf")
assert(not island:FindFirstChild("Flags"))
assert(#island.Words:GetChildren() == 3)
assert(eggs:IsA("ProximityPrompt") and eggs.ClickablePrompt and eggs.MaxActivationDistance > 8)
assert(gate:IsA("ProximityPrompt") and gate.ClickablePrompt and gate.Parent ~= eggs.Parent)
assert(place.StarterPlayer.StarterPlayerScripts.SimulatorView:IsA("LocalScript"))

local sim = Simulator.restore(nil)
assert(Simulator.speed(sim) == Config.baseSpeed and Simulator.coins(sim) == 0 and sim.eggs == 0)
assert(Simulator.hatch(sim) == nil)
assert(not Simulator.train(sim,2,1))
assert(not Simulator.train(sim,123,1))
local flag = Simulator.train(sim,1,1)
assert(flag == 2 and Simulator.speed(sim) == Config.baseSpeed + 1)
assert(not Simulator.train(sim,1,flag))
assert(Simulator.train(sim,2,flag) == 1 and Simulator.speed(sim) == Config.baseSpeed + 2)
assert(not Simulator.collect(sim,"999") and not Simulator.collect(sim,1) and not Simulator.collect(sim,"01"))
assert(Simulator.discover(sim,"unknown") == nil)
for _, level in levels do
    local id = level.id
    assert(Config.words[id] and island.Words:FindFirstChild(id) and lines[id].approval)
    assert(Simulator.discover(sim,id) == id)
    assert(Simulator.discover(sim,id) == nil)
end
assert(Simulator.coins(sim) == 3 * Config.wordReward)

local reward = 3 * Config.wordReward
for i = 1,#Config.coins do
    local id = tostring(i)
    assert(island.Coins:FindFirstChild(id) and Simulator.collect(sim,id))
    assert(not Simulator.collect(sim,id))
    reward += Config.coinReward
end
assert(Simulator.coins(sim) == reward)

-- New one-time stars join the same derived balance and persist by reward ID.
assert(Config.starRewards[Config.rewardIds.secretStar].value == 20)
assert(Config.starRewards[Config.rewardIds.guardianVictory].value == 10)
local secret = Simulator.restore(nil)
assert(Simulator.reward(secret, Config.rewardIds.secretStar))
assert(not Simulator.reward(secret, Config.rewardIds.secretStar))
assert(not Simulator.reward(secret, "forged_reward"))
assert(Simulator.coins(secret) == Config.starRewards[Config.rewardIds.secretStar].value)
local persistedSecret = Simulator.restore(Simulator.merge({}, secret))
assert(not Simulator.reward(persistedSecret, Config.rewardIds.secretStar))
assert(Simulator.coins(persistedSecret) == 20)
local guardianReward = Simulator.restore(nil)
assert(Simulator.reward(guardianReward, Config.rewardIds.guardianVictory))
assert(not Simulator.reward(guardianReward, Config.rewardIds.guardianVictory))
assert(Simulator.coins(Simulator.merge(secret, guardianReward)) == 30)
assert(Simulator.coins(Simulator.merge(Simulator.merge(secret, guardianReward), guardianReward)) == 30)
assert(Simulator.coins(Simulator.restore({collected={["1"]=true}})) == Config.coinReward)
assert(Simulator.coins(Simulator.restore({rewards={["forged_reward"]=true}})) == 0)
print("Passed one-time star rewards, duplicate rejection, save merge and legacy balance")

-- Educational treasure rewards are whitelisted, one-time and retained across restore.
for _, chest in Config.chests do
    local chestState = Simulator.restore(nil)
    assert(Simulator.answer(chestState, chest.letter, chest.letter, 1000))
    assert(Simulator.reward(chestState, chest.rewardId))
    assert(not Simulator.reward(chestState, chest.rewardId))
    local restoredChest = Simulator.restore(Simulator.merge({}, chestState))
    assert(not Simulator.reward(restoredChest, chest.rewardId))
end

-- Castle entry requires all three learning and ability/region milestones.
local finale = Simulator.restore(nil)
assert(not Simulator.canEnterCastle(finale) and not Simulator.canCompleteWorldOne(finale))
for _, letter in Config.heroes do assert(Simulator.answer(finale, letter, letter, 1000)) end
for _, rewardId in {Config.rewardIds.guardianVictory, Config.rewardIds.skyTreasure, Config.rewardIds.desertTreasure} do
    assert(Simulator.reward(finale, rewardId))
end
finale.worldProgress.balloonUsed, finale.worldProgress.camelRode = true, true
assert(Simulator.canEnterCastle(finale) and Simulator.canCompleteWorldOne(finale))
assert(Simulator.reward(finale, Config.rewardIds.worldOne))
assert(not Simulator.reward(finale, Config.rewardIds.worldOne))
local restoredFinale = Simulator.restore(Simulator.merge({}, finale))
assert(Simulator.canEnterCastle(restoredFinale) and restoredFinale.rewards[Config.rewardIds.worldOne])
print("Passed educational chest rewards and three-hero castle requirements")
assert(Simulator.answer(sim, "lion", "lion"))
assert(Simulator.answer(sim, "camel", "camel"))
reward += 2 * Config.learningReward
local initialSpeed = Simulator.speed(sim)
local boosts, spent = 0, 0
for _, egg in Config.eggs do
    assert(lines[egg.pet] and lines[egg.pet].approval)
    assert(Simulator.hatch(sim) == egg.pet)
    boosts += egg.boost
    spent += egg.cost
    assert(Simulator.speed(sim) == initialSpeed + boosts)
    assert(Simulator.coins(sim) == reward - spent)
end
local extra, result = Simulator.hatch(sim)
assert(extra == nil and result == "complete" and Simulator.coins(sim) == reward - spent)

local sampled = Simulator.restore(sim)
assert(sampled ~= sim and sampled.collected ~= sim.collected and sampled.words ~= sim.words)
assert(Simulator.coins(sampled) == Simulator.coins(sim) and Simulator.speed(sampled) == Simulator.speed(sim))
local bad = Simulator.restore({training=math.huge, eggs=99, collected={['-1']=true}, words={lion="yes"}})
assert(Simulator.speed(bad) == Config.baseSpeed + Config.maxTraining and bad.eggs == 0)
assert(Simulator.coins(bad) == 0 and Simulator.train(bad,1,1) == nil)
local left = Simulator.restore({collected={["1"]=true,["2"]=true}, training=5})
local right = Simulator.restore({collected={["2"]=true,["3"]=true}, words={camel=true}, training=2})
local joined = Simulator.merge(left,right)
assert(Simulator.coins(joined) == 3 * Config.coinReward + Config.wordReward)
assert(Simulator.speed(joined) == Config.baseSpeed + 5)
assert(Simulator.coins(Simulator.merge(joined,right)) == Simulator.coins(joined))
assert(Simulator.coins(Simulator.merge(Simulator.merge({},sampled),sampled)) == reward - spent)
assert(Simulator.coins(Simulator.restore({})) == 0)
local distinct = Simulator.restore({collected={["2"]=true}})
assert(Simulator.coins(distinct) == Config.coinReward and distinct.eggs == 0)
print("Built the island in Lune with",#island:GetDescendants(),"instances")
print("Passed simulator initialization, legacy speed, coin and word rewards, eggs, rejection, and save/restore")

local learning = Simulator.restore({words={lion=true}})
assert(Simulator.answer(learning, "lion", "unknown") == nil)
assert(Simulator.answer(learning, "invalid", "camel") == nil)
assert(Simulator.answer(learning, "lion", "camel") == false)
assert(learning.learning.lion.attempts == 1 and not learning.learning.lion.firstCorrect)
local correct, paid = Simulator.answer(learning, "lion", "lion", 100)
assert(correct and paid)
assert(learning.learning.lion.attempts == 2 and learning.learning.lion.completed)
correct, paid = Simulator.answer(learning, "lion", "lion", 101)
assert(correct and not paid)
assert(Simulator.coins(learning) == Config.wordReward + Config.learningReward)
correct, paid = Simulator.answer(learning, "lion", "lion", 100 + Config.repeatLearningCooldown)
assert(correct and paid)
assert(Simulator.coins(learning) == Config.wordReward + 2 * Config.learningReward)
local restoredLearning = Simulator.restore(Simulator.merge({}, learning))
assert(restoredLearning.learning.lion.completed and not restoredLearning.learning.lion.firstCorrect)
assert(restoredLearning.learning.lion.attempts == 4 and Simulator.coins(restoredLearning) == Simulator.coins(learning))
correct, paid = Simulator.answer(restoredLearning, "lion", "lion", 101 + Config.repeatLearningCooldown)
assert(correct and not paid) -- The repeat cooldown survives save and restore.
local first = Simulator.restore({words={camel=true}})
assert(Simulator.answer(first, "camel", "camel") and first.learning.camel.firstCorrect)
local fresh = Simulator.restore(nil)
assert(Simulator.answer(fresh, "lion", "camel") == false)
assert(Simulator.coins(fresh) == 0 and not fresh.words.lion)
assert(Simulator.answer(fresh, "lion", "lion") == true)
assert(Simulator.discover(fresh, "lion") == "lion")
assert(Simulator.coins(fresh) == Config.learningReward + Config.wordReward)
correct, paid = Simulator.answer(fresh, "lion", "lion", 500)
assert(correct and not paid and Simulator.discover(fresh, "lion") == nil)
assert(Simulator.coins(fresh) == Config.learningReward + Config.wordReward)
print("Passed recognition validation, retries, rewards and persistence")

-- A cleared or replaced challenge invalidates every old button submission.
local challenge = {}
local firstToken = Recognition.issue(challenge, "lion")
assert(Recognition.matches(challenge, "lion", firstToken))
assert(not Recognition.matches(challenge, "balloon", firstToken))
local closedToken = Recognition.clear(challenge)
assert(challenge.challenge == nil and not Recognition.matches(challenge, "lion", firstToken))
assert(not Recognition.matches(challenge, nil, closedToken))
local nextToken = Recognition.issue(challenge, "lion")
assert(nextToken > closedToken and not Recognition.matches(challenge, "lion", firstToken))
assert(Recognition.matches(challenge, "lion", nextToken))
print("Passed recognition challenge replacement and stale-answer rejection")

-- The preview and follower use the same scale ratio at every evolution tier.
for _, level in ipairs({1, 2, 3, 4, 5}) do
    local previewScale = Art.heroScale(level)
    local followerScale = Art.heroScale(level, .52)
    assert(math.abs(followerScale / .52 - previewScale) < .00001)
end
assert(Art.heroScale(2) > Art.heroScale(1) and Art.heroScale(3) > Art.heroScale(2))
print("Passed shared preview/follower evolution scale")
for _, hero in ipairs({"lion", "balloon", "camel"}) do
    local container = roblox.Instance.new("Folder")
    local model = Art.item(container, hero, 1)
    Art.evolveHero(model, hero, 2)
    local details = 0
    for _, part in model:GetDescendants() do
        if string.find(part.Name, "Evolution", 1, true) then details += 1 end
    end
    assert(details >= 2, "Level two needs visible shared evolution details for " .. hero)
    container:Destroy()
end
print("Passed shared level-two art for lion, balloon, and camel")

local incomplete = Simulator.restore({words={lion=true}, learning={lion={attempts=10, completed=false, firstCorrect=false}}})
local combined = Simulator.merge(learning, incomplete)
assert(combined.learning.lion.completed and combined.learning.lion.attempts == 10)
assert(Simulator.coins(combined) == Config.wordReward + 2 * Config.learningReward)

local petSave = Simulator.restore({lastPet="lion"})
assert(Simulator.merge({}, petSave).lastPet == "lion")
assert(Simulator.restore({lastPet="balloon"}).lastPet == "balloon")

-- Guardian: bought pets do not substitute for letter learning; no instant win.
local hero = Simulator.restore(nil)
local battle = {}
assert(Simulator.guardianStep(hero, battle, true, 0) == "locked")
hero.eggs = 1
assert(Simulator.guardianStep(hero, battle, true, 1) == "locked")
assert(Simulator.answer(hero, "lion", "lion"))
assert(Simulator.guardianStep(hero, battle, true, 2) == "start")
assert(Simulator.guardianStep(hero, battle, true, 2.1) == nil)
Simulator.guardianStep(hero, battle, false, 3)
assert(Simulator.guardianStep(hero, battle, true, 4) == "start")
for i = 1, Config.guardian.hits do
    local event, hits = Simulator.guardianStep(hero, battle, true, 4 + i * (Config.guardian.interval + .01))
    assert(hits == i and event == (if i == Config.guardian.hits then "won" else "hit"))
end
assert(battle.won and Simulator.guardianStep(hero, battle, true, 100) == nil)
print("Passed guardian learning gate, timing, retreat and victory")

-- Optional combat uses shared health, with NPC damage capped below victory.
local teamBattle = {hits = 0, fighters = {}, npc = {hits = 0}}
local forest = Config.cloud
local untrained = Simulator.restore({eggs = 1, lastPet = "lion"})
for now = 0, 20, 2 do
    local attacks = Simulator.cooperativeStep(teamBattle, {visitor = untrained}, true, now)
    assert(attacks == nil and not teamBattle.won)
end
assert(teamBattle.hits == forest.npcHits and next(teamBattle.fighters) == nil)

hero.lastPet = "lion"
local partner = Simulator.restore(hero)
local team = {player = hero, partner = partner}
assert(Simulator.cooperativeStep(teamBattle, team, true, 21) == nil)
assert(#Simulator.cooperativeStep(teamBattle, team, true, 23) == 2)
assert(teamBattle.hits == forest.hits - 1 and teamBattle.fighters.partner.contributed)
local attacks = Simulator.cooperativeStep(teamBattle, {player = hero}, true, 25)
assert(teamBattle.won and #attacks == 1 and attacks[1] == "player")
assert(teamBattle.fighters.player.contributed and not teamBattle.fighters.partner)
assert(Simulator.cooperativeStep(teamBattle, team, true, 30) == nil)
local beforeTeam = Simulator.coins(hero)
assert(Simulator.reward(hero, forest.rewardId))
assert(not Simulator.reward(hero, forest.rewardId))
local restoredTeam = Simulator.restore(Simulator.merge(partner, hero))
assert(Simulator.coins(restoredTeam) == beforeTeam + Config.starRewards[forest.rewardId].value)
assert(not Simulator.reward(restoredTeam, forest.rewardId) and not restoredTeam.rewards[Config.rewardIds.guardianVictory])
print("Passed NPC damage cap, shared lion strikes, retreat and one-time team stars across saves")

local finalStrike = {hits = forest.hits - 1, fighters = {player = {nextHit = 1}, partner = {nextHit = 1}}, npc = {hits = 0}}
local winners = Simulator.cooperativeStep(finalStrike, team, false, 1)
assert(finalStrike.won and finalStrike.hits == forest.hits and #winners == 2)
assert(finalStrike.fighters.player.contributed and finalStrike.fighters.partner.contributed)

local showerA, showerB = Simulator.restore(nil), Simulator.restore(nil)
local showerCount = 0
for id in Config.shower.stars do
    assert(Simulator.reward(showerA, id) and not Simulator.reward(showerA, id))
    assert(not showerB.rewards[id])
    assert(Simulator.reward(showerB, id))
    showerCount += 1
end
local afterShower = Simulator.restore(Simulator.merge(showerA, showerB))
assert(Simulator.coins(afterShower) == Config.shower.value * showerCount)
assert(not Simulator.hasLion(afterShower) and not Simulator.canEnterCastle(afterShower))
print("Passed simultaneous finishing strikes and independent, save-safe shower rewards")

-- Lion upgrades: locked until Aleph, server-side costs, speed, save and merges.
local upgrades = Simulator.restore(nil)
assert(Simulator.upgradeLion(upgrades) == nil)
assert(Simulator.answer(upgrades, "lion", "lion"))
assert(Simulator.upgradeLion(upgrades) == nil) -- Insufficient stars.
for i = 1, #Config.coins do assert(Simulator.collect(upgrades, tostring(i))) end
local originalBalance = Simulator.coins(upgrades)
local level = Simulator.upgradeLion(upgrades)
assert(level == 2 and upgrades.lionLevel == 2)
assert(Simulator.coins(upgrades) == originalBalance - Config.lionUpgrades[2].cost)
assert(Simulator.guardianInterval(upgrades) < Simulator.guardianInterval(hero))
local restoredUpgrades = Simulator.restore(upgrades)
assert(restoredUpgrades.lionLevel == 2 and Simulator.coins(restoredUpgrades) == Simulator.coins(upgrades))
assert(Simulator.merge(upgrades, upgrades).lionLevel == 2)
assert(Simulator.restore({lionLevel = 5}).lionLevel == 1)
local poor = Simulator.restore(nil)
assert(Simulator.upgradeLion(poor) == nil)
assert(Simulator.answer(poor, "lion", "lion"))
assert(Simulator.upgradeLion(poor) == nil and poor.lionLevel == 1)
local beforePurchase = Simulator.coins(upgrades)
assert(Simulator.reward(upgrades, Config.rewardIds.secretStar))
beforePurchase = Simulator.coins(upgrades)
assert(Simulator.upgradeLion(upgrades) == 3)
assert(Simulator.coins(upgrades) == beforePurchase - Config.lionUpgrades[3].cost)
assert(Simulator.upgradeLion(upgrades) == nil) -- Cannot buy the same level twice.
local savedCollected = {}
for i = 1, #Config.coins do savedCollected[tostring(i)] = true end
local savedWithProgress = Simulator.restore({collected=savedCollected, words={lion=true}, learning={lion={completed=true}}, lionLevel=2})
local spentSaved = Simulator.restore(savedWithProgress)
assert(spentSaved.collected['1'] and spentSaved.words.lion and spentSaved.learning.lion.completed)
assert(spentSaved.lionLevel == 2 and Simulator.coins(spentSaved) == Simulator.coins(savedWithProgress))
local maxed = Simulator.restore(nil)
assert(Simulator.answer(maxed, "lion", "lion", 1000 - Config.repeatLearningCooldown))
for i = 1, #Config.coins do assert(Simulator.collect(maxed, tostring(i))) end
assert(Simulator.reward(maxed, Config.rewardIds.secretStar))
assert(Simulator.reward(maxed, Config.rewardIds.guardianVictory))
for repeatIndex = 1, 20 do
    assert(Simulator.answer(maxed, "lion", "lion", 1000 + (repeatIndex - 1) * Config.repeatLearningCooldown))
end
local maxCost = 0
for i = 2, #Config.lionUpgrades do maxCost += Config.lionUpgrades[i].cost end
assert(Simulator.coins(maxed) >= maxCost)
for level = 2, #Config.lionUpgrades do assert(Simulator.upgradeLion(maxed) == level) end
assert(Simulator.upgradeLion(maxed) == nil)
assert(Simulator.guardianInterval(maxed) < Simulator.guardianInterval(Simulator.restore(nil)))
print("Passed lion upgrade costs, unlock, battle speed and persistence")

-- Hero ownership and purchases remain gated by recognition of that hero's letter.
local heroes = Simulator.restore(nil)
assert(Simulator.nextHero(heroes, nil) == nil)
for i = 1, 6 do assert(Simulator.collect(heroes, tostring(i))) end
assert(not Simulator.hasHero(heroes, "lion"))
local lockedLion = Simulator.hatch(heroes)
assert(lockedLion == nil and heroes.eggs == 0)
assert(Simulator.answer(heroes, "lion", "lion"))
assert(Simulator.hasHero(heroes, "lion"))
assert(Simulator.nextHero(heroes, nil) == "lion")
assert(Simulator.hatch(heroes) == "lion")
assert(not Simulator.hasHero(heroes, "balloon") and not Simulator.hasHero(heroes, "camel"))
assert(Simulator.answer(heroes, "balloon", "balloon"))
assert(Simulator.hasHero(heroes, "balloon"))
assert(Simulator.nextHero(heroes, "lion") == "balloon")
heroes.lastPet = "balloon"
assert(Simulator.restore(heroes).lastPet == "balloon")
assert(not Simulator.hasHero(Simulator.restore(heroes), "camel"))
assert(Simulator.answer(heroes, "camel", "camel"))
assert(Simulator.nextHero(heroes, "balloon") == "camel")
print("Passed recognition-gated hero ownership and saved balloon selection")

-- Every selectable hero uses the shared authoritative purchase and save path.
local heroUpgrades = Simulator.restore(nil)
assert(Simulator.upgradeHero(heroUpgrades, "balloon") == nil)
assert(Simulator.answer(heroUpgrades, "balloon", "balloon"))
assert(Simulator.discover(heroUpgrades, "balloon"))
assert(Simulator.upgradeHero(heroUpgrades, "balloon") == nil) -- The earned letter alone is not enough stars.
for i = 1, 5 do assert(Simulator.collect(heroUpgrades, tostring(i))) end
local balloonBalance = Simulator.coins(heroUpgrades)
local balloonLevel, balloonReason = Simulator.upgradeHero(heroUpgrades, "balloon")
assert(balloonLevel == 2)
assert(Simulator.coins(heroUpgrades) == balloonBalance - Config.heroUpgrades.balloon[2].cost)
assert(Simulator.upgradeHero(heroUpgrades, "balloon") == nil) -- Cannot purchase level 2 twice.
local balloonRestore = Simulator.restore(heroUpgrades)
assert(balloonRestore.balloonLevel == 2 and Simulator.coins(balloonRestore) == Simulator.coins(heroUpgrades))

local allHeroLevels = Simulator.restore(nil)
assert(Simulator.answer(allHeroLevels, "balloon", "balloon"))
assert(Simulator.answer(allHeroLevels, "camel", "camel"))
assert(Simulator.discover(allHeroLevels, "balloon"))
assert(Simulator.discover(allHeroLevels, "camel"))
for i = 1, #Config.coins do assert(Simulator.collect(allHeroLevels, tostring(i))) end
for _, rewardId in pairs(Config.rewardIds) do assert(Simulator.reward(allHeroLevels, rewardId)) end
for hero, upgradesForHero in Config.heroUpgrades do
    for level = 2, #upgradesForHero do
        local before = Simulator.coins(allHeroLevels)
        assert(Simulator.upgradeHero(allHeroLevels, hero) == level)
        assert(Simulator.coins(allHeroLevels) == before - upgradesForHero[level].cost)
    end
    assert(Simulator.upgradeHero(allHeroLevels, hero) == nil)
end
local restoredHeroLevels = Simulator.restore(allHeroLevels)
for hero, upgradesForHero in Config.heroUpgrades do
    assert(restoredHeroLevels[hero .. "Level"] == #upgradesForHero)
end
assert(Simulator.merge({}, allHeroLevels).camelLevel == #Config.heroUpgrades.camel)
assert(Simulator.upgradeHero(allHeroLevels, "unknown") == nil)
print("Passed balloon and camel upgrade affordability, deductions, maximums, and persistence")
assert(Simulator.balloonLift(1) == 62 and Simulator.balloonLift(3) == 86)
assert(Simulator.camelSpeedBonus(1) == 8 and Simulator.camelSpeedBonus(3) == 12)
assert(Simulator.camelSeatHeight(1) == 1.6 and Simulator.camelSeatHeight(2) == 1.96 and Simulator.camelSeatHeight(3) == 2.14)
assert(Simulator.balloonLift(restoredHeroLevels.balloonLevel) > Simulator.balloonLift(1))
assert(Simulator.camelSpeedBonus(restoredHeroLevels.camelLevel) > Simulator.camelSpeedBonus(1))
print("Passed balloon lift and camel ride improvements by level")
