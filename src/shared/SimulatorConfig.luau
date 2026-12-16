-- Positions are X/Z offsets from the center of the running island.
return {
    coins = {
        {0, 7}, {0, -1}, {-5, -10}, {-13, -19}, {-25, -29}, {-38, -38},
        {-49, -53}, {-39, -63}, {-25, -68}, {-9, -71}, {8, -69}, {24, -64},
        {41, -63}, {54, -54}, {59, -42}, {54, -30}, {46, -19}, {40, -7},
        {24, -32}, {17, -20}, {16, -10},
    },
    words = {lion = {-52, -44}, balloon = {23, -43}, camel = {60, -64}},
    flags = {{-55, 8}, {-55, -25}},
    eggs = {
        {pet = "lion", cost = 10, boost = 3},
        {pet = "camel", cost = 22, boost = 4},
    },
    guardian = {offset = 16, radius = 13, interval = 1.6, hits = 4},
    secretStar = {position = {-70, -72}, radius = 8},
    rewardIds = {secretStar = "secret_giant_star", guardianVictory = "guardian_first_victory"},
    starRewards = {
        secret_giant_star = {value = 20},
        guardian_first_victory = {value = 10},
    },
    -- First lion is earned by learning Aleph. Upgrade purchases start at level two.
    lionUpgrades = {{cost = 0}, {cost = 20}, {cost = 35}, {cost = 50}, {cost = 70}},
    coinReward = 2,
    wordReward = 3,
    learningReward = 5,
    baseSpeed = 16,
    maxTraining = 12,
}
