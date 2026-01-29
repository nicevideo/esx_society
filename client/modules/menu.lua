--[[
    ESX Society - Client Menu Module
    Boss menu with ESX.UI.Menu.Open (esx_menu_default)

    Structure:
    - Main menu (Employees, Treasury, Money Washing)
    - Employees submenu (List, Hire, per-employee actions)
    - Treasury submenu (Balance, Withdraw, Deposit)
]]

-- Native function caching
local GetCurrentResourceName = GetCurrentResourceName
local tonumber = tonumber

-- Local variables
local currentSociety = nil

-- Forward declarations (functions declared before implementation)
local OpenMainMenu
local OpenEmployeesMenu
local OpenEmployeeList
local OpenEmployeeActions
local OpenPromoteMenu
local OpenSalaryInputMenu
local OpenFireConfirmMenu
local OpenRecruitMenu
local OpenRecruitConfirmMenu
local OpenTreasuryMenu
local OpenWithdrawMenu
local OpenDepositMenu
local OpenWashMenu

-- ============================================================================
-- MONEY WASHING MENU
-- ============================================================================

OpenWashMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_wash', {
        title = TranslateCap('wash_money'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('wash_money_amount'), type = 'slider', value = 0, min = 0, max = 250000, name = 'amount' },
            { label = TranslateCap('confirm'), value = 'confirm' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'confirm' then
            local amount = tonumber(menu.getElement(1).value)
            if not amount or amount <= 0 then
                ESX.ShowNotification(TranslateCap('invalid_amount'))
                return
            end
            menu.close()
            TriggerServerEvent('esx_society:sv_washMoney', { -- -> Continues in: server/modules/wash.lua
                society = currentSociety,
                amount = amount
            })
            OpenMainMenu()
        elseif data.current.value == 'back' then
            menu.close()
            OpenMainMenu()
        end
    end, function(data, menu)
        menu.close()
        OpenMainMenu()
    end)
end

-- ============================================================================
-- TREASURY MENU
-- ============================================================================

OpenDepositMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_deposit', {
        title = TranslateCap('deposit_amount'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('amount_title'), type = 'slider', value = 0, min = 0, max = 250000, name = 'amount' },
            { label = TranslateCap('confirm'), value = 'confirm' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'confirm' then
            local amount = tonumber(menu.getElement(1).value)
            if not amount or amount <= 0 then
                ESX.ShowNotification(TranslateCap('invalid_amount'))
                return
            end
            menu.close()
            TriggerServerEvent('esx_society:sv_depositMoney', { -- -> Continues in: server/modules/money.lua
                society = currentSociety,
                amount = amount
            })
            OpenTreasuryMenu()
        elseif data.current.value == 'back' then
            menu.close()
            OpenTreasuryMenu()
        end
    end, function(data, menu)
        menu.close()
        OpenTreasuryMenu()
    end)
end

OpenWithdrawMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_withdraw', {
        title = TranslateCap('withdraw_amount'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('amount_title'), type = 'slider', value = 0, min = 0, max = 250000, name = 'amount' },
            { label = TranslateCap('confirm'), value = 'confirm' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'confirm' then
            local amount = tonumber(menu.getElement(1).value)
            if not amount or amount <= 0 then
                ESX.ShowNotification(TranslateCap('invalid_amount'))
                return
            end
            menu.close()
            TriggerServerEvent('esx_society:sv_withdrawMoney', { -- -> Continues in: server/modules/money.lua
                society = currentSociety,
                amount = amount
            })
            OpenTreasuryMenu()
        elseif data.current.value == 'back' then
            menu.close()
            OpenTreasuryMenu()
        end
    end, function(data, menu)
        menu.close()
        OpenTreasuryMenu()
    end)
end

OpenTreasuryMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_treasury', {
        title = TranslateCap('check_society_balance'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('check_society_balance'), value = 'balance' },
            { label = TranslateCap('withdraw_society_money'), value = 'withdraw' },
            { label = TranslateCap('deposit_society_money'), value = 'deposit' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'balance' then
            TriggerServerEvent('esx_society:sv_checkBalance', { society = currentSociety }) -- -> Continues in: server/modules/money.lua
        elseif data.current.value == 'withdraw' then
            menu.close()
            OpenWithdrawMenu()
        elseif data.current.value == 'deposit' then
            menu.close()
            OpenDepositMenu()
        elseif data.current.value == 'back' then
            menu.close()
            OpenMainMenu()
        end
    end, function(data, menu)
        menu.close()
        OpenMainMenu()
    end)
end

-- ============================================================================
-- EMPLOYEES MENU - Recruitment
-- ============================================================================

