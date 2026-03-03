-- In-memory active (started) tasks: ActiveQuests[citizenid][traderName][questId] = true (synced with DB)
local ActiveQuests = {}

-- Create table for persistent active tasks (survives restart)
local function CreatePlayerActiveTasksTableIfNeeded()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS player_active_tasks (
            citizenid VARCHAR(64) NOT NULL,
            trader_name VARCHAR(64) NOT NULL,
            quest_id VARCHAR(128) NOT NULL,
            required_items TEXT NULL,
            started_at DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
            PRIMARY KEY (citizenid, trader_name, quest_id)
        )
    ]])
end

-- Load all active tasks from DB into memory (call on resource start)
function LoadActiveQuestsFromDB()
    local ok, rows = pcall(function()
        return MySQL.query.await('SELECT citizenid, trader_name, quest_id FROM player_active_tasks') or {}
    end)
    if not ok or not rows then return end
    for _, row in ipairs(rows) do
        local cid, tname, qid = row.citizenid, row.trader_name, row.quest_id
        if cid and tname and qid then
            ActiveQuests[cid] = ActiveQuests[cid] or {}
            ActiveQuests[cid][tname] = ActiveQuests[cid][tname] or {}
            ActiveQuests[cid][tname][qid] = true
        end
    end
end

-- Load one player's active tasks from DB (call when opening trader so progress survives restart)
local function LoadPlayerActiveTasksFromDB(citizenid)
    if not citizenid then return end
    local ok, rows = pcall(function()
        return MySQL.query.await('SELECT trader_name, quest_id FROM player_active_tasks WHERE citizenid = ?', { citizenid }) or {}
    end)
    if not ok or not rows then return end
    ActiveQuests[citizenid] = ActiveQuests[citizenid] or {}
    for _, row in ipairs(rows) do
        local tname, qid = row.trader_name, row.quest_id
        if tname and qid then
            ActiveQuests[citizenid][tname] = ActiveQuests[citizenid][tname] or {}
            ActiveQuests[citizenid][tname][qid] = true
        end
    end
end

-- Save active task to DB (required_items = JSON of item amounts to turn in; persists until task is done)
local function SaveActiveTaskToDB(citizenid, traderName, questId, requiredItemsJson)
    if not citizenid or not traderName or not questId then return end
    CreatePlayerActiveTasksTableIfNeeded()
    local jsonStr = requiredItemsJson or '{}'
    local ok, err = pcall(function()
        MySQL.query.await([[
            INSERT INTO player_active_tasks (citizenid, trader_name, quest_id, required_items, started_at)
            VALUES (?, ?, ?, ?, NOW())
            ON DUPLICATE KEY UPDATE required_items = ?, started_at = NOW()
        ]], { citizenid, traderName, questId, jsonStr, jsonStr })
    end)
    if not ok and Config and Config.TraderSettings and Config.TraderSettings.DebugMode then
        print('[gulag_ttraders] SaveActiveTaskToDB error: ' .. tostring(err))
    end
end

-- Remove active task from DB
local function RemoveActiveTaskFromDB(citizenid, traderName, questId)
    MySQL.query.await('DELETE FROM player_active_tasks WHERE citizenid = ? AND trader_name = ? AND quest_id = ?',
        { citizenid, traderName, questId })
end

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    CreatePlayerActiveTasksTableIfNeeded()
    LoadActiveQuestsFromDB()
end)

