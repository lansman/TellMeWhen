-- --------------------
-- TellMeWhen
-- Originally by NephMakes

-- Other contributions by:
--		Sweetmms of Blackrock, Oozebull of Twisting Nether, Oodyboo of Mug'thol,
--		Banjankri of Blackrock, Predeter of Proudmoore, Xenyr of Aszune

-- Currently maintained by
-- Cybeloras of Aerie Peak
-- --------------------


local TMW = TMW
local L = TMW.L
local print = TMW.print

function TellMeWhen_OnAddonCompartmentClick(addonName, button) 
	if not TMW then return end
	if button == "RightButton" then
		TMW:SlashCommand("options")
	else
		TMW:LockToggle()
	end
end

function TellMeWhen_AddonCompartmentFuncOnEnter(name, btn)
	local f
	if btn and type(btn[0]) == "userdata" then
		-- MAYBE WORKS IN TWW - Addon compartment onEnter functions seem to currently not be called
		f = btn
	elseif GetMouseFocus then
		f = GetMouseFocus()
		while f and not f.dropdown do
			f = f:GetParent()
		end
	end
	
	if not f then return end

	GameTooltip:SetOwner(f, "ANCHOR_NONE")
	GameTooltip:SetPoint("TOPRIGHT", f, "TOPLEFT", 0, 0)

	if not TMW then 
		GameTooltip:AddLine("TellMeWhen failed to load.")
		GameTooltip:Show()
		return
	end

	GameTooltip:AddLine("TellMeWhen")
	GameTooltip:AddLine(L["LDB_TOOLTIP1"])
	GameTooltip:AddLine(L["LDB_TOOLTIP2"])
	GameTooltip:Show()
end

function TellMeWhen_AddonCompartmentFuncOnLeave() 
	GameTooltip:Hide()
end

if not TMW then return end


local ldb = LibStub("LibDataBroker-1.1")
local dataobj = ldb:GetDataObjectByName("TellMeWhen") or
	ldb:NewDataObject("TellMeWhen", {
		type = "launcher",
		icon = "Interface\\Addons\\TellMeWhen\\Textures\\LDB Icon",
	})

dataobj.OnClick = function(self, button)
	if not TMW.Initialized then
		TMW:Print(L["ERROR_NOTINITIALIZED_NO_ACTION"])
		return
	end
	
	if button == "RightButton" then
		TMW:SlashCommand("options")
	else
		TMW:LockToggle()
	end
end

dataobj.OnTooltipShow = function(tt)
	tt:AddLine("TellMeWhen")
	tt:AddLine(L["LDB_TOOLTIP1"])
	tt:AddLine(L["LDB_TOOLTIP2"])
end
-- Refresh the cached stone outside combat and keep its expiry per equipped weapon.
do
    local updated = [=[
local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverStoneInCombat == inCombat and now < (icon.ForeverStoneNextCheck or 0) then
    return icon.ForeverStoneSatisfied
end
icon.ForeverStoneInCombat = inCombat
icon.ForeverStoneNextCheck = now + 0.2

local stones = {
    [13]=true, [14]=true, [19]=true, [20]=true, [21]=true, [39]=true, [40]=true,
    [483]=true, [484]=true, [1643]=true, [1703]=true, [2506]=true, [2684]=true, [7098]=true,
}
local function readable(value)
    return not issecretvalue(value) and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function hasStone()
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    local equipped = C_Item.DoesItemExist(location)
    if readable(equipped) and not equipped then return false end
    local guid = C_Item.GetItemGUID(location)
    if not readable(guid) or not guid then
        -- A restricted read is not proof that the stone was removed.
        return icon.ForeverStoneSeenUntil ~= nil and now < icon.ForeverStoneSeenUntil
    end

    local expiries = icon.ForeverStoneExpiries or {}
    icon.ForeverStoneExpiries = expiries
    local expires = expiries[guid]
    local found, other, remaining
    local enchants = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand)
    if readable(enchants) and type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if readable(enchant) and readable(enchant.hasEnchant) and enchant.hasEnchant
                and readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and readable(enchant.enchantID) and type(enchant.enchantID) == "number" and enchant.enchantID > 0 then
                if stones[enchant.enchantID] then
                    found, remaining = true, enchant.timeLeft
                    break
                end
                other = true
            end
        end
    end
    if inCombat and not found and C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local enchant = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)
        if readable(enchant) and enchant and readable(enchant.enchantID) and stones[enchant.enchantID] then
            found, remaining = true, enchant.remainingTimeMs
        end
    end

    local active
    if found then
        if readable(remaining) and type(remaining) == "number" then
            if remaining > 0 then expires = now + remaining / 1000
            elseif not expires then expires = now end
            expiries[guid] = expires
        end
        -- An ID can outlive the timer. With no known duration, trust a fresh positive ID.
        active = not expires or expires > now
    elseif other or not inCombat then
        expiries[guid] = nil
        active = false
    else
        -- A combat read can omit the enchant. Use only this weapon's last evidence.
        active = (expires and expires > now) or (not expires and icon.ForeverStoneSeenGUID == guid
            and icon.ForeverStoneSeenUntil and icon.ForeverStoneSeenUntil > now)
    end
    if active and (found or expires) then
        icon.ForeverStoneSeenUntil = math.min(now + 0.6, expires or math.huge)
    elseif not active then
        icon.ForeverStoneSeenUntil = nil
    end
    icon.ForeverStoneSeenGUID = guid
    return active
end

-- Poll even outside combat to remember the expiry before combat restrictions start.
local present = hasStone()
icon.ForeverStoneSatisfied = not inCombat or not not present
return icon.ForeverStoneSatisfied
]=]

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local profile = profiles and profiles["Richard Stormbeard"]
        if not profile then return end

        for _, group in pairs(profile.Groups or {}) do
            for _, icon in pairs(group.Icons or {}) do
                local view = icon.SettingsPerView and icon.SettingsPerView.icon
                local condition = icon.Conditions and icon.Conditions[1]
                local code = condition and condition.Name
                if view and view.Texts and view.Texts[1] == "Камень"
                    and condition and condition.Type == "LUA" and type(code) == "string"
                    and ((code:find("Enum.WeaponSlot.MainHand, Enum.ItemEnchantType", 1, true)
                        and code:find("[483]=true,[484]=true", 1, true))
                        or (code:find("icon.ForeverStoneNextCheck", 1, true)
                        and code:find("return not inCombat or (icon.ForeverStoneExpires or 0) > now", 1, true))) then
                    condition.Name = updated
                end
            end
        end
    end)
end

-- Add a minimap tracking reminder to the existing Richard Stormbeard group.
do
    local label = "Поиск"
    local condition = [=[
local icon = thisobj
local now = GetTime()
if now < (icon.ForeverTrackingNextCheck or 0) then
    return icon.ForeverTrackingMissing
end
icon.ForeverTrackingNextCheck = now + 0.3

local function missingTracking()
    if IsInInstance() or not C_Map or not C_Minimap or not C_Minimap.GetTrackingInfo then
        return false
    end

    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID then return false end
    local cityFlag = Enum.UIMapFlag and Enum.UIMapFlag.IsCityMap
    for _ = 1, 10 do
        -- The six original capitals also have stable IDs on Forever.
        if mapID >= 1453 and mapID <= 1458 then return false end
        local map = C_Map.GetMapInfo(mapID)
        if not map then break end
        if cityFlag and bit.band(map.flags or 0, cityFlag) ~= 0 then return false end
        mapID = map.parentMapID
        if not mapID or mapID == 0 then break end
    end

    local herbsName = C_Spell.GetSpellName(2383)
    local treasureName = C_Spell.GetSpellName(2481)
    for index = 1, C_Minimap.GetNumTrackingTypes() do
        local info = C_Minimap.GetTrackingInfo(index)
        if info and info.active == false
            and (info.spellID == 2383 or info.spellID == 2481
                or (herbsName and info.name == herbsName)
                or (treasureName and info.name == treasureName)) then
            return true
        end
    end
    return false
end

icon.ForeverTrackingMissing = missingTracking()
return icon.ForeverTrackingMissing
]=]

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local profile = profiles and profiles["Richard Stormbeard"]
        if not profile or profile.ForeverTrackingReminderInstalled then return end

        for _, group in pairs(profile.Groups or {}) do
            if group.GUID == "TMW:group:1gxouT3Wtwqe" then
                local columns = group.Columns or 1
                local index = (group.Rows or 1) * columns + 1
                while rawget(group.Icons, index) do index = index + 1 end

                group.Icons[index] = {
                    Enabled = true,
                    Type = "conditionicon",
                    CustomTex = "2481",
                    Conditions = {{Type = "LUA", Name = condition}, n = 1},
                    SettingsPerView = {
                        icon = {
                            TextLayout = "TMW:textlayout:1gxowQ0Yqhyf",
                            Texts = {label},
                        },
                    },
                    States = {
                        {Alpha = 1, Color = "ffff8d8d"},
                        {Alpha = 0},
                    },
                }
                group.Rows = math.ceil(index / columns)
                profile.ForeverTrackingReminderInstalled = true
                return
            end
        end
    end)
end


-- Add the built-in life condition before TellMeWhen sets up the group.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local profile = profiles and profiles["Richard Stormbeard"]
    if not profile or profile.ForeverAliveReminderMigration then
        return
    end

    for _, group in pairs(profile.Groups or {}) do
        if group.GUID == "TMW:group:1gxouT3Wtwqe" then
            local conditions = group.Conditions or {n = 0}
            local count = conditions.n or 0
            if count > 1 then
                -- Keep any existing AND/OR expression intact as a single operand.
                local first, last = conditions[1], conditions[count]
                first.PrtsBefore = (first.PrtsBefore or 0) + 1
                last.PrtsAfter = (last.PrtsAfter or 0) + 1
            end
            conditions[count + 1] = {Type = "ALIVE", Unit = "player", Level = 0, AndOr = "AND"}
            conditions.n = count + 1
            group.Conditions = conditions
            profile.ForeverAliveReminderMigration = true
            return
        end
    end
end)


-- Provide the hunter's reminders after SavedVariables load, including on a live reload.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local hunter = profiles and profiles["Arin Ashwood"]
    if not hunter or hunter.ForeverHunterRemindersInstalled then
        return
    end

    local shaman = profiles["Richard Stormbeard"]
    local sourceGroup, sourceFood
    for _, group in pairs(shaman and shaman.Groups or {}) do
        if group.GUID == "TMW:group:1gxouT3Wtwqe" then
            for _, icon in pairs(group.Icons or {}) do
                if icon.Type == "unitcondition" and icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                    sourceGroup, sourceFood = group, icon
                    break
                end
            end
            break
        end
    end
    if not sourceFood then
        return
    end

    local function ApplySettings(destination, settings)
        for key, value in pairs(settings) do
            if type(value) == "table" then
                destination[key] = destination[key] or {}
                ApplySettings(destination[key], value)
            else
                destination[key] = value
            end
        end
    end

    local food = {}
    for key, value in pairs(sourceFood) do
        if key ~= "GUID" then
            food[key] = value
        end
    end

    local aspects = {
        13165, 14318, 14319, 14320, 14321, 14322, 25296, -- Hawk
        13163, 5118, 13159,                             -- Monkey, Cheetah, Pack
        13161, 1299445, 1299446, 1299447,               -- Beast
        20043, 20190, 469145,                           -- Wild, Falcon
    }
    local aspect = {
        Enabled = true,
        Type = "buffcheck",
        Unit = "player",
        BuffOrDebuff = "HELPFUL",
        OnlyMine = true,
        HideWhileSecret = true,
        Name = table.concat(aspects, "; "),
        States = {{Alpha = 1, Color = "ffff8d8d"}, {Alpha = 0}},
        SettingsPerView = {
            icon = {
                TextLayout = food.SettingsPerView.icon.TextLayout,
                Texts = {"Дух"},
            },
        },
    }

    local groups = hunter.Groups
    local index = (hunter.NumGroups or 1) + 1
    -- Read the default group first so AceDB installs its nested defaults when the
    -- hunter is the active profile. A plain offline profile just gets a new table.
    local group = groups[index] or {}
    ApplySettings(group, {
        Name = "Еда и дух",
        Rows = 2,
        Columns = 1,
        Point = sourceGroup.Point,
        Scale = sourceGroup.Scale,
        Alpha = sourceGroup.Alpha,
        Conditions = {{Type = "ALIVE", Unit = "player"}, n = 1},
        Icons = {food, aspect},
    })
    groups[index] = group
    hunter.NumGroups = index
    hunter.ForeverHunterRemindersInstalled = true
end)


-- Add Nixie's group before the first UI setup, including after a live reload.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local mage = profiles and profiles["Nixie Spellwick"]
    if not mage or mage.ForeverMageRemindersInstalled then
        return
    end

    local shaman = profiles["Richard Stormbeard"]
    local reference, originalFood
    for _, group in pairs(shaman and shaman.Groups or {}) do
        if group.GUID == "TMW:group:1gxouT3Wtwqe" then
            for _, icon in pairs(group.Icons or {}) do
                if icon.Type == "unitcondition" and icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                    reference, originalFood = group, icon
                    break
                end
            end
            break
        end
    end
    if not originalFood then
        return
    end

    -- Keep the existing handling of eating and restricted auras. The mage's icon
    -- also checks Well Fed outside combat instead of showing the faint reminder.
    local foodCheck = originalFood.UnitConditions[1].Name:gsub("\nif not inCombat then return true end\n", "\n", 1)
    local layout = originalFood.SettingsPerView.icon.TextLayout
    local function Text(label)
        return {icon = {TextLayout = layout, Texts = {label}}}
    end

    local function MissingBuff(label, spells)
        return {
            Enabled = true,
            Type = "buffcheck",
            Unit = "player",
            BuffOrDebuff = "HELPFUL",
            HideWhileSecret = true,
            Name = table.concat(spells, "; "),
            States = {{Alpha = 1, Color = "ffff8d8d"}, {Alpha = 0}},
            SettingsPerView = Text(label),
        }
    end

    local shield = MissingBuff("Щит", {
        168, 7300, 7301,                              -- Frost Armor
        7302, 7320, 10219, 10220,                     -- Ice Armor
        6117, 22782, 22783,                           -- Mage Armor
        1463, 8494, 8495, 10191, 10192, 10193,         -- Mana Shield
        11426, 13031, 13032, 13033,                   -- Ice Barrier
    })
    local intellect = MissingBuff("Интеллект", {1459, 1460, 1461, 10156, 10157, 23028})
    local food = {
        Enabled = true,
        Type = "conditionicon",
        CustomTex = originalFood.CustomTex,
        Conditions = {{Type = "LUA", Name = foodCheck}, n = 1},
        States = {{Alpha = 0}, {Alpha = 1, Color = "ffff8d8d"}},
        SettingsPerView = Text("Еда"),
    }

    local function ApplySettings(destination, settings)
        for key, value in pairs(settings) do
            if type(value) == "table" then
                destination[key] = destination[key] or {}
                ApplySettings(destination[key], value)
            else
                destination[key] = value
            end
        end
    end

    local groups = mage.Groups
    local index = (mage.NumGroups or 1) + 1
    local group = groups[index] or {}
    ApplySettings(group, {
        Name = "Бафы мага",
        Rows = 3,
        Columns = 1,
        Point = reference.Point,
        Scale = reference.Scale,
        Alpha = reference.Alpha,
        Conditions = {{Type = "ALIVE", Unit = "player"}, n = 1},
        Icons = {shield, intellect, food},
    })
    groups[index] = group
    mage.NumGroups = index
    mage.ForeverMageRemindersInstalled = true
