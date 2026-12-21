Config.Hunting = {
    enabled = true,
    harvestDistance = 3.0,
    respawnSeconds = 60,       -- delay before a harvested animal is replaced
    carcassSeconds = 300,      -- unharvested carcasses are removed after this
    activationDistance = 120.0, -- animals only exist while a player is this close
    harvestWeapons = { 'WEAPON_KNIFE', 'WEAPON_MACHETE' }, -- must be in hand to harvest

    zones = {
        cow_farm = {
            label = 'Cow Farm',
            coords = vec3(2268.09, 4925.58, 40.94),
            radius = 20.0,
            maxSpawns = 6,
            model = 'a_c_cow',
            killWeapons = { 'WEAPON_KNIFE', 'WEAPON_MACHETE', 'WEAPON_BAT' }, -- nil = any
            harvestTime = 8000,
            loot = { { item = 'raw_meat', chance = 100, min = 1, max = 3 } },
            blip = { sprite = 141, color = 5, scale = 0.8 }
        },
        chicken_farm = {
            label = 'Chicken Farm',
            coords = vec3(2307.0, 4885.0, 41.8),
            radius = 10.0,
            maxSpawns = 8,
            model = 'a_c_hen',
            killWeapons = { 'WEAPON_KNIFE', 'WEAPON_MACHETE', 'WEAPON_BAT' },
            harvestTime = 4000,
            loot = { { item = 'raw_chicken', chance = 100, min = 1, max = 2 } },
            blip = { sprite = 141, color = 46, scale = 0.8 }
        },
        deer_woods = {
            label = 'Deer Hunting Grounds',
            coords = vec3(-600.0, 5450.0, 55.0),
            radius = 30.0,
            maxSpawns = 5,
            model = 'a_c_deer',
            killWeapons = { 'WEAPON_MUSKET', 'WEAPON_SNIPERRIFLE', 'WEAPON_KNIFE' },
            harvestTime = 7000,
            loot = { { item = 'raw_meat', chance = 100, min = 2, max = 4 } },
            blip = { sprite = 141, color = 2, scale = 0.8 }
        }
    }
}
