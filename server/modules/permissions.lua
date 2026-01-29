--[[
    ESX Society - Permissions Module
    Centralized permission checking for society actions
]]

-- Native function caching
local type = type

-- Actions requiring boss grade
local BossActions = {
    [Actions.WITHDRAW] = true,
    [Actions.DEPOSIT] = true,
    [Actions.FIRE] = true,
    [Actions.PROMOTE] = true,
    [Actions.SET_SALARY] = true,
    [Actions.HIRE] = true
}

-- Actions available to all employees
local EmployeeActions = {
    [Actions.WASH] = true,
    [Actions.GET_EMPLOYEES] = true,
    [Actions.GET_MONEY] = true
}

-- Check if the player is boss of their society
local function IsBoss(xPlayer)
    if not xPlayer then return false end

    local job = xPlayer.getJob()
    if not job then return false end

    return Config.BossGrades[job.grade_name] == true
end

-- Check if the player belongs to the society
local function IsInSociety(xPlayer, societyName)
    if not xPlayer or not societyName then return false end
    if type(societyName) ~= 'string' then return false end

    local job = xPlayer.getJob()
    return job and job.name == societyName
end

-- Check if the player can perform an action
-- Returns: canPerform (bool), errorMessage (string|nil)
local function CanPerformAction(xPlayer, society, action, targetData)
    if not xPlayer then return false, 'Invalid player' end
    if not society then return false, 'Invalid society' end
    if not action then return false, 'Invalid action' end

    -- Check society membership
    if not IsInSociety(xPlayer, society) then return false, 'You are not part of this society' end

    local isBoss = IsBoss(xPlayer)
    local playerGrade = xPlayer.getJob().grade

    -- Boss-only actions
    if BossActions[action] then
        if not isBoss then return false, 'Action reserved for bosses' end

        -- Additional checks for employee actions
        if targetData and targetData.grade then
            local targetGrade = targetData.grade

            -- Cannot act on someone with grade >= own
            if action == Actions.FIRE or action == Actions.PROMOTE then
                if targetGrade >= playerGrade then return false, 'Cannot act on an employee with equal or higher grade' end
            end

            -- Cannot promote to a grade >= own
            if action == Actions.PROMOTE and targetData.newGrade then
                if targetData.newGrade >= playerGrade then return false, 'Cannot promote to a grade equal or higher than yours' end
            end

            -- Cannot modify yourself
            if targetData.identifier and targetData.identifier == xPlayer.identifier then return false, 'Cannot modify yourself' end
        end

        return true, nil
    end

    -- Employee actions
    if EmployeeActions[action] then return true, nil end

    return false, 'Unrecognized action'
end

-- Exports for use in other modules
_G.IsBoss = IsBoss
_G.IsInSociety = IsInSociety
_G.CanPerformAction = CanPerformAction