end)


do
    local condition = [=[
local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverOilInCombat == inCombat and now < (icon.ForeverOilNextCheck or 0) then
    return icon.ForeverOilSatisfied
end
icon.ForeverOilInCombat = inCombat
icon.ForeverOilNextCheck = now + 0.2

local oils = {
    [25] = true, [26] = true, -- Shadow Oil and Frost Oil
    [2623] = true, [2624] = true, [2625] = true, [2626] = true,
    [2627] = true, [2628] = true, [2629] = true, -- Wizard and Mana Oils
}

local function Readable(value)
    return not (issecretvalue and issecretvalue(value))
        and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function Read(api, ...)
    if api then
        local ok, value = pcall(api, ...)
        if ok and Readable(value) then
            return value
        end
    end
end

local function IsID(value)
    return Readable(value) and type(value) == "number" and value > 0
end

local function CheckOil()
    if not C_Item or not ItemLocation then return true end
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    if Read(C_Item.DoesItemExist, location) ~= true then return true end
    local guid = Read(C_Item.GetItemGUID, location)
    if not guid then return true end

    local id, remaining
    local enchants = Read(C_Item.GetWeaponEnchantInfo, Enum.WeaponSlot.MainHand)
    if type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if Readable(enchant) and Readable(enchant.hasEnchant) and enchant.hasEnchant
                and Readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and IsID(enchant.enchantID) then
                id, remaining = enchant.enchantID, enchant.timeLeft
                if oils[id] then break end
            end
        end
    end
    if not id and C_PaperDollInfo then
        local enchant = Read(C_PaperDollInfo.GetTemporaryEnchantmentInfo, INVSLOT_MAINHAND)
        if enchant and IsID(enchant.enchantID) then
            id, remaining = enchant.enchantID, enchant.remainingTimeMs
        end
    end
    if not id and GetWeaponEnchantInfo then
        local ok, active, ms, _, enchantID = pcall(GetWeaponEnchantInfo)
        if ok and Readable(active) and active and IsID(enchantID) then
            id, remaining = enchantID, ms
        end
    end

    local expiry = icon.ForeverOilWeaponGUID == guid and icon.ForeverOilExpiry
    if id and oils[id] then
        if Readable(remaining) and type(remaining) == "number" and remaining > 0 then
            expiry = now + remaining / 1000
        end
        icon.ForeverOilWeaponGUID, icon.ForeverOilExpiry = guid, expiry or math.huge
        return true
    end
    if id or not inCombat then
        icon.ForeverOilWeaponGUID, icon.ForeverOilExpiry = nil, nil
        return false
    end
    -- Empty combat responses can hide active temporary enchants; use the last
    -- readable expiry only if it belongs to the weapon currently equipped.
    return expiry and expiry > now or false
end

icon.ForeverOilSatisfied = CheckOil()
return icon.ForeverOilSatisfied
]=]

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local mage = profiles and profiles["Nixie Spellwick"]
        if not mage or mage.ForeverOilReminderInstalled then return end

        for _, group in pairs(mage.Groups or {}) do
            if group.Name == "Бафы мага" then
                local columns = group.Columns or 1
                local index = (group.Rows or 1) * columns + 1
                local icons = group.Icons
                local icon = icons[index] or {}
                icon.Enabled = true
                icon.Type = "conditionicon"
                icon.CustomTex = "Interface\\Icons\\INV_Poison_MindNumbing"

                icon.Conditions = icon.Conditions or {n = 0}
                local check = icon.Conditions[1] or {}
                check.Type, check.Name = "LUA", condition
                icon.Conditions[1], icon.Conditions.n = check, 1

                icon.States = icon.States or {}
                icon.States[1], icon.States[2] = icon.States[1] or {}, icon.States[2] or {}
                icon.States[1].Alpha = 0
                icon.States[2].Alpha, icon.States[2].Color = 1, "ffff8d8d"

                local firstView = icons[1].SettingsPerView.icon
                icon.SettingsPerView = icon.SettingsPerView or {}
                local view = icon.SettingsPerView.icon or {}
                view.TextLayout, view.Texts = firstView.TextLayout, {"Масло"}
                icon.SettingsPerView.icon = view

                icons[index] = icon
                group.Rows = math.ceil(index / columns)
                mage.ForeverOilReminderInstalled = true
                return
            end
        end
    end)
end


do
    local condition = [=[
local icon = thisobj
local now = GetTime()
local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false

if icon.ForeverFoodRestricted ~= restricted or now >= (icon.ForeverFoodNextCheck or 0) then
    local auras = C_UnitAuras
    local function Expiration(api, ...)
        if not api then return nil end
        local ok, aura = pcall(api, ...)
        if not ok or issecretvalue(aura) then return nil end
        if not aura then return 0 end
        if issecrettable and issecrettable(aura) then return nil end
        local expiry = aura.expirationTime
        if issecretvalue(expiry) or type(expiry) ~= "number" then
            return now + 0.3
        end
        return expiry == 0 and math.huge or expiry
    end

    if auras then
        local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(19705)
        if not name then
            name = GetLocale and GetLocale() ~= "ruRU" and "Well Fed" or "Сытость"
        end
        local expiry = Expiration(auras.GetAuraDataBySpellName, "player", name, "HELPFUL")
        if restricted and (not expiry or expiry == 0) and auras.GetPlayerAuraBySpellID then
            for _, spellID in ipairs({19705, 19708, 1248420}) do
                local byID = Expiration(auras.GetPlayerAuraBySpellID, spellID)
                if byID and byID > 0 then
                    expiry = byID
                    break
                end
            end
        end
        if expiry and (expiry > 0 or not restricted) then
            icon.ForeverFoodExpires = expiry
        end
    end

    icon.ForeverFoodRestricted = restricted
    icon.ForeverFoodNextCheck = now + 0.2
end

return (icon.ForeverFoodExpires or 0) > now
]=]

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        for _, profile in pairs(profiles or {}) do
            for _, group in pairs(profile.Groups or {}) do
                for _, icon in pairs(group.Icons or {}) do
                    if icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                        local conditions = icon.Type == "unitcondition" and icon.UnitConditions or icon.Conditions
                        local check = conditions and conditions[1]
                        if check and check.Type == "LUA" and type(check.Name) == "string"
                            and check.Name:find("ForeverFoodMealHold", 1, true) then
                            check.Name = condition
                        end
                    end
                end
            end
        end
    end)
end


-- ForeverHawkProcInstalledV1: apply once after the live character saves its DB
-- on reload. The configured icon then persists as an ordinary TellMeWhen icon.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local profile = profiles and profiles["Arin Ashwood"]
    if not profile or profile.ForeverHawkProcInstalledV1 then return end

    local group, sourceText
    for index = 1, profile.NumGroups or 0 do
        local candidate = profile.Groups[index]
        for slot = 1, (candidate.Rows or 1) * (candidate.Columns or 4) do
            local icon = candidate.Icons and candidate.Icons[slot]
            if icon and icon.Type == "buffcheck" and type(icon.Name) == "string"
                and icon.Name:find("13165", 1, true) then
                group = candidate
                sourceText = icon.SettingsPerView and icon.SettingsPerView.icon
                break
            end
        end
        if group then break end
    end
    if not group then return end

    local icons = group.Icons
    for slot = 1, (group.Rows or 1) * (group.Columns or 1) do
        local icon = icons[slot]
        if icon and icon.Type == "buff" and icon.Name == "6150" then
            profile.ForeverHawkProcInstalledV1 = true
            return
        end
    end
    local slot = (group.Rows or 1) * (group.Columns or 1) + 1
    while rawget(icons, slot) and rawget(icons, slot).Enabled ~= false
        and rawget(icons, slot).Type and rawget(icons, slot).Type ~= "" do slot = slot + 1 end
    icons[slot] = {
        Enabled = true,
        Type = "buff",
        Name = "6150", -- Quick Shots: the proc, not Aspect of the Hawk itself.
        Unit = "player",
        BuffOrDebuff = "HELPFUL",
        OnlyMine = false,
        ShowTimer = true,
        ShowTimerText = true,
        CustomTex = "Interface\\Icons\\Spell_Nature_RavenForm",
        States = {{Alpha = 1}, {Alpha = 0}},
        Conditions = {{Type = "ALIVE", Unit = "player"}, n = 1},
        SettingsPerView = {icon = {
            TextLayout = sourceText and sourceText.TextLayout,
            Texts = {"Прок"},
        }},
    }
    group.Rows = math.max(group.Rows or 1, math.ceil(slot / (group.Columns or 1)))
    profile.ForeverHawkProcInstalledV1 = true
end)


-- Forever mage combat-only migration v1
-- Apply once before TellMeWhen sets up its groups. Settings then persist in
-- SavedVariables; this avoids editing a live profile that /reload overwrites.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local mage = profiles and profiles["Nixie Spellwick"]
    if not mage or mage.ForeverMageCombatOnlyV1 then return end
    local changed = false
    for _, group in pairs(mage.Groups or {}) do
        if group.GUID == "TMW:group:1g=_Kd66NEaE" or group.Name == "Бафы мага" then
            group.OnlyInCombat = true
            changed = true
        end
    end
    if changed then mage.ForeverMageCombatOnlyV1 = true end
end)

-- ForeverFoodDetectionV2: match custom Well Fed variants, not the eating aura.
do
    local condition = [=[
-- ForeverFoodDetectionV2
local icon = thisobj
local now = GetTime()
local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false
if icon.ForeverFoodRestrictedV2 == restricted and now < (icon.ForeverFoodNextCheckV2 or 0) then
    return (icon.ForeverFoodExpiresV2 or 0) > now
end
icon.ForeverFoodRestrictedV2 = restricted
icon.ForeverFoodNextCheckV2 = now + 0.2

local function Readable(value)
    return not (issecretvalue and issecretvalue(value))
        and not (type(value) == "table" and issecrettable and issecrettable(value))
end
local function Read(api, ...)
    if type(api) ~= "function" then return nil, false end
    local ok, aura = pcall(api, ...)
    if not ok or not Readable(aura) then return nil, false end
    if aura == nil then return nil, true end
    if type(aura) ~= "table" then return nil, false end
    return aura, true
end

local db = TellMeWhenDB
if type(db.global) ~= "table" then db.global = {} end
local ids = db.global.ForeverFoodSpellIDsV2
if type(ids) ~= "table" then
    ids = {19705, 19708, 1248420}
    db.global.ForeverFoodSpellIDsV2 = ids
end
local function Remember(id)
    if not Readable(id) or type(id) ~= "number" or id <= 0 or id ~= math.floor(id) then return end
    for _, known in ipairs(ids) do if known == id then return end end
    if #ids >= 64 then table.remove(ids, 4) end
    ids[#ids + 1] = id
end
local function Expiration(aura)
    Remember(aura.spellId)
    local expiry = aura.expirationTime
    if not Readable(expiry) or type(expiry) ~= "number" then
        return math.max(icon.ForeverFoodExpiresV2 or 0, now + 0.3)
    end
    return expiry == 0 and math.huge or expiry
end

-- GetSpellName(19705) need not be the name of a custom Forever food aura.
-- Always try the actual ru/en aura names too, even if that lookup succeeded.
local names, seen = {}, {}
local function AddName(name)
    if Readable(name) and type(name) == "string" and name ~= "" and not seen[name] then
        names[#names + 1], seen[name] = name, true
    end
end
AddName(GetLocale and GetLocale() == "ruRU" and "Сытость" or "Well Fed")
if C_Spell and C_Spell.GetSpellName then
    local ok, name = pcall(C_Spell.GetSpellName, 19705)
    if ok then AddName(name) end
end
AddName("Сытость")
AddName("Well Fed")

local auras = C_UnitAuras
local expiry, complete = 0, false
if auras then
    complete = true
    for _, name in ipairs(names) do
        local aura, readable = Read(auras.GetAuraDataBySpellName, "player", name, "HELPFUL")
        if not readable then complete = false end
        if aura then expiry = math.max(expiry, Expiration(aura)) end
    end

    -- Some custom food buffs are omitted by the spell-name lookup. Learn
    -- their IDs from readable player auras; never enumerate secret auras.
    if expiry <= now and not restricted and auras.GetAuraDataByIndex then
        local readableScan, ended = true, false
        for index = 1, 255 do
            local aura, readable = Read(auras.GetAuraDataByIndex, "player", index, "HELPFUL")
            if not readable then readableScan = false
            elseif not aura then ended = true; break
            else
                local name = aura.name
                if not Readable(name) then readableScan = false
                elseif seen[name] then expiry = math.max(expiry, Expiration(aura)) end
            end
        end
        complete = readableScan and ended
    end

    if expiry <= now then
        for _, id in ipairs(ids) do
            if type(id) == "number" then
                local aura = Read(auras.GetUnitAuraBySpellID, "player", id)
                if not aura then aura = Read(auras.GetPlayerAuraBySpellID, id) end
                if aura then expiry = math.max(expiry, Expiration(aura)) end
            end
        end
    end
end

if expiry > now then
    icon.ForeverFoodExpiresV2 = expiry
elseif not restricted and complete then
    icon.ForeverFoodExpiresV2 = 0
end
return (icon.ForeverFoodExpiresV2 or 0) > now
]=]

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local db = TellMeWhenDB
        for _, profile in pairs(db and db.profiles or {}) do
            for _, group in pairs(profile.Groups or {}) do
                for _, icon in pairs(group.Icons or {}) do
                    if icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                        for _, list in ipairs({icon.Conditions or {}, icon.UnitConditions or {}}) do
                            for _, check in pairs(list) do
                                if type(check) == "table" and check.Type == "LUA" and type(check.Name) == "string"
                                    and (check.Name:find("ForeverFoodExpires", 1, true)
                                        or check.Name:find("ForeverFoodMealHold", 1, true)) then
                                    check.Name = condition
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
end


-- ForeverTargetDispelV1: native, combat-capable target aura displays.
-- No aura data is inspected in Lua; Blizzard decides what the player can dispel.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    if not TMW.hasAuraContainers or not TMW.Types or not TMW.Types.buffcontainer then return end
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    if not profiles then return end

    -- Populate AceDB's existing default-backed tables instead of replacing
    -- them, so unspecified TMW settings retain their normal defaults.
    local function Apply(destination, source)
        for key, value in pairs(source) do
            if type(value) == "table" then
                destination[key] = destination[key] or {}
                Apply(destination[key], value)
            else
                destination[key] = value
            end
        end
    end

    local function Aura(harmful)
        local reaction = harmful and "UnitCanAssist" or "UnitCanAttack"
        return {
            Enabled = true,
            Type = "buffcontainer",
            Unit = "target",
            Name = "",
            BuffOrDebuff = harmful and "HARMFUL" or "HELPFUL",
            -- The client's harmful RAID filter is player-dispellable (also used
            -- by SUF); hostile buffs use RAID_PLAYER_DISPELLABLE instead.
            ExtraFilter = harmful and {RAID = true} or {RAID_PLAYER_DISPELLABLE = true},
            DispelType = {}, OnlyMine = false, Stealable = false,
            AuraSort = "DEFAULT", AuraMaxDuration = 0,
            ShowTimer = true, ShowTimerText = true,
            States = {{Alpha = 1}, {Alpha = 0}},
            Conditions = {{Type = "LUA", Name =
                'return UnitExists("target") and not UnitIsDeadOrGhost("target") and '
                .. reaction .. '("player", "target")'}, n = 1},
        }
    end

    for _, name in ipairs({"Richard Stormbeard", "Nixie Spellwick", "Arin Ashwood"}) do
        local profile = rawget(profiles, name)
        if profile and not rawget(profile, "ForeverTargetDispelInstalledV1") then
            local groups = profile.Groups
            local index = profile.NumGroups or 0
            -- Preserve even explicitly configured groups beyond NumGroups.
            for key in pairs(groups) do
                if type(key) == "number" and key > index then index = key end
            end
            index = index + 1
            local group = groups[index] or {}
            Apply(group, {
                Name = "Диспел цели",
                ForeverTargetDispelV1 = true,
                Enabled = true, View = "icon",
                Rows = 2, Columns = 1, Scale = 1.2, Alpha = 1,
                OnlyInCombat = false,
                Point = {point = "RIGHT", relativeTo = "UIParent", relativePoint = "RIGHT", x = -120, y = 0},
                Conditions = {{Type = "ALIVE", Unit = "player"}, n = 1},
                Icons = {Aura(false), Aura(true)},
            })
            groups[index] = group
            profile.NumGroups = index
            profile.ForeverTargetDispelInstalledV1 = true
        end
    end
end)


