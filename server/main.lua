PlayerData = PlayerData or {}

-- Initialize player data (QB: citizenid, ESX: identifier)
local function onPlayerLoaded(src)
    local citizenid = GetPlayerIdentifier(src)
    if citizenid then
        InitializePlayerData(citizenid)
    end
end

AddEventHandler('QBCore:Server:PlayerLoaded', function(player)
    onPlayerLoaded(player)
end)
AddEventHandler('esx:playerLoaded', function(playerId, xPlayer)
    onPlayerLoaded(playerId)
end)

AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end
    CreatePlayerTradersTableIfNeeded()
    print('^2[GULAG CREATIONS]^7 Traders loaded.')
end)

-- Discord webhook log – Tarkov-style embeds. Set Config.DiscordWebhook to disable.
local EFT_AMBER = 13944523   -- #D4A84B EFT accent
local EFT_GREEN = 4782591   -- #48C96C success/confirm
local EFT_GOLD  = 15105570  -- #E6A82E sell/money
local EFT_BLUE  = 4886754   -- #4A8F72 intel/quest

function SendTraderDiscordLog(logType, payload)
    local url = Config.DiscordWebhook
    if not url or url == '' then return end
    local playerName = payload.playerName or GetPlayerName(payload.source or 0) or 'Unknown'
    local traderName = payload.traderName or '—'
    local title, color, description, fields
    if logType == 'buy' then
        local item = tostring(payload.item or '—')
        local amt = tostring(payload.amount or 0)
        local total = tostring(payload.total or 0)
        local pay = (payload.paymentType or 'cash'):upper()
        title = '▸ TRADE EXECUTED'
        color = EFT_GREEN
        description = string.format('**%s** → `%s`\n```%s × %s │ $%s │ %s```', traderName, item, amt, item, total, pay)
        fields = {
            { name = 'OPERATOR', value = playerName, inline = true },
            { name = 'CONTACT', value = traderName, inline = true },
            { name = 'VALUE', value = '$' .. total, inline = true },
        }
    elseif logType == 'sell' then
        local item = tostring(payload.item or '—')
        local amt = tostring(payload.amount or 0)
        local total = tostring(payload.total or 0)
        title = '▸ LIQUIDATION'
        color = EFT_GOLD
        description = string.format('**%s** accepted `%s`\n```%s × %s │ $%s paid out```', traderName, item, amt, item, total)
        fields = {
            { name = 'OPERATOR', value = playerName, inline = true },
            { name = 'CONTACT', value = traderName, inline = true },
            { name = 'PAYOUT', value = '$' .. total, inline = true },
        }
    elseif logType == 'quest' or logType == 'task' then
        local taskTitle = tostring(payload.questTitle or payload.taskTitle or payload.questId or '—')
        title = '▸ TASK COMPLETE'
        color = EFT_BLUE
        local rewardParts = {}
        if payload.rewardMoney and payload.rewardMoney > 0 then
            table.insert(rewardParts, '$' .. tostring(payload.rewardMoney))
        end
        if payload.rewardRep and payload.rewardRep > 0 then
            table.insert(rewardParts, '+' .. tostring(payload.rewardRep) .. ' rep')
        end
        if payload.rewardItems and payload.rewardItems > 0 then
            table.insert(rewardParts, payload.rewardItems .. ' item(s)')
        end
        local rewardStr = #rewardParts > 0 and table.concat(rewardParts, ' │ ') or '—'
        description = string.format('**%s**\n`%s`\n```REWARDS │ %s```', traderName, taskTitle, rewardStr)
        fields = {
            { name = 'OPERATOR', value = playerName, inline = true },
            { name = 'CONTACT', value = traderName, inline = true },
            { name = 'REWARDS', value = rewardStr, inline = true },
        }
    else
        return
    end
    local embed = {
        author = { name = 'TRADER LOGS' },
        title = title,
        description = description,
        color = color,
        fields = fields,
        footer = { text = 'gulag_ttraders │ GULAG CREATIONS' },
        timestamp = os.date('!%Y-%m-%dT%H:%M:%SZ'),
    }
    PerformHttpRequest(url, function() end, 'POST', json.encode({ username = 'GULAG CREATIONS', embeds = { embed } }), { ['Content-Type'] = 'application/json' })
end

