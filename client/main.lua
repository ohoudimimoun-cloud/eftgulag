local inTraderMenu = false
local currentTrader = nil
local traderBlips = {}

-- Create trader blips
CreateThread(function()
    for traderName, trader in pairs(Traders) do
        local blip = AddBlipForCoord(trader.location.x, trader.location.y, trader.location.z)
        SetBlipSprite(blip, trader.blip.sprite)
        SetBlipDisplay(blip, 4)
        SetBlipScale(blip, trader.blip.scale)
        SetBlipColour(blip, trader.blip.color)
        SetBlipAsShortRange(blip, true)
        BeginTextCommandSetBlipName("STRING")
        AddTextComponentString(trader.name)
        EndTextCommandSetBlipName(blip)
        traderBlips[traderName] = blip
    end
end)

-- Open trader menu (traderName can be string or table from target { trader = name })
RegisterNetEvent('tarkov-traders:client:openTrader', function(traderName)
    if type(traderName) == 'table' and traderName.trader then
        traderName = traderName.trader
    end
    if inTraderMenu or type(traderName) ~= 'string' then return end

    local PlayerData = GetClientPlayerData()
    if not PlayerData or not PlayerData.citizenid then
        FrameworkNotify('Player data not ready. Try again in a moment.', 'error')
        return
    end

    currentTrader = traderName
    inTraderMenu = true

    TriggerFrameworkCallback('tarkov-traders:server:getTraderData', function(data)
        if data then
            -- Item images: auto-detect core_inventory or use config
            local itemImagePath = (Config and Config.ItemImagePath) or ''
            local itemImageLowerCase = true
            if itemImagePath == '' then
                if GetResourceState('core_inventory') == 'started' then
                    itemImagePath = 'nui://core_inventory/html/img/%s.png'
                    itemImageLowerCase = false
                else
                    itemImagePath = 'nui://qb-inventory/html/images/%s.png'
                end
            elseif itemImagePath:find('core_inventory') then
                itemImageLowerCase = false
            end

            SendNUIMessage({
                action = 'openTrader',
                trader = traderName,
                playerData = data.playerData,
                traderInfo = Traders[traderName],
                items = data.items,
                playerInventory = data.inventory,
                Traders = Traders,
                itemImagePath = itemImagePath,
                itemImageLowerCase = itemImageLowerCase
            })
            
            SetNuiFocus(true, true)
            SetCursorLocation(0.5, 0.5)
        else
            inTraderMenu = false
            currentTrader = nil
            FrameworkNotify('Failed to load trader data', 'error')
        end
    end, traderName, PlayerData.citizenid)
end)

-- NUI Callbacks
RegisterNUICallback('closeTrader', function(data, cb)
    SetNuiFocus(false, false)
    inTraderMenu = false
    currentTrader = nil
    cb('ok')
end)

RegisterNUICallback('buyItem', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:buyItem', currentTrader, data.item, data.amount, data.paymentType)
    cb('ok')
end)

RegisterNUICallback('sellItem', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:sellItem', currentTrader, data.item, data.amount)
    cb('ok')
end)

RegisterNUICallback('insureItems', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:insureItems', currentTrader, data.items, data.duration)
    cb('ok')
end)

RegisterNUICallback('repairItem', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:repairItem', currentTrader, data.item, data.serial)
    cb('ok')
end)

RegisterNUICallback('startQuest', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:startQuest', currentTrader, data.questId)
    cb('ok')
end)

RegisterNUICallback('completeQuest', function(data, cb)
    if not currentTrader then cb('error') return end
    
    TriggerServerEvent('tarkov-traders:server:completeQuest', currentTrader, data.questId)
    cb('ok')
end)

-- Notifications: NUI + framework + native on-screen (trader_ui.lua not in manifest, so handle here)
RegisterNetEvent('tarkov-traders:client:notification', function(message, type, isTransaction)
    message = message or ''
    SendNUIMessage({
        action = 'showNotification',
        message = message,
        type = type or 'info',
        transaction = isTransaction == true
    })
    FrameworkNotify(message, type or 'info', 5000)
    if message ~= '' then
        local msg = #message > 95 and (string.sub(message, 1, 92) .. '...') or message
        BeginTextCommandDisplayHelp('STRING')
        AddTextComponentSubstringPlayerName(msg)
        EndTextCommandDisplayHelp(0, 0, 1, -1)
    end
end)

RegisterNetEvent('tarkov-traders:client:updateTraderData', function(traderName, data)
    if currentTrader == traderName and inTraderMenu then
        SendNUIMessage({
            action = 'updateTraderData',
            playerData = data
        })
    end
end)

-- Refresh trader stash when inventory changes (must be here so inTraderMenu is in scope)
RegisterNetEvent('inventory:client:UpdatePlayerInventory', function()
    if inTraderMenu then
        SendNUIMessage({ action = 'refreshInventory' })
    end
end)