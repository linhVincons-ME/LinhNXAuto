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

ModTangBaoDo.VER = "BTD-6 Sap xep BTD theo cum 3 thanh + mo trai->phai tren->duoi (26/12)"
ModTangBaoDo.ITEM_KEYS = { "tàng bảo đồ", "bảo tàng đồ", "bảo đồ" }
-- Dữ liệu chuẩn trích từ server gốc (osuzhou_wujie.lua / event_chengxiongdatu.lua / cangbaotu.lua)
ModTangBaoDo.SCRIPT_TRUNG_HUNG = 229020
ModTangBaoDo.SCRIPT_KHO_BAU = 229021
ModTangBaoDo.NPC_NGO_GIOI = { scene = 1, name = "Ngô Giới", script = 1058, introOpt = 10 }
ModTangBaoDo.ITEM_TRUNG_AC_LENH = 40004000
ModTangBaoDo.MAP_ITEM_IDS = { [30000000] = true }
-- FIX-22.5: giới hạn 6 phút không tiến triển (TIM_QUAI_MS) và trần cứng 20 phút từ lúc dùng lệnh (TIM_QUAI_MAX_MS)
ModTangBaoDo.TIM_QUAI_MS = 360000
ModTangBaoDo.TIM_QUAI_MAX_MS = 1200000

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

-- FIX-27 F5: Chỉ ghi log chẩn đoán mỗi lần dùng Trừng ác lệnh + câu game báo trong 2s sau đó (không chạm State).
local function LogCmdUseDiag(ui, pt, vars, lan, cx, cy, okUse, nowMs)
    local curScene = (ui and type(ui.GetScene) == "function") and ui.GetScene() or -1
    local qx, qz = tonumber(pt and pt.x) or 0, tonumber(pt and pt.z) or 0
    local rx, ry = tonumber(cx) or 0, tonumber(cy) or 0
    local dist = (ui and type(ui.Dist) == "function") and (tonumber(ui.Dist(rx, ry, qx, qz)) or 0) or 0
    Log(string.format("Trừng ác lệnh [DIAG] lần=%d map=%s/%s Q=(%s,%s) thật=(%.1f,%.1f) cách=%.1f v5=%s okUse=%s",
        tonumber(lan) or 0, tostring(curScene), tostring(pt and pt.scene),
        tostring(pt and pt.x), tostring(pt and pt.z),
        rx, ry, dist, tostring(vars and vars[5]), tostring(okUse == true)))
    local tSec = 0
    if os and type(os.time) == "function" then pcall(function() tSec = tonumber(os.time()) or 0 end) end
    ModTangBaoDo._cmdSysWatch = {
        lan = tonumber(lan) or 0,
        atMs = tonumber(nowMs) or 0,
        atSec = tSec,
        logged = false,
    }
end

local function FlushCmdSysMsgDiag(nowMs)
    local w = ModTangBaoDo._cmdSysWatch
    if not w or w.logged then return end
    local m = KL3DUI and KL3DUI._lastSysMsg
    if type(m) == "table" and type(m.text) == "string" and m.text ~= "" then
        local mAt = tonumber(m.at) or 0
        if mAt >= (w.atSec or 0) and ((w.atSec or 0) == 0 or (mAt - w.atSec) <= 5) then
            Log("Trừng ác lệnh [DIAG] lần=" .. tostring(w.lan) .. " câu game báo: ", m.text)
            w.logged = true
            return
        end
    end
    local tMs = tonumber(nowMs) or 0
    if tMs < (w.atMs or 0) or (tMs - (w.atMs or 0)) >= 2000 then
        Log("Trừng ác lệnh [DIAG] lần=" .. tostring(w.lan) .. " câu game báo: không có")
        w.logged = true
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

-- PB-01d: Bù giờ khi bị phó bản chen lượt.
-- KHÔNG bù: huyAt, huyLastTryAt (chờ 960 s sau khi huỷ Q là hạn thật của server).
-- Lưu ý: quái do Trừng ác lệnh / đào bản đồ gọi ra có thể bị server tự xoá khi hết giờ;
-- Auto chỉ bù giới hạn của chính mình, không biết quái còn hay không.
function ModTangBaoDo.BuGio(dt, nowMs)
    local st = ModTangBaoDo.State
    if not st or not Q or not Q.ShiftTimers then return end
    Q.ShiftTimers(st, {
        "cmdUsedAt", "cmdLastUseAt", "summonedAt", "doatBaoHpAt",
        "lastDoatBaoAt", "abandonSince", "poorSince", "huyTalkSince",
    }, dt, nowMs)
    if type(st.pendingAccept) == "table" then
        Q.ShiftTimers(st.pendingAccept, { "at" }, dt, nowMs)
    end
    if type(st.pendingReturn) == "table" then
        Q.ShiftTimers(st.pendingReturn, { "at" }, dt, nowMs)
    end
    if type(st.dig) == "table" then
        Q.ShiftTimers(st.dig, { "usedAt", "noMobSince" }, dt, nowMs)
    end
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
--- Tìm toạ độ trong mô tả: "#{_INFOAIMx,y,scene}" hoặc "<tên bản đồ> ... x,y" / "[x,y]"
local function ParseDesc(desc)
    local aim = Q.ParseAim(desc)
    if aim and aim.scene >= 0 then return aim end
    local _, _, x, y = string.find(desc or "", "(%d+)%s*[,/]%s*(%d+)")
    if not x then return nil end
    local ui = U()
    local descLow = (ui and ui.GL) and ui.GL(desc or "") or string.lower(desc or "")
    if KLMapGraph and KLMapGraph.Known then
        for sc, _ in pairs(KLMapGraph.Known) do
            local nm = Q.SceneName(sc)
            if nm ~= "" then
                local nmG = (ui and ui.ToGame) and ui.ToGame(nm) or nm
                local nmLow = (ui and ui.GL) and ui.GL(nmG) or string.lower(nmG)
                if string.find(desc or "", nm, 1, true)
                    or (nmLow ~= "" and string.find(descLow, nmLow, 1, true)) then
                    return { x = tonumber(x), y = tonumber(y), scene = sc }
                end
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
-- Phần 2: MO_BAN_DO (BTD-5: đọc toạ độ 2 tầng RAM + hội thoại _INFOAIM,
-- gom theo map + khoảng cách, tự xử lý sau đào, bỏ qua cổng kho báu 229021)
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

local function ReadDialogAim(ui)
    if not ui or not ui.NpcDialogOpen() or type(ui.NpcOptions) ~= "function" then return nil, "" end
    local opts = ui.NpcOptions()
    local allParts = {}
    for _, o in ipairs(opts) do
        local txt = tostring(o.text or "")
        if txt ~= "" then
            table.insert(allParts, txt)
            local aim = ParseDesc(txt)
            if aim and aim.scene ~= nil and aim.scene >= 0 and aim.x and aim.y and (aim.x > 0 or aim.y > 0) then
                return aim, txt
            end
        end
    end
    local joined = table.concat(allParts, " | ")
    if joined ~= "" then
        local aim = ParseDesc(joined)
        if aim and aim.scene ~= nil and aim.scene >= 0 and aim.x and aim.y and (aim.x > 0 or aim.y > 0) then
            return aim, joined
        end
    end
    return nil, joined