-- ForeverFoodDetectionV3: watch independently of hidden/combat-only groups.
do
    local function CreateTracker(db)
        local tracker = {expires = 0, nextCheck = 0}
        local function Plain(value)
            return not (issecretvalue and issecretvalue(value))
                and not (type(value) == "table" and issecrettable and issecrettable(value))
        end
        local function Read(api, ...)
            if type(api) ~= "function" then return nil, false end
            local ok, aura = pcall(api, ...)
            if not ok or not Plain(aura) then return nil, false end
            if aura == nil then return nil, true end
            if type(aura) ~= "table" then return nil, false end
            return aura, true
        end
        db.global = db.global or {}
        local ids = db.global.ForeverFoodSpellIDsV2
        if type(ids) ~= "table" then ids = {}; db.global.ForeverFoodSpellIDsV2 = ids end
        local known, names = {}, {["Сытость"] = true, ["Well Fed"] = true}
        for _, id in ipairs(ids) do
            if type(id) == "number" and id > 0 then known[id] = true end
        end
        local function Remember(id)
            if not Plain(id) or type(id) ~= "number" or id <= 0 or id ~= math.floor(id) or known[id] then return end
            if #ids >= 64 then known[table.remove(ids, 1)] = nil end
            ids[#ids + 1], known[id] = id, true
        end
        -- The two custom IDs have been learned from actual Well Fed auras in
        -- this account; 1248688 was also confirmed in the user's chat capture.
        for _, id in ipairs({19705, 19708, 1248420, 1248688, 1249519}) do Remember(id) end
        if C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, 19705)
            if ok and Plain(name) and type(name) == "string" and name ~= "" then names[name] = true end
        end

        -- UNIT_AURA carries the new aura even when combat makes indexed and
        -- identifier lookups unavailable. Keep that positive observation until
        -- its expiry or the matching removal event.
        function tracker:ObserveUpdate(update)
            if not Plain(update) or type(update) ~= "table" then return end
            local added = update.addedAuras
            if Plain(added) and type(added) == "table" then
                for _, aura in ipairs(added) do
                    if Plain(aura) and type(aura) == "table" then
                        local id, name = aura.spellId, aura.name
                        if (Plain(id) and known[id]) or (Plain(name) and names[name]) then
                            Remember(id)
                            local expiry = aura.expirationTime
                            self.expires = Plain(expiry) and type(expiry) == "number"
                                and (expiry == 0 and math.huge or expiry) or math.huge
                            local instance = aura.auraInstanceID
                            self.instance = Plain(instance) and type(instance) == "number" and instance or nil
                        end
                    end
                end
            end
            local removed = update.removedAuraInstanceIDs
            if self.instance and Plain(removed) and type(removed) == "table" then
                for _, instance in ipairs(removed) do
                    if Plain(instance) and instance == self.instance then
                        self.expires, self.instance = 0, nil
                        break
                    end
                end
            end
            self.nextCheck = 0
        end

        function tracker:Refresh(force)
            local now = GetTime()
            local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false
            local combat = UnitAffectingCombat and UnitAffectingCombat("player") or false
            if not force and restricted == self.restricted and combat == self.combat and now < self.nextCheck then return end
            self.nextCheck, self.restricted, self.combat = now + 0.2, restricted, combat
            local auras = C_UnitAuras
            if not auras then return end
            local expiry, complete = 0, false
            local function Observe(aura)
                Remember(aura.spellId)
                local value = aura.expirationTime
                if Plain(value) and type(value) == "number" then
                    expiry = math.max(expiry, value == 0 and math.huge or value)
                else
                    -- An actual identifier lookup returned a matching aura;
                    -- its hidden timer is not evidence that the buff is absent.
                    expiry = math.max(expiry, self.expires, now + 0.3)
                end
            end
            -- This runs even when every TMW group/icon is hidden. Never
            -- enumerate indexed auras during combat or an aura restriction.
            if not restricted and not combat and auras.GetAuraDataByIndex then
                local readable, ended = true, false
                for index = 1, 255 do
                    local aura, ok = Read(auras.GetAuraDataByIndex, "player", index, "HELPFUL")
                    if not ok then readable = false; break end
                    if not aura then ended = true; break end
                    local name, id = aura.name, aura.spellId
                    if not Plain(name) or not Plain(id) then
                        readable = false
                    elseif names[name] or known[id] then
                        Observe(aura)
                    end
                end
                complete = readable and ended
            end
            if not complete then
                for name in pairs(names) do
                    local aura = Read(auras.GetAuraDataBySpellName, "player", name, "HELPFUL")
                    if aura then Observe(aura) end
                end
                for _, id in ipairs(ids) do
                    local aura = Read(auras.GetUnitAuraBySpellID, "player", id)
                    if not aura then aura = Read(auras.GetPlayerAuraBySpellID, id) end
                    if aura then Observe(aura) end
                end
            end
            if expiry > now then
                self.expires = expiry
            elseif complete then
                self.expires, self.instance = 0, nil
            end
            self.lastChecked = now
        end
        function tracker:IsFed()
            self:Refresh(false)
            return self.expires > GetTime()
        end

        -- Own, unprotected observer only: no global hooks or action-bar calls.
        local frame = CreateFrame("Frame")
        frame:RegisterEvent("PLAYER_ENTERING_WORLD")
        frame:RegisterEvent("PLAYER_REGEN_ENABLED")
        frame:RegisterEvent("PLAYER_REGEN_DISABLED")
        frame:RegisterUnitEvent("UNIT_AURA", "player")
        frame:SetScript("OnEvent", function(_, event, unit, update)
            if event == "UNIT_AURA" and unit == "player" then tracker:ObserveUpdate(update) end
            tracker:Refresh(true)
        end)
        frame:SetScript("OnUpdate", function() tracker:Refresh(false) end)
        tracker.frame = frame
        tracker:Refresh(true)
        return tracker
    end

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local db = TellMeWhenDB
        if not db then return end
        TMW.ForeverFoodTrackerV3 = TMW.ForeverFoodTrackerV3 or CreateTracker(db)
        local condition = '-- ForeverFoodDetectionV3\nreturn TMW.ForeverFoodTrackerV3:IsFed()'
        for _, profile in pairs(db.profiles or {}) do
            for _, group in pairs(profile.Groups or {}) do
                for _, icon in pairs(group.Icons or {}) do
                    if icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                        for _, list in ipairs({icon.Conditions or {}, icon.UnitConditions or {}}) do
                            for _, check in pairs(list) do
                                if type(check) == "table" and check.Type == "LUA" and type(check.Name) == "string"
                                    and (check.Name:find("ForeverFood", 1, true)) then
                                    check.Name = condition
                                end
                            end
                        end
                    end
                end
            end
        end
    end)
end


-- ForeverPartyIntellectV1: one-time import of ordinary TellMeWhen settings.
-- Buff detection, unit filtering, color and positioning remain native TMW features.
do
    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local db = TellMeWhenDB
        if not db or not db.profiles then return end
        local ru = GetLocale() == "ruRU"
        for _, profile in pairs(db.profiles) do
            if not profile.ForeverPartyIntellectV1 then
                local sourceIcon, sourceGroup
                local alreadyInstalled = false
                for _, group in pairs(profile.Groups or {}) do
                    if group.ForeverPartyIntellectV1 then alreadyInstalled = true end
                    for _, icon in pairs(group.Icons or {}) do
                        if icon.Type == "buffcheck" and icon.Enabled
                            and (not icon.Unit or icon.Unit == "player")
                            and type(icon.Name) == "string"
                            and (";" .. icon.Name:gsub("%s", "") .. ";"):find(";1459;", 1, true) then
                            sourceIcon, sourceGroup = icon, group
                        end
                    end
                end
                if alreadyInstalled then
                    profile.ForeverPartyIntellectV1 = true
                elseif sourceIcon then
                    local groups = profile.Groups
                    local index = profile.NumGroups or 0
                    for key in pairs(groups) do
                        if type(key) == "number" and key > index then index = key end
                    end
                    index = index + 1
                    if not sourceIcon.GUID or sourceIcon.GUID == "" then
                        sourceIcon.GUID = TMW:GenerateGUID("icon", TMW.CONST.GUID_SIZE)
                    end
                    -- A separate group can be smaller than the personal icon,
                    -- and stays visible when the personal buff is already present.
                    local group = groups[index] or {}
                    group.Name = ru and "Интеллект группы" or "Party Intellect"
                    group.ForeverPartyIntellectV1 = true
                    group.Enabled, group.View = true, "icon"
                    group.GUID = TMW:GenerateGUID("group", TMW.CONST.GUID_SIZE)
                    group.Rows, group.Columns = 1, 1
                    group.Scale = (sourceGroup.Scale or 1) * 0.55
                    group.Alpha, group.OnlyInCombat = 1, false
                    group.Point = {
                        point = "LEFT", relativeTo = sourceIcon.GUID,
                        relativePoint = "RIGHT", x = 5, y = 0,
                    }
                    group.Conditions = {
                        {Type = "ALIVE", Unit = "player"},
                        {Type = "GROUP2", BitFlags = {[2] = true}},
                        n = 2,
                    }
                    group.Icons = {
                        {
                            Enabled = true, Type = "buffcheck",
                            Name = sourceIcon.Name, Unit = "party1-4",
                            BuffOrDebuff = "HELPFUL", OnlyMine = false,
                            HideWhileSecret = false,
                            CustomTex = "Interface\\Icons\\Spell_Holy_ArcaneIntellect",
                            ShowTimer = false, ShowTimerText = false,
                            States = {
                                {Alpha = 1, Color = "ff80dfff"},
                                {Alpha = 0},
                            },
                            -- Ignore disconnected or unobservable teammates;
                            -- buffcheck already excludes dead/ghost units itself.
                            UnitConditions = {
                                {Type = "LUA", Unit = "unit", Name =
                                    "return UnitIsConnected(thisunit) and UnitIsVisible(thisunit)"},
                                n = 1,
                            },
                            SettingsPerView = {icon = {
                                TextLayout = "icon1",
                                Texts = {ru and "|cff80dfffГр|r" or "|cff80dfffGrp|r", ""},
                            }},
                        },
                    }
                    groups[index] = group
                    profile.NumGroups = index
                    profile.ForeverPartyIntellectV1 = true
                end
            end
        end
    end)
end


-- ForeverMageArmorNativeV1: import a native buffcheck configuration once.
-- No runtime buff scanner or additional addon is needed.
do
    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local mage = profiles and profiles["Nixie Spellwick"]
        if not mage or mage.ForeverMageArmorNativeV1 then return end

        for _, group in pairs(mage.Groups or {}) do
            if group.GUID == "TMW:group:1g=_Kd66NEaE" or group.Name == "Бафы мага" then
                for _, icon in pairs(group.Icons or {}) do
                    local names = type(icon.Name) == "string" and (";" .. icon.Name:gsub("%s", "") .. ";") or ""
                    if icon.Type == "buffcheck" and names:find(";168;", 1, true) then
                        -- A temporary absorb is not a substitute for a long-term armor buff.
                        icon.Name = "168; 7300; 7301; 7302; 7320; 10219; 10220; 6117; 22782; 22783"
                        icon.Unit, icon.BuffOrDebuff, icon.OnlyMine = "player", "HELPFUL", false
                        icon.Enabled, icon.HideWhileSecret = true, false
                        icon.CustomTex = "Interface\\Icons\\Spell_Frost_FrostArmor02"
                        icon.States = icon.States or {}
                        icon.States[1] = icon.States[1] or {}
                        icon.States[2] = icon.States[2] or {}
                        icon.States[1].Alpha, icon.States[2].Alpha = 1, 0
                        mage.ForeverMageArmorNativeV1 = true
                        return
                    end
                end
            end
        end
    end)
