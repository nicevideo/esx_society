--[[
    ESX Society - Main Server
    Core server functionality: society registration, callbacks
]]

-- Native function caching
local CreateThread = CreateThread
local Wait = Wait
local TriggerEvent = TriggerEvent
local TriggerClientEvent = TriggerClientEvent
local GetPlayerName = GetPlayerName
local pairs = pairs
local tostring = tostring
local table_insert = table.insert
local table_sort = table.sort
local table_remove = table.remove
local json_decode = json.decode
local json_encode = json.encode

-- Wait for ESX
while ESX == nil do Wait(500) end

-- ESX jobs cache
local Jobs = setmetatable({}, {
    __index = function(_, key)
        return ESX.GetJobs()[key]
    end
})

-- Societies registry
local RegisteredSocieties = {}
local SocietiesByName = {}

--------------------------------------------------------------------------------
-- UTILITY FUNCTIONS
--------------------------------------------------------------------------------

-- Get a society by name
function GetSociety(name)
    return SocietiesByName[name]
end
exports('GetSociety', GetSociety)
_G.GetSociety = GetSociety

-- Register a new society
local function RegisterSociety(name, label, account, datastore, inventory, data)
    if SocietiesByName[name] then
        print(('[^3WARNING^7] Society already registered: ^5%s^7'):format(name))
        return
    end

    local society = {
        name = name,
        label = label,
        account = account,
        datastore = datastore,
        inventory = inventory,
        data = data
    }

    SocietiesByName[name] = society
    table_insert(RegisteredSocieties, society)

    LogAction('SOCIETY_REGISTERED', nil, {
        name = name,
        label = label
    })
end
AddEventHandler('esx_society:registerSociety', RegisterSociety)
exports('registerSociety', RegisterSociety)

-- Get all societies
AddEventHandler('esx_society:getSocieties', function(cb)
    cb(RegisteredSocieties)
end)

-- Get a specific society
AddEventHandler('esx_society:getSociety', function(name, cb)
    cb(GetSociety(name))
end)

--------------------------------------------------------------------------------
-- SERVER CALLBACKS
--------------------------------------------------------------------------------

-- Callback: Get society money
ESX.RegisterServerCallback('esx_society:getSocietyMoney', function(source, cb, societyName)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return cb(0) end

    -- Check permissions
    local canPerform, _ = CanPerformAction(xPlayer, societyName, Actions.GET_MONEY)
    if not canPerform then return cb(0) end

    local society = GetSociety(societyName)
    if not society then return cb(0) end

    TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
        cb(account and account.money or 0)
    end)
end)

-- Callback: Get employee list
ESX.RegisterServerCallback('esx_society:getEmployees', function(source, cb, societyName)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return cb({}) end

    -- Check permissions
    local canPerform, _ = CanPerformAction(xPlayer, societyName, Actions.GET_EMPLOYEES)
    if not canPerform then return cb({}) end

    local employees = {}

    -- First, online players
    local xPlayers = ESX.GetExtendedPlayers('job', societyName)
    local s_players = #xPlayers
    local xOnlinePlayer, name, job

    for i = 1, s_players do
        xOnlinePlayer = xPlayers[i]
        name = xOnlinePlayer.getName()

        -- Use ESX Identity if available
        if Config.EnableESXIdentity and name == GetPlayerName(xOnlinePlayer.source) then
            local firstName = xOnlinePlayer.get('firstName')
            local lastName = xOnlinePlayer.get('lastName')
            if firstName and lastName then name = firstName .. ' ' .. lastName end
        end

        job = xOnlinePlayer.getJob()

        table_insert(employees, {
            name = name,
            identifier = xOnlinePlayer.identifier,
            online = true,
            job = {
                name = societyName,
                label = job.label,
                grade = job.grade,
                grade_name = job.grade_name,
                grade_label = job.grade_label
            }
        })
    end

    -- Then offline players from DB
    local query = 'SELECT identifier, job_grade FROM users WHERE job = ? ORDER BY job_grade DESC'
    if Config.EnableESXIdentity then query = 'SELECT identifier, job_grade, firstname, lastname FROM users WHERE job = ? ORDER BY job_grade DESC' end

    MySQL.query(query, {societyName}, function(result)
        if not result then return cb(employees) end

        local s_result = #result
        local row, alreadyInTable, identifier, employeeName, gradeStr, gradeData

        for i = 1, s_result do
            row = result[i]
            identifier = row.identifier
            alreadyInTable = false

            -- Check if already in the list (online)
            local s_employees = #employees
            for j = 1, s_employees do
                if employees[j].identifier == identifier then
                    alreadyInTable = true
                    break
                end
            end

            if not alreadyInTable then
                employeeName = 'Unknown'
                if Config.EnableESXIdentity and row.firstname and row.lastname then employeeName = row.firstname .. ' ' .. row.lastname end

                gradeStr = tostring(row.job_grade)
                gradeData = Jobs[societyName] and Jobs[societyName].grades[gradeStr]

                table_insert(employees, {
                    name = employeeName,
                    identifier = identifier,
                    online = false,
                    job = {
                        name = societyName,
                        label = Jobs[societyName] and Jobs[societyName].label or societyName,
                        grade = row.job_grade,
                        grade_name = gradeData and gradeData.name or 'unknown',
                        grade_label = gradeData and gradeData.label or 'Unknown'
                    }
                })
            end
        end

        cb(employees)
    end)
end)