-- Ensure player_traders table exists with full schema (loyalty, rep, spent, completed_quests, etc.)
function CreatePlayerTradersTableIfNeeded()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS player_traders (
            citizenid VARCHAR(64) NOT NULL,
            trader_name VARCHAR(64) NOT NULL,
            loyalty_level INT NOT NULL DEFAULT 1,
            reputation DECIMAL(10,4) NOT NULL DEFAULT 0,
            total_spent INT NOT NULL DEFAULT 0,
            total_sold INT NOT NULL DEFAULT 0,
            unlocked_quests TEXT NULL,
            completed_quests TEXT NULL,
            PRIMARY KEY (citizenid, trader_name)
        )
    ]])
    pcall(function()
        MySQL.query.await('ALTER TABLE player_traders ADD COLUMN unlocked_quests TEXT NULL')
    end)
    pcall(function()
        MySQL.query.await('ALTER TABLE player_traders ADD COLUMN completed_quests TEXT NULL')
    end)
end

-- Default row for one trader (no DB)
local function defaultTraderRow()
    return {
        loyalty_level = 1,
        reputation = 0.0,
        total_spent = 0,
        total_sold = 0,
        unlocked_quests = '[]',
        completed_quests = '[]'
    }
end

-- Initialize player trader data (safe: works even if DB table missing)
function InitializePlayerData(citizenid)
    if not citizenid then return end
    PlayerData[citizenid] = PlayerData[citizenid] or {}
    for traderName, _ in pairs(Traders) do
        if not PlayerData[citizenid][traderName] then
            local ok, result = pcall(function()
                return MySQL.query.await('SELECT * FROM player_traders WHERE citizenid = ? AND trader_name = ?',
                    {citizenid, traderName})
            end)
            if ok and result and #result > 0 then
                local row = result[1]
                -- Normalize numeric fields (MySQL often returns strings)
                row.loyalty_level = tonumber(row.loyalty_level) or 1
                row.reputation = tonumber(row.reputation) or 0
                row.total_spent = tonumber(row.total_spent) or 0
                row.total_sold = tonumber(row.total_sold) or 0
                PlayerData[citizenid][traderName] = row
            else
                PlayerData[citizenid][traderName] = defaultTraderRow()
                pcall(function()
                    MySQL.insert.await('INSERT INTO player_traders (citizenid, trader_name, loyalty_level, reputation, total_spent, total_sold, unlocked_quests, completed_quests) VALUES (?, ?, 1, 0.0, 0, 0, \'[]\', \'[]\')',
                        {citizenid, traderName})
                end)
            end
        end
    end
end

-- Get trader data callback (initializes player on first open if needed)
CreateFrameworkCallback('tarkov-traders:server:getTraderData', function(source, cb, traderName, citizenid)
    if not citizenid or not traderName or not Traders[traderName] then
        cb(nil)
        return
    end
    -- Ensure player has trader data (e.g. joined before resource start or event missed)
    if not PlayerData[citizenid] or not PlayerData[citizenid][traderName] then
        InitializePlayerData(citizenid)
    end
    if not PlayerData[citizenid] or not PlayerData[citizenid][traderName] then
        cb(nil)
        return
    end
    local playerData = PlayerData[citizenid][traderName]
    local playerLoyalty = tonumber(playerData.loyalty_level) or 1
    -- Send all items (max level 4) with loyalty-adjusted prices so UI shows what player actually pays/gets
    local items = GetTraderItems(traderName, 4, playerLoyalty)
    items = GetTraderItemsWithBarter(traderName, 4, items, playerLoyalty)
    local Player = GetPlayer(source)
    local inventory = GetPlayerInventory(Player)

    -- Include trader stats as numbers + current wallet so UI shows $ and spent correctly
    local cash = Player and GetPlayerMoney(Player, 'cash') or 0
    local bank = Player and GetPlayerMoney(Player, 'bank') or 0
    local pd = {
        loyalty_level = tonumber(playerData.loyalty_level) or 1,
        reputation = tonumber(playerData.reputation) or 0,
        total_spent = tonumber(playerData.total_spent) or 0,
        total_sold = tonumber(playerData.total_sold) or 0,
        unlocked_quests = playerData.unlocked_quests or '[]',
        completed_quests = playerData.completed_quests or '[]',
        money = { cash = cash, bank = bank }
    }

    cb({
        playerData = pd,
        items = items,
        inventory = inventory or {}
    })
end)

