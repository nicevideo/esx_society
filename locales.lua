--[[
    ESX Society - Locales Loader
    Loads translation files based on Config.Locale
]]

Locales = {}

function _U(entry, ...)
    if Locales[Config.Locale] and Locales[Config.Locale][entry] then
        return string.format(Locales[Config.Locale][entry], ...)
    elseif Locales['en'] and Locales['en'][entry] then
        return string.format(Locales['en'][entry], ...) -- English fallback
    end
    return entry -- Returns the key if not found
end

function TranslateCap(entry, ...) return _U(entry, ...) end -- Standard ESX alias