-- Callback: Get job info
ESX.RegisterServerCallback('esx_society:getJob', function(source, cb, societyName)
    if not Jobs[societyName] then return cb(false) end

    -- Copy the job to avoid modifications
    local jobCopy = json_decode(json_encode(Jobs[societyName]))
    local grades = {}

    -- Convert grades to indexed array
    for _, v in pairs(jobCopy.grades) do
        table_insert(grades, v)
    end

    -- Sort by grade
    table_sort(grades, function(a, b)
        return a.grade < b.grade
    end)

    jobCopy.grades = grades
    cb(jobCopy)
end)

-- Callback: Check if player is boss
ESX.RegisterServerCallback('esx_society:isBoss', function(source, cb, societyName)
    local xPlayer = ESX.GetPlayerFromId(source)
    if not xPlayer then return cb(false) end

    cb(IsInSociety(xPlayer, societyName) and IsBoss(xPlayer))
end)

-- Callback: Get online players
ESX.RegisterServerCallback('esx_society:getOnlinePlayers', function(source, cb)
    local players = {}
    local xPlayers = ESX.GetExtendedPlayers()
    local s_players = #xPlayers
    local xOnlinePlayer

    for i = 1, s_players do
        xOnlinePlayer = xPlayers[i]
        table_insert(players, {
            source = xOnlinePlayer.source,
            identifier = xOnlinePlayer.identifier,
            name = xOnlinePlayer.getName(),
            job = xOnlinePlayer.getJob()
        })
    end

    cb(players)
end)

--------------------------------------------------------------------------------
-- SERVER EVENTS
--------------------------------------------------------------------------------

-- Event: Check treasury balance
RegisterServerEvent('esx_society:sv_checkBalance')
AddEventHandler('esx_society:sv_checkBalance', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    local societyName = type(args) == 'table' and args.society or args
    if type(societyName) ~= 'string' then return end

    local canPerform, errorMsg = CanPerformAction(xPlayer, societyName, Actions.GET_MONEY)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    local society = GetSociety(societyName)
    if not society then
        TriggerClientEvent('esx:showNotification', _src, 'Society not found')
        return
    end

    TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
        if account then TriggerClientEvent('esx:showNotification', _src, 'Balance: $' .. ESX.Math.GroupDigits(account.money)) end
    end)
end)

-- Event: Check balance (legacy format for compatibility)
RegisterServerEvent('esx_society:sv_checkSocietyBalance')
AddEventHandler('esx_society:sv_checkSocietyBalance', function(societyName) -- <- Source: compatibility
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Check permissions
    local canPerform, errorMsg = CanPerformAction(xPlayer, societyName, Actions.GET_MONEY)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    local society = GetSociety(societyName)
    if not society then
        TriggerClientEvent('esx:showNotification', _src, 'Society not found')
        return
    end

    TriggerEvent('esx_addonaccount:getSharedAccount', society.account, function(account)
        if account then TriggerClientEvent('esx:showNotification', _src, 'Balance: $' .. ESX.Math.GroupDigits(account.money)) end
    end)
end)

--------------------------------------------------------------------------------
-- GARAGE (compatibility)
--------------------------------------------------------------------------------

-- Event: Add vehicle to garage
RegisterServerEvent('esx_society:sv_putVehicleInGarage')
AddEventHandler('esx_society:sv_putVehicleInGarage', function(societyName, vehicle) -- <- Source: client/main.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Permission check: must be in the society and be boss
    if not IsInSociety(xPlayer, societyName) then return end
    if not IsBoss(xPlayer) then return end

    local society = GetSociety(societyName)
    if not society then return end

    TriggerEvent('esx_datastore:getSharedDataStore', society.datastore, function(store)
        local garage = store.get('garage') or {}
        table_insert(garage, vehicle)
        store.set('garage', garage)

        LogAction('GARAGE_ADD', _src, {
            society = societyName,
            plate = vehicle.plate
        })
    end)
end)

-- Event: Remove vehicle from garage
RegisterServerEvent('esx_society:sv_removeVehicleFromGarage')
AddEventHandler('esx_society:sv_removeVehicleFromGarage', function(societyName, vehicle) -- <- Source: client/main.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Permission check: must be in the society and be boss
    if not IsInSociety(xPlayer, societyName) then return end
    if not IsBoss(xPlayer) then return end

    local society = GetSociety(societyName)
    if not society then return end

    TriggerEvent('esx_datastore:getSharedDataStore', society.datastore, function(store)
        local garage = store.get('garage') or {}
        local s_garage = #garage

        for i = 1, s_garage do
            if garage[i].plate == vehicle.plate then
                table_remove(garage, i)

                LogAction('GARAGE_REMOVE', _src, {
                    society = societyName,
                    plate = vehicle.plate
                })
                break
            end
        end

        store.set('garage', garage)
    end)
end)

-- Callback: Get garage vehicles
ESX.RegisterServerCallback('esx_society:getVehiclesInGarage', function(source, cb, societyName)
    local society = GetSociety(societyName)
    if not society then return cb({}) end

    TriggerEvent('esx_datastore:getSharedDataStore', society.datastore, function(store)
        cb(store.get('garage') or {})
    end)
end)

--------------------------------------------------------------------------------
-- INITIALIZATION
--------------------------------------------------------------------------------

print('[esx_society] Server modules loaded')
