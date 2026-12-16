-- ============================================================================
-- Tàng Bảo Đồ (BTD-3, 15/12/2026, Sandy).
-- Spec: SUA_LOI/2026-12-15_SPEC_BTD03_Q_TRUNG_HUNG_NGO_GIOI_TO_CHAU.md
-- 2 chế độ (C.CheDo):
--   1. "Q_NGO_GIOI" (mặc định mới): Q Trừng hung đả đồ (script 229020, mission 1200) tại Ngô Giới (Tô Châu, scene 1):
--      Kiểm sổ Q -> Nhận Q (đủ vòng -> mở BTĐ nếu bật rồi dừng DU_VONG; kiểm tiền >= 1000, túi chưa đầy) ->
--      Đọc điểm từ Variable(i,2/3/4/5) (dự phòng _INFOAIM) -> Đi tới điểm, xuống ngựa ->
--      Dùng Trừng ác lệnh (40004000), chờ 2 s, chỉ đánh quái mới sinh (KL3D_ListMobs) tối đa 120 s ->
--      Xong (k0=1) nhặt bọc 3 lần cách 1.5 s -> Về Ngô Giới trả Q (Continue(1), Complete(0)) -> vòng +1.
--   2. "MO_BAN_DO" (vòng cũ BTD-2, hoặc chạy sau khi đủ vòng nếu C.MoBanDo == true):
--      Mở Bảo tàng đồ (30000000, bỏ 30505205), đọc KL3D_BagItemRaw (log hex 1 lần), dự phòng ParseDesc,
--      bỏ qua cổng phó bản kho báu (229021).
-- Câu hỏi chống treo máy (LuaFnSendGuajiQuestion): KHÔNG tự trả lời/né; phát hiện thì dừng và báo người chơi.
-- Lua 5.0.1: không dùng #, toán tử %, gmatch/match, ..., s:method(), biến L[, dấu backslash trong chuỗi.
-- ============================================================================
ModTangBaoDo = ModTangBaoDo or {}
ModTangBaoDo.Config = ModTangBaoDo.Config or {}
local C = ModTangBaoDo.Config
if C.Enabled == nil then C.Enabled = false end
if C.CheDo == nil then C.CheDo = "Q_NGO_GIOI" end
if C.SoVong == nil then C.SoVong = 10 end
if C.MoBanDo == nil then C.MoBanDo = true end
C.BanKinh = C.BanKinh or 15

ModTangBaoDo.VER = "BTD-4 Q Ngo Gioi + chong tu ngat (15/12)"
ModTangBaoDo.ITEM_KEYS = { "tàng bảo đồ", "bảo tàng đồ", "bảo đồ" }
-- Dữ liệu chuẩn trích từ server gốc (osuzhou_wujie.lua / event_chengxiongdatu.lua / cangbaotu.lua)
ModTangBaoDo.SCRIPT_TRUNG_HUNG = 229020
ModTangBaoDo.MISSION_TRUNG_HUNG = 1200
ModTangBaoDo.SCRIPT_KHO_BAU = 229021
ModTangBaoDo.NPC_NGO_GIOI = { scene = 1, name = "Ngô Giới", script = 1058, introOpt = 10 }
ModTangBaoDo.ITEM_TRUNG_AC_LENH = 40004000
ModTangBaoDo.ITEM_BAO_TANG_DO = 30000000
ModTangBaoDo.MAP_ITEM_IDS = { [30000000] = true }
ModTangBaoDo.TIM_QUAI_MS = 1200000

local function NewState()
    return {
        rounds = 0,
        mapRounds = 0,
        noDrop = 0,
        acceptMiss = 0,
        returnRetry = 0,
        wrongNpc = 0,
        cmdMiss = 0,
        openingMaps = false,
        cmdUseCount = 0,
    }
end

ModTangBaoDo.State = ModTangBaoDo.State or NewState()
ModTangBaoDo._ngoGioiPos = ModTangBaoDo._ngoGioiPos or nil
ModTangBaoDo._ngoGioiLogged = ModTangBaoDo._ngoGioiLogged or false
ModTangBaoDo._cmdSlotLogged = ModTangBaoDo._cmdSlotLogged or false

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw)
    if Q and Q.Log then
        Q.Log("Tàng Bảo Đồ: " .. tostring(msg or ""), raw)
    end
end

local function Stop(why)
    local ui = U()
    if ui and ui.SetAutoTrain then ui.SetAutoTrain(false) end
    Log("DỪNG - ", why)
    ModTangBaoDo.State = NewState()
    return "BTD_DUNG_" .. tostring(why or "")
end

function ModTangBaoDo.Reset()
    ModTangBaoDo.State = NewState()
end

-- ---------------------------------------------------------------------------
-- Tiện ích chung: tiền, túi, câu hỏi chống treo máy, hội thoại, quái Core
-- ---------------------------------------------------------------------------
local function ReadPlayerMoney()
    if not Player or type(Player.GetData) ~= "function" then return nil end
    local ok1, m1 = pcall(function() return tonumber(Player:GetData("MONEY")) end)
    local ok2, m2 = pcall(function() return tonumber(Player:GetData("MONEY_JZ")) end)
    local v1 = (ok1 and m1 and m1 >= 0) and m1 or nil
    local v2 = (ok2 and m2 and m2 >= 0) and m2 or nil
    if v1 == nil and v2 == nil then return nil end
    return (v1 or 0) + (v2 or 0), (v1 or 0), (v2 or 0)
end

local function IsBagFull(ui)
    if not ui or type(ui.BagUsage) ~= "function" then return false end
    local ok, used, maxSlot = pcall(ui.BagUsage)
    if ok and maxSlot and maxSlot > 0 and used and used >= maxSlot then
        return true
    end
    return false
end

-- Chỉ phát hiện khung câu hỏi chống treo máy để dừng và báo người chơi (KHÔNG tự trả lời/né).
local function HasGuajiQuestion(ui)
    if not ui or type(ui.EnvVisible) ~= "function" then return false end
    if ui.EnvVisible("AntiRobot_Env") == true then return true end
    if ui.EnvVisible("GuajiQuestion_Env") == true then return true end
    return false
end

local function FormatOptionsDetail()
    local parts = {}
    local ui = U()
    if not (ui and ui.NpcOptions) then return "" end
    for _, o in ipairs(ui.NpcOptions()) do
        table.insert(parts,
            tostring(o.i) .. ":kind=" .. tostring(o.kind) ..
            ",t=" .. tostring(o.t) ..
            ",script=" .. tostring(o.script) ..
            ",opt=" .. tostring(o.opt) ..
            " " .. tostring(o.text))
    end
    return table.concat(parts, " / ")
end

