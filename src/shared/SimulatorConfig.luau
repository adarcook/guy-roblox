-- Positions are X/Y/Z offsets from the center of the running island.
local config = {
    heroes = {"lion", "balloon", "camel"},
    coins = {
        {0, 7}, {0, -1}, {-5, -10}, {-13, -19}, {-25, -29}, {-38, -38},
        {-49, -53}, {-39, -63}, {-25, -68}, {-9, -71}, {8, -69}, {24, -64},
        {41, -63}, {54, -54}, {59, -42}, {54, -30}, {46, -19}, {40, -7},
        {24, -32}, {17, -20}, {16, -10},
    },
    words = {
        lion = {-145, 3.36, -9},
        balloon = {14, 9.48, -45},
        camel = {143, 2.76, -28},
    },
    flags = {{-55, 8}, {-55, -25}},
    eggs = {
        {pet = "lion", cost = 10, boost = 3},
        {pet = "camel", cost = 22, boost = 4},
    },
    guardian = {offset = 16, radius = 13, interval = 1.6, hits = 4},
    cloud = {position = {-111, 6, -50}, radius = 13, watchRadius = 34, hits = 5, npcHits = 2,
        arrival = 1, duration = 35, victory = 3, reset = 14, rewardId = "forest_team_victory"},
    shower = {
        firstDelay = 45, interval = 95, duration = 22, radius = 4, value = 2,
        center = {0, 2.7, 23},
        stars = {
            shower_west = {-11, 2.7, 26},
            shower_north = {-5, 2.7, 11},
            shower_east = {10, 2.7, 15},
            shower_south = {12, 2.7, 30},
        },
    },
    secretStar = {position = {-178, -3}, radius = 8},
    rewardIds = {secretStar = "secret_giant_star", guardianVictory = "guardian_first_victory", skyTreasure = "sky_island_treasure", forestChest = "forest_chest_reward", desertChest = "desert_chest_reward", desertTreasure = "desert_oasis_treasure", worldOne = "world_one_completion"},
    starRewards = {
        secret_giant_star = {value = 20},
        guardian_first_victory = {value = 10},
        forest_team_victory = {value = 8},
        sky_island_treasure = {value = 12},
        forest_chest_reward = {value = 10},
        desert_chest_reward = {value = 10},
        desert_oasis_treasure = {value = 15},
        world_one_completion = {value = 25},
    },
    skyTreasure = {position = {31, 24, -56}, radius = 7},
    chests = {
        {id = "forest_chest", letter = "lion", position = {-166, 4.27, -82}, rewardId = "forest_chest_reward"},
        {id = "desert_chest", letter = "balloon", position = {172, 3.67, -38}, rewardId = "desert_chest_reward"},
    },
    desertTreasure = {position = {155, 5, -99}, radius = 8},
    worldProgress = {balloonUsed = true, camelRode = true},
    -- First lion is earned by learning Aleph. Upgrade purchases start at level two.
    lionUpgrades = {{cost = 0}, {cost = 20}, {cost = 35}, {cost = 50}, {cost = 70}},
    heroUpgrades = {
        balloon = {{cost = 0}, {cost = 15}, {cost = 30}},
        camel = {{cost = 0}, {cost = 18}, {cost = 35}},
    },
    coinReward = 2,
    wordReward = 3,
    learningReward = 5,
    repeatLearningCooldown = 180,
    baseSpeed = 16,
    maxTraining = 12,
}

for id in config.shower.stars do
    config.starRewards[id] = {value = config.shower.value}
end

return config
