-- ============================================================================
-- Q1 / Q2 / Q3 Tô Châu (Q12-02, 14/12, Sandy). Spec: SUA_LOI/2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md
-- Chế độ mặc định C.CheDo == "NHAN_TRA":
--   - Nhân vật KHÔNG phải chủ nhóm. Chỉ kiểm tra trạng thái sổ Q, tự trả Q và tự nhận Q tại NPC Tô Châu.
--   - KHÔNG vào phó bản, KHÔNG bật auto đánh (SetAutoTrain), KHÔNG lên/xuống ngựa ngoài đi bộ tới NPC trong Tô Châu.
--   - NPC (theo iAuto bản private):
--       Q1 = Tiền Hoành Vũ (Tô Châu scene 1, 62,162), script 50100
--       Q2 = Hoa Kiếm Vũ hoặc Hoa Kiếm Ảnh (251,108), script 50101
--       Q3 = Tiền Hoành Vũ (62,162), script 50102
-- Chế độ cũ C.CheDo == "DEMO": giữ nguyên vòng demo 06/12 (vào phó bản, đánh, theo điểm Q), không xoá.
-- Lua 5.0.1: không dùng #, %, gmatch/match, ..., s:method(), biến L[, dấu backslash trong chuỗi.
-- ============================================================================
ModQ12 = ModQ12 or {}
ModQ12.Config = ModQ12.Config or {}
local C = ModQ12.Config
if C.Q1 == nil then C.Q1 = false end
if C.Q2 == nil then C.Q2 = false end
if C.Q3 == nil then C.Q3 = false end
if C.Nhan == nil then C.Nhan = true end
if C.Tra == nil then C.Tra = true end
if C.SoVong == nil then C.SoVong = 5 end
if C.Dem1 == nil then C.Dem1 = 0 end
if C.Dem2 == nil then C.Dem2 = 0 end
if C.Dem3 == nil then C.Dem3 = 0 end
if C.DemTra == nil then C.DemTra = false end
if C.CheDo == nil then C.CheDo = "NHAN_TRA" end
C.BanKinh = C.BanKinh or 15

ModQ12.VER = "Q12-03 ID server + so vong (15/12)"
ModQ12.ORDER = { "Q1", "Q2", "Q3" }
-- Nguồn: Script.dat server TLBB (050100..050102), mission 1260..1262. Kiểm chứng 15/12.
ModQ12.SERVER = { Q1 = { script = 50100, mission = 1260 }, Q2 = { script = 50101, mission = 1261 }, Q3 = { script = 50102, mission = 1262 } }
ModQ12.IDS = ModQ12.IDS or {}
if not ModQ12.IDS.Q1 or ModQ12.IDS.Q1 <= 0 then ModQ12.IDS.Q1 = 50100 end
if not ModQ12.IDS.Q2 or ModQ12.IDS.Q2 <= 0 then ModQ12.IDS.Q2 = 50101 end
if not ModQ12.IDS.Q3 or ModQ12.IDS.Q3 <= 0 then ModQ12.IDS.Q3 = 50102 end
for _, qName in ipairs(ModQ12.ORDER) do
    for _, other in ipairs(ModQ12.ORDER) do
        if other ~= qName and ModQ12.IDS[qName] == ModQ12.SERVER[other].script then
            ModQ12.IDS[qName] = ModQ12.SERVER[qName].script
            break
        end
    end
end
ModQ12.NPC = {
    Q1 = {
        scene = 1, npc = "Tiền Hoành Vũ", npcKey = "TIEN",
        utf8Names = { "Tiền Hoành Vũ", "Tiền Hồng Vũ" },
        names = { "tien hoanh vu", "tien hong vu" },
        x = 62, y = 162, script = 50100,
        qKeys = { "một tên cũng không thể thoát", "mot ten cung khong the thoat", "diệt gọn", "diet gon", "thẳng tiến biên cương", "thang tien bien cuong" },
    },
    Q2 = {
        scene = 1, npc = "Hoa Kiếm Vũ", npcKey = "HOA",
        utf8Names = { "Hoa Kiếm Vũ", "Hoa Kiếm Ảnh" },
        names = { "hoa kiem vu", "hoa kiem anh" },
        x = 251, y = 108, script = 50101,
        qKeys = { "trừ hại", "tru hai", "hồng hưng vương", "hong hung vuong" },
    },
    Q3 = {
        scene = 1, npc = "Tiền Hoành Vũ", npcKey = "TIEN",
        utf8Names = { "Tiền Hoành Vũ", "Tiền Hồng Vũ" },
        names = { "tien hoanh vu", "tien hong vu" },
        x = 62, y = 162, script = 50102,
        qKeys = { "sào huyệt của phỉ", "sao huyet cua phi", "diệt phỉ tặc", "diet phi tac", "sơn trại", "son trai" },
    },
}
ModQ12.KEYS1 = { { "phó bản", "liên hoàn" }, { "nhận nhiệm vụ", "nhiệm vụ" } }
ModQ12.KEYS2 = { { "đồng ý", "xác nhận", "tiến vào", "vào" }, { "phó bản", "liên hoàn", "nhận" } }
ModQ12.FORBID_KEYS = { "tiến vào", "vào phó bản", "tien vao", "vao pho ban" }
ModQ12.HET_LUOT_KEYS = { "vượt quá", "vuot qua", "ngày mai", "ngay mai" }
ModQ12.CHO_30P_KEYS = { "30 phút", "30 phut" }
ModQ12.Q3_BOSS_NAME = "son trai dai vuong"
ModQ12.Q3_MAP_NAME = "da ngoai trai phi"
ModQ12.Q3_CLIENT_MAP_ID = 80

local function NewState()
    return {
        rounds = 0,
        failed = {},
        lastState = {},
        hetLuot = {},
        traRetry = {},
        npcLogged = {},
        ambigLogged = {},
        diffIdLogged = {},
        missCount = {},
        missLastAt = {},
        retryAfter = {},
        wait30pUntil = {},
    }
end

ModQ12.State = ModQ12.State or NewState()
if not ModQ12.State.lastState then ModQ12.State.lastState = {} end
if not ModQ12.State.hetLuot then ModQ12.State.hetLuot = {} end
if not ModQ12.State.traRetry then ModQ12.State.traRetry = {} end
if not ModQ12.State.npcLogged then ModQ12.State.npcLogged = {} end
if not ModQ12.State.ambigLogged then ModQ12.State.ambigLogged = {} end
if not ModQ12.State.diffIdLogged then ModQ12.State.diffIdLogged = {} end
if not ModQ12.State.missCount then ModQ12.State.missCount = {} end
if not ModQ12.State.missLastAt then ModQ12.State.missLastAt = {} end
if not ModQ12.State.retryAfter then ModQ12.State.retryAfter = {} end
if not ModQ12.State.wait30pUntil then ModQ12.State.wait30pUntil = {} end

local LOGGED_SO_Q = false

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Q1/Q2/Q3 Tô Châu: " .. tostring(msg or ""), raw) end

local function Stop(why)
    if type(ModQ12.RestoreQ3LeavePause) == "function" then
        ModQ12.RestoreQ3LeavePause()
    elseif KL3DUI then
        KL3DUI._q3LeavingUntil = nil
        KL3DUI._q3LeavingSetAt = nil
    end
    if C.CheDo == "DEMO" and KL3DUI and KL3DUI.SetAutoTrain then
        KL3DUI.SetAutoTrain(false)
    end
    Log("DỪNG - ", why)
    ModQ12.State = NewState()
    return "Q12_DUNG_" .. tostring(why or "")
end

function ModQ12.Reset()
    if type(ModQ12.RestoreQ3LeavePause) == "function" then
        ModQ12.RestoreQ3LeavePause()
    elseif KL3DUI then
        KL3DUI._q3LeavingUntil = nil
        KL3DUI._q3LeavingSetAt = nil
    end
    ModQ12.State = NewState()
end

-- PB-01d: Bù giờ khi bị phó bản chen lượt.
-- KHÔNG bù: wait30pUntil (NPC báo chờ 30 phút là hạn thật của server),
-- mọi mốc os.time (bossDeadAt, giờ tin hệ thống).
function ModQ12.BuGio(dt, nowMs)
    local st = ModQ12.State
    if not st or not Q or not Q.ShiftTimers then return end
    if type(st.pending) == "table" then
        Q.ShiftTimers(st.pending, { "at" }, dt, nowMs)
    end
    if type(st.q3pb) == "table" then
        Q.ShiftTimers(st.q3pb, { "at", "raAt", "arriveAt" }, dt, nowMs)
    end
end

-- ---------------------------------------------------------------------------
-- Bỏ dấu tiếng Việt (VISCII -> ASCII chữ thường) dùng bảng U().ToGame + U().GL
-- ---------------------------------------------------------------------------
local ACCENT_MAP = nil
local function GetAccentMap()
    if ACCENT_MAP then return ACCENT_MAP end
    local ui = U()
    if not (ui and ui.ToGame and ui.GL) then return {} end
    ACCENT_MAP = {}
    local groups = {
        a = { "à", "á", "ả", "ã", "ạ", "ă", "ằ", "ắ", "ẳ", "ẵ", "ặ", "â", "ầ", "ấ", "ẩ", "ẫ", "ậ" },
        d = { "đ" },
        e = { "è", "é", "ẻ", "ẽ", "ẹ", "ê", "ề", "ế", "ể", "ễ", "ệ" },
        i = { "ì", "í", "ỉ", "ĩ", "ị" },
        o = { "ò", "ó", "ỏ", "õ", "ọ", "ô", "ồ", "ố", "ổ", "ỗ", "ộ", "ơ", "ờ", "ớ", "ở", "ỡ", "ợ" },
        u = { "ù", "ú", "ủ", "ũ", "ụ", "ư", "ừ", "ứ", "ử", "ữ", "ự" },
        y = { "ỳ", "ý", "ỷ", "ỹ", "ỵ" },
    }
    for base, list in pairs(groups) do
        for _, ch in ipairs(list) do
            local g = ui.GL(ui.ToGame(ch))
            if g and string.len(g) == 1 then ACCENT_MAP[g] = base end
        end
    end
    return ACCENT_MAP
end

local function StripAccent(raw)
    if not raw or raw == "" then return "" end
    local ui = U()
    local low = (ui and ui.GL) and ui.GL(raw) or string.lower(tostring(raw))
    local mp = GetAccentMap()
    local n = string.len(low)
    local out = {}
    for i = 1, n do
        local ch = string.sub(low, i, i)
        table.insert(out, mp[ch] or ch)
    end
    return table.concat(out)
end

-- ---------------------------------------------------------------------------
-- Trợ giúp hội thoại / NPC / sổ Q cho chế độ NHAN_TRA
-- ---------------------------------------------------------------------------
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

local function LogNpcOptionsOnce(st, n)
    local key = n.npcKey or n.npc
    if st.npcLogged[key] then return end
    st.npcLogged[key] = true
    Log("lần đầu nói NPC " .. tostring(n.npc) .. ", các dòng: ", FormatOptionsDetail())
end

local function IsQ12Script(sc)
    local s = tonumber(sc)
    return s == 50100 or s == 50101 or s == 50102
end

local function IsEnterOption(o)
    if not o then return true end
    local sc = tonumber(o.script)
    local opt = tonumber(o.opt)
    if sc == 50106 then return true end
    if opt == 2 and IsQ12Script(sc) then return true end
    if o.t == 10 or tostring(o.kind) == "10" then return true end
    local txt = o.text or ""
    if Q.HasKey(txt, ModQ12.FORBID_KEYS) then return true end
    local low = StripAccent(txt)
    if low == "vao" or string.find(" " .. low .. " ", " vao ", 1, true) ~= nil then
        return true
    end
    return false
