function GetPlayerCitizenId()
    local PlayerData = GetClientPlayerData()
    return PlayerData and PlayerData.citizenid or nil
end

function GetPlayerCash()
    local PlayerData = GetClientPlayerData()
    return (PlayerData and PlayerData.money and PlayerData.money.cash) or 0
end

function GetPlayerLevel()
    local PlayerData = GetClientPlayerData()
    return (PlayerData and PlayerData.metadata and PlayerData.metadata.level) or 1
end

function ShowNotification(message, type)
    FrameworkNotify(message, type, 5000)
end

function GetNearbyTraders()
    local playerPed = PlayerPedId()
    local playerCoords = GetEntityCoords(playerPed)
    local nearbyTraders = {}
    
    for traderName, trader in pairs(Traders) do
        local distance = #(playerCoords - vector3(trader.location.x, trader.location.y, trader.location.z))
        if distance < 3.0 then
            table.insert(nearbyTraders, traderName)
        end
    end
    
    return nearbyTraders
end

-- Tarkov-style 3D label above ped head: dark bar + amber text, outline
function DrawText3D(coords, text)
    SetDrawOrigin(coords.x, coords.y, coords.z, 0)
    -- Amber/orange text (EFT accent), outline for readability
    SetTextScale(0.32, 0.32)
    SetTextFont(4)
    SetTextProportional(1)
    SetTextColour(232, 185, 65, 255)   -- EFT amber
    SetTextCentre(true)
    SetTextOutline()
    SetTextDropshadow(1, 0, 0, 0, 200)
    SetTextEntry("STRING")
    AddTextComponentString(text)
    DrawText(0.0, -0.008)
    ClearDrawOrigin()
end