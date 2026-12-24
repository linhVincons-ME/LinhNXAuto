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
ModQ12.Q3_BOSS_KEYS = { "thủ lĩnh", "thu linh", "đầu lĩnh", "dau linh", "trại chủ", "trai chu" }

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
    if C.CheDo == "DEMO" and KL3DUI and KL3DUI.SetAutoTrain then
        KL3DUI.SetAutoTrain(false)
    end
    Log("DỪNG - ", why)
    ModQ12.State = NewState()
    return "Q12_DUNG_" .. tostring(why or "")
end

function ModQ12.Reset()
    ModQ12.State = NewState()
end

-- ---------------------------------------------------------------------------
-- Bỏ dấu tiếng Việt (VISCII -> ASCII chữ thường) dùng bảng U().ToGame + U().GL
-- ---------------------------------------------------------------------------
local ACCENT_MAP = nil
local function GetAccentMap()
    if ACCENT_MAP then return ACCENT_MAP end
    ACCENT_MAP = {}
    local ui = U()
    if not (ui and ui.ToGame and ui.GL) then return ACCENT_MAP end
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
-- 46x-2 (6 + 6b): Nhận biết boss chết Q3 (ưu tiên Core KL3D_ListMobs, dự phòng sổ Q),
-- cổng duyệt ra phó bản scene 80 cổng (10,21), chờ 5 s rồi tự ra.
-- ---------------------------------------------------------------------------
ModQ12.Gate = ModQ12.Gate or {}
local EXIT_BOX_ENVS = { "MessageBox_Self_Env", "MessageBoxCommon_Env", "MessageBox_Other_Env" }

local function NowSec()
    if type(os) == "table" and type(os.time) == "function" then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

local function InQ3PhoBan(ui, m)
    local sc = (ui and ui.GetScene) and ui.GetScene() or -1
    -- 47e (review tổng lỗi 1): chỉ phó bản Q3 (scene 80). KLMapGraph.Known chỉ có 0..15 nên
    -- "map lạ + sổ có Q3" làm chặn nhầm ở Tinh Túc / Mộ Dung / Kỳ Cuộc / Ác Bá...
    return sc == 80
end

local function EnsureGateScene(sc)
    ModQ12.Gate = ModQ12.Gate or {}
    local g = ModQ12.Gate
    if g.scene ~= sc then
        g.scene = sc
        g.bossSid = nil
        g.bossX = nil
        g.bossY = nil
        g.bossDeadAt = nil
        g.bossDeadSrc = nil
        g.bossDeadLogged = nil
        g.mobDiag = nil
        g.leaving = nil
        g.lastKey = nil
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

local function IsMobDead(mb)
    if not mb then return false end
    if mb.flag ~= nil and mb.flag ~= 0 then return true end
    if mb.hp ~= nil and mb.hp ~= -1 and mb.hp <= 0 then return true end
    return false
end

local function MarkBossDead(g, src)
    if g.bossDeadAt == nil then
        g.bossDeadAt = NowSec()
        g.bossDeadSrc = src
    end
    if not g.bossDeadLogged then
        g.bossDeadLogged = true
        Log("Q3 boss chết (nguồn " .. tostring(g.bossDeadSrc or src) .. ").")
    end
end

local function UpdateBossState(g, sc, m)
    local mobs = ListMobsForQ3()
    if sc == 80 and not g.mobDiag and mobs and table.getn(mobs) > 0 then
        g.mobDiag = true
        local seen = {}
        local names = {}
        local i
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
        Log("Q3 chẩn đoán mob (scene 80): ", txt)
    end
    if mobs then
        if g.bossSid == nil then
            local i
            for i = 1, table.getn(mobs) do
                local mb = mobs[i]
                if mb.name and TextMatchesKeys(mb.name, ModQ12.Q3_BOSS_KEYS) then
                    g.bossSid = mb.sid
                    g.bossX = mb.x
                    g.bossY = mb.y
                    if IsMobDead(mb) then
                        MarkBossDead(g, "CORE")
                    end
                    break
                end
            end
        elseif g.bossDeadAt == nil then
            local found = nil
            local i
            for i = 1, table.getn(mobs) do
                if mobs[i].sid == g.bossSid then
                    found = mobs[i]
                    break
                end
            end
            if found then
                g.bossX = found.x
                g.bossY = found.y
                if IsMobDead(found) then
                    MarkBossDead(g, "CORE")
                end
            elseif g.bossX ~= nil and g.bossY ~= nil then
                local ui = U()
                if ui and ui.GetPos and ui.Dist then
                    local px, py = ui.GetPos()
                    if px ~= nil and py ~= nil and ui.Dist(px, py, g.bossX, g.bossY) <= 15 then
                        MarkBossDead(g, "CORE")
                    end
                end
            end
        end
    end
    if g.bossDeadAt == nil and m and m.done then
        MarkBossDead(g, "SO_Q")
    end
    return g.bossDeadAt ~= nil
