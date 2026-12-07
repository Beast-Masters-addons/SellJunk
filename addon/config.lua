---@type SellJunk
local addon = _G.LibStub("AceAddon-3.0"):GetAddon("SellJunk")
local L = _G.LibStub("AceLocale-3.0"):GetLocale("SellJunk")

---@class SellJunkConfig
local config = addon:NewModule("SellJunkConfig")

local AceConfig = _G.LibStub("AceConfig-3.0")
local AceConfigDialog = _G.LibStub("AceConfigDialog-3.0")

---@type BMUtils
local utils = _G.LibStub("BMUtils")

-- upvalues
local wipe = _G.wipe

function config:OnInitialize()
    self.optionsFrames = {}
    self.db = _G.LibStub("AceDB-3.0"):New("SellJunkDB")
    self.db:RegisterDefaults({
        char = {
            auto = false,
            max12 = true,
            printGold = true,
            showSpam = true
        },
        global = {
            exceptions = {},
        }
    })
end

function config:OnEnable()
    ---@type SellJunkOptionsTable
    local options = addon:GetModule("SellJunkOptionsTable")
    -- Register the config
    AceConfig:RegisterOptionsTable(addon.title, options.optionsTable, nil)
    self.optionsFrames.general, self.options_id = AceConfigDialog:AddToBlizOptions(addon.title, nil, nil, "general")
end

---Open config window
function config:ShowConfig()
    _G.Settings.OpenToCategory(self.options_id)
end

function config:addException(itemLink)
    local itemId = utils.itemIdFromLink(itemLink)
    table.insert(config.db.global.exceptions, itemId)
    addon:Print(L["Added"] .. ": " .. itemLink)
end

function config:removeException(itemLink)
    local itemId = utils.itemIdFromLink(itemLink)
    for key, value in ipairs(config.db.global.exceptions) do
        if value == itemId then
            addon:Print(L["Removed"] .. ": " .. itemLink)
            table.remove(config.db.global.exceptions, key)
        end
    end
end

function config:isException(item)
    if item['itemName'] == nil then
        item['itemName'] = utils.itemNameFromLink(item['hyperlink'])
    end

    local exceptions = config.db.global.exceptions

    -- looping through global exceptions
    for _, v in ipairs(exceptions) do
        if v == item['itemID'] then
            return true
        end
    end

    -- item not found in exception list
    return false
end

function addon:ClearDB()
    wipe(config.db.global.exceptions)
    self:Print(L["Exceptions succesfully cleared."])
end
