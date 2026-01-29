--[[
    ESX Society - Employees Module
    Employee management: hire, fire, promote, set salary
]]

-- Native function caching
local TriggerClientEvent = TriggerClientEvent
local type = type
local tonumber = tonumber
local tostring = tostring
local math_floor = math.floor

-- Validate a salary
local function IsValidSalary(salary)
    if type(salary) ~= 'number' then return false end
    if salary < 0 then return false end
    if salary > Config.MaxSalary then return false end
    if salary ~= salary then return false end -- NaN check
    if salary ~= math_floor(salary) then return false end -- Integer check
    return true
end

-- Internal function: Change an employee's job
local function SetEmployeeJob(_src, args)
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Validate arguments
    if type(args) ~= 'table' then return end
    if type(args.identifier) ~= 'string' then return end
    if type(args.job) ~= 'string' then return end
    if type(args.grade) ~= 'number' then return end

    local identifier = args.identifier
    local job = args.job
    local grade = math_floor(args.grade)
    local actionType = args.actionType or 'hire'

    -- Determine the action based on type
    local action = Actions.HIRE
    if actionType == 'fire' then action = Actions.FIRE
    elseif actionType == 'promote' then action = Actions.PROMOTE
    end

    -- Get target's current grade server-side (do not trust the client)
    local xTarget = ESX.GetPlayerFromIdentifier(identifier)
    local targetCurrentGrade = xTarget and xTarget.getJob().grade or 0

    -- For offline players, fetch from DB if needed
    if not xTarget and actionType ~= 'hire' then
        local result = MySQL.query.await('SELECT job_grade FROM users WHERE identifier = ?', {identifier})
        if result and result[1] then targetCurrentGrade = result[1].job_grade end
    end

    -- Check permissions with target data
    local canPerform, errorMsg = CanPerformAction(xPlayer, actionType == 'fire' and xPlayer.getJob().name or job, action, {
        identifier = identifier,
        grade = targetCurrentGrade,
        newGrade = grade
    })

    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    -- Check if job and grade exist
    if not ESX.DoesJobExist(job, grade) then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid job or grade')
        return
    end

    if xTarget then
        -- Online player: modify directly
        xTarget.setJob(job, grade)

        -- Notifications based on action
        local targetJob = xTarget.getJob()
        local targetName = xTarget.getName()

        if actionType == 'hire' then
            TriggerClientEvent('esx:showNotification', xTarget.source, 'You have been hired: ' .. targetJob.label)
            TriggerClientEvent('esx:showNotification', _src, 'You hired ' .. targetName)
        elseif actionType == 'promote' then
            TriggerClientEvent('esx:showNotification', xTarget.source, 'You have been promoted: ' .. targetJob.grade_label)
            TriggerClientEvent('esx:showNotification', _src, 'You promoted ' .. targetName .. ' to grade ' .. targetJob.grade_label)
        elseif actionType == 'fire' then
            TriggerClientEvent('esx:showNotification', xTarget.source, 'You have been fired')
            TriggerClientEvent('esx:showNotification', _src, 'You fired ' .. targetName)
        end

        LogAction('SET_JOB_ONLINE', _src, {
            action = actionType,
            target = identifier,
            job = job,
            grade = grade
        })
    else
        -- Offline player: modify in database
        MySQL.update('UPDATE users SET job = ?, job_grade = ? WHERE identifier = ?', {
            job,
            grade,
            identifier
        }, function(rowsChanged)
            if rowsChanged > 0 then
                TriggerClientEvent('esx:showNotification', _src, 'Employee modified (offline)')

                LogAction('SET_JOB_OFFLINE', _src, {
                    action = actionType,
                    target = identifier,
                    job = job,
                    grade = grade
                })
            else
                TriggerClientEvent('esx:showNotification', _src, 'Employee not found')
            end
        end)
    end
end

