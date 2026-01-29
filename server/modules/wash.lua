--[[
    ESX Society - Money Washing Module
    Money laundering system with CRON processing
]]

-- Native function caching
local TriggerClientEvent = TriggerClientEvent
local TriggerEvent = TriggerEvent
local CreateThread = CreateThread
local Wait = Wait
local type = type
local tonumber = tonumber
local math_floor = math.floor
local os_date = os.date
local table_insert = table.insert

-- Validate a money amount
local function IsValidWashAmount(amount)
    if type(amount) ~= 'number' then return false end
    if amount <= 0 then return false end
    if amount ~= amount then return false end -- NaN check
    if amount ~= math_floor(amount) then return false end -- Integer check
    return true
end

-- Event: Launder dirty money
RegisterServerEvent('esx_society:sv_washMoney')
AddEventHandler('esx_society:sv_washMoney', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Validate arguments
    if type(args) ~= 'table' then return end
    if type(args.society) ~= 'string' then return end

    local societyName = args.society
    local amount = tonumber(args.amount)
    if not IsValidWashAmount(amount) then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid amount')
        return
    end

    -- Check permissions
    local canPerform, errorMsg = CanPerformAction(xPlayer, societyName, Actions.WASH)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    -- Check available dirty money
    local blackMoneyAccount = xPlayer.getAccount('black_money')
    if not blackMoneyAccount or blackMoneyAccount.money < amount then
        TriggerClientEvent('esx:showNotification', _src, 'Insufficient dirty money')
        return
    end

    -- Remove dirty money
    xPlayer.removeAccountMoney('black_money', amount, 'Money laundering')

    -- Insert into DB for CRON processing
    MySQL.insert('INSERT INTO society_moneywash (identifier, society, amount) VALUES (?, ?, ?)', {
        xPlayer.identifier,
        societyName,
        amount
    }, function(insertId)
        if insertId then
            TriggerClientEvent('esx:showNotification', _src, 'Money being laundered: $' .. amount)

            LogAction('WASH_INIT', _src, {
                society = societyName,
                amount = amount
            })
        else
            -- Refund on DB error
            xPlayer.addAccountMoney('black_money', amount, 'Laundering error')
            TriggerClientEvent('esx:showNotification', _src, 'Error during money laundering')
        end
    end)
end)

-- CRON: Automatic money laundering processing
local function ProcessMoneyWash()
    MySQL.query('SELECT * FROM society_moneywash', {}, function(result)
        if not result or #result == 0 then return end

        local processedIds = {}
        local s_result = #result

        for i = 1, s_result do
            local row = result[i]
            local society = GetSociety(row.society)

            if society then
                local cleanAmount = math_floor(row.amount * (1 - (Config.WashPercentage / 100)))

                -- Add clean money to the society
                TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
                    if account then account.addMoney(cleanAmount) end
                end)

                -- Notify the player if online
                local xPlayer = ESX.GetPlayerFromIdentifier(row.identifier)
                if xPlayer then TriggerClientEvent('esx:showNotification', xPlayer.source, 'Laundering complete: $' .. cleanAmount .. ' added to treasury') end

                LogAction('WASH_COMPLETE', nil, {
                    identifier = row.identifier,
                    society = row.society,
                    originalAmount = row.amount,
                    cleanAmount = cleanAmount
                })

                table_insert(processedIds, row.id)
            end
        end

        -- Only delete processed entries
        if #processedIds > 0 then
            local placeholders = {}
            for i = 1, #processedIds do
                placeholders[i] = '?'
            end
            MySQL.update('DELETE FROM society_moneywash WHERE id IN (' .. table.concat(placeholders, ',') .. ')', processedIds)
        end
    end)
end

-- CRON thread for money laundering
CreateThread(function()
    while ESX == nil do Wait(500) end

    local currentHour, currentMinute
    local lastProcessDay = -1

    while true do Wait(60000) -- Check every minute
        currentHour = tonumber(os_date('%H'))
        currentMinute = tonumber(os_date('%M'))

        -- Check if it's CRON time
        if currentHour == Config.WashCronHour and currentMinute == 0 then
            local today = tonumber(os_date('%j'))

            -- Only process once per day
            if lastProcessDay ~= today then
                lastProcessDay = today
                ProcessMoneyWash()

                LogAction('WASH_CRON', nil, {
                    hour = currentHour,
                    minute = currentMinute
                })
            end
        end
    end
end)

-- Export to force processing (admin)
_G.ForceProcessMoneyWash = ProcessMoneyWash