end

local function HexByte(hex, byteIdx)
    local pos = byteIdx * 2 + 1
    if pos + 1 > string.len(hex) then return nil end
    return tonumber(string.sub(hex, pos, pos + 1), 16)
end

local function HexU16LE(hex, byteIdx)
    local lo = HexByte(hex, byteIdx)
    local hi = HexByte(hex, byteIdx + 1)
    if not lo or not hi then return nil end
    return lo + hi * 256
end

local function ParseBagItemRaw(raw)
    if type(raw) ~= "string" or string.sub(raw, 1, 3) ~= "OK|" then return nil end
    -- Định dạng thật Kiếm Long 3D (đã xác nhận qua log 21/12):
    -- hex chứa 64 byte extra+0x30..0x6F:
    --   byte 28 (0x4C) = cờ đã kích hoạt (1), byte 29-30 (0x4D) = scene (u16 LE),
    --   byte 31-32 (0x4F) = x (u16 LE), byte 33-34 (0x51) = y (u16 LE).
    local _, _, hex = string.find(raw, "|hex=([0-9A-Fa-f]+)")
    if hex and string.len(hex) >= 70 then
        local flag = HexByte(hex, 28)
        local sc = HexU16LE(hex, 29)
        local x = HexU16LE(hex, 31)
        local y = HexU16LE(hex, 33)
        if flag == 1 and sc and x and y and sc >= 0 and sc <= 600 and x >= 1 and x <= 512 and y >= 1 and y <= 512 then
            if not (Q and Q.SceneName) or Q.SceneName(sc) ~= "" then
                return { scene = sc, x = x, y = y, src = "raw" }
            end
        end
    end
    -- Dự phòng chuẩn TLBB (extra+0x50/0x52/0x54)
    local _, _, smap, sa, sb = string.find(raw, "map=(%d+)|a=(%d+)|b=(%d+)")
    if not smap then return nil end
    local sc = tonumber(smap)
    local x = tonumber(sa)
    local y = tonumber(sb)
    if not sc or not x or not y then return nil end
    if sc == 0 and x == 0 and y == 0 then return nil end
    if sc < 0 or sc > 600 or x < 1 or x > 512 or y < 1 or y > 512 then return nil end
    if Q and Q.SceneName and Q.SceneName(sc) == "" then return nil end
    return { scene = sc, x = x, y = y, src = "raw" }
end

local function InvalidateRawCache(st)
    if not st or not st.mapCache then return end
    local keep = {}
    for slot, info in pairs(st.mapCache) do
        if info and info.src ~= "raw" then
            keep[slot] = info
        end
    end
    st.mapCache = keep
end

local function ScanMapsInBag(ui, badSlots)
    local list = {}
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        if not (badSlots and badSlots[i]) then
            local act = ui.BagAction(i)
            if IsMapItem(ui, act, i) then
                table.insert(list, {
                    slot = i,
                    act = act,
                    actId = ui.ActionId(act),
                    name = ui.BagItemName(act, i),
                })
            end
        end
    end
    return list
end

-- Thứ tự ưu tiên sắp xếp BTĐ theo 3 cụm thành: Lạc Dương -> Tô Châu -> Đại Lý
ModTangBaoDo.MAP_SORT_ORDER = {
    -- Cụm 1: Lạc Dương & các map đi từ Lạc Dương
    [0] = 10, [3] = 11, [18] = 12, [19] = 13, [20] = 14, [21] = 15,
    [22] = 16, [23] = 17, [8] = 18, [5] = 19, [186] = 20, [179] = 21, [188] = 22,
    -- Cụm 2: Tô Châu & các map đi từ Tô Châu
    [1] = 100, [4] = 101, [30] = 102, [31] = 103, [32] = 104, [33] = 105, [34] = 106, [35] = 107,
    -- Cụm 3: Đại Lý & các map đi từ Đại Lý
    [2] = 200, [6] = 201, [7] = 202, [24] = 203, [25] = 204, [26] = 205, [27] = 206, [28] = 207, [29] = 208,
}

local function MapOrderRank(scene)
    local sc = tonumber(scene) or 999
    return ModTangBaoDo.MAP_SORT_ORDER[sc] or (1000 + sc)
end

-- Sắp xếp các tấm trong cùng 1 map theo chuỗi gần nhau nhất để đào 1 mạch gọn
local function OrderSameMapGroup(group)
    local n = table.getn(group)
    if n <= 1 then return group end
    table.sort(group, function(a, b)
        local sa = (a.x or 0) + (a.y or 0)
        local sb = (b.x or 0) + (b.y or 0)
        if sa ~= sb then return sa < sb end
        return (a.slot or 0) < (b.slot or 0)
    end)
    local out = { group[1] }
    local used = { [1] = true }
    for step = 2, n do
        local prev = out[table.getn(out)]
        local bestIdx, bestD = nil, 1e12
        for j = 1, n do
            if not used[j] then
                local dx = (group[j].x or 0) - (prev.x or 0)
                local dy = (group[j].y or 0) - (prev.y or 0)
                local d2 = dx * dx + dy * dy
                if d2 < bestD then
                    bestD = d2
                    bestIdx = j
                end
            end
        end
        if bestIdx then
            used[bestIdx] = true
            table.insert(out, group[bestIdx])
        end
    end
    return out
end

local function BuildDesiredBtdOrder(items)
    -- Gom theo scene rồi xếp theo thứ tự cụm Lạc Dương -> Tô Châu -> Đại Lý
    local byScene = {}
    local sceneList = {}
    for _, it in ipairs(items) do
        local sc = it.scene or 999
        if not byScene[sc] then
            byScene[sc] = {}
            table.insert(sceneList, sc)
        end
        table.insert(byScene[sc], it)
    end
    table.sort(sceneList, function(a, b)
        local ra, rb = MapOrderRank(a), MapOrderRank(b)
        if ra ~= rb then return ra < rb end
        return a < b
    end)
    local sorted = {}
    for _, sc in ipairs(sceneList) do
        local grp = OrderSameMapGroup(byScene[sc])
        for _, it in ipairs(grp) do
            table.insert(sorted, it)
        end
    end
    return sorted
end

-- ---------------------------------------------------------------------------
-- Sắp xếp BTĐ trong tay nải (Cách A: chỉ đổi chỗ giữa các ô đang chứa BTĐ)
-- ---------------------------------------------------------------------------
ModTangBaoDo._sort = ModTangBaoDo._sort or nil