local function ParseMobList(raw)
    local out = {}
    if type(raw) ~= "string" or raw == "" then return out end
    local pos, n = 1, string.len(raw)
    while pos <= n do
        local sep = string.find(raw, ";", pos, true)
        local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
        pos = sep and (sep + 1) or (n + 1)
        local _, _, sid, sx, sy, shp, sflag, nm = string.find(seg, "^(%-?%d+),([%-%d%.]+),([%-%d%.]+),(%-?%d+),(%-?%d+),(.*)$")
        if sid then
            table.insert(out, {
                sid = tonumber(sid),
                x = tonumber(sx) or 0,
                y = tonumber(sy) or 0,
                hp = tonumber(shp) or -1,
                flag = tonumber(sflag) or 0,
                name = nm or "",
            })
        end
    end
    return out
end

local function ListMobsCore()
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, raw = pcall(KL3D_ListMobs)
    if not ok or type(raw) ~= "string" then return nil end
    return ParseMobList(raw)
end

local function SnapshotMobSids(mobs)
    local set = {}
    for _, m in ipairs(mobs or {}) do
        if m.sid then set[m.sid] = true end
    end
    return set
end

local function IsMobAlive(m)
    if not m then return false end
    if m.flag and m.flag ~= 0 then return false end
    if m.hp ~= nil and m.hp == 0 then return false end
    return true
end

local function FindNewMob(mobs, beforeSet, cx, cy, radius, skipNames, lockedSid)
    local ui = U()
    if lockedSid then
        for _, m in ipairs(mobs or {}) do
            if m.sid == lockedSid and IsMobAlive(m) and not (skipNames and skipNames[m.name]) then
                return m
            end
        end
    end
    local best, bestD = nil, (tonumber(radius) or 40) + 0.001
    for _, m in ipairs(mobs or {}) do
        if IsMobAlive(m) and not (skipNames and skipNames[m.name]) then
            if not (beforeSet and beforeSet[m.sid]) then
                local d = ui.Dist(cx, cy, m.x, m.y)
                if d < bestD then
                    bestD = d
                    best = m
                end
            end
        end
    end
    return best
end

-- ---------------------------------------------------------------------------
-- Túi đồ: bản đồ 30000000 & Trừng ác lệnh 40004000
-- ---------------------------------------------------------------------------
local function ItemDesc(act, slot)
    local d = ""
    local tries = {
        function() return act:GetItemDesc() end,
        function() return act:GetDesc() end,
        function() return PlayerPackage:GetItemDesc(slot) end,
        function() return GetItemDesc(slot) end,
    }
    for _, f in ipairs(tries) do
        local ok, r = pcall(f)
        if ok and r and tostring(r) ~= "" then d = tostring(r) break end
    end
    return d
end

--- Tìm toạ độ trong mô tả: "#{_INFOAIMx,y,scene}" hoặc "<tên bản đồ> ... x,y" / "(x,y)"
local function ParseDesc(desc)
    local aim = Q.ParseAim(desc)
    if aim and aim.scene >= 0 then return aim end
    local _, _, x, y = string.find(desc or "", "(%d+)%s*[,/]%s*(%d+)")
    if not x then return nil end
    if KLMapGraph and KLMapGraph.Known then
        for sc, _ in pairs(KLMapGraph.Known) do
            local nm = Q.SceneName(sc)
            if nm ~= "" and string.find(desc, nm, 1, true) then
                return { x = tonumber(x), y = tonumber(y), scene = sc }
            end
        end
    end
    return nil
end

local function IsMapItem(ui, act, i)
    if not act or ui.ActionId(act) <= 0 then return false end
    if ui.BagItemDefId then
        local def = ui.BagItemDefId(act, i)
        if def and def > 0 then
            -- Có defId rõ ràng (ưu tiên Core KL3D_BagItemParam): chỉ nhận 30000000, loại 30505205 và mọi item khác.
            return ModTangBaoDo.MAP_ITEM_IDS[def] == true
        end
    end
    return Q.HasKey(ui.BagItemName(act, i), ModTangBaoDo.ITEM_KEYS)
end

local function FindMapInBag()
    local ui = U()
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if IsMapItem(ui, act, i) then
            return i, act, ui.BagItemName(act, i)
        end
    end
    return nil, nil, ""
end

local function CountMaps()
    local ui = U()
    local n = 0
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if IsMapItem(ui, act, i) then
            local k = ui.ItemNum(act)
            if k < 1 then k = 1 end
            n = n + k
        end
    end
    return n
end

local function FindBagItemByDefId(targetDefId)
    local ui = U()
    local mx = (ui and ui.BagMax) and tonumber(ui.BagMax()) or 0
    if not mx or mx < 150 then mx = 150 end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if act and ui.ActionId(act) > 0 and ui.BagItemDefId then
            local def = ui.BagItemDefId(act, i)
            if def == targetDefId then
                if targetDefId == ModTangBaoDo.ITEM_TRUNG_AC_LENH and not ModTangBaoDo._cmdSlotLogged then
                    ModTangBaoDo._cmdSlotLogged = true
                    Log("tìm thấy Trừng ác lệnh (40004000) ở ô " .. tostring(i))
                end
                return i, act, ui.BagItemName(act, i)
            end
        end
    end
    return nil, nil, ""
end

-- ---------------------------------------------------------------------------
-- Tìm NPC Ngô Giới (Tô Châu, scene 1): ưu tiên Core KL3D_FindNpc, dự phòng Tiên nhân chỉ lộ
-- ---------------------------------------------------------------------------
local function FindNgoGioiByAutoSearch()
    if not DataPool or type(DataPool.GetAutoSearchSceneStartEnd) ~= "function"
        or type(DataPool.GetAutoSearchSceneItem) ~= "function" then
        return nil
    end
    local ui = U()
    local keyLow = (ui and ui.GL and ui.ToGame) and ui.GL(ui.ToGame("Ngô Giới")) or ""
    local okSE, a, b = pcall(function() return DataPool:GetAutoSearchSceneStartEnd(1) end)
    a = okSE and tonumber(a) or nil
    b = okSE and tonumber(b) or nil
    if not a or not b or b < a or a < 0 then return nil end
    local cnt = b - a + 1
    if cnt > 600 then cnt = 600 end
    for j = 1, cnt do
        local okI, r = pcall(function() return { DataPool:GetAutoSearchSceneItem(1, j) } end)
        if okI and r and r[4] then
            local nm = tostring(r[4])
            local low = (ui and ui.GL) and ui.GL(nm) or string.lower(nm)
            if (keyLow ~= "" and string.find(low, keyLow, 1, true) ~= nil)
                or string.find(string.lower(nm), "ngo gioi", 1, true) ~= nil then
                local x = tonumber(r[2])
                local y = tonumber(r[3])
                if x and y and (x > 0 or y > 0) then
                    return { scene = 1, x = x, y = y, src = "tien_nhan_chi_lo" }
                end
            end
        end
    end
    return nil
end

local function LogNgoGioiPosOnce(pos)
    if not pos or ModTangBaoDo._ngoGioiLogged then return end
    ModTangBaoDo._ngoGioiLogged = true
    Log("tìm thấy Ngô Giới Tô Châu tại (" .. tostring(pos.x) .. "," .. tostring(pos.y) .. ") nguồn=" .. tostring(pos.src or "?"))
