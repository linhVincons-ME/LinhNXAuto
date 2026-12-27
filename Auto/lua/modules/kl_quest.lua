-- ============================================================================
-- Hàm dùng chung cho các module nhiệm vụ (06/12, cập nhật 09/12): Sư Môn, Kỳ Cuộc, Trừng Ác, Linh Thú, Cầu Phúc, Q1/Q2 Tô Châu, Tàng Bảo Đồ, Lv28-40.
--   * Sổ Q: DataPool:GetPlayerMission_Memo / Display(i, 7) = mã Q / Variable(i, 0): 1 = xong, 2 = thất bại.
--   * Điểm Q trong memo Kiếm Long: "#{_INFOAIMx,y,scene,Tên}" ; tên mục tiêu "#R...#W".
--   * Tìm NPC: Core KL3D_FindNpc (KL3DUI.NpcFind). Hội thoại / nhận / trả: Lua của game (QuestFrame*).
--   * Đi: GAutoAdapter.MoveTo (sơ đồ Tiên nhân chỉ lộ khi UseKLGraph). Đánh: KL3DUI.FightStep (module chung).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
KLQuest = KLQuest or {}

local function U() return KL3DUI end

--- Ghi log: msg là chữ UTF-8 trong file (đổi sang mã game), raw là chữ lấy từ game (ghi thẳng)
function KLQuest.Log(msg, raw)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local s = tostring(msg or "")
    if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
    GAutoAdapter.Log(s .. tostring(raw or ""))
end

local KEYC = {}
function KLQuest.Keys(list)
    local k = table.concat(list, "|")
    if not KEYC[k] then KEYC[k] = U().K(list) end
    return KEYC[k]
end
function KLQuest.HasKey(text, list)
    local low = U().GL(text or "")
    for _, w in ipairs(KLQuest.Keys(list)) do
        if w ~= "" and string.find(low, w, 1, true) then return true end
    end
    return false
end

function KLQuest.Call(name, a, b, c)
    local f = _G[name]
    if type(f) ~= "function" then return end
    if c ~= nil then pcall(f, a, b, c)
    elseif b ~= nil then pcall(f, a, b)
    elseif a ~= nil then pcall(f, a)
    else pcall(f) end
end

-- ---------------------------------------------------------------------------
-- Sổ nhiệm vụ
-- ---------------------------------------------------------------------------
function KLQuest.ReadMissions()
    local out = {}
    if not DataPool then return out end
    for i = 0, 19 do
        local ok, name, memo = pcall(function() return DataPool:GetPlayerMission_Memo(i) end)
        if ok and name and tostring(name) ~= "" then
            local id, v0 = -1, 0
            local v1, v2, v5, v6, v7 = -1, -1, -1, -1, -1
            pcall(function() id = tonumber(DataPool:GetPlayerMission_Display(i, 7)) or -1 end)
            pcall(function() v0 = tonumber(DataPool:GetPlayerMission_Variable(i, 0)) or 0 end)
            pcall(function() local v = tonumber(DataPool:GetPlayerMission_Variable(i, 1)); if v ~= nil then v1 = v end end)
            pcall(function() local v = tonumber(DataPool:GetPlayerMission_Variable(i, 2)); if v ~= nil then v2 = v end end)
            pcall(function() local v = tonumber(DataPool:GetPlayerMission_Variable(i, 5)); if v ~= nil then v5 = v end end)
            pcall(function() local v = tonumber(DataPool:GetPlayerMission_Variable(i, 6)); if v ~= nil then v6 = v end end)
            pcall(function() local v = tonumber(DataPool:GetPlayerMission_Variable(i, 7)); if v ~= nil then v7 = v end end)
            table.insert(out, {
                idx = i, name = tostring(name), memo = tostring(memo or ""), id = id,
                done = (v0 == 1), fail = (v0 == 2),
                v1 = v1, v2 = v2, v5 = v5, v6 = v6, v7 = v7,
            })
        end
    end
    return out
end
function KLQuest.Snapshot(list)
    local t = {}
    for _, x in ipairs(list) do t[x.idx .. ":" .. x.id] = true end
    return t
end
--- Q có trong `list` mà không có trong ảnh chụp `before`
function KLQuest.NewMission(list, before)
    for _, x in ipairs(list) do
        if not before[x.idx .. ":" .. x.id] then return x end
    end
    return nil
end
function KLQuest.ById(list, id)
    if not id or id < 0 then return nil end
    for _, m in ipairs(list) do if m.id == id then return m end end
    return nil
end
function KLQuest.ParseAim(memo)
    local _, _, x, y, sc = string.find(memo or "", "_INFOAIM%s*(%-?%d+)%s*,%s*(%-?%d+)%s*,%s*(%-?%d+)")
    if not x then return nil end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc) }
