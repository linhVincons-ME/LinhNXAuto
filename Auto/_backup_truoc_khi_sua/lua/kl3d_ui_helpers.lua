-- ============================================================================
-- Tệp: lua/kl3d_ui_helpers.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe) - Không dùng # hoặc string.gmatch
-- ============================================================================

KL3DUI = KL3DUI or {}
KL3DUI._lastHpTick = 0
KL3DUI._lastMpTick = 0
KL3DUI._lastPetHealTick = 0
KL3DUI._lastCsTick = 0
KL3DUI._lastHtTick = 0
KL3DUI._lastAoeTick = 0
KL3DUI._lastNmHealTick = 0
KL3DUI._lastNmPqTick = 0

local function SafeStr(s)
    if s == nil then return "" end
    return string.gsub(tostring(s), "[|;\r\n]", " ")
end

local function IsPetActive(idx)
    if not Pet then return false end
    if type(Pet.GetIsFighting) == "function" then
        local ok, v = pcall(function() return Pet:GetIsFighting(idx) end)
        if ok and (v == 1 or v == true) then return true end
    end
    if type(Pet.GetPetLocation) == "function" then
        local ok, loc = pcall(function() return Pet:GetPetLocation(idx) end)
        if ok and tonumber(loc) and tonumber(loc) >= 0 then
            if type(Pet.GetIsFighting) ~= "function" then
                return tonumber(loc) == 1
            end
        end
    end
    return false
end

--- Trả về chuỗi: hpPct|mpPct|sceneId|sceneName|x|y|petHpPct|petActiveIdx|petList
function KL3DUI.GetStatusString()
    local hpPct, mpPct = 100, 100
    local sceneId, sceneName = -1, ""
    local px, py = 0, 0
    local petHpPct, petActiveIdx = -1, -1
    local petParts = {}

    if Player then
        pcall(function()
            local hp = tonumber(Player:GetData("HP")) or 0
            local mhp = tonumber(Player:GetData("MAXHP")) or 1
            if mhp > 0 then hpPct = math.floor((hp * 100) / mhp + 0.5) end
        end)
        pcall(function()
            local mp = tonumber(Player:GetData("MP")) or 0
            local mmp = tonumber(Player:GetData("MAXMP")) or 1
            if mmp > 0 then mpPct = math.floor((mp * 100) / mmp + 0.5) end
        end)
        pcall(function()
            if type(Player.GetPos) == "function" then
                local x, y = Player:GetPos()
                px = math.floor((tonumber(x) or 0) + 0.5)
                py = math.floor((tonumber(y) or 0) + 0.5)
            end
        end)
    end

    if type(GetSceneID) == "function" then
        pcall(function() sceneId = tonumber(GetSceneID()) or -1 end)
    end
    if type(GetCurrentSceneName) == "function" then
        pcall(function() sceneName = SafeStr(GetCurrentSceneName()) end)
    elseif type(GetCurrentSceneNameById) == "function" and sceneId >= 0 then
        pcall(function() sceneName = SafeStr(GetCurrentSceneNameById(sceneId)) end)
    end

    if Pet and type(Pet.GetPet_Count) == "function" then
        local okCnt, cnt = pcall(function() return tonumber(Pet:GetPet_Count()) or 0 end)
        if okCnt and cnt > 0 then
            for i = 0, cnt - 1 do
                local pname = ""
                pcall(function()
                    if type(Pet.GetPetList_Appoint) == "function" then
                        pname = SafeStr(Pet:GetPetList_Appoint(i))
                    elseif type(GetPetList_Appoint) == "function" then
                        pname = SafeStr(GetPetList_Appoint(i))
                    end
                end)
                if pname == "" then pname = "Pet " .. i end
                table.insert(petParts, i .. ":" .. pname)

                if IsPetActive(i) then
                    petActiveIdx = i
                    pcall(function()
                        if type(Pet.GetHP) == "function" and type(Pet.GetMaxHP) == "function" then
                            local php = tonumber(Pet:GetHP(i)) or 0
                            local pmhp = tonumber(Pet:GetMaxHP(i)) or 1
                            if pmhp > 0 then
                                petHpPct = math.floor((php * 100) / pmhp + 0.5)
                            end
                        end
                    end)
                end
            end
        end
    end

    __KL3D_OUT = string.format("%d|%d|%d|%s|%d|%d|%d|%d|%s",
        hpPct, mpPct, sceneId, sceneName, px, py, petHpPct, petActiveIdx, table.concat(petParts, ";"))
    return __KL3D_OUT