end

local function FindNgoGioiPos(ui)
    local nameG = (ui and ui.ToGame) and ui.ToGame(ModTangBaoDo.NPC_NGO_GIOI.name) or ModTangBaoDo.NPC_NGO_GIOI.name
    -- 1. Ưu tiên Core KL3D_FindNpc khi đang ở Tô Châu (scene 1)
    if Q.InScene(1) then
        local px, py = ui.GetPos()
        if type(ui.NpcFind) == "function" then
            local npc = ui.NpcFind(nameG, px, py, 500)
            if npc and npc.sid and npc.sid >= 0 then
                local pos = { scene = 1, x = npc.x, y = npc.y, sid = npc.sid, src = "KL3D_FindNpc" }
                ModTangBaoDo._ngoGioiPos = pos
                LogNgoGioiPosOnce(pos)
                return pos, npc
            end
        end
        if type(ui.ListNpcs) == "function" then
            local keyLow = ui.GL and ui.GL(nameG) or ""
            for _, o in ipairs(ui.ListNpcs()) do
                if o.name and o.name ~= "" and keyLow ~= "" and string.find(ui.GL(o.name), keyLow, 1, true) ~= nil then
                    local pos = { scene = 1, x = o.x, y = o.y, sid = o.sid, src = "KL3D_ListNpcs" }
                    ModTangBaoDo._ngoGioiPos = pos
                    LogNgoGioiPosOnce(pos)
                    return pos, o
                end
            end
        end
    end
    -- 2. Đã tìm thấy trước đó
    if ModTangBaoDo._ngoGioiPos then
        return ModTangBaoDo._ngoGioiPos, nil
    end
    -- 3. Dự phòng Tiên nhân chỉ lộ (scene 1)
    local autoPos = FindNgoGioiByAutoSearch()
    if autoPos then
        ModTangBaoDo._ngoGioiPos = autoPos
        LogNgoGioiPosOnce(autoPos)
        return autoPos, nil
    end
    return nil, nil
end

local function TalkToNgoGioi(nowMs, key)
    local ui = U()
    local pos, liveNpc = FindNgoGioiPos(ui)
    if not pos then
        if not Q.InScene(1) then
            local _, m = GAutoAdapter.MoveTo(180, 180, 1, nowMs, 5)
            return "DI_" .. tostring(m)
        end
        return "KHONG_THAY_NGO_GIOI"
    end
    local px, py = ui.GetPos()
    local inToChau = Q.InScene(1)
    local dist = ui.Dist(px, py, pos.x, pos.y)
    if ui.NpcDialogOpen() and inToChau and dist <= 6 then
        return "OPEN"
    end
    if not inToChau or dist > 4 then
        local npcG = ui.ToGame(ModTangBaoDo.NPC_NGO_GIOI.name)
        local _, m = GAutoAdapter.MoveTo(pos.x, pos.y, 1, nowMs, 3, npcG)
        if m == "KET_CUNG" then return "KET_CUNG" end
        if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
    end
    local npc = liveNpc
    if not npc and type(ui.NpcFind) == "function" then
        npc = ui.NpcFind(ui.ToGame(ModTangBaoDo.NPC_NGO_GIOI.name), pos.x, pos.y, 10)
    end
    if not npc and type(ui.NpcFind) == "function" then
        npc = ui.NpcFind("", pos.x, pos.y, 4)
    end
    if not npc then return "KHONG_THAY_NPC" end
    local okt, why = ui.NpcTalk(npc, nowMs, key)
    if okt then return "OPEN" end
    return "MO_" .. tostring(why)
end

-- ---------------------------------------------------------------------------
-- Sổ Q 229020 & biến điểm Q
-- ---------------------------------------------------------------------------
local function FindTrungHungMission(missions)
    return Q.ById(missions, ModTangBaoDo.SCRIPT_TRUNG_HUNG)
end

local function ReadMissionVars(idx)
    local vars = {}
    if not DataPool or type(DataPool.GetPlayerMission_Variable) ~= "function" then
        return vars
    end
    for k = 0, 5 do
        local ok, v = pcall(function() return tonumber(DataPool:GetPlayerMission_Variable(idx, k)) end)
        vars[k] = (ok and v) or 0
    end
    return vars
end

local function ParsePoint(m, vars)
    local v2 = vars[2]
    local v3 = vars[3]
    local v4 = vars[4]
    local v5 = vars[5]
    local r = (v5 and v5 > 0) and v5 or 5
    if v2 ~= nil and v2 >= 0 and v3 and v3 > 0 and v4 and v4 > 0 then
        return { scene = v2, x = v3, z = v4, r = r, src = "var" }
    end
    local aim = Q.ParseAim(m and m.memo or "")
    if aim and aim.scene and aim.scene >= 0 and aim.x and aim.y and (aim.x > 0 or aim.y > 0) then
        return { scene = aim.scene, x = aim.x, z = aim.y, r = r, src = "memo" }
    end
    return nil
end

local function IsIntroOption(o)
    if not o then return true end
    local sc = tonumber(o.script)
    local opt = tonumber(o.opt)
    if sc == ModTangBaoDo.NPC_NGO_GIOI.script and opt == ModTangBaoDo.NPC_NGO_GIOI.introOpt then
        return true
    end
    if o.t == 11 or tostring(o.kind) == "11" then
        return true
    end
    return false
end

local function IsNgoGioiDialog(ui)
    if not ui or type(ui.NpcOptions) ~= "function" then return false end
    for _, o in ipairs(ui.NpcOptions()) do
        local sc = tonumber(o.script)
        if sc == ModTangBaoDo.NPC_NGO_GIOI.script or sc == ModTangBaoDo.SCRIPT_TRUNG_HUNG then
            return true
        end
    end
    return false
end

local function ClickTrungHungOption(preferType)
    if preferType then
        local o = Q.ClickWhere(function(x)
            return (not IsIntroOption(x))
                and tonumber(x.script) == ModTangBaoDo.SCRIPT_TRUNG_HUNG
                and x.t == preferType
        end)
        if o then return o end
    end
    return Q.ClickWhere(function(x)
        return (not IsIntroOption(x)) and tonumber(x.script) == ModTangBaoDo.SCRIPT_TRUNG_HUNG
    end)
end

-- ---------------------------------------------------------------------------
-- Phần 2: MO_BAN_DO (vòng BTD-2 nâng cấp: đọc Core KL3D_BagItemRaw, bỏ 30505205, bỏ qua cổng 229021)
-- ---------------------------------------------------------------------------
local function HasKhoBauPortalDialog(ui)
    if not ui or not ui.NpcDialogOpen() or type(ui.NpcOptions) ~= "function" then return false end
    for _, o in ipairs(ui.NpcOptions()) do
        if tonumber(o.script) == ModTangBaoDo.SCRIPT_KHO_BAU then
            return true
        end
    end
    return false
end