function ModTangBaoDo.StartSort()
    ModTangBaoDo._sort = {
        phase = "SCAN",
        cache = {},
        bad = {},
        probe = nil,
        probeWaitUntil = nil,
        plan = nil,
        planIdx = 1,
        swapsDone = 0,
        lastSwapAt = 0,
        totalMaps = 0,
    }
    Log("bắt đầu sắp xếp BTĐ theo cụm Lạc Dương -> Tô Châu -> Đại Lý...")
    return "SORT_START"
end

function ModTangBaoDo.StepSort(nowMs)
    local S = ModTangBaoDo._sort
    if not S then return "SORT_IDLE" end
    local ui = U()
    nowMs = tonumber(nowMs) or 0

    if type(KL3D_SwapBagItem) ~= "function" then
        Log("Sắp xếp BTĐ: thiếu hàm KL3D_SwapBagItem trong Core DLL -> cần build & nạp lại game/auto.")
        ModTangBaoDo._sort = nil
        return "SORT_LOI"
    end

    -- Pha chờ đọc toạ độ cho tấm chưa kích hoạt (chuột phải -> _INFOAIM)
    if S.probe then
        local pr = S.probe
        if nowMs < pr.sentAt then pr.sentAt = nowMs end
        if ui.NpcDialogOpen() then
            local aim = ReadDialogAim(ui)
            ui.NpcClose()
            if aim then
                S.cache[pr.slot] = { scene = aim.scene, x = aim.x, y = aim.y, actId = pr.actId }
                S.probe = nil
                S.probeWaitUntil = nowMs + 250
                return "SORT_DOC_TOA_DO"
            end
        end
        if (nowMs - pr.sentAt) >= 1600 then
            if ui.NpcDialogOpen() then ui.NpcClose() end
            S.bad[pr.slot] = true
            S.probe = nil
            S.probeWaitUntil = nowMs + 250
            return "SORT_DOC_LOI"
        end
        return "SORT_CHO_TOA_DO"
    end

    if S.probeWaitUntil and nowMs < S.probeWaitUntil and (S.probeWaitUntil - nowMs) <= 2000 then
        return "SORT_DOC_TOA_DO"
    end
    S.probeWaitUntil = nil

    -- Pha 1: Quét & đọc toạ độ tất cả BTĐ trong tay nải
    if S.phase == "SCAN" then
        local maps = ScanMapsInBag(ui, S.bad)
        local n = table.getn(maps)
        if n <= 1 then
            Log("Sắp xếp BTĐ: có " .. tostring(n) .. " tấm trong tay nải, không cần xếp.")
            ModTangBaoDo._sort = nil
            return "SORT_XONG"
        end
        for _, item in ipairs(maps) do
            local c = S.cache[item.slot]
            if not c or c.actId ~= item.actId then
                local parsed = nil
                if type(KL3D_BagItemRaw) == "function" then
                    local okRaw, raw = pcall(KL3D_BagItemRaw, tostring(item.slot))
                    if okRaw and type(raw) == "string" then
                        parsed = ParseBagItemRaw(raw)
                    end
                end
                if parsed then
                    S.cache[item.slot] = { scene = parsed.scene, x = parsed.x, y = parsed.y, actId = item.actId }
                else
                    if ui.NpcDialogOpen() then ui.NpcClose() end
                    ui.ActivateBagItem(item.act, item.slot)
                    S.probe = { slot = item.slot, actId = item.actId, sentAt = nowMs }
                    return "SORT_DOC_TOA_DO"
                end
            end
        end

        -- Đã đủ toạ độ mọi tấm -> lập danh sách hoán đổi (Cách A: chỉ đổi trong tập ô slots hiện tại)
        local slots = {}
        local items = {}
        for _, item in ipairs(maps) do
            local c = S.cache[item.slot]
            if c then
                table.insert(slots, item.slot)
                table.insert(items, {
                    id = item.slot,
                    slot = item.slot,
                    scene = c.scene,
                    x = c.x,
                    y = c.y,
                })
            end
        end
        local desired = BuildDesiredBtdOrder(items)
        -- Mô phỏng hoán đổi bằng selection-sort để sinh danh sách cặp (slotA, slotB) tối thiểu (<= n-1 lần)
        local curIdAtPos = {}
        for i = 1, table.getn(slots) do curIdAtPos[i] = slots[i] end
        local plan = {}
        for i = 1, table.getn(slots) do
            local wantId = desired[i].id
            if curIdAtPos[i] ~= wantId then
                local foundPos = nil
                for j = i + 1, table.getn(slots) do
                    if curIdAtPos[j] == wantId then foundPos = j break end
                end
                if foundPos then
                    table.insert(plan, { a = slots[i], b = slots[foundPos] })
                    local tmp = curIdAtPos[i]
                    curIdAtPos[i] = curIdAtPos[foundPos]
                    curIdAtPos[foundPos] = tmp
                end
            end
        end
        S.totalMaps = table.getn(slots)
        if table.getn(plan) == 0 then
            Log("Sắp xếp BTĐ xong: " .. tostring(S.totalMaps) .. " tấm đã đúng thứ tự Lạc Dương -> Tô Châu -> Đại Lý.")
            ModTangBaoDo._sort = nil
            return "SORT_XONG"
        end
        S.plan = plan
        S.planIdx = 1
        S.phase = "SWAP"
        Log("Sắp xếp BTĐ: tìm thấy " .. tostring(S.totalMaps) .. " tấm, thực hiện " .. tostring(table.getn(plan)) .. " bước đổi ô...")
        return "SORT_DOI_O"
    end

    -- Pha 2: Thực hiện từng bước hoán đổi cách nhau 250ms để server xử lý mượt
    if S.phase == "SWAP" then
        if S.lastSwapAt and nowMs >= S.lastSwapAt and (nowMs - S.lastSwapAt) < 250 then
            return "SORT_DOI_O"
        end
        local step = S.plan and S.plan[S.planIdx] or nil
        if not step then
            -- Xoá cache cũ của mở BTĐ vì vị trí ô vừa thay đổi
            if ModTangBaoDo.State then
                ModTangBaoDo.State.mapCache = {}
                ModTangBaoDo.State.target = nil
            end
            Log("Sắp xếp BTĐ xong: đã xếp " .. tostring(S.totalMaps) .. " tấm (" .. tostring(S.swapsDone) .. " lần đổi ô) theo cụm Lạc Dương -> Tô Châu -> Đại Lý.")
            ModTangBaoDo._sort = nil
            return "SORT_XONG"
        end
        local okCall, res, stMsg = pcall(KL3D_SwapBagItem, tostring(step.a), tostring(step.b))
        S.lastSwapAt = nowMs
        if not okCall or type(res) ~= "string" or string.sub(res, 1, 3) ~= "OK|" then
            Log("Sắp xếp BTĐ lỗi đổi ô " .. tostring(step.a) .. "<->" .. tostring(step.b) .. ": " .. tostring(res) .. " (" .. tostring(stMsg or "") .. ")")
            ModTangBaoDo._sort = nil
            return "SORT_LOI"
        end
        S.swapsDone = S.swapsDone + 1
        S.planIdx = S.planIdx + 1
        return "SORT_DOI_O"
    end

    ModTangBaoDo._sort = nil
    return "SORT_XONG"
