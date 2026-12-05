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


-- ForeverFoodDetectionV4: show the reminder only when a readable scan confirms the buff is missing.
do
    local function Plain(value)
        return not (issecretvalue and issecretvalue(value))
            and not (type(value) == "table" and issecrettable and issecrettable(value))
            and not (type(value) == "table" and canaccesstable and not canaccesstable(value))
    end

    local function CreateTracker(db)
        local tracker = {missing = false, nextCheck = 0}
        db.global = db.global or {}
        local ids = db.global.ForeverFoodSpellIDsV2
        if type(ids) ~= "table" then
            ids = {}
            db.global.ForeverFoodSpellIDsV2 = ids
        end
        local known, names = {}, {["Сытость"] = true, ["Well Fed"] = true}
        for _, id in ipairs(ids) do
            if type(id) == "number" and id > 0 then known[id] = true end
        end
        local function Remember(id)
            if not Plain(id) or type(id) ~= "number" or id <= 0 or id ~= math.floor(id) or known[id] then return end
            if #ids >= 64 then known[table.remove(ids, 1)] = nil end
            ids[#ids + 1], known[id] = id, true
        end
        for _, id in ipairs({19705, 19708, 1248420, 1248688, 1249519}) do Remember(id) end
        if C_Spell and C_Spell.GetSpellName then
            local ok, name = pcall(C_Spell.GetSpellName, 19705)
            if ok and Plain(name) and type(name) == "string" and name ~= "" then names[name] = true end
        end

        local function MatchesFood(aura)
            if not Plain(aura) or type(aura) ~= "table" then return nil end
            local id, name = aura.spellId, aura.name
            local canReadID = Plain(id) and type(id) == "number"
            local canReadName = Plain(name) and type(name) == "string"
            if (canReadID and known[id]) or (canReadName and names[name]) then
                Remember(id)
                return true
            end
            if canReadID and canReadName then return false end
            return nil
        end

        local function ReadMissing()
            local getAura = C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
            if not getAura then return false end
            for index = 1, 255 do
                local ok, aura = pcall(getAura, "player", index, "HELPFUL")
                if not ok or not Plain(aura) then return false end
                if aura == nil then return true end
                -- A hidden identity could be Well Fed. It cannot prove absence.
                if MatchesFood(aura) ~= false then return false end
            end
            return false
        end

        local function RestrictionActive()
            return C_Secrets and C_Secrets.ShouldAurasBeSecret and C_Secrets.ShouldAurasBeSecret() or false
        end

        function tracker:Refresh(force)
            local now, restricted = GetTime(), RestrictionActive()
            if not force and restricted == self.restricted and now < self.nextCheck then return end
            self.nextCheck, self.restricted = now + 0.2, restricted
            self.missing = not restricted and ReadMissing()
        end

        function tracker:ShouldHideReminder()
            self:Refresh(false)
            return not self.missing
        end

        local frame = CreateFrame("Frame")
        frame:RegisterEvent("PLAYER_ENTERING_WORLD")
        frame:RegisterEvent("PLAYER_REGEN_ENABLED")
        frame:RegisterEvent("PLAYER_REGEN_DISABLED")
        frame:RegisterUnitEvent("UNIT_AURA", "player")
        frame:SetScript("OnEvent", function(_, event, _, update)
            if event == "UNIT_AURA" and Plain(update) and type(update) == "table" then
                local added = update.addedAuras
                if Plain(added) and type(added) == "table" then
                    for _, aura in ipairs(added) do
                        if MatchesFood(aura) then
                            -- The notification can arrive before an indexed query reflects it.
                            tracker.missing = false
                            tracker.nextCheck, tracker.restricted = GetTime() + 0.2, RestrictionActive()
                            return
                        end
                    end
                end
            end
            tracker:Refresh(true)
        end)
        tracker:Refresh(true)
        return tracker
    end

    TMW:RegisterCallback("TMW_DB_INITIALIZED", function()
        local db = TellMeWhenDB
        if not db then return end
        TMW.ForeverFoodTrackerV3 = TMW.ForeverFoodTrackerV3 or CreateTracker(db)
        local condition = '-- ForeverFoodDetectionV4\nreturn not TMW.ForeverFoodTrackerV3 or TMW.ForeverFoodTrackerV3:ShouldHideReminder()'
        for _, profile in pairs(db.profiles or {}) do
            for _, group in pairs(profile.Groups or {}) do
                for _, icon in pairs(group.Icons or {}) do
                    if icon.CustomTex == "Interface\\Icons\\Spell_Misc_Food" then
                        for _, list in ipairs({icon.Conditions or {}, icon.UnitConditions or {}}) do
                            for _, check in pairs(list) do
                                if type(check) == "table" and check.Type == "LUA" and type(check.Name) == "string"
                                    and check.Name:find("ForeverFood", 1, true) then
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