end

KL3DUI._cachedBtn = nil
KL3DUI._cachedBtnName = ""

local function GetAnyActionButton()
    if KL3DUI._cachedBtn then
        return KL3DUI._cachedBtn, KL3DUI._cachedBtnName
    end
    local fallback, fallbackName = nil, ""
    for k, v in pairs(_G) do
        if type(k) == "string" and not string.find(k, "MetaTable", 1, true) and (type(v) == "table" or type(v) == "userdata") then
            local ok, has = pcall(function()
                if type(v.SetActionItem) ~= "function" or type(v.DoSubAction) ~= "function" or type(v.GetActionItem) ~= "function" then
                    return false
                end
                local _ = v:GetActionItem()
                return true
            end)
            if ok and has then
                if string.find(k, "Packet", 1, true) or string.find(k, "MainMenuBar", 1, true) then
                    KL3DUI._cachedBtn = v
                    KL3DUI._cachedBtnName = k
                    return v, k
                end
                if not fallback then
                    fallback = v
                    fallbackName = k
                end
            end
        end
    end
    if fallback then
        KL3DUI._cachedBtn = fallback
        KL3DUI._cachedBtnName = fallbackName
    end
    return fallback, fallbackName
end

local function ActivateBagItem(act, slotIdx)
    local itemId = 0
    if act and type(act.GetID) == "function" then
        pcall(function() itemId = tonumber(act:GetID()) or 0 end)
    end
    if itemId > 0 then
        local btn = GetAnyActionButton()
        if btn then
            local ok = pcall(function()
                local oldId = -1
                if type(btn.GetActionItem) == "function" then
                    oldId = tonumber(btn:GetActionItem()) or -1
                end
                btn:SetActionItem(itemId)
                btn:DoSubAction()
                btn:SetActionItem(oldId)
            end)
            if ok then return true end
        end
    end
    if act and type(act.DoSubAction) == "function" then
        if pcall(function() act:DoSubAction() end) then return true end
    end
    if act and type(act.DoAction) == "function" then
        if pcall(function() act:DoAction() end) then return true end
    end
    if PlayerPackage and type(PlayerPackage.UseItem) == "function" then
        if pcall(function() PlayerPackage:UseItem(slotIdx) end) then return true end
    end
    return false
end

local function TryUseBagMedicine(keywords, idMin1, idMax1, idMin2, idMax2, idMin3, idMax3)
    local maxSlot = 60
    if type(GetBaseBag_MaxNum) == "function" then
        local ok, n = pcall(GetBaseBag_MaxNum)
        if ok and tonumber(n) and tonumber(n) > 0 then maxSlot = tonumber(n) end
    end

    for i = 0, maxSlot - 1 do
        local act = nil
        if type(EnumAction) == "function" then
            local ok, a = pcall(EnumAction, i, "packageitem")
            if ok then act = a end
        end

        local itemId = 0
        if act and type(act.GetID) == "function" then
            pcall(function() itemId = tonumber(act:GetID()) or 0 end)
        end

        local defId = 0
        if PlayerPackage and type(PlayerPackage.GetItemTableIndex) == "function" then
            pcall(function() defId = tonumber(PlayerPackage:GetItemTableIndex(i)) or 0 end)
        elseif type(GetItemTableIndex) == "function" then
            pcall(function() defId = tonumber(GetItemTableIndex(i)) or 0 end)
        end
        if defId == 0 and act and type(act.GetDefineID) == "function" then
            pcall(function() defId = tonumber(act:GetDefineID()) or 0 end)
        end

        if itemId > 0 or defId > 0 then
            local name = ""
            if act and type(act.GetName) == "function" then
                pcall(function() name = tostring(act:GetName() or "") end)
            end
            if name == "" and PlayerPackage and type(PlayerPackage.GetItemName) == "function" then
                pcall(function() name = tostring(PlayerPackage:GetItemName(i) or "") end)
            end
            if name == "" and type(GetItemName) == "function" then
                pcall(function() name = tostring(GetItemName(i) or "") end)
            end

            local desc = ""
            if type(GetItemDesc) == "function" then
                pcall(function() desc = tostring(GetItemDesc(i) or "") end)
            end

            local matched = (idMin1 and idMax1 and defId >= idMin1 and defId <= idMax1)
                         or (idMin2 and idMax2 and defId >= idMin2 and defId <= idMax2)
                         or (idMin3 and idMax3 and defId >= idMin3 and defId <= idMax3)
            if not matched then
                local hay = string.lower(name .. " " .. desc)
                for _, kw in ipairs(keywords) do
                    if string.find(hay, kw, 1, true) then
                        matched = true
                        break
                    end
                end
            end

            if matched then
                if ActivateBagItem(act, i) then
                    return true, (name ~= "" and name or ("ID:" .. defId))
                end
            end
        end
    end
    return false, ""
