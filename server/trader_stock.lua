-- Create trader_stock table if it doesn't exist
local function CreateTraderStockTableIfNeeded()
    MySQL.query.await([[
        CREATE TABLE IF NOT EXISTS trader_stock (
            id INT AUTO_INCREMENT PRIMARY KEY,
            trader_name VARCHAR(64) NOT NULL,
            item_name VARCHAR(64) NOT NULL,
            current_stock INT NOT NULL DEFAULT 0,
            max_stock INT NOT NULL DEFAULT 0,
            restock_interval INT NOT NULL DEFAULT 3600,
            restock_amount INT NOT NULL DEFAULT 1,
            last_restock DATETIME NULL,
            loyalty_required INT NOT NULL DEFAULT 1,
            is_barter TINYINT NOT NULL DEFAULT 0,
            barter_items TEXT NULL,
            UNIQUE KEY uq_trader_item (trader_name, item_name)
        )
    ]])
end

-- Initialize stock on resource start
AddEventHandler('onResourceStart', function(resourceName)
    if GetCurrentResourceName() ~= resourceName then return end

    CreateTraderStockTableIfNeeded()
    InitializeTraderStock()
    StartRestockTimer()
end)

-- Initialize trader stock in database
function InitializeTraderStock()
    for traderName, trader in pairs(Traders) do
        -- Regular items
        for _, item in ipairs(trader.defaultItems) do
            local stock = item.stock
            if not stock or type(stock) ~= 'table' then stock = { current = 0, max = 0, restock = 3600 } end
            local exists = MySQL.query.await('SELECT id FROM trader_stock WHERE trader_name = ? AND item_name = ?',
                {traderName, item.item})

            if not exists or #exists == 0 then
                MySQL.insert.await([[
                    INSERT INTO trader_stock 
                    (trader_name, item_name, current_stock, max_stock, restock_interval, restock_amount, loyalty_required)
                    VALUES (?, ?, ?, ?, ?, ?, ?)
                ]], {
                    traderName,
                    item.item,
                    stock.current or 0,
                    stock.max or 0,
                    stock.restock or 3600,
                    1,
                    item.loyaltyLevel or 1
                })
            end
        end
        
        -- Barter items
        for _, item in ipairs(trader.barterItems or {}) do
            local stock = item.stock
            if not stock or type(stock) ~= 'table' then stock = { current = 0, max = 0, restock = 10800 } end
            local exists = MySQL.query.await('SELECT id FROM trader_stock WHERE trader_name = ? AND item_name = ?',
                {traderName, item.item})

            if not exists or #exists == 0 then
                MySQL.insert.await([[
                    INSERT INTO trader_stock 
                    (trader_name, item_name, current_stock, max_stock, restock_interval, is_barter, barter_items, loyalty_required)
                    VALUES (?, ?, ?, ?, ?, 1, ?, ?)
                ]], {
                    traderName,
                    item.item,
                    stock.current or 0,
                    stock.max or 0,
                    stock.restock or 10800,
                    json.encode(item.requires or {}),
                    item.loyaltyLevel or 1
                })
            end
        end
    end
end

-- Restock timer
function StartRestockTimer()
    CreateThread(function()
        while true do
            local interval = (Config and Config.TraderSettings and Config.TraderSettings.RestockInterval) or 3600
            Wait(interval * 1000)
            RestockAllTraders()
        end
    end)
end

-- Restock all traders
function RestockAllTraders()
    MySQL.update.await([[
        UPDATE trader_stock 
        SET current_stock = LEAST(current_stock + restock_amount, max_stock),
            last_restock = NOW()
        WHERE current_stock < max_stock 
        AND (last_restock IS NULL OR TIMESTAMPDIFF(SECOND, last_restock, NOW()) >= restock_interval)
    ]])
    
    if Config and Config.TraderSettings and Config.TraderSettings.DebugMode then
        print('[Tarkov Traders] Stock restocked')
    end
end

-- Get all stock for a trader as map: [item_name] = { current_stock, max_stock }
function GetAllTraderStock(traderName)
    local result = MySQL.query.await('SELECT item_name, current_stock, max_stock FROM trader_stock WHERE trader_name = ?',
        {traderName})
    local map = {}
    if result then
        for _, row in ipairs(result) do
            local name = row.item_name
            if name then
                map[name] = {
                    current_stock = tonumber(row.current_stock) or 0,
                    max_stock = tonumber(row.max_stock) or 0
                }
            end
        end
    end
    return map
end

-- Ensure a stock row exists; if not, insert from config. Returns current row or nil on error.
function EnsureStockRow(traderName, itemName)
    local trader = Traders[traderName]
    if not trader then return nil end
    for _, item in ipairs(trader.defaultItems or {}) do
        if (tostring(item.item or ''):lower()) == (tostring(itemName or ''):lower()) then
            local stock = item.stock
            if not stock or type(stock) ~= 'table' then stock = { current = 0, max = 0, restock = 3600 } end
            MySQL.insert.await([[
                INSERT INTO trader_stock (trader_name, item_name, current_stock, max_stock, restock_interval, restock_amount, loyalty_required)
                VALUES (?, ?, ?, ?, ?, 1, ?)
                ON DUPLICATE KEY UPDATE trader_name = trader_name
            ]], {
                traderName,
                item.item,
                stock.current or 0,
                stock.max or 0,
                stock.restock or 3600,
                item.loyaltyLevel or 1
            })
            return GetItemStock(traderName, item.item)
        end
    end
    return nil
end

-- Get current stock
function GetCurrentStock(traderName, itemName)
    local result = MySQL.query.await('SELECT current_stock, max_stock FROM trader_stock WHERE trader_name = ? AND item_name = ?',
        {traderName, itemName})

    if result and #result > 0 then
        return result[1]
    end

    return {current_stock = 0, max_stock = 0}
end

-- Update stock after purchase
function UpdateItemStock(traderName, itemName, amount)
    MySQL.update.await([[
        UPDATE trader_stock 
        SET current_stock = GREATEST(0, current_stock - ?)
        WHERE trader_name = ? AND item_name = ?
    ]], {amount, traderName, itemName})
end

-- Check if item is in stock
function IsItemInStock(traderName, itemName, amount)
    local stock = GetCurrentStock(traderName, itemName)
    return stock.current_stock >= amount
end

-- Get all trader stock
CreateFrameworkCallback('tarkov-traders:server:getAllStock', function(source, cb, traderName)
    local result = MySQL.query.await('SELECT * FROM trader_stock WHERE trader_name = ?', {traderName})
    cb(result or {})
end)