-- Quest definitions (objectives are display-only; completion is via "Complete" in UI or your own logic)
local Quests = {
    -- Prapor
    ['prapor_introduction'] = {
        title = 'Introduction',
        description = 'Prove your worth. Handle a few errands for Prapor.',
        trader = 'prapor',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'lockpick', amount = 3},
            {type = 'collect', item = 'radio', amount = 1}
        },
        rewards = {
            reputation = 0.12,
            items = {{item = 'WEAPON_PISTOL', amount = 1}, {item = 'pistol_ammo', amount = 30}},
            money = 4500
        }
    },
    ['prapor_ammo_run'] = {
        title = 'Ammo Run',
        description = 'Prapor needs ammunition delivered. Bring him the goods.',
        trader = 'prapor',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'pistol_ammo', amount = 50},
            {type = 'collect', item = 'rifle_ammo', amount = 20}
        },
        rewards = {
            reputation = 0.08,
            items = {{item = 'weapon_flashlight', amount = 1}},
            money = 3200
        }
    },
    ['prapor_gear_delivery'] = {
        title = 'Gear Delivery',
        description = 'Deliver tactical gear to a contact. Armor and backpack required.',
        trader = 'prapor',
        loyaltyRequired = 2,
        objectives = {
            {type = 'collect', item = 'armor', amount = 1},
            {type = 'collect', item = 'backpack', amount = 1}
        },
        rewards = {
            reputation = 0.18,
            items = {{item = 'weapon_suppressor', amount = 1}},
            money = 9500
        }
    },
    ['prapor_heavy_contract'] = {
        title = 'Heavy Contract',
        description = 'High-risk job. Prapor needs heavy weapons moved.',
        trader = 'prapor',
        loyaltyRequired = 3,
        objectives = {
            {type = 'collect', item = 'WEAPON_ASSAULTRIFLE', amount = 1},
            {type = 'collect', item = 'rifle_ammo', amount = 60}
        },
        rewards = {
            reputation = 0.25,
            items = {{item = 'heavyarmor', amount = 1}, {item = 'grenade', amount = 2}},
            money = 22000
        }
    },
    ['prapor_elite_favour'] = {
        title = 'Elite Favour',
        description = 'Top-tier task. Secure rare equipment for Prapor.',
        trader = 'prapor',
        loyaltyRequired = 4,
        objectives = {
            {type = 'collect', item = 'gold_bar', amount = 2},
            {type = 'collect', item = 'electronics', amount = 5}
        },
        rewards = {
            reputation = 0.30,
            items = {{item = 'WEAPON_SPECIALCARBINE', amount = 1}},
            money = 38000
        }
    },
    -- Therapist
    ['therapist_first_aid'] = {
        title = 'First Aid Supplies',
        description = 'Collect basic medical supplies for the clinic.',
        trader = 'therapist',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'bandage', amount = 10},
            {type = 'collect', item = 'painkillers', amount = 5}
        },
        rewards = {
            reputation = 0.10,
            items = {{item = 'medkit', amount = 2}},
            money = 5200
        }
    },
    ['therapist_water_run'] = {
        title = 'Water Run',
        description = 'Therapist needs clean water and food for patients.',
        trader = 'therapist',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'water', amount = 15},
            {type = 'collect', item = 'sandwich', amount = 10}
        },
        rewards = {
            reputation = 0.06,
            items = {{item = 'vitamins', amount = 3}},
            money = 2200
        }
    },
    ['therapist_antibiotics'] = {
        title = 'Antibiotics Run',
        description = 'Source antibiotics for the infirmary. Critical for infections.',
        trader = 'therapist',
        loyaltyRequired = 2,
        objectives = {
            {type = 'collect', item = 'antibiotics', amount = 5},
            {type = 'collect', item = 'firstaid', amount = 2}
        },
        rewards = {
            reputation = 0.15,
            items = {{item = 'surgical_kit', amount = 1}},
            money = 11000
        }
    },
    ['therapist_blood_bags'] = {
        title = 'Blood Bags',
        description = 'Emergency stock. Deliver blood bags and advanced meds.',
        trader = 'therapist',
        loyaltyRequired = 3,
        objectives = {
            {type = 'collect', item = 'blood_bag', amount = 2},
            {type = 'collect', item = 'morphine', amount = 3}
        },
        rewards = {
            reputation = 0.22,
            items = {{item = 'grizzly', amount = 1}, {item = 'defibrillator', amount = 1}},
            money = 17500
        }
    },
    ['therapist_ledx'] = {
        title = 'Rare Medicine',
        description = 'Therapist needs rare surgical equipment. High reward.',
        trader = 'therapist',
        loyaltyRequired = 4,
        objectives = {
            {type = 'collect', item = 'ledx', amount = 1},
            {type = 'collect', item = 'surv12', amount = 1}
        },
        rewards = {
            reputation = 0.28,
            items = {{item = 'blue_stim', amount = 1}, {item = 'green_stim', amount = 2}},
            money = 42000
        }
    },
    -- Fence: hard tasks, rewarding pay
    ['fence_cleanup'] = {
        title = 'Cleanup Job',
        description = 'Fence needs a lot of common gear. Heavy lift – good pay.',
        trader = 'fence',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'lockpick', amount = 10},
            {type = 'collect', item = 'radio', amount = 5},
            {type = 'collect', item = 'bandage', amount = 20}
        },
        rewards = {
            reputation = 0.15,
            items = {{item = 'weapon_combatpistol', amount = 1}, {item = 'pistol_ammo', amount = 50}},
            money = 18500
        }
    },
    ['fence_hot_goods'] = {
        title = 'Hot Goods',
        description = 'Risky run. Bring weapons and ammo. No questions asked – big payout.',
        trader = 'fence',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'weapon_pistol', amount = 2},
            {type = 'collect', item = 'pistol_ammo', amount = 100},
            {type = 'collect', item = 'weapon_flashlight', amount = 3}
        },
        rewards = {
            reputation = 0.22,
            items = {{item = 'weapon_microsmg', amount = 1}, {item = 'smg_ammo', amount = 80}},
            money = 35000
        }
    },
    ['fence_med_run'] = {
        title = 'Med Run',
        description = 'Deliver a large medical haul. Hard to source – worth it.',
        trader = 'fence',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'firstaid', amount = 8},
            {type = 'collect', item = 'painkillers', amount = 15},
            {type = 'collect', item = 'bandage', amount = 25}
        },
        rewards = {
            reputation = 0.18,
            items = {{item = 'advancedrepairkit', amount = 2}, {item = 'ifaks', amount = 3}},
            money = 28000
        }
    },
    ['fence_elite_delivery'] = {
        title = 'Elite Delivery',
        description = 'Very hard. Rare and high-value items only. Best pay Fence offers.',
        trader = 'fence',
        loyaltyRequired = 1,
        objectives = {
            {type = 'collect', item = 'weapon_microsmg', amount = 1},
            {type = 'collect', item = 'advancedlockpick', amount = 5},
            {type = 'collect', item = 'advancedrepairkit', amount = 3}
        },
        rewards = {
            reputation = 0.35,
            items = {{item = 'weapon_stickybomb', amount = 2}, {item = 'weapon_grenade', amount = 4}},
            money = 65000
        }
    }
}