end


-- ForeverMageArmorNativeV2: native group observation + native condition icon.
do
    local observer = "-- ForeverMageArmorObserverV2: native TellMeWhen GROUP Lua condition.\n-- Group conditions run while its combat-only icons are hidden.\nlocal group = thisobj\nlocal cache = group.ForeverMageArmorV2\nif not cache then\n    cache = {status = \"unknown\", nextCheck = 0, ids = {}, names = {}}\n    group.ForeverMageArmorV2 = cache\n    local function plain(value)\n        return not (issecretvalue and issecretvalue(value))\n            and not (type(value) == \"table\" and issecrettable and issecrettable(value))\n    end\n    local function read(api, ...)\n        if type(api) ~= \"function\" then return nil, false end\n        local ok, result = pcall(api, ...)\n        if not ok or not plain(result) then return nil, false end\n        if result == nil then return nil, true end\n        if type(result) ~= \"table\" then return nil, false end\n        return result, true\n    end\n    local function spellName(id)\n        if C_Spell and C_Spell.GetSpellName then\n            local ok, name = pcall(C_Spell.GetSpellName, id)\n            if ok and plain(name) and type(name) == \"string\" and name ~= \"\" then return name end\n        end\n    end\n    for _, id in ipairs({168, 7300, 7301, 7302, 7320, 10219, 10220, 6117, 22782, 22783}) do\n        cache.ids[id] = true\n        local name = spellName(id)\n        if name then cache.names[name] = true end\n    end\n    function cache:Observe(aura, now)\n        local id = aura.spellId\n        if plain(id) and type(id) == \"number\" then self.ids[id] = true end\n        local expiry = aura.expirationTime\n        if plain(expiry) and type(expiry) == \"number\" then\n            self.expires = expiry == 0 and math.huge or expiry\n        elseif self.status ~= \"present\" then\n            self.expires = nil\n        end\n        -- Identifier queries already selected this armor. Other fields such as\n        -- isHelpful / auraInstanceID can be secret without disproving presence.\n        self.status = \"present\"\n    end\n    function cache:Refresh(force)\n        local now = GetTime()\n        if not force and now < self.nextCheck then return end\n        self.nextCheck = now + 0.2\n        local combat = UnitAffectingCombat(\"player\")\n        local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false\n        local auras = C_UnitAuras or {}\n        local complete, found = false, false\n        if not combat and not restricted and auras.GetAuraDataByIndex then\n            local valid, ended = true, false\n            for index = 1, 255 do\n                local aura, ok = read(auras.GetAuraDataByIndex, \"player\", index, \"HELPFUL\")\n                if not ok then valid = false; break end\n                if not aura then ended = true; break end\n                local id, name = aura.spellId, aura.name\n                if plain(id) and type(id) == \"number\" and self.ids[id]\n                    or plain(name) and type(name) == \"string\" and self.names[name] then\n                    self:Observe(aura, now); found = true\n                elseif not plain(id) or not plain(name) then\n                    valid = false\n                end\n            end\n            complete = valid and ended\n        end\n        if not complete then\n            for id in pairs(self.ids) do\n                local aura = read(auras.GetPlayerAuraBySpellID, id)\n                if not aura then aura = read(auras.GetUnitAuraBySpellID, \"player\", id) end\n                if aura then self:Observe(aura, now); found = true end\n            end\n            for name in pairs(self.names) do\n                local aura = read(auras.GetAuraDataBySpellName, \"player\", name, \"HELPFUL\")\n                if aura then self:Observe(aura, now); found = true end\n            end\n        end\n        if complete and not found then\n            self.status, self.expires = \"missing\", nil\n        elseif not found and self.status == \"present\" and self.expires and self.expires <= now then\n            self.status, self.expires = \"missing\", nil\n        end\n        -- An unreadable/nil combat lookup alone never means \"missing\".\n    end\n    local frame = CreateFrame(\"Frame\")\n    frame:RegisterUnitEvent(\"UNIT_AURA\", \"player\")\n    frame:RegisterUnitEvent(\"UNIT_SPELLCAST_SUCCEEDED\", \"player\")\n    frame:RegisterEvent(\"PLAYER_REGEN_ENABLED\")\n    frame:RegisterEvent(\"PLAYER_REGEN_DISABLED\")\n    frame:RegisterEvent(\"PLAYER_ENTERING_WORLD\")\n    frame:SetScript(\"OnEvent\", function(_, event, unit, _, id)\n        if event == \"UNIT_SPELLCAST_SUCCEEDED\" and unit == \"player\" and plain(id) and type(id) == \"number\" then\n            local name = spellName(id)\n            if cache.ids[id] or name and cache.names[name] then\n                -- A confirmed successful self-armor cast invalidates an older\n                -- missing result, even when the aura payload is restricted.\n                -- Its timer remains unknown until an actual aura supplies it.\n                cache.ids[id] = true\n                cache.status, cache.expires = \"present\", nil\n            end\n        end\n        cache:Refresh(true)\n    end)\n    cache.frame = frame\nend\ncache:Refresh(false)\nreturn true\n"
    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local mage = profiles and profiles["Nixie Spellwick"]
        if not mage or mage.ForeverMageArmorNativeV2 then return end
        for _, group in pairs(mage.Groups or {}) do
            if group.GUID == "TMW:group:1g=_Kd66NEaE" then
                for _, icon in pairs(group.Icons or {}) do
                    if icon.Type == "buffcheck" and type(icon.Name) == "string"
                        and (";" .. icon.Name:gsub("%s", "") .. ";"):find(";168;", 1, true) then
                        -- Observe first, even when another group condition fails.
                        local previous = group.Conditions or {}
                        local conditions = {{Type = "LUA", Name = observer, AndOr = "AND"}}
                        for index = 1, previous.n or #previous do conditions[index + 1] = previous[index] end
                        conditions.n = (previous.n or #previous) + 1
                        group.Conditions = conditions
                        icon.Type = "conditionicon"
                        icon.Enabled, icon.HideWhileSecret = true, false
                        icon.CustomTex = "Interface\\Icons\\Spell_Frost_FrostArmor02"
                        icon.Conditions = {{Type = "LUA", Name =
                            "-- ForeverMageArmorPresenceV2\nlocal cache = thisobj.group.ForeverMageArmorV2\nreturn cache ~= nil and cache.status == \"missing\""}, n = 1}
                        icon.States = icon.States or {}
                        icon.States[1], icon.States[2] = icon.States[1] or {}, icon.States[2] or {}
                        icon.States[1].Alpha, icon.States[2].Alpha = 1, 0
                        mage.ForeverMageArmorNativeV2 = true
                        return
                    end
                end
            end
        end
    end)
end


-- ForeverIntellectNativeV2: repair personal and party reminders using TMW settings.
do
    local observer = "-- ForeverIntellectObserverV2: native TellMeWhen GROUP Lua condition.\nlocal cache = TMW.ForeverIntellectV2\nif not cache then\n    cache = {people = {}, rows = {}, ids = {}, names = {}, nextCheck = 0}\n    TMW.ForeverIntellectV2 = cache\n    local function plain(v)\n        return not (issecretvalue and issecretvalue(v))\n            and not (type(v) == \"table\" and issecrettable and issecrettable(v))\n    end\n    local function read(api, ...)\n        if type(api) ~= \"function\" then return nil, false end\n        local ok, aura = pcall(api, ...)\n        if not ok or not plain(aura) then return nil, false end\n        if aura == nil then return nil, true end\n        return type(aura) == \"table\" and aura or nil, type(aura) == \"table\"\n    end\n    for _, id in ipairs({1459, 1460, 1461, 10156, 10157, 23028}) do\n        cache.ids[id] = true\n        if C_Spell and C_Spell.GetSpellName then\n            local ok, name = pcall(C_Spell.GetSpellName, id)\n            if ok and plain(name) and type(name) == \"string\" and name ~= \"\" then cache.names[name] = true end\n        end\n    end\n    function cache:Observe(record, aura)\n        local id, expiry = aura.spellId, aura.expirationTime\n        if plain(id) and type(id) == \"number\" then self.ids[id], record.id = true, id end\n        if plain(expiry) and type(expiry) == \"number\" then\n            record.expires = expiry == 0 and math.huge or expiry\n        elseif record.status ~= \"present\" then\n            record.expires = nil\n        end\n        record.status = \"present\"\n    end\n    function cache:ReadUnit(unit, record, now, restricted)\n        local api = C_UnitAuras or {}\n        local found, complete = false, false\n        if not restricted and not UnitAffectingCombat(unit) and api.GetAuraDataByIndex then\n            local valid, ended = true, false\n            for index = 1, 255 do\n                local aura, ok = read(api.GetAuraDataByIndex, unit, index, \"HELPFUL\")\n                if not ok then valid = false; break end\n                if not aura then ended = true; break end\n                local id, name = aura.spellId, aura.name\n                if plain(id) and type(id) == \"number\" and self.ids[id]\n                    or plain(name) and type(name) == \"string\" and self.names[name] then\n                    self:Observe(record, aura); found = true\n                elseif not plain(id) or not plain(name) then\n                    valid = false\n                end\n            end\n            complete = valid and ended\n        end\n        if not complete then\n            local function query(id)\n                local aura\n                if unit == \"player\" then aura = read(api.GetPlayerAuraBySpellID, id) end\n                if not aura then aura = read(api.GetUnitAuraBySpellID, unit, id) end\n                if aura then self:Observe(record, aura); return true end\n            end\n            if record.id then found = query(record.id) or found end\n            if not found then\n                for id in pairs(self.ids) do\n                    if id ~= record.id and query(id) then found = true; break end\n                end\n            end\n            if not found then\n                for name in pairs(self.names) do\n                    local aura = read(api.GetAuraDataBySpellName, unit, name, \"HELPFUL\")\n                    if aura then self:Observe(record, aura); found = true; break end\n                end\n            end\n        end\n        if complete and not found then\n            record.status, record.expires = \"missing\", nil\n        elseif not found and record.status == \"present\" and record.expires and record.expires <= now then\n            record.status, record.expires = \"missing\", nil\n        end\n    end\n    function cache:Refresh()\n        local now = GetTime()\n        if now < self.nextCheck then return end\n        self.nextCheck = now + 0.25\n        local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false\n        local rows, people = {}, {}\n        for _, unit in ipairs({\"player\", \"party1\", \"party2\", \"party3\", \"party4\"}) do\n            if unit == \"player\" or IsInGroup() and not IsInRaid() then\n                if UnitExists(unit) and UnitIsConnected(unit) and UnitIsVisible(unit) and not UnitIsDeadOrGhost(unit) then\n                    local guid = UnitGUID(unit)\n                    if plain(guid) and type(guid) == \"string\" then\n                        -- Party slots are reused. Never transfer a previous member's buff state.\n                        local record = self.people[guid] or {status = \"unknown\"}\n                        rows[unit], people[guid] = record, record\n                        self:ReadUnit(unit, record, now, restricted)\n                    end\n                end\n            end\n        end\n        self.rows, self.people = rows, people\n    end\n    function cache:MissingSelf()\n        local record = self.rows.player\n        return record ~= nil and record.status == \"missing\"\n    end\n    function cache:MissingParty()\n        if not IsInGroup() or IsInRaid() then return false end\n        for index = 1, 4 do\n            local record = self.rows[\"party\" .. index]\n            if record and record.status == \"missing\" then return true end\n        end\n        return false\n    end\n    local function recipient(target)\n        if not plain(target) or type(target) ~= \"string\" or target == \"\" then return end\n        local match\n        for unit in pairs(cache.rows) do\n            local name, realm = UnitName(unit)\n            if plain(name) and type(name) == \"string\" then\n                local full = plain(realm) and type(realm) == \"string\" and realm ~= \"\" and name .. \"-\" .. realm or name\n                if target == name or target == full then\n                    local guid = UnitGUID(unit)\n                    if not plain(guid) or type(guid) ~= \"string\" or match then return end\n                    match = guid\n                end\n            end\n        end\n        return match\n    end\n    local frame = CreateFrame(\"Frame\")\n    frame:RegisterEvent(\"UNIT_AURA\")\n    frame:RegisterEvent(\"GROUP_ROSTER_UPDATE\")\n    frame:RegisterEvent(\"PLAYER_ENTERING_WORLD\")\n    frame:RegisterEvent(\"PLAYER_REGEN_ENABLED\")\n    frame:RegisterEvent(\"PLAYER_REGEN_DISABLED\")\n    frame:RegisterUnitEvent(\"UNIT_SPELLCAST_SENT\", \"player\")\n    frame:RegisterUnitEvent(\"UNIT_SPELLCAST_SUCCEEDED\", \"player\")\n    frame:SetScript(\"OnEvent\", function(_, event, unit, a, b, c)\n        if event == \"UNIT_AURA\" and unit ~= \"player\" and unit ~= \"party1\" and unit ~= \"party2\"\n            and unit ~= \"party3\" and unit ~= \"party4\" then return end\n        if event == \"UNIT_SPELLCAST_SENT\" and unit == \"player\" then\n            cache.pending = nil\n            if plain(b) and type(b) == \"string\" and plain(c) and type(c) == \"number\" and cache.ids[c] then\n                cache.pending = {cast = b, spell = c, guid = recipient(a)}\n            end\n        elseif event == \"UNIT_SPELLCAST_SUCCEEDED\" and unit == \"player\" then\n            local pending = cache.pending\n            if pending and plain(a) and plain(b) and pending.cast == a and pending.spell == b then\n                local record = pending.guid and cache.people[pending.guid]\n                if record then record.status, record.expires = \"present\", nil end\n                if b == 23028 then\n                    -- Brilliance is a group buff, but range/recipients can be hidden.\n                    -- Do not pretend to know which unobservable teammates received it.\n                    for _, row in pairs(cache.rows) do\n                        if row.status == \"missing\" then row.status = \"unknown\" end\n                    end\n                end\n            end\n            cache.pending = nil\n        end\n        -- Coalesce event bursts; the native group condition refreshes on the next TMW tick.\n        cache.nextCheck = 0\n    end)\n    cache.frame = frame\nend\ncache:Refresh()\nreturn true\n"
    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local profiles = TellMeWhenDB and TellMeWhenDB.profiles
        local profile = profiles and profiles["Nixie Spellwick"]
        if not profile or profile.ForeverIntellectNativeV2 then return end
        local personal, main, party
        for _, group in pairs(profile.Groups or {}) do
            if group.ForeverPartyIntellectV1 or group.ForeverPartyIntellectV2 then party = group end
            if group.GUID == "TMW:group:1g=_Kd66NEaE" then
                for _, icon in pairs(group.Icons or {}) do
                    if icon.Type == "buffcheck" and type(icon.Name) == "string"
                        and (";" .. icon.Name:gsub("%s", "") .. ";"):find(";1459;", 1, true) then
                        personal, main = icon, group
                    end
                end
            end
        end
        if not personal then return end
        if not personal.GUID or personal.GUID == "" then personal.GUID = TMW:GenerateGUID("icon", TMW.CONST.GUID_SIZE) end
        if not party then
            local index = profile.NumGroups or 0
            for key in pairs(profile.Groups) do if type(key) == "number" and key > index then index = key end end
            index = index + 1
            party = {
                Name = GetLocale() == "ruRU" and "Интеллект группы" or "Party Intellect",
                GUID = TMW:GenerateGUID("group", TMW.CONST.GUID_SIZE),
                Enabled = true, View = "icon", Rows = 1, Columns = 1, Alpha = 1,
                Scale = (main.Scale or 1) * 0.55, OnlyInCombat = false,
                Point = {point = "LEFT", relativeTo = personal.GUID, relativePoint = "RIGHT", x = 5, y = 0},
                Conditions = {{Type = "ALIVE", Unit = "player"}, {Type = "GROUP2", BitFlags = {[2] = true}}, n = 2},
                Icons = {{Enabled = true, SettingsPerView = {icon = {TextLayout = "icon1",
                    Texts = {GetLocale() == "ruRU" and "|cff80dfffГр|r" or "|cff80dfffGrp|r", ""}}}}},
            }
            profile.Groups[index], profile.NumGroups = party, index
        end
        local function observe(group)
            local previous = group.Conditions or {}
            local list = {{Type = "LUA", Name = observer, AndOr = "AND"}}
            for index = 1, previous.n or #previous do list[index + 1] = previous[index] end
            list.n = (previous.n or #previous) + 1
            group.Conditions = list
        end
        local function indicator(icon, method, color)
            icon.Type, icon.Enabled, icon.HideWhileSecret = "conditionicon", true, false
            icon.CustomTex = "Interface\\Icons\\Spell_Holy_ArcaneIntellect"
            icon.Conditions = {{Type = "LUA", Name = "-- ForeverIntellectPresenceV2\nlocal cache = TMW.ForeverIntellectV2\nreturn cache ~= nil and cache:" .. method .. "()"}, n = 1}
            icon.States = icon.States or {}
            icon.States[1], icon.States[2] = icon.States[1] or {}, icon.States[2] or {}
            icon.States[1].Alpha, icon.States[1].Color, icon.States[2].Alpha = 1, color, 0
        end
        observe(main)
        observe(party)
        indicator(personal, "MissingSelf", "ffff8d8d")
        party.Icons = party.Icons or {}
        party.Icons[1] = party.Icons[1] or {}
        indicator(party.Icons[1], "MissingParty", "ff80dfff")
        party.ForeverPartyIntellectV2 = true
        profile.ForeverIntellectNativeV2 = true
    end)
