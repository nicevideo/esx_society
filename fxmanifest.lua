fx_version 'cerulean'
lua54 'on'
game 'gta5'

author 'ESX-Framework'
description 'Society management system for ESX'
version '2.0.0'

dependencies {
    'es_extended',
    'oxmysql',
    'esx_menu_default'
}

shared_scripts {
    '@es_extended/imports.lua',
    'shared/config.lua',
    'shared/enums.lua',
    'locales.lua',
    'locales/*.lua'
}

client_scripts {
    'client/main.lua',
    'client/modules/menu.lua'
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',       -- Database access (must be first)
    'server/modules/logs.lua',       -- Logging (used by all modules)
    'server/modules/permissions.lua', -- Permissions (used by action modules)
    'server/main.lua',               -- Core: GetSociety, callbacks (used by action modules)
    'server/modules/money.lua',      -- Money management
    'server/modules/wash.lua',       -- Money washing
    'server/modules/employees.lua'   -- Employee management
}
