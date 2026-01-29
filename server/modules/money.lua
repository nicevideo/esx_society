--[[
    ESX Society - Money Module
    Withdrawal and deposit management for societies
]]

-- Native function caching
local TriggerClientEvent = TriggerClientEvent
local TriggerEvent = TriggerEvent
local type = type
local tonumber = tonumber
local math_floor = math.floor

-- Validate a money amount
local function IsValidAmount(amount, maxLimit)
    if type(amount) ~= 'number' then return false end
    if amount <= 0 then return false end
    if amount > maxLimit then return false end
    if amount ~= amount then return false end -- NaN check
    if amount ~= math_floor(amount) then return false end -- Integer check
    return true
end

-- Event: Withdraw money from society
RegisterServerEvent('esx_society:sv_withdrawMoney')
AddEventHandler('esx_society:sv_withdrawMoney', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Validate arguments
    if type(args) ~= 'table' then return end
    if type(args.society) ~= 'string' then return end

    local societyName = args.society
    local amount = tonumber(args.amount)
    if not IsValidAmount(amount, Config.MaxWithdraw) then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid amount')
        return
    end

    -- Check permissions
    local canPerform, errorMsg = CanPerformAction(xPlayer, societyName, Actions.WITHDRAW)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    -- Get the society
    local society = GetSociety(societyName)
    if not society then
        TriggerClientEvent('esx:showNotification', _src, 'Society not found')
        return
    end

    -- Perform withdrawal via addon account
    TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
        if not account then
            TriggerClientEvent('esx:showNotification', _src, 'Society account not found')
            return
        end

        if account.money < amount then
            TriggerClientEvent('esx:showNotification', _src, 'Insufficient funds in treasury')
            return
        end

        account.removeMoney(amount)
        xPlayer.addMoney(amount)
        TriggerClientEvent('esx:showNotification', _src, 'You withdrew $' .. amount)

        LogAction('WITHDRAW', _src, {
            society = societyName,
            amount = amount,
            newBalance = account.money
        })
    end)
end)

-- Event: Deposit money into society
RegisterServerEvent('esx_society:sv_depositMoney')
AddEventHandler('esx_society:sv_depositMoney', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Validate arguments
    if type(args) ~= 'table' then return end
    if type(args.society) ~= 'string' then return end

    local societyName = args.society
    local amount = tonumber(args.amount)
    if not IsValidAmount(amount, Config.MaxDeposit) then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid amount')
        return
    end

    -- Check permissions
    local canPerform, errorMsg = CanPerformAction(xPlayer, societyName, Actions.DEPOSIT)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    -- Check that the player has enough money
    if xPlayer.getMoney() < amount then
        TriggerClientEvent('esx:showNotification', _src, 'You don\'t have enough money')
        return
    end

    -- Get the society
    local society = GetSociety(societyName)
    if not society then
        TriggerClientEvent('esx:showNotification', _src, 'Society not found')
        return
    end

    -- Perform deposit via addon account
    TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
        if not account then
            TriggerClientEvent('esx:showNotification', _src, 'Society account not found')
            return
        end

        xPlayer.removeMoney(amount)
        account.addMoney(amount)
        TriggerClientEvent('esx:showNotification', _src, 'You deposited $' .. amount)

        LogAction('DEPOSIT', _src, {
            society = societyName,
            amount = amount,
            newBalance = account.money
        })
    end)
end)