end


-- ForeverPartyCurseV1: one-time import of native TellMeWhen settings.
-- All aura handling and compositing are performed by installed TMW types.
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local types = TMW.Types
    if not TMW.hasAuraContainers or not types or not types.buffcontainer
        or not types.meta or not types.meta.Stack then return end
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local profile = profiles and rawget(profiles, "Nixie Spellwick")
    if not profile or profile.ForeverPartyCurseInstalledV1 then return end
    local groups, party = profile.Groups
    if type(groups) ~= "table" then return end
    for _, group in pairs(groups or {}) do
        if type(group) == "table" and (group.ForeverPartyIntellectV2 or group.ForeverPartyIntellectV1) then party = group; break end
    end
    if not party or not party.GUID or party.GUID == "" then return end

    local function Apply(destination, source)
        for key, value in pairs(source) do
            if type(value) == "table" then
                -- AceDB's native condition default BitFlags is the number 0.
                -- A table-form flag set must replace it before descending.
                if type(destination[key]) ~= "table" then destination[key] = {} end
                Apply(destination[key], value)
            else destination[key] = value end
        end
    end
    local function GUID(kind) return TMW:GenerateGUID(kind, TMW.CONST.GUID_SIZE) end
    local function Conditions()
        return {{Type="ALIVE", Unit="player"}, {Type="GROUP2", BitFlags={[2]=true}}, n=2}
    end
    local function Text(ru, en) return GetLocale() == "ruRU" and ru or en end
    local declared = profile.NumGroups or 0
    local index, abandoned = declared, {}
    for key, group in pairs(groups) do
        if type(key) == "number" then
            -- Earlier interrupted imports left our inactive source groups
            -- beyond NumGroups. Keep every active or unrelated user group.
            if key > declared and type(group) == "table"
                and (group.ForeverPartyCurseSourcesV1 or group.ForeverPartyCurseV1) then
                abandoned[#abandoned+1] = key
            elseif key > index then index = key end
        end
    end
    local sourceGUID, hostGUID = GUID("group"), GUID("group")
    local references, icons = {}, {}
    for i, unit in ipairs({"player", "party1", "party2", "party3", "party4"}) do
        local id = GUID("icon")
        references[i] = id
        icons[i] = {
            GUID=id, Enabled=true, Type="buffcontainer", Unit=unit, Name="",
            BuffOrDebuff="HARMFUL", DispelType={Curse=true}, ExtraFilter={},
            OnlyMine=false, Stealable=false, AuraSort="DEFAULT", AuraMaxDuration=0,
            ShowTimer=false, ShowTimerText=false, FakeHidden=true,
            CustomTex=TMW.DS and TMW.DS.Curse or "Interface\\Icons\\spell_shadow_curseofsargeras",
            States={{Alpha=1, Color="ffffffff"}, {Alpha=0}},
            SettingsPerView={icon={TextLayout="icon1", Texts={"", ""}}},
            Conditions={{Type="LUA", Name=string.format(
                'local unit = %q\nreturn UnitExists(unit) and UnitIsConnected(unit) '
                .. 'and UnitIsVisible(unit) and not UnitIsDeadOrGhost(unit) '
                .. 'and UnitCanAssist("player", unit)', unit)}, n=1},
        }
    end
    local scale = party.Scale or 0.7
    -- Build complete definitions before touching the AceDB-backed groups.
    local sourceSettings = {
        GUID=sourceGUID, Name=Text("Проклятия: участники группы", "Curses: Party Members"),
        ForeverPartyCurseSourcesV1=true, Enabled=true, View="icon",
        Rows=1, Columns=5, Scale=scale, Alpha=1, OnlyInCombat=false,
        -- These components are fake-hidden at their own locations. The native
        -- stacked meta takes them into its one cell while the UI is locked.
        Point={point="LEFT", relativeTo=hostGUID, relativePoint="RIGHT", x=5, y=0},
        Conditions=Conditions(), Icons=icons,
    }
    local hostSettings = {
        GUID=hostGUID, Name=Text("Проклятие группы", "Party Curse"),
        ForeverPartyCurseV1=true, Enabled=true, View="icon",
        Rows=1, Columns=1, Scale=scale, Alpha=1, OnlyInCombat=false,
        Point={point="LEFT", relativeTo=party.GUID, relativePoint="RIGHT", x=5, y=0},
        Conditions=Conditions(),
        Icons={{GUID=GUID("icon"), Enabled=true, Type="meta", Stacked=true,
            CheckNext=false, Sort=false, Icons=references,
            SettingsPerView={icon={TextLayout="icon1", Texts={"", ""}}}}},
    }
    for _, key in ipairs(abandoned) do groups[key] = nil end
    local sources = groups[index+1] or {}
    sources.ForeverPartyCurseSourcesV1 = true
    Apply(sources, sourceSettings)
    local host = groups[index+2] or {}
    host.ForeverPartyCurseV1 = true
    Apply(host, hostSettings)
    groups[index+1], groups[index+2] = sources, host
    profile.NumGroups = index+2
    profile.ForeverPartyCurseInstalledV1 = true
end)

-- ForeverPaladinRemindersV1: native TellMeWhen settings for Alden Silverbrook.
do
 local observer = [=[local function ObserveWeapon()
local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverPaladinWeaponInCombat == inCombat and now < (icon.ForeverPaladinWeaponNextCheck or 0) then
    return icon.ForeverPaladinWeaponSatisfied
end
icon.ForeverPaladinWeaponInCombat = inCombat
icon.ForeverPaladinWeaponNextCheck = now + 0.2

local oils = {
    [13]=true,[14]=true,[19]=true,[20]=true,[21]=true,[39]=true,[40]=true,
    [483]=true,[484]=true,[1643]=true,[1703]=true,[2506]=true,[2684]=true,[7098]=true,
    [25] = true, [26] = true, -- Shadow Oil and Frost Oil
    [2623] = true, [2624] = true, [2625] = true, [2626] = true,
    [2627] = true, [2628] = true, [2629] = true, -- Wizard and Mana Oils
}

local function Readable(value)
    return not (issecretvalue and issecretvalue(value))
        and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function Read(api, ...)
    if api then
        local ok, value = pcall(api, ...)
        if ok and Readable(value) then
            return value
        end
    end
end

local function IsID(value)
    return Readable(value) and type(value) == "number" and value > 0
end

local function CheckOil()
    if not C_Item or not ItemLocation then return true end
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    if Read(C_Item.DoesItemExist, location) ~= true then return true end
    local guid = Read(C_Item.GetItemGUID, location)
    if not guid then return true end

    local id, remaining
    local enchants = Read(C_Item.GetWeaponEnchantInfo, Enum.WeaponSlot.MainHand)
    if type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if Readable(enchant) and Readable(enchant.hasEnchant) and enchant.hasEnchant
                and Readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and IsID(enchant.enchantID) then
                id, remaining = enchant.enchantID, enchant.timeLeft
                if oils[id] then break end
            end
        end
    end
    if not id and C_PaperDollInfo then
        local enchant = Read(C_PaperDollInfo.GetTemporaryEnchantmentInfo, INVSLOT_MAINHAND)
        if enchant and IsID(enchant.enchantID) then
            id, remaining = enchant.enchantID, enchant.remainingTimeMs
        end
    end
    if not id and GetWeaponEnchantInfo then
        local ok, active, ms, _, enchantID = pcall(GetWeaponEnchantInfo)
        if ok and Readable(active) and active and IsID(enchantID) then
            id, remaining = enchantID, ms
        end
    end

    local expiry = icon.ForeverPaladinWeaponWeaponGUID == guid and icon.ForeverPaladinWeaponExpiry
    if id and oils[id] then
        if Readable(remaining) and type(remaining) == "number" and remaining > 0 then
            expiry = now + remaining / 1000
        end
        icon.ForeverPaladinWeaponWeaponGUID, icon.ForeverPaladinWeaponExpiry = guid, expiry or math.huge
        return true
    end
    if id or not inCombat then
        icon.ForeverPaladinWeaponWeaponGUID, icon.ForeverPaladinWeaponExpiry = nil, nil
        return false
    end
    -- Empty combat responses can hide active temporary enchants; use the last
    -- readable expiry only if it belongs to the weapon currently equipped.
    return expiry and expiry > now or false
end

icon.ForeverPaladinWeaponSatisfied = CheckOil()
return icon.ForeverPaladinWeaponSatisfied
end
thisobj.ForeverPaladinWeaponPresent = ObserveWeapon()
return true
]=]
 TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
  local profile = TellMeWhenDB and TellMeWhenDB.profiles and rawget(TellMeWhenDB.profiles,"Alden Silverbrook")
  if not profile or profile.ForeverPaladinRemindersV1 then return end
  local function Text(ru,en)return GetLocale()=="ruRU" and ru or en end
  local function GUID(kind)return TMW:GenerateGUID(kind,TMW.CONST.GUID_SIZE)end
  local function Apply(dst,src)
   for k,v in pairs(src)do
    if type(v)=="table"then if type(dst[k])~="table"then dst[k]={}end;Apply(dst[k],v)
    else dst[k]=v end
   end
  end
  local function Aura(name,ids,texture)
   return {GUID=GUID("icon"),Enabled=true,Type="buffcheck",Name=ids,Unit="player",
    BuffOrDebuff="HELPFUL",OnlyMine=false,HideWhileSecret=false,CustomTex=texture,
    States={[1]={Alpha=1},[2]={Alpha=0}},
    SettingsPerView={icon={TextLayout="icon1",Texts={name,""}}}}
  end
  local icons={
   Aura(Text("Благословение","Blessing"),
    "19740;19834;19835;19836;19837;19838;25291;19742;19850;19852;19853;19854;25290;20217;20911;20912;20913;20914;19977;19978;19979;25782;25916;25894;25918;25898;25899;25890;1038;1022;5599;10278;1044;6940;20729",
    "Interface\\Icons\\Spell_Holy_FistOfJustice"),
   Aura(Text("Аура","Aura"),
    "465;10290;643;10291;1032;10292;10293;7294;10298;10299;10300;10301;19746;19876;19895;19896;19888;19897;19898;19891;19899;19900;32223",
    "Interface\\Icons\\Spell_Holy_DevotionAura")}
  icons[3]={GUID=GUID("icon"),Enabled=true,Type="conditionicon",CustomTex="Interface\\Icons\\INV_Potion_100",
   Conditions={{Type="LUA",Name="return thisobj.group.ForeverPaladinWeaponPresent == false"},n=1},
   States={[1]={Alpha=1},[2]={Alpha=0}},
   SettingsPerView={icon={TextLayout="icon1",Texts={Text("Камень / масло","Stone / Oil"),""}}}}
  local groups=profile.Groups
  if type(groups)~="table"then groups={};profile.Groups=groups end
  local index=profile.NumGroups or 0
  for key in pairs(groups)do if type(key)=="number"then index=math.max(index,key)end end
  index=index+1
  local group=groups[index]or{}
  Apply(group,{GUID=GUID("group"),Name=Text("Бафы паладина","Paladin Buffs"),ForeverPaladinRemindersV1=true,
   Enabled=true,OnlyInCombat=true,View="icon",Rows=1,Columns=3,Scale=1.3,Alpha=1,
   Point={point="CENTER",relativeTo="UIParent",relativePoint="CENTER",x=-190,y=60},
   Conditions={{Type="LUA",Name=observer},{Type="ALIVE",Unit="player"},
    {Type="LUA",Name="return select(2, UnitClass('player')) == 'PALADIN'"},n=3},Icons=icons})
  groups[index]=group;profile.NumGroups=index
  profile.Locked=true
  profile.ForeverPaladinRemindersV1=true
 end)
end