end

function KL3DUI.DebugBagSummary()
    local diag = {}
    local hpPct, mpPct = -1, -1
    if Player then
        pcall(function() hpPct = math.floor(((tonumber(Player:GetData("HP")) or 0) * 100) / (tonumber(Player:GetData("MAXHP")) or 1) + 0.5) end)
        pcall(function() mpPct = math.floor(((tonumber(Player:GetData("MP")) or 0) * 100) / (tonumber(Player:GetData("MAXMP")) or 1) + 0.5) end)
    end
    table.insert(diag, string.format("HP=%d%% MP=%d%%", hpPct, mpPct))

    if type(EnumAction) == "function" then
        local ok, act = pcall(EnumAction, 2, "packageitem")
        table.insert(diag, string.format("act=%s sub=%s do=%s pkgUse=%s",
            type(act),
            act and type(act.DoSubAction) or "nil",
            act and type(act.DoAction) or "nil",
            PlayerPackage and type(PlayerPackage.UseItem) or "nil"))
    end

    local keys = {}
    for k, v in pairs(_G) do
        if type(k) == "string" and (string.find(k, "Packet", 1, true) or string.find(k, "MainMenuBar", 1, true) or string.find(k, "UseItem", 1, true)) then
            table.insert(keys, k .. "(" .. type(v) .. ")")
            if table.getn(keys) >= 15 then break end
        end
    end
    table.insert(diag, "G=" .. table.concat(keys, ","))
    __KL3D_OUT = table.concat(diag, " | ")
end