local function StepMoBanDo(nowMs, stopCodeWhenEmpty)
    local st = ModTangBaoDo.State
    local ui = U()
    local emptyCode = stopCodeWhenEmpty or "HET_BAN_DO"

    -- Đang đánh sau khi dùng bản đồ
    if st.fightUntil then
        if HasKhoBauPortalDialog(ui) then
            ui.NpcClose()
            KL3DUI.SetAutoTrain(false)
            Log("gặp cổng phó bản kho báu (229021, cần đội >= 3) -> không vào, mở bản đồ kế.")
            st.fightUntil = nil
            st.target = nil
            st.noDrop = 0
            st.mapRounds = (st.mapRounds or 0) + 1
            return "BTD_BO_QUA_KHO_BAU"
        end
        if nowMs < st.fightUntil then
            if ui.NpcDialogOpen() then ui.NpcClose() end
            if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
                KL3DUI.SetAutoTrain(false)
                if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
            end
            __KL3D_OUT = nil
            pcall(ui.FightStep, false, tonumber(C.BanKinh) or 15, -1, st.cx, st.cy, nowMs)
            if not st.pickAt or nowMs - st.pickAt >= 2500 then
                st.pickAt = nowMs
                if ui.PickAll then pcall(ui.PickAll) end
            end
            return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
        end
        st.fightUntil = nil
        KL3DUI.SetAutoTrain(false)
        local left = CountMaps()
        if left >= (st.countBefore or 0) then
            st.noDrop = (st.noDrop or 0) + 1
        else
            st.noDrop = 0
            st.mapRounds = (st.mapRounds or 0) + 1
        end
        Log("xong lượt mở bản đồ, còn " .. left .. " bản đồ, đã mở " .. tostring(st.mapRounds or 0))
        if st.noDrop >= 2 then
            Log("dùng 2 lần mà bản đồ không giảm. Mô tả: ", tostring(st.desc or ""))
            return Stop("DUNG_KHONG_DUOC")
        end
        st.target = nil
        return "BTD_XONG_LUOT"
    end

    local slot, act, nm = FindMapInBag()
    if not slot then return Stop(emptyCode) end
    KL3DUI.SetAutoTrain(false)

    if not st.target then
        st.desc = ItemDesc(act, slot)
        -- Ưu tiên đọc qua Core KL3D_BagItemRaw(ô): log hex 1 lần để đối chiếu tooltip và chốt offset.
        if type(KL3D_BagItemRaw) == "function" then
            local okRaw, raw = pcall(KL3D_BagItemRaw, tostring(slot))
            if okRaw and type(raw) == "string" and string.sub(raw, 1, 3) == "OK|" then
                if not st.btdRawLogged then
                    st.btdRawLogged = true
                    Log("BTD-3 BagItemRaw slot=" .. tostring(slot) .. ": ", raw .. " | desc=" .. tostring(st.desc or ""))
                end
            end
        end
        -- Chưa chốt offset tham số trong hex => dùng ParseDesc như cũ.
        st.target = ParseDesc(st.desc) or { here = true }
        if st.target.here then
            Log("không đọc được toạ độ, dùng tại chỗ. Vật phẩm ", nm .. " | mô tả: " .. st.desc)
        else
            Log("tới " .. st.target.x .. "," .. st.target.y .. " scene " .. st.target.scene .. " để mở ", nm)
        end
    end
    local t = st.target
    if not t.here then
        local px, py = ui.GetPos()
        if ui.GetScene() ~= t.scene or ui.Dist(px, py, t.x, t.y) > 2 then
            local _, m = GAutoAdapter.MoveTo(t.x, t.y, t.scene, nowMs, 1)
            return "BTD_DI_" .. tostring(m)
        end
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
        end
    end
    st.countBefore = CountMaps()
    local ok = ui.ActivateBagItem(act, slot)
    Log("dùng ", nm .. (ok and "" or " (chưa dùng được)"))
    st.cx, st.cy = ui.GetPos()
    st.fightUntil = nowMs + 40000
    return "BTD_MO_BAN_DO"
end

-- ---------------------------------------------------------------------------
-- Phần 1: Q_NGO_GIOI (Q Trừng hung đả đồ 229020 tại Ngô Giới Tô Châu)
-- ---------------------------------------------------------------------------
function ModTangBaoDo._ClearQuestRun(st)
    st.cmdUsedAt = nil
    st.cmdLastUseAt = nil
    st.cmdUseCount = 0
    st.cmdMiss = 0
    st.mobsBefore = nil
    st.spawnedSid = nil
    st.everSawNewMob = nil
    st.targetAt = nil
    st.lootLeft = nil
    st.varsLoggedKey = nil
    st.lastDiagAt = nil
    st.patrolIdx = nil
    st.patrolAt = nil
    st.cmdCx = nil
    st.cmdCy = nil
end

function ModTangBaoDo._StepAbandon(st, ui, nowMs, why)
    if not st.abandonSince then
        st.abandonSince = nowMs
        st.abandonTryAt = nil
        st.abandonWhy = why or "Q lỗi"
    elseif nowMs < st.abandonSince then
        st.abandonSince = nowMs
        st.abandonTryAt = nil
    end
    KL3DUI.SetAutoTrain(false)
    if ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
    if (nowMs - st.abandonSince) >= 60000 then
        Log("huỷ Q 229020 quá 60 s vẫn còn trong sổ (" .. tostring(st.abandonWhy or "") .. ").")
        return Stop("KHONG_HUY_DUOC_Q")
    end
    if not st.abandonTryAt or nowMs < st.abandonTryAt or (nowMs - st.abandonTryAt) >= 5000 then
        st.abandonTryAt = nowMs
        local okAb, resAb = false, "NO_FN"
        if type(ui.MissionAbandon) == "function" then
            okAb, resAb = ui.MissionAbandon(ModTangBaoDo.SCRIPT_TRUNG_HUNG)
        end
        Log("huỷ Q 229020 (" .. tostring(st.abandonWhy or "") .. "), thử lại mỗi 5 s => " ..
            tostring(okAb) .. " " .. tostring(resAb))
    end
    return "BTD_HUY_Q"
end

function ModTangBaoDo._PatrolAround(st, ui, cx, cy, scene, nowMs)
    KL3DUI.SetAutoTrain(false)
    local pts = {
        { x = cx + 10, y = cy },
        { x = cx, y = cy + 10 },
        { x = math.max(1, cx - 10), y = cy },
        { x = cx, y = math.max(1, cy - 10) },
        { x = cx, y = cy },
    }
    if not st.patrolIdx or st.patrolIdx < 1 or st.patrolIdx > 5 then
        st.patrolIdx = 1
        st.patrolAt = nowMs
    end
    if not st.patrolAt or nowMs < st.patrolAt then
        st.patrolAt = nowMs
    end
    local p = pts[st.patrolIdx]
    local px, py = ui.GetPos()
    if ui.Dist(px, py, p.x, p.y) <= 2 or (nowMs - st.patrolAt) >= 15000 then
        st.patrolIdx = st.patrolIdx + 1
        if st.patrolIdx > 5 then st.patrolIdx = 1 end
        st.patrolAt = nowMs
        p = pts[st.patrolIdx]
    end
    local _, mv = GAutoAdapter.MoveTo(p.x, p.y, scene, nowMs, 2)
    if mv == "ARRIVED" or mv == "KET_CUNG" then
        st.patrolIdx = st.patrolIdx + 1
        if st.patrolIdx > 5 then st.patrolIdx = 1 end
        st.patrolAt = nowMs
    end
    return "BTD_TIM_QUAI"
