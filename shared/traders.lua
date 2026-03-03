-- Traders use ONLY items from qb-core/shared/items.lua (this server's item list)
Traders = {
    ['prapor'] = {
        name = 'Prapor',
        description = 'Supplies military equipment and weapons',
        location = vector4(-416.6392, 1096.6281, 326.6808, 90.0),
        blip = {sprite = 110, color = 1, scale = 0.8},
        model = 'mp_m_weed_01',
        spawnPed = true, -- optional: false to not spawn this trader's ped (when Config.SpawnTraderPeds = true)
        currency = 'cash',
        services = {'insurance', 'repair'},
        categories = {'weapons', 'ammo', 'gear'},

        loyaltyLevels = {
            [1] = {levelRequired = 1, repRequired = 0.00, spentRequired = 0},
            [2] = {levelRequired = 5, repRequired = 0.25, spentRequired = 45000},
            [3] = {levelRequired = 15, repRequired = 0.50, spentRequired = 200000},
            [4] = {levelRequired = 25, repRequired = 0.75, spentRequired = 600000}
        },

        defaultItems = {
            -- LL1 – all from qb-core items.lua
            { item = 'weapon_pistol', buyPrice = 8500, sellPrice = 2800, loyaltyLevel = 1, stock = {max = 15, current = 15, restock = 3600} },
            { item = 'weapon_combatpistol', buyPrice = 14500, sellPrice = 4800, loyaltyLevel = 1, stock = {max = 12, current = 12, restock = 3600} },
            { item = 'pistol_ammo', buyPrice = 180, sellPrice = 55, loyaltyLevel = 1, stock = {max = 200, current = 200, restock = 1800} },
            { item = 'weapon_flashlight', buyPrice = 2200, sellPrice = 700, loyaltyLevel = 1, stock = {max = 25, current = 25, restock = 3600} },
            { item = 'lockpick', buyPrice = 3500, sellPrice = 900, loyaltyLevel = 1, stock = {max = 30, current = 30, restock = 3600} },
            { item = 'radio', buyPrice = 4200, sellPrice = 1300, loyaltyLevel = 1, stock = {max = 20, current = 20, restock = 3600} },
            { item = 'weapon_knife', buyPrice = 1200, sellPrice = 400, loyaltyLevel = 1, stock = {max = 40, current = 40, restock = 3600} },
            { item = 'pouch', buyPrice = 3800, sellPrice = 1100, loyaltyLevel = 1, stock = {max = 25, current = 25, restock = 3600} },
            -- LL2
            { item = 'weapon_microsmg', buyPrice = 42000, sellPrice = 14000, loyaltyLevel = 2, stock = {max = 8, current = 8, restock = 5400} },
            { item = 'smg_ammo', buyPrice = 120, sellPrice = 38, loyaltyLevel = 2, stock = {max = 180, current = 180, restock = 1800} },
            { item = 'advancedlockpick', buyPrice = 8500, sellPrice = 2800, loyaltyLevel = 2, stock = {max = 15, current = 15, restock = 5400} },
            { item = 'weapon_grenade', buyPrice = 12000, sellPrice = 4000, loyaltyLevel = 2, stock = {max = 12, current = 12, restock = 7200} },
            { item = 'repairkit', buyPrice = 2500, sellPrice = 800, loyaltyLevel = 2, stock = {max = 20, current = 20, restock = 3600} },
            -- LL3
            { item = 'weapon_crowbar', buyPrice = 3500, sellPrice = 1100, loyaltyLevel = 3, stock = {max = 15, current = 15, restock = 5400} },
            { item = 'weapon_hatchet', buyPrice = 4200, sellPrice = 1400, loyaltyLevel = 3, stock = {max = 12, current = 12, restock = 5400} },
            { item = 'advancedrepairkit', buyPrice = 5500, sellPrice = 1800, loyaltyLevel = 3, stock = {max = 10, current = 10, restock = 5400} },
            -- LL4
            { item = 'weapon_stickybomb', buyPrice = 22000, sellPrice = 7300, loyaltyLevel = 4, stock = {max = 6, current = 6, restock = 10800} },
        },

        barterItems = {}
    },

    ['therapist'] = {
        name = 'Therapist',
        description = 'Medical supplies and treatment',
        location = vector4(-416.2551, 1098.6371, 326.6808, 90.0),
        blip = {sprite = 153, color = 2, scale = 0.8},
        model = 's_f_y_scrubs_01',
        spawnPed = true, -- optional: false to not spawn this trader's ped
        currency = 'cash',
        services = {'insurance', 'heal'},
        categories = {'meds', 'food', 'survival'},

        loyaltyLevels = {
            [1] = {levelRequired = 1, repRequired = 0.00, spentRequired = 0},
            [2] = {levelRequired = 5, repRequired = 0.25, spentRequired = 35000},
            [3] = {levelRequired = 15, repRequired = 0.50, spentRequired = 150000},
            [4] = {levelRequired = 25, repRequired = 0.75, spentRequired = 450000}
        },

        defaultItems = {
            -- LL1 – drink/food from qb-core: water_bottle, filled_canteen, sandwich, etc.
            { item = 'bandage', buyPrice = 185, sellPrice = 45, loyaltyLevel = 1, stock = {max = 80, current = 80, restock = 1200} },
            { item = 'painkillers', buyPrice = 320, sellPrice = 95, loyaltyLevel = 1, stock = {max = 60, current = 60, restock = 1800} },
            { item = 'water_bottle', buyPrice = 95, sellPrice = 25, loyaltyLevel = 1, stock = {max = 100, current = 100, restock = 900} },
            { item = 'filled_canteen', buyPrice = 180, sellPrice = 50, loyaltyLevel = 1, stock = {max = 80, current = 80, restock = 900} },
            { item = 'sandwich', buyPrice = 280, sellPrice = 75, loyaltyLevel = 1, stock = {max = 80, current = 80, restock = 1200} },
            { item = 'firstaid', buyPrice = 1850, sellPrice = 520, loyaltyLevel = 1, stock = {max = 40, current = 40, restock = 2400} },
            { item = 'canteen', buyPrice = 120, sellPrice = 30, loyaltyLevel = 1, stock = {max = 50, current = 50, restock = 1800} },
            { item = 'dirty_water', buyPrice = 60, sellPrice = 15, loyaltyLevel = 1, stock = {max = 60, current = 60, restock = 900} },
            -- LL2
            { item = 'ifaks', buyPrice = 5200, sellPrice = 1450, loyaltyLevel = 2, stock = {max = 18, current = 18, restock = 5400} },
            { item = 'small_survivalbox', buyPrice = 1200, sellPrice = 350, loyaltyLevel = 2, stock = {max = 25, current = 25, restock = 3600} },
            { item = 'medium_survivalbox', buyPrice = 2500, sellPrice = 700, loyaltyLevel = 2, stock = {max = 15, current = 15, restock = 5400} },
            -- LL3
            { item = 'big_survivalbox', buyPrice = 4500, sellPrice = 1200, loyaltyLevel = 3, stock = {max = 10, current = 10, restock = 7200} },
            { item = 'water_catcher', buyPrice = 3500, sellPrice = 900, loyaltyLevel = 3, stock = {max = 8, current = 8, restock = 10800} },
            { item = 'fuel_filter', buyPrice = 800, sellPrice = 220, loyaltyLevel = 3, stock = {max = 30, current = 30, restock = 3600} },
            -- LL4
            { item = 'woodbase', buyPrice = 2500, sellPrice = 700, loyaltyLevel = 4, stock = {max = 10, current = 10, restock = 7200} },
            { item = 'stonebase', buyPrice = 4500, sellPrice = 1200, loyaltyLevel = 4, stock = {max = 6, current = 6, restock = 10800} },
            { item = 'metalbase', buyPrice = 7500, sellPrice = 2000, loyaltyLevel = 4, stock = {max = 4, current = 4, restock = 10800} },
        },

        barterItems = {}
    },

    -- Fence: buy expensive, sell cheap. Hard tasks but rewarding.
    ['fence'] = {
        name = 'Fence',
        description = 'A network of outlets. Buys anything – but pays little. Sells everything – at a premium. Hard jobs, good pay.',
        location = vector4(-415.5703, 1100.3529, 326.6809, 90.0),
        blip = {sprite = 478, color = 5, scale = 0.8},
        model = 'u_m_m_streetart_01',
        spawnPed = true,
        currency = 'cash',
        services = {},
        categories = {'general', 'weapons', 'meds', 'misc'},

        loyaltyLevels = {
            [1] = {levelRequired = 1, repRequired = 0.00, spentRequired = 0}
        },

        -- Buy from Fence = expensive. Sell to Fence = cheap (last option dump).
        defaultItems = {
            { item = 'weapon_pistol', buyPrice = 14000, sellPrice = 650, loyaltyLevel = 1, stock = {max = 20, current = 20, restock = 7200} },
            { item = 'weapon_combatpistol', buyPrice = 22000, sellPrice = 950, loyaltyLevel = 1, stock = {max = 15, current = 15, restock = 7200} },
            { item = 'pistol_ammo', buyPrice = 280, sellPrice = 18, loyaltyLevel = 1, stock = {max = 250, current = 250, restock = 3600} },
            { item = 'weapon_flashlight', buyPrice = 3800, sellPrice = 220, loyaltyLevel = 1, stock = {max = 30, current = 30, restock = 7200} },
            { item = 'lockpick', buyPrice = 5800, sellPrice = 280, loyaltyLevel = 1, stock = {max = 40, current = 40, restock = 7200} },
            { item = 'radio', buyPrice = 6800, sellPrice = 380, loyaltyLevel = 1, stock = {max = 25, current = 25, restock = 7200} },
            { item = 'weapon_knife', buyPrice = 2200, sellPrice = 120, loyaltyLevel = 1, stock = {max = 50, current = 50, restock = 7200} },
            { item = 'pouch', buyPrice = 6200, sellPrice = 320, loyaltyLevel = 1, stock = {max = 30, current = 30, restock = 7200} },
            { item = 'bandage', buyPrice = 380, sellPrice = 12, loyaltyLevel = 1, stock = {max = 100, current = 100, restock = 1200} },
            { item = 'painkillers', buyPrice = 520, sellPrice = 28, loyaltyLevel = 1, stock = {max = 80, current = 80, restock = 2400} },
            { item = 'water_bottle', buyPrice = 180, sellPrice = 8, loyaltyLevel = 1, stock = {max = 120, current = 120, restock = 900} },
            { item = 'filled_canteen', buyPrice = 320, sellPrice = 18, loyaltyLevel = 1, stock = {max = 100, current = 100, restock = 900} },
            { item = 'sandwich', buyPrice = 480, sellPrice = 22, loyaltyLevel = 1, stock = {max = 100, current = 100, restock = 1200} },
            { item = 'firstaid', buyPrice = 3200, sellPrice = 180, loyaltyLevel = 1, stock = {max = 50, current = 50, restock = 3600} },
            { item = 'canteen', buyPrice = 220, sellPrice = 10, loyaltyLevel = 1, stock = {max = 60, current = 60, restock = 1800} },
            { item = 'weapon_microsmg', buyPrice = 65000, sellPrice = 2200, loyaltyLevel = 1, stock = {max = 10, current = 10, restock = 10800} },
            { item = 'smg_ammo', buyPrice = 220, sellPrice = 12, loyaltyLevel = 1, stock = {max = 200, current = 200, restock = 2400} },
            { item = 'repairkit', buyPrice = 4200, sellPrice = 240, loyaltyLevel = 1, stock = {max = 25, current = 25, restock = 5400} },
            { item = 'advancedlockpick', buyPrice = 14000, sellPrice = 420, loyaltyLevel = 1, stock = {max = 20, current = 20, restock = 7200} },
        },

        barterItems = {}
    }
}