-- Normalize item name from client (trim, string; NUI may send name or item key)
local function normalizeItemName(itemName)
    if itemName == nil then return '' end
    local s = tostring(itemName):match('^%s*(.-)%s*$') or tostring(itemName)
    return s
end

-- Buy item
RegisterNetEvent('tarkov-traders:server:buyItem', function(traderName, itemName, amount, paymentType)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    itemName = normalizeItemName(itemName)
    amount = tonumber(amount) or 0
    if itemName == '' then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Item not available', 'error')
        return
    end
    if amount < 1 then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Invalid amount', 'error')
        return
    end

    local citizenid = GetPlayerIdentifier(src)
    local playerData = PlayerData[citizenid] and PlayerData[citizenid][traderName]
    if not playerData or not Traders[traderName] then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Trader data not loaded. Try again.', 'error')
        return
    end
    local trader = Traders[traderName]

    -- Get item offer (normalize loyalty_level in case DB returned string); use canonical item name from config
    local loyaltyLevel = tonumber(playerData.loyalty_level) or 1
    local offer = GetItemOffer(traderName, itemName, loyaltyLevel)
    if not offer then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Item not available', 'error')
        return
    end
    local canonicalItem = offer.item_name or itemName

    -- Check stock (by canonical name); ensure DB row exists so we can update
    local stock = GetItemStock(traderName, canonicalItem)
    if not stock and EnsureStockRow then
        EnsureStockRow(traderName, canonicalItem)
        stock = GetItemStock(traderName, canonicalItem)
    end
    if stock then
        local current = tonumber(stock.current_stock) or 0
        if current < amount then
            TriggerClientEvent('tarkov-traders:client:notification', src, 'Insufficient stock', 'error')
            return
        end
    end

    -- Calculate price (loyalty = better buy price for player)
    local totalPrice = math.floor(offer.buy_price * amount * GetLoyaltyBuyMultiplier(loyaltyLevel))

    -- Check payment
    if paymentType == 'cash' then
        if GetPlayerMoney(Player, 'cash') < totalPrice then
            TriggerClientEvent('tarkov-traders:client:notification', src, 'Not enough cash', 'error')
            return
        end
        RemovePlayerMoney(Player, 'cash', totalPrice)
    elseif paymentType == 'barter' then
        if not ProcessBarter(src, traderName, canonicalItem, amount) then
            return
        end
    else
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Invalid payment type', 'error')
        return
    end

    -- Give item (use canonical name so framework gets exact item id)
    AddPlayerItem(Player, canonicalItem, amount)

    -- Update stock in database (stock was ensured above if missing)
    if stock then
        local newStock = math.max(0, (tonumber(stock.current_stock) or 0) - amount)
        UpdateStock(traderName, canonicalItem, newStock)
    end
    
    -- Update player spent and reputation
    if paymentType == 'cash' then
        playerData.total_spent = (tonumber(playerData.total_spent) or 0) + totalPrice
        MySQL.update.await('UPDATE player_traders SET total_spent = ? WHERE citizenid = ? AND trader_name = ?',
            {playerData.total_spent, citizenid, traderName})
    end

    local repGain = (Config.TraderSettings and Config.TraderSettings.ReputationPerPurchase) or 0.001
    if repGain > 0 then
        AddReputation(citizenid, traderName, repGain)
    else
        CheckLoyaltyProgression(citizenid, traderName)
    end

    -- Notify (transaction = bottom center + sound)
    TriggerClientEvent('tarkov-traders:client:notification', src, 'Purchase successful', 'success', true)
    local cash = GetPlayerMoney(Player, 'cash')
    -- Send updated items (with fresh stock and loyalty-adjusted prices)
    local updatedItems = GetTraderItems(traderName, 4, tonumber(playerData.loyalty_level) or 1)
    updatedItems = GetTraderItemsWithBarter(traderName, 4, updatedItems)
    TriggerClientEvent('tarkov-traders:client:updateTraderData', src, traderName, {
        total_spent = tonumber(playerData.total_spent) or 0,
        total_sold = tonumber(playerData.total_sold) or 0,
        reputation = tonumber(playerData.reputation) or 0,
        loyalty_level = tonumber(playerData.loyalty_level) or 1,
        money = { cash = cash, bank = GetPlayerMoney(Player, 'bank') },
        items = updatedItems
    })
    SendTraderDiscordLog('buy', { source = src, playerName = GetPlayerName(src), traderName = trader and trader.name or traderName, item = canonicalItem, amount = amount, total = totalPrice, paymentType = paymentType or 'cash' })
end)

