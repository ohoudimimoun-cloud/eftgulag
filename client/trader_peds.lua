-- Spawn one NPC ped per trader at that trader's location (each ped opens only that trader's menu)
local spawnedPeds = {}

function GetTraderPed(traderName)
    return spawnedPeds[traderName]
end

CreateThread(function()
    if not Config.SpawnTraderPeds then return end
    for traderName, trader in pairs(Traders) do
        if trader.spawnPed == false then goto continue end -- per-trader override to skip this ped
        local model = type(trader.model) == 'string' and GetHashKey(trader.model) or trader.model
        if not IsModelValid(model) then model = GetHashKey('a_m_y_business_01') end
        RequestModel(model)
        local timeout = 0
        while not HasModelLoaded(model) and timeout < 100 do
            Wait(10)
            timeout = timeout + 1
        end
        if not HasModelLoaded(model) then goto continue end

        local coords = vector3(trader.location.x, trader.location.y, trader.location.z)
        local heading = trader.location.w and (trader.location.w * 1.0) or 0.0
        local ped = CreatePed(4, model, coords.x, coords.y, coords.z, heading, false, true)
        if not DoesEntityExist(ped) then goto continue end

        SetEntityAsMissionEntity(ped, true, true)
        SetBlockingOfNonTemporaryEvents(ped, true)
        FreezeEntityPosition(ped, true)
        SetEntityInvincible(ped, true)

        -- Play idle animation if configured
        local idle = Config.TraderPedIdleAnim
        if idle and idle.dict and idle.name then
            RequestAnimDict(idle.dict)
            local animTimeout = 0
            while not HasAnimDictLoaded(idle.dict) and animTimeout < 50 do
                Wait(10)
                animTimeout = animTimeout + 1
            end
            if HasAnimDictLoaded(idle.dict) then
                TaskPlayAnim(ped, idle.dict, idle.name, 8.0, -8.0, -1, 1, 0, false, false, false)
            end
        end

        spawnedPeds[traderName] = ped
        SetModelAsNoLongerNeeded(model)
        ::continue::
    end
end)

AddEventHandler('onResourceStop', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    for _, ped in pairs(spawnedPeds) do
        if DoesEntityExist(ped) then
            DeleteEntity(ped)
        end
    end
end)