end

function ModTangBaoDo._LogSearchDiag(st, ui, mobs, cx, cy, elapsed, nowMs)
    if not st.lastDiagAt then st.lastDiagAt = st.cmdUsedAt or nowMs end
    if nowMs < st.lastDiagAt then st.lastDiagAt = nowMs end
    if (nowMs - st.lastDiagAt) < 30000 then return end
    st.lastDiagAt = nowMs
    local px, py = ui.GetPos()
    local sc = ui.GetScene()
    local cnt40 = 0
    local parts = {}
    local tagNew = (ui and ui.ToGame) and ui.ToGame("mới") or "mới"
    local tagOld = (ui and ui.ToGame) and ui.ToGame("cũ") or "cũ"
    for _, m in ipairs(mobs or {}) do
        if ui.Dist(cx, cy, m.x, m.y) <= 40 then
            cnt40 = cnt40 + 1
            if table.getn(parts) < 8 then
                local tag = (st.mobsBefore and st.mobsBefore[m.sid]) and tagOld or tagNew
                table.insert(parts,
                    tostring(m.name or "") .. "(" .. tostring(m.sid) .. "," ..
                    tostring(math.floor((m.x or 0) + 0.5)) .. "," ..
                    tostring(math.floor((m.y or 0) + 0.5)) .. "," ..
                    tostring(m.hp) .. "," .. tag .. ")")
            end
        end
    end
    local sec = math.floor((elapsed or 0) / 1000)
    local hdr = "tìm quái " .. tostring(sec) .. "s tại map " .. tostring(sc) ..
        " (" .. tostring(math.floor((px or 0) + 0.5)) .. "," .. tostring(math.floor((py or 0) + 0.5)) .. "), " ..
        "40 ô quanh (" .. tostring(math.floor((cx or 0) + 0.5)) .. "," .. tostring(math.floor((cy or 0) + 0.5)) .. ") có " ..
        tostring(cnt40) .. " quái" .. (table.getn(parts) > 0 and ": " or "")
    Log(hdr, table.concat(parts, ", "))
end

function ModTangBaoDo._NearNgoGioiStable(st, ui, nowMs)
    if not Q.InScene(1) or not st.sceneSince or nowMs < st.sceneSince then return false end
    if (nowMs - st.sceneSince) < 3000 then return false end
    local pos = FindNgoGioiPos(ui)
    if not pos then return false end
    local px, py = ui.GetPos()
    return ui.Dist(px, py, pos.x, pos.y) <= 6
end

function ModTangBaoDo._MoveWaitNgoGioi(st, ui, nowMs, huyRemSec)
    local pos = FindNgoGioiPos(ui)
    if not pos then
        if not Q.InScene(1) then
            local _, mv = GAutoAdapter.MoveTo(180, 180, 1, nowMs, 5)
            return "BTD_NHAN_DI_" .. tostring(mv)
        end
        return Stop("KHONG_THAY_NGO_GIOI")
    end
    local px, py = ui.GetPos()
    if not Q.InScene(1) or ui.Dist(px, py, pos.x, pos.y) > 4 then
        local npcG = ui.ToGame(ModTangBaoDo.NPC_NGO_GIOI.name)
        local _, mv = GAutoAdapter.MoveTo(pos.x, pos.y, 1, nowMs, 3, npcG)
        if mv ~= "ARRIVED" then
            return "BTD_NHAN_DI_" .. tostring(mv)
        end
    end
    local shouldTry = (not st.huyLastTryAt) or (nowMs < st.huyLastTryAt) or ((nowMs - st.huyLastTryAt) >= 60000)
    if not shouldTry then
        if ui.NpcDialogOpen() then ui.NpcClose() end
        st.huyTalkSince = nil
        return "BTD_CHO_NHAN_LAI_" .. tostring(huyRemSec) .. "s"
    end
    return nil
end