end
--- Trả mọi _INFOAIM trong memo dạng { { x, y, scene, name }, ... } (dùng string.find lặp, không gmatch).
function KLQuest.AllAims(memo)
    local out = {}
    local s = tostring(memo or "")
    local pos = 1
    while true do
        local i1, i2, x, y, sc = string.find(s, "_INFOAIM%s*(%-?%d+)%s*,%s*(%-?%d+)%s*,%s*(%-?%d+)", pos)
        if not i1 then break end
        local nm = ""
        local _, c2 = string.find(s, "^%s*,", i2 + 1)
        if c2 then
            local e = string.find(s, "}", c2 + 1, true)
            if e then
                nm = string.sub(s, c2 + 1, e - 1)
                nm = string.gsub(nm, "^%s+", "")
                nm = string.gsub(nm, "%s+$", "")
                pos = e + 1
            else
                pos = c2 + 1
            end
        else
            pos = i2 + 1
        end
        table.insert(out, { x = tonumber(x), y = tonumber(y), scene = tonumber(sc), name = nm })
    end
    return out
end
--- Chữ giữa a và b (bỏ khoảng trắng 2 đầu: memo KL có dạng "#R Hoàng Mi Tăng#W")
function KLQuest.Between(memo, a, b)
    local _, _, v = string.find(memo or "", a .. "(.-)" .. b)
    if not v then return nil end
    v = string.gsub(v, "^%s+", "")
    return (string.gsub(v, "%s+$", ""))
end

-- ---------------------------------------------------------------------------
-- Hàng đợi thao tác cách nhau ~1 s (thao tác trả "WAIT" thì thử lại sau 0,4 s)
-- ---------------------------------------------------------------------------
function KLQuest.Queue(st, list, nowMs, tag)
    st.q = list st.qi = 1 st.qAt = nowMs st.qWait = 0 st.qTag = tag
end
function KLQuest.RunQueue(st, nowMs, name)
    if not st.q then return false end
    if nowMs < (st.qAt or 0) then return true end
    local f = st.q[st.qi]
    if not f then st.q = nil return false end
    local okc, r = pcall(f, nowMs)
    if not okc then KLQuest.Log(tostring(name) .. ": lỗi thao tác ", tostring(r)) st.q = nil return false end
    if r == "WAIT" then
        st.qWait = (st.qWait or 0) + 1
        if st.qWait > 150 then KLQuest.Log(tostring(name) .. ": chờ quá lâu, bỏ lượt này.") st.q = nil return false end
        st.qAt = nowMs + 400
        return true
    end
    if r == "STOP" then st.q = nil return false end
    st.qWait = 0
    st.qi = st.qi + 1
    st.qAt = nowMs + 1000
    return true
end

-- ---------------------------------------------------------------------------
-- NPC
-- ---------------------------------------------------------------------------
--- Chạy tới (x,y,scene), xuống ngựa, mở hội thoại NPC `name` (UTF-8, rỗng = NPC gần điểm nhất).
--- Trả "OPEN" hoặc trạng thái đang làm.
function KLQuest.TalkAt(x, y, scene, name, nowMs, key, near)
    local ui = U()
    if ui.NpcDialogOpen() then return "OPEN" end
    local px, py = ui.GetPos()
    if ui.GetScene() ~= scene or ui.Dist(px, py, x, y) > (near or 4) then
        local npcG = (name and name ~= "") and ui.ToGame(name) or nil
        local _, m = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)
        if m == "KET_CUNG" then return "KET_CUNG" end
        if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
    end
    -- Nói chuyện NPC (nhận/trả Q, đưa thư, vào phó bản...) KHÔNG cần xuống ngựa (chỉ xuống ngựa khi đánh/hái/dùng vật phẩm)
    local npc = nil
    if name and name ~= "" then npc = ui.NpcFind(ui.ToGame(name), x, y, 8) end
    if not npc then npc = ui.NpcFind("", x, y, 4) end
    if not npc then return "KHONG_THAY_NPC" end
    local okt, why = ui.NpcTalk(npc, nowMs, key)
    if okt then return "OPEN" end
    return "MO_" .. tostring(why)
end
--- Như TalkAt nhưng tên NPC đã là mã game (lấy từ sổ Q)
function KLQuest.TalkAtRaw(x, y, scene, rawName, nowMs, key, near)
    local ui = U()
    if ui.NpcDialogOpen() then return "OPEN" end
    local px, py = ui.GetPos()
    if ui.GetScene() ~= scene or ui.Dist(px, py, x, y) > (near or 4) then
        local _, m = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, (rawName and rawName ~= "") and rawName or nil)
        if m == "KET_CUNG" then return "KET_CUNG" end
        if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
    end
    -- Nói chuyện NPC KHÔNG cần xuống ngựa
    local npc = nil
    if rawName and rawName ~= "" then npc = ui.NpcFind(rawName, x, y, 8) end
    if not npc then npc = ui.NpcFind("", x, y, 4) end
    if not npc then return "KHONG_THAY_NPC" end
    local okt, why = ui.NpcTalk(npc, nowMs, key)
    if okt then return "OPEN" end
    return "MO_" .. tostring(why)
end

function KLQuest.OptionsText()
    local parts = {}
    for _, o in ipairs(U().NpcOptions()) do
        table.insert(parts, tostring(o.i) .. ":" .. tostring(o.script) .. "," .. tostring(o.opt) .. " " .. tostring(o.text))
    end
    return table.concat(parts, " / ")
end
--- Bấm dòng đầu tiên thoả pred(o). Trả dòng đã bấm hoặc nil.
function KLQuest.ClickWhere(pred)
    local ui = U()
    for _, o in ipairs(ui.NpcOptions()) do
        if pred(o) then ui.NpcClick(o.i, o.script, o.opt) return o end
    end
    return nil