end

local function StepMoBanDo(nowMs, stopCodeWhenEmpty)
    local st = ModTangBaoDo.State
    local ui = U()
    local emptyCode = stopCodeWhenEmpty or "HET_BAN_DO"
    st.mapCache = st.mapCache or {}
    st.badSlots = st.badSlots or {}
    st.probeFails = st.probeFails or {}

    -- -----------------------------------------------------------------------
    -- Pha A: Đang xử lý sau khi chuột phải đào bản đồ (st.dig)
    -- -----------------------------------------------------------------------
    if st.dig then
        local d = st.dig
        if nowMs < d.usedAt then d.usedAt = nowMs end
        local elapsed = nowMs - d.usedAt

        -- 1. Cổng phó bản Kho Báu (229021): đóng và bỏ qua sang tấm kế
        if HasKhoBauPortalDialog(ui) then
            ui.NpcClose()
            KL3DUI.SetAutoTrain(false)
            Log("gặp cổng phó bản kho báu (229021) -> bỏ qua, mở bản đồ kế.")
            st.mapCache[d.slot] = nil
            st.dig = nil
            st.target = nil
            st.mapRounds = (st.mapRounds or 0) + 1
            return "BTD_BO_QUA_KHO_BAU"
        end

        -- 2. Nếu bản đồ CHƯA bị tiêu thụ mà hiện khung thoại nhắc toạ độ => cập nhật toạ độ chính xác từ _INFOAIM
        local leftNow = CountMaps()
        if leftNow >= (d.countBefore or 0) and ui.NpcDialogOpen() then
            local aim = ReadDialogAim(ui)
            if aim then
                ui.NpcClose()
                KL3DUI.SetAutoTrain(false)
                if st.target and st.target.src == "raw" then
                    if st.target.scene ~= aim.scene or ui.Dist(st.target.x, st.target.y, aim.x, aim.y) > 2 then
                        st.ramRawUnreliable = true
                        InvalidateRawCache(st)
                        Log("toạ độ RAM lệch với hội thoại -> chuyển sang đọc hội thoại _INFOAIM.")
                    end
                end
                local act = ui.BagAction(d.slot)
                local actId = act and ui.ActionId(act) or 0
                st.mapCache[d.slot] = { scene = aim.scene, x = aim.x, y = aim.y, actId = actId, src = "dialog" }
                local retries = (st.target and st.target.retries or 0) + 1
                Log("hội thoại báo lại toạ độ ô " .. tostring(d.slot) .. ": " ..
                    Q.SceneName(aim.scene) .. " [" .. tostring(aim.x) .. "," .. tostring(aim.y) .. "] (lần " .. tostring(retries) .. ")")
                st.dig = nil
                if retries >= 4 then
                    st.badSlots[d.slot] = true
                    st.target = nil
                    Log("bỏ qua bản đồ ô " .. tostring(d.slot) .. " vì đào 4 lần vẫn báo chưa đúng chỗ.")
                    return "BTD_BO_QUA_LOI"
                end
                st.target = {
                    slot = d.slot,
                    actId = actId,
                    name = d.name,
                    scene = aim.scene,
                    x = aim.x,
                    y = aim.y,
                    src = "dialog",
                    retries = retries,
                    stuck = 0,
                }
                return "BTD_CAP_NHAT_TOA_DO"
            end
        end

        -- 3. Pha nhặt bọc sau khi xong quái / đào không ra quái
        if d.lootLeft then
            KL3DUI.SetAutoTrain(false)
            if ui.NpcDialogOpen() then ui.NpcClose() end
            if d.lootLeft > 0 then
                if not d.lootAt or nowMs >= d.lootAt then
                    if ui.LootBoxStep then pcall(ui.LootBoxStep, 15, nowMs) end
                    if ui.PickAll then pcall(ui.PickAll) end
                    d.lootLeft = d.lootLeft - 1
                    d.lootAt = nowMs + 1000
                end
                return "BTD_NHAT_DO"
            end
            st.mapCache[d.slot] = nil
            st.dig = nil
            st.target = nil
            st.mapRounds = (st.mapRounds or 0) + 1
            Log("đào xong lượt " .. tostring(st.mapRounds) .. ", còn " .. tostring(CountMaps()) .. " bản đồ.")
            return "BTD_XONG_LUOT"
        end

        -- 4. Theo dõi quái mới sinh (Đạo Mộ Tiểu Tặc / Mã Tặc...)
        local bk = tonumber(C.BanKinh) or 15
        local mobs = ListMobsCore()
        local newMob = nil
        if mobs then
            local skip = (type(ui.MyPetNames) == "function") and ui.MyPetNames() or {}
            newMob = FindNewMob(mobs, d.mobsBefore, d.cx, d.cy, 35, skip, d.lockedSid)
            if d.lockedSid and (not newMob or newMob.sid ~= d.lockedSid) then
                d.lockedSid = nil
                newMob = FindNewMob(mobs, d.mobsBefore, d.cx, d.cy, 35, skip, nil)
            end
        end

        if newMob and elapsed < 120000 then
            d.sawNewMob = true
            d.lockedSid = newMob.sid
            d.noMobSince = nil
            if ui.NpcDialogOpen() then ui.NpcClose() end
            if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
                KL3DUI.SetAutoTrain(false)
                if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
            end
            if Player and Player.TalkToNpc and (not d.targetAt or nowMs < d.targetAt or (nowMs - d.targetAt) >= 1500) then
                d.targetAt = nowMs
                pcall(function() Player:TalkToNpc(newMob.sid) end)
            end
            local fx, fy = d.cx, d.cy
            if ui.Dist(d.cx, d.cy, newMob.x, newMob.y) > bk then
                fx, fy = newMob.x, newMob.y
            end
            __KL3D_OUT = nil
            pcall(ui.FightStep, true, bk, d.scene, fx, fy, nowMs)
            return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
        end

        -- Quái mới đã chết hết (hoặc quá 120s) -> chờ 1.2s rồi nhặt bọc
        if d.sawNewMob then
            if not d.noMobSince or nowMs < d.noMobSince then d.noMobSince = nowMs end
            if (nowMs - d.noMobSince) < 1200 and elapsed < 120000 then
                return "BTD_CHO_NHAT"
            end
            KL3DUI.SetAutoTrain(false)
            d.lootLeft = 2
            d.lootAt = 0
            return "BTD_NHAT_DO"
        end

        -- Chưa thấy quái mới: chờ đủ 2.2s để server phản hồi (hội thoại / trừ bản đồ / sinh quái)
        if elapsed < 2200 then
            return "BTD_CHO_KET_QUA"
        end

        -- Bản đồ đã giảm và không có quái => tiền / vật phẩm / bẫy -> nhặt rồi đi tấm tiếp ngay
        if leftNow < (d.countBefore or 0) then
            KL3DUI.SetAutoTrain(false)
            if ui.NpcDialogOpen() then ui.NpcClose() end
            Log("đào xong (không ra quái) -> nhặt đồ và sang tấm kế.")
            d.lootLeft = 2
            d.lootAt = 0
            return "BTD_NHAT_DO"
        end

        -- Quá 2.2s mà bản đồ chưa giảm và cũng không mở hội thoại -> thử đào lại (tối đa 3 lần)
        KL3DUI.SetAutoTrain(false)
        if ui.NpcDialogOpen() then ui.NpcClose() end
        st.dig = nil
        local retries = (st.target and st.target.retries or 0) + 1
        if st.target then st.target.retries = retries end
        if retries >= 3 then
            st.badSlots[d.slot] = true
            st.target = nil
            Log("dùng 3 lần không đào được bản đồ ô " .. tostring(d.slot) .. " -> bỏ qua sang tấm kế.")
            return "BTD_BO_QUA_LOI"
        end
        Log("chưa thấy bản đồ ô " .. tostring(d.slot) .. " giảm sau 2.2s, thử lại (lần " .. tostring(retries) .. "/3).")
        return "BTD_THU_LAI_DAO"
    end

    -- -----------------------------------------------------------------------
    -- Pha B: Đang chờ hội thoại _INFOAIM sau khi chuột phải dò toạ độ (st.probe)
    -- -----------------------------------------------------------------------
    if st.probe then
        local pr = st.probe
        if nowMs < pr.sentAt then pr.sentAt = nowMs end
        if HasKhoBauPortalDialog(ui) then
            ui.NpcClose()
            st.mapCache[pr.slot] = nil
            st.probe = nil
            st.mapRounds = (st.mapRounds or 0) + 1
            return "BTD_BO_QUA_KHO_BAU"
        end
        -- Nếu đúng lúc đứng ngay điểm đào nên bản đồ bị đào luôn -> chuyển thẳng sang Pha A!
        if CountMaps() < (pr.countBefore or 0) then
            local cx, cy = ui.GetPos()
            st.dig = {
                slot = pr.slot,
                name = pr.name,
                cx = cx,
                cy = cy,
                scene = ui.GetScene(),
                usedAt = pr.sentAt,
                countBefore = pr.countBefore,
                mobsBefore = pr.mobsBefore,
            }
            st.probeFails[tostring(pr.slot) .. ":" .. tostring(pr.actId)] = nil
            st.probe = nil
            Log("chuột phải dò ô " .. tostring(pr.slot) .. " đúng ngay điểm đào -> chuyển sang xử lý sau đào.")
            return "BTD_CHO_KET_QUA"
        end
        if ui.NpcDialogOpen() then
            local aim = ReadDialogAim(ui)
            ui.NpcClose()
            if aim then
                st.mapCache[pr.slot] = { scene = aim.scene, x = aim.x, y = aim.y, actId = pr.actId, src = "dialog" }
                st.probeFails[tostring(pr.slot) .. ":" .. tostring(pr.actId)] = nil
                Log("đọc toạ độ ô " .. tostring(pr.slot) .. ": " ..
                    Q.SceneName(aim.scene) .. " [" .. tostring(aim.x) .. "," .. tostring(aim.y) .. "]")
                st.probe = nil
                st.probeWaitUntil = nowMs + 300
                return "BTD_DOC_TOA_DO"
            end
        end
        if (nowMs - pr.sentAt) >= 1800 then
            if ui.NpcDialogOpen() then ui.NpcClose() end
            local failKey = tostring(pr.slot) .. ":" .. tostring(pr.actId)
            local fails = (st.probeFails[failKey] or 0) + 1
            if fails >= 2 then
                st.badSlots[pr.slot] = true
                st.probeFails[failKey] = nil
                Log("không đọc được toạ độ bản đồ ô " .. tostring(pr.slot) .. " -> bỏ qua.")
            else
                st.probeFails[failKey] = fails
            end
            st.probe = nil
            st.probeWaitUntil = nowMs + 300
            return "BTD_DOC_LOI"
        end
        return "BTD_CHO_TOA_DO"
    end

    -- Chờ ngắn giữa 2 lần chuột phải dò toạ độ để UI game đóng hẳn
    if st.probeWaitUntil and nowMs < st.probeWaitUntil and (st.probeWaitUntil - nowMs) <= 2000 then
        return "BTD_DOC_TOA_DO"
    end
    st.probeWaitUntil = nil

    -- -----------------------------------------------------------------------
    -- Pha C: Kiểm túi đầy & quét toàn bộ Bảo Tàng Đồ trong túi
    -- -----------------------------------------------------------------------
    KL3DUI.SetAutoTrain(false)
    if IsBagFull(ui) then
        return Stop("DAY_TUI")
    end

    local maps = ScanMapsInBag(ui, st.badSlots)
    if table.getn(maps) == 0 then
        return Stop(emptyCode)
    end

    -- Mở cố định từ trái qua phải, từ trên xuống dưới tay nải (ô nhỏ nhất có BTĐ: maps[1])
    local firstItem = maps[1]
    local cached = st.mapCache[firstItem.slot]
    if not cached or cached.actId ~= firstItem.actId then
        local parsed = nil
        if not st.ramRawUnreliable and type(KL3D_BagItemRaw) == "function" then
            local okRaw, raw = pcall(KL3D_BagItemRaw, tostring(firstItem.slot))
            if okRaw and type(raw) == "string" and string.sub(raw, 1, 3) == "OK|" then
                if not st.btdRawLogged then
                    st.btdRawLogged = true
                    Log("BagItemRaw ô " .. tostring(firstItem.slot) .. ": ", raw)
                end
                parsed = ParseBagItemRaw(raw)
            end
        end
        if parsed then
            st.mapCache[firstItem.slot] = {
                scene = parsed.scene,
                x = parsed.x,
                y = parsed.y,
                actId = firstItem.actId,
                src = "raw",
            }
            st.probeFails[tostring(firstItem.slot) .. ":" .. tostring(firstItem.actId)] = nil
            cached = st.mapCache[firstItem.slot]
        else
            -- Tấm chưa kích hoạt: chuột phải đọc hội thoại _INFOAIM (an toàn, không mất bản đồ)
            if ui.NpcDialogOpen() then ui.NpcClose() end
            local mobsBefore = ListMobsCore()
            local cntBefore = CountMaps()
            local okClick = ui.ActivateBagItem(firstItem.act, firstItem.slot)
            st.probe = {
                slot = firstItem.slot,
                actId = firstItem.actId,
                name = firstItem.name,
                countBefore = cntBefore,
                mobsBefore = mobsBefore and SnapshotMobSids(mobsBefore) or nil,
                sentAt = nowMs,
            }
            if not okClick then
                Log("chưa chuột phải được ô " .. tostring(firstItem.slot) .. " để đọc toạ độ.")
            end
            return "BTD_DOC_TOA_DO"
        end
    end

    -- -----------------------------------------------------------------------
    -- Pha D: Chọn đúng tấm đầu tiên từ trái qua phải, trên xuống dưới tay nải
    -- -----------------------------------------------------------------------
    local curScene = ui.GetScene()
    local px, py = ui.GetPos()
    local targetValid = false
    if st.target and st.target.slot == firstItem.slot and st.target.actId == firstItem.actId and not st.badSlots[firstItem.slot] then
        targetValid = true
    end
    if not targetValid then
        st.target = {
            slot = firstItem.slot,
            actId = firstItem.actId,
            name = firstItem.name,
            scene = cached.scene,
            x = cached.x,
            y = cached.y,
            src = cached.src,
            retries = 0,
            stuck = 0,
        }
        Log("mở theo tay nải ô " .. tostring(st.target.slot) .. ": " ..
            Q.SceneName(st.target.scene) .. " [" .. tostring(st.target.x) .. "," .. tostring(st.target.y) .. "] " ..
            "(nguồn=" .. tostring(st.target.src or "?") .. ", còn " .. tostring(table.getn(maps)) .. " tấm)")
    end

    -- -----------------------------------------------------------------------
    -- Pha E: Di chuyển tới điểm, xuống ngựa & đào
    -- -----------------------------------------------------------------------
    local t = st.target
    if curScene ~= t.scene or ui.Dist(px, py, t.x, t.y) > 2 then
        local _, mv = GAutoAdapter.MoveTo(t.x, t.y, t.scene, nowMs, 1)
        local mvStr = tostring(mv or "")
        if string.find(mvStr, "KET_LO_TRINH", 1, true) ~= nil then
            if not t.ketLoAt or nowMs < t.ketLoAt then
                t.ketLoAt = nowMs
            end
            if (nowMs - t.ketLoAt) >= 60000 then
                st.badSlots[t.slot] = true
                st.target = nil
                Log("kẹt lộ trình quá 60s tới " .. Q.SceneName(t.scene) .. " [" .. tostring(t.x) .. "," .. tostring(t.y) .. "] (" .. mvStr .. ") -> bỏ qua ô " .. tostring(t.slot))
                return "BTD_BO_QUA_KET"
            end
        else
            t.ketLoAt = nil
        end
        if mv == "KET_CUNG" then
            t.stuck = (t.stuck or 0) + 1
            if t.stuck >= 3 then
                st.badSlots[t.slot] = true
                st.target = nil
                Log("kẹt đường 3 lần tới " .. Q.SceneName(t.scene) .. " [" .. tostring(t.x) .. "," .. tostring(t.y) .. "] -> bỏ qua ô " .. tostring(t.slot))
                return "BTD_BO_QUA_KET"
            end
        end
        return "BTD_DI_" .. mvStr
    end
    t.ketLoAt = nil
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "BTD_XUONG_NGUA" end
    end
    if ui.NpcDialogOpen() then ui.NpcClose() end

    local act = ui.BagAction(t.slot)
    if not act or not IsMapItem(ui, act, t.slot) then
        st.target = nil
        return "BTD_QUET_LAI"
    end
    local mobsBefore = ListMobsCore()
    local countBefore = CountMaps()
    local cx, cy = ui.GetPos()
    local ok = ui.ActivateBagItem(act, t.slot)
    st.dig = {
        slot = t.slot,
        name = t.name,
        cx = cx,
        cy = cy,
        scene = t.scene,
        usedAt = nowMs,
        countBefore = countBefore,
        mobsBefore = mobsBefore and SnapshotMobSids(mobsBefore) or nil,
    }
    Log("đào " .. tostring(t.name) .. " ô " .. tostring(t.slot) .. " tại " ..
        Q.SceneName(t.scene) .. " (" .. tostring(math.floor(cx + 0.5)) .. "," .. tostring(math.floor(cy + 0.5)) .. ")" ..
        (ok and "" or " (chưa dùng được)"))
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
    -- FIX-22.5
    st.v5AtUse = nil
    st.summoned = nil
    st.summonedAt = nil
    st.lastDoatBaoAt = nil
    st.doatBaoHpSid = nil
    st.doatBaoHpVal = nil
    st.doatBaoHpAt = nil
    st.reUseLogAt = nil
    st.lastSelfHp = nil
    st.selfHpDropAt = nil
