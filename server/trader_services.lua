-- Insurance system
RegisterNetEvent('tarkov-traders:server:insureItems', function(traderName, items, duration)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    local citizenid = GetPlayerIdentifier(src)
    local trader = Traders[traderName]
    if not trader or not trader.services then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Trader not found', 'error')
        return
    end

    -- Check if trader offers insurance
    if not table.contains(trader.services, 'insurance') then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Insurance not available', 'error')
        return
    end
    
    if not items or type(items) ~= 'table' or #items == 0 then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'No items to insure', 'error')
        return
    end

    local settings = Config and Config.TraderSettings
    local rate = (settings and settings.InsuranceRate) or 0.05

    -- Calculate insurance cost
    local totalCost = 0
    for _, item in ipairs(items) do
        local itemValue = GetItemValue(item.name)
        local itemCost = itemValue * rate
        totalCost = totalCost + itemCost
    end
    
    -- Check if player has enough money
    if GetPlayerMoney(Player, 'cash') < totalCost then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Not enough cash', 'error')
        return
    end
    
    -- Charge player
    RemovePlayerMoney(Player, 'cash', totalCost)
    
    -- Create insurance records
    for _, item in ipairs(items) do
        MySQL.insert.await([[
            INSERT INTO insured_items 
            (citizenid, trader_name, item_name, item_serial, insured_at, expire_time) 
            VALUES (?, ?, ?, ?, NOW(), DATE_ADD(NOW(), INTERVAL ? HOUR))
        ]], {citizenid, traderName, item.name, item.serial or '', duration or 24})
    end
    
    -- Update spent
    local playerData = PlayerData[citizenid] and PlayerData[citizenid][traderName]
    if playerData then
        playerData.total_spent = (tonumber(playerData.total_spent) or 0) + totalCost
        MySQL.update.await('UPDATE player_traders SET total_spent = ? WHERE citizenid = ? AND trader_name = ?',
            {playerData.total_spent, citizenid, traderName})
    end
    
    TriggerClientEvent('tarkov-traders:client:notification', src, 
        string.format('Items insured for $%d', totalCost), 'success')
end)

-- Repair system
RegisterNetEvent('tarkov-traders:server:repairItem', function(traderName, itemName, serial)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    local trader = Traders[traderName]
    if not trader or not trader.services then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Trader not found', 'error')
        return
    end

    -- Check if trader offers repair
    if not table.contains(trader.services, 'repair') then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Repair not available', 'error')
        return
    end
    
    -- In production, you would:
    -- 1. Check item condition
    -- 2. Calculate repair cost based on damage
    -- 3. Repair the item
    
    TriggerClientEvent('tarkov-traders:client:notification', src, 'Item repaired', 'success')
end)

-- Get insured items
CreateFrameworkCallback('tarkov-traders:server:getInsuredItems', function(source, cb, citizenid)
    local result = MySQL.query.await([[
        SELECT * FROM insured_items 
        WHERE citizenid = ? AND expire_time > NOW() AND claimed = 0 AND lost = 0
    ]], {citizenid})
    
    cb(result or {})
end)

-- Item value lookup (simplified)
function GetItemValue(itemName)
    local values = {
        ['WEAPON_PISTOL'] = 50000,
        ['WEAPON_COMBATPISTOL'] = 75000,
        ['WEAPON_ASSAULTRIFLE'] = 200000,
        ['WEAPON_MICROSMG'] = 150000,
        ['bandage'] = 5000,
        ['medkit'] = 25000,
        ['gold_bar'] = 50000,
        ['electronics'] = 15000
    }
    
    return values[itemName] or 1000
end

-- Helper function
function table.contains(table, element)
    for _, value in pairs(table) do
        if value == element then
            return true
        end
    end
    return false
end