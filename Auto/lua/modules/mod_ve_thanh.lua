-- ============================================================================
-- Tệp: lua/modules/mod_ve_thanh.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe)
--   KHÔNG dùng: toán tử #, toán tử %, string.gmatch, string.match, ...
--   KHÔNG dùng phương thức trên chuỗi (s:method), không biến tên L.
-- Vòng về thành tự động: Địa Phủ / Đầy túi / Thiếu đồ / Đồ hỏng / Máu thấp.
-- ============================================================================

ModVeThanh = ModVeThanh or {}

ModVeThanh.Config = ModVeThanh.Config or {
    DayTui = false,
    MuaThieu = false,
    SuaDo = false,
    TriLieu = false,
    Ban = false,
    City = 0,
    SuaPct = 20,
    TriLieuPct = 30,
    SellList = "",
    BuyList = "",
    Protect = "",
    NpcBan = "",
    NpcSua = "",
    NpcMua = "",
    RideDist = 0,
}

ModVeThanh.State = ModVeThanh.State or {
    active = false,
    step = "",
    reason = "",
    startedAt = 0,
    origin = nil,
    nghi = {},
    lowHpSince = nil,
    lastCheckAt = 0,
    arrivedAt = nil,
    healAt = nil,
    lastSellAt = 0,
    sellLastN = nil,
    sellStall = 0,
    repairWaitAt = 0,
    repairLastDur = nil,
    repairTries = 0,
    buyList = nil,
    buyIdx = 1,
    buyWaitAt = 0,
    buyLastCnt = nil,
    buyStall = 0,
    fullWaitAt = 0,
    fullLogged = false,
    lastNpcKey = nil,
    dismountAt = 0,
    shopClickedAt = 0,
}

local DEFAULT_SHOP_NPCS = {
    [0] = { name = "Hà Sinh Tài", x = 95, y = 152, scene = 0 },
    [1] = { name = "Chúc Tam Niệm", x = 237, y = 168, scene = 1 },
}

local DEFAULT_REPAIR_NPCS = {
    [0] = { name = "Lâm Kim Long", x = 212, y = 156, scene = 0 },
}

local function U() return KL3DUI end