end
--- Bấm dòng chứa tên Q (mã game) hoặc một trong các từ khoá UTF-8 (theo thứ tự nhóm)
function KLQuest.ClickQuest(rawName, keyGroups)
    if rawName and rawName ~= "" then
        local o = KLQuest.ClickWhere(function(x) return string.find(x.text, rawName, 1, true) ~= nil end)
        if o then return o end
    end
    for _, g in ipairs(keyGroups or {}) do
        local o = KLQuest.ClickWhere(function(x) return KLQuest.HasKey(x.text, g) end)
        if o then return o end
    end
    return nil
end

-- ---------------------------------------------------------------------------
-- Đánh quanh điểm Q bằng module đánh chung; bấm vào mục tiêu #R..#W bằng Player:TalkToNpc (= cú bấm chuột)
-- ---------------------------------------------------------------------------
function KLQuest.Fight(st, memo, aim, radius, nowMs)
    local ui = U()
    __KL3D_OUT = nil
    pcall(ui.FightStep, true, tonumber(radius) or 15, aim.scene, aim.x, aim.y, nowMs)
    local out = tostring(__KL3D_OUT or "")
    if out == "TRAIN" and ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        KL3DUI.SetAutoTrain(false)
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "DANH_XUONG_NGUA" end
    end
    if out == "TRAIN" and (not st.fightAt or nowMs - st.fightAt >= 3000) then
        st.fightAt = nowMs
        local target = KLQuest.Between(memo, "#R", "#W") or ""
        local npc = nil
        if target ~= "" then npc = ui.NpcFind(target, aim.x, aim.y, 20) end
        if not npc and ui.FindNearestMob then npc = ui.FindNearestMob(aim.x, aim.y, tonumber(radius) or 15) end
        if not npc then npc = ui.NpcFind("", aim.x, aim.y, 6) end
        if npc and Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(npc.sid) end) end
        if ui.PickAll then pcall(ui.PickAll) end
        if ui.NpcDialogOpen() then ui.NpcClose() end
    end
    return "DANH_" .. out
end

-- ---------------------------------------------------------------------------
-- Môn phái / scene
-- ---------------------------------------------------------------------------
-- Player:GetData("MEMPAI") -> map phái
-- TLBB gốc: 0 TL(9), 1 MG(11), 2 CB(10), 3 VĐ(12), 4 NM(15), 5 TT(16), 6 TLong(13), 7 TS(17), 8 TD(14)
-- Phái mới KL3D (Config.axp event/shimen): 10 Mộ Dung(435), 11 Đường Môn(521), 12 Mạn Đà(-1: chưa rõ scene, chờ Sandy xác minh),
--   13 Đào Hoa Đảo(720), 14 Vạn Kiếm Cốc(318), 15 Ác Nhân Cốc(437), 16 Quỷ Cốc(197), 17 Côn Luân(438)
KLQuest.MENPAI_MAP = {
    [0] = 9, [1] = 11, [2] = 10, [3] = 12, [4] = 15, [5] = 16, [6] = 13, [7] = 17, [8] = 14,
    [10] = 435, [11] = 521, [12] = -1, [13] = 720, [14] = 318, [15] = 437, [16] = 197, [17] = 438,
}
function KLQuest.MySectMap()
    local mp = -1
    pcall(function() mp = tonumber(Player:GetData("MEMPAI")) or -1 end)
    local sc = KLQuest.MENPAI_MAP[mp]
    if sc == nil or sc < 0 then return nil end
    return sc
end
local function Trim(s)
    s = string.gsub(s or "", "^%s+", "")
    return (string.gsub(s, "%s+$", ""))
end
function KLQuest.SceneName(id)
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneNameById(id) or "") end)
    return Trim(s)
end
function KLQuest.CurSceneName()
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneName() or "") end)
    return Trim(s)
end
--- Đang ở scene `id` (so id, hoặc tên scene khi game cấp id động cho bản sao)
function KLQuest.InScene(id)
    local sc = U().GetScene()
    if sc == id then return true end
    local nm = KLQuest.CurSceneName()
    return nm ~= "" and nm == KLQuest.SceneName(id) and (KLMapGraph == nil or KLMapGraph.Known == nil or not KLMapGraph.Known[sc])
end

-- ---------------------------------------------------------------------------
-- PB-01a (26/12): Nhận phó bản không dựa vào số map cố định + log chẩn đoán
-- ---------------------------------------------------------------------------
KLQuest.SECT_KEYS = {
    { map = 9,   name = "Thiếu Lâm",    keys = { "thiếu lâm" } },
    { map = 10,  name = "Cái Bang",     keys = { "cái bang" } },
    { map = 11,  name = "Minh Giáo",    keys = { "minh giáo" } },
    { map = 12,  name = "Võ Đang",      keys = { "võ đang", "võ đương" } },
    { map = 13,  name = "Thiên Long",   keys = { "thiên long" } },
    { map = 14,  name = "Tiêu Dao",     keys = { "tiêu dao", "tiêu diêu" } },
    { map = 15,  name = "Nga My",       keys = { "nga my", "nga mi" } },
    { map = 16,  name = "Tinh Túc",     keys = { "tinh túc" } },
    { map = 17,  name = "Thiên Sơn",    keys = { "thiên sơn" } },
    { map = 435, name = "Mộ Dung",      keys = { "mộ dung" } },
    { map = 521, name = "Đường Môn",    keys = { "đường môn", "đường gia bảo" } },
    { map = -1,  name = "Mạn Đà",       keys = { "mạn đà" } }, -- chưa rõ scene, chờ Sandy xác minh
    { map = 720, name = "Đào Hoa Đảo",  keys = { "đào hoa đảo" } },
    { map = 318, name = "Vạn Kiếm Cốc", keys = { "vạn kiếm", "tuyệt tình" } },
    { map = 437, name = "Ác Nhân Cốc",  keys = { "ác nhân" } },
    { map = 197, name = "Quỷ Cốc",      keys = { "quỷ cốc" } },
    { map = 438, name = "Côn Luân",     keys = { "côn luân" } },
}

