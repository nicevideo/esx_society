--[[
    ESX Society - Client Main
    Boss menu management via ESX.UI.Menu.Open (esx_menu_default)
]]

-- Native function caching
local Wait = Wait
local CreateThread = CreateThread

local PlayerData = {}

RegisterNetEvent('esx:playerLoaded')
AddEventHandler('esx:playerLoaded', function(xPlayer)
    Wait(2000)
    PlayerData = xPlayer
end)

RegisterNetEvent('esx:setJob')
AddEventHandler('esx:setJob', function(job)
    PlayerData.job = job
end)

CreateThread(function()
    while ESX.GetPlayerData().job == nil do Wait(500) end
    PlayerData = ESX.GetPlayerData()
end)

--[[
    Export: Open boss menu
    @param society string - Job/society name
    @param options table - Menu options (optional)
]]
local function OpenBossMenu(society, options)
    if not society then return end
    TriggerEvent('esx_society:cl_openBossMenu', { society = society, options = options or {} })
end

exports('OpenBossMenu', OpenBossMenu)

-- Local event to open boss menu
AddEventHandler('esx_society:openBossMenu', function(society, close, options)
    OpenBossMenu(society, options)
end)