end

local function RejectExitBox(reason)
    local ui = U()
    if not ui or type(ui.EnvVisible) ~= "function" then return "" end
    local closed = {}
    local i
    for i = 1, table.getn(EXIT_BOX_ENVS) do
        local envName = EXIT_BOX_ENVS[i]
        local okV, vis = pcall(ui.EnvVisible, envName)
        if okV and vis == true then
            local env = _G[envName]
            if type(env) == "table" and env.this then
                pcall(function() env.this:Hide() end)
                table.insert(closed, envName)
            end
        end
    end
    return table.concat(closed, ",")
end

local function ExitConfirmGateInner()
    if not C.Q3 then
        return true, "Q3_TAT"
    end
    local ui = U()
    ModQ12.Gate = ModQ12.Gate or {}
    local g = ModQ12.Gate
    if ui and ui.IsDead and ui.IsDead() then
        if g.scene ~= nil and g.lastKey ~= "CHET" then
            g.lastKey = "CHET"
            Log("Q3 duyệt ra: CHO PHÉP (CHET).")
        end
        return true, "CHET"
    end
    local m = FindMissionFor(Q.ReadMissions(), "Q3")
    if not InQ3PhoBan(ui, m) then
        ModQ12.Gate = {}
        return true, "NGOAI_PB"
    end
    local sc = (ui and ui.GetScene) and ui.GetScene() or -1
    g = EnsureGateScene(sc)

    local function Finish(allow, reason)
        if allow then
            if g.lastKey ~= reason then
                g.lastKey = reason
                Log("Q3 duyệt ra: CHO PHÉP (" .. reason .. ").")
            end
            return true, reason
        end
        local closed = RejectExitBox(reason)
        local noteQuest = ""
        if ui and type(ui.EnvVisible) == "function" then
            local okQ, visQ = pcall(ui.EnvVisible, "Quest_Env")
            if okQ and visQ == true then
                noteQuest = " [đang hiện Quest_Env]"
            end
        end
        if g.lastKey ~= reason then
            g.lastKey = reason
            local extra = (closed ~= "") and (" - đã đóng " .. closed) or ""
            Log("Q3 duyệt ra: CHẶN (" .. reason .. ")" .. extra .. noteQuest .. ".")
        end
        return false, reason
    end

    if m == nil then
        return Finish(true, "KHONG_CO_Q3")
    end
    if not UpdateBossState(g, sc, m) then
        return Finish(false, "CHUA_GIET_BOSS")
    end
    local nowS = NowSec()
    local el = nowS - g.bossDeadAt
    if el < 0 then
        g.bossDeadAt = nowS
        el = 0
    end
    if el < 5 then
        return Finish(false, "CHO_5S_BOSS_CHET")
    end
    if not g.leaving and el < 8 then
        return Finish(false, "CHUA_DANG_RA")
    end
    local nearGate = false
    if ui and ui.GetPos and ui.Dist then
        local px, py = ui.GetPos()
        if px ~= nil and py ~= nil and ui.Dist(px, py, 10, 21) <= 3 then
            nearGate = true
        end
    end
    if not nearGate then
        return Finish(false, "XA_CONG")
    end
    return Finish(true, "BOSS_CHET_5S")
end

function ModQ12.ExitConfirmGate()
    local ok, allow, reason = pcall(ExitConfirmGateInner)
    if not ok then
        ModQ12.Gate = ModQ12.Gate or {}
        if not ModQ12.Gate.errLogged then
            ModQ12.Gate.errLogged = true
            Log("Q3 duyệt ra: lỗi cổng chặn (" .. tostring(allow) .. "), tạm cho phép.")
        end
        return true, "LOI"
    end
    return allow, reason
end

