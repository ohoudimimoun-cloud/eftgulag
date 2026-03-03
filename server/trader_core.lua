-- Get player inventory
CreateFrameworkCallback('tarkov-traders:server:getPlayerInventory', function(source, cb)
    local Player = GetPlayer(source)
    if not Player then cb({}) return end
    cb(GetPlayerInventory(Player))
end)

-- Get trader stock
CreateFrameworkCallback('tarkov-traders:server:getTraderStock', function(source, cb, traderName, citizenid)
    if not citizenid or not traderName or not PlayerData[citizenid] or not PlayerData[citizenid][traderName] then
        cb({})
        return
    end
    local playerData = PlayerData[citizenid][traderName]
    local loyaltyLevel = tonumber(playerData.loyalty_level) or 1
    local items = GetTraderItems(traderName, loyaltyLevel)
    cb(items)
end)

-- Process barter trade
function ProcessBarter(src, traderName, itemName, amount)
    local Player = GetPlayer(src)
    if not Player then return false end
    local trader = Traders[traderName]
    if not trader then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Trader not found', 'error')
        return false
    end

    -- Find barter item (case-insensitive match)
    local barterItem = nil
    local want = tostring(itemName or ''):lower()
    for _, item in ipairs(trader.barterItems or {}) do
        if tostring(item.item or ''):lower() == want then
            barterItem = item
            break
        end
    end

    if not barterItem then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Barter not available', 'error')
        return false
    end
    if not barterItem.requires or type(barterItem.requires) ~= 'table' then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Barter has no requirements', 'error')
        return false
    end

    -- Check requirements
    for _, req in ipairs(barterItem.requires) do
        local hasItem = GetPlayerItem(Player, req.item)
        if not hasItem or hasItem.amount < (req.amount * amount) then
            TriggerClientEvent('tarkov-traders:client:notification', src, 
                'Need '..(req.amount * amount)..' '..req.item, 'error')
            return false
        end
    end
    
    -- Remove required items
    for _, req in ipairs(barterItem.requires) do
        RemovePlayerItem(Player, req.item, req.amount * amount)
    end
    
    return true
end

-- Add reputation (amount must be number; in-memory value is always normalized to number)
function AddReputation(citizenid, traderName, amount)
    if not PlayerData[citizenid] or not PlayerData[citizenid][traderName] then return end
    amount = tonumber(amount) or 0
    if amount <= 0 then return end

    local current = tonumber(PlayerData[citizenid][traderName].reputation) or 0
    current = current + amount
    if current > 1.0 then current = 1.0 end
    PlayerData[citizenid][traderName].reputation = current

    MySQL.update.await('UPDATE player_traders SET reputation = ? WHERE citizenid = ? AND trader_name = ?',
        {current, citizenid, traderName})

    CheckLoyaltyProgression(citizenid, traderName)
end

-- Get item stock from database
function GetItemStock(traderName, itemName)
    local result = MySQL.query.await('SELECT * FROM trader_stock WHERE trader_name = ? AND item_name = ?',
        {traderName, itemName})
    
    if result and #result > 0 then
        return result[1]
    end
    
    return nil
end

-- Update stock
function UpdateStock(traderName, itemName, newStock)
    MySQL.update.await('UPDATE trader_stock SET current_stock = ? WHERE trader_name = ? AND item_name = ?',
        {newStock, traderName, itemName})
end