local function BaseSceneName(s)
    return (string.gsub(U().GL(s or ""), "[%s%d]+$", ""))
end

--- Scene ĐANG ĐỨNG `sc` có phải map thật ngoài thế giới không.
--- Tên map hiện tại rỗng (đang nạp) thì trả nil.
function KLQuest.IsRealMap(sc)
    if sc == nil or sc < 0 then return nil end
    local nm = KLQuest.CurSceneName()
    if nm == "" then return nil end
    if (sc >= 205 and sc <= 312) or (sc >= 597 and sc <= 704) then return true end
    local gName = KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[sc]
    if gName == nil then return false end
    local bCur = BaseSceneName(nm)
    local byId = KLQuest.SceneName(sc)
    if byId ~= "" and bCur == BaseSceneName(byId) then return true end
    if gName ~= "" and bCur == BaseSceneName(U().ToGame(gName)) then return true end
    return false
end

--- Ghi dấu map ngoài ngay trước mỗi lần bấm dòng NPC để vào phó bản.
function KLQuest.InstMark(st, nowMs, kind)
    if not st then return end
    local ui = U()
    st.outScene = ui.GetScene()
    st.outName = KLQuest.CurSceneName()
    st.instClickAt = tonumber(nowMs) or 0
    st.instMarkKind = kind
    st.markSysMsg = ui._lastSysMsg or false
end

local function MatchInstByName(kind, nm)
    if not nm or nm == "" then return false, nil end
    local ui = U()
    if kind == "KC" then
        if KLQuest.HasKey(nm, { "trân long kỳ cuộc" }) then return true, nil end
        return false, nil
    elseif kind == "AT" then
        local s48 = KLQuest.SceneName(48)
        if s48 ~= "" and ui.GL(nm) == ui.GL(s48) then return true, nil end
        return false, nil
    elseif kind == "AB" then
        for _, s in ipairs(KLQuest.SECT_KEYS) do
            if s.map and s.map >= 0 and KLQuest.HasKey(nm, s.keys) then
                return true, s.map
            end
        end
        return false, nil
    elseif kind == "TC" then
        if KLQuest.HasKey(nm, { "mẫu đơn" }) then return true, nil end
        local s516 = KLQuest.SceneName(516)
        if s516 ~= "" and ui.GL(nm) == ui.GL(s516) then return true, nil end
        return false, nil
    end
    return false, nil
end

local function InstCheckCore(st, kind, nowMs, peek)
    local ui = U()
    local sc = ui.GetScene()
    if sc < 0 then
        return st ~= nil and st.instScene ~= nil and (st.instKind == nil or st.instKind == kind)
    end
    local nm = KLQuest.CurSceneName()
    if st and st.instScene ~= nil then
        if sc == st.instScene and (nm == "" or nm == st.instName) then
            if st.instKind == nil or st.instKind == kind then
                return true
            end
            return false
        end
        if not peek then
            st.instScene = nil
            st.instName = nil
            st.instSect = nil
            st.instKind = nil
            st.instClickAt = nil
            st.instMarkKind = nil
            st.outScene = nil
            st.outName = nil
            st.instLogged = nil
            st.instMobsLogged = nil
            if ui.ClearInstScene then ui.ClearInstScene() end
        end
        return false
    end

    if KLQuest.IsRealMap(sc) ~= false then return false end

    local matched = false
    local sect = nil

    if st and st.instClickAt ~= nil and nowMs ~= nil and (st.instMarkKind == nil or st.instMarkKind == kind) then
        local dt = nowMs - st.instClickAt
        if dt < 0 then
            if not peek then st.instClickAt = nil end
        elseif dt <= 15000 then
            local known = KLMapGraph and KLMapGraph.Known and KLMapGraph.Known[sc]
            if sc ~= st.outScene and (nm ~= st.outName or not known) then
                matched = true
                if kind == "AB" then
                    if st.outScene ~= nil and st.outScene >= 0 then
                        sect = st.outScene
                    else
                        local _, ns = MatchInstByName("AB", nm)
                        sect = ns
                    end
                end
            end
        end
    end

    if not matched then
        local okN, ns = MatchInstByName(kind, nm)
        if okN then
            matched = true
            sect = ns
        end
    end

    if not matched then return false end

    if not peek and st then
        st.instScene = sc
        st.instName = nm
        st.instKind = kind
        if kind == "AB" then st.instSect = sect else st.instSect = nil end
        if ui.SetInstScene then ui.SetInstScene(sc, nm) end
    end
    return true
