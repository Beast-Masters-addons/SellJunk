SellJunk = LibStub("AceAddon-3.0"):NewAddon("SellJunk", "AceConsole-3.0","AceEvent-3.0")
local addon	= LibStub("AceAddon-3.0"):GetAddon("SellJunk")
local AceConfigRegistry = LibStub("AceConfigRegistry-3.0")
local AceConfigDialog = LibStub("AceConfigDialog-3.0")

local addonName, addonTable = ...
local L = addonTable.L
local _

addon.optionsFrame = {}
addon.optionsCategoryID = nil
local options = nil

-- Forever (Camelot) shares Mainline UI/API restrictions; do not treat it as Classic.
local isForever = _G.WOW_PROJECT_ID == (_G.WOW_PROJECT_CAMELOT or 18)
local is_modern = (_G.WOW_PROJECT_ID == _G.WOW_PROJECT_MAINLINE) or isForever

local C_Container = _G.C_Container
local IsAddOnLoaded = _G.IsAddOnLoaded or (_G.C_AddOns and _G.C_AddOns.IsAddOnLoaded)

-- upvalues
local pairs = pairs
local ipairs = ipairs
local wipe = wipe
local tonumber = tonumber
local type = type
local table_remove = table.remove
local DeleteCursorItem = DeleteCursorItem
local ClearCursor = ClearCursor
-- Forever/Midnight removed the global GetItemInfo; use C_Item when present.
local GetItemInfo = (_G.C_Item and _G.C_Item.GetItemInfo) or _G.GetItemInfo
local PickupMerchantItem = PickupMerchantItem
local pcall = pcall

local function PickupContainerItem(bag, slot)
	if C_Container and C_Container.PickupContainerItem then
		return C_Container.PickupContainerItem(bag, slot)
	end
end

-- Forever links look like |cnIQ0:|Hitem:...|h[Name]|h|r (not only |cff......).
local function ExtractItemName(link)
	if type(link) ~= "string" or link == "" then
		return nil
	end
	local name = link:match("%[(.-)%]")
	if name and name ~= "" then
		return name
	end
	return link
end

local function GetUnitSellPrice(item)
	if not GetItemInfo then
		return 0
	end
	local info = item.hyperlink or item.itemID
	if not info then
		return 0
	end
	return select(11, GetItemInfo(info)) or 0
end

