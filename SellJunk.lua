SellJunk = LibStub("AceAddon-3.0"):NewAddon("SellJunk", "AceConsole-3.0","AceEvent-3.0")
---@class SellJunk
local addon	= LibStub("AceAddon-3.0"):GetAddon("SellJunk")
addon.title = 'SellJunk'

local L = LibStub("AceLocale-3.0"):GetLocale("SellJunk")
local _
---@type SellJunkConfig
local config --Module is set in OnInitialize

-- Forever (Camelot) shares Mainline UI/API restrictions; do not treat it as Classic.
local is_classic = _G.WOW_PROJECT_ID ~= _G.WOW_PROJECT_MAINLINE and _G.WOW_PROJECT_ID ~= _G.WOW_PROJECT_CAMELOT

local C_Container = _G.C_Container
if not _G.WOW_PROJECT_ID ~= _G.WOW_PROJECT_WRATH_CLASSIC then
	addon.sellButton = _G.CreateFrame("Button", nil, MerchantFrame, "UIPanelButtonTemplate")
	addon.sellButton:SetSize(80, 22)
else
	addon.sellButton = _G.CreateFrame("Button", nil, MerchantFrame, "OptionsButtonTemplate")
end

local IsAddOnLoaded = _G.IsAddOnLoaded or (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded)
if IsAddOnLoaded("GnomishVendorShrinker") then
  addon.sellButton:SetPoint("TOPRIGHT", -23, 0)
else
  addon.sellButton:SetPoint("TOPLEFT", 60, -32)
end

addon.sellButton:SetText(L["Sell Junk"])
addon.sellButton:SetScript("OnClick", function() SellJunk:Sell() end)

-- upvalues
local DeleteCursorItem = _G.DeleteCursorItem
local GetItemInfo = _G.C_Item.GetItemInfo
local PickupContainerItem = C_Container.PickupContainerItem
local PickupMerchantItem = _G.PickupMerchantItem

function addon:OnInitialize()
    self:RegisterChatCommand("selljunk", "HandleSlashCommands")
    self:RegisterChatCommand("sj", "HandleSlashCommands")
    config = addon:GetModule("SellJunkConfig")
end

function addon:OnEnable()
  self:RegisterEvent("MERCHANT_SHOW")
	self.total = 0
end

function addon:MERCHANT_SHOW()
  if config.db.char.auto then
    self:Sell()
  end
end

function addon:AddProfit(profit)
	if profit then
		self.total = self.total + profit
	end
end

-------------------------------------------------------------
-- Sells items:                                            --
--   - grey quality, unless it's in exception list         --
--   - better than grey quality, if it's in exception list --
-------------------------------------------------------------
function addon:Sell()
	local limit = 0
  local currPrice
  local showSpam = config.db.char.showSpam
  local max12 = config.db.char.max12

  for bag = 0,4 do
    for slot = 1,C_Container.GetContainerNumSlots(bag) do
      local item = C_Container.GetContainerItemInfo(bag, slot)
      if item and item['hyperlink'] then
				-- is it grey quality item?
        local grey = item['quality'] == 0

        if (grey and (not config:isException(item))) or ((not grey) and (config:isException(item))) then
          currPrice = (select(11, GetItemInfo(item['hyperlink'])) or 0) * item['stackCount']
          -- this should get rid of problems with grey items, that cant be sell to a vendor
          if currPrice > 0 then
            addon:AddProfit(currPrice)
            PickupContainerItem(bag, slot)
            PickupMerchantItem()
            if showSpam then
              self:Print(L["Sold"]..": ".. item['hyperlink'])
            end

            if max12 then
              limit = limit + 1
              if limit == 12 then
                return
              end
            end
          end
        end
      end
    end
  end

	if config.db.char.printGold then
		self:PrintGold()
	end
	self.total = 0
end

-------------------------------------------------------------
-- Destroys items:                                         --
--   - grey quality, unless it's in exception list         --
--   - better than grey quality, if it's in exception list --
-------------------------------------------------------------
function addon:Destroy(count)
  local limit = 9001 -- it's over NINE THOUSAND!!!
  if count ~= nil then
    limit = count
  end
	if not is_classic then
		limit = 1
		self:Print(L["Only 1 item stack can be destroyed at the time"])
	end

  local showSpam = config.db.char.showSpam

  for bag = 0,4 do
    for slot = 1, C_Container.GetContainerNumSlots(bag) do
      local item = C_Container.GetContainerItemInfo(bag, slot)
      if item and item['hyperlink'] then
				-- is it grey quality item?
        local grey = item['quality'] == 0

        if (grey and (not config:isException(item))) or ((not grey) and (config:isException(item))) then
          PickupContainerItem(bag, slot)
					DeleteCursorItem()
          if showSpam then
            self:Print(L["Destroyed"]..": "..item['hyperlink'])
          end
          limit = limit - 1
          if limit == 0 then
            break
          end
        end
      end
    end
    if limit == 0 then
      break
    end
  end

	if config.db.char.printGold then
		self:PrintGold()
	end
	self.total = 0
end

function addon:PrintGold()
  if self.total > 0 then
		self:Print(L["Gained"]..": "..GetMoneyString(self.total))
	end
end

function addon:HandleSlashCommands(input)
  local arg1, arg2 = self:GetArgs(input, 2, 1, input)
  if arg1 == 'destroy' then
    self:Destroy(arg2)
  elseif arg1 == 'add' and arg2 ~= nil then
    if arg2:find('|Hitem') == nil then
      self:Print(L["Command accepts only itemlinks."])
    else
      config:addException(arg2)
    end
  elseif (arg1 == 'rem' or arg1 == 'remove') and arg2 ~= nil then
    if arg2:find('|Hitem') == nil then
      self:Print(L["Command accepts only itemlinks."])
    else
      config:removeException(arg2)
    end
  else
    config:ShowConfig()
  end
end