-- Get active (started) player quests
CreateFrameworkCallback('tarkov-traders:server:getPlayerQuests', function(source, cb, traderName, citizenid)
    if not citizenid or not traderName then cb({}) return end
    LoadPlayerActiveTasksFromDB(citizenid)
    ActiveQuests[citizenid] = ActiveQuests[citizenid] or {}
    ActiveQuests[citizenid][traderName] = ActiveQuests[citizenid][traderName] or {}
    local active = {}
    for questId, _ in pairs(ActiveQuests[citizenid][traderName]) do
        local quest = Quests[questId]
        if quest then
            table.insert(active, {
                id = questId,
                title = quest.title,
                description = quest.description,
                objectives = quest.objectives,
                rewards = quest.rewards
            })
        end
    end
    cb(active)
end)

-- Get available quests
CreateFrameworkCallback('tarkov-traders:server:getAvailableQuests', function(source, cb, traderName, citizenid)
    if not citizenid or not traderName then cb({}) return end
    LoadPlayerActiveTasksFromDB(citizenid)
    if not PlayerData then cb({}) return end
    if InitializePlayerData and (not PlayerData[citizenid] or not PlayerData[citizenid][traderName]) then
        InitializePlayerData(citizenid)
    end
    local playerData = PlayerData[citizenid] and PlayerData[citizenid][traderName]
    local loyaltyLevel = (playerData and (playerData.loyalty_level or 1)) or 1
    local completedQuests = {}
    if playerData and playerData.completed_quests then
        completedQuests = json.decode(playerData.completed_quests or '[]') or {}
    end
    local availableQuests = {}

    ActiveQuests[citizenid] = ActiveQuests[citizenid] or {}
    ActiveQuests[citizenid][traderName] = ActiveQuests[citizenid][traderName] or {}
    local activeSet = ActiveQuests[citizenid][traderName]

    for questId, quest in pairs(Quests) do
        if quest.trader == traderName and quest.loyaltyRequired <= loyaltyLevel and not completedQuests[questId] and not activeSet[questId] then
            table.insert(availableQuests, {
                id = questId,
                title = quest.title,
                description = quest.description,
                objectives = quest.objectives,
                rewards = quest.rewards
            })
        end
    end

    cb(availableQuests)
end)

-- Start quest
RegisterNetEvent('tarkov-traders:server:startQuest', function(traderName, questId)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    local citizenid = GetPlayerIdentifier(src)
    local quest = Quests[questId]

    if not quest or quest.trader ~= traderName then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Quest not found', 'error')
        return
    end

    if not PlayerData or not PlayerData[citizenid] or not PlayerData[citizenid][traderName] then
        if InitializePlayerData then InitializePlayerData(citizenid) end
    end
    local playerData = PlayerData and PlayerData[citizenid] and PlayerData[citizenid][traderName]
    if not playerData then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Could not load trader data', 'error')
        return
    end

    -- Check if already completed
    local completedQuests = json.decode(playerData.completed_quests or '[]')
    
    if completedQuests[questId] then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Quest already completed', 'error')
        return
    end
    
    -- Check loyalty level
    if quest.loyaltyRequired > playerData.loyalty_level then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Loyalty level too low', 'error')
        return
    end

    -- Mark as active (started)
    ActiveQuests[citizenid] = ActiveQuests[citizenid] or {}
    ActiveQuests[citizenid][traderName] = ActiveQuests[citizenid][traderName] or {}
    ActiveQuests[citizenid][traderName][questId] = true

    -- Persist to DB (items to return saved as JSON so restart keeps state)
    local required = getRequiredItemsForQuest(quest)
    SaveActiveTaskToDB(citizenid, traderName, questId, json.encode(required))

    TriggerClientEvent('tarkov-traders:client:notification', src, 'Quest started: '..quest.title, 'success')
    TriggerClientEvent('tarkov-traders:client:questStarted', src, traderName, questId, quest)
end)