end

function KLQuest.InstCheck(st, kind, nowMs)
    return InstCheckCore(st, kind, nowMs, false)
end

function KLQuest.InstPeek(st, kind, nowMs)
    return InstCheckCore(st, kind, nowMs, true)
end

--- PB-01d: Cộng bù `dt` (ms) cho các mốc thời gian liệt kê trong `keys` của bảng `tbl`, chặn trần `nowMs`.
function KLQuest.ShiftTimers(tbl, keys, dt, nowMs)
    if type(tbl) ~= "table" or type(keys) ~= "table" then return end
    dt = tonumber(dt) or 0
    if dt <= 0 then return end
    nowMs = tonumber(nowMs)
    for _, k in ipairs(keys) do
        if k ~= nil then
            local v = tbl[k]
            if type(v) == "number" then
                v = v + dt
                if nowMs ~= nil and v > nowMs then v = nowMs end
                tbl[k] = v
            end
        end
    end
end

--- Log chẩn đoán 1 lần mỗi lượt vào phó bản + 1 lần dòng quái kèm [danh hiệu].
function KLQuest.InstLog(st, kind, nowMs)
    if not st then return end
    local ui = U()
    local tag = tostring(kind or "PB")
    if not st.instLogged then
        st.instLogged = true
        local sc = st.instScene or ui.GetScene()
        local nm = st.instName or KLQuest.CurSceneName()
        local sw, sh = -1, -1
        if type(GetSceneSize) == "function" then
            local oks, w, h = pcall(GetSceneSize)
            if oks then sw = tonumber(w) or -1 sh = tonumber(h) or -1 end
        end
        local coreRaw = ""
        if type(KL3D_SelfPos) == "function" then
            local okc, r = pcall(KL3D_SelfPos)
            if okc and type(r) == "string" then coreRaw = r end
        end
        local ox, oy = -1, -1
        if Player and type(Player.GetPos) == "function" then
            pcall(function()
                local a, b = Player:GetPos()
                ox = (tonumber(a) or 0) / (ui.COORD_SCALE or 1.6)
                oy = (tonumber(b) or 0) / (ui.COORD_SCALE or 1.6)
            end)
        end
        KLQuest.Log(string.format("[%s] Vào phó bản map %d, size=(%d,%d), Core=%s, cũ=(%.1f,%.1f), tên=",
            tag, tonumber(sc) or -1, sw, sh, (coreRaw ~= "" and coreRaw or "rỗng"), ox, oy), nm)
    end
    if not st.instMobsLogged then
        local mobs = KLQuest.ListMobs(true)
        if mobs and table.getn(mobs) > 0 then
            st.instMobsLogged = true
            local seen, names = {}, {}
            for _, mb in ipairs(mobs) do
                if mb.name and mb.name ~= "" then
                    local lbl = mb.name
                    if mb.title and mb.title ~= "" then
                        lbl = lbl .. "[" .. mb.title .. "]"
                    end
                    if not seen[lbl] then
                        seen[lbl] = true
                        table.insert(names, lbl)
                        if table.getn(names) >= 20 then break end
                    end
                end
            end
            local txt = table.concat(names, ", ")
            if string.len(txt) > 400 then txt = string.sub(txt, 1, 400) end
            KLQuest.Log("[" .. tag .. "] Quái trong phó bản: ", txt)
        end
    end
end

--- Ghi nguyên văn OptionsText() và câu hệ thống mới nhất nếu khác lần ghi trước.
function KLQuest.LogNpcReply(st, name)
    if not st then return end
    local ui = U()
    local opts = (ui.NpcDialogOpen and ui.NpcDialogOpen()) and KLQuest.OptionsText() or ""
    local sysTxt, sysAt = "", 0
    local sm = ui._lastSysMsg
    if type(sm) == "table" then
        sysTxt = tostring(sm.text or "")
        sysAt = tonumber(sm.at) or 0
    elseif type(sm) == "string" then
        sysTxt = sm
    end
    if opts ~= "" and opts ~= st._lastReplyOpts then
        st._lastReplyOpts = opts
        KLQuest.Log(tostring(name or "PB") .. ": NPC trả lời: ", opts)
    end
    if sysTxt ~= "" and (sysTxt ~= st._lastReplySys or (sysAt ~= 0 and sysAt ~= st._lastReplySysAt)) then
        st._lastReplySys = sysTxt
        st._lastReplySysAt = sysAt
        KLQuest.Log(tostring(name or "PB") .. ": tin hệ thống: ", sysTxt)
    end
end

local function StripColorTags(s)
    if type(s) ~= "string" or s == "" then return "" end
    local r = string.gsub(s, "#[cC]%x%x%x%x%x%x", "")
    r = string.gsub(r, "#[%a]", "")
    return Trim(r)
end

local function DictTranslate(code)
    if type(code) ~= "string" or code == "" then return nil end
    if type(GetDictionaryString) ~= "function" then return nil end
    local ok, raw = pcall(GetDictionaryString, code)
    if not ok or type(raw) ~= "string" then return nil end
    local clean = StripColorTags(raw)
    if clean == "" or string.len(clean) < 8 then return nil end
    if string.lower(clean) == string.lower(code) then return nil end
    return clean