-- ForeverPaladinPresenceV2: fix restricted buff reads and use active aura form.
do
 local observer=[=[-- ForeverPaladinBlessingObserverV2: native TellMeWhen GROUP Lua condition.
-- Group conditions run while its combat-only icons are hidden.
local group = thisobj
local cache = group.ForeverPaladinBlessingV2
if not cache then
    cache = {status = "unknown", nextCheck = 0, ids = {}, names = {}}
    group.ForeverPaladinBlessingV2 = cache
    local function plain(value)
        return not (issecretvalue and issecretvalue(value))
            and not (type(value) == "table" and issecrettable and issecrettable(value))
    end
    local function read(api, ...)
        if type(api) ~= "function" then return nil, false end
        local ok, result = pcall(api, ...)
        if not ok or not plain(result) then return nil, false end
        if result == nil then return nil, true end
        if type(result) ~= "table" then return nil, false end
        return result, true
    end
    local function spellName(id)
        if C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, id)
            if ok and plain(name) and type(name) == "string" and name ~= "" then return name end
        end
    end
    for _, id in ipairs({19740,19834,19835,19836,19837,19838,25291,19742,19850,19852,19853,19854,25290,20217,20911,20912,20913,20914,19977,19978,19979,25782,25916,25894,25918,25898,25899,25890,1038,1022,5599,10278,1044,6940,20729}) do
        cache.ids[id] = true
        local name = spellName(id)
        if name then cache.names[name] = true end
    end
    function cache:Observe(aura, now)
        local id = aura.spellId
        if plain(id) and type(id) == "number" then self.ids[id] = true end
        local expiry = aura.expirationTime
        if plain(expiry) and type(expiry) == "number" then
            self.expires = expiry == 0 and math.huge or expiry
        elseif self.status ~= "present" then
            self.expires = nil
        end
        -- Identifier queries already selected this armor. Other fields such as
        -- isHelpful / auraInstanceID can be secret without disproving presence.
        self.status = "present"
    end
    function cache:Refresh(force)
        local now = GetTime()
        if not force and now < self.nextCheck then return end
        self.nextCheck = now + 0.2
        local combat = UnitAffectingCombat("player")
        local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false
        local auras = C_UnitAuras or {}
        local complete, found = false, false
        if not combat and not restricted and auras.GetAuraDataByIndex then
            local valid, ended = true, false
            for index = 1, 255 do
                local aura, ok = read(auras.GetAuraDataByIndex, "player", index, "HELPFUL")
                if not ok then valid = false; break end
                if not aura then ended = true; break end
                local id, name = aura.spellId, aura.name
                if plain(id) and type(id) == "number" and self.ids[id]
                    or plain(name) and type(name) == "string" and self.names[name] then
                    self:Observe(aura, now); found = true
                elseif not plain(id) or not plain(name) then
                    valid = false
                end
            end
            complete = valid and ended
        end
        if not complete then
            for id in pairs(self.ids) do
                local aura = read(auras.GetPlayerAuraBySpellID, id)
                if not aura then aura = read(auras.GetUnitAuraBySpellID, "player", id) end
                if aura then self:Observe(aura, now); found = true end
            end
            for name in pairs(self.names) do
                local aura = read(auras.GetAuraDataBySpellName, "player", name, "HELPFUL")
                if aura then self:Observe(aura, now); found = true end
            end
        end
        if complete and not found then
            self.status, self.expires = "missing", nil
        elseif not found and self.status == "present" and self.expires and self.expires <= now then
            self.status, self.expires = "missing", nil
        end
        -- An unreadable/nil combat lookup alone never means "missing".
    end
    local frame = CreateFrame("Frame")
    frame:RegisterUnitEvent("UNIT_AURA", "player")
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    frame:SetScript("OnEvent", function(_, event, unit, _, id)
        if event == "UNIT_AURA" and unit ~= "player" then return end
        cache:Refresh(true)
    end)
    cache.frame = frame
end
cache:Refresh(false)
return true
]=]
 local aura=[=[-- Paladin auras are toggled forms: their active button is authoritative.
local function plain(v)return not(issecretvalue and issecretvalue(v))end
if not GetNumShapeshiftForms or not GetShapeshiftFormInfo then return false end
local ok,count=pcall(GetNumShapeshiftForms)
if not ok or not plain(count)or type(count)~="number"or count<=0 then return false end
local complete=true
for i=1,count do
 local success,_,active=pcall(GetShapeshiftFormInfo,i)
 if not success or not plain(active)or type(active)~="boolean"then complete=false
 elseif active then return false end
end
if GetShapeshiftForm then
 local success,index=pcall(GetShapeshiftForm)
 if not success or not plain(index)or type(index)~="number"then return false end
 if index>0 then return false end
end
return complete
]=]
 TMW:RegisterCallback("TMW_DB_INITIALIZED",function()
  local p=TellMeWhenDB and TellMeWhenDB.profiles and rawget(TellMeWhenDB.profiles,"Alden Silverbrook")
  if not p or p.ForeverPaladinPresenceV2 then return end
  for _,g in pairs(p.Groups or{})do
   if g.ForeverPaladinRemindersV1 then
    local conditions=g.Conditions or{};local n=conditions.n or #conditions
    n=n+1;conditions[n]={Type="LUA",Name=observer};conditions.n=n;g.Conditions=conditions
    local blessing=g.Icons and g.Icons[1];local auraIcon=g.Icons and g.Icons[2]
    if not blessing or not auraIcon then return end
    blessing.Type="conditionicon"
    blessing.Conditions={{Type="LUA",Name="local cache=thisobj.group.ForeverPaladinBlessingV2;return cache~=nil and cache.status=='missing'"},n=1}
    auraIcon.Type="conditionicon";auraIcon.Conditions={{Type="LUA",Name=aura},n=1}
    for _,icon in ipairs({blessing,auraIcon})do
     icon.HideWhileSecret=false;icon.States=icon.States or{}
     icon.States[1]=icon.States[1]or{};icon.States[2]=icon.States[2]or{}
     icon.States[1].Alpha=1;icon.States[2].Alpha=0
    end
    g.Rows=3;g.Columns=1
    p.ForeverPaladinPresenceV2=true
    return
   end
  end
 end)
end

-- ForeverPaladinWeaponSeparateV3: independent missing stone/oil icons.
do
 local observer=[=[do
local function ObserveWeapon()
local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverPaladinStoneInCombat == inCombat and now < (icon.ForeverPaladinStoneNextCheck or 0) then
    return icon.ForeverPaladinStoneSatisfied
end
icon.ForeverPaladinStoneInCombat = inCombat
icon.ForeverPaladinStoneNextCheck = now + 0.2

local oils = {[13]=true,[14]=true,[19]=true,[20]=true,[21]=true,[39]=true,[40]=true,[483]=true,[484]=true,[1643]=true,[1703]=true,[2506]=true,[2684]=true,[7098]=true}

local function Readable(value)
    return not (issecretvalue and issecretvalue(value))
        and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function Read(api, ...)
    if api then
        local ok, value = pcall(api, ...)
        if ok and Readable(value) then
            return value
        end
    end
end

local function IsID(value)
    return Readable(value) and type(value) == "number" and value > 0
end

local function CheckOil()
    if not C_Item or not ItemLocation then return true end
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    if Read(C_Item.DoesItemExist, location) ~= true then return true end
    local guid = Read(C_Item.GetItemGUID, location)
    if not guid then return true end

    local id, remaining
    local enchants = Read(C_Item.GetWeaponEnchantInfo, Enum.WeaponSlot.MainHand)
    if type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if Readable(enchant) and Readable(enchant.hasEnchant) and enchant.hasEnchant
                and Readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and IsID(enchant.enchantID) then
                id, remaining = enchant.enchantID, enchant.timeLeft
                if oils[id] then break end
            end
        end
    end
    if not id and C_PaperDollInfo then
        local enchant = Read(C_PaperDollInfo.GetTemporaryEnchantmentInfo, INVSLOT_MAINHAND)
        if enchant and IsID(enchant.enchantID) then
            id, remaining = enchant.enchantID, enchant.remainingTimeMs
        end
    end
    if not id and GetWeaponEnchantInfo then
        local ok, active, ms, _, enchantID = pcall(GetWeaponEnchantInfo)
        if ok and Readable(active) and active and IsID(enchantID) then
            id, remaining = enchantID, ms
        end
    end

    local expiry = icon.ForeverPaladinStoneWeaponGUID == guid and icon.ForeverPaladinStoneExpiry
    if id and oils[id] then
        if Readable(remaining) and type(remaining) == "number" then
            expiry = now + math.max(0, remaining) / 1000
        end
        icon.ForeverPaladinStoneWeaponGUID, icon.ForeverPaladinStoneExpiry = guid, expiry or (now + 0.6)
        return (expiry or (now + 0.6)) > now
    end
    if id or not inCombat then
        icon.ForeverPaladinStoneWeaponGUID, icon.ForeverPaladinStoneExpiry = nil, nil
        return false
    end
    -- Empty combat responses can hide active temporary enchants; use the last
    -- readable expiry only if it belongs to the weapon currently equipped.
    return expiry and expiry > now or false
end

icon.ForeverPaladinStoneSatisfied = CheckOil()
return icon.ForeverPaladinStoneSatisfied
end
thisobj.ForeverPaladinStonePresent = ObserveWeapon()

end
do
local function ObserveWeapon()
local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverPaladinOilInCombat == inCombat and now < (icon.ForeverPaladinOilNextCheck or 0) then
    return icon.ForeverPaladinOilSatisfied
end
icon.ForeverPaladinOilInCombat = inCombat
icon.ForeverPaladinOilNextCheck = now + 0.2

local oils = {[25]=true,[26]=true,[2623]=true,[2624]=true,[2625]=true,[2626]=true,[2627]=true,[2628]=true,[2629]=true}

local function Readable(value)
    return not (issecretvalue and issecretvalue(value))
        and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function Read(api, ...)
    if api then
        local ok, value = pcall(api, ...)
        if ok and Readable(value) then
            return value
        end
    end
end

local function IsID(value)
    return Readable(value) and type(value) == "number" and value > 0
end

local function CheckOil()
    if not C_Item or not ItemLocation then return true end
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    if Read(C_Item.DoesItemExist, location) ~= true then return true end
    local guid = Read(C_Item.GetItemGUID, location)
    if not guid then return true end

    local id, remaining
    local enchants = Read(C_Item.GetWeaponEnchantInfo, Enum.WeaponSlot.MainHand)
    if type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if Readable(enchant) and Readable(enchant.hasEnchant) and enchant.hasEnchant
                and Readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and IsID(enchant.enchantID) then
                id, remaining = enchant.enchantID, enchant.timeLeft
                if oils[id] then break end
            end
        end
    end
    if not id and C_PaperDollInfo then
        local enchant = Read(C_PaperDollInfo.GetTemporaryEnchantmentInfo, INVSLOT_MAINHAND)
        if enchant and IsID(enchant.enchantID) then
            id, remaining = enchant.enchantID, enchant.remainingTimeMs
        end
    end
    if not id and GetWeaponEnchantInfo then
        local ok, active, ms, _, enchantID = pcall(GetWeaponEnchantInfo)
        if ok and Readable(active) and active and IsID(enchantID) then
            id, remaining = enchantID, ms
        end
    end

    local expiry = icon.ForeverPaladinOilWeaponGUID == guid and icon.ForeverPaladinOilExpiry
    if id and oils[id] then
        if Readable(remaining) and type(remaining) == "number" then
            expiry = now + math.max(0, remaining) / 1000
        end
        icon.ForeverPaladinOilWeaponGUID, icon.ForeverPaladinOilExpiry = guid, expiry or (now + 0.6)
        return (expiry or (now + 0.6)) > now
    end
    if id or not inCombat then
        icon.ForeverPaladinOilWeaponGUID, icon.ForeverPaladinOilExpiry = nil, nil
        return false
    end
    -- Empty combat responses can hide active temporary enchants; use the last
    -- readable expiry only if it belongs to the weapon currently equipped.
    return expiry and expiry > now or false
end

icon.ForeverPaladinOilSatisfied = CheckOil()
return icon.ForeverPaladinOilSatisfied
end
thisobj.ForeverPaladinOilPresent = ObserveWeapon()

end
return true
]=]
 TMW:RegisterCallback("TMW_DB_INITIALIZED",function()
  local p=TellMeWhenDB and TellMeWhenDB.profiles and rawget(TellMeWhenDB.profiles,"Alden Silverbrook")
  if not p or p.ForeverPaladinWeaponSeparateV3 then return end
  for _,g in pairs(p.Groups or{})do
   if g.ForeverPaladinRemindersV1 and g.Icons and g.Icons[3]then
    local function Text(ru,en)return GetLocale()=="ruRU"and ru or en end
    g.Conditions[1].Name=observer
    local stone=g.Icons[3]
    stone.Type="conditionicon";stone.CustomTex="Interface\\Icons\\INV_Stone_SharpeningStone_01"
    stone.Conditions={{Type="LUA",Name="return thisobj.group.ForeverPaladinStonePresent == false"},n=1}
    stone.SettingsPerView=stone.SettingsPerView or{};stone.SettingsPerView.icon=stone.SettingsPerView.icon or{}
    stone.SettingsPerView.icon.TextLayout="icon1";stone.SettingsPerView.icon.Texts={Text("Заточка","Stone"),""}
    stone.States=stone.States or{};stone.States[1]={Alpha=1};stone.States[2]={Alpha=0}
    g.Icons[4]={GUID=TMW:GenerateGUID("icon",TMW.CONST.GUID_SIZE),Enabled=true,Type="conditionicon",
     CustomTex="Interface\\Icons\\INV_Potion_100",
     Conditions={{Type="LUA",Name="return thisobj.group.ForeverPaladinOilPresent == false"},n=1},
     States={[1]={Alpha=1},[2]={Alpha=0}},
     SettingsPerView={icon={TextLayout="icon1",Texts={Text("Масло","Oil"),""}}}}
    g.Rows=4;g.Columns=1;g.OnlyInCombat=true
    p.ForeverPaladinWeaponSeparateV3=true
    return
   end
  end
 end)
end