OpenRecruitConfirmMenu = function(player)
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_recruit_confirm', {
        title = TranslateCap('do_you_want_to_recruit', player.name),
        align = 'top-left',
        elements = {
            { label = TranslateCap('yes'), value = 'yes' },
            { label = TranslateCap('no'), value = 'no' }
        }
    }, function(data, menu)
        menu.close()
        if data.current.value == 'yes' then
            TriggerServerEvent('esx_society:sv_hirePlayer', { -- -> Continues in: server/modules/employees.lua
                society = currentSociety,
                identifier = player.identifier
            })
        end
        OpenRecruitMenu()
    end, function(data, menu)
        menu.close()
        OpenRecruitMenu()
    end)
end

OpenRecruitMenu = function()
    ESX.TriggerServerCallback('esx_society:getOnlinePlayers', function(players)
        if not players then
            ESX.ShowNotification(TranslateCap('invalid_value'))
            OpenEmployeesMenu()
            return
        end

        local elements = {}
        local s_elements = 0
        local s_players = #players
        local i, player

        for i = 1, s_players do
            player = players[i]
            if player.job.name ~= currentSociety then
                s_elements = s_elements + 1
                elements[s_elements] = {
                    label = player.name,
                    value = player.identifier,
                    playerData = player
                }
            end
        end

        s_elements = s_elements + 1
        elements[s_elements] = { label = TranslateCap('return'), value = 'back' }

        ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_recruit', {
            title = TranslateCap('recruiting'),
            align = 'top-left',
            elements = elements
        }, function(data, menu)
            if data.current.value == 'back' then
                menu.close()
                OpenEmployeesMenu()
            else
                OpenRecruitConfirmMenu(data.current.playerData)
            end
        end, function(data, menu)
            menu.close()
            OpenEmployeesMenu()
        end)
    end)
end

-- ============================================================================
-- EMPLOYEES MENU - Employee actions
-- ============================================================================

OpenFireConfirmMenu = function(employee)
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_fire_confirm', {
        title = TranslateCap('fire') .. ' - ' .. employee.name,
        align = 'top-left',
        elements = {
            { label = TranslateCap('yes'), value = 'yes' },
            { label = TranslateCap('no'), value = 'no' }
        }
    }, function(data, menu)
        menu.close()
        if data.current.value == 'yes' then
            TriggerServerEvent('esx_society:sv_fireEmployee', { -- -> Continues in: server/modules/employees.lua
                society = currentSociety,
                identifier = employee.identifier
            })
        end
        OpenEmployeeList()
    end, function(data, menu)
        menu.close()
        OpenEmployeeActions(employee)
    end)
end

OpenSalaryInputMenu = function(employee)
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_salary_input', {
        title = TranslateCap('salary_management') .. ' - ' .. employee.name,
        align = 'top-left',
        elements = {
            { label = TranslateCap('salary_amount'), type = 'slider', value = 0, min = 0, max = 10000, name = 'amount' },
            { label = TranslateCap('confirm'), value = 'confirm' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'confirm' then
            local amount = tonumber(menu.getElement(1).value)
            if not amount or amount < 0 then
                ESX.ShowNotification(TranslateCap('invalid_amount'))
                return
            end
            menu.close()
            TriggerServerEvent('esx_society:sv_setGradeSalary', { -- -> Continues in: server/modules/employees.lua
                society = currentSociety,
                grade = employee.job.grade,
                salary = amount
            })
            OpenEmployeeList()
        elseif data.current.value == 'back' then
            menu.close()
            OpenEmployeeActions(employee)
        end
    end, function(data, menu)
        menu.close()
        OpenEmployeeActions(employee)
    end)
end

OpenPromoteMenu = function(employee)
    ESX.TriggerServerCallback('esx_society:getJob', function(job)
        if not job or not job.grades then
            ESX.ShowNotification(TranslateCap('invalid_value'))
            OpenEmployeeActions(employee)
            return
        end

        local elements = {}
        local s_elements = 0
        local s_grades = #job.grades
        local i, grade, gradeLabel

        for i = 1, s_grades do
            grade = job.grades[i]
            gradeLabel = (grade.label == '' and job.label or grade.label)
            s_elements = s_elements + 1
            elements[s_elements] = {
                label = gradeLabel,
                value = grade.grade,
                gradeLabel = gradeLabel
            }
        end

        s_elements = s_elements + 1
        elements[s_elements] = { label = TranslateCap('return'), value = 'back' }

        ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_promote', {
            title = TranslateCap('promote_employee', employee.name),
            align = 'top-left',
            elements = elements
        }, function(data, menu)
            if data.current.value == 'back' then
                menu.close()
                OpenEmployeeActions(employee)
            else
                menu.close()
                TriggerServerEvent('esx_society:sv_setEmployeeGrade', { -- -> Continues in: server/modules/employees.lua
                    society = currentSociety,
                    identifier = employee.identifier,
                    grade = data.current.value,
                    action = 'promote'
                })
                OpenEmployeeList()
            end
        end, function(data, menu)
            menu.close()
            OpenEmployeeActions(employee)
        end)
    end, currentSociety)