local function StepQNgoGioi(nowMs)
    local st = ModTangBaoDo.State
    local ui = U()
    local soVong = tonumber(C.SoVong) or 10
    if soVong < 1 then soVong = 1 end
    if soVong > 50 then soVong = 50 end

    -- Đã đủ vòng và đang mở số BTĐ nhặt được
    if st.openingMaps then
        return StepMoBanDo(nowMs, "DU_VONG")
    end

    -- Theo dõi thời gian ổn định map (chống đọc tiền 0 khi vừa chuyển map)
    local curScene = ui.GetScene()
    if st.lastScene ~= curScene or not st.sceneSince or nowMs < st.sceneSince then
        st.lastScene = curScene
        st.sceneSince = nowMs
    end

    -- Hàng đợi thao tác hội thoại đang chạy
    if Q.RunQueue(st, nowMs, "Tàng Bảo Đồ") then
        return "BTD_" .. tostring(st.qTag or "THAO_TAC")
    end

    -- 1. Kiểm sổ Q
    local missions = Q.ReadMissions()
    local m = FindTrungHungMission(missions)

    -- Đang chờ xác nhận nhận Q (tối đa 5 s)
    if st.pendingAccept then
        if m then
            if ui.NpcDialogOpen() then ui.NpcClose() end
            st.pendingAccept = nil
            st.acceptMiss = 0
            st.wrongNpc = 0
            st.huyAt = nil
            st.huyLastTryAt = nil
            st.huyTalkSince = nil
            ModTangBaoDo._ClearQuestRun(st)
            Log("đã nhận Q Trừng hung đả đồ (vòng " .. tostring((st.rounds or 0) + 1) .. "/" .. tostring(soVong) .. ").")
            return "BTD_DA_NHAN"
        end
        if nowMs >= st.pendingAccept.at and (nowMs - st.pendingAccept.at) < 5000 then
            return "BTD_CHO_NHAN"
        end
        local afterOpts = ui.NpcDialogOpen() and FormatOptionsDetail() or ""
        ui.NpcClose()
        st.pendingAccept = nil
        if st.huyAt and nowMs >= st.huyAt and (nowMs - st.huyAt) < 960000 then
            local huyRemSec = math.floor((960000 - (nowMs - st.huyAt) + 999) / 1000)
            st.huyLastTryAt = nowMs
            Log("chờ nhận lại sau huỷ Q: quá 5 s chưa thấy Q 229020 (còn " .. tostring(huyRemSec) .. " s), thử lại sau 60 s.")
            return "BTD_CHO_NHAN_LAI_" .. tostring(huyRemSec) .. "s"
        end
        st.huyAt = nil
        st.huyLastTryAt = nil
        st.acceptMiss = (st.acceptMiss or 0) + 1
        Log("chờ nhận Q 229020 quá 5 s (lần " .. tostring(st.acceptMiss) .. "/3). Dòng: ",
            tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || hiện tại: " .. afterOpts) or ""))
        if st.acceptMiss >= 3 then
            return Stop("KHONG_NHAN_DUOC")
        end
        st.retryAt = nowMs + 1500
        return "BTD_THU_LAI_NHAN"
    end

    -- Đang chờ xác nhận trả Q (tối đa 5 s)
    if st.pendingReturn then
        if not m then
            st.rounds = (st.rounds or 0) + 1
            st.pendingReturn = nil
            st.returnRetry = 0
            st.wrongNpc = 0
            ModTangBaoDo._ClearQuestRun(st)
            Log("đã trả Q Trừng hung đả đồ (xong vòng " .. tostring(st.rounds) .. "/" .. tostring(soVong) .. ").")
            return "BTD_DA_TRA"
        end
        if nowMs >= st.pendingReturn.at and (nowMs - st.pendingReturn.at) < 5000 then
            return "BTD_CHO_TRA"
        end
        local afterOpts = ui.NpcDialogOpen() and FormatOptionsDetail() or ""
        ui.NpcClose()
        st.pendingReturn = nil
        st.returnRetry = (st.returnRetry or 0) + 1
        Log("chờ trả Q 229020 quá 5 s (lần " .. tostring(st.returnRetry) .. "/3). Dòng: ",
            tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || hiện tại: " .. afterOpts) or ""))
        if st.returnRetry >= 3 then
            return Stop("KHONG_TRA_DUOC")
        end
        st.retryAt = nowMs + 1500
        return "BTD_THU_LAI_TRA"
    end

    if st.retryAt and nowMs < st.retryAt and (st.retryAt - nowMs) <= 10000 then
        return "BTD_CHO_THU_LAI"
    end
    st.retryAt = nil

    -- 2. Không có Q => Nhận Q
    if not m then
        KL3DUI.SetAutoTrain(false)
        if st.abandonSince then
            st.abandonSince = nil
            st.abandonTryAt = nil
            st.abandonWhy = nil
            ModTangBaoDo._ClearQuestRun(st)
            st.huyAt = nowMs
            st.huyLastTryAt = nil
            st.huyTalkSince = nil
            Log("Q 229020 đã rời sổ sau khi huỷ, về Ngô Giới chờ nhận lại (tối đa 960 s).")
        end
        if (st.rounds or 0) >= soVong then
            if C.MoBanDo ~= false and FindMapInBag() ~= nil then
                st.openingMaps = true
                Log("đủ " .. tostring(st.rounds) .. "/" .. tostring(soVong) .. " vòng Q, chuyển sang mở Bảo tàng đồ nhặt được.")
                return StepMoBanDo(nowMs, "DU_VONG")
            end
            return Stop("DU_VONG")
        end

        local inHuyWait, huyRemSec = false, 0
        if st.huyAt then
            if nowMs < st.huyAt then
                st.huyAt = nowMs
                st.huyLastTryAt = nil
            end
            local huyEl = nowMs - st.huyAt
            if huyEl < 960000 then
                inHuyWait = true
                huyRemSec = math.floor((960000 - huyEl + 999) / 1000)
            else
                st.huyAt = nil
                st.huyLastTryAt = nil
                st.huyTalkSince = nil
                Log("hết 960 s chờ sau khi huỷ Q, thử nhận lại theo luật bình thường.")
            end
        end

        if ModTangBaoDo._NearNgoGioiStable(st, ui, nowMs) then
            local money, mMoney, mJz = ReadPlayerMoney()
            if money ~= nil and money < 1000 then
                if not st.poorSince or nowMs < st.poorSince then
                    st.poorSince = nowMs
                    Log("tiền đọc được < 1000 (hiện có " .. tostring(money) ..
                        ", MONEY=" .. tostring(mMoney) .. ", MONEY_JZ=" .. tostring(mJz) .. "), chờ 10 s.")
                end
                if (nowMs - st.poorSince) >= 10000 then
                    Log("không đủ 1000 tiền sau 10 s (MONEY=" .. tostring(mMoney) ..
                        ", MONEY_JZ=" .. tostring(mJz) .. ", tổng=" .. tostring(money) .. ").")
                    return Stop("HET_TIEN")
                end
                return "BTD_KIEM_TIEN"
            end
            st.poorSince = nil
            if IsBagFull(ui) then
                return Stop("DAY_TUI")
            end
        else
            st.poorSince = nil
            if Q.InScene(1) then
                local pos = FindNgoGioiPos(ui)
                if pos then
                    local px, py = ui.GetPos()
                    if ui.Dist(px, py, pos.x, pos.y) <= 6 then
                        if ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
                        return "BTD_CHO_ON_DINH"
                    end
                end
            end
        end

        if inHuyWait then
            local waitRet = ModTangBaoDo._MoveWaitNgoGioi(st, ui, nowMs, huyRemSec)
            if waitRet then return waitRet end
            if not st.huyTalkSince or nowMs < st.huyTalkSince then st.huyTalkSince = nowMs end
        end

        local r = TalkToNgoGioi(nowMs, "btd_nhan")
        if r == "KHONG_THAY_NGO_GIOI" then
            return Stop("KHONG_THAY_NGO_GIOI")
        end
        if r ~= "OPEN" then
            if inHuyWait and st.huyTalkSince and (nowMs - st.huyTalkSince) >= 10000 then
                st.huyLastTryAt = nowMs
                st.huyTalkSince = nil
                return "BTD_CHO_NHAN_LAI_" .. tostring(huyRemSec) .. "s"
            end
            return "BTD_NHAN_" .. tostring(r)
        end
        st.huyTalkSince = nil
        st.lastOpts = FormatOptionsDetail()
        if IsNgoGioiDialog(ui) then
            st.wrongNpc = 0
        elseif (st.wrongNpc or 0) < 5 then
            st.wrongNpc = (st.wrongNpc or 0) + 1
            ui.NpcClose()
            Log("nhận Q: khung hội thoại không phải Ngô Giới (lần " .. tostring(st.wrongNpc) .. "/5), đóng và nói lại. Các dòng: ", st.lastOpts)
            st.retryAt = nowMs + 1500
            return "BTD_SAI_NPC"
        end
        local clicked = ClickTrungHungOption(3)
        if not clicked then
            ui.NpcClose()
            if inHuyWait then
                st.huyLastTryAt = nowMs
                Log("chờ nhận lại sau huỷ Q: Ngô Giới chưa có dòng 229020 (còn " .. tostring(huyRemSec) .. " s), thử lại sau 60 s.")
                return "BTD_CHO_NHAN_LAI_" .. tostring(huyRemSec) .. "s"
            end
            st.acceptMiss = (st.acceptMiss or 0) + 1
            Log("Ngô Giới không có dòng 229020 (lần " .. tostring(st.acceptMiss) .. "/3). Các dòng: ", st.lastOpts)
            if st.acceptMiss >= 3 then
                return Stop("KHONG_NHAN_DUOC")
            end
            st.retryAt = nowMs + 1500
            return "BTD_THU_LAI_NHAN"
        end
        -- Bấm dòng 229020 => server tự nhận luôn (không có khung Accept), chờ <= 5 s thấy Q trong sổ.
        st.pendingAccept = { at = nowMs }
        return "BTD_CHO_NHAN"
    end

    if m.fail or st.abandonSince then
        return ModTangBaoDo._StepAbandon(st, ui, nowMs, m.fail and "Q thất bại" or st.abandonWhy)
    end

    -- 6. Q xong (k0 = 1) => nhặt bọc 3 lần cách 1.5 s (nếu vừa giết quái) => về Ngô Giới trả Q
    if m.done then
        KL3DUI.SetAutoTrain(false)
        if st.cmdUsedAt then
            ModTangBaoDo._ClearQuestRun(st)
            st.lootLeft = 3
            st.lootAt = 0
        end
        if st.lootLeft and st.lootLeft > 0 then
            if nowMs >= (st.lootAt or 0) then
                if ui.LootBoxStep then pcall(ui.LootBoxStep, 15, nowMs) end
                if ui.PickAll then pcall(ui.PickAll) end
                st.lootLeft = st.lootLeft - 1
                st.lootAt = nowMs + 1500
            end
            return "BTD_NHAT_BOC"
        end
        st.lootLeft = nil

        local r = TalkToNgoGioi(nowMs, "btd_tra")
        if r == "KHONG_THAY_NGO_GIOI" then
            return Stop("KHONG_THAY_NGO_GIOI")
        end
        if r ~= "OPEN" then
            return "BTD_TRA_" .. tostring(r)
        end
        st.lastOpts = FormatOptionsDetail()
        if IsNgoGioiDialog(ui) then
            st.wrongNpc = 0
        elseif (st.wrongNpc or 0) < 5 then
            st.wrongNpc = (st.wrongNpc or 0) + 1
            ui.NpcClose()
            Log("trả Q: khung hội thoại không phải Ngô Giới (lần " .. tostring(st.wrongNpc) .. "/5), đóng và nói lại. Các dòng: ", st.lastOpts)
            st.retryAt = nowMs + 1500
            return "BTD_SAI_NPC"
        end
        local clicked = ClickTrungHungOption(4)
        if not clicked then
            ui.NpcClose()
            st.returnRetry = (st.returnRetry or 0) + 1
            Log("trả Q: không thấy dòng 229020 (lần " .. tostring(st.returnRetry) .. "/3). Các dòng: ", st.lastOpts)
            if st.returnRetry >= 3 then
                return Stop("KHONG_TRA_DUOC")
            end
            st.retryAt = nowMs + 1500
            return "BTD_THU_LAI_TRA"
        end
        Q.Queue(st, {
            function() Q.Call("QuestFrameMissionContinue", 1) end,
            function() Q.Call("QuestFrameMissionComplete", 0) end,
            function(tm)
                U().NpcClose()
                st.pendingReturn = { at = tm }
            end,
        }, nowMs, "TRA_Q")
        return "BTD_TRA_Q"
    end

    -- 3. Đọc điểm từ Variable(i, 2/3/4/5), dự phòng _INFOAIM
    local vars = ReadMissionVars(m.idx)
    local varsKey = tostring(m.idx) .. ":" .. tostring(vars[2]) .. "," .. tostring(vars[3]) .. "," .. tostring(vars[4]) .. "," .. tostring(vars[5])
    if st.varsLoggedKey ~= varsKey then
        st.varsLoggedKey = varsKey
        Log("biến Q 229020: v0=" .. tostring(vars[0]) .. " v1=" .. tostring(vars[1]) ..
            " v2(scene)=" .. tostring(vars[2]) .. " v3(x)=" .. tostring(vars[3]) ..
            " v4(z)=" .. tostring(vars[4]) .. " v5(r)=" .. tostring(vars[5]))
    end
    local pt = ParsePoint(m, vars)
    if not pt then
        Log("không đọc được điểm Q. 6 biến: v0=" .. tostring(vars[0]) .. ",v1=" .. tostring(vars[1]) ..
            ",v2=" .. tostring(vars[2]) .. ",v3=" .. tostring(vars[3]) ..
            ",v4=" .. tostring(vars[4]) .. ",v5=" .. tostring(vars[5]) .. " | memo: ", tostring(m.memo or ""))
        return Stop("KHONG_DOC_DUOC_DIEM")
    end

    local arriveR = math.min(tonumber(pt.r) or 3, 3)
    if arriveR < 1 then arriveR = 1 end

    -- 5 (đang tìm/đánh sau khi dùng Trừng ác lệnh, tối đa 20 phút = TIM_QUAI_MS)
    if st.cmdUsedAt then
        if nowMs < st.cmdUsedAt then
            st.cmdUsedAt = nowMs
            if st.cmdLastUseAt then st.cmdLastUseAt = nowMs end
            st.lastDiagAt = nowMs
        end
        if st.cmdLastUseAt and nowMs < st.cmdLastUseAt then
            st.cmdLastUseAt = nowMs
        end
        local elapsed = nowMs - st.cmdUsedAt
        if elapsed >= ModTangBaoDo.TIM_QUAI_MS then
            return ModTangBaoDo._StepAbandon(st, ui, nowMs, "quá 20 phút chưa xong Q")
        end
        local lastUse = st.cmdLastUseAt or st.cmdUsedAt
        local useElapsed = nowMs - lastUse
        if useElapsed < 0 then useElapsed = 0 end
        -- Đang ở map khác (chết rồi hồi sinh): đi lại điểm Q, không tính là lỗi
        if ui.GetScene() ~= pt.scene then
            KL3DUI.SetAutoTrain(false)
            st.patrolIdx = nil
            st.patrolAt = nil
            local _, mv = GAutoAdapter.MoveTo(pt.x, pt.z, pt.scene, nowMs, arriveR)
            return "BTD_DI_" .. tostring(mv)
        end
        if useElapsed < 2000 then
            return "BTD_CHO_QUAI"
        end
        if ui.NpcDialogOpen() then ui.NpcClose() end
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
            KL3DUI.SetAutoTrain(false)
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
        end
        local bk = tonumber(C.BanKinh) or 15
        local cx = st.cmdCx or pt.x
        local cy = st.cmdCy or pt.z
        local mobs = ListMobsCore()
        ModTangBaoDo._LogSearchDiag(st, ui, mobs, cx, cy, elapsed, nowMs)
        if mobs then
            local skip = (type(ui.MyPetNames) == "function") and ui.MyPetNames() or {}
            local targetMob = nil
            if st.spawnedSid then
                targetMob = FindNewMob(mobs, st.mobsBefore, cx, cy, 40, skip, st.spawnedSid)
                if not targetMob or targetMob.sid ~= st.spawnedSid then
                    st.spawnedSid = nil
                    targetMob = nil
                end
            end
            if not targetMob then
                if useElapsed >= 30000 and st.mobsBefore ~= nil then
                    st.mobsBefore = nil
                    Log("tìm quái quá 30 s chưa thấy quái mới, bỏ lọc quái cũ để đánh quanh điểm.")
                end
                targetMob = FindNewMob(mobs, st.mobsBefore, cx, cy, 40, skip, nil)
            end
            if targetMob then
                st.spawnedSid = targetMob.sid
                st.everSawNewMob = true
                st.patrolIdx = nil
                st.patrolAt = nil
                if Player and Player.TalkToNpc and (not st.targetAt or nowMs < st.targetAt or (nowMs - st.targetAt) >= 1500) then
                    st.targetAt = nowMs
                    pcall(function() Player:TalkToNpc(targetMob.sid) end)
                end
                local fx, fy = cx, cy
                if ui.Dist(cx, cy, targetMob.x, targetMob.y) > bk then
                    fx, fy = targetMob.x, targetMob.y
                end
                __KL3D_OUT = nil
                pcall(ui.FightStep, true, bk, pt.scene, fx, fy, nowMs)
                return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
            end
            if not st.everSawNewMob and st.cmdLastUseAt and (nowMs - st.cmdLastUseAt) >= 5000 then
                local slot, act = FindBagItemByDefId(ModTangBaoDo.ITEM_TRUNG_AC_LENH)
                if slot then
                    KL3DUI.SetAutoTrain(false)
                    st.patrolIdx = nil
                    st.patrolAt = nil
                    local px, py = ui.GetPos()
                    if ui.Dist(px, py, pt.x, pt.z) > arriveR then
                        local _, mv = GAutoAdapter.MoveTo(pt.x, pt.z, pt.scene, nowMs, arriveR)
                        return "BTD_DI_" .. tostring(mv)
                    end
                    local mobsBefore = ListMobsCore()
                    st.mobsBefore = mobsBefore and SnapshotMobSids(mobsBefore) or nil
                    st.spawnedSid = nil
                    st.targetAt = nil
                    local okUse = ui.ActivateBagItem(act, slot)
                    st.cmdLastUseAt = nowMs
                    st.cmdUseCount = (st.cmdUseCount or 0) + 1
                    st.cmdCx, st.cmdCy = ui.GetPos()
                    Log("Trừng ác lệnh vẫn còn trong túi sau 5 s và chưa thấy quái mới, đi lại điểm và dùng lại (lần " ..
                        tostring(st.cmdUseCount) .. ")" .. (okUse and "" or " (chưa dùng được)"))
                    return "BTD_XAI_LENH"
                end
            end
            return ModTangBaoDo._PatrolAround(st, ui, cx, cy, pt.scene, nowMs)
        end
        -- Dự phòng khi Core cũ chưa có KL3D_ListMobs
        __KL3D_OUT = nil
        pcall(ui.FightStep, true, bk, pt.scene, cx, cy, nowMs)
        return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
    end

    -- 4. Đi tới (scene, x, z) tới khi cách <= min(r, 3) ô; xuống ngựa
    local px, py = ui.GetPos()
    if ui.GetScene() ~= pt.scene or ui.Dist(px, py, pt.x, pt.z) > arriveR then
        KL3DUI.SetAutoTrain(false)
        local _, mv = GAutoAdapter.MoveTo(pt.x, pt.z, pt.scene, nowMs, arriveR)
        return "BTD_DI_" .. tostring(mv)
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        KL3DUI.SetAutoTrain(false)
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
    end

    -- 5. Dùng Trừng ác lệnh (40004000)
    local slot, act, nm = FindBagItemByDefId(ModTangBaoDo.ITEM_TRUNG_AC_LENH)
    if not slot then
        st.cmdMiss = (st.cmdMiss or 0) + 1
        if st.cmdMiss <= 3 then
            Log("chưa thấy Trừng ác lệnh (40004000) trong túi, thử lại (" .. tostring(st.cmdMiss) .. "/3).")
            st.retryAt = nowMs + 1500
            return "BTD_CHO_LENH"
        end
        st.cmdMiss = 0
        st.cmdUsedAt = nowMs
        st.cmdLastUseAt = nil
        st.mobsBefore = nil
        st.spawnedSid = nil
        st.everSawNewMob = nil
        st.targetAt = nil
        st.patrolIdx = nil
        st.patrolAt = nil
        st.lastDiagAt = nowMs
        st.cmdCx, st.cmdCy = pt.x, pt.z
        Log("không thấy Trừng ác lệnh (40004000) trong túi sau 3 lần thử mà Q vẫn dở, coi như đã dùng -> vào chế độ tìm quái.")
        return "BTD_TIM_QUAI"
    end
    st.cmdMiss = 0
    local mobsBefore = ListMobsCore()
    st.mobsBefore = mobsBefore and SnapshotMobSids(mobsBefore) or nil
    st.spawnedSid = nil
    st.everSawNewMob = nil
    st.targetAt = nil
    st.patrolIdx = nil
    st.patrolAt = nil
    local okUse = ui.ActivateBagItem(act, slot)
    st.cmdUsedAt = nowMs
    st.cmdLastUseAt = nowMs
    st.cmdUseCount = (st.cmdUseCount or 0) + 1
    st.cmdCx, st.cmdCy = ui.GetPos()
    st.lastDiagAt = nowMs
    Log("dùng Trừng ác lệnh (lần " .. tostring(st.cmdUseCount) .. ") tại (" ..
        tostring(math.floor((st.cmdCx or 0) + 0.5)) .. "," .. tostring(math.floor((st.cmdCy or 0) + 0.5)) .. ")" ..
        (okUse and "" or " (chưa dùng được)"))
    return "BTD_XAI_LENH"
end

function ModTangBaoDo.Step(nowMs)
    if not C.Enabled then return "BTD_OFF" end
    nowMs = tonumber(nowMs) or 0
    local ui = U()
    if HasGuajiQuestion(ui) then
        Log("phát hiện câu hỏi chống treo máy, dừng để người chơi tự trả lời.")
        return Stop("CAU_HOI_TREO_MAY")
    end
    if C.CheDo == "MO_BAN_DO" then
        return StepMoBanDo(nowMs, "HET_BAN_DO")
    end
    return StepQNgoGioi(nowMs)
end

-- Xuất hàm nội bộ cho mock test (Check test mục 4 spec BTD-3)
ModTangBaoDo._T = {
    IsMapItem = IsMapItem,
    FindBagItemByDefId = FindBagItemByDefId,
    ReadMissionVars = ReadMissionVars,
    ParsePoint = ParsePoint,
    ParseMobList = ParseMobList,
    FindNewMob = FindNewMob,
    FindTrungHungMission = FindTrungHungMission,
    FindNgoGioiByAutoSearch = FindNgoGioiByAutoSearch,
    TalkToNgoGioi = TalkToNgoGioi,
    IsNgoGioiDialog = IsNgoGioiDialog,
}