end

local function TextHasRefuseCode(rawText, code, ui)
    if type(rawText) ~= "string" or rawText == "" or type(code) ~= "string" or code == "" then
        return false
    end
    if string.find(rawText, code, 1, true) ~= nil then
        return true
    end
    local tr = DictTranslate(code)
    if tr ~= nil then
        local cleanText = ui.GL(StripColorTags(rawText))
        local cleanTr = ui.GL(tr)
        if cleanTr ~= "" and string.find(cleanText, cleanTr, 1, true) ~= nil then
            return true
        end
    end
    return false
end

--- PB-01c (C1): Kiểm tra NPC từ chối theo mã trong văn bản hội thoại đang mở và câu hệ thống MỚI kể từ InstMark.
--- codes: chuỗi mã hoặc mảng chuỗi mã. Trả về (true, nguyên_văn) nếu khớp, (false, nil) nếu không.
function KLQuest.InstRefused(st, codes)
    local ui = U()
    local list = nil
    if type(codes) == "string" then
        list = { codes }
    elseif type(codes) == "table" then
        list = codes
    else
        return false, nil
    end
    if table.getn(list) == 0 then return false, nil end

    if ui.NpcDialogOpen and ui.NpcDialogOpen() then
        local opts = KLQuest.OptionsText()
        if opts ~= "" then
            for _, code in ipairs(list) do
                if TextHasRefuseCode(opts, code, ui) then
                    return true, opts
                end
            end
        end
    end

    if st and st.markSysMsg ~= nil then
        local curSys = ui._lastSysMsg
        if type(curSys) == "table" and curSys ~= st.markSysMsg then
            local stxt = tostring(curSys.text or "")
            if stxt ~= "" then
                for _, code in ipairs(list) do
                    if TextHasRefuseCode(stxt, code, ui) then
                        return true, stxt
                    end
                end
            end
        end
    end

    return false, nil
end

-- ---------------------------------------------------------------------------
-- 06/12 (đợt 2): vào bản đồ / phó bản qua NPC, dùng vật phẩm trong túi, theo điểm trong sổ Q
-- ---------------------------------------------------------------------------
--- Tới NPC n = {scene, x, y, npc}, bấm dòng theo keys1 rồi keys2 (cấp 2, nếu có), Nhận (nếu có bảng Q),
--- chờ tối đa waitMs cho tới khi inside() đúng.
--- Trả "INSIDE" | "FAIL" (đã ghi các dòng hội thoại ra log) | trạng thái đang làm.
function KLQuest.EnterVia(st, n, keys1, keys2, inside, nowMs, name, waitMs)
    local ui = U()
    if inside() then st.clickAt = nil st.q = nil return "INSIDE" end
    if KLQuest.RunQueue(st, nowMs, name) then return tostring(st.qTag or "THAO_TAC") end
    if st.clickAt then
        if nowMs - st.clickAt < (waitMs or 12000) then return "CHO_VAO" end
        local after = ""
        if ui.NpcDialogOpen() then after = KLQuest.OptionsText() end
        KLQuest.Log(tostring(name) .. ": bấm vào nhưng không vào được. Dòng lúc bấm: ", tostring(st.lastOpts) ..
            " || sau khi bấm: " .. tostring(st.lastOpts2 or "") .. " || hiện tại: " .. after)
        ui.NpcClose()
        st.clickAt = nil
        return "FAIL"
    end
    local r = KLQuest.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, tostring(name))
    if r == "KET_CUNG" then return "KET_CUNG" end
    if r ~= "OPEN" then return "DI_" .. r end
    st.lastOpts = KLQuest.OptionsText()
    st.lastOpts2 = nil
    if not KLQuest.ClickQuest(nil, keys1) then
        KLQuest.Log(tostring(name) .. ": NPC không có dòng phù hợp. Các dòng: ", st.lastOpts)
        ui.NpcClose()
        return "FAIL"
    end
    KLQuest.Queue(st, {
        function()
            if U().NpcDialogOpen() then
                st.lastOpts2 = KLQuest.OptionsText()
                KLQuest.ClickQuest(nil, keys2)
            end
        end,
        function() KLQuest.Call("QuestFrameAcceptClicked") end,
        function(t) st.clickAt = t end,
    }, nowMs, "BAM_VAO")
    return "BAM_VAO"
end

--- Ô túi đầu tiên có tên chứa một trong các từ khoá (UTF-8). Trả slot, action, tên (mã game) hoặc nil.
function KLQuest.FindBagItem(keys)
    local ui = U()
    local mx = 60
    if ui.BagMax then mx = ui.BagMax() end
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if act and ui.ActionId(act) > 0 then
            local nm = ui.BagItemName(act, i)
            if nm ~= "" and KLQuest.HasKey(nm, keys) then return i, act, nm end
        end
    end
    return nil
end
--- Dùng vật phẩm (hàm dùng vật phẩm của game, như bấm chuột phải). Trả tên vật phẩm, đã dùng được không.
function KLQuest.UseBagItem(keys)
    local i, act, nm = KLQuest.FindBagItem(keys)
    if not i then return nil, false end
    local ok = U().ActivateBagItem(act, i)
    return nm, ok
end