-------------------------------------------------------------
-- Bag helpers                                              --
-------------------------------------------------------------
local function GetBagIDs()
	local bags = {}
	local maxBag = 4
	if Constants and Constants.InventoryConstants and Constants.InventoryConstants.NumBagSlots then
		maxBag = Constants.InventoryConstants.NumBagSlots
	elseif _G.NUM_BAG_SLOTS then
		maxBag = _G.NUM_BAG_SLOTS
	end

	for bag = 0, maxBag do
		bags[#bags + 1] = bag
	end

	local reagent = Enum and Enum.BagIndex and Enum.BagIndex.ReagentBag
	if reagent and reagent > maxBag then
		bags[#bags + 1] = reagent
	end

	return bags
end

-------------------------------------------------------------
-- Merchant "Sell Junk" button (deferred until UI exists)   --
-------------------------------------------------------------
local function EnsureSellButton()
	if addon.sellButton or not MerchantFrame or not C_Container then
		return
	end

	local template = "UIPanelButtonTemplate"
	if _G.WOW_PROJECT_ID == _G.WOW_PROJECT_WRATH_CLASSIC then
		template = "OptionsButtonTemplate"
	end

	addon.sellButton = CreateFrame("Button", nil, MerchantFrame, template)
	if template == "UIPanelButtonTemplate" then
		addon.sellButton:SetSize(80, 22)
	end

	if IsAddOnLoaded and IsAddOnLoaded("GnomishVendorShrinker") then
		addon.sellButton:SetPoint("TOPRIGHT", -23, 0)
	else
		addon.sellButton:SetPoint("TOPLEFT", 60, -32)
	end

	addon.sellButton:SetText(L["Sell Junk"])
	addon.sellButton:SetScript("OnClick", function() addon:Sell() end)
end

function addon:OnInitialize()
	self:RegisterChatCommand("selljunk", "HandleSlashCommands")
	self:RegisterChatCommand("sj", "HandleSlashCommands")

	self.db = LibStub("AceDB-3.0"):New("SellJunkDB")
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

	self:PopulateOptions()
	AceConfigRegistry:RegisterOptionsTable("SellJunk", options)
	addon.optionsFrame, addon.optionsCategoryID = AceConfigDialog:AddToBlizOptions("SellJunk", nil, nil, "general")
end

function addon:OnEnable()
	self:RegisterEvent("MERCHANT_SHOW")
	self:RegisterEvent("ADDON_LOADED")
	self.total = 0
	-- Merchant UI may already be loaded (e.g. after /reload while at a vendor).
	EnsureSellButton()
end

function addon:ADDON_LOADED(_, name)
	if name == "Blizzard_MerchantUI" then
		EnsureSellButton()
	end
end

function addon:MERCHANT_SHOW()
	EnsureSellButton()
	if addon.db.char.auto then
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
	if not C_Container then
		self:Print("SellJunk: C_Container API is unavailable.")
		return
	end

	local limit = 0
	local currPrice
	local showSpam = addon.db.char.showSpam
	local max12 = addon.db.char.max12
	local done = false

	for _, bag in ipairs(GetBagIDs()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local item = C_Container.GetContainerItemInfo(bag, slot)
			if item and item.hyperlink then
				local grey = item.quality == 0

				if (grey and (not addon:isException(item))) or ((not grey) and (addon:isException(item))) then
					currPrice = GetUnitSellPrice(item) * (item.stackCount or 1)
					-- Skip items with no vendor price (unsellable or not cached yet)
					if currPrice > 0 and item.hasNoValue ~= true then
						addon:AddProfit(currPrice)
						PickupContainerItem(bag, slot)
						PickupMerchantItem()
						if showSpam then
							self:Print(L["Sold"]..": ".. item.hyperlink)
						end

						if max12 then
							limit = limit + 1
							if limit >= 12 then
								done = true
								break
							end
						end
					end
				end
			end
		end
		if done then
			break
		end
	end

	if self.db.char.printGold then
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
	if not C_Container then
		self:Print("SellJunk: C_Container API is unavailable.")
		return
	end

	local limit = 9001 -- it's over NINE THOUSAND!!!
	local n = tonumber(count)
	if n then
		limit = n
	end
	-- Mainline + Forever: only one destroy per call (hardware/protected action limits)
	if is_modern then
		limit = 1
		self:Print(L["Only 1 item stack can be destroyed at the time"])
	end

	local showSpam = addon.db.char.showSpam

	for _, bag in ipairs(GetBagIDs()) do
		for slot = 1, C_Container.GetContainerNumSlots(bag) do
			local item = C_Container.GetContainerItemInfo(bag, slot)
			if item and item.hyperlink then
				local grey = item.quality == 0

				if (grey and (not addon:isException(item))) or ((not grey) and (addon:isException(item))) then
					PickupContainerItem(bag, slot)
					local ok = pcall(DeleteCursorItem)
					if not ok then
						if ClearCursor then
							ClearCursor()
						end
						limit = 0
						break
					end
					if showSpam then
						self:Print(L["Destroyed"]..": "..item.hyperlink)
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

	if self.db.char.printGold then
		self:PrintGold()
	end
	self.total = 0
end

function addon:PrintGold()
	if self.total > 0 then
		self:Print(L["Gained"]..": "..GetMoneyString(self.total))
	end
end

function addon:Add(link)
	if not link or link == "" then
		return
	end

	-- remove all trailing whitespace
	link = strtrim(link)
	if link == "" then
		return
	end

	local name = ExtractItemName(link)
	if not name then
		return
	end

	local exceptions = self.db.global.exceptions
	for _, v in pairs(exceptions) do
		if v == name or v == link then
			return
		end
	end

	-- append name of the item to global exception list
	exceptions[#exceptions + 1] = name
	self:Print(L["Added"] .. ": " .. link)
end

function addon:Rem(link)
	if not link or link == "" then
		return
	end

	-- remove all trailing whitespace
	link = strtrim(link)
	if link == "" then
		return
	end

	local name = ExtractItemName(link)
	if not name then
		return
	end

	local nameLower = name:lower()
	local exceptions = self.db.global.exceptions
	for k, v in pairs(exceptions) do
		if type(v) == "string" then
			local entryName = ExtractItemName(v)
			if entryName and entryName:lower() == nameLower then
				table_remove(exceptions, k)
				self:Print(L["Removed"]..": "..link)
				break
			end
		end
	end
end

function addon:isException(item)
	if not item or not item.hyperlink then
		return false
	end

	local name = ExtractItemName(item.hyperlink)
	if not name then
		return false
	end

	local nameLower = name:lower()
	local exceptions = self.db.global.exceptions
	if exceptions then
		for _, v in pairs(exceptions) do
			if type(v) == "string" then
				local entryName = ExtractItemName(v)
				if entryName and entryName:lower() == nameLower then
					return true
				end
			end
		end
	end

	-- item not found in exception list
	return false
end

function addon:ClearDB()
	wipe(self.db.global.exceptions)
	self:Print(L["Exceptions succesfully cleared."])
end

function addon:OpenOptions()
	if Settings and Settings.OpenToCategory and addon.optionsCategoryID then
		Settings.OpenToCategory(addon.optionsCategoryID)
	elseif AceConfigDialog then
		AceConfigDialog:Open("SellJunk")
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
			self:Add(arg2)
		end
	elseif (arg1 == 'rem' or arg1 == 'remove') and arg2 ~= nil then
		if arg2:find('|Hitem') == nil then
			self:Print(L["Command accepts only itemlinks."])
		else
			self:Rem(arg2)
		end
	else
		self:OpenOptions()
	end
end

function addon:PopulateOptions()
	if not options then
		options = {
			order = 1,
			type  = "group",
			name  = "SellJunk",
			args  = {
				general = {
					order	= 1,
					type	= "group",
					name	= "global",
					args	= {
						divider1 = {
							order	= 1,
							type	= "description",
							name	= "",
						},
						auto = {
							order	= 2,
							type 	= "toggle",
							name 	= L["Automatically sell junk"],
							desc 	= L["Toggles the automatic selling of junk when the merchant window is opened."],
							get 	= function() return addon.db.char.auto end,
							set 	= function() addon.db.char.auto = not addon.db.char.auto end,
						},
						divider2 = {
							order	= 3,
							type	= "description",
							name	= "",
						},

						max12 = {
							order = 4,
							type  = "toggle",
							name  = L["Sell max. 12 items"],
							desc  = L["This is failsafe mode. Will sell only 12 items in one pass. In case of an error, all items can be bought back from vendor."],
							get 	= function() return addon.db.char.max12 end,
							set 	= function() addon.db.char.max12 = not addon.db.char.max12 end,
						},
						divider3 = {
							order	= 5,
							type	= "description",
							name	= "",
						},
						printGold = {
							order = 6,
							type  = "toggle",
							name  = L["Show gold gained"],
							desc  = L["Shows gold gained from selling trash."],
							get 	= function() return addon.db.char.printGold end,
							set 	= function() addon.db.char.printGold = not addon.db.char.printGold end,
						},
						divider4 = {
							order	= 7,
							type	= "description",
							name	= "",
						},
						showSpam = {
							order = 8,
							type  = "toggle",
							name  = L["Show 'item sold' spam"],
							desc  = L["Prints itemlinks to chat, when automatically selling items."],
							get   = function() return addon.db.char.showSpam end,
							set   = function() addon.db.char.showSpam = not addon.db.char.showSpam end,
						},
						divider5 = {
							order	= 9,
							type	= "header",
							name	= L["Clear exceptions"],
						},
						clearglobal = {
							order	= 10,
							type 	= "execute",
							name 	= L["Clear"],
							desc  = L["Removes all exceptions."],
							func 	= function() addon:ClearDB() end,
						},
						divider6 = {
							order	= 12,
							type	= "description",
							name	= "",
						},
						header1 = {
							order	= 13,
							type	= "header",
							name	= L["Exceptions"],
						},
						note1 = {
							order = 14,
							type 	= "description",
							name	= L["Drag item into this window to add/remove it from exception list"],
						},
						add = {
							order	= 15,
							type 	= "input",
							name 	= L["Add item"]..':',
							usage = L["<Item Link>"],
							get 	= false,
							set 	= function(info, v) addon:Add(v) end,
						},
						rem = {
							order	= 16,
							type 	= "input",
							name 	= L["Remove item"]..':',
							usage 	= L["<Item Link>"],
							get 	= false,
							set 	= function(info, v) addon:Rem(v) end,
						},
					}
				}
			}
		}
	end
end
