local QBCore = exports['qb-core']:GetCoreObject()
local inTraderMenu = false
local currentTrader = nil
local currentTraderData = nil
local isMenuOpen = false

-- Function to open trader menu
function OpenTraderMenu(traderName)
    if inTraderMenu then return end
    
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData then return end
    
    currentTrader = traderName
    inTraderMenu = true
    isMenuOpen = true
    
    -- Get trader data from server
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getTraderData', function(data)
        if data then
            currentTraderData = data
            
            -- Set NUI data
            SetNuiFocus(true, true)
            SendNUIMessage({
                action = 'openTrader',
                trader = traderName,
                playerData = data.playerData,
                traderInfo = Config.Traders[traderName],
                items = data.items,
                playerInventory = data.inventory,
                config = Config
            })
            
            -- Disable controls while menu is open
            CreateThread(function()
                while isMenuOpen do
                    DisableControlAction(0, 1, true) -- Disable mouse look
                    DisableControlAction(0, 2, true) -- Disable mouse look
                    DisableControlAction(0, 24, true) -- Disable attack
                    DisableControlAction(0, 25, true) -- Disable aim
                    DisableControlAction(0, 257, true) -- Disable attack 2
                    DisableControlAction(0, 140, true) -- Disable melee
                    DisableControlAction(0, 142, true) -- Disable melee
                    DisableControlAction(0, 143, true) -- Disable melee
                    Wait(0)
                end
            end)
        else
            inTraderMenu = false
            currentTrader = nil
            QBCore.Functions.Notify('Failed to load trader data', 'error')
        end
    end, traderName, PlayerData.citizenid)
end

-- Function to close trader menu
function CloseTraderMenu()
    SetNuiFocus(false, false)
    inTraderMenu = false
    isMenuOpen = false
    currentTrader = nil
    currentTraderData = nil
    
    SendNUIMessage({
        action = 'closeTrader'
    })
end

-- NUI Callback: Close trader
RegisterNUICallback('closeTrader', function(data, cb)
    CloseTraderMenu()
    cb('ok')
end)

-- NUI Callback: Buy item
RegisterNUICallback('buyItem', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:buyItem', currentTrader, data.item, data.amount, data.paymentType)
    cb('ok')
end)

-- NUI Callback: Sell item
RegisterNUICallback('sellItem', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:sellItem', currentTrader, data.item, data.amount)
    cb('ok')
end)

-- NUI Callback: Barter item
RegisterNUICallback('barterItem', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:barterItem', currentTrader, data.item, data.amount)
    cb('ok')
end)

-- NUI Callback: Start quest
RegisterNUICallback('startQuest', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:startQuest', currentTrader, data.questId)
    cb('ok')
end)

-- NUI Callback: Complete quest
RegisterNUICallback('completeQuest', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:completeQuest', currentTrader, data.questId)
    cb('ok')
end)

-- NUI Callback: Insure items
RegisterNUICallback('insureItems', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:insureItems', currentTrader, data.items, data.duration)
    cb('ok')
end)

-- NUI Callback: Repair item
RegisterNUICallback('repairItem', function(data, cb)
    if not currentTrader then
        cb('error')
        return
    end
    
    TriggerServerEvent('tarkov-traders:server:repairItem', currentTrader, data.item, data.serial)
    cb('ok')
end)

-- NUI Callback: Get player inventory
RegisterNUICallback('getPlayerInventory', function(data, cb)
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getPlayerInventory', function(inventory)
        cb(inventory)
    end)
end)

-- NUI Callback: Get trader stock
RegisterNUICallback('getTraderStock', function(data, cb)
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData then
        cb({})
        return
    end
    
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getTraderStock', function(stock)
        cb(stock)
    end, data.trader, PlayerData.citizenid)
end)

-- NUI Callback: Get player quests
RegisterNUICallback('getPlayerQuests', function(data, cb)
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData then
        cb({})
        return
    end
    
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getPlayerQuests', function(quests)
        cb(quests)
    end, data.trader, PlayerData.citizenid)
end)