local function Trim(s)
    s = string.gsub(s or "", "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

local function Log(utf8Msg, rawSuffix)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local body = U() and U().ToGame and U().ToGame(utf8Msg) or utf8Msg
    if rawSuffix and rawSuffix ~= "" then
        body = body .. tostring(rawSuffix)
    end
    GAutoAdapter.Log(body)
end

local function WithMoveConfig(fn)
    local gc = GAutoAdapter and GAutoAdapter.Config
    local oldKL, oldDT, oldRD
    if gc then
        oldKL = gc.UseKLGraph
        oldDT = gc.UseDichTram
        oldRD = gc.RideDist
        gc.UseKLGraph = true
        gc.UseDichTram = true
        gc.RideDist = tonumber(ModVeThanh.Config.RideDist) or 0
    end
    local ok, r1, r2 = pcall(fn)
    if gc then
        gc.UseKLGraph = oldKL
        gc.UseDichTram = oldDT
        gc.RideDist = oldRD
    end
    if not ok then return nil, "ERR" end
    return r1, r2
end

local function ResetStepState()
    local st = ModVeThanh.State
    st.arrivedAt = nil
    st.healAt = nil
    st.lastSellAt = 0
    st.sellLastN = nil
    st.sellStall = 0
    st.repairWaitAt = 0
    st.repairLastDur = nil
    st.repairTries = 0
    st.buyList = nil
    st.buyIdx = 1
    st.buyWaitAt = 0
    st.buyLastCnt = nil
    st.buyStall = 0
    st.fullWaitAt = 0
    st.fullLogged = false
    st.dismountAt = 0
    st.shopClickedAt = 0
end

local function CloseNpcNow()
    local u = U()
    if u then
        if u.ShopClose then pcall(u.ShopClose) end
        if u.NpcClose then pcall(u.NpcClose) end
    end
    ModVeThanh.State.lastNpcKey = nil
end

function ModVeThanh.Reset()
    local st = ModVeThanh.State
    if st.active or st.lastNpcKey ~= nil then
        CloseNpcNow()
    end
    st.active = false
    st.step = ""
    st.reason = ""
    st.startedAt = 0
    st.origin = nil
    st.nghi = {}
    st.lowHpSince = nil
    st.lastCheckAt = 0
    ResetStepState()
end

local function ParseNpcSpec(spec)
    if type(spec) ~= "string" or spec == "" then return nil end
    local parts = {}
    local pos, n = 1, string.len(spec)
    while pos <= n do
        local sep = string.find(spec, "|", pos, true)
        if sep then
            table.insert(parts, string.sub(spec, pos, sep - 1))
            pos = sep + 1
        else
            table.insert(parts, string.sub(spec, pos))
            break
        end
    end
    if table.getn(parts) < 4 then return nil end
    local nm = Trim(parts[1])
    local x = tonumber(parts[2])
    local y = tonumber(parts[3])
    local sc = tonumber(parts[4])
    if nm == "" or not x or not y or not sc or sc < 0 then return nil end
    return { name = nm, x = x, y = y, scene = sc }
end

local function ResolveNpc(customSpec, kind, city)
    local p = ParseNpcSpec(customSpec)
    if p then return p end
    local c = tonumber(city) or 0
    local def
    if kind == "sua" then
        def = DEFAULT_REPAIR_NPCS[c] or DEFAULT_REPAIR_NPCS[0]
    else
        def = DEFAULT_SHOP_NPCS[c] or DEFAULT_SHOP_NPCS[0]
    end
    return {
        name = U().ToGame(def.name),
        x = def.x,
        y = def.y,
        scene = def.scene,
    }
end

local function NpcKey(npc)
    if not npc then return "" end
    return tostring(npc.scene) .. "|" .. tostring(npc.x) .. "|" .. tostring(npc.y) .. "|" .. tostring(npc.name)
end

local function ParseBuyList(csv)
    local out = {}
    if not csv or csv == "" then return out end
    local u = U()
    for tok in string.gfind(csv, "[^,;\r\n]+") do
        local s = Trim(tok)
        if s ~= "" then
            local colon = string.find(s, ":", 1, true)
            local nm, qty = s, 1
            if colon then
                local lastColon = colon
                while true do
                    local nxt = string.find(s, ":", lastColon + 1, true)
                    if not nxt then break end
                    lastColon = nxt
                end
                nm = Trim(string.sub(s, 1, lastColon - 1))
                local q = tonumber(Trim(string.sub(s, lastColon + 1)))
                if q then qty = math.floor(q) end
            end
            if qty < 1 then qty = 1 end
            if qty > 200 then qty = 200 end
            if nm ~= "" then
                table.insert(out, { name = nm, low = Trim(u.GL(nm)), qty = qty })
            end
        end
    end
    return out
end

local function CountBagItem(nameLow)
    local u = U()
    local total = 0
    local maxSlot = u.BagMax()
    for i = 0, maxSlot - 1 do
        local act = u.BagAction(i)
        if u.ActionId(act) > 0 then
            local nm = Trim(u.GL(u.BagItemName(act, i)))
            if nm == nameLow then
                local n = u.ItemNum(act)
                if n == nil or n <= 0 then n = 1 end
                total = total + n
            end
        end
    end
    return total
end

local function CountSellable()
    local cfg = ModVeThanh.Config
    local u = U()
    local rules = u.ItemRules(cfg.SellList)
    if table.getn(rules) == 0 then return 0 end
    local prot = u.ItemRules(cfg.Protect)
    local cnt = 0
    local maxSlot = u.BagMax()
    for i = 0, maxSlot - 1 do
        local act = u.BagAction(i)
        if u.ActionId(act) > 0 then
            local nm = u.GL(u.BagItemName(act, i))
            if u.RuleHit(nm, rules) and not u.RuleHit(nm, prot) then
                cnt = cnt + 1
            end
        end
    end
    return cnt
end

local function HasMissingBuyItem()
    local list = ParseBuyList(ModVeThanh.Config.BuyList)
    if table.getn(list) == 0 then return false end
    for _, e in ipairs(list) do
        if CountBagItem(e.low) < e.qty then return true end
    end
    return false
end

local function HasZeroBuyItem()
    local list = ParseBuyList(ModVeThanh.Config.BuyList)
    if table.getn(list) == 0 then return false end
    for _, e in ipairs(list) do
        if CountBagItem(e.low) == 0 then return true end
    end
    return false
end

local function IsBagFull()
    local used, maxS = U().BagUsage()
    return maxS > 0 and used >= maxS
end

local function IsShopOpen()
    if ModQBang and type(ModQBang._BoothOpen) == "function" then
        local ok, v = pcall(ModQBang._BoothOpen)
        if ok and v == true then return true end
    end
    return U().NpcShopOpen()
end

local function IsResting(reason, nowMs)
    local st = ModVeThanh.State
    local untilMs = st.nghi[reason]
    if not untilMs then return false end
    if nowMs < (untilMs - 600000) or nowMs >= untilMs then
        st.nghi[reason] = nil
        return false
    end
    return true
end

local function ReasonStillHolds(reason)
    local cfg = ModVeThanh.Config
    local u = U()
    if reason == "DIA_PHU" then
        return u.GetScene() == 77
    elseif reason == "THIEU_DO" then
        local used = u.BagUsage()
        return cfg.MuaThieu and used > 0 and HasZeroBuyItem()
    elseif reason == "DO_HONG" then
        local dur = u.MinEquipDur()
        return cfg.SuaDo and dur >= 0 and dur < (tonumber(cfg.SuaPct) or 20)
    elseif reason == "MAU_THAP" then
        return cfg.TriLieu and u.HpPct() < (tonumber(cfg.TriLieuPct) or 30)
    end
    return false
end

local function FinishRun(nowMs)
    local st = ModVeThanh.State
    CloseNpcNow()
    if st.reason ~= "" and st.reason ~= "DAY_TUI" and ReasonStillHolds(st.reason) then
        st.nghi[st.reason] = nowMs + 600000
    end
    st.active = false
    st.step = ""
    st.reason = ""
    st.startedAt = 0
    st.origin = nil
    st.lowHpSince = nil
    ResetStepState()
end

local function CanReturnToSpot(danhQuai, moduleOn, banKinh)
    local st = ModVeThanh.State
    if not (danhQuai and not moduleOn and not banKinh) then return false end
    if st.reason == "DIA_PHU" then return false end
    if not st.origin or st.origin.map < 0 or st.origin.map == 77 then return false end
    return true
end

local function EnterStep(nextStep, nowMs, danhQuai, moduleOn, banKinh)
    local st = ModVeThanh.State
    local cfg = ModVeThanh.Config
    local nextNpc = nil
    if nextStep == "BAN" then
        nextNpc = ResolveNpc(cfg.NpcBan, "ban", cfg.City)
    elseif nextStep == "SUA" then
        nextNpc = ResolveNpc(cfg.NpcSua, "sua", cfg.City)
    elseif nextStep == "MUA" then
        nextNpc = ResolveNpc(cfg.NpcMua, "mua", cfg.City)
    end
    if st.lastNpcKey ~= nil and (nextNpc == nil or NpcKey(nextNpc) ~= st.lastNpcKey) then
        CloseNpcNow()
    end
    ResetStepState()
    if nextStep == "DONE" then
        FinishRun(nowMs)
        return ""
    end
    st.step = nextStep
    if nextStep == "MUA" then
        st.buyList = ParseBuyList(cfg.BuyList)
        st.buyIdx = 1
    end
    return "VT_" .. nextStep
end

local function AdvanceFrom(curStep, nowMs, danhQuai, moduleOn, banKinh)
    local cfg = ModVeThanh.Config
    local st = ModVeThanh.State
    local u = U()
    local order = { "DI_THANH", "TRI_LIEU", "BAN", "SUA", "MUA", "TUI_VAN_DAY", "VE_BAI" }
    local startIdx = 1
    for i = 1, table.getn(order) do
        if order[i] == curStep then
            startIdx = i + 1
            break
        end
    end
    for i = startIdx, table.getn(order) do
        local cand = order[i]
        if cand == "TRI_LIEU" then
            if cfg.TriLieu and (u.HpPct() < 95 or u.MpPct() < 95) then
                return EnterStep("TRI_LIEU", nowMs, danhQuai, moduleOn, banKinh)
            end
        elseif cand == "BAN" then
            if cfg.Ban and CountSellable() > 0 then
                return EnterStep("BAN", nowMs, danhQuai, moduleOn, banKinh)
            end
        elseif cand == "SUA" then
            local dur = u.MinEquipDur()
            if cfg.SuaDo and dur >= 0 and dur < 100 then
                return EnterStep("SUA", nowMs, danhQuai, moduleOn, banKinh)
            end
        elseif cand == "MUA" then
            if not IsBagFull() and HasMissingBuyItem() then
                return EnterStep("MUA", nowMs, danhQuai, moduleOn, banKinh)
            end
        elseif cand == "TUI_VAN_DAY" then
            if st.reason == "DAY_TUI" and IsBagFull() then
                return EnterStep("TUI_VAN_DAY", nowMs, danhQuai, moduleOn, banKinh)
            end
        elseif cand == "VE_BAI" then
            if CanReturnToSpot(danhQuai, moduleOn, banKinh) then
                return EnterStep("VE_BAI", nowMs, danhQuai, moduleOn, banKinh)
            end
        end
    end
    return EnterStep("DONE", nowMs, danhQuai, moduleOn, banKinh)
end

local SHOP_OPT_KEYS = nil
local REPAIR_OPT_KEYS = nil

local function GetShopKeys(allowRepair)
    local u = U()
    if not SHOP_OPT_KEYS then
        SHOP_OPT_KEYS = u.K({ "mua", "cửa hàng", "giao dịch", "thương điếm", "tạp hóa", "bán" })
    end
    if allowRepair then
        if not REPAIR_OPT_KEYS then
            REPAIR_OPT_KEYS = u.K({ "mua", "cửa hàng", "giao dịch", "thương điếm", "tạp hóa", "bán", "sửa" })
        end
        return REPAIR_OPT_KEYS
    end
    return SHOP_OPT_KEYS
end

local function EnsureShopOpen(npc, allowRepair, nowMs)
    local st = ModVeThanh.State
    local u = U()
    local nKey = NpcKey(npc)
    if st.lastNpcKey == nKey and IsShopOpen() then
        return "OPEN"
    end
    local sc = u.GetScene()
    local px, py = u.GetPos()
    if sc ~= npc.scene or u.Dist(px, py, npc.x, npc.y) > 4 then
        st.arrivedAt = nil
        WithMoveConfig(function()
            GAutoAdapter.MoveTo(npc.x, npc.y, npc.scene, nowMs, 3, npc.name)
        end)
        return "MOVING"
    end
    if not st.arrivedAt then st.arrivedAt = nowMs end
    if nowMs >= st.arrivedAt and (nowMs - st.arrivedAt) > 40000 then
        Log("Về thành: quá 40 giây không mở được cửa hàng NPC, bỏ bước: ", npc.name)
        CloseNpcNow()
        return "TIMEOUT"
    end
    if IsShopOpen() then
        st.lastNpcKey = nKey
        return "OPEN"
    end
    if u.IsMounted and u.IsMounted() then
        if st.dismountAt == 0 or nowMs < st.dismountAt or (nowMs - st.dismountAt) >= 2000 then
            st.dismountAt = nowMs
            if u.ToggleMount then pcall(u.ToggleMount) end
        end
        return "DISMOUNT"
    end
    if u.NpcDialogOpen() then
        if st.shopClickedAt == 0 or nowMs < st.shopClickedAt or (nowMs - st.shopClickedAt) >= 1500 then
            local keys = GetShopKeys(allowRepair)
            for _, o in ipairs(u.NpcOptions()) do
                if u.MatchAny(u.GL(o.text), keys) then
                    st.shopClickedAt = nowMs
                    u.NpcClick(o.i, o.script, o.opt)
                    break
                end
            end
        end
        return "DIALOG"
    end
    local found = u.NpcFind(npc.name, npc.x, npc.y, 8)
    if not found then found = u.NpcFind("", npc.x, npc.y, 6) end
    if found then
        u.NpcTalk(found, nowMs, "vt_npc")
    end
    return "TALK"
end

local function CheckTrigger(nowMs, danhQuai, moduleOn)
    local cfg = ModVeThanh.Config
    local st = ModVeThanh.State
    local u = U()
    if u.IsDead() then return nil end
    if u.InDungeon() then return nil end
    if ModThuongNhan and ModThuongNhan.Config and ModThuongNhan.Config.Enabled then return nil end
    local sc = u.GetScene()
    if sc < 0 then return nil end

    local anyOn = cfg.DayTui or cfg.MuaThieu or cfg.SuaDo or cfg.TriLieu or cfg.Ban
    if sc == 77 and anyOn and not IsResting("DIA_PHU", nowMs) then
        return "DIA_PHU"
    end
    if cfg.DayTui and not IsResting("DAY_TUI", nowMs) and IsBagFull() then
        return "DAY_TUI"
    end

    if danhQuai and not moduleOn then
        if cfg.TriLieu and not IsResting("MAU_THAP", nowMs) and u.HpPct() < (tonumber(cfg.TriLieuPct) or 30) then
            if not st.lowHpSince or nowMs < st.lowHpSince then
                st.lowHpSince = nowMs
            end
        else
            st.lowHpSince = nil
        end

        if st.lastCheckAt == 0 or nowMs < st.lastCheckAt or (nowMs - st.lastCheckAt) >= 2000 then
            st.lastCheckAt = nowMs
            if cfg.MuaThieu and not IsResting("THIEU_DO", nowMs) then
                local used = u.BagUsage()
                if used > 0 and HasZeroBuyItem() then
                    return "THIEU_DO"
                end
            end
            if cfg.SuaDo and not IsResting("DO_HONG", nowMs) then
                local dur = u.MinEquipDur()
                if dur >= 0 and dur < (tonumber(cfg.SuaPct) or 20) then
                    return "DO_HONG"
                end
            end
            if cfg.TriLieu and not IsResting("MAU_THAP", nowMs) then
                if st.lowHpSince and (nowMs - st.lowHpSince) >= 5000 then
                    return "MAU_THAP"
                end
            end
        end
    else
        st.lowHpSince = nil
    end
    return nil
end

function ModVeThanh.Step(nowMs, danhQuai, moduleOn, banKinh)
    nowMs = tonumber(nowMs) or 0
    local st = ModVeThanh.State
    local cfg = ModVeThanh.Config
    local u = U()
    if not u then
        __KL3D_OUT = ""
        return ""
    end

    if not st.active then
        local reason = CheckTrigger(nowMs, danhQuai, moduleOn)
        if not reason then
            __KL3D_OUT = ""
            return ""
        end
        local sc = u.GetScene()
        local px, py = u.GetPos()
        st.active = true
        st.reason = reason
        st.startedAt = nowMs
        st.origin = { map = sc, x = px, y = py }
        st.step = "DI_THANH"
        st.lastNpcKey = nil
        ResetStepState()
        if u.SetAutoTrain then pcall(u.SetAutoTrain, false) end
        Log("Về thành: bắt đầu (" .. reason .. ").")
    end

    if u.IsDead() then
        CloseNpcNow()
        st.active = false
        st.step = ""
        st.reason = ""
        st.startedAt = 0
        st.origin = nil
        ResetStepState()
        __KL3D_OUT = ""
        return ""
    end

    if st.active and u.NmGate and u.NmGate(nowMs) then
        local prevOut = "VT_" .. tostring(st.step)
        __KL3D_OUT = prevOut
        return prevOut
    end

    if nowMs < st.startedAt or (nowMs - st.startedAt) > 1200000 then
        local oldReason = st.reason
        Log("Về thành: quá 20 phút hoặc đồng hồ quay vòng, hủy vòng và nghỉ 10 phút.")
        CloseNpcNow()
        if oldReason ~= "" then st.nghi[oldReason] = nowMs + 600000 end
        st.active = false
        st.step = ""
        st.reason = ""
        st.startedAt = 0
        st.origin = nil
        ResetStepState()
        __KL3D_OUT = ""
        return ""
    end

    local out = "VT_" .. tostring(st.step)

    if st.step == "DI_THANH" then
        local sc = u.GetScene()
        if sc == 0 or sc == 1 or sc == 2 then
            out = AdvanceFrom("DI_THANH", nowMs, danhQuai, moduleOn, banKinh)
        else
            local targetCity = tonumber(cfg.City) or 0
            if targetCity < 0 or targetCity > 2 then targetCity = 0 end
            WithMoveConfig(function()
                GAutoAdapter.GoToMap(targetCity, nowMs)
            end)
            out = "VT_DI_THANH"
        end

    elseif st.step == "TRI_LIEU" then
        if st.healAt then
            if nowMs < st.healAt or (nowMs - st.healAt) >= 2000 then
                out = AdvanceFrom("TRI_LIEU", nowMs, danhQuai, moduleOn, banKinh)
            else
                out = "VT_TRI_LIEU"
            end
        else
            local hr = WithMoveConfig(function()
                return u.HealAndRepairAtCity(u.HpPct(), u.MpPct(), nowMs, 95)
            end)
            if hr == "FULL" or hr == "NOT_CITY" or hr == "NO_NPC_SKIP" then
                out = AdvanceFrom("TRI_LIEU", nowMs, danhQuai, moduleOn, banKinh)
            elseif hr == "HEALED" then
                st.healAt = nowMs
                out = "VT_TRI_LIEU"
            else
                out = "VT_TRI_LIEU"
            end
        end

    elseif st.step == "BAN" then
        local npc = ResolveNpc(cfg.NpcBan, "ban", cfg.City)
        local r = EnsureShopOpen(npc, false, nowMs)
        if r == "TIMEOUT" then
            out = AdvanceFrom("BAN", nowMs, danhQuai, moduleOn, banKinh)
        elseif r == "OPEN" then
            if st.lastSellAt == 0 or nowMs < st.lastSellAt or (nowMs - st.lastSellAt) >= 700 then
                st.lastSellAt = nowMs
                local cnt = CountSellable()
                if cnt == 0 then
                    out = AdvanceFrom("BAN", nowMs, danhQuai, moduleOn, banKinh)
                else
                    if st.sellLastN ~= nil then
                        if cnt < st.sellLastN then
                            st.sellStall = 0
                        else
                            st.sellStall = (st.sellStall or 0) + 1
                            if st.sellStall >= 3 then
                                Log("Về thành: số món cần bán không giảm sau 3 lần, bỏ bước bán.")
                                out = AdvanceFrom("BAN", nowMs, danhQuai, moduleOn, banKinh)
                                __KL3D_OUT = out
                                return out
                            end
                        end
                    end
                    st.sellLastN = cnt
                    u.SellItems(cfg.SellList, cfg.Protect, 5)
                    out = "VT_BAN"
                end
            else
                out = "VT_BAN"
            end
        else
            out = "VT_BAN"
        end

    elseif st.step == "SUA" then
        local npc = ResolveNpc(cfg.NpcSua, "sua", cfg.City)
        local r = EnsureShopOpen(npc, true, nowMs)
        if r == "TIMEOUT" then
            out = AdvanceFrom("SUA", nowMs, danhQuai, moduleOn, banKinh)
        elseif r == "OPEN" then
            if st.repairWaitAt > 0 then
                if nowMs >= st.repairWaitAt and (nowMs - st.repairWaitAt) < 2000 then
                    out = "VT_SUA"
                else
                    st.repairWaitAt = 0
                    local dur = u.MinEquipDur()
                    if dur < 0 or dur >= 100 then
                        out = AdvanceFrom("SUA", nowMs, danhQuai, moduleOn, banKinh)
                    elseif st.repairLastDur ~= nil and dur <= st.repairLastDur then
                        st.repairTries = (st.repairTries or 0) + 1
                        if st.repairTries >= 2 then
                            Log("Về thành: NPC này không sửa được hoặc không đủ tiền")
                            out = AdvanceFrom("SUA", nowMs, danhQuai, moduleOn, banKinh)
                        else
                            st.repairLastDur = dur
                            u.RepairAllNow()
                            st.repairWaitAt = nowMs
                            out = "VT_SUA"
                        end
                    else
                        st.repairTries = 0
                        st.repairLastDur = dur
                        u.RepairAllNow()
                        st.repairWaitAt = nowMs
                        out = "VT_SUA"
                    end
                end
            else
                local dur = u.MinEquipDur()
                if dur < 0 or dur >= 100 then
                    out = AdvanceFrom("SUA", nowMs, danhQuai, moduleOn, banKinh)
                else
                    st.repairLastDur = dur
                    u.RepairAllNow()
                    st.repairWaitAt = nowMs
                    out = "VT_SUA"
                end
            end
        else
            out = "VT_SUA"
        end

    elseif st.step == "MUA" then
        if IsBagFull() then
            Log("Về thành: túi đầy, dừng mua đồ.")
            out = AdvanceFrom("MUA", nowMs, danhQuai, moduleOn, banKinh)
        else
            local npc = ResolveNpc(cfg.NpcMua, "mua", cfg.City)
            local r = EnsureShopOpen(npc, false, nowMs)
            if r == "TIMEOUT" then
                out = AdvanceFrom("MUA", nowMs, danhQuai, moduleOn, banKinh)
            elseif r == "OPEN" then
                if not st.buyList then
                    st.buyList = ParseBuyList(cfg.BuyList)
                    st.buyIdx = 1
                end
                local waitDone = true
                if st.buyWaitAt > 0 then
                    if nowMs >= st.buyWaitAt and (nowMs - st.buyWaitAt) < 1500 then
                        waitDone = false
                    else
                        st.buyWaitAt = 0
                        local curEntry = st.buyList[st.buyIdx]
                        if curEntry then
                            local curCnt = CountBagItem(curEntry.low)
                            if curCnt <= (st.buyLastCnt or 0) then
                                st.buyStall = (st.buyStall or 0) + 1
                                if st.buyStall >= 3 then
                                    Log("Về thành: mua không tăng sau 3 lần, bỏ món: ", curEntry.name)
                                    st.buyIdx = st.buyIdx + 1
                                    st.buyStall = 0
                                    st.buyLastCnt = nil
                                end
                            else
                                st.buyStall = 0
                            end
                        end
                    end
                end
                if waitDone then
                    local totalItems = table.getn(st.buyList)
                    local target = nil
                    local targetCnt = 0
                    while st.buyIdx <= totalItems do
                        local e = st.buyList[st.buyIdx]
                        local c = CountBagItem(e.low)
                        if c < e.qty then
                            target = e
                            targetCnt = c
                            break
                        end
                        st.buyIdx = st.buyIdx + 1
                        st.buyStall = 0
                        st.buyLastCnt = nil
                    end
                    if not target then
                        out = AdvanceFrom("MUA", nowMs, danhQuai, moduleOn, banKinh)
                    else
                        local need = target.qty - targetCnt
                        if need > 99 then need = 99 end
                        local bought = nil
                        if ModQBang and type(ModQBang._BuyBooth) == "function" then
                            bought = ModQBang._BuyBooth(function(nm)
                                return Trim(u.GL(nm)) == target.low
                            end, need)
                        end
                        if bought then
                            st.buyLastCnt = targetCnt
                            st.buyWaitAt = nowMs
                        else
                            Log("Về thành: NPC không bán món: ", target.name)
                            st.buyIdx = st.buyIdx + 1
                            st.buyStall = 0
                            st.buyLastCnt = nil
                        end
                        out = "VT_MUA"
                    end
                else
                    out = "VT_MUA"
                end
            else
                out = "VT_MUA"
            end
        end

    elseif st.step == "TUI_VAN_DAY" then
        if not st.fullLogged then
            st.fullLogged = true
            Log("Về thành: bán xong nhưng túi vẫn đầy, đứng chờ ở thành.")
        end
        if st.fullWaitAt == 0 or nowMs < st.fullWaitAt or (nowMs - st.fullWaitAt) >= 5000 then
            st.fullWaitAt = nowMs
            if not IsBagFull() then
                out = AdvanceFrom("TUI_VAN_DAY", nowMs, danhQuai, moduleOn, banKinh)
                __KL3D_OUT = out
                return out
            end
        end
        out = "VT_TUI_VAN_DAY"

    elseif st.step == "VE_BAI" then
        if not CanReturnToSpot(danhQuai, moduleOn, banKinh) then
            FinishRun(nowMs)
            out = ""
        else
            local _, mvSt = WithMoveConfig(function()
                return GAutoAdapter.MoveTo(st.origin.x, st.origin.y, st.origin.map, nowMs, 5)
            end)
            if mvSt == "ARRIVED" or mvSt == "KET_CUNG" or mvSt == "NO_PATH" then
                FinishRun(nowMs)
                out = ""
            else
                out = "VT_VE_BAI"
            end
        end

    else
        FinishRun(nowMs)
        out = ""
    end

    __KL3D_OUT = out
    return out
end