end

OpenEmployeeActions = function(employee)
    if not employee then return end

    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_employee_actions', {
        title = employee.name,
        align = 'top-left',
        elements = {
            { label = TranslateCap('promote'), value = 'promote' },
            { label = TranslateCap('salary_management'), value = 'salary' },
            { label = TranslateCap('fire'), value = 'fire' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'promote' then
            menu.close()
            OpenPromoteMenu(employee)
        elseif data.current.value == 'salary' then
            menu.close()
            OpenSalaryInputMenu(employee)
        elseif data.current.value == 'fire' then
            menu.close()
            OpenFireConfirmMenu(employee)
        elseif data.current.value == 'back' then
            menu.close()
            OpenEmployeeList()
        end
    end, function(data, menu)
        menu.close()
        OpenEmployeeList()
    end)
end

-- ============================================================================
-- EMPLOYEES MENU - List
-- ============================================================================

OpenEmployeeList = function()
    ESX.TriggerServerCallback('esx_society:getEmployees', function(employees)
        if not employees then
            ESX.ShowNotification(TranslateCap('invalid_value'))
            OpenEmployeesMenu()
            return
        end

        local elements = {}
        local s_elements = 0
        local s_employees = #employees
        local i, employee, gradeLabel

        for i = 1, s_employees do
            employee = employees[i]
            gradeLabel = (employee.job.grade_label == '' and employee.job.label or employee.job.grade_label)
            s_elements = s_elements + 1
            elements[s_elements] = {
                label = employee.name .. ' | ' .. gradeLabel,
                value = employee.identifier,
                employeeData = employee
            }
        end

        s_elements = s_elements + 1
        elements[s_elements] = { label = TranslateCap('return'), value = 'back' }

        ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_employee_list', {
            title = TranslateCap('employees_title'),
            align = 'top-left',
            elements = elements
        }, function(data, menu)
            if data.current.value == 'back' then
                menu.close()
                OpenEmployeesMenu()
            else
                OpenEmployeeActions(data.current.employeeData)
            end
        end, function(data, menu)
            menu.close()
            OpenEmployeesMenu()
        end)
    end, currentSociety)
end

-- ============================================================================
-- EMPLOYEES MENU - Main
-- ============================================================================

OpenEmployeesMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_employees', {
        title = TranslateCap('employee_management'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('employee_list'), value = 'list' },
            { label = TranslateCap('recruit'), value = 'recruit' },
            { label = TranslateCap('return'), value = 'back' }
        }
    }, function(data, menu)
        if data.current.value == 'list' then
            menu.close()
            OpenEmployeeList()
        elseif data.current.value == 'recruit' then
            menu.close()
            OpenRecruitMenu()
        elseif data.current.value == 'back' then
            menu.close()
            OpenMainMenu()
        end
    end, function(data, menu)
        menu.close()
        OpenMainMenu()
    end)
end

-- ============================================================================
-- MAIN MENU
-- ============================================================================

OpenMainMenu = function()
    ESX.UI.Menu.Open('default', GetCurrentResourceName(), 'boss_main', {
        title = TranslateCap('boss_menu'),
        align = 'top-left',
        elements = {
            { label = TranslateCap('employee_management'), value = 'employees' },
            { label = TranslateCap('check_society_balance'), value = 'treasury' },
            { label = TranslateCap('wash_money'), value = 'wash' }
        }
    }, function(data, menu)
        if data.current.value == 'employees' then OpenEmployeesMenu()
        elseif data.current.value == 'treasury' then OpenTreasuryMenu()
        elseif data.current.value == 'wash' then OpenWashMenu()
        end
    end, function(data, menu)
        menu.close()
        currentSociety = nil
    end)
end

-- ============================================================================
-- EVENT: BOSS MENU OPENING
-- ============================================================================

RegisterNetEvent('esx_society:cl_openBossMenu') -- <- Source: client/main.lua or other resources
AddEventHandler('esx_society:cl_openBossMenu', function(args)
    if not args or not args.society then return end

    currentSociety = args.society

    ESX.TriggerServerCallback('esx_society:isBoss', function(isBoss)
        if not isBoss then
            ESX.ShowNotification(TranslateCap('invalid_value'))
            return
        end
        OpenMainMenu()
    end, currentSociety)
end)
