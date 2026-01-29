--[[
    ESX Society - Logs Module
    Centralized logging for all society actions
]]

-- Native function caching
local GetPlayerName = GetPlayerName
local GetPlayerIdentifier = GetPlayerIdentifier
local string_format = string.format
local os_date = os.date
local json_encode = json.encode
local print = print

-- Log a society action
local function LogAction(action, playerId, details)
    if not Config.EnableLogs then return end

    local playerName = playerId and GetPlayerName(playerId) or 'SYSTEM'
    local identifier = playerId and GetPlayerIdentifier(playerId, 0) or 'SYSTEM'
    local detailsStr = details and json_encode(details) or ''

    print(string_format('[%s] %s (%s - %s): %s',
        os_date('%Y-%m-%d %H:%M:%S'),
        action,
        playerName,
        identifier,
        detailsStr
    ))
end

-- Export for use in other modules
_G.LogAction = LogAction