end

local function FindNpcFor(n)
    local ui = U()
    if not ui then return nil end
    if type(ui.ListNpcs) == "function" then
        local skip = (type(ui.MyPetNames) == "function") and ui.MyPetNames() or {}
        local bestName, bdName = nil, 12.01
        local bestNear, bdNear = nil, 3.01
        for _, obj in ipairs(ui.ListNpcs()) do
            if not skip[obj.name] then
                local d = ui.Dist(obj.x, obj.y, n.x, n.y)
                local low = StripAccent(obj.name)
                local matched = false
                for _, nm in ipairs(n.names or {}) do
                    if string.find(low, nm, 1, true) ~= nil then matched = true break end
                end
                if matched and d < bdName then
                    bdName = d
                    bestName = obj
                end
                if d < bdNear then
                    bdNear = d
                    bestNear = obj
                end
            end
        end
        if bestName then return bestName end
        if bestNear then return bestNear end
    end
    if type(ui.NpcFind) == "function" then
        for _, nm in ipairs(n.utf8Names or { n.npc }) do
            local npc = ui.NpcFind(ui.ToGame(nm), n.x, n.y, 8)
            if npc then return npc end
        end
        return ui.NpcFind("", n.x, n.y, 3)
    end
    return nil
end

local function TalkToNpcNhanTra(n, nowMs, key)
    local ui = U()
    if ui.NpcDialogOpen() then
        local px0, py0 = ui.GetPos()
        if ui.GetScene() == n.scene and px0 ~= nil and py0 ~= nil and ui.Dist(px0, py0, n.x, n.y) <= 8 then
            return "OPEN"
        end
        ui.NpcClose()
        -- Chưa đóng được thì chờ nhịp sau, không bấm nhầm hộp của NPC khác
        if ui.NpcDialogOpen() then return "DONG_HOP_CU" end
    end
    if GAutoAdapter and GAutoAdapter.Config then
        GAutoAdapter.Config.RideDist = 0
    end
    local px, py = ui.GetPos()
    if ui.GetScene() == n.scene and ui.Dist(px, py, n.x, n.y) <= 4 then
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
        end
        local npc = FindNpcFor(n)
        if npc then
            local okt, why = ui.NpcTalk(npc, nowMs, key)
            if okt then return "OPEN" end
            return "MO_" .. tostring(why)
        end
    end
    return Q.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, key, 4)
end

local function IsIdOwnedByOther(qName, id)
    if not id or id <= 0 then return false end
    for _, k in ipairs(ModQ12.ORDER) do
        if k ~= qName and ModQ12.IDS[k] and ModQ12.IDS[k] == id then
            return true
        end
    end
    return false
end

local function MissionMatchesKeys(m, qKeys)
    if not (m and m.name and qKeys) then return false end
    if Q.HasKey(m.name, qKeys) then return true end
    local low = StripAccent(m.name)
    for _, kw in ipairs(qKeys) do
        if string.find(low, kw, 1, true) ~= nil then
            return true
        end
    end
    return false
end

local function FindMissionFor(missions, qName)
    local knownId = ModQ12.IDS[qName]
    if knownId and knownId > 0 then
        local byId = Q.ById(missions, knownId)
        if byId then return byId end
    end
    local n = ModQ12.NPC[qName]
    if not n or not n.qKeys then return nil end
    for _, m in ipairs(missions) do
        if not IsIdOwnedByOther(qName, m.id) and MissionMatchesKeys(m, n.qKeys) then
            local matchCount = 0
            for _, k in ipairs(ModQ12.ORDER) do
                if C[k] then
                    local kn = ModQ12.NPC[k]
                    if kn and kn.qKeys and MissionMatchesKeys(m, kn.qKeys) then
                        matchCount = matchCount + 1
                    end
                end
            end
            if matchCount > 1 then
                local st = ModQ12.State
                if not st.ambigLogged then st.ambigLogged = {} end
                local aKey = tostring(m.id) .. ":" .. tostring(m.name or "")
                if not st.ambigLogged[aKey] then
                    st.ambigLogged[aKey] = true
                    local ui = U()
                    local tail = " khớp nhiều ô, chờ học id"
                    if ui and ui.ToGame then tail = ui.ToGame(tail) end
                    Q.Log("Q12: Q ", tostring(m.name or "") .. tail)
                end
            else
                return m
            end
        end
    end
    return nil
end

local function MissionState(m)
    if not m then return "KHONG_CO" end
    if m.fail then return "THAT_BAI" end
    if m.done then return "XONG" end
    return "DANG_LAM"
end

local function GetDem(qName)
    if qName == "Q1" then return tonumber(C.Dem1) or 0 end
    if qName == "Q2" then return tonumber(C.Dem2) or 0 end
    if qName == "Q3" then return tonumber(C.Dem3) or 0 end
    return 0
end

local function IsDuVong(qName)
    local sv = tonumber(C.SoVong) or 5
    if sv < 1 then sv = 1 end
    return GetDem(qName) >= sv
end

local function IsAnyQ12Id(id)
    if not id or id <= 0 then return false end
    if id == 50100 or id == 50101 or id == 50102 then return true end
    if id >= 1260 and id <= 1269 then return true end
    for _, k in ipairs(ModQ12.ORDER) do
        if ModQ12.IDS[k] and ModQ12.IDS[k] == id then return true end
    end
    return false
end

local function HasOtherQ12Mission(missions, states, qName)
    local myId = ModQ12.IDS[qName]
    local mySrv = ModQ12.SERVER[qName]
    local mySrvScript = mySrv and mySrv.script or -1
    local mySrvMis = mySrv and mySrv.mission or -1
    if states then
        for _, k in ipairs(ModQ12.ORDER) do
            if k ~= qName and (states[k] == "DANG_LAM" or states[k] == "XONG" or states[k] == "THAT_BAI") then
                return true, k
            end
        end
    end
    for _, m in ipairs(missions or {}) do
        if m.id and IsAnyQ12Id(m.id) then
            local isMine = (myId and m.id == myId) or (m.id == mySrvScript) or (m.id == mySrvMis)
            if not isMine then
                return true, tostring(m.id)
            end
        end
    end
    return false, nil
end

local function TextMatchesKeys(raw, keys)
    if not raw or raw == "" then return false end
    if Q.HasKey(raw, keys) then return true end
    local low = StripAccent(raw)
    for _, kw in ipairs(keys) do
        if string.find(low, kw, 1, true) ~= nil then return true end
    end
    return false
end

local function HasNpcOrSysMsg(st, extraText, keys)
    if TextMatchesKeys(extraText, keys) then return true end
    if st and TextMatchesKeys(st.lastOptsAfter, keys) then return true end
    if st and TextMatchesKeys(st.lastOpts, keys) then return true end
    local ui = U()
    if ui and type(ui.HasRecentSysMsg) == "function" then
        for _, kw in ipairs(keys) do
            if ui.HasRecentSysMsg(kw, 10) then return true end
        end
    end
    if ui and ui._lastSysMsg and ui._lastSysMsg.text and ui._lastSysMsg.text ~= "" then
        local m = ui._lastSysMsg
        local recent = true
        if os and type(os.time) == "function" and m.at and m.at > 0 then
            local okT, tNow = pcall(os.time)
            if okT and tNow and tNow > 0 and (tNow - m.at) > 10 then recent = false end
        end
        if recent and TextMatchesKeys(m.text, keys) then return true end
    end
    return false
end

local function AllEnabledDuVong(states)
    local hasAny = false
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] then
            hasAny = true
            if states[qName] ~= "KHONG_CO" or not IsDuVong(qName) then
                return false
            end
        end
    end
    return hasAny
end

local function AllEnabledOut(st, states)
    local hasAny = false
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] then
            hasAny = true
            local s = states[qName]
            if s ~= "KHONG_CO" or (not st.hetLuot[qName] and not IsDuVong(qName)) then
                return false
            end
        end
    end
    return hasAny
end

local function ClickReturnOption(m, n)
    if n and n.script and n.script > 0 then
        local o = Q.ClickWhere(function(x)
            return (not IsEnterOption(x)) and tonumber(x.script) == n.script and tonumber(x.opt) == 1
        end)
        if o then return o end
    end
    if m and m.name and m.name ~= "" then
        local o = Q.ClickWhere(function(x)
            return (not IsEnterOption(x)) and string.find(x.text or "", m.name, 1, true) ~= nil
        end)
        if o then return o end
    end
    if n and n.script and n.script > 0 then
        local o = Q.ClickWhere(function(x)
            return (not IsEnterOption(x)) and tonumber(x.script) == n.script
        end)
        if o then return o end
    end
    for _, g in ipairs(ModQ12.KEYS1) do
        local o = Q.ClickWhere(function(x)
            local xsc = tonumber(x.script)
            if IsQ12Script(xsc) and (not n or xsc ~= n.script) then return false end
            return (not IsEnterOption(x)) and Q.HasKey(x.text, g)
        end)
        if o then return o end
    end
    return nil
end

local function ClickAcceptOption(n)
    if n and n.script and n.script > 0 then
        local o = Q.ClickWhere(function(x)
            return (not IsEnterOption(x)) and tonumber(x.script) == n.script and tonumber(x.opt) == 1
        end)
        if o then return o end
        local o2 = Q.ClickWhere(function(x)
            return (not IsEnterOption(x)) and tonumber(x.script) == n.script
        end)
        if o2 then return o2 end
    end
    for _, g in ipairs(ModQ12.KEYS1) do
        local o = Q.ClickWhere(function(x)
            local xsc = tonumber(x.script)
            if IsQ12Script(xsc) and (not n or xsc ~= n.script) then return false end
            return (not IsEnterOption(x)) and Q.HasKey(x.text, g)
        end)
        if o then return o end
    end
    return nil
end

local function SetIdleWait(st, status, nowMs)
    st.nextCheckAt = nowMs + 2000
    st.lastIdleStatus = status
    return status
end

