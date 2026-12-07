---@type SellJunk
local addon = _G.LibStub("AceAddon-3.0"):GetAddon("SellJunk")
local L = _G.LibStub("AceLocale-3.0"):GetLocale("SellJunk")

-----@type SellJunkConfig
local config = addon:GetModule("SellJunkConfig")
---@class SellJunkOptionsTable Options table for AceConfig
local options = addon:NewModule("SellJunkOptionsTable")

options.optionsTable = {
    order = 1,
    type = "group",
    name = "SellJunk",
    args = {
        general = {
            order = 1,
            type = "group",
            name = "global",
            args = {
                divider1 = {
                    order = 1,
                    type = "description",
                    name = "",
                },
                auto = {
                    order = 2,
                    type = "toggle",
                    name = L["Automatically sell junk"],
                    desc = L["Toggles the automatic selling of junk when the merchant window is opened."],
                    get = function()
                        return config.db.char.auto
                    end,
                    set = function()
                        config.db.char.auto = not config.db.char.auto
                    end,
                },
                divider2 = {
                    order = 3,
                    type = "description",
                    name = "",
                },

                max12 = {
                    order = 4,
                    type = "toggle",
                    name = L["Sell max. 12 items"],
                    desc = L["This is failsafe mode. Will sell only 12 items in one pass. In case of an error, all items can be bought back from vendor."],
                    get = function()
                        return config.db.char.max12
                    end,
                    set = function()
                        config.db.char.max12 = not config.db.char.max12
                    end,
                },
                divider3 = {
                    order = 5,
                    type = "description",
                    name = "",
                },
                printGold = {
                    order = 6,
                    type = "toggle",
                    name = L["Show gold gained"],
                    desc = L["Shows gold gained from selling trash."],
                    get = function()
                        return config.db.char.printGold
                    end,
                    set = function()
                        config.db.char.printGold = not config.db.char.printGold
                    end,
                },
                divider4 = {
                    order = 7,
                    type = "description",
                    name = "",
                },
                showSpam = {
                    order = 8,
                    type = "toggle",
                    name = L["Show 'item sold' spam"],
                    desc = L["Prints itemlinks to chat, when automatically selling items."],
                    get = function()
                        return config.db.char.showSpam
                    end,
                    set = function()
                        config.db.char.showSpam = not config.db.char.showSpam
                    end,
                },
                divider5 = {
                    order = 9,
                    type = "header",
                    name = L["Clear exceptions"],
                },
                clearglobal = {
                    order = 10,
                    type = "execute",
                    name = L["Clear"],
                    desc = L["Removes all exceptions."],
                    func = function()
                        config:ClearDB()
                    end,
                },
                divider6 = {
                    order = 12,
                    type = "description",
                    name = "",
                },
                header1 = {
                    order = 13,
                    type = "header",
                    name = L["Exceptions"],
                },
                note1 = {
                    order = 14,
                    type = "description",
                    name = L["Drag item into this window to add/remove it from exception list"],
                },
                add = {
                    order = 15,
                    type = "input",
                    name = L["Add item"] .. ':',
                    usage = L["<Item Link>"],
                    get = false,
                    set = function(info, v)
                        config:addException(v)
                    end,
                },
                rem = {
                    order = 16,
                    type = "input",
                    name = L["Remove item"] .. ':',
                    usage = L["<Item Link>"],
                    get = false,
                    set = function(info, v)
                        config:removeException(v)
                    end,
                },
            }
        }
    }
}