-- Sell item
RegisterNetEvent('tarkov-traders:server:sellItem', function(traderName, itemName, amount)
    local src = source
    local Player = GetPlayer(src)
    if not Player then return end

    amount = tonumber(amount) or 0
    if amount < 1 then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Invalid amount', 'error')
        return
    end

    local citizenid = GetPlayerIdentifier(src)
    local playerData = PlayerData[citizenid] and PlayerData[citizenid][traderName]
    if not playerData or not Traders[traderName] then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Trader data not loaded. Try again.', 'error')
        return
    end

    -- Check if player has item
    local item = GetPlayerItem(Player, itemName)
    if not item or item.amount < amount then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Not enough items', 'error')
        return
    end
    
    -- Get sell price (normalize loyalty_level in case DB returned string)
    local loyaltyLevel = tonumber(playerData.loyalty_level) or 1
    local offer = GetItemOffer(traderName, itemName, loyaltyLevel)
    if not offer or offer.sell_price <= 0 then
        TriggerClientEvent('tarkov-traders:client:notification', src, 'Cannot sell this item', 'error')
        return
    end
    
    -- Loyalty = better sell price for player
    local totalPrice = math.floor(offer.sell_price * amount * GetLoyaltySellMultiplier(loyaltyLevel))

    -- Remove item
    RemovePlayerItem(Player, itemName, amount)
    
    -- Add money
    AddPlayerMoney(Player, 'cash', totalPrice)
    
    -- Update sold amount
    playerData.total_sold = (tonumber(playerData.total_sold) or 0) + totalPrice
    MySQL.update.await('UPDATE player_traders SET total_sold = ? WHERE citizenid = ? AND trader_name = ?',
        {playerData.total_sold, citizenid, traderName})

    local repGain = (Config.TraderSettings and Config.TraderSettings.ReputationPerSale) or 0.0005
    if repGain > 0 then
        AddReputation(citizenid, traderName, repGain)
    end

    -- Notify (transaction = bottom center + sound)
    TriggerClientEvent('tarkov-traders:client:notification', src, 'Sold for $'..totalPrice, 'success', true)
    TriggerClientEvent('tarkov-traders:client:updateTraderData', src, traderName, {
        total_spent = tonumber(playerData.total_spent) or 0,
        total_sold = tonumber(playerData.total_sold) or 0,
        reputation = tonumber(playerData.reputation) or 0,
        loyalty_level = tonumber(playerData.loyalty_level) or 1,
        money = { cash = GetPlayerMoney(Player, 'cash'), bank = GetPlayerMoney(Player, 'bank') }
    })
    local trader = Traders[traderName]
    SendTraderDiscordLog('sell', { source = src, playerName = GetPlayerName(src), traderName = trader and trader.name or traderName, item = itemName, amount = amount, total = totalPrice })
end)

-- Loyalty price modifiers (higher loyalty = better prices for player)
function GetLoyaltyBuyMultiplier(level)
    local L = Config and Config.LoyaltyPriceModifiers and Config.LoyaltyPriceModifiers.buyMultiplier
    if not L then return 1.0 end
    level = math.max(1, math.min(4, tonumber(level) or 1))
    return L[level] or 1.0
end

function GetLoyaltySellMultiplier(level)
    local L = Config and Config.LoyaltyPriceModifiers and Config.LoyaltyPriceModifiers.sellMultiplier
    if not L then return 1.0 end
    level = math.max(1, math.min(4, tonumber(level) or 1))
    return L[level] or 1.0
end

