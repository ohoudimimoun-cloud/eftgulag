-- NUI Callback handlers
RegisterNUICallback('getPlayerInventory', function(data, cb)
    TriggerFrameworkCallback('tarkov-traders:server:getPlayerInventory', function(inventory)
        cb(inventory or {})
    end)
end)

RegisterNUICallback('getTraderStock', function(data, cb)
    local citizenid = GetPlayerCitizenId()
    if not citizenid then cb({}) return end
    TriggerFrameworkCallback('tarkov-traders:server:getTraderStock', function(stock)
        cb(stock or {})
    end, data.trader, citizenid)
end)

RegisterNUICallback('getPlayerQuests', function(data, cb)
    local citizenid = GetPlayerCitizenId()
    if not citizenid then cb({}) return end
    TriggerFrameworkCallback('tarkov-traders:server:getPlayerQuests', function(quests)
        cb(quests or {})
    end, data.trader, citizenid)
end)

RegisterNUICallback('getAvailableQuests', function(data, cb)
    local citizenid = GetPlayerCitizenId()
    if not citizenid then cb({}) return end
    TriggerFrameworkCallback('tarkov-traders:server:getAvailableQuests', function(quests)
        cb(quests or {})
    end, data.trader, citizenid)
end)

RegisterNUICallback('getInsuredItems', function(data, cb)
    local citizenid = GetPlayerCitizenId()
    if not citizenid then cb({}) return end
    TriggerFrameworkCallback('tarkov-traders:server:getInsuredItems', function(items)
        cb(items or {})
    end, citizenid)
end)

-- NUI: get full trader data when switching trader in UI
RegisterNUICallback('getTraderData', function(data, cb)
    local citizenid = GetPlayerCitizenId()
    if not citizenid or not data.trader then cb(nil) return end
    TriggerFrameworkCallback('tarkov-traders:server:getTraderData', function(result)
        if result then
            cb({ playerData = result.playerData, items = result.items, inventory = result.inventory })
        else
            cb(nil)
        end
    end, data.trader, citizenid)
end)

-- (Inventory refresh on change is handled in client/main.lua so it can see inTraderMenu)