-- Build required items from quest objectives (collect type). Returns { [itemName] = amount }
local function getRequiredItemsForQuest(quest)
    local required = {}
    for _, obj in ipairs(quest.objectives or {}) do
        if obj.type == 'collect' and (obj.item or obj.name) then
            local itemName = obj.item or obj.name
            local amount = tonumber(obj.amount) or 1
            required[itemName] = (required[itemName] or 0) + amount
        end
    end
    return required
end

-- Get total count per item from inventory list. Returns { [itemName] = totalAmount }
local function countItemsInInventory(inventory)
    local count = {}
    for _, slot in ipairs(inventory or {}) do
        local name = slot.name or slot.item
        if name then
            local amt = tonumber(slot.amount) or tonumber(slot.count) or 0
            count[name] = (count[name] or 0) + amt
        end
    end
    return count
end

-- Complete quest: require collect objectives to be in inventory, remove them, then give rewards
RegisterNetEvent('tarkov-traders:server:completeQuest', function(traderName, questId)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    local citizenid = GetPlayerIdentifier(src)
    local quest = Quests[questId]

    if not quest then return end

    -- Load active tasks from DB first (so after server/resource restart we still see the task as active)
    LoadPlayerActiveTasksFromDB(citizenid)
    -- Must be active (player has started this quest; either from memory or just loaded from DB)
    if not ActiveQuests[citizenid] or not ActiveQuests[citizenid][traderName] or not ActiveQuests[citizenid][traderName][questId] then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Quest not started or already completed', 'error')
        return
    end

    local required = getRequiredItemsForQuest(quest)
    local inventory = GetPlayerInventory(Player)
    local have = countItemsInInventory(inventory)

    -- Check player has all required items
    for itemName, needAmount in pairs(required) do
        local hasAmount = have[itemName] or 0
        if hasAmount < needAmount then
            TriggerClientEvent('tarkov-traders:client:notification', src, 'You need ' .. (needAmount - hasAmount) .. ' more of ' .. tostring(itemName), 'error')
            return
        end
    end

    -- Remove required items from inventory
    for itemName, amount in pairs(required) do
        RemovePlayerItem(Player, itemName, amount)
    end

    -- Give rewards
    for _, reward in ipairs(quest.rewards.items or {}) do
        AddPlayerItem(Player, reward.item, reward.amount)
    end

    if quest.rewards.money then
        AddPlayerMoney(Player, 'cash', quest.rewards.money)
    end

    AddReputation(citizenid, traderName, quest.rewards.reputation or 0)

    -- Remove from active (memory + DB)
    if ActiveQuests[citizenid] and ActiveQuests[citizenid][traderName] then
        ActiveQuests[citizenid][traderName][questId] = nil
    end
    RemoveActiveTaskFromDB(citizenid, traderName, questId)

    local playerData = PlayerData[citizenid] and PlayerData[citizenid][traderName]
    if not playerData then return end
    local completedQuests = json.decode(playerData.completed_quests or '[]') or {}
    completedQuests[questId] = true
    playerData.completed_quests = json.encode(completedQuests)

    MySQL.update.await('UPDATE player_traders SET completed_quests = ? WHERE citizenid = ? AND trader_name = ?',
        {playerData.completed_quests, citizenid, traderName})

    TriggerClientEvent('tarkov-traders:client:notification', src, 'Quest completed!', 'success')
    TriggerClientEvent('tarkov-traders:client:questCompleted', src, traderName, questId)
    if SendTraderDiscordLog then
        local traderDisplay = Traders[traderName] and Traders[traderName].name or traderName
        local rewardMoney = quest.rewards and quest.rewards.money or 0
        local rewardRep = quest.rewards and quest.rewards.reputation or 0
        local rewardItemCount = #(quest.rewards and quest.rewards.items or {})
        SendTraderDiscordLog('task', {
            source = src,
            playerName = GetPlayerName(src),
            traderName = traderDisplay,
            questId = questId,
            questTitle = quest.title,
            rewardMoney = rewardMoney,
            rewardRep = rewardRep,
            rewardItems = rewardItemCount,
        })
    end
    -- Push updated rep/loyalty to open trader UI so it updates without reopening
    TriggerClientEvent('tarkov-traders:client:updateTraderData', src, traderName, {
        total_spent = tonumber(playerData.total_spent) or 0,
        total_sold = tonumber(playerData.total_sold) or 0,
        reputation = tonumber(playerData.reputation) or 0,
        loyalty_level = tonumber(playerData.loyalty_level) or 1,
        money = { cash = GetPlayerMoney(Player, 'cash'), bank = GetPlayerMoney(Player, 'bank') }
    })
end)