--- Theo một Q trong sổ: điểm _INFOAIM có NPC thì nói chuyện (bấm dòng tên Q, Continue, Complete),
--- không có NPC ở điểm thì đánh quanh điểm. Trả trạng thái (không tiền tố).
function KLQuest.FollowAim(st, m, radius, nowMs, key)
    local aim = KLQuest.ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            KLQuest.Log("sổ Q không có toạ độ, chưa biết làm. Q ", m.name .. ": " .. m.memo)
        end
        return "KHONG_DOC_DUOC_DIEM"
    end
    if aim.scene < 0 then aim.scene = U().GetScene() end
    local k = m.id .. ":" .. aim.x .. "," .. aim.y
    if m.done then k = k .. ":d" end
    if st.aimKey ~= k then st.aimKey = k st.aimTalk = 0 st.talkTry = 0 end
    if st.aimTalk < 2 then
        local target = KLQuest.Between(m.memo, "#R", "#W") or ""
        if m.done then target = "" end
        local r = KLQuest.TalkAtRaw(aim.x, aim.y, aim.scene, target, nowMs, key or "follow_aim", 6)
        if r == "KET_CUNG" then
            return "KET_CUNG"
        elseif r == "KHONG_THAY_NPC" then
            st.aimTalk = 2
        elseif r ~= "OPEN" then
            if string.sub(r, 1, 3) == "MO_" then st.talkTry = (st.talkTry or 0) + 1 end
            if (st.talkTry or 0) > 6 then st.talkTry = 0 st.aimTalk = st.aimTalk + 1 end
            return "DI_" .. r
        else
            st.aimTalk = st.aimTalk + 1
            st.talkTry = 0
            KL3DUI.SetAutoTrain(false)
            KLQuest.Log("nói với NPC ở điểm Q. Các dòng: ", KLQuest.OptionsText())
            KLQuest.ClickQuest(m.name, nil)
            KLQuest.Queue(st, {
                function() KLQuest.Call("QuestFrameMissionContinue", 1) end,
                function() KLQuest.Call("QuestFrameMissionComplete", 0) end,
                function() KLQuest.Call("QuestFrameAcceptClicked") end,
                function() U().NpcClose() end,
            }, nowMs, "NOI_NPC_DIEM")
            return "NOI_NPC_DIEM"
        end
    end
    if m.done then
        KL3DUI.SetAutoTrain(false)
        return "DIEM_TRA_KHONG_CO_NPC"
    end
    return KLQuest.Fight(st, m.memo, aim, radius, nowMs)
end

-- ---------------------------------------------------------------------------
-- Đọc danh sách quái từ Core KL3D_ListMobs ("sid,x,y,hp,flag,tên;...")
-- withTitle == true: đọc thêm danh hiệu từ KL3D_MobTitles (nếu Core có) ghép theo sid.
-- ---------------------------------------------------------------------------
function KLQuest.ListMobs(withTitle)
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, s = pcall(KL3D_ListMobs)
    if not ok or type(s) ~= "string" then return nil end
    local titles = nil
    if withTitle == true then
        if type(KL3D_MobTitles) == "function" then
            local okt, ts, tst = pcall(KL3D_MobTitles)
            KLQuest._mobTitleStatus = okt and tostring(tst or "") or "ERR"
            if okt and type(ts) == "string" and ts ~= "" then
                titles = {}
                for sid, ttl in string.gfind(ts, "(%-?%d+),([^;]*)") do
                    if ttl ~= "" then
                        titles[tonumber(sid)] = ttl
                    end
                end
            end
        else
            KLQuest._mobTitleStatus = "CORE_CU"
        end
    end
    local out = {}
    for sid, x2, y2, hp, flag, nm in string.gfind(s, "(%-?%d+),([%d%.%-]+),([%d%.%-]+),(%-?%d+),(%-?%d+),([^;]*)") do
        if nm ~= "" then
            local id = tonumber(sid)
            table.insert(out, {
                sid = id,
                x = tonumber(x2) or 0,
                y = tonumber(y2) or 0,
                hp = tonumber(hp) or -1,
                flag = tonumber(flag) or 0,
                name = nm,
                title = titles and titles[id] or nil,
            })
        end
    end
    return out
end

local function HasAliveMobNear(mobs, px, py, radius, ui)
    if not mobs then return false end
    local petSkip = {}
    if ui.MyPetNames then
        local okp, res = pcall(ui.MyPetNames)
        if okp and type(res) == "table" then petSkip = res end
    end
    for _, mb in ipairs(mobs) do
        if mb.flag == 0 and mb.hp ~= 0 and not petSkip[mb.name] then
            if ui.Dist(px, py, mb.x, mb.y) <= radius then
                return true
            end
        end
    end
    return false
end