-- Helper functions (loyaltyLevel = max level to include; use 4 to get all items for UI)
-- playerLoyaltyLevel = optional; when set, buyPrice/sellPrice are adjusted by loyalty (higher = better prices)
-- Stock values come from DB (trader_stock) when available, else config
function GetTraderItems(traderName, loyaltyLevel, playerLoyaltyLevel)
    local items = {}
    local trader = Traders[traderName]
    if not trader or not trader.defaultItems then return items end
    loyaltyLevel = tonumber(loyaltyLevel) or 4
    playerLoyaltyLevel = tonumber(playerLoyaltyLevel) or 1
    local buyMult = GetLoyaltyBuyMultiplier(playerLoyaltyLevel)
    local sellMult = GetLoyaltySellMultiplier(playerLoyaltyLevel)

    local stockMap = GetAllTraderStock and GetAllTraderStock(traderName) or {}

    for _, item in ipairs(trader.defaultItems) do
        if (tonumber(item.loyaltyLevel) or 1) <= loyaltyLevel then
            local dbStock = stockMap[item.item]
            local current = (dbStock and dbStock.current_stock) or (item.stock and item.stock.current) or 0
            local maxS = (dbStock and dbStock.max_stock) or (item.stock and item.stock.max) or 0
            local buyPrice = math.max(1, math.floor((item.buyPrice or 0) * buyMult))
            local sellPrice = math.max(0, math.floor((item.sellPrice or 0) * sellMult))
            table.insert(items, {
                name = item.item,
                item = item.item,
                buyPrice = buyPrice,
                sellPrice = sellPrice,
                loyaltyLevel = item.loyaltyLevel,
                stock = current,
                maxStock = maxS,
                category = item.category or 'general'
            })
        end
    end

    return items
end

-- Merge barter deals into items list for UI (barter tab + level lock)
function GetTraderItemsWithBarter(traderName, loyaltyLevel, items, playerLoyaltyLevel)
    items = items or {}
    local trader = Traders[traderName]
    if not trader or not trader.barterItems then return items end
    loyaltyLevel = tonumber(loyaltyLevel) or 4

    for _, barter in ipairs(trader.barterItems) do
        if (tonumber(barter.loyaltyLevel) or 1) <= loyaltyLevel then
            local reqs = {}
            for _, r in ipairs(barter.requires or {}) do
                table.insert(reqs, { item = r.item, amount = r.amount })
            end
            table.insert(items, {
                name = barter.item,
                buyPrice = 0,
                sellPrice = 0,
                loyaltyLevel = barter.loyaltyLevel,
                stock = barter.stock and barter.stock.current or 0,
                maxStock = barter.stock and barter.stock.max or 0,
                isBarter = true,
                barterRequirements = reqs
            })
        end
    end

    return items
end

-- Returns offer with canonical item name from config (case-insensitive + trim so NUI/framework names match)
function GetItemOffer(traderName, itemName, loyaltyLevel)
    local trader = Traders[traderName]
    if not trader or not trader.defaultItems then return nil end

    local loyalty = tonumber(loyaltyLevel) or 1
    local want = (tostring(itemName or ''):match('^%s*(.-)%s*$') or tostring(itemName or '')):lower()
    if want == '' then return nil end

    for _, item in ipairs(trader.defaultItems) do
        local raw = tostring(item.item or '')
        local configName = (raw:match('^%s*(.-)%s*$') or raw):lower()
        if configName == want and (tonumber(item.loyaltyLevel) or 1) <= loyalty then
            return {
                item_name = item.item,
                buy_price = item.buyPrice,
                sell_price = item.sellPrice,
                loyalty_level = item.loyaltyLevel
            }
        end
    end

    return nil
end

function CheckLoyaltyProgression(citizenid, traderName)
    local playerData = PlayerData[citizenid][traderName]
    local trader = Traders[traderName]
    if not playerData or not trader or not trader.loyaltyLevels then return end

    local rep = tonumber(playerData.reputation) or 0
    local spent = tonumber(playerData.total_spent) or 0
    local currentLevel = tonumber(playerData.loyalty_level) or 1

    for level = 4, 1, -1 do
        local req = trader.loyaltyLevels[level]
        if not req then goto continue end

        if rep >= req.repRequired and spent >= req.spentRequired then
            if currentLevel < level then
                playerData.loyalty_level = level
                MySQL.update.await('UPDATE player_traders SET loyalty_level = ? WHERE citizenid = ? AND trader_name = ?',
                    {level, citizenid, traderName})

                local src = GetSourceFromIdentifier(citizenid)
                if src then
                    TriggerClientEvent('tarkov-traders:client:notification', src,
                        trader.name..' loyalty level increased to '..level, 'success')
                end
            end
            break
        end
        ::continue::
    end
end