end

-- FIX-22.5: nhận diện quái Q 229020 (tên chứa "đoạt bảo") và đọc máu nhân vật
function ModTangBaoDo._IsDoatBaoMob(ui, m)
    if not (m and m.name and m.name ~= "") then return false end
    local key = (ui and ui.GL and ui.ToGame) and ui.GL(ui.ToGame("đoạt bảo")) or ""
    if key == "" then return false end
    return string.find(ui.GL(m.name), key, 1, true) ~= nil
end

function ModTangBaoDo._FindDoatBaoMob(mobs, cx, cy, radius, skipNames, beforeSet, ui)
    local best, bestD = nil, (tonumber(radius) or 60) + 0.001
    for _, m in ipairs(mobs or {}) do
        if IsMobAlive(m) and not (skipNames and skipNames[m.name]) and ModTangBaoDo._IsDoatBaoMob(ui, m) then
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

function ModTangBaoDo._ReadSelfHp()
    if Player and type(Player.GetData) == "function" then
        local ok, hp = pcall(function() return tonumber(Player:GetData("HP")) end)
        if ok and hp and hp >= 0 then return hp end
    end
    return -1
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

function ModTangBaoDo._PatrolAround(st, ui, cx, cy, scene, nowMs, radius)
    KL3DUI.SetAutoTrain(false)
    local r = tonumber(radius) or 10
    local pts = {
        { x = cx + r, y = cy },
        { x = cx, y = cy + r },
        { x = math.max(1, cx - r), y = cy },
        { x = cx, y = math.max(1, cy - r) },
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

    -- 5 (đang tìm/đánh sau khi dùng Trừng ác lệnh: giới hạn 6 phút không tiến triển = TIM_QUAI_MS, trần cứng 20 phút = TIM_QUAI_MAX_MS)
    if st.cmdUsedAt then
        if nowMs < st.cmdUsedAt then
            st.cmdUsedAt = nowMs
            if st.cmdLastUseAt then st.cmdLastUseAt = nowMs end
            if st.summonedAt then st.summonedAt = nowMs end
            if st.doatBaoHpAt then st.doatBaoHpAt = nowMs end
            if st.lastDoatBaoAt then st.lastDoatBaoAt = nowMs end
            if st.reUseLogAt then st.reUseLogAt = nowMs end
            if st.selfHpDropAt then st.selfHpDropAt = nowMs end
            st.lastDiagAt = nowMs
        end
        if st.cmdLastUseAt and nowMs < st.cmdLastUseAt then st.cmdLastUseAt = nowMs end
        if st.summonedAt and nowMs < st.summonedAt then st.summonedAt = nowMs end
        if st.doatBaoHpAt and nowMs < st.doatBaoHpAt then st.doatBaoHpAt = nowMs end
        if st.lastDoatBaoAt and nowMs < st.lastDoatBaoAt then st.lastDoatBaoAt = nowMs end
        if st.reUseLogAt and nowMs < st.reUseLogAt then st.reUseLogAt = nowMs end
        if st.selfHpDropAt and nowMs < st.selfHpDropAt then st.selfHpDropAt = nowMs end

        local elapsed = nowMs - st.cmdUsedAt
        local lastUse = st.cmdLastUseAt or st.cmdUsedAt
        local useElapsed = nowMs - lastUse
        if useElapsed < 0 then useElapsed = 0 end

        local bk = tonumber(C.BanKinh) or 15
        local cx = st.cmdCx or pt.x
        local cy = st.cmdCy or pt.z
        local mobs = ListMobsCore()
        local skip = (type(ui.MyPetNames) == "function") and ui.MyPetNames() or {}
        -- FIX-22.R6: chỉ quét túi khi chưa summoned; khi đã summoned chỉ quét 1 lần lúc hủy để ghi log
        local cmdSlot, cmdAct = nil, nil
        local cmdScanned = false
        if not st.summoned then
            cmdSlot, cmdAct = FindBagItemByDefId(ModTangBaoDo.ITEM_TRUNG_AC_LENH)
            cmdScanned = true
        end

        -- FIX-22.5: xác định quái Q đã được gọi ra (v5 đổi, thấy "đoạt bảo" mới trong 40 ô, hoặc >= 5s lệnh hết)
        if not st.summoned then
            local sumWhy = nil
            if st.v5AtUse ~= nil and vars[5] ~= st.v5AtUse then
                sumWhy = "v5_doi"
            elseif mobs and ModTangBaoDo._FindDoatBaoMob(mobs, cx, cy, 40, skip, st.mobsBefore, ui) then
                sumWhy = "thay_doat_bao"
            elseif elapsed >= 5000 and not cmdSlot then
                sumWhy = "het_lenh_5s"
            end
            if sumWhy then
                st.summoned = true
                st.summonedAt = nowMs
                if ui and ui.MarkUseWorked then ui.MarkUseWorked() end
                Log("quái Q 229020 đã được gọi ra (" .. sumWhy .. ", v5=" .. tostring(vars[5]) .. ").")
            end
        end

        -- FIX-22.5: giới hạn 6 phút từ mốc muộn nhất (cmdUsedAt, summonedAt, doatBaoHpAt), trần cứng 20 phút từ cmdUsedAt
        local baseAt = st.cmdUsedAt
        if st.summonedAt and st.summonedAt > baseAt then baseAt = st.summonedAt end
        if st.doatBaoHpAt and st.doatBaoHpAt > baseAt then baseAt = st.doatBaoHpAt end
        local sinceBase = nowMs - baseAt
        if sinceBase >= ModTangBaoDo.TIM_QUAI_MS or elapsed >= ModTangBaoDo.TIM_QUAI_MAX_MS then
            if not cmdScanned then
                cmdSlot = FindBagItemByDefId(ModTangBaoDo.ITEM_TRUNG_AC_LENH)
            end
            local whyLim = (elapsed >= ModTangBaoDo.TIM_QUAI_MAX_MS) and "quá trần 20 phút chưa xong Q" or "quá 6 phút chưa xong Q"
            local detail = whyLim .. " (summoned=" .. tostring(st.summoned == true) ..
                ", v5=" .. tostring(vars[5]) .. ", lệnh=" .. (cmdSlot and "còn" or "hết") .. ")"
            if not st.abandonSince and GAutoAdapter and GAutoAdapter.LogLoi then
                local whyTag = (elapsed >= ModTangBaoDo.TIM_QUAI_MAX_MS) and "qua 20 phut" or "qua 6 phut"
                GAutoAdapter.LogLoi("BTD_HUY_Q", string.format(
                    "Huy Q 229020: %s, da_goi_quai=%s, map=%d, Q=(%d,%d), dung=(%.1f,%.1f), so_lan_dung_lenh=%d, sau %d s, v5=%s, lenh=%s",
                    whyTag, st.summoned and "co" or "khong",
                    tonumber(pt.scene) or -1, tonumber(pt.x) or 0, tonumber(pt.z) or 0,
                    tonumber(cx) or 0, tonumber(cy) or 0,
                    tonumber(st.cmdUseCount) or 0, math.floor((tonumber(elapsed) or 0) / 1000),
                    tostring(vars[5]), cmdSlot and "con" or "het"))
            end
            return ModTangBaoDo._StepAbandon(st, ui, nowMs, detail)
        end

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

        ModTangBaoDo._LogSearchDiag(st, ui, mobs, cx, cy, elapsed, nowMs)

        -- FIX-22.5: chưa summoned -> dùng lại lệnh bất kể everSawNewMob (lần đầu >= 5s, sau giãn cách 8s), không đuổi quái thường
        if not st.summoned then
            local reUseGap = ((st.cmdUseCount or 1) <= 1) and 5000 or 8000
            if cmdSlot and useElapsed >= reUseGap then
                KL3DUI.SetAutoTrain(false)
                st.patrolIdx = nil
                st.patrolAt = nil
                local off = (math.mod(st.cmdUseCount or 0, 2) == 0) and 1 or -1
                if arriveR >= 2 then off = off * 2 end
                local tx = math.max(1, pt.x + off)
                local ty = pt.z
                local px, py = ui.GetPos()
                -- FIX-22.R5: điểm lệch 2 ô có thể không đi tới được -> nếu đã trong arriveR và quá reUseGap+6s, hoặc MoveTo trả KET_CUNG thì dùng ngay tại chỗ
                local useHere = (ui.Dist(px, py, pt.x, pt.z) <= arriveR and useElapsed >= reUseGap + 6000)
                if not useHere and ui.Dist(px, py, tx, ty) > 1.5 then
                    local _, mv = GAutoAdapter.MoveTo(tx, ty, pt.scene, nowMs, 1)
                    if mv == "KET_CUNG" then
                        if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
                    elseif mv ~= "ARRIVED" then
                        return "BTD_DI_" .. tostring(mv)
                    end
                end
                local mobsBefore = ListMobsCore()
                st.mobsBefore = mobsBefore and SnapshotMobSids(mobsBefore) or nil
                st.spawnedSid = nil
                st.targetAt = nil
                local okUse, howUse = ui.ActivateBagItem(cmdAct, cmdSlot)
                if not okUse and (howUse == "DANG_NIEM" or howUse == "CHO_KET_QUA" or howUse == "CHO_10S") then
                    return "BTD_XAI_LENH"
                end
                st.cmdLastUseAt = nowMs
                st.cmdUseCount = (st.cmdUseCount or 0) + 1
                st.cmdCx, st.cmdCy = ui.GetPos()
                LogCmdUseDiag(ui, pt, vars, st.cmdUseCount, st.cmdCx, st.cmdCy, okUse, nowMs)
                if not st.reUseLogAt or nowMs < st.reUseLogAt or (nowMs - st.reUseLogAt) >= 30000 then
                    st.reUseLogAt = nowMs
                    Log("chưa gọi ra quái Q (v5=" .. tostring(vars[5]) .. "), dùng lại Trừng ác lệnh (lần " ..
                        tostring(st.cmdUseCount) .. ") tại (" .. tostring(math.floor((st.cmdCx or 0) + 0.5)) .. "," ..
                        tostring(math.floor((st.cmdCy or 0) + 0.5)) .. ")" .. (okUse and "" or " (chưa dùng được)"))
                end
                return "BTD_XAI_LENH"
            end
            -- Giữa hai lần dùng lệnh: chỉ đánh tự vệ nếu máu mình tụt (hoặc trong 8 ô nếu không đọc được máu)
            local selfHp = ModTangBaoDo._ReadSelfHp()
            if selfHp >= 0 then
                if st.lastSelfHp and selfHp < st.lastSelfHp then
                    st.selfHpDropAt = nowMs
                end
                st.lastSelfHp = selfHp
            end
            local underAttack = (selfHp < 0) or (st.selfHpDropAt and nowMs >= st.selfHpDropAt and (nowMs - st.selfHpDropAt) <= 4000)
            if underAttack and mobs then
                local px, py = ui.GetPos()
                local defMob = FindNewMob(mobs, nil, px, py, 8, skip, nil)
                if defMob then
                    if Player and Player.TalkToNpc and (not st.targetAt or nowMs < st.targetAt or (nowMs - st.targetAt) >= 1500) then
                        st.targetAt = nowMs
                        pcall(function() Player:TalkToNpc(defMob.sid) end)
                    end
                    __KL3D_OUT = nil
                    pcall(ui.FightStep, true, 8, pt.scene, px, py, nowMs)
                    return "BTD_DANH_" .. tostring(__KL3D_OUT or "")
                end
            end
            KL3DUI.SetAutoTrain(false)
            return "BTD_CHO_GOI_QUAI"
        end

        if mobs then
            -- FIX-22.5: đã summoned -> ưu tiên quái tên chứa "đoạt bảo" gần nhất trong 60 ô (bỏ pet mình)
            local doatMob = ModTangBaoDo._FindDoatBaoMob(mobs, cx, cy, 60, skip, nil, ui)
            local targetMob = nil
            if doatMob then
                st.lastDoatBaoAt = nowMs
                local mHp = (doatMob.hp ~= nil) and tonumber(doatMob.hp) or -1
                if mHp >= 0 then
                    if st.doatBaoHpSid ~= doatMob.sid then
                        st.doatBaoHpSid = doatMob.sid
                        st.doatBaoHpVal = mHp
                    elseif mHp < (st.doatBaoHpVal or mHp) then
                        st.doatBaoHpVal = mHp
                        st.doatBaoHpAt = nowMs
                    end
                end
                targetMob = doatMob
            end
            if not targetMob and st.spawnedSid then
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
            -- FIX-22.5: đã summoned mà > 90 s không thấy quái "đoạt bảo" -> tuần tra vòng rộng 25 ô
            local dbRef = st.lastDoatBaoAt or st.summonedAt or st.cmdUsedAt
            local patrolRad = (nowMs >= dbRef and (nowMs - dbRef) > 90000) and 25 or 10
            return ModTangBaoDo._PatrolAround(st, ui, cx, cy, pt.scene, nowMs, patrolRad)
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
    local slot, act = FindBagItemByDefId(ModTangBaoDo.ITEM_TRUNG_AC_LENH)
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
        -- FIX-22.5: không thấy lệnh sau 3 lần, coi như đã gọi ra quái Q
        st.v5AtUse = vars[5]
        st.summoned = true
        st.summonedAt = nowMs
        st.lastDoatBaoAt = nil
        st.doatBaoHpSid = nil
        st.doatBaoHpVal = nil
        st.doatBaoHpAt = nil
        st.reUseLogAt = nil
        st.lastSelfHp = nil
        st.selfHpDropAt = nil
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
    local okUse, howUse = ui.ActivateBagItem(act, slot)
    if not okUse and (howUse == "DANG_NIEM" or howUse == "CHO_KET_QUA" or howUse == "CHO_10S") then
        return "BTD_XAI_LENH"
    end
    st.cmdUsedAt = nowMs
    st.cmdLastUseAt = nowMs
    st.cmdUseCount = (st.cmdUseCount or 0) + 1
    st.cmdCx, st.cmdCy = ui.GetPos()
    LogCmdUseDiag(ui, pt, vars, st.cmdUseCount, st.cmdCx, st.cmdCy, okUse, nowMs)
    st.lastDiagAt = nowMs
    -- FIX-22.5: lưu v5 lúc dùng lệnh lần đầu, bắt đầu trạng thái chưa summoned
    st.v5AtUse = vars[5]
    st.summoned = false
    st.summonedAt = nil
    st.lastDoatBaoAt = nil
    st.doatBaoHpSid = nil
    st.doatBaoHpVal = nil
    st.doatBaoHpAt = nil
    st.reUseLogAt = nil
    st.lastSelfHp = nil
    st.selfHpDropAt = nil
    Log("dùng Trừng ác lệnh (lần " .. tostring(st.cmdUseCount) .. ") tại (" ..
        tostring(math.floor((st.cmdCx or 0) + 0.5)) .. "," .. tostring(math.floor((st.cmdCy or 0) + 0.5)) .. ")" ..
        (okUse and "" or " (chưa dùng được)"))
    return "BTD_XAI_LENH"
end

function ModTangBaoDo.Step(nowMs)
    if not C.Enabled then return "BTD_OFF" end
    nowMs = tonumber(nowMs) or 0
    FlushCmdSysMsgDiag(nowMs)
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
    ParseBagItemRaw = ParseBagItemRaw,
    ReadDialogAim = ReadDialogAim,
    BuildDesiredBtdOrder = BuildDesiredBtdOrder,
}