function KL3DUI.AutoEat(hpThresh, mpThresh, petHpThresh, tickNow)
    local out = {}
    tickNow = tonumber(tickNow) or 0

    if not Player then
        __KL3D_OUT = ""
        return
    end

    local hpPct, mpPct = 100, 100
    pcall(function()
        local hp = tonumber(Player:GetData("HP")) or 0
        local mhp = tonumber(Player:GetData("MAXHP")) or 1
        if mhp > 0 then hpPct = (hp * 100) / mhp end
    end)
    pcall(function()
        local mp = tonumber(Player:GetData("MP")) or 0
        local mmp = tonumber(Player:GetData("MAXMP")) or 1
        if mmp > 0 then mpPct = (mp * 100) / mmp end
    end)

    if hpThresh > 0 and hpPct > 0 and hpPct < hpThresh and (tickNow - KL3DUI._lastHpTick) >= 14 then
        local ok, itemName = TryUseBagMedicine({ "kim ðan", "kim dan", "h° lô", "huyet", "huyÕt", "kim sang", "hoan hon", "sinh luc", "mau", "cam lo" }, 30001000, 30001999, 30003000, 30003999, 31000001, 31000005)
        if ok then
            KL3DUI._lastHpTick = tickNow
            table.insert(out, "HP:" .. SafeStr(itemName))
        end
    end

    if mpThresh > 0 and mpPct > 0 and mpPct < mpThresh and (tickNow - KL3DUI._lastMpTick) >= 14 then
        local ok, itemName = TryUseBagMedicine({ "ng÷c d¸ch", "ngoc dich", "bäo bình", "khi", "khÝ", "noi luc", "thanh tam", "linh khi", "mana", "ngoc lo" }, 30002000, 30002999, 30004000, 30004999, 31000006, 31000010)
        if ok then
            KL3DUI._lastMpTick = tickNow
            table.insert(out, "MP:" .. SafeStr(itemName))
        end
    end

    if petHpThresh > 0 and Pet and type(Pet.GetPet_Count) == "function" and (tickNow - KL3DUI._lastPetHealTick) >= 16 then
        local okCnt, cnt = pcall(function() return tonumber(Pet:GetPet_Count()) or 0 end)
        if okCnt and cnt > 0 then
            for i = 0, cnt - 1 do
                if IsPetActive(i) then
                    local phpPct = 100
                    pcall(function()
                        local php = tonumber(Pet:GetHP(i)) or 0
                        local pmhp = tonumber(Pet:GetMaxHP(i)) or 1
                        if pmhp > 0 then phpPct = (php * 100) / pmhp end
                    end)
                    if phpPct > 0 and phpPct < petHpThresh then
                        local ok, itemName = TryUseBagMedicine({ "thu", "pet", "linh thu", "nhuc" }, 30601000, 30609999)
                        if ok then
                            KL3DUI._lastPetHealTick = tickNow
                            table.insert(out, "PET:" .. SafeStr(itemName))
                        end
                    end
                    break
                end
            end
        end
    end

    __KL3D_OUT = table.concat(out, ";")
end

function KL3DUI.EnsurePet(targetIdx)
    targetIdx = tonumber(targetIdx) or -1
    if targetIdx < 0 or not Pet then return end
    if IsPetActive(targetIdx) then return end

    if type(Pet.Go_Fight) == "function" then
        pcall(function() Pet:Go_Fight(targetIdx) end)
    elseif type(GetPetFightAction) == "function" then
        pcall(function()
            local act = GetPetFightAction(targetIdx)
            if act and type(act.DoAction) == "function" then act:DoAction() end
        end)
    end
end

local function MatchCsv(nameLower, csvLower)
    if not csvLower or csvLower == "" then return false end
    for token in string.gfind(csvLower, "[^,;]+") do
        local t = string.gsub(token, "^%s+", "")
        t = string.gsub(t, "%s+$", "")
        if t ~= "" and string.find(nameLower, t, 1, true) then
            return true
        end
    end
    return false
end

function KL3DUI.AutoLoot(mode)
    if type(PickAllItem) == "function" then
        pcall(PickAllItem)
    end
end

function KL3DUI.DiscardItems(listCsv, discardJunk, keepWeapon)
    if type(EnumAction) ~= "function" then
        __KL3D_OUT = "0"
        return 0
    end
    local maxSlot = 60
    if type(GetBaseBag_MaxNum) == "function" then
        local ok, n = pcall(GetBaseBag_MaxNum)
        if ok and tonumber(n) and tonumber(n) > 0 then maxSlot = tonumber(n) end
    end
    local csvLower = string.lower(tostring(listCsv or ""))
    local count = 0

    for i = 0, maxSlot - 1 do
        local ok, act = pcall(EnumAction, i, "packageitem")
        if ok and act and type(act.GetID) == "function" and (tonumber(act:GetID()) or 0) > 0 then
            local name = ""
            pcall(function()
                if type(act.GetName) == "function" then name = tostring(act:GetName() or "") end
            end)
            if name == "" and PlayerPackage and type(PlayerPackage.GetItemName) == "function" then
                pcall(function() name = tostring(PlayerPackage:GetItemName(i) or "") end)
            end
            local nameLower = string.lower(name)
            local shouldDiscard = MatchCsv(nameLower, csvLower)

            if not shouldDiscard and discardJunk then
                local qual = -1
                pcall(function()
                    if type(GetItemQuality) == "function" then qual = tonumber(GetItemQuality(i)) or -1 end
                end)
                if qual == 0 then
                    local isWeapon = string.find(nameLower, "kiếm", 1, true) or string.find(nameLower, "đao", 1, true)
                        or string.find(nameLower, "cung", 1, true) or string.find(nameLower, "thương", 1, true)
                    if not (keepWeapon and isWeapon) then
                        shouldDiscard = true
                    end
                end
            end

            if shouldDiscard then
                local okDel = false
                if PlayerPackage and type(PlayerPackage.DiscardItem) == "function" then
                    okDel = pcall(function() PlayerPackage:DiscardItem(i) end)
                elseif type(DiscardItem) == "function" then
                    okDel = pcall(DiscardItem, i)
                end
                if okDel then count = count + 1 end
            end
        end
    end

    __KL3D_OUT = tostring(count)
    return count
