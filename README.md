# esx_society

Society management for ESX. Adds employee management (hire, fire, promote/demote, change salary), society bank accounts and money washing.

This is a complete rewrite of the original esx_society with improved security, modular architecture, and better performance.

## Features

- **Employee Management**: Hire, fire, promote, demote employees
- **Salary Management**: Set salaries per grade
- **Society Treasury**: Deposit and withdraw society funds
- **Money Washing**: Wash dirty money through society accounts
- **13 Languages**: cs, de, el, en, es, fi, fr, hu, it, nl, pl, sr, zh-cn

## Security Improvements

- Server-side validation for all actions
- Grade hierarchy enforcement (cannot promote above your own grade)
- Boss-only access with proper permission checks
- Centralized permission system
- Protection against self-modification exploits

## Requirements

- [es_extended](https://github.com/esx-framework/esx-legacy)
- [oxmysql](https://github.com/overextended/oxmysql)
- [esx_menu_default](https://github.com/esx-framework/esx-legacy)
- [esx_addonaccount](https://github.com/esx-framework/esx-legacy)

## Download & Installation

### Manually
1. Download and extract to your resources folder
2. Rename folder to `esx_society`

## Installation

1. Import `esx_society.sql` in your database
2. Add this to your `server.cfg`:

```
ensure esx_society
```

Make sure this resource starts before all resources that utilize societies.

## Configuration

Edit `shared/config.lua` to customize:

```lua
Config.MaxWithdraw = 100000      -- Maximum withdrawal amount
Config.MaxDeposit = 100000       -- Maximum deposit amount
Config.WashPercentage = 15       -- Money washing fee (%)
Config.WashCronHour = 3          -- Hour for wash processing (0-23)
Config.EnableLogs = true         -- Enable action logging
```

## Usage

### Opening Boss Menu
```lua
TriggerEvent('esx_society:openBossMenu', 'taxi', function(data, menu)
    menu.close()
end, { wash = true })
```

### Money Operations (Server Events)
```lua
-- From client
TriggerServerEvent('esx_society:sv_withdrawMoney', { society = 'taxi', amount = 100 })
TriggerServerEvent('esx_society:sv_depositMoney', { society = 'taxi', amount = 100 })
TriggerServerEvent('esx_society:sv_washMoney', { society = 'taxi', amount = 100 })
```

### Server Exports
```lua
-- Get society money
exports['esx_society']:GetSociety('taxi')

-- Check if player is boss
exports['esx_society']:IsBoss(source, 'taxi')
```

## File Structure

```
esx_society/
├── client/
│   ├── main.lua           -- Client entry point
│   └── modules/
│       └── menu.lua       -- Boss menu system
├── server/
│   ├── main.lua           -- Server entry point, callbacks
│   └── modules/
│       ├── employees.lua  -- Employee management
│       ├── logs.lua       -- Action logging
│       ├── money.lua      -- Treasury operations
│       ├── permissions.lua-- Permission system
│       └── wash.lua       -- Money washing
├── shared/
│   ├── config.lua         -- Configuration
│   └── enums.lua          -- Action enumerations
├── locales/               -- 13 language files
├── locales.lua            -- Localization system
├── fxmanifest.lua
├── esx_society.sql
└── README.md
```

## License

esx_society - societies for ESX

This program is free software: you can redistribute it and/or modify it under the terms of the GNU General Public License as published by the Free Software Foundation, either version 3 of the License, or (at your option) any later version.

This program is distributed in the hope that it will be useful, but WITHOUT ANY WARRANTY; without even the implied warranty of MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the GNU General Public License for more details.

You should have received a copy of the GNU General Public License along with this program. If not, see http://www.gnu.org/licenses/.