local function HandleAcceptNoMission(st, qName, missions, statesNow, afterOpts, nowMs, desc)
    local tag = "Q12_" .. qName .. "_"
    if HasOtherQ12Mission(missions, statesNow, qName) then
        st.missCount[qName] = 0
        st.retryAfter[qName] = nil
        return SetIdleWait(st, tag .. "CHO_Q_KHAC", nowMs)
    end
    if HasNpcOrSysMsg(st, afterOpts, ModQ12.CHO_30P_KEYS) then
        st.wait30pUntil[qName] = nowMs + 300000
        st.missCount[qName] = 0
        st.retryAfter[qName] = nil
        Log(qName .. ": NPC báo chờ 30 phút -> chờ 5 phút rồi thử lại.")
        return SetIdleWait(st, tag .. "CHO_30P", nowMs)
    end
    if IsDuVong(qName) then
        if AllEnabledDuVong(statesNow) then
            return Stop("Q12_DU_VONG")
        end
        return SetIdleWait(st, tag .. "DU_VONG", nowMs)
    end
    if HasNpcOrSysMsg(st, afterOpts, ModQ12.HET_LUOT_KEYS) then
        st.hetLuot[qName] = true
        st.missCount[qName] = 0
        st.retryAfter[qName] = nil
        Log(qName .. " " .. desc .. " (NPC/hệ thống báo hết lượt). Dòng: ",
            tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || lời NPC: " .. afterOpts) or ""))
        if AllEnabledOut(st, statesNow) then
            return Stop("Q12_HET_LUOT")
        end
        return tag .. "HET_LUOT"
    end
    local lastAt = st.missLastAt[qName]
    if not lastAt or nowMs < lastAt or (nowMs - lastAt) >= 10000 then
        st.missCount[qName] = (st.missCount[qName] or 0) + 1
        st.missLastAt[qName] = nowMs
    end
    if (st.missCount[qName] or 0) >= 3 then
        st.hetLuot[qName] = true
        st.retryAfter[qName] = nil
        Log(qName .. " " .. desc .. " 3 lần liên tiếp (đánh dấu hết lượt). Dòng: ",
            tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || lời NPC: " .. afterOpts) or ""))
        if AllEnabledOut(st, statesNow) then
            return Stop("Q12_HET_LUOT")
        end
        return tag .. "HET_LUOT"
    end
    st.retryAfter[qName] = nowMs + 10000
    Log(qName .. " " .. desc .. " (lần " .. tostring(st.missCount[qName]) .. "/3), chờ 10s thử lại. Dòng: ",
        tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || lời NPC: " .. afterOpts) or ""))
    return SetIdleWait(st, tag .. "THU_LAI_NHAN", nowMs)
end

-- ---------------------------------------------------------------------------
-- Q3-01 (R1-R8): Nhận map Q3 theo tên "Dã ngoại trại phỉ" + KL3D_ClientMapId (80),
-- boss chết theo máu thô đúng 0 (KL3D_MobHpRaw) hoặc sổ Q3 chuyển DANG_LAM -> XONG,
-- giữ trạng thái sổ Q3 qua nạp lại, duyệt/huỷ bảng "rời khỏi phụ bản", nhặt 5-8s rồi ra (10,21).
-- ---------------------------------------------------------------------------
ModQ12.Gate = ModQ12.Gate or {}
ModQ12.ClientMapCal = ModQ12.ClientMapCal or { status = "CHUA", logged = false, fallbackLogged = false, mismatchLogged = false }
local EXIT_BOX_ENVS = { "MessageBox_Self_Env", "MessageBoxCommon_Env", "MessageBox_Other_Env" }
local Q3_MAP_NAME_CACHE = { raw = nil, isMatch = false }

local function NowSec()
    if type(os) == "table" and type(os.time) == "function" then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

local function TrimStr(s)
    s = string.gsub(tostring(s or ""), "^%s+", "")
    s = string.gsub(s, "%s+$", "")
    return s
end

local function CleanLogVal(s, maxLen)
    local out = tostring(s or "")
    out = string.gsub(out, "[" .. string.char(13) .. string.char(10) .. "|;]", " ")
    out = TrimStr(out)
    if maxLen and string.len(out) > maxLen then
        out = string.sub(out, 1, maxLen)
    end
    return out
end

local function ReadClientMapId()
    if type(KL3D_ClientMapId) ~= "function" then
        return nil, "CORE_CU"
    end
    local ok, idStr, stStr = pcall(KL3D_ClientMapId)
    if not ok then
        return nil, "PCALL_ERR"
    end
    if tostring(stStr or "") ~= "OK" then
        return nil, tostring(stStr or "ERR")
    end
    local n = tonumber(idStr)
    if n == nil or n < 0 then
        return nil, "BAD_ID"
    end
    return n, "OK"
end

local function IsQ3MapName(ui)
    if not (ui and type(ui.SceneName) == "function") then return false end
    local nm = ui.SceneName()
    if not nm or nm == "" then return false end
    if Q3_MAP_NAME_CACHE.raw == nm then
        return Q3_MAP_NAME_CACHE.isMatch
    end
    local low = StripAccent(nm)
    local matched = (string.find(low, ModQ12.Q3_MAP_NAME, 1, true) ~= nil)
    Q3_MAP_NAME_CACHE.raw = nm
    Q3_MAP_NAME_CACHE.isMatch = matched
    return matched
end

local function CalibrateClientMap(ui)
    local cal = ModQ12.ClientMapCal
    if cal.status ~= "CHUA" then return end
    local sc = (ui and ui.GetScene) and ui.GetScene() or -1
    if sc ~= 1 or IsQ3MapName(ui) then return end
    local cid, cst = ReadClientMapId()
    if cst == "OK" then
        if cid == 1 then
            cal.status = "OK"
        else
            cal.status = "SAI(" .. tostring(cid) .. ")"
            if not cal.logged then
                cal.logged = true
                Log("Q3 hiệu chuẩn KL3D_ClientMapId sai ở Tô Châu (srv=1, cli=" .. tostring(cid) .. "), dùng tên map.")
            end
        end
    else
        cal.status = "TAT(" .. tostring(cst) .. ")"
        if not cal.logged then
            cal.logged = true
            Log("Q3 hàm KL3D_ClientMapId chưa dùng được (" .. tostring(cst) .. "), dùng tên map.")
        end
    end
end

local function IsInQ3Map(ui)
    if not ui then ui = U() end
    if not ui then return false end
    CalibrateClientMap(ui)
    if not IsQ3MapName(ui) then return false end
    local cal = ModQ12.ClientMapCal
    if cal.status == "OK" then
        local cid, cst = ReadClientMapId()
        if cst == "OK" then
            if cid == ModQ12.Q3_CLIENT_MAP_ID then
                return true
            end
            if not cal.mismatchLogged then
                cal.mismatchLogged = true
                Log("Q3 tên map khớp nhưng số map client khác " .. tostring(ModQ12.Q3_CLIENT_MAP_ID) .. " (cli=" .. tostring(cid) .. "), bỏ qua.")
            end
            return false
        end
        if not cal.fallbackLogged then
            cal.fallbackLogged = true
            Log("Q3 đọc KL3D_ClientMapId lỗi (" .. tostring(cst) .. "), tạm dùng tên map.")
        end
        return true
    end
    if not cal.fallbackLogged then
        cal.fallbackLogged = true
        Log("Q3 chưa hiệu chuẩn được KL3D_ClientMapId (" .. tostring(cal.status) .. "), dùng tên map.")
    end
    return true
end

ModQ12.IsQ3Map = IsInQ3Map

local function Q3PersistPath()
    if not (io and io.open) then return nil end
    local dir = (KL3DUI and KL3DUI.DumpDir) or nil
    if not dir and os and os.getenv then dir = os.getenv("TEMP") or os.getenv("TMP") end
    if not dir or dir == "" then return nil end
    local nm = "char"
    pcall(function() if Player and Player.GetName then nm = tostring(Player:GetName() or "char") end end)
    local safe = string.gsub(nm, "[^A-Za-z0-9_%-]", "_")
    if safe == "" then safe = "char" end
    return string.gsub(dir, string.char(92), "/") .. "/kl3d_q3_" .. safe .. ".txt"
end

local function SaveQ3Persist(g)
    local path = Q3PersistPath()
    if not path or not g or g.scene == nil then return end
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("scene=" .. tostring(g.scene) .. nl)
        f:write("savedAt=" .. tostring(NowSec()) .. nl)
        f:write("entryQ3=" .. tostring(g.entryQ3 or "KHONG_RO") .. nl)
        f:write("bossSeen=" .. (g.bossSeen and "1" or "0") .. nl)
        f:write("bossDead=" .. (g.bossDeadAt ~= nil and "1" or "0") .. nl)
        f:write("bossDeadAt=" .. tostring(g.bossDeadAt or 0) .. nl)
        f:write("bossDeadSrc=" .. tostring(g.bossDeadSrc or "") .. nl)
        f:close()
    end)
end

local function ClearQ3Persist()
    local path = Q3PersistPath()
    if not path then return end
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("scene=-1" .. nl)
        f:write("savedAt=0" .. nl)
        f:close()
    end)
end

local function LoadQ3Persist(sc)
    local path = Q3PersistPath()
    if not path then return nil end
    local data = {}
    local ok = pcall(function()
        local f = io.open(path, "r")
        if not f then return end
        for line in f:lines() do
            local _, _, k, v = string.find(line, "^([^=]+)=(.*)$")
            if k and v then
                data[k] = TrimStr(v)
            end
        end
        f:close()
    end)
    if not ok then return nil end
    local savedSc = tonumber(data.scene)
    local savedAt = tonumber(data.savedAt) or 0
    local nowS = NowSec()
    if savedSc == nil or savedSc ~= sc then return nil end
    if savedAt <= 0 or nowS <= 0 or nowS < savedAt or (nowS - savedAt) > 3600 then
        return nil
    end
    return data
end

local function LogQ3State(ui, g, m, boxInfo, btnClicked, reason)
    if not ui then ui = U() end
    local mapName = (ui and ui.SceneName) and CleanLogVal(ui.SceneName(), 48) or ""
    local srv = (ui and ui.GetScene) and ui.GetScene() or -1
    local cid, cst = ReadClientMapId()
    local cliStr = (cst == "OK" and cid ~= nil) and tostring(cid) or tostring(cst or "n/a")
    local px, py = 0, 0
    if ui and ui.GetPos then
        local x0, y0 = ui.GetPos()
        px = math.floor((tonumber(x0) or 0) + 0.5)
        py = math.floor((tonumber(y0) or 0) + 0.5)
    end
    local bossNm = (g and g.bossName and g.bossName ~= "") and CleanLogVal(g.bossName, 32) or "-"
    local bossHp = (g and g.bossHpRawText and g.bossHpRawText ~= "") and tostring(g.bossHpRawText) or "-"
    local entryQ3 = (g and g.entryQ3) and tostring(g.entryQ3) or "-"
    local curQ3 = MissionState(m)
    local boxNm = (boxInfo and boxInfo.envName) and tostring(boxInfo.envName) or "-"
    local boxTxt = (boxInfo and boxInfo.text and boxInfo.text ~= "") and CleanLogVal(boxInfo.text, 80) or "-"
    local btn = (btnClicked and btnClicked ~= "") and tostring(btnClicked) or "-"
    local lydo = tostring(reason or "-")
    local raw = "map=" .. mapName
        .. " srv=" .. tostring(srv)
        .. " cli=" .. cliStr
        .. " pos=(" .. tostring(px) .. "," .. tostring(py) .. ")"
        .. " boss=" .. bossNm .. ":" .. bossHp
        .. " q3=" .. entryQ3 .. "->" .. curQ3
        .. " box=" .. boxNm
        .. " text=" .. boxTxt
        .. " btn=" .. btn
        .. " lydo=" .. lydo
    Log("Q3-01 ", raw)
end

local function RefreshQ3LeavingLease()
    if not KL3DUI then return end
    local nowS = NowSec()
    if nowS > 0 then
        KL3DUI._q3LeavingSetAt = nowS
        KL3DUI._q3LeavingUntil = nowS + 5
    end
end

local function EnterLeaving(g, ui)
    if not g.savedPause then
        local wasTrain = false
        if ui and type(ui.AutoTrainActive) == "function" then
            local okT, vT = pcall(ui.AutoTrainActive)
            if okT and vT == true then wasTrain = true end
        end
        g.savedPause = { autoTrain = wasTrain }
        if KL3DUI then KL3DUI._q3RestoreTrain = wasTrain or nil end
    end
    RefreshQ3LeavingLease()
    if ui and type(ui.SetAutoTrain) == "function" then
        pcall(ui.SetAutoTrain, false)
    end
end

local function LeaveCleanup(g, ui)
    if not ui then ui = U() end
    if KL3DUI then
        KL3DUI._q3LeavingUntil = nil
        KL3DUI._q3LeavingSetAt = nil
    end
    local needRestore = false
    if g and g.savedPause then
        if g.savedPause.autoTrain then needRestore = true end
        g.savedPause = nil
    end
    if KL3DUI and KL3DUI._q3RestoreTrain then
        needRestore = true
        KL3DUI._q3RestoreTrain = nil
    end
    if g then g.leaving = nil end
    if needRestore and ui and type(ui.SetAutoTrain) == "function" then
        local dead = false
        if type(ui.IsDead) == "function" then
            local okD, d = pcall(ui.IsDead)
            if okD and d == true then dead = true end
        end
        if not dead then
            pcall(ui.SetAutoTrain, true)
        end
    end
end

ModQ12.RestoreQ3LeavePause = function()
    LeaveCleanup(ModQ12.Gate, U())
end

local function EnsureGateScene(sc, m)
    ModQ12.Gate = ModQ12.Gate or {}
    local g = ModQ12.Gate
    if g.scene ~= sc then
        local keepPause = nil
        if g.savedPause then
            local ui0 = U()
            local dead0 = false
            if ui0 and type(ui0.IsDead) == "function" then
                local okD, d = pcall(ui0.IsDead)
                if okD and d == true then dead0 = true end
            end
            if dead0 then
                keepPause = g.savedPause
            else
                LeaveCleanup(g, ui0)
            end
        end
        g.scene = sc
        g.bossSid = nil
        g.bossName = nil
        g.bossX = nil
        g.bossY = nil
        g.bossSeen = false
        g.bossAliveNow = false
        g.bossHpRawText = "-"
        g.bossZeroSid = nil
        g.bossZeroSince = nil
        g.bossDeadAt = nil
        g.bossDeadSrc = nil
        g.bossDeadLogged = nil
        g.mobDiag = nil
        g.noRawHpLogged = nil
        g.leaving = nil
        g.wasDead = nil
        g.savedPause = keepPause
        g.waitGateAt = nil
        g.lastKey = nil
        g.lastClickAt = 0
        g.envFuncsLogged = {}
        local saved = LoadQ3Persist(sc)
        if saved and saved.entryQ3 and saved.entryQ3 ~= "" then
            g.entryQ3 = saved.entryQ3
            g.bossSeen = (saved.bossSeen == "1")
            if saved.bossDead == "1" then
                if g.entryQ3 == "DANG_LAM" and m ~= nil and (not m.done) then
                    g.bossSeen = false
                    g.bossDeadAt = nil
                    g.bossDeadSrc = nil
                    g.bossDeadLogged = nil
                    SaveQ3Persist(g)
                    LogQ3State(U(), g, m, nil, nil, "KHOI_PHUC_BO_DAU_CHET_CU")
                else
                    local dt = tonumber(saved.bossDeadAt) or NowSec()
                    g.bossDeadAt = dt > 0 and dt or NowSec()
                    g.bossDeadSrc = (saved.bossDeadSrc and saved.bossDeadSrc ~= "") and saved.bossDeadSrc or "RELOAD"
                    g.bossDeadLogged = true
                    LogQ3State(U(), g, m, nil, nil, "VAO_MAP_KHOI_PHUC")
                end
            else
                LogQ3State(U(), g, m, nil, nil, "VAO_MAP_KHOI_PHUC")
            end
        else
            g.entryQ3 = MissionState(m)
            SaveQ3Persist(g)
            LogQ3State(U(), g, m, nil, nil, "VAO_MAP_MOI")
        end
    end
    return g
end

local function ListMobsForQ3()
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, s = pcall(KL3D_ListMobs)
    if not ok or type(s) ~= "string" then return nil end
    local out = {}
    for sid, x2, y2, hp, flag, nm in string.gfind(s, "(%-?%d+),([%d%.%-]+),([%d%.%-]+),(%-?%d+),(%-?%d+),([^;]*)") do
        if nm ~= "" then
            table.insert(out, {
                sid = tonumber(sid),
                x = tonumber(x2) or 0,
                y = tonumber(y2) or 0,
                hp = tonumber(hp) or -1,
                flag = tonumber(flag) or 0,
                name = nm,
            })
        end
    end
    return out
end

local function IsQ3BossName(nm)
    if not nm or nm == "" then return false end
    return TrimStr(StripAccent(nm)) == ModQ12.Q3_BOSS_NAME
end

local function ReadMobHpRaw(sid)
    if type(KL3D_MobHpRaw) ~= "function" then
        return nil, -1, "CORE_CU"
    end
    local ok, hpStr, deadStr, stStr = pcall(KL3D_MobHpRaw, tostring(sid))
    if not ok then
        return nil, -1, "PCALL_ERR"
    end
    return tonumber(hpStr), tonumber(deadStr) or -1, tostring(stStr or "")
end

local function MarkBossDead(g, src, ui, m, deadAt)
    if g.bossDeadAt == nil then
        local dt = tonumber(deadAt)
        g.bossDeadAt = (dt and dt > 0) and dt or NowSec()
        g.bossDeadSrc = src
        SaveQ3Persist(g)
    end
    if not g.bossDeadLogged then
        g.bossDeadLogged = true
        LogQ3State(ui, g, m, nil, nil, "BOSS_CHET_" .. tostring(g.bossDeadSrc or src))
    end
end

local function UpdateBossState(g, sc, m)
    local ui = U()
    g.bossAliveNow = false
    local mobs = ListMobsForQ3()
    if not g.mobDiag and mobs and table.getn(mobs) > 0 then
        g.mobDiag = true
        local seen = {}
        local names = {}
        for i = 1, table.getn(mobs) do
            local nm = mobs[i].name
            if nm and nm ~= "" and not seen[nm] then
                seen[nm] = true
                table.insert(names, nm)
                if table.getn(names) >= 15 then break end
            end
        end
        local txt = table.concat(names, ", ")
        if string.len(txt) > 400 then
            txt = string.sub(txt, 1, 400)
        end
        Log("Q3 chẩn đoán mob (srv=" .. tostring(sc) .. "): ", txt)
    end
    local found = nil
    if mobs then
        if g.bossSid ~= nil then
            for i = 1, table.getn(mobs) do
                if mobs[i].sid == g.bossSid and IsQ3BossName(mobs[i].name) then
                    found = mobs[i]
                    break
                end
            end
        end
        if not found then
            for i = 1, table.getn(mobs) do
                if IsQ3BossName(mobs[i].name) then
                    found = mobs[i]
                    break
                end
            end
        end
    end
    if found then
        if g.bossZeroSid ~= nil and g.bossZeroSid ~= found.sid then
            g.bossZeroSid = nil
            g.bossZeroSince = nil
        end
        g.bossSid = found.sid
        g.bossName = found.name
        g.bossX = found.x
        g.bossY = found.y
        local newlySeen = not g.bossSeen
        g.bossSeen = true
        local rawHp, rawDead, rawSt = ReadMobHpRaw(found.sid)
        if rawSt == "OK" and rawHp ~= nil then
            g.bossHpRawText = tostring(rawHp)
            if newlySeen then
                SaveQ3Persist(g)
                LogQ3State(ui, g, m, nil, nil, "THAY_BOSS")
            end
            if rawHp > 0 then
                g.bossAliveNow = true
                g.bossZeroSid = nil
                g.bossZeroSince = nil
                if g.bossDeadAt ~= nil and g.bossDeadSrc == "CORE_RAW0" then
                    g.bossDeadAt = nil
                    g.bossDeadSrc = nil
                    g.bossDeadLogged = nil
                    LeaveCleanup(g, ui)
                    if ModQ12.State then ModQ12.State.q3pb = nil end
                    SaveQ3Persist(g)
                    LogQ3State(ui, g, m, nil, nil, "BOSS_CON_SONG_BO_DAU_CHET")
                end
            elseif rawDead == 1 and rawHp == 0 then
                local nowS = NowSec()
                if g.bossZeroSid == found.sid and g.bossZeroSince ~= nil and nowS > 0 and nowS >= g.bossZeroSince then
                    if (nowS - g.bossZeroSince) >= 2 then
                        MarkBossDead(g, "CORE_RAW0", ui, m, g.bossZeroSince)
                    end
                else
                    g.bossZeroSid = found.sid
                    g.bossZeroSince = nowS
                end
            else
                g.bossZeroSid = nil
                g.bossZeroSince = nil
            end
        else
            g.bossZeroSid = nil
            g.bossZeroSince = nil
            g.bossHpRawText = "old:" .. tostring(found.hp) .. "(" .. tostring(rawSt) .. ")"
            if newlySeen then
                SaveQ3Persist(g)
                LogQ3State(ui, g, m, nil, nil, "THAY_BOSS")
            end
            if rawSt == "CORE_CU" and not g.noRawHpLogged then
                g.noRawHpLogged = true
                Log("Q3 Core chưa có KL3D_MobHpRaw, không dùng máu làm tròn để xác nhận boss chết.")
            end
            if found.hp ~= nil and found.hp > 0 then
                g.bossAliveNow = true
            end
        end
    else
        g.bossZeroSid = nil
        g.bossZeroSince = nil
    end
    if g.bossDeadAt == nil and (not g.bossAliveNow) and g.entryQ3 == "DANG_LAM" and m and m.done then
        MarkBossDead(g, "SO_Q", ui, m)
    end
    return (g.bossDeadAt ~= nil) and (not g.bossAliveNow)
end

local function IsBoxVisible(env)
    if type(env) ~= "table" or not env.this then return false end
    local ok, vis = pcall(function() return env.this:IsVisible() end)
    return ok and (vis == true or vis == 1)
end

local function EnvBaseName(envName)
    return (string.gsub(tostring(envName or ""), "_Env$", ""))
end

local function ReadBoxText(envName, env)
    if type(env) ~= "table" then return "" end
    local base = EnvBaseName(envName)
    local cands = { base .. "_Text", base .. "_Info", base .. "_Content", "MessageBox_Self_Text" }
    for i = 1, table.getn(cands) do
        local w = env[cands[i]]
        if w ~= nil then
            local okT, t = pcall(function() return w:GetText() end)
            if okT and type(t) == "string" and TrimStr(t) ~= "" then
                return t
            end
        end
    end
    local foundTxt = ""
    pcall(function()
        for k, v in pairs(env) do
            if type(k) == "string" and v ~= nil then
                local lk = string.lower(k)
                if string.find(lk, "text", 1, true) ~= nil or string.find(lk, "info", 1, true) ~= nil then
                    local okT, t = pcall(function() return v:GetText() end)
                    if okT and type(t) == "string" and TrimStr(t) ~= "" then
                        foundTxt = t
                        break
                    end
                end
            end
        end
    end)
    return foundTxt
end

local function MatchesLeaveFbText(txt)
    if not txt or txt == "" then return false end
    local s = string.gsub(tostring(txt), "#[cC]%x%x%x%x%x%x", " ")
    s = string.gsub(s, "#[rR]", " ")
    s = string.gsub(s, "[" .. string.char(9, 10, 13) .. "]", " ")
    s = string.gsub(s, "%s+", " ")
    local low = StripAccent(s)
    if string.find(low, "roi khoi phu ban", 1, true) ~= nil then return true end
    if string.find(low, "roi khoi pho ban", 1, true) ~= nil then return true end
    return false
end

local function FindExitBox()
    local firstVis = nil
    for i = 1, table.getn(EXIT_BOX_ENVS) do
        local envName = EXIT_BOX_ENVS[i]
        local env = _G[envName]
        if IsBoxVisible(env) then
            local txt = ReadBoxText(envName, env)
            local info = {
                envName = envName,
                env = env,
                text = txt,
                isExit = MatchesLeaveFbText(txt),
            }
            if info.isExit then
                return info
            end
            if not firstVis then
                firstVis = info
            end
        end
    end
    return firstVis
end

local function LogEnvFunctionsOnce(g, envName, env)
    if not g or type(env) ~= "table" then return end
    if not g.envFuncsLogged then g.envFuncsLogged = {} end
    if g.envFuncsLogged[envName] then return end
    g.envFuncsLogged[envName] = true
    local fns = {}
    pcall(function()
        for k, v in pairs(env) do
            if type(v) == "function" then
                table.insert(fns, tostring(k))
            end
        end
    end)
    table.sort(fns)
    local line = table.concat(fns, ", ")
    if string.len(line) > 400 then line = string.sub(line, 1, 400) end
    Log("Q3 danh sách hàm trong " .. tostring(envName) .. ": ", line)
end

local function ClickBoxCancel(envName, env)
    if type(env) ~= "table" then return "NO_ENV" end
    local base = EnvBaseName(envName)
    local cands = {
        base .. "_Cancel_Clicked",
        base .. "_Cancel_Click",
        base .. "_Close_Clicked",
        base .. "_Close_Click",
        base .. "_No_Clicked",
        base .. "_No_Click",
        base .. "_Refuse_Clicked",
        base .. "_OnClose",
    }
    local chosenName, chosenFn = nil, nil
    for i = 1, table.getn(cands) do
        local nm = cands[i]
        if type(env[nm]) == "function" then
            chosenName = nm
            chosenFn = env[nm]
            break
        end
    end
    if not chosenFn then
        pcall(function()
            for k, v in pairs(env) do
                if type(k) == "string" and type(v) == "function" then
                    local lk = string.lower(k)
                    local isBad = (string.find(lk, "ok", 1, true) ~= nil)
                        or (string.find(lk, "accept", 1, true) ~= nil)
                        or (string.find(lk, "confirm", 1, true) ~= nil)
                        or (string.find(lk, "yes", 1, true) ~= nil)
                    if not isBad and (
                        string.find(lk, "cancel", 1, true) ~= nil
                        or string.find(lk, "close", 1, true) ~= nil
                        or string.find(lk, "refuse", 1, true) ~= nil
                    ) then
                        chosenName = k
                        chosenFn = v
                        break
                    end
                end
            end
        end)
    end
    if chosenFn then
        pcall(chosenFn)
        local stillVis = IsBoxVisible(env)
        return tostring(chosenName) .. (stillVis and "(CON_HIEN)" or "(DA_DONG)")
    end
    if env.this then
        pcall(function() env.this:Hide() end)
        local stillVis = IsBoxVisible(env)
        return "HIDE_FALLBACK" .. (stillVis and "(CON_HIEN)" or "(DA_DONG)")
    end
    return "KHONG_CO_HAM_HUY"
end

local function ClickBoxOk(envName, env)
    if type(env) ~= "table" then return "NO_ENV", false end
    local base = EnvBaseName(envName)
    local cands = {
        base .. "_OK_Clicked",
        base .. "_OK_Click",
        base .. "_Ok_Clicked",
        base .. "_Confirm_Clicked",
    }
    local chosenName, chosenFn = nil, nil
    for i = 1, table.getn(cands) do
        local nm = cands[i]
        if type(env[nm]) == "function" then
            chosenName = nm
            chosenFn = env[nm]
            break
        end
    end
    if not chosenFn and envName == "MessageBox_Self_Env" and type(_G["MessageBox_Self_OK_Clicked"]) == "function" then
        chosenName = "MessageBox_Self_OK_Clicked"
        chosenFn = _G["MessageBox_Self_OK_Clicked"]
    end
    if not chosenFn then
        return "KHONG_THAY_OK", false
    end
    pcall(chosenFn)
    local stillVis = IsBoxVisible(env)
    return tostring(chosenName) .. (stillVis and "(CON_HIEN)" or "(DA_DONG)"), true
end

local function ExitConfirmGateInner()
    local ui = U()
    if not C.Q3 then
        if (ModQ12.Gate and (ModQ12.Gate.savedPause or ModQ12.Gate.leaving)) or (KL3DUI and KL3DUI._q3LeavingUntil) then
            LeaveCleanup(ModQ12.Gate, ui)
        end
        return true, "Q3_TAT"
    end
    ModQ12.Gate = ModQ12.Gate or {}
    local g = ModQ12.Gate
    if not IsInQ3Map(ui) then
        if g.scene ~= nil then
            LeaveCleanup(g, ui)
            ClearQ3Persist()
            LogQ3State(ui, g, FindMissionFor(Q.ReadMissions(), "Q3"), nil, nil, "DA_SANG_MAP_KHAC")
            ModQ12.Gate = {}
        end
        return true, "NGOAI_PB"
    end
    local sc = (ui and ui.GetScene) and ui.GetScene() or -1
    local m = FindMissionFor(Q.ReadMissions(), "Q3")
    g = EnsureGateScene(sc, m)

    if ui and ui.IsDead and ui.IsDead() then
        g.wasDead = true
        g.waitGateAt = nil
        if KL3DUI then
            KL3DUI._q3LeavingUntil = nil
            KL3DUI._q3LeavingSetAt = nil
        end
        if g.lastKey ~= "CHET" then
            g.lastKey = "CHET"
            LogQ3State(ui, g, m, nil, nil, "NHAN_VAT_CHET_TAM_DUNG")
        end
        return false, "CHET"
    end

    local bossDeadOk = UpdateBossState(g, sc, m)
    local box = FindExitBox()
    if not box then
        g.waitGateAt = nil
        return false, "TRONG_Q3_KHONG_BANG"
    end

    LogEnvFunctionsOnce(g, box.envName, box.env)

    if box.text == "" then
        g.waitGateAt = nil
        if g.lastKey ~= "KHONG_DOC_DUOC_CHU" then
            g.lastKey = "KHONG_DOC_DUOC_CHU"
            LogQ3State(ui, g, m, box, "KHONG_BAM", "KHONG_DOC_DUOC_CHU_BANG")
        end
        return false, "KHONG_DOC_DUOC_CHU"
    end

    if not box.isExit then
        g.waitGateAt = nil
        local bKey = "BANG_KHAC:" .. CleanLogVal(box.text, 32)
        if g.lastKey ~= bKey then
            g.lastKey = bKey
            LogQ3State(ui, g, m, box, "KHONG_BAM", "BANG_KHONG_PHAI_ROI_PB")
        end
        return false, "BANG_KHAC"
    end

    local nearGate = false
    if ui and ui.GetPos and ui.Dist then
        local px, py = ui.GetPos()
        if px ~= nil and py ~= nil and ui.Dist(px, py, 10, 21) <= 3 then
            nearGate = true
        end
    end

    local nowS = NowSec()
    if bossDeadOk and g.leaving == true and nearGate then
        g.waitGateAt = nil
        if not g.lastClickAt or nowS < g.lastClickAt or (nowS - g.lastClickAt) >= 1 then
            g.lastClickAt = nowS
            local btnRes = ClickBoxOk(box.envName, box.env)
            g.lastKey = "DUYET"
            LogQ3State(ui, g, m, box, btnRes, "DUYET_RA_PB")
        end
        return false, "DA_DUYET_Q3"
    end

    if bossDeadOk and g.leaving == true and (not nearGate) then
        if g.waitGateAt == nil or nowS < g.waitGateAt then
            g.waitGateAt = nowS
        end
        if (nowS - g.waitGateAt) <= 6 then
            if g.lastKey ~= "CHO_TOI_CONG" then
                g.lastKey = "CHO_TOI_CONG"
                LogQ3State(ui, g, m, box, "KHONG_BAM", "CHO_TOI_CONG")
            end
            return false, "CHO_TOI_CONG"
        end
        g.waitGateAt = nil
    else
        g.waitGateAt = nil
    end

    local why = "CHUA_GIET_BOSS"
    if g.bossAliveNow then
        why = "BOSS_CON_MAU"
    elseif not bossDeadOk then
        why = "CHUA_GIET_BOSS"
    elseif g.leaving ~= true then
        why = "DANG_CHO_NHAT"
    elseif not nearGate then
        why = "XA_CONG"
    end

    local btnRes = ClickBoxCancel(box.envName, box.env)
    if g.lastKey ~= ("HUY:" .. why) then
        g.lastKey = "HUY:" .. why
        LogQ3State(ui, g, m, box, btnRes, "HUY_" .. why)
    end
    return false, why
end

function ModQ12.ExitConfirmGate()
    local ok, allow, reason = pcall(ExitConfirmGateInner)
    if not ok then
        ModQ12.Gate = ModQ12.Gate or {}
        if ModQ12.Gate.savedPause or ModQ12.Gate.leaving or (KL3DUI and KL3DUI._q3LeavingUntil) then
            LeaveCleanup(ModQ12.Gate, U())
        end
        if not ModQ12.Gate.errLogged then
            ModQ12.Gate.errLogged = true
            Log("Q3 duyệt ra: lỗi cổng chặn (" .. tostring(allow) .. "), không Duyệt.")
        end
        return false, "LOI"
    end
    return allow, reason
end

-- LOGIC-01 (L4): Tự bấm đồng ý chuyển cảnh (thay DoConfirm không tồn tại ở toàn cục).
local SCENE_ALLOW_RAW = {
    "chuyển cảnh", "truyền tống", "dịch chuyển đến", "di chuyển đến",
    "vào phụ bản", "vào phó bản", "triệu tập",
}
local SCENE_DENY_RAW = {
    "hủy", "huỷ", "xóa", "xoá", "bán", "mua", "phí",
    "nguyên bảo", "vứt", "rời đội", "giao dịch", "bang",
}
local SCENE_ALLOW_KEYS = nil
local SCENE_DENY_KEYS = nil

local function BuildSceneKeys(ui, rawList)
    local out = {}
    for i = 1, table.getn(rawList) do
        local w = rawList[i]
        if ui and ui.ToGame and ui.GL then
            table.insert(out, ui.GL(ui.ToGame(w)))
        else
            table.insert(out, string.lower(w))
        end
    end
    return out
end

local function NormalizeSceneBoxText(ui, txt)
    local s = string.gsub(tostring(txt or ""), "#[cC]%x%x%x%x%x%x", " ")
    s = string.gsub(s, "#[rR]", " ")
    s = string.gsub(s, "[" .. string.char(9, 10, 13) .. "]", " ")
    s = string.gsub(s, "%s+", " ")
    s = TrimStr(s)
    if ui and ui.GL then return ui.GL(s) end
    return string.lower(s)
end

local function ContainsAnySceneKey(low, keys)
    for i = 1, table.getn(keys) do
        if string.find(low, keys[i], 1, true) ~= nil then return true end
    end
    return false
end

function ModQ12.AutoConfirmScene()
    local ui = U()
    if IsInQ3Map(ui) then return false, "Q3_MAP" end
    local allowGate = ModQ12.ExitConfirmGate()
    if allowGate == false then return false, "GATE_BLOCK" end

    if ui and ui.ToGame and ui.GL then
        if not SCENE_ALLOW_KEYS then SCENE_ALLOW_KEYS = BuildSceneKeys(ui, SCENE_ALLOW_RAW) end
        if not SCENE_DENY_KEYS then SCENE_DENY_KEYS = BuildSceneKeys(ui, SCENE_DENY_RAW) end
    end
    local allowKeys = SCENE_ALLOW_KEYS or BuildSceneKeys(ui, SCENE_ALLOW_RAW)
    local denyKeys = SCENE_DENY_KEYS or BuildSceneKeys(ui, SCENE_DENY_RAW)

    for i = 1, table.getn(EXIT_BOX_ENVS) do
        local envName = EXIT_BOX_ENVS[i]
        local env = _G[envName]
        if IsBoxVisible(env) then
            local txt = ReadBoxText(envName, env)
            if txt ~= "" then
                local low = NormalizeSceneBoxText(ui, txt)
                if ContainsAnySceneKey(low, denyKeys) then
                    return false, "TU_CHOI"
                end
                if ContainsAnySceneKey(low, allowKeys) then
                    local btnRes, clicked = ClickBoxOk(envName, env)
                    return clicked, btnRes
                end
                ModQ12._sceneUnknownLogged = ModQ12._sceneUnknownLogged or {}
                local snippet = CleanLogVal(txt, 80)
                if snippet ~= "" and not ModQ12._sceneUnknownLogged[snippet] then
                    ModQ12._sceneUnknownLogged[snippet] = true
                    Log("Tự đồng ý chuyển cảnh: bỏ qua bảng lạ (" .. tostring(envName) .. "): ", snippet)
                end
                return false, "BANG_LA"
            end
        end
    end
    return false, "KHONG_BANG"
end

local function IsGameTrue(v)
    return v == true or v == 1
end

local function IsPlayerInTeamFollow()
    local ok, v = pcall(function()
        if Player ~= nil and type(Player.InTeamFollowMode) == "function" then
            return Player:InTeamFollowMode()
        end
        return false
    end)
    return ok and IsGameTrue(v)
end

local function GetPlayerIsLeader()
    local ok, hasFn, val = pcall(function()
        if Player ~= nil and type(Player.IsLeader) == "function" then
            return true, Player:IsLeader()
        end
        return false, nil
    end)
    if not ok or hasFn ~= true then
        return nil
    end
    return IsGameTrue(val)
end

local function CallPlayerStopFollow()
    local ok, called = pcall(function()
        if Player ~= nil and type(Player.StopFollow) == "function" then
            Player:StopFollow()
            return true
        end
        return false
    end)
    return ok and called == true
end

local function MoveInQ3(pb, tx, ty, sc, nowMs)
    if pb.moveAt and nowMs >= pb.moveAt and (nowMs - pb.moveAt) < 2500 then
        return
    end
    pb.moveAt = nowMs
    if type(AutoRunToTarget) == "function" then
        pcall(AutoRunToTarget, tx, ty)
    elseif GAutoAdapter and type(GAutoAdapter.MoveTo) == "function" then
        pcall(GAutoAdapter.MoveTo, tx, ty, sc, nowMs, 1)
    end
end

local function StopQ3Only(st, g, ui, m, why)
    LeaveCleanup(g, ui)
    st.q3pb = nil
    C.Q3 = false
    LogQ3State(ui, g, m, nil, nil, "DUNG_RIENG_Q3_" .. tostring(why))
    return "Q12_Q3_KHONG_RA_DUOC"
end

local function StepQ3RaPhoBan(st, nowMs)
    local ui = U()
    if not C.Q3 then
        if (ModQ12.Gate and (ModQ12.Gate.savedPause or ModQ12.Gate.leaving)) or (KL3DUI and KL3DUI._q3LeavingUntil) then
            LeaveCleanup(ModQ12.Gate, ui)
        end
        st.q3pb = nil
        return nil
    end
    if not IsInQ3Map(ui) then
        return nil
    end
    local sc = ui.GetScene()
    local m = FindMissionFor(Q.ReadMissions(), "Q3")
    local g = EnsureGateScene(sc, m)

    if ui.IsDead and ui.IsDead() then
        g.wasDead = true
        g.waitGateAt = nil
        if KL3DUI then
            KL3DUI._q3LeavingUntil = nil
            KL3DUI._q3LeavingSetAt = nil
        end
        return "Q12_Q3_PB_CHET"
    end

    local bossDeadOk = UpdateBossState(g, sc, m)
    if not bossDeadOk then
        if g.leaving or st.q3pb or g.savedPause then
            LeaveCleanup(g, ui)
            st.q3pb = nil
        end
        return nil
    end

    local pb = st.q3pb
    if not pb then
        pb = {
            at = nowMs,
            phase = "CHO_NHAT",
            raAt = nil,
            arriveAt = nil,
            fails = 0,
            nudge = false,
            nudgeAt = nil,
            moveAt = nil,
            followStopped = false,
            followCheckAt = nil,
            followStartDist = nil,
        }
        st.q3pb = pb
        LogQ3State(ui, g, m, nil, nil, "BAT_DAU_CHO_NHAT")
    end

    if g.wasDead then
        g.wasDead = nil
        if pb.phase == "CHO_NHAT" then
            pb.at = nowMs
            g.bossDeadAt = NowSec()
        elseif pb.phase == "RA" then
            pb.raAt = nowMs
            pb.arriveAt = nil
            pb.nudgeAt = nil
            pb.moveAt = nil
            pb.followCheckAt = nil
            pb.followStartDist = nil
            EnterLeaving(g, ui)
        end
        LogQ3State(ui, g, m, nil, nil, "HOI_SINH_TINH_LAI_GIO")
    end

    if pb.phase == "CHO_NHAT" then
        g.leaving = false
        if not pb.at or nowMs < pb.at then pb.at = nowMs end
        local bagFull = false
        if type(ui.BagUsage) == "function" then
            local okB, used, maxSlot = pcall(ui.BagUsage)
            if okB and tonumber(maxSlot) and tonumber(maxSlot) > 0 and (tonumber(used) or 0) >= tonumber(maxSlot) then
                bagFull = true
            end
        end
        local elS = 0
        local nowS = NowSec()
        if g.bossDeadAt and g.bossDeadAt > 0 and nowS > 0 then
            elS = nowS - g.bossDeadAt
            if elS < 0 then
                g.bossDeadAt = nowS
                elS = 0
            end
        else
            elS = (nowMs - pb.at) / 1000
        end
        local lootBusy = false
        if type(ui.LootOpen) == "function" then
            local okL, lo = pcall(ui.LootOpen)
            if okL and lo == true then lootBusy = true end
        end
        if (not lootBusy) and ui._lootBusyUntil and nowMs < ui._lootBusyUntil and (ui._lootBusyUntil - nowMs) <= 10000 then
            lootBusy = true
        end

        local doneWait = bagFull or (elS >= 8) or (elS >= 5 and not lootBusy)
        if not doneWait then
            return (elS < 5) and "Q12_Q3_PB_CHO_5S" or "Q12_Q3_PB_CHO_NHAT"
        end

        pb.phase = "RA"
        pb.raAt = nowMs
        pb.arriveAt = nil
        pb.nudge = false
        pb.nudgeAt = nil
        pb.moveAt = nil
        pb.followStopped = false
        pb.followCheckAt = nil
        pb.followStartDist = nil
        EnterLeaving(g, ui)
        g.leaving = true
        local px0, py0 = 0, 0
        if ui.GetPos then px0, py0 = ui.GetPos() end
        local inZone0 = (px0 >= 8 and px0 <= 13 and py0 >= 19 and py0 <= 24)
        local box0 = FindExitBox()
        if inZone0 and (not box0 or not box0.isExit) then
            pb.nudge = true
            pb.nudgeAt = nowMs
        end
        local startReason = bagFull and "TUI_DAY_BO_QUA_NHAT_DI_RA" or (elS >= 8 and "HET_8S_NHAT_DI_RA" or "XONG_NHAT_DI_RA")
        if pb.nudge then startReason = startReason .. "_BUOC_RA_VUNG_CONG" end
        LogQ3State(ui, g, m, box0, nil, startReason)
    end

    g.leaving = true
    EnterLeaving(g, ui)
    if not pb.raAt or nowMs < pb.raAt then pb.raAt = nowMs end
    if (nowMs - pb.raAt) >= 120000 then
        return StopQ3Only(st, g, ui, m, "QUA_2_PHUT")
    end

    local px, py = 0, 0
    if ui.GetPos then px, py = ui.GetPos() end
    local inPortalZone = (px >= 8 and px <= 13 and py >= 19 and py <= 24)
    local distGate = ui.Dist and ui.Dist(px, py, 10, 21) or 999

    if (not pb.followStopped) and (not pb.nudge) and distGate > 3.0 then
        if IsPlayerInTeamFollow() then
            if pb.followCheckAt == nil or nowMs < pb.followCheckAt or pb.followStartDist == nil then
                pb.followCheckAt = nowMs
                pb.followStartDist = distGate
            elseif (pb.followStartDist - distGate) >= 2.0 then
                pb.followCheckAt = nowMs
                pb.followStartDist = distGate
            elseif (nowMs - pb.followCheckAt) >= 8000 then
                local isLeader = GetPlayerIsLeader()
                if isLeader == false then
                    pb.followStopped = true
                    if CallPlayerStopFollow() then
                        pb.moveAt = nil
                        LogQ3State(ui, g, m, nil, "StopFollow", "BO_THEO_DOI")
                    end
                else
                    pb.followStopped = true
                end
            end
        else
            pb.followCheckAt = nil
            pb.followStartDist = nil
        end
    else
        pb.followCheckAt = nil
        pb.followStartDist = nil
    end

    if pb.nudge then
        if pb.nudgeAt == nil or nowMs < pb.nudgeAt then pb.nudgeAt = nowMs end
        local distNudge = ui.Dist and ui.Dist(px, py, 11, 28) or 999
        local nudgeTimeout = (nowMs - pb.nudgeAt) >= 5000
        if distNudge <= 2.5 or ((not inPortalZone) and distGate >= 4.5) or nudgeTimeout then
            pb.nudge = false
            pb.nudgeAt = nil
            pb.arriveAt = nil
            pb.moveAt = nil
            LogQ3State(ui, g, m, nil, nil, nudgeTimeout and "BUOC_RA_HET_5S_VAO_LAI" or "BUOC_RA_XONG_VAO_LAI")
        else
            MoveInQ3(pb, 11, 28, sc, nowMs)
            return "Q12_Q3_PB_BUOC_RA"
        end
    end

    if distGate <= 2.5 or (inPortalZone and distGate <= 3.0) then
        pcall(ModQ12.ExitConfirmGate)
        if pb.arriveAt == nil or nowMs < pb.arriveAt then
            pb.arriveAt = nowMs
        elseif (nowMs - pb.arriveAt) >= 8000 then
            pb.fails = (pb.fails or 0) + 1
            pb.arriveAt = nil
            if pb.fails >= 3 then
                return StopQ3Only(st, g, ui, m, "HET_3_LAN_CONG")
            end
            pb.nudge = true
            pb.nudgeAt = nowMs
            pb.moveAt = nil
            LogQ3State(ui, g, m, FindExitBox(), nil, "THU_LAI_CONG_" .. tostring(pb.fails) .. "_3")
        end
    else
        pb.arriveAt = nil
        MoveInQ3(pb, 10, 21, sc, nowMs)
    end

    return "Q12_Q3_PB_RA"
end

-- ---------------------------------------------------------------------------
-- Vòng chạy mới Q12-02: chỉ kiểm tra trạng thái, trả Q và nhận Q tại Tô Châu
-- ---------------------------------------------------------------------------
local function StepNhanTra(nowMs)
    if not C.Q1 and not C.Q2 and not C.Q3 then return "Q12_OFF" end
    local st = ModQ12.State
    local ui = U()
    nowMs = tonumber(nowMs) or 0

    if GAutoAdapter and GAutoAdapter.Config then
        GAutoAdapter.Config.RideDist = 0
    end

    -- B0. Vị trí: không ở Tô Châu hoặc đang trong phó bản => không làm gì, không bật đánh
    local sc = ui.GetScene()
    local inQ3 = IsInQ3Map(ui)
    local inToChau = (not inQ3) and Q.InScene(1)
    if not inToChau then
        st.q = nil st.pending = nil st.activeOp = nil
        if inQ3 then
            if C.Q3 and st.q3diagScene ~= sc then
                st.q3diagScene = sc
                local q3m = FindMissionFor(Q.ReadMissions(), "Q3")
                local q3st = MissionState(q3m)
                local cid, cst = ReadClientMapId()
                Log("Q3 chẩn đoán: srv=" .. tostring(sc) .. ", cli=" .. tostring(cid or cst) .. ", Q3 trong sổ=" .. q3st)
            end
            local r = StepQ3RaPhoBan(st, nowMs)
            if r then
                st.nextCheckAt = 0
                return r
            end
            return SetIdleWait(st, "Q12_TRONG_PB_CHO", nowMs)
        end
        if st.q3pb ~= nil or (ModQ12.Gate and ModQ12.Gate.scene ~= nil) then
            LeaveCleanup(ModQ12.Gate, ui)
            ClearQ3Persist()
            LogQ3State(ui, ModQ12.Gate, FindMissionFor(Q.ReadMissions(), "Q3"), nil, nil, "RA_PB_XONG_MAP_KHAC")
            st.q3pb = nil
            ModQ12.Gate = {}
            st.nextCheckAt = 0
        end
        local known = false
        if KLMapGraph and KLMapGraph.Known then
            known = (KLMapGraph.Known[sc] == true)
        else
            known = (sc == 0 or sc == 1 or sc == 2)
        end
        local isPb = (not known) or sc == 79 or sc == 80 or sc == 81
        if isPb then
            return SetIdleWait(st, "Q12_TRONG_PB_CHO", nowMs)
        end
        return SetIdleWait(st, "Q12_KHONG_O_TO_CHAU_CHO", nowMs)
    end
    st.q3diagScene = nil
    if st.q3pb ~= nil or (ModQ12.Gate and ModQ12.Gate.scene ~= nil) then
        LeaveCleanup(ModQ12.Gate, ui)
        ClearQ3Persist()
        LogQ3State(ui, ModQ12.Gate, FindMissionFor(Q.ReadMissions(), "Q3"), nil, nil, "RA_PB_XONG_TO_CHAU")
        st.q3pb = nil
        ModQ12.Gate = {}
        st.nextCheckAt = 0
    end

    if not LOGGED_SO_Q then
        LOGGED_SO_Q = true
        local allM = Q.ReadMissions()
        local parts = {}
        for _, m in ipairs(allM) do
            local stTag = m.done and "XONG" or "-"
            table.insert(parts, tostring(m.id) .. ":" .. tostring(m.name or "") .. ":" .. stTag)
        end
        local line = parts[1] and table.concat(parts, " | ") or "(trong)"
        Q.Log("Q12 so Q: ", line)
    end

    -- Hàng đợi thao tác hội thoại đang chạy
    if Q.RunQueue(st, nowMs, "Q1/Q2/Q3 Tô Châu") then
        return "Q12_" .. tostring(st.qTag or "THAO_TAC")
    end

    -- Đang chờ xác nhận sau B2 (trả Q) hoặc B3 (nhận Q) trong tối đa 5 s
    if st.pending then
        local p = st.pending
        local missions = Q.ReadMissions()
        local tag = "Q12_" .. p.q .. "_"
        if p.kind == "TRA" then
            local m = nil
            if p.misId and p.misId > 0 then
                m = Q.ById(missions, p.misId)
            else
                for _, x in ipairs(missions) do
                    if x.name == p.misName then m = x break end
                end
            end
            if (not m) or (not m.done) then
                if (not ModQ12.IDS[p.q] or ModQ12.IDS[p.q] <= 0) and p.misId and p.misId > 0 then
                    ModQ12.IDS[p.q] = p.misId
                end
                st.rounds = (st.rounds or 0) + 1
                st.traRetry[p.q] = 0
                st.lastReturnedQ = p.q
                st.lastState[p.q] = m and MissionState(m) or "KHONG_CO"
                st.pending = nil
                st.nextCheckAt = 0
                if C.DemTra == true then
                    if p.q == "Q1" then C.Dem1 = (tonumber(C.Dem1) or 0) + 1
                    elseif p.q == "Q2" then C.Dem2 = (tonumber(C.Dem2) or 0) + 1
                    elseif p.q == "Q3" then C.Dem3 = (tonumber(C.Dem3) or 0) + 1
                    end
                end
                local sv = tonumber(C.SoVong) or 5
                if sv < 1 then sv = 1 end
                Log("đã trả " .. p.q .. " (" .. tostring(GetDem(p.q)) .. "/" .. tostring(sv) .. ", xong vòng " .. tostring(st.rounds) .. ").")
                return tag .. "DA_TRA"
            end
            if nowMs >= p.at and (nowMs - p.at) < 5000 then
                return tag .. "CHO_TRA"
            end
            local afterOpts = ui.NpcDialogOpen() and FormatOptionsDetail() or ""
            ui.NpcClose()
            st.traRetry[p.q] = (st.traRetry[p.q] or 0) + 1
            st.pending = nil
            Log("trả " .. p.q .. " chưa thành công (lần " .. st.traRetry[p.q] .. "/3). Các dòng: ",
                tostring(st.lastOpts or "") .. (afterOpts ~= "" and (" || hiện tại: " .. afterOpts) or ""))
            if st.traRetry[p.q] > 2 then
                return Stop("Q12_TRA_KHONG_DUOC_" .. p.q)
            end
            return tag .. "THU_LAI_TRA"
        elseif p.kind == "NHAN" then
            local newM = Q.NewMission(missions, p.before)
            if newM then
                if newM.id and newM.id > 0 then
                    for _, k in ipairs(ModQ12.ORDER) do
                        local srvK = ModQ12.SERVER[k]
                        if k ~= p.q and srvK and newM.id == srvK.script then
                            st.lastState[k] = MissionState(newM)
                            st.lastReturnedQ = nil
                            st.pending = nil
                            st.nextCheckAt = 0
                            Log("nhận nhầm " .. k .. " khi đang nhận " .. p.q .. " (id=" .. tostring(newM.id) .. ") ", newM.name)
                            return "Q12_" .. k .. "_NHAN_NHAM"
                        end
                    end
                    local srv = ModQ12.SERVER[p.q]
                    local srvId = srv and srv.script or nil
                    if srvId and newM.id ~= srvId and not st.diffIdLogged[p.q] then
                        st.diffIdLogged[p.q] = true
                        Q.Log("Q12: id so Q khac server: " .. p.q .. "=" .. tostring(newM.id))
                    end
                    ModQ12.IDS[p.q] = newM.id
                end
                st.lastState[p.q] = MissionState(newM)
                st.lastReturnedQ = nil
                st.missCount[p.q] = 0
                st.missLastAt[p.q] = nil
                st.retryAfter[p.q] = nil
                st.wait30pUntil[p.q] = nil
                st.pending = nil
                st.nextCheckAt = 0
                Log("đã nhận " .. p.q .. " (id=" .. tostring(newM.id) .. ") ", newM.name)
                return tag .. "DA_NHAN"
            end
            if nowMs >= p.at and (nowMs - p.at) < 5000 then
                return tag .. "CHO_NHAN"
            end
            local afterOpts = ui.NpcDialogOpen() and FormatOptionsDetail() or tostring(st.lastOptsAfter or "")
            ui.NpcClose()
            st.lastReturnedQ = nil
            st.pending = nil
            local statesNow = {}
            for _, qName in ipairs(ModQ12.ORDER) do
                if C[qName] then
                    statesNow[qName] = MissionState(FindMissionFor(missions, qName))
                end
            end
            return HandleAcceptNoMission(st, p.q, missions, statesNow, afterOpts, nowMs, "nhận không ra Q mới")
        end
    end

    -- Nhịp kiểm tra 2 s khi đang đứng chờ (không làm chậm lúc đang chạy tới NPC)
    if not st.activeOp and st.nextCheckAt and nowMs < st.nextCheckAt and (st.nextCheckAt - nowMs) <= 60000 then
        return st.lastIdleStatus or "Q12_CHO"
    end

    -- B1. Kiểm tra trạng thái sổ Q cho mọi Q đang tích
    local missions = Q.ReadMissions()
    local states = {}
    local foundM = {}
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] then
            local m = FindMissionFor(missions, qName)
            local s = MissionState(m)
            states[qName] = s
            foundM[qName] = m
            if st.lastState[qName] ~= s then
                st.lastState[qName] = s
                if m then
                    Log(qName .. " -> " .. s .. " (id=" .. tostring(m.id) .. ") ", m.name)
                else
                    Log(qName .. " -> " .. s)
                end
            end
            if s == "DANG_LAM" or s == "XONG" then
                st.hetLuot[qName] = nil
                st.missCount[qName] = 0
                st.missLastAt[qName] = nil
                st.retryAfter[qName] = nil
                st.wait30pUntil[qName] = nil
            end
        end
    end

    -- B1b. Bỏ tích từng ô đã đủ số vòng hôm nay (áp dụng cả khi tắt Tự nhận Q; không bỏ tích khi đang làm / chờ trả)
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] and states[qName] == "KHONG_CO" and IsDuVong(qName) then
            local sv = tonumber(C.SoVong) or 5
            if sv < 1 then sv = 1 end
            Log(qName .. ": đã đủ " .. tostring(GetDem(qName)) .. "/" .. tostring(sv) .. " vòng hôm nay, bỏ tích. Muốn chạy thêm thì tăng số vòng rồi tích lại.")
            C[qName] = false
            st.activeOp = nil
            st.nextCheckAt = 0
            return "Q12_XONG_" .. qName
        end
    end

    -- B2. Trả Q (ưu tiên trước nhận Q)
    if C.Tra then
        for _, qName in ipairs(ModQ12.ORDER) do
            if C[qName] and states[qName] == "XONG" then
                local m = foundM[qName]
                local n = ModQ12.NPC[qName]
                local tag = "Q12_" .. qName .. "_"
                st.activeOp = "TRA_" .. qName
                local t = TalkToNpcNhanTra(n, nowMs, "q12_tra_" .. qName)
                if t ~= "OPEN" then return tag .. "TRA_" .. t end
                LogNpcOptionsOnce(st, n)
                st.lastOpts = FormatOptionsDetail()
                if not ClickReturnOption(m, n) then
                    ui.NpcClose()
                    st.activeOp = nil
                    st.traRetry[qName] = (st.traRetry[qName] or 0) + 1
                    Log("trả " .. qName .. ": không thấy dòng tên Q (lần " .. st.traRetry[qName] .. "/3). Các dòng: ", st.lastOpts)
                    if st.traRetry[qName] > 2 then
                        return Stop("Q12_TRA_KHONG_DUOC_" .. qName)
                    end
                    return tag .. "KHONG_THAY_DONG_TRA"
                end
                st.activeOp = nil
                Q.Queue(st, {
                    function() Q.Call("QuestFrameMissionContinue", 1) end,
                    function() Q.Call("QuestFrameMissionComplete", 0) end,
                    function(tm)
                        U().NpcClose()
                        st.pending = { kind = "TRA", q = qName, misId = m.id, misName = m.name, at = tm }
                    end,
                }, nowMs, qName .. "_TRA_Q")
                return tag .. "TRA_Q"
            end
        end
    end

    -- B3. Nhận Q (luật 1 Q: chỉ nhận khi chưa giữ Q khác của Q12; thứ tự Q1 -> Q2 -> Q3, bỏ qua Q đã đủ vòng)
    local otherQWaiting, waiting30pQ, retryingQ, duVongQ = nil, nil, nil, nil
    if C.Nhan then
        for _, qName in ipairs(ModQ12.ORDER) do
            if C[qName] and states[qName] == "KHONG_CO" then
                if IsDuVong(qName) then
                    duVongQ = duVongQ or qName
                elseif not st.hetLuot[qName] then
                    if HasOtherQ12Mission(missions, states, qName) then
                        otherQWaiting = otherQWaiting or qName
                    elseif st.wait30pUntil[qName] and nowMs < st.wait30pUntil[qName] and (st.wait30pUntil[qName] - nowMs) <= 300000 then
                        waiting30pQ = waiting30pQ or qName
                    elseif st.retryAfter[qName] and nowMs < st.retryAfter[qName] and (st.retryAfter[qName] - nowMs) <= 60000 then
                        retryingQ = retryingQ or qName
                    else
                        st.wait30pUntil[qName] = nil
                        st.retryAfter[qName] = nil
                        local n = ModQ12.NPC[qName]
                        local tag = "Q12_" .. qName .. "_"
                        st.activeOp = "NHAN_" .. qName
                        local t = TalkToNpcNhanTra(n, nowMs, "q12_nhan_" .. qName)
                        if t ~= "OPEN" then return tag .. "NHAN_" .. t end
                        LogNpcOptionsOnce(st, n)
                        local before = Q.Snapshot(Q.ReadMissions())
                        st.lastOpts = FormatOptionsDetail()
                        st.lastOptsAfter = nil
                        local firstOpt = ClickAcceptOption(n)
                        if not firstOpt then
                            ui.NpcClose()
                            st.activeOp = nil
                            if st.lastReturnedQ == qName then st.lastReturnedQ = nil end
                            return HandleAcceptNoMission(st, qName, missions, states, "", nowMs, "NPC không có dòng nhận phù hợp")
                        end
                        st.activeOp = nil
                        Q.Queue(st, {
                            function()
                                if U().NpcDialogOpen() then
                                    st.lastOptsAfter = FormatOptionsDetail()
                                    -- Nếu game mở menu con cấp 2 cùng script, bấm tiếp; KHÔNG bấm opt 2 / loại 10 / "vào"
                                    if n.script and n.script > 0 then
                                        Q.ClickWhere(function(x)
                                            return (not IsEnterOption(x))
                                                and tonumber(x.script) == n.script
                                                and (x.opt ~= firstOpt.opt or x.text ~= firstOpt.text)
                                        end)
                                    end
                                end
                            end,
                            function()
                                if U().NpcDialogOpen() then st.lastOptsAfter = FormatOptionsDetail() end
                                Q.Call("QuestFrameAcceptClicked")
                            end,
                            function(tm)
                                if U().NpcDialogOpen() then st.lastOptsAfter = FormatOptionsDetail() end
                                U().NpcClose()
                                st.pending = { kind = "NHAN", q = qName, before = before, at = tm }
                            end,
                        }, nowMs, qName .. "_NHAN_Q")
                        return tag .. "NHAN_Q"
                    end
                end
            end
        end
    end

    st.activeOp = nil

    -- Q thất bại: tự hủy Q, tính là 1 lượt, để vòng sau tự nhận Q mới / chuyển lượt tiếp theo
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] and states[qName] == "THAT_BAI" then
            local m = foundM[qName]
            st.failAbandonAt = st.failAbandonAt or {}
            local lastTry = tonumber(st.failAbandonAt[qName]) or 0
            if m and (nowMs < lastTry or (nowMs - lastTry) >= 3000) then
                st.failAbandonAt[qName] = nowMs
                local okCore = false
                if m.id and tonumber(m.id) > 0 and U().MissionAbandon then
                    okCore = U().MissionAbandon(m.id)
                end
                if not okCore and DataPool and type(DataPool.Mission_Abnegate_Popup) == "function" then
                    pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
                end
                -- Tránh đếm trùng cùng một mission đã gửi hủy trong 15s
                st.failCountedAt = st.failCountedAt or {}
                local cKey = tostring(qName) .. ":" .. tostring(m.id or m.idx or 0)
                local lastCnt = tonumber(st.failCountedAt[cKey]) or 0
                if nowMs < lastCnt or (nowMs - lastCnt) >= 15000 then
                    st.failCountedAt[cKey] = nowMs
                    st.rounds = (st.rounds or 0) + 1
                    st.lastState[qName] = "KHONG_CO"
                    st.nextCheckAt = nowMs + 1500
                    if C.DemTra == true then
                        if qName == "Q1" then C.Dem1 = (tonumber(C.Dem1) or 0) + 1
                        elseif qName == "Q2" then C.Dem2 = (tonumber(C.Dem2) or 0) + 1
                        elseif qName == "Q3" then C.Dem3 = (tonumber(C.Dem3) or 0) + 1
                        end
                    end
                    local sv = tonumber(C.SoVong) or 5
                    if sv < 1 then sv = 1 end
                    Log(qName .. " thất bại -> đã hủy Q (id=" .. tostring(m.id) .. ", " .. (okCore and "Core" or "UI") .. "), tính 1 lượt (" .. tostring(GetDem(qName)) .. "/" .. tostring(sv) .. "), chuyển lượt tiếp theo.")
                    return "Q12_" .. qName .. "_DA_TRA"
                end
                return "Q12_" .. qName .. "_HUY_THAT_BAI"
            end
            return "Q12_" .. qName .. "_CHO_HUY_THAT_BAI"
        end
    end

    -- Đủ số vòng hoặc hết lượt tất cả Q đang tích (khi đang bật Tự nhận Q)
    if C.Nhan then
        if AllEnabledDuVong(states) then
            return Stop("Q12_DU_VONG")
        end
        if AllEnabledOut(st, states) then
            return Stop("Q12_HET_LUOT")
        end
    end

    if otherQWaiting then
        return SetIdleWait(st, "Q12_" .. otherQWaiting .. "_CHO_Q_KHAC", nowMs)
    end
    if waiting30pQ then
        return SetIdleWait(st, "Q12_" .. waiting30pQ .. "_CHO_30P", nowMs)
    end
    if retryingQ then
        return SetIdleWait(st, "Q12_" .. retryingQ .. "_THU_LAI_NHAN", nowMs)
    end
    if duVongQ then
        return SetIdleWait(st, "Q12_" .. duVongQ .. "_DU_VONG", nowMs)
    end

    return SetIdleWait(st, "Q12_CHO_CHU_NHOM", nowMs)
