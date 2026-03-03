local inZone = false
local currentTraderZone = nil

-- Create trader interaction (target or drawtext)
CreateThread(function()
    -- Optional: qb-target
    if Config.UseTarget and GetResourceState('qb-target') == 'started' then
        for traderName, trader in pairs(Traders) do
            exports['qb-target']:AddBoxZone(traderName.."_trader",
                vector3(trader.location.x, trader.location.y, trader.location.z),
                1.5, 1.5, {
                    name = traderName.."_trader",
                    heading = trader.location.w,
                    debugPoly = false,
                    minZ = trader.location.z - 1,
                    maxZ = trader.location.z + 2
                }, {
                    options = {
                        {
                            type = "client",
                            event = "tarkov-traders:client:openTrader",
                            icon = "fas fa-store",
                            label = "Trade with "..trader.name,
                            trader = traderName
                        }
                    },
                    distance = 2.5
                }
            )
        end
        return
    end

    -- Optional: ox_target
    if Config.UseTarget and GetResourceState('ox_target') == 'started' then
        for traderName, trader in pairs(Traders) do
            exports.ox_target:addBoxZone({
                coords = vector3(trader.location.x, trader.location.y, trader.location.z),
                size = vector3(1.5, 1.5, 2),
                rotation = trader.location.w,
                options = {
                    {
                        name = traderName.."_trader",
                        icon = 'fas fa-store',
                        label = 'Trade with '..trader.name,
                        onSelect = function()
                            TriggerEvent('tarkov-traders:client:openTrader', traderName)
                        end
                    }
                }
            })
        end
        return
    end

    -- Default: DrawText + E key (no target dependency); only closest trader gets the prompt so each ped = one menu
    CreateThread(function()
        while true do
            local sleep = 500
            local playerPed = PlayerPedId()
            local playerCoords = GetEntityCoords(playerPed)
            local closestName, closestDist, closestTrader = nil, 999999.0, nil

            for traderName, trader in pairs(Traders) do
                local dist = #(playerCoords - vector3(trader.location.x, trader.location.y, trader.location.z))
                if dist < 2.5 and dist < closestDist then
                    closestDist = dist
                    closestName = traderName
                    closestTrader = trader
                end
            end

            if closestName and closestTrader then
                sleep = 0
                -- Draw text above ped head if ped exists, else above location
                local drawCoords
                local ped = GetTraderPed and GetTraderPed(closestName)
                if ped and DoesEntityExist(ped) then
                    drawCoords = GetPedBoneCoords(ped, 0x60F1, 0.0, 0.0, 0.0) -- SKEL_Spine3 = middle of body/chest
                else
                    drawCoords = vector3(closestTrader.location.x, closestTrader.location.y, closestTrader.location.z + 0.9)
                end
                DrawText3D(drawCoords, "Press [E] to trade with " .. closestTrader.name)
                if IsControlJustReleased(0, 38) then -- E key
                    TriggerEvent('tarkov-traders:client:openTrader', closestName)
                end
            end
            Wait(sleep)
        end
    end)
end)