-- ForeverPaladinShamanParityV4: copy the owner's proven shaman stone icon.
do
 local function copy(value)
  if type(value)~="table"then return value end
  local result={};for k,v in pairs(value)do result[k]=copy(v)end;return result
 end
 TMW:RegisterCallback("TMW_DB_INITIALIZED",function()
  local profiles=TellMeWhenDB and TellMeWhenDB.profiles
  local p=profiles and rawget(profiles,"Alden Silverbrook")
  local shaman=profiles and rawget(profiles,"Richard Stormbeard")
  if not p or not shaman or p.ForeverPaladinShamanParityV4 then return end
  local source
  for _,group in pairs(shaman.Groups or{})do
   for _,icon in pairs(group.Icons or{})do
    local view=icon.SettingsPerView and icon.SettingsPerView.icon
    local code=icon.Conditions and icon.Conditions[1]and icon.Conditions[1].Name
    if icon.Type=="conditionicon"and view and view.Texts and view.Texts[1]=="Камень"
     and type(code)=="string"and code:find("local stones =",1,true)then source=icon;break end
   end
  end
  if not source then return end
  local function Text(ru,en)return GetLocale()=="ruRU"and ru or en end
  for _,group in pairs(p.Groups or{})do
   if group.ForeverPaladinRemindersV1 and group.Icons then
    for n=3,4 do
     local previous=group.Icons[n]
     local icon=copy(source)
     icon.GUID=previous and previous.GUID or TMW:GenerateGUID("icon",TMW.CONST.GUID_SIZE)
     icon.Enabled=true
     -- Keep the proven inverted native states: satisfied=hidden, missing=shown.
     icon.States=icon.States or{};icon.States[1]={Alpha=0};icon.States[2]={Alpha=1}
     -- Staff exclusion belongs to the shaman's temporary mana staff, not paladin.
     icon.Conditions={copy(source.Conditions[1]),n=1}
     icon.SettingsPerView=icon.SettingsPerView or{};icon.SettingsPerView.icon=icon.SettingsPerView.icon or{}
     icon.SettingsPerView.icon.Texts={n==3 and Text("Заточка","Stone")or Text("Масло","Oil"),""}
     if n==4 then
      local code=icon.Conditions[1].Name
      local first=assert(code:find("local stones =",1,true))
      local last=assert(code:find("}",first,true))
      code=code:sub(1,first-1).."local stones = {[25]=true,[26]=true,[2623]=true,[2624]=true,[2625]=true,[2626]=true,[2627]=true,[2628]=true,[2629]=true}"..code:sub(last+1)
      icon.Conditions[1].Name=code:gsub("ForeverStone","ForeverPaladinOilV4")
      icon.CustomTex="Interface\\Icons\\INV_Potion_100"
     else icon.CustomTex="Interface\\Icons\\INV_Stone_SharpeningStone_01"end
     group.Icons[n]=icon
    end
    -- Icons now execute the working shaman check themselves, with their own cache.
    -- Keep the independent blessing observer and all other group conditions.
    group.Conditions[1]={Type="LUA",Name="return true"}
    -- Like the shaman, evaluate the icons outside combat to prime their caches.
    -- The weapon conditions already hide satisfied/out-of-combat states.
    for n=1,2 do
     local conditions=group.Icons[n].Conditions or{}
     local count=conditions.n or #conditions
     conditions[count+1]={Type="LUA",Name="return UnitAffectingCombat('player') and true or false",AndOr="AND"}
     conditions.n=count+1;group.Icons[n].Conditions=conditions
    end
    group.Enabled=true;group.Rows=4;group.Columns=1;group.OnlyInCombat=false
    p.ForeverPaladinShamanParityV4=true
    return
   end
  end
 end)
end

-- ForeverPaladinWeaponPairV5: independent native weapon reminders.
do
 local stone = [=[local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverStoneInCombat == inCombat and now < (icon.ForeverStoneNextCheck or 0) then
    return icon.ForeverStoneSatisfied
end
icon.ForeverStoneInCombat = inCombat
icon.ForeverStoneNextCheck = now + 0.2

local stones = {
    [13]=true, [14]=true, [19]=true, [20]=true, [21]=true, [39]=true, [40]=true,
    [483]=true, [484]=true, [1643]=true, [1703]=true, [2506]=true, [2684]=true, [7098]=true,
}
local function readable(value)
    return not issecretvalue(value) and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function hasStone()
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    local equipped = C_Item.DoesItemExist(location)
    if readable(equipped) and not equipped then return false end
    local guid = C_Item.GetItemGUID(location)
    if not readable(guid) or not guid then
        -- A restricted read is not proof that the stone was removed.
        return icon.ForeverStoneSeenUntil ~= nil and now < icon.ForeverStoneSeenUntil
    end

    local expiries = icon.ForeverStoneExpiries or {}
    icon.ForeverStoneExpiries = expiries
    local expires = expiries[guid]
    local found, other, remaining
    local enchants = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand)
    if readable(enchants) and type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if readable(enchant) and readable(enchant.hasEnchant) and enchant.hasEnchant
                and readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and readable(enchant.enchantID) and type(enchant.enchantID) == "number" and enchant.enchantID > 0 then
                if stones[enchant.enchantID] then
                    found, remaining = true, enchant.timeLeft
                    break
                end
                other = true
            end
        end
    end
    if inCombat and not found and C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local enchant = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)
        if readable(enchant) and enchant and readable(enchant.enchantID) and stones[enchant.enchantID] then
            found, remaining = true, enchant.remainingTimeMs
        end
    end

    local active
    if found then
        if readable(remaining) and type(remaining) == "number" then
            if remaining > 0 then expires = now + remaining / 1000
            elseif not expires then expires = now end
            expiries[guid] = expires
        end
        -- An ID can outlive the timer. With no known duration, trust a fresh positive ID.
        active = not expires or expires > now
    elseif other or not inCombat then
        expiries[guid] = nil
        active = false
    else
        -- A combat read can omit the enchant. Use only this weapon's last evidence.
        active = (expires and expires > now) or (not expires and icon.ForeverStoneSeenGUID == guid
            and icon.ForeverStoneSeenUntil and icon.ForeverStoneSeenUntil > now)
    end
    if active and (found or expires) then
        icon.ForeverStoneSeenUntil = math.min(now + 0.6, expires or math.huge)
    elseif not active then
        icon.ForeverStoneSeenUntil = nil
    end
    icon.ForeverStoneSeenGUID = guid
    return active
end

-- Poll even outside combat to remember the expiry before combat restrictions start.
local present = hasStone()
icon.ForeverStoneSatisfied = not inCombat or not not present
return icon.ForeverStoneSatisfied
]=]
 local oil = [=[local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverPaladinOilV5InCombat == inCombat and now < (icon.ForeverPaladinOilV5NextCheck or 0) then
    return icon.ForeverPaladinOilV5Satisfied
end
icon.ForeverPaladinOilV5InCombat = inCombat
icon.ForeverPaladinOilV5NextCheck = now + 0.2

local stones = {[25]=true,[26]=true,[2623]=true,[2624]=true,[2625]=true,[2626]=true,[2627]=true,[2628]=true,[2629]=true}
local function readable(value)
    return not issecretvalue(value) and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function hasStone()
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    local equipped = C_Item.DoesItemExist(location)
    if readable(equipped) and not equipped then return false end
    local guid = C_Item.GetItemGUID(location)
    if not readable(guid) or not guid then
        -- A restricted read is not proof that the stone was removed.
        return icon.ForeverPaladinOilV5SeenUntil ~= nil and now < icon.ForeverPaladinOilV5SeenUntil
    end

    local expiries = icon.ForeverPaladinOilV5Expiries or {}
    icon.ForeverPaladinOilV5Expiries = expiries
    local expires = expiries[guid]
    local found, other, remaining
    local enchants = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand)
    if readable(enchants) and type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if readable(enchant) and readable(enchant.hasEnchant) and enchant.hasEnchant
                and readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and readable(enchant.enchantID) and type(enchant.enchantID) == "number" and enchant.enchantID > 0 then
                if stones[enchant.enchantID] then
                    found, remaining = true, enchant.timeLeft
                    break
                end
                other = true
            end
        end
    end
    if inCombat and not found and C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local enchant = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)
        if readable(enchant) and enchant and readable(enchant.enchantID) and stones[enchant.enchantID] then
            found, remaining = true, enchant.remainingTimeMs
        end
    end

    local active
    if found then
        if readable(remaining) and type(remaining) == "number" then
            if remaining > 0 then expires = now + remaining / 1000
            elseif not expires then expires = now end
            expiries[guid] = expires
        end
        -- An ID can outlive the timer. With no known duration, trust a fresh positive ID.
        active = not expires or expires > now
    elseif other or not inCombat then
        expiries[guid] = nil
        active = false
    else
        -- A combat read can omit the enchant. Use only this weapon's last evidence.
        active = (expires and expires > now) or (not expires and icon.ForeverPaladinOilV5SeenGUID == guid
            and icon.ForeverPaladinOilV5SeenUntil and icon.ForeverPaladinOilV5SeenUntil > now)
    end
    if active and (found or expires) then
        icon.ForeverPaladinOilV5SeenUntil = math.min(now + 0.6, expires or math.huge)
    elseif not active then
        icon.ForeverPaladinOilV5SeenUntil = nil
    end
    icon.ForeverPaladinOilV5SeenGUID = guid
    return active
end

-- Poll even outside combat to remember the expiry before combat restrictions start.
local present = hasStone()
icon.ForeverPaladinOilV5Satisfied = not inCombat or not not present
return icon.ForeverPaladinOilV5Satisfied
]=]
 local function GUID(kind)return TMW:GenerateGUID(kind,TMW.CONST.GUID_SIZE)end
 TMW:RegisterCallback("TMW_GLOBAL_UPDATE",function()
  -- GLOBAL_UPDATE runs after DB migrations and before icon setup. Use the active
  -- AceDB profile, not an assumed SavedVariables snapshot from an earlier reload.
  local db=TMW.db
  if not db or not db.profile then return end
  local _,class=UnitClass("player")
  if class~="PALADIN"then return end
  if db.GetCurrentProfile and db:GetCurrentProfile()~="Alden Silverbrook"then return end
  local profile=db.profile
  if profile.ForeverPaladinWeaponPairV5 then return end
  local groups=profile.Groups
  if type(groups)~="table"then return end
  local host
  for _,g in pairs(groups)do if type(g)=="table"and g.ForeverPaladinRemindersV1 then host=g;break end end
  if not host then return end
  local function Text(ru,en)return GetLocale()=="ruRU"and ru or en end
  if not host.GUID or host.GUID==""then host.GUID=GUID("group")end
  local function Icon(code,label,texture,old)
   local id=old and old.GUID
   if type(id)~="string"or id==""then id=GUID("icon")end
   return {GUID=id,Enabled=true,Type="conditionicon",CustomTex=texture,
    Conditions={{Type="LUA",Name=code},n=1},States={[1]={Alpha=0},[2]={Alpha=1}},
    SettingsPerView={icon={TextLayout="icon1",Texts={label,""}}}}
  end
  local index=profile.NumGroups or 0
  for key in pairs(groups)do if type(key)=="number"then index=math.max(index,key)end end
  index=index+1
  local pair={GUID=GUID("group"),Name=Text("Масло и заточка паладина","Paladin Oil and Stone"),
   ForeverPaladinWeaponPairV5=true,Enabled=true,View="icon",Rows=2,Columns=1,Scale=host.Scale or 1.3,Alpha=1,
   OnlyInCombat=false,
   Point={point="TOPLEFT",relativeTo=host.GUID,relativePoint="BOTTOMLEFT",x=0,y=-5},
   Conditions={{Type="ALIVE",Unit="player"},n=1},
   Icons={Icon(stone,Text("Заточка","Stone"),"Interface\\Icons\\INV_Stone_SharpeningStone_01",host.Icons[3]),
    Icon(oil,Text("Масло","Oil"),"Interface\\Icons\\INV_Potion_100",host.Icons[4])}}
  -- Keep blessings/auras intact; weapon icons no longer depend on their Lua
  -- observer or any condition in that old group.
  host.Icons[3],host.Icons[4]=nil,nil
  host.Rows=2;host.Columns=1
  groups[index]=pair;profile.NumGroups=index
  -- Restore native AceDB defaults on every newly created nested settings table:
  -- role/spec flags, state colours, event tables and view settings are required
  -- by native setup, even though they are usually omitted from SavedVariables.
  if db.RegisterDefaults then db:RegisterDefaults(db.defaults or TMW.Defaults)end
  profile.ForeverPaladinWeaponPairV5=true
 end)
end

-- ForeverPaladinFoodV6: reuse the proven shared Well Fed tracker and icon.
TMW:RegisterCallback("TMW_GLOBAL_UPDATE",function()
 local db=TMW.db
 if not db or not db.profile then return end
 local _,class=UnitClass("player")
 if class~="PALADIN"then return end
 if db.GetCurrentProfile and db:GetCurrentProfile()~="Alden Silverbrook"then return end
 local p=db.profile
 if p.ForeverPaladinFoodV6 then return end
 local pair
 for _,g in pairs(p.Groups or{})do if type(g)=="table"and g.ForeverPaladinWeaponPairV5 then pair=g;break end end
 if not pair then return end
 local profiles=TellMeWhenDB and TellMeWhenDB.profiles
 local shaman=profiles and rawget(profiles,"Richard Stormbeard")
 local source
 for _,g in pairs(shaman and shaman.Groups or{})do
  for _,icon in pairs(g.Icons or{})do
   if type(icon)=="table"and icon.CustomTex=="Interface\\Icons\\Spell_Misc_Food"then source=icon;break end
  end
 end
 if not source or not TMW.CopyWithMetatable then return end
 local food=TMW:CopyWithMetatable(source)
 food.GUID=TMW:GenerateGUID("icon",TMW.CONST.GUID_SIZE)
 food.Enabled=true;food.Type="unitcondition";food.Unit="player"
 food.Conditions={{Type="COMBAT",Unit="player"},n=1}
 food.UnitConditions={{Type="LUA",Unit="player",Name="return TMW.ForeverFoodTrackerV3 ~= nil and TMW.ForeverFoodTrackerV3:IsFed()"},n=1}
 food.States=food.States or{};food.States[1]=food.States[1]or{};food.States[2]=food.States[2]or{}
 food.States[1].Alpha=0;food.States[2].Alpha=1
 food.SettingsPerView=food.SettingsPerView or{};food.SettingsPerView.icon=food.SettingsPerView.icon or{}
 food.SettingsPerView.icon.TextLayout="icon1"
 food.SettingsPerView.icon.Texts={GetLocale()=="ruRU"and "Еда"or "Food",""}
 pair.Icons[3]=food;pair.Rows=3;pair.Columns=1;pair.Enabled=true
 pair.Name=GetLocale()=="ruRU"and "Оружие и еда паладина"or "Paladin Weapon and Food"
 if db.RegisterDefaults then db:RegisterDefaults(db.defaults or TMW.Defaults)end
 p.ForeverPaladinFoodV6=true
end)

-- ForeverPaladinTreatmentV7: a stone OR oil satisfies one weapon reminder.
do
 local condition=[=[local icon = thisobj
local now = GetTime()
local inCombat = UnitAffectingCombat("player")
if icon.ForeverPaladinTreatmentV7InCombat == inCombat and now < (icon.ForeverPaladinTreatmentV7NextCheck or 0) then
    return icon.ForeverPaladinTreatmentV7Satisfied
end
icon.ForeverPaladinTreatmentV7InCombat = inCombat
icon.ForeverPaladinTreatmentV7NextCheck = now + 0.2

local stones = {[13]=true,[14]=true,[19]=true,[20]=true,[21]=true,[39]=true,[40]=true,[483]=true,[484]=true,[1643]=true,[1703]=true,[2506]=true,[2684]=true,[7098]=true,[25]=true,[26]=true,[2623]=true,[2624]=true,[2625]=true,[2626]=true,[2627]=true,[2628]=true,[2629]=true}
local function readable(value)
    return not issecretvalue(value) and not (type(value) == "table" and issecrettable and issecrettable(value))
end

local function hasStone()
    local location = ItemLocation:CreateFromEquipmentSlot(INVSLOT_MAINHAND)
    local equipped = C_Item.DoesItemExist(location)
    if readable(equipped) and not equipped then return false end
    local guid = C_Item.GetItemGUID(location)
    if not readable(guid) or not guid then
        -- A restricted read is not proof that the stone was removed.
        return icon.ForeverPaladinTreatmentV7SeenUntil ~= nil and now < icon.ForeverPaladinTreatmentV7SeenUntil
    end

    local expiries = icon.ForeverPaladinTreatmentV7Expiries or {}
    icon.ForeverPaladinTreatmentV7Expiries = expiries
    local expires = expiries[guid]
    local found, other, remaining
    local enchants = C_Item.GetWeaponEnchantInfo(Enum.WeaponSlot.MainHand)
    if readable(enchants) and type(enchants) == "table" then
        for _, enchant in ipairs(enchants) do
            if readable(enchant) and readable(enchant.hasEnchant) and enchant.hasEnchant
                and readable(enchant.enchantType) and enchant.enchantType == Enum.ItemEnchantType.Temporary
                and readable(enchant.enchantID) and type(enchant.enchantID) == "number" and enchant.enchantID > 0 then
                if stones[enchant.enchantID] then
                    local ms = enchant.timeLeft
                    if not readable(ms) or type(ms) ~= "number" or ms > 0 then
                        found, remaining = true, ms
                        break
                    end
                end
                other = true
            end
        end
    end
    if inCombat and not found and C_PaperDollInfo and C_PaperDollInfo.GetTemporaryEnchantmentInfo then
        local enchant = C_PaperDollInfo.GetTemporaryEnchantmentInfo(INVSLOT_MAINHAND)
        if readable(enchant) and enchant and readable(enchant.enchantID) and stones[enchant.enchantID] then
            found, remaining = true, enchant.remainingTimeMs
        end
    end

    local active
    if found then
        if readable(remaining) and type(remaining) == "number" then
            if remaining > 0 then expires = now + remaining / 1000
            else expires = now end
            expiries[guid] = expires
        end
        -- An ID can outlive the timer. With no known duration, trust a fresh positive ID.
        active = not expires or expires > now
    elseif other or not inCombat then
        expiries[guid] = nil
        active = false
    else
        -- A combat read can omit the enchant. Use only this weapon's last evidence.
        active = (expires and expires > now) or (not expires and icon.ForeverPaladinTreatmentV7SeenGUID == guid
            and icon.ForeverPaladinTreatmentV7SeenUntil and icon.ForeverPaladinTreatmentV7SeenUntil > now)
    end
    if active and (found or expires) then
        icon.ForeverPaladinTreatmentV7SeenUntil = math.min(now + 0.6, expires or math.huge)
    elseif not active then
        icon.ForeverPaladinTreatmentV7SeenUntil = nil
    end
    icon.ForeverPaladinTreatmentV7SeenGUID = guid
    return active
end

-- Poll even outside combat to remember the expiry before combat restrictions start.
local present = hasStone()
icon.ForeverPaladinTreatmentV7Satisfied = not inCombat or not not present
return icon.ForeverPaladinTreatmentV7Satisfied
]=]
 TMW:RegisterCallback("TMW_GLOBAL_UPDATE",function()
  local db=TMW.db
  if not db or not db.profile then return end
  local _,class=UnitClass("player")
  if class~="PALADIN"then return end
  if db.GetCurrentProfile and db:GetCurrentProfile()~="Alden Silverbrook"then return end
  local p=db.profile
  if p.ForeverPaladinTreatmentV7 then return end
  local group
  for _,g in pairs(p.Groups or{})do if type(g)=="table"and g.ForeverPaladinWeaponPairV5 then group=g;break end end
  if not group then return end
  local weapon=group.Icons[1]
  local food=rawget(group.Icons,3)
  if not weapon then return end
  weapon.Enabled=true;weapon.Type="conditionicon"
  weapon.CustomTex="Interface\\Icons\\INV_Sword_04"
  weapon.Conditions={{Type="LUA",Name=condition},n=1}
  weapon.States=weapon.States or{};weapon.States[1]=weapon.States[1]or{};weapon.States[2]=weapon.States[2]or{}
  weapon.States[1].Alpha=0;weapon.States[2].Alpha=1
  weapon.SettingsPerView=weapon.SettingsPerView or{};weapon.SettingsPerView.icon=weapon.SettingsPerView.icon or{}
  weapon.SettingsPerView.icon.Texts={GetLocale()=="ruRU"and "Оружие"or "Weapon",""}
  group.Icons[2]=food;group.Icons[3]=nil
  group.Rows=food and 2 or 1;group.Columns=1
  if db.RegisterDefaults then db:RegisterDefaults(db.defaults or TMW.Defaults)end
  p.ForeverPaladinTreatmentV7=true
 end)
end

-- Replace only the V2 observer on the existing paladin group. Keep the condition
-- self-contained in SavedVariables, including after a TellMeWhen update.
do
local observer = [=[-- ForeverPaladinBlessingCombatV3
local group = thisobj
local cache = group.ForeverPaladinBlessingV2
if not cache then
    cache = {status = "unknown", nextCheck = 0}
    group.ForeverPaladinBlessingV2 = cache
    local ids, names = {}, {}
    local function public(v)
        return not (issecretvalue and issecretvalue(v))
            and not (type(v) == "table" and issecrettable and issecrettable(v))
            and not (type(v) == "table" and canaccesstable and not canaccesstable(v))
    end
    local function knownName(id)
        if not C_Spell or not C_Spell.GetSpellName then return end
        local name = C_Spell.GetSpellName(id)
        if public(name) and type(name) == "string" then return name end
    end
    for _, id in ipairs({19740,19834,19835,19836,19837,19838,25291,19742,19850,19852,19853,19854,25290,20217,20911,20912,20913,20914,19977,19978,19979,25782,25916,25894,25918,25898,25899,25890,1038,1022,5599,10278,1044,6940,20729}) do
        ids[id] = true
        local name = knownName(id)
        if name then names[name] = true end
    end
    local function read(fn, ...)
        if not fn then return nil, false end
        local ok, aura = pcall(fn, ...)
        if not ok or not public(aura) then return nil, false end
        return aura, true
    end
    local function matches(aura)
        if not public(aura) or type(aura) ~= "table" then return false end
        local id, name = aura.spellId, aura.name
        return (public(id) and ids[id]) or (public(name) and names[name])
    end
    local function present(aura)
        local expiry = aura and aura.expirationTime
        local instance = aura and aura.auraInstanceID
        cache.instance = public(instance) and type(instance) == "number" and instance or nil
        cache.status = "present"
        cache.expires = public(expiry) and type(expiry) == "number" and expiry > 0 and expiry or nil
    end
    local api = C_UnitAuras or {}
    function cache:Refresh(now)
        self.nextCheck = now + 1
        local restricted = C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret()
        local complete = not restricted
        for index = 1, 255 do
            local aura, ok = read(api.GetAuraDataByIndex, "player", index, "HELPFUL")
            if not ok then complete = false; break end
            if not aura then
                -- Some combat reads silently return nil even with no restriction flag.
                if index == 1 and UnitAffectingCombat("player") then complete = false end
                break
            end
            if matches(aura) then present(aura); return end
            if not public(aura.spellId) or not public(aura.name) or index == 255 then complete = false end
        end
        if not complete or UnitAffectingCombat("player") then
            for id in pairs(ids) do
                local aura = read(api.GetPlayerAuraBySpellID, id) or read(api.GetUnitAuraBySpellID, "player", id)
                if aura then present(aura); return end
            end
            for name in pairs(names) do
                local aura = read(api.GetAuraDataBySpellName, "player", name, "HELPFUL")
                if aura then present(aura); return end
            end
        end
        if (complete and not UnitAffectingCombat("player") and now >= (self.awaitAuraUntil or 0))
            or (self.expires and self.expires <= now) then
            self.status, self.expires, self.instance = "missing", nil, nil
        end
    end
    local function observedUpdate(update)
        if not public(update) or type(update) ~= "table" then return false end
        local removed = update.removedAuraInstanceIDs
        if cache.instance and public(removed) and type(removed) == "table" then
            for _, instance in ipairs(removed) do
                if public(instance) and instance == cache.instance then
                    cache.status, cache.expires, cache.instance = "missing", nil, nil
                    break
                end
            end
        end
        local added, changed = update.addedAuras, update.updatedAuraInstanceIDs
        if public(added) and type(added) == "table" then
            for _, aura in ipairs(added) do
                if matches(aura) then present(aura); return true end
            end
        end
        if public(changed) and type(changed) == "table" then
            for _, instance in ipairs(changed) do
                if public(instance) then
                    local aura = read(api.GetAuraDataByAuraInstanceID, "player", instance)
                    if matches(aura) then present(aura); return true end
                end
            end
        end
    end
    local function selfTarget(target)
        if not public(target) or type(target) ~= "string" or target == "" then return false end
        local name, realm = UnitFullName("player")
        local full = OneForAllCharDB and OneForAllCharDB.fullName
        local function same(n)
            return public(n) and type(n) == "string" and
                (target == n or (public(realm) and type(realm) == "string" and target == n .. "-" .. realm))
        end
        return same(full) or same(name)
    end
    local frame = CreateFrame("Frame")
    for _, event in ipairs({"UNIT_AURA", "UNIT_SPELLCAST_SENT", "UNIT_SPELLCAST_SUCCEEDED",
            "UNIT_SPELLCAST_FAILED", "UNIT_SPELLCAST_INTERRUPTED"}) do
        frame:RegisterUnitEvent(event, "player")
    end
    frame:RegisterEvent("PLAYER_REGEN_ENABLED")
    frame:RegisterEvent("PLAYER_REGEN_DISABLED")
    frame:RegisterEvent("PLAYER_ENTERING_WORLD")
    local pending
    frame:SetScript("OnEvent", function(_, event, unit, a, b, c)
        -- RegisterUnitEvent already limits delivery to player when the token is opaque.
        if event:sub(1,5) == "UNIT_" and public(unit) and unit ~= "player" then return end
        local now = GetTime()
        if event == "UNIT_SPELLCAST_SENT" then
            pending = nil
            if public(c) and type(c) == "number" and (ids[c] or names[knownName(c)]) and selfTarget(a)
                and public(b) and type(b) == "string" then
                pending = {guid = b, id = c, at = now}
            end
        elseif event == "UNIT_SPELLCAST_SUCCEEDED" then
            if pending and public(a) and public(b) and a == pending.guid and b == pending.id then
                if now - pending.at < 5 then
                    present(nil)
                    cache.awaitAuraUntil = now + 1
                    cache.nextCheck = now + .15
                end
                pending = nil
            end
        elseif event == "UNIT_SPELLCAST_FAILED" or event == "UNIT_SPELLCAST_INTERRUPTED" then
            if pending and public(a) and a == pending.guid then pending = nil end
        elseif event == "UNIT_AURA" and observedUpdate(a) then
            cache.nextCheck = now + .2
        else
            if event == "PLAYER_ENTERING_WORLD" then pending = nil end
            cache:Refresh(now)
        end
    end)
    cache.frame = frame
end
local now = GetTime()
if now >= cache.nextCheck then cache:Refresh(now) end
return true
]=]
TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
    local profiles = TellMeWhenDB and TellMeWhenDB.profiles
    local profile = profiles and rawget(profiles, "Alden Silverbrook")
    if not profile then return end
    for _, group in pairs(profile.Groups or {}) do
        if group.ForeverPaladinRemindersV1 then
            for _, condition in ipairs(group.Conditions or {}) do
                if condition.Type == "LUA" and type(condition.Name) == "string"
                    and condition.Name:find("^%-%- ForeverPaladinBlessingObserverV2:") then
                    condition.Name = observer
                    return
                end
            end
        end
    end
end)
end

-- Install one editable native buff icon in the paladin's current profile.
TMW:RegisterCallback("TMW_GLOBAL_UPDATE", function()
    local db = TMW.db
    if not db or db:GetCurrentProfile() ~= "Alden Silverbrook" then return end
    if select(2, UnitClass("player")) ~= "PALADIN" then return end
    local profile = db.profile
    if profile.ForeverPaladinTankFuryV1 then return end
    for _, group in pairs(profile.Groups) do
        if group.ForeverPaladinRemindersV1 then
            local columns = group.Columns or 1
            local slot = (group.Rows or 1) * columns + 1
            -- Retain configured icons outside the currently displayed grid as well.
            for index, icon in pairs(group.Icons) do
                if type(index) == "number" and type(icon) == "table" and icon.Type and icon.Type ~= "" then
                    slot = math.max(slot, index + 1)
                end
            end
            group.Icons[slot] = {
                GUID = TMW:GenerateGUID("icon", TMW.CONST.GUID_SIZE),
                Enabled = true, Type = "buff", Unit = "player", Name = "25780",
                BuffOrDebuff = "HELPFUL", HideWhileSecret = true,
                States = {[1] = {Alpha = 0}, [2] = {Alpha = 1}},
                Conditions = {
                    {Type = "GROUP2", BitFlags = {[2] = true, [3] = true}},
                    {Type = "ROLE2", Unit = "player", BitFlags = {TANK = true}, AndOr = "AND"},
                    n = 2,
                },
            }
            group.Rows = math.ceil(slot / columns)
            db:RegisterDefaults(db.defaults or TMW.Defaults)
            profile.ForeverPaladinTankFuryV1 = true
            return
        end
    end
end)