end

-- ---------------------------------------------------------------------------
-- Vòng demo cũ (06/12): giữ nguyên dưới C.CheDo == "DEMO", không xoá
-- ---------------------------------------------------------------------------
local function PickQDemo(st)
    if C.Q1 and not st.failed.Q1 then return "Q1" end
    if C.Q2 and not st.failed.Q2 then return "Q2" end
    return nil
end

local function StepDemo(nowMs)
    if not C.Q1 and not C.Q2 then return "Q12_OFF" end
    local st = ModQ12.State
    local ui = U()
    local cur = st.cur or PickQDemo(st)
    if not cur then return Stop("KHONG_VAO_DUOC_Q1_Q2") end
    st.cur = cur
    local n = ModQ12.NPC[cur]
    local tag = "Q12_" .. cur .. "_"

    if Q.RunQueue(st, nowMs, "Q1/Q2 Tô Châu") then return tag .. tostring(st.qTag or "THAO_TAC") end

    -- Trong phó bản
    if st.phase == "PB" then
        local sc = ui.GetScene()
        if sc == n.scene or (sc ~= st.pbScene and KLMapGraph and KLMapGraph.Known and KLMapGraph.Known[sc]) then
            st.rounds = st.rounds + 1
            Log("đã ra khỏi phó bản " .. cur .. ", xong vòng " .. st.rounds)
            st.phase = nil st.cur = nil
            KL3DUI.SetAutoTrain(false)
            return tag .. "XONG_VONG"
        end
        if ui.NpcDialogOpen() then ui.NpcClose() end
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
            KL3DUI.SetAutoTrain(false)
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return tag .. "XUONG_NGUA" end
        end
        __KL3D_OUT = nil
        pcall(ui.FightStep, false, tonumber(C.BanKinh) or 15, -1, st.cx, st.cy, nowMs)
        if not st.pickAt or nowMs - st.pickAt >= 3000 then
            st.pickAt = nowMs
            if ui.PickAll then pcall(ui.PickAll) end
        end
        return tag .. "DANH_" .. tostring(__KL3D_OUT or "")
    end

    -- Theo Q trong sổ
    if st.phase == "Q" then
        local m = Q.ById(Q.ReadMissions(), st.misId)
        if not m then
            st.rounds = st.rounds + 1
            Log("Q " .. cur .. " không còn trong sổ (đã trả), xong vòng " .. st.rounds)
            st.phase = nil st.cur = nil
            return tag .. "XONG_VONG"
        end
        if m.fail then return Stop("Q_THAT_BAI") end
        local r = Q.FollowAim(st, m, C.BanKinh, nowMs, "q12_aim")
        if r ~= "DIEM_TRA_KHONG_CO_NPC" and not (m.done and r == "KHONG_DOC_DUOC_DIEM") then return tag .. r end
        -- Xong mà điểm trả không có NPC / không có điểm => về NPC giao để trả
        KL3DUI.SetAutoTrain(false)
        local t = Q.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, "q12_tra")
        if t ~= "OPEN" then return tag .. "TRA_" .. t end
        if not Q.ClickQuest(m.name, ModQ12.KEYS1) then
            Log("không thấy dòng trả Q. Các dòng: ", Q.OptionsText())
            ui.NpcClose()
            return Stop("KHONG_THAY_DONG_TRA")
        end
        Q.Queue(st, {
            function() Q.Call("QuestFrameMissionContinue", 1) end,
            function() Q.Call("QuestFrameMissionComplete", 0) end,
            function() U().NpcClose() end,
        }, nowMs, "TRA_Q")
        return tag .. "TRA_Q"
    end

    -- Nhận / vào
    if not st.before then st.before = Q.Snapshot(Q.ReadMissions()) end
    local newM = nil
    local r = Q.EnterVia(st, n, ModQ12.KEYS1, ModQ12.KEYS2, function()
        -- chỉ xét sau khi đã bấm (đang trên đường tới Tô Châu thì scene khác nhưng chưa vào)
        if not st.clickAt then return false end
        if ui.GetScene() ~= n.scene then return true end
        newM = Q.NewMission(Q.ReadMissions(), st.before)
        return newM ~= nil
    end, nowMs, "Q1/Q2 Tô Châu (" .. cur .. ")", 15000)
    if r == "FAIL" then
        st.failed[cur] = true
        st.cur = nil st.before = nil
        KL3DUI.SetAutoTrain(false)
        Log(cur .. " không vào được, xem dòng hội thoại ở log trên.")
        return tag .. "KHONG_VAO_DUOC"
    end
    if r ~= "INSIDE" then KL3DUI.SetAutoTrain(false) return tag .. r end
    st.before = nil
    if ui.GetScene() ~= n.scene then
        st.phase = "PB"
        st.cx, st.cy = ui.GetPos()
        st.pbScene = ui.GetScene()
        Log("đã vào phó bản " .. cur .. ".")
        return tag .. "DA_VAO"
    end
    st.phase = "Q"
    st.misId = newM and newM.id or -1
    if newM then Log("đã nhận Q ", newM.name) end
    return tag .. "DA_NHAN_Q"
end

function ModQ12.Step(nowMs)
    if C.CheDo == "DEMO" then
        return StepDemo(nowMs)
    end
    return StepNhanTra(nowMs)
end
