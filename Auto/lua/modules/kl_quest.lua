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

function KLQuest.Call(name, a)
    local f = _G[name]
    if type(f) ~= "function" then return end
    if a == nil then pcall(f) else pcall(f, a) end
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
    local _, _, x, y, sc = string.find(memo or "", "_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x then return nil end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc) }
end
--- Trả mọi _INFOAIM trong memo dạng { { x, y, scene, name }, ... } (dùng string.find lặp, không gmatch).
function KLQuest.AllAims(memo)
    local out = {}
    local s = tostring(memo or "")
    local pos = 1
    while true do
        local i1, i2, x, y, sc = string.find(s, "_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)", pos)
        if not i1 then break end
        local nm = ""
        if string.sub(s, i2 + 1, i2 + 1) == "," then
            local e = string.find(s, "}", i2 + 2, true)
            if e then
                nm = string.sub(s, i2 + 2, e - 1)
                nm = string.gsub(nm, "^%s+", "")
                nm = string.gsub(nm, "%s+$", "")
                pos = e + 1
            else
                pos = i2 + 1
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
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
    end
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
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
    end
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
-- Player:GetData("MEMPAI") -> map phái (TLBB: 0 TL, 1 MG, 2 CB, 3 VĐ, 4 NM, 5 TT, 6 TLong, 7 TS, 8 TD)
KLQuest.MENPAI_MAP = { [0] = 9, [1] = 11, [2] = 10, [3] = 12, [4] = 15, [5] = 16, [6] = 13, [7] = 17, [8] = 14 }
function KLQuest.MySectMap()
    local mp = -1
    pcall(function() mp = tonumber(Player:GetData("MEMPAI")) or -1 end)
    return KLQuest.MENPAI_MAP[mp]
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