-- Internal function: Change a grade's salary
local function SetGradeSalary(_src, args)
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    -- Validate arguments
    if type(args) ~= 'table' then return end
    if type(args.job) ~= 'string' then return end
    if type(args.grade) ~= 'number' then return end
    if type(args.salary) ~= 'number' then return end

    local job = args.job
    local grade = math_floor(args.grade)
    local salary = math_floor(args.salary)

    -- Check permissions
    local canPerform, errorMsg = CanPerformAction(xPlayer, job, Actions.SET_SALARY)
    if not canPerform then
        TriggerClientEvent('esx:showNotification', _src, errorMsg)
        return
    end

    -- Validate salary
    if not IsValidSalary(salary) then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid salary (max: $' .. Config.MaxSalary .. ')')
        return
    end

    -- Check that job and grade exist
    if not ESX.GetJobs()[job] or not ESX.GetJobs()[job].grades[tostring(grade)] then
        TriggerClientEvent('esx:showNotification', _src, 'Invalid job or grade')
        return
    end

    -- Update in database
    MySQL.update('UPDATE job_grades SET salary = ? WHERE job_name = ? AND grade = ?', {
        salary,
        job,
        grade
    }, function(rowsChanged)
        if rowsChanged > 0 then
            -- Update ESX cache
            ESX.GetJobs()[job].grades[tostring(grade)].salary = salary
            ESX.RefreshJobs()

            -- Update online players with this grade
            local xPlayers = ESX.GetExtendedPlayers('job', job)
            local xTarget
            local s_players = #xPlayers

            for i = 1, s_players do
                xTarget = xPlayers[i]
                if xTarget.getJob().grade == grade then xTarget.setJob(job, grade) end
            end

            TriggerClientEvent('esx:showNotification', _src, 'Salary updated: $' .. salary)

            LogAction('SET_SALARY', _src, {
                job = job,
                grade = grade,
                salary = salary
            })
        else
            TriggerClientEvent('esx:showNotification', _src, 'Error during update')
        end
    end)
end

--------------------------------------------------------------------------------
-- SERVER EVENTS
--------------------------------------------------------------------------------

-- Event: Change an employee's job (hire/promote/fire)
RegisterServerEvent('esx_society:sv_setJob')
AddEventHandler('esx_society:sv_setJob', function(args) -- <- Source: client/modules/menu.lua
    SetEmployeeJob(source, args)
end)

-- Event: Hire a player
RegisterServerEvent('esx_society:sv_hirePlayer')
AddEventHandler('esx_society:sv_hirePlayer', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    if type(args) ~= 'table' then return end
    if type(args.identifier) ~= 'string' then return end
    if type(args.society) ~= 'string' then return end

    SetEmployeeJob(_src, { -- Direct call with preserved source
        identifier = args.identifier,
        job = args.society,
        grade = 0,
        actionType = 'hire'
    })
end)

-- Event: Fire an employee
RegisterServerEvent('esx_society:sv_fireEmployee')
AddEventHandler('esx_society:sv_fireEmployee', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    if type(args) ~= 'table' then return end
    if type(args.identifier) ~= 'string' then return end
    if type(args.society) ~= 'string' then return end

    SetEmployeeJob(_src, { -- Direct call with preserved source
        identifier = args.identifier,
        job = 'unemployed',
        grade = 0,
        actionType = 'fire'
    })
end)

-- Event: Change an employee's grade
RegisterServerEvent('esx_society:sv_setEmployeeGrade')
AddEventHandler('esx_society:sv_setEmployeeGrade', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    if type(args) ~= 'table' then return end
    if type(args.identifier) ~= 'string' then return end
    if type(args.society) ~= 'string' then return end
    if type(args.grade) ~= 'number' then return end

    SetEmployeeJob(_src, { -- Direct call with preserved source
        identifier = args.identifier,
        job = args.society,
        grade = math_floor(args.grade),
        actionType = args.action or 'promote'
    })
end)

-- Event: Change a grade's salary
RegisterServerEvent('esx_society:sv_setGradeSalary')
AddEventHandler('esx_society:sv_setGradeSalary', function(args) -- <- Source: client/modules/menu.lua
    local _src = source
    local xPlayer = ESX.GetPlayerFromId(_src)
    if not xPlayer then return end

    if type(args) ~= 'table' then return end

    SetGradeSalary(_src, { -- Direct call with preserved source
        job = args.society,
        grade = args.grade,
        salary = args.salary
    })
end)

-- Event: Change salary (alternative format)
RegisterServerEvent('esx_society:sv_setSalary')
AddEventHandler('esx_society:sv_setSalary', function(args) -- <- Source: internal
    SetGradeSalary(source, args)
end)