end

local function TryCastPetSkill(keywords)
    if type(EnumPetSkillBarItem) ~= "function" then return false end
    local cnt = 6
    if type(GetPetSkillBarItemCount) == "function" then
        local ok, n = pcall(GetPetSkillBarItemCount)
        if ok and tonumber(n) and tonumber(n) > 0 then cnt = tonumber(n) end
    end
    for i = 0, cnt - 1 do
        local ok, act = pcall(EnumPetSkillBarItem, i)
        if ok and act and type(act.GetID) == "function" and (tonumber(act:GetID()) or 0) > 0 then
            local name = ""
            pcall(function()
                if type(act.GetName) == "function" then name = tostring(act:GetName() or "") end
            end)
            local lower = string.lower(name)
            local matched = (table.getn(keywords) == 0)
            for _, kw in ipairs(keywords) do
                if string.find(lower, kw, 1, true) then
                    matched = true
                    break
                end
            end
            if matched and type(act.DoAction) == "function" then
                if pcall(function() act:DoAction() end) then
                    return true
                end
            end
        end
    end
    return false
end

function KL3DUI.RunPetCare(useCS, petCsIdx, useHT, petHtIdx, useAOE, mainPetIdx, hpThresh, mpThresh, tickNow)
    if not Player then return end
    tickNow = tonumber(tickNow) or 0
    local hpPct, mpPct = 100, 100
    pcall(function()
        local hp = tonumber(Player:GetData("HP")) or 0
        local mhp = tonumber(Player:GetData("MAXHP")) or 1
        if mhp > 0 then hpPct = (hp * 100) / mhp end
    end)
    pcall(function()
        local mp = tonumber(Player:GetData("MP")) or 0
        local mmp = tonumber(Player:GetData("MAXMP")) or 1
        if mmp > 0 then mpPct = (mp * 100) / mmp end
    end)

    local csCut = (hpThresh and hpThresh > 0) and hpThresh or 70
    local htCut = (mpThresh and mpThresh > 0) and mpThresh or 50

    if useCS and hpPct > 0 and hpPct < csCut and (tickNow - KL3DUI._lastCsTick) >= 25 then
        if petCsIdx >= 0 then KL3DUI.EnsurePet(petCsIdx) end
        if TryCastPetSkill({ "cộng sinh", "cong sinh" }) then
            KL3DUI._lastCsTick = tickNow
            if mainPetIdx >= 0 and mainPetIdx ~= petCsIdx then KL3DUI.EnsurePet(mainPetIdx) end
        end
    end

    if useHT and mpPct > 0 and mpPct < htCut and (tickNow - KL3DUI._lastHtTick) >= 25 then
        if petHtIdx >= 0 then KL3DUI.EnsurePet(petHtIdx) end
        if TryCastPetSkill({ "huyết tế", "huyet te" }) then
            KL3DUI._lastHtTick = tickNow
            if mainPetIdx >= 0 and mainPetIdx ~= petHtIdx then KL3DUI.EnsurePet(mainPetIdx) end
        end
    end

    if useAOE and (tickNow - KL3DUI._lastAoeTick) >= 15 then
        if TryCastPetSkill({ "gầm", "hống", "bão", "lôi", "hỏa", "băng", "độc", "quần" }) or TryCastPetSkill({}) then
            KL3DUI._lastAoeTick = tickNow
        end
    end