--- Đánh + đi lang thang theo iAuto (dòng 28955 + method_62/method_423).
--- noWander = true: không bao giờ đi lang thang (Túc Cầu). Trả chuỗi trạng thái có tiền tố tag.
function KLQuest.WanderFight(st, scene, radius, nowMs, tag, noWander)
    local ui = U()
    radius = tonumber(radius) or 15
    tag = tostring(tag or "WF")
    local px, py = ui.GetPos()

    if not st.enterAt then
        st.enterAt = nowMs
        st.cx, st.cy = px, py
        st.lastFightAt = nowMs
        st.lpX, st.lpY = px, py
        st.stillAt = nowMs
        st.wanders = 0
    end

    if px ~= nil and py ~= nil then
        if st.lpX == nil or st.lpY == nil or ui.Dist(px, py, st.lpX, st.lpY) > 0.5 then
            st.lpX, st.lpY = px, py
            st.stillAt = nowMs
        end
    end
    if not st.stillAt then st.stillAt = nowMs end

    local mobs = KLQuest.ListMobs()
    if not st.mobsLogged and mobs and table.getn(mobs) > 0 then
        st.mobsLogged = true
        local seen, names = {}, {}
        for _, mb in ipairs(mobs) do
            if mb.name and mb.name ~= "" and not seen[mb.name] then
                seen[mb.name] = true
                table.insert(names, mb.name)
                if table.getn(names) >= 20 then break end
            end
        end
        local txt = table.concat(names, ", ")
        if string.len(txt) > 400 then txt = string.sub(txt, 1, 400) end
        KLQuest.Log(tag .. ": quái trong scene: ", txt)
    end

    if ui.NpcDialogOpen() then ui.NpcClose() end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        ui.SetAutoTrain(false)
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return tag .. "_XUONG_NGUA" end
    end

    local hasMob = HasAliveMobNear(mobs, px, py, radius, ui)
    if not noWander and st.wx and st.wy then
        if hasMob then
            st.wx, st.wy, st.wAt = nil, nil, nil
            st.cx, st.cy = px, py
            st.lastFightAt = nowMs
            st.fought = true
            st.wanders = 0
        else
            ui.SetAutoTrain(false)
            local _, m = GAutoAdapter.MoveTo(st.wx, st.wy, scene, nowMs, 3)
            if m == "ARRIVED" or m == "KET_CUNG" or (nowMs - (st.wAt or nowMs)) >= 25000 then
                st.wx, st.wy, st.wAt = nil, nil, nil
                st.cx, st.cy = px, py
                -- KHÔNG đặt lại lastFightAt (đứng yên 3 s mà vẫn rảnh thì đi tiếp ngay như iAuto)
            else
                if not st.pickAt or nowMs - st.pickAt >= 3000 then
                    st.pickAt = nowMs
                    if ui.PickAll then pcall(ui.PickAll) end
                end
                return tag .. "_DI_LANG_THANG"
            end
        end
    end

    __KL3D_OUT = nil
    pcall(ui.FightStep, false, radius, -1, st.cx, st.cy, nowMs)
    local fOut = tostring(__KL3D_OUT or "")
    local fUp = string.upper(fOut)
    local fightActive = (fOut ~= "")
        and (not string.find(fUp, "KHONG", 1, true))
        and (not string.find(fUp, "NONE", 1, true))
        and (not string.find(fUp, "IDLE", 1, true))

    local isFighting
    if mobs ~= nil then
        isFighting = hasMob
    else
        isFighting = fightActive
    end
    if isFighting then
        st.lastFightAt = nowMs
        st.fought = true
        st.wanders = 0
    elseif fOut == "NHAT" then
        st.lastFightAt = nowMs
    end

    if not st.pickAt or nowMs - st.pickAt >= 3000 then
        st.pickAt = nowMs
        if ui.PickAll then pcall(ui.PickAll) end
    end

    local idleMs = nowMs - (st.lastFightAt or nowMs)
    if (not noWander) and (idleMs >= 20000) and (nowMs - st.enterAt >= 12000) and (nowMs - st.stillAt >= 3000) and not st.wx then
        local ix = math.floor((tonumber(px) or 0) + 0.5)
        local iy = math.floor((tonumber(py) or 0) + 0.5)
        local dx = math.random(-40, 40)
        local tx, ty
        if idleMs >= 60000 then
            local rem = 1600 - dx * dx
            if rem < 0 then rem = 0 end
            local dy = math.floor(math.sqrt(rem))
            if math.random(0, 1) == 0 then dy = -dy end
            tx = ix + dx
            ty = iy + dy
        else
            tx = ix + dx
            ty = iy + math.random(-40, 40)
        end
        if tx < 5 then tx = 5 end
        if ty < 5 then ty = 5 end
        if type(GetSceneSize) == "function" then
            local oks, w, h = pcall(GetSceneSize)
            w = tonumber(w)
            h = tonumber(h)
            if oks and w and h and w > 10 and h > 10 then
                local mx = math.floor(w) - 5
                local my = math.floor(h) - 5
                if tx > mx then tx = mx end
                if ty > my then ty = my end
            end
        end
        st.wx = tx
        st.wy = ty
        st.wAt = nowMs
        st.wanders = (st.wanders or 0) + 1
        ui.SetAutoTrain(false)
        if idleMs >= 60000 then
            KLQuest.Log(tag .. ": rảnh " .. tostring(math.floor(idleMs / 1000)) .. " s (vòng 40), đi tới (" .. tostring(tx) .. "," .. tostring(ty) .. ")")
        else
            KLQuest.Log(tag .. ": rảnh 20 s, đi tới (" .. tostring(tx) .. "," .. tostring(ty) .. ")")
        end
        return tag .. "_DI_LANG_THANG"
    end

    return tag .. "_DANH_" .. fOut
end
