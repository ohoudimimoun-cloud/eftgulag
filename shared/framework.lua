-- Framework auto-detection and bridge for ESX and QBCore
-- Uses citizenid column for both: QB = citizenid, ESX = identifier

Framework = nil
FrameworkName = nil

local QB_RESOURCES = { 'qb-core', 'qbx_core', 'qbcore', 'qb_core' }
local ESX_RESOURCE = 'es_extended'

local function GetFrameworkResource(fwName)
    if Config.FrameworkResource and Config.FrameworkResource ~= '' then
        return Config.FrameworkResource
    end
    if fwName == 'qb-core' then
        for _, name in ipairs(QB_RESOURCES) do
            if GetResourceState(name) == 'started' then return name end
        end
        return QB_RESOURCES[1]
    end
    return ESX_RESOURCE
end

local function DetectFramework()
    if Config.Framework then
        return Config.Framework
    end
    for _, name in ipairs(QB_RESOURCES) do
        if GetResourceState(name) == 'started' then
            return 'qb-core'
        end
    end
    if GetResourceState(ESX_RESOURCE) == 'started' then
        return 'esx'
    end
    return 'qb-core'
end

FrameworkName = DetectFramework()
local frameworkResource = GetFrameworkResource(FrameworkName)

local function TryGetQBCore()
    local exportNames = { 'GetCoreObject', 'GetSharedObject', 'GetCore', 'SharedObject' }
    if Config.FrameworkExport and Config.FrameworkExport ~= '' then
        exportNames = { Config.FrameworkExport }
    end
    local resourcesToTry = { frameworkResource }
    for _, r in ipairs(QB_RESOURCES) do
        if GetResourceState(r) == 'started' then
            resourcesToTry[#resourcesToTry + 1] = r
        end
    end
    for _, res in ipairs(resourcesToTry) do
        local ex = exports[res]
        if not ex then goto nextres end
        for _, exportName in ipairs(exportNames) do
            if ex[exportName] then
                local ok, obj = pcall(function()
                    return ex[exportName](ex)
                end)
                if ok and obj then return obj end
            end
        end
        ::nextres::
    end
    return nil
end

local function TryGetESX()
    local res = GetResourceState('es_extended') == 'started' and 'es_extended' or ESX_RESOURCE
    local ok, obj = pcall(function()
        return exports[res]:getSharedObject()
    end)
    if ok and obj then return obj end
    ok, obj = pcall(function()
        return exports[res]:GetSharedObject()
    end)
    if ok and obj then return obj end
    return nil
end

local function LoadFramework()
    if FrameworkName == 'qb-core' then
        Framework = TryGetQBCore()
    elseif FrameworkName == 'esx' then
        Framework = TryGetESX()
    end
end

-- Load immediately
LoadFramework()

-- Retry for a few seconds (in case this resource starts before the framework)
if not Framework then
    CreateThread(function()
        for i = 1, 20 do
            Wait(500)
            LoadFramework()
            if Framework then
                print('^2[gulag_ttraders] Framework loaded after retry.^0')
                break
            end
        end
        if not Framework then
            print('^1[gulag_ttraders] No framework found. Set Config.Framework = "qb-core" or "esx" and Config.FrameworkResource = "your_resource_name" in config.lua^0')
        end
    end)
end

-- Server-only: get player unique id (citizenid for QB, identifier for ESX)
function GetPlayerIdentifier(src)
    if not Framework then return nil end
    if FrameworkName == 'qb-core' then
        local Player = Framework.Functions.GetPlayer(src)
        return Player and Player.PlayerData.citizenid or nil
    elseif FrameworkName == 'esx' then
        local xPlayer = Framework.GetPlayerFromId(src)
        return xPlayer and xPlayer.identifier or nil
    end
    return nil
end

-- Server-only: get player object
function GetPlayer(src)
    if not Framework then return nil end
    if FrameworkName == 'qb-core' then
        return Framework.Functions.GetPlayer(src)
    elseif FrameworkName == 'esx' then
        return Framework.GetPlayerFromId(src)
    end
    return nil
end

-- Server: get money (account type: 'cash', 'bank' for QB; 'money', 'bank' for ESX)
function GetPlayerMoney(Player, accountType)
    if not Player then return 0 end
    if FrameworkName == 'qb-core' then
        return Player.Functions.GetMoney(accountType or 'cash') or 0
    elseif FrameworkName == 'esx' then
        local acc = accountType == 'bank' and 'bank' or 'money'
        return Player.getAccount(acc).money or 0
    end
    return 0
end

-- Server: add money
function AddPlayerMoney(Player, accountType, amount)
    if not Player then return end
    if FrameworkName == 'qb-core' then
        Player.Functions.AddMoney(accountType or 'cash', amount)
    elseif FrameworkName == 'esx' then
        local acc = accountType == 'bank' and 'bank' or 'money'
        Player.addAccountMoney(acc, amount)
    end
end

-- Server: remove money
function RemovePlayerMoney(Player, accountType, amount)
    if not Player then return end
    if FrameworkName == 'qb-core' then
        Player.Functions.RemoveMoney(accountType or 'cash', amount)
    elseif FrameworkName == 'esx' then
        local acc = accountType == 'bank' and 'bank' or 'money'
        Player.removeAccountMoney(acc, amount)
    end
end

-- Server: get item by name
function GetPlayerItem(Player, itemName)
    if not Player then return nil end
    if FrameworkName == 'qb-core' then
        return Player.Functions.GetItemByName(itemName)
    elseif FrameworkName == 'esx' then
        local item = Player.getInventoryItem(itemName)
        return item and item.count and item.count > 0 and { name = itemName, amount = item.count, label = item.label } or nil
    end
    return nil
end

-- Server: add item
function AddPlayerItem(Player, itemName, amount)
    if not Player then return false end
    if FrameworkName == 'qb-core' then
        Player.Functions.AddItem(itemName, amount)
        return true
    elseif FrameworkName == 'esx' then
        Player.addInventoryItem(itemName, amount)
        return true
    end
    return false
end

-- Server: remove item
function RemovePlayerItem(Player, itemName, amount)
    if not Player then return false end
    if FrameworkName == 'qb-core' then
        Player.Functions.RemoveItem(itemName, amount)
        return true
    elseif FrameworkName == 'esx' then
        Player.removeInventoryItem(itemName, amount)
        return true
    end
    return false
end

-- Server: get full inventory for UI
function GetPlayerInventory(Player)
    if not Player then return {} end
    if FrameworkName == 'qb-core' then
        local inv = {}
        for _, item in pairs(Player.PlayerData.items or {}) do
            table.insert(inv, {
                name = item.name,
                amount = item.amount,
                label = item.label,
                weight = item.weight
            })
        end
        return inv
    elseif FrameworkName == 'esx' then
        local inv = {}
        for _, item in pairs(Player.getInventory(true) or {}) do
            if item.count and item.count > 0 then
                table.insert(inv, {
                    name = item.name,
                    amount = item.count,
                    label = item.label,
                    weight = item.weight or 0
                })
            end
        end
        return inv
    end
    return {}
end

-- Server: create callback (wrapper)
function CreateFrameworkCallback(name, cb)
    if FrameworkName == 'qb-core' then
        Framework.Functions.CreateCallback(name, cb)
    elseif FrameworkName == 'esx' then
        Framework.RegisterServerCallback(name, cb)
    end
end

-- Server: get source from citizenid/identifier
function GetSourceFromIdentifier(citizenid)
    if not Framework or not citizenid then return nil end
    if FrameworkName == 'qb-core' then
        local players = Framework.Functions.GetPlayers()
        for _, src in ipairs(players) do
            local Player = Framework.Functions.GetPlayer(src)
            if Player and Player.PlayerData.citizenid == citizenid then
                return src
            end
        end
    elseif FrameworkName == 'esx' then
        local players = Framework.GetExtendedPlayers()
        for _, xPlayer in ipairs(players) do
            if xPlayer.identifier == citizenid then
                return xPlayer.source
            end
        end
    end
    return nil
end

-- Server: get source from player object (ESX returns source in xPlayer.source)
function GetPlayerSource(Player)
    if not Player then return nil end
    if FrameworkName == 'qb-core' then
        return Player.PlayerData.source
    elseif FrameworkName == 'esx' then
        return Player.source
    end
    return nil
end

-- ========== CLIENT-ONLY (no-op on server) ==========
if not IsDuplicityVersion() then
    -- Client: get player data for UI (citizenid, money)
    function GetClientPlayerData()
        if not Framework then return nil end
        if FrameworkName == 'qb-core' then
            local data = Framework.Functions.GetPlayerData()
            if not data then return nil end
            return {
                citizenid = data.citizenid,
                money = data.money or {},
                metadata = data.metadata or {}
            }
        elseif FrameworkName == 'esx' then
            local data = Framework.GetPlayerData()
            if not data or not data.identifier then return nil end
            return {
                citizenid = data.identifier,
                money = { cash = data.money or 0, bank = (data.accounts and data.accounts.bank and data.accounts.bank.money) or 0 },
                metadata = {}
            }
        end
        return nil
    end

    -- Client: trigger server callback
    function TriggerFrameworkCallback(name, cb, ...)
        if not Framework then if cb then cb(nil) end return end
        if FrameworkName == 'qb-core' then
            Framework.Functions.TriggerCallback(name, cb, ...)
        elseif FrameworkName == 'esx' then
            Framework.TriggerServerCallback(name, cb, ...)
        else
            if cb then cb(nil) end
        end
    end

    -- Client: show notification
    function FrameworkNotify(message, type, duration)
        if not message then return end
        if Framework then
            if FrameworkName == 'qb-core' then
                Framework.Functions.Notify(message, type or 'primary', duration or 5000)
            elseif FrameworkName == 'esx' then
                Framework.ShowNotification(message)
            end
        end
    end
end