end

local function FindAndCastSkill(keywords)
    if type(EnumAction) ~= "function" then return false end
    for i = 0, 39 do
        local ok, act = pcall(EnumAction, i, "skill")
        if ok and act and type(act.GetID) == "function" and (tonumber(act:GetID()) or 0) > 0 then
            local name = ""
            pcall(function()
                if type(act.GetName) == "function" then name = tostring(act:GetName() or "") end
            end)
            local lower = string.lower(name)
            for _, kw in ipairs(keywords) do
                if string.find(lower, kw, 1, true) and type(act.DoAction) == "function" then
                    if pcall(function() act:DoAction() end) then
                        return true
                    end
                end
            end
        end
    end
    return false
end

function KL3DUI.RunNgaMyBuff(selectTarget, range, selfOn, selfPct, partyPct, petOn, petPct, pqOn, pqSec, tickNow)
    if not Player then return end
    tickNow = tonumber(tickNow) or 0
    if (tickNow - KL3DUI._lastNmHealTick) < 6 then return end

    if pqOn then
        local pqTicks = math.max(10, math.floor((tonumber(pqSec) or 80) * 1000 / 180))
        if (tickNow - KL3DUI._lastNmPqTick) >= pqTicks then
            if FindAndCastSkill({ "phật quang", "phat quang" }) then
                KL3DUI._lastNmPqTick = tickNow
                KL3DUI._lastNmHealTick = tickNow
                return
            end
        end
    end

    if selfOn then
        local hpPct = 100
        pcall(function()
            local hp = tonumber(Player:GetData("HP")) or 0
            local mhp = tonumber(Player:GetData("MAXHP")) or 1
            if mhp > 0 then hpPct = (hp * 100) / mhp end
        end)
        if hpPct > 0 and hpPct < (selfPct or 80) then
            if FindAndCastSkill({ "thanh tâm", "thanh tam", "tĩnh tâm" }) then
                KL3DUI._lastNmHealTick = tickNow
                return
            end
        end
    end

    if petOn and Pet and type(Pet.GetPet_Count) == "function" then
        local okCnt, cnt = pcall(function() return tonumber(Pet:GetPet_Count()) or 0 end)
        if okCnt and cnt > 0 then
            for i = 0, cnt - 1 do
                if IsPetActive(i) then
                    local phpPct = 100
                    pcall(function()
                        local php = tonumber(Pet:GetHP(i)) or 0
                        local pmhp = tonumber(Pet:GetMaxHP(i)) or 1
                        if pmhp > 0 then phpPct = (php * 100) / pmhp end
                    end)
                    if phpPct > 0 and phpPct < (petPct or 65) then
                        if selectTarget and type(SetFightPetAsMainTarget) == "function" then
                            pcall(SetFightPetAsMainTarget)
                        end
                        if FindAndCastSkill({ "thanh tâm", "thanh tam", "tĩnh tâm" }) then
                            KL3DUI._lastNmHealTick = tickNow
                            return
                        end
                    end
                    break
                end
            end
        end
    end

    if DataPool and type(DataPool.GetTeamMemberCount) == "function" then
        local okN, tcnt = pcall(function() return tonumber(DataPool:GetTeamMemberCount()) or 0 end)
        if okN and tcnt > 0 then
            for idx = 0, tcnt - 1 do
                local hpRatio = 1.0
                pcall(function()
                    if type(DataPool.GetTeamMemberInfo) == "function" then
                        local _, _, _, hp = DataPool:GetTeamMemberInfo(idx)
                        if tonumber(hp) then hpRatio = tonumber(hp) end
                    end
                end)
                if hpRatio > 0 and (hpRatio * 100) < (partyPct or 80) then
                    if selectTarget and type(SetMainTargetFromList) == "function" then
                        pcall(SetMainTargetFromList, idx)
                    end
                    if FindAndCastSkill({ "thanh tâm", "thanh tam", "tĩnh tâm" }) then
                        KL3DUI._lastNmHealTick = tickNow
                        return
                    end
                end
            end
        end
    end
end