local function StepQ3RaPhoBan(st, nowMs)
    local ui = U()
    if not C.Q3 then
        st.q3pb = nil
        return nil
    end
    if not ui or ui.GetScene() ~= 80 then
        return nil
    end
    local m = FindMissionFor(Q.ReadMissions(), "Q3")
    if m == nil then
        st.q3pb = nil
        return nil
    end
    local g = EnsureGateScene(80)
    if not UpdateBossState(g, 80, m) then
        st.q3pb = nil
        return nil
    end
    if ui.IsDead and ui.IsDead() then
        return "Q12_Q3_PB_CHET"
    end

    local pb = st.q3pb
    if not pb then
        local px, py = 0, 0
        if ui.GetPos then px, py = ui.GetPos() end
        pb = {
            at = nowMs,
            phase = "CHO_5S",
            raAt = nil,
            arriveAt = nil,
            fails = 0,
            nudge = false,
            cfAt = nil,
        }
        st.q3pb = pb
        Log("Q3 xong (boss chết) trong phó bản tại (" .. tostring(math.floor(tonumber(px) or 0)) .. "," .. tostring(math.floor(tonumber(py) or 0)) .. "), chờ 5 s rồi ra cổng (10,21).")
    end

    if pb.phase == "CHO_5S" then
        if not pb.at or nowMs < pb.at then pb.at = nowMs end
        local doneWait = false
        local nowS = NowSec()
        if g.bossDeadAt and g.bossDeadAt > 0 and nowS > 0 then
            local elS = nowS - g.bossDeadAt
            if elS < 0 then
                g.bossDeadAt = nowS
                elS = 0
            end
            doneWait = (elS >= 5)
        else
            doneWait = ((nowMs - pb.at) >= 5000)
        end
        if not doneWait then
            return "Q12_Q3_PB_CHO_5S"
        end
        pb.phase = "RA"
        pb.raAt = nowMs
        pb.arriveAt = nil
        pb.nudge = false
        g.leaving = true
        Log("Q3 boss chết đủ 5 s, đi ra cổng (10,21).")
        if type(ui.SetAutoTrain) == "function" then pcall(ui.SetAutoTrain, false) end
    end

    g.leaving = true
    if not pb.raAt or nowMs < pb.raAt then pb.raAt = nowMs end
    if (nowMs - pb.raAt) >= 120000 then
        local px, py = 0, 0
        if ui.GetPos then px, py = ui.GetPos() end
        Log("Q3 quá 2 phút chưa ra được phó bản tại (" .. tostring(math.floor(tonumber(px) or 0)) .. "," .. tostring(math.floor(tonumber(py) or 0)) .. "), dừng.")
        return Stop("Q3_KHONG_RA_DUOC_PB")
    end

    local tx, ty = 10, 21
    if pb.nudge then
        tx, ty = 11, 28
    end
    local mvSt = ""
    if GAutoAdapter and type(GAutoAdapter.MoveTo) == "function" then
        local okM, _, stM = pcall(GAutoAdapter.MoveTo, tx, ty, 80, nowMs, 1)
        if okM and stM ~= nil then mvSt = tostring(stM) end
    end

    if mvSt == "ARRIVED" then
        if pb.nudge then
            pb.nudge = false
            pb.arriveAt = nil
        else
            if pb.arriveAt == nil or nowMs < pb.arriveAt then
                pb.arriveAt = nowMs
            elseif (nowMs - pb.arriveAt) >= 8000 then
                pb.fails = (pb.fails or 0) + 1
                pb.arriveAt = nil
                if pb.fails >= 3 then
                    local px, py = 0, 0
                    if ui.GetPos then px, py = ui.GetPos() end
                    Log("Q3 tới cổng nhưng chưa ra (lần " .. tostring(pb.fails) .. "/3) tại (" .. tostring(math.floor(tonumber(px) or 0)) .. "," .. tostring(math.floor(tonumber(py) or 0)) .. "), dừng.")
                    return Stop("Q3_KHONG_RA_DUOC_PB")
                end
                Log("Q3 tới cổng nhưng chưa ra (lần " .. tostring(pb.fails) .. "/3), thử lại.")
                pb.nudge = true
            end
            if not pb.nudge then
                if pb.cfAt == nil or nowMs < pb.cfAt or (nowMs - pb.cfAt) >= 1500 then
                    pb.cfAt = nowMs
                    local okG, allow = pcall(ModQ12.ExitConfirmGate)
                    if okG and allow and type(DoConfirm) == "function" then
                        pcall(DoConfirm)
                    end
                end
            end
        end
    elseif not pb.nudge then
        pb.arriveAt = nil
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
    local inToChau = Q.InScene(1)
    if not inToChau then
        st.q = nil st.pending = nil st.activeOp = nil
        if C.Q3 and st.q3diagScene ~= sc then
            st.q3diagScene = sc
            local q3m = FindMissionFor(Q.ReadMissions(), "Q3")
            local q3st = "KHONG_CO"
            if q3m then q3st = q3m.done and "XONG" or "DANG_LAM" end
            Log("Q3 chẩn đoán: scene=" .. tostring(sc) .. ", Q3 trong sổ=" .. q3st)
        end
        local r = StepQ3RaPhoBan(st, nowMs)
        if r then
            st.nextCheckAt = 0
            return r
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
    if st.q3pb ~= nil then
        Log("Q3 ra phó bản: XONG")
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

    -- Q thất bại: ghi log, KHÔNG tự hủy
    for _, qName in ipairs(ModQ12.ORDER) do
        if C[qName] and states[qName] == "THAT_BAI" then
            return SetIdleWait(st, "Q12_" .. qName .. "_THAT_BAI_CHO_TAY", nowMs)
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