-- NUI Callback: Get available quests
RegisterNUICallback('getAvailableQuests', function(data, cb)
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData then
        cb({})
        return
    end
    
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getAvailableQuests', function(quests)
        cb(quests)
    end, data.trader, PlayerData.citizenid)
end)

-- NUI Callback: Get insured items
RegisterNUICallback('getInsuredItems', function(data, cb)
    local PlayerData = QBCore.Functions.GetPlayerData()
    if not PlayerData then
        cb({})
        return
    end
    
    QBCore.Functions.TriggerCallback('tarkov-traders:server:getInsuredItems', function(items)
        cb(items)
    end, PlayerData.citizenid)
end)

-- Event to open trader menu
RegisterNetEvent('tarkov-traders:client:openTrader', OpenTraderMenu)

-- Event to close trader menu from server
RegisterNetEvent('tarkov-traders:client:closeTrader', CloseTraderMenu)

-- Event for notifications: always use custom NUI notification so it appears on top of the menu
-- 4th arg true = transaction style (bottom center + sound) for buy/sell
RegisterNetEvent('tarkov-traders:client:notification', function(message, type, isTransaction)
    SendNUIMessage({
        action = 'showNotification',
        message = message,
        type = type or 'info',
        transaction = isTransaction == true
    })
end)

-- Event to update trader data
RegisterNetEvent('tarkov-traders:client:updateTraderData', function(traderName, data)
    if currentTrader == traderName and isMenuOpen then
        currentTraderData.playerData = data
        
        SendNUIMessage({
            action = 'updateTraderData',
            playerData = data
        })
    end
end)

-- Event for quest started
RegisterNetEvent('tarkov-traders:client:questStarted', function(traderName, questId, questData)
    if currentTrader == traderName and isMenuOpen then
        SendNUIMessage({
            action = 'questStarted',
            questId = questId,
            questData = questData
        })
    end
end)

-- Event for quest completed
RegisterNetEvent('tarkov-traders:client:questCompleted', function(traderName, questId)
    if currentTrader == traderName and isMenuOpen then
        SendNUIMessage({
            action = 'questCompleted',
            questId = questId
        })
    end
end)

-- Event for loyalty level up
RegisterNetEvent('tarkov-traders:client:loyaltyUp', function(traderName, level)
    if currentTrader == traderName and isMenuOpen then
        SendNUIMessage({
            action = 'loyaltyUp',
            level = level
        })
    end
end)

-- Handle escape key to close menu
CreateThread(function()
    while true do
        Wait(0)
        if isMenuOpen then
            if IsControlJustReleased(0, 202) then -- ESC key
                CloseTraderMenu()
            end
        end
    end
end)

-- Update inventory when it changes
RegisterNetEvent('inventory:client:UpdatePlayerInventory', function()
    if isMenuOpen then
        SendNUIMessage({
            action = 'refreshInventory'
        })
    end
end)

-- Function to check if player can access trader
function CanAccessTrader(traderName, playerLevel)
    local trader = Config.Traders[traderName]
    if not trader then return false end
    
    local minLevel = trader.loyaltyLevels[1].levelRequired
    return playerLevel >= minLevel
end

-- Function to get trader by coordinates
function GetTraderAtCoords(coords)
    for traderName, trader in pairs(Config.Traders) do
        local distance = #(coords - vector3(trader.location.x, trader.location.y, trader.location.z))
        if distance < 3.0 then
            return traderName, trader
        end
    end
    return nil, nil
end

-- Debug function to test traders
if Config.Debug then
    RegisterCommand('testtrader', function(source, args)
        local traderName = args[1] or 'prapor'
        TriggerEvent('tarkov-traders:client:openTrader', traderName)
    end)
    
    RegisterCommand('traderslist', function()
        print('Available traders:')
        for traderName, trader in pairs(Config.Traders) do
            print(string.format('- %s: %s (%s)', traderName, trader.name, trader.description))
        end
    end)
end

-- Export functions
exports('OpenTraderMenu', OpenTraderMenu)
exports('CloseTraderMenu', CloseTraderMenu)
exports('CanAccessTrader', CanAccessTrader)
exports('GetTraderAtCoords', GetTraderAtCoords)