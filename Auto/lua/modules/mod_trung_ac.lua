-- ============================================================================
-- Trừng Ác (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 4.
-- NPC giao Q trên Kiếm Long (Tiên nhân chỉ lộ): Phó Kiếp Sinh "Tận sức trừ ác", Đại Lý (50,175).
-- GAutoFree "Auto Trừng Ác từ A -> Z": nhận Q -> tới điểm -> đánh -> về trả -> nhận tiếp.
--
-- Vòng làm (chưa thử trên Kiếm Long, nên ghi "(demo)" trên GUI):
--   NHAN : chưa có Q => tới Phó Kiếp Sinh (đi liên map bằng sơ đồ Tiên nhân chỉ lộ), bấm dòng có chữ
--          "trừ ác"/"trừng ác", bấm Nhận. Q mới xuất hiện trong sổ thì nhớ mã Q (Display 7) để nhận ra ở vòng sau.
--          Nhận hụt 2 lần liền => dừng (hết lượt / sai dòng) và ghi các dòng hội thoại ra log.
--   LAM  : đọc sổ Q (DataPool:GetPlayerMission_Memo): điểm _INFOAIMx,y,scene và tên mục tiêu #R..#W;
--          tới điểm, đánh bằng module đánh chung (KL3DUI.FightStep) trong bán kính, bấm vào mục tiêu bằng
--          Player:TalkToNpc (= cú bấm chuột của game), nhặt bọc bằng PlayerPackage:PickAllItem.
--          Sổ Q không có toạ độ => ghi memo ra log một lần, đứng yên (cần Sandy gửi nội dung Q).
--   TRA  : Q xong (biến 0 = 1) => về NPC, bấm dòng tên Q, Continue, Complete.
--   Q thất bại (biến 0 = 2) => dừng.
-- Đường Core / Lua: tìm NPC bằng Core KL3D_FindNpc; hội thoại / nhận / trả Q bằng Lua của game
--   (QuestFrame*), vì chưa dò hàm C++ tương ứng.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModTrungAc = ModTrungAc or {}
ModTrungAc.Config = ModTrungAc.Config or {}
local C = ModTrungAc.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModTrungAc.VER = "TA-1 demo (06/12)"
ModTrungAc.GIVER = { scene = 2, x = 50, y = 175, npc = "Phó Kiếp Sinh" }
ModTrungAc.KEYS = { "trừ ác", "trừng ác", "tận sức" }
ModTrungAc.State = { tries = 0, rounds = 0 }

local function U() return KL3DUI end
local function Log(msg, raw)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local s = tostring(msg or "")
    if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
    GAutoAdapter.Log(s .. tostring(raw or ""))
end
local function HasKey(text)
    local low = U().GL(text or "")
    for _, w in ipairs(U().K(ModTrungAc.KEYS)) do
        if w ~= "" and string.find(low, w, 1, true) then return true end
    end
    return false
end
local function Call(name, a)
    local f = _G[name]
    if type(f) ~= "function" then return end
    if a == nil then pcall(f) else pcall(f, a) end
end

-- ---------------------------------------------------------------------------
-- Sổ nhiệm vụ
-- ---------------------------------------------------------------------------
local function ReadMissions()
    local out = {}
    if not DataPool then return out end
    for i = 0, 19 do
        local ok, name, memo = pcall(function() return DataPool:GetPlayerMission_Memo(i) end)
        if ok and name and tostring(name) ~= "" then
            local id, v0 = -1, 0
            pcall(function() id = tonumber(DataPool:GetPlayerMission_Display(i, 7)) or -1 end)
            pcall(function() v0 = tonumber(DataPool:GetPlayerMission_Variable(i, 0)) or 0 end)
            table.insert(out, { idx = i, name = tostring(name), memo = tostring(memo or ""), id = id, done = (v0 == 1), fail = (v0 == 2) })
        end
    end
    return out
end
local function FindMission(list)
    local st = ModTrungAc.State
    for _, m in ipairs(list) do
        if st.misId and st.misId >= 0 and m.id == st.misId then return m end
    end
    for _, m in ipairs(list) do
        if HasKey(m.name) then return m end
    end
    return nil
end
local function ParseAim(memo)
    local _, _, x, y, sc = string.find(memo or "", "_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x then return nil end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc) }
end
local function Between(memo, a, b)
    local _, _, v = string.find(memo or "", a .. "(.-)" .. b)
    if not v then return nil end
    v = string.gsub(v, "^%s+", "")
    return (string.gsub(v, "%s+$", ""))
end

-- ---------------------------------------------------------------------------
-- Hàng đợi thao tác cách nhau ~1 s
-- ---------------------------------------------------------------------------
local function Queue(list, nowMs)
    local st = ModTrungAc.State
    st.q = list st.qi = 1 st.qAt = nowMs st.qWait = 0
end
local function RunQueue(nowMs)
    local st = ModTrungAc.State
    if not st.q then return false end
    if nowMs < (st.qAt or 0) then return true end
    local f = st.q[st.qi]
    if not f then st.q = nil return false end
    local okc, r = pcall(f, nowMs)
    if not okc then Log("Trừng Ác: lỗi thao tác ", tostring(r)) st.q = nil return false end
    if r == "WAIT" then
        st.qWait = st.qWait + 1
        if st.qWait > 150 then Log("Trừng Ác: chờ quá lâu, bỏ lượt này.") st.q = nil return false end
        st.qAt = nowMs + 400
        return true
    end
    st.qWait = 0
    st.qi = st.qi + 1
    st.qAt = nowMs + 1000
    return true
end

-- Tới NPC giao Q rồi mở hội thoại. Trả "OPEN" hoặc trạng thái đang đi.
local function TalkGiver(nowMs)
    local ui = U()
    local g = ModTrungAc.GIVER
    if ui.NpcDialogOpen() then return "OPEN" end
    local px, py = ui.GetPos()
    if ui.GetScene() ~= g.scene or ui.Dist(px, py, g.x, g.y) > 4 then
        local _, m = GAutoAdapter.MoveTo(g.x, g.y, g.scene, nowMs, 3)
        if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "XUONG_NGUA" end
    end
    local npc = ui.NpcFind(ui.ToGame(g.npc), g.x, g.y, 8)
    if not npc then npc = ui.NpcFind("", g.x, g.y, 4) end
    if not npc then return "KHONG_THAY_NPC" end
    local okt, why = ui.NpcTalk(npc, nowMs, "trung_ac")
    if okt then return "OPEN" end
    return "MO_" .. tostring(why)
end
local function StepTalk()
    return function(n) if TalkGiver(n) == "OPEN" then return nil end return "WAIT" end
end
local function OptionsText()
    local parts = {}
    for _, o in ipairs(U().NpcOptions()) do table.insert(parts, tostring(o.i) .. ":" .. tostring(o.script) .. "," .. tostring(o.opt) .. " " .. tostring(o.text)) end
    return table.concat(parts, " / ")
end
-- Bấm dòng có chữ Q (tên Q trong sổ nếu có, không thì từ khoá)
local function ClickQuest(name)
    local ui = U()
    for _, o in ipairs(ui.NpcOptions()) do
        if (name and name ~= "" and string.find(o.text, name, 1, true)) or HasKey(o.text) then
            ui.NpcClick(o.i, o.script, o.opt)
            return true
        end
    end
    return false
end

local function Stop(why)
    local st = ModTrungAc.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Log("Trừng Ác: DỪNG - ", why)
    return "TA_DUNG_" .. why
end

local function Fight(m, aim, nowMs)
    local st = ModTrungAc.State
    local ui = U()
    __KL3D_OUT = nil
    pcall(ui.FightStep, true, tonumber(C.BanKinh) or 15, aim.scene, aim.x, aim.y, nowMs)
    local out = tostring(__KL3D_OUT or "")
    if out == "TRAIN" and ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
        KL3DUI.SetAutoTrain(false)
        GAutoAdapter.Ride(false, nowMs)
        return "TA_DANH_XUONG_NGUA"
    end
    if out == "TRAIN" and (not st.fightAt or nowMs - st.fightAt >= 3000) then
        st.fightAt = nowMs
        -- bấm vào đúng mục tiêu #R..#W (tên trong sổ Q), không có tên thì đối tượng gần điểm nhất
        local target = Between(m.memo, "#R", "#W") or ""
        local npc = nil
        if target ~= "" then npc = ui.NpcFind(target, aim.x, aim.y, 20) end
        if not npc then npc = ui.NpcFind("", aim.x, aim.y, 6) end
        if npc and Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(npc.sid) end) end
        if ui.PickAll then pcall(ui.PickAll) end
        if ui.NpcDialogOpen() then ui.NpcClose() end
    end
    return "TA_DANH_" .. out
end

function ModTrungAc.Reset()
    ModTrungAc.State = { tries = 0, rounds = 0 }
end

function ModTrungAc.Step(nowMs)
    if not C.Enabled then return "TA_OFF" end
    local st = ModTrungAc.State
    if RunQueue(nowMs) then return "TA_" .. tostring(st.qTag or "THAO_TAC") end

    local list = ReadMissions()
    local m = FindMission(list)

    -- Vừa nhận: Q mới trong sổ => nhớ mã Q; không có => nhận hụt
    if st.accepting then
        st.accepting = nil
        local newM = nil
        for _, x in ipairs(list) do
            if not st.before[x.idx .. ":" .. x.id] then newM = x end
        end
        if newM then
            st.misId = newM.id
            st.tries = 0
            Log("Trừng Ác: đã nhận Q ", newM.name)
            m = newM
        elseif not m then
            st.tries = st.tries + 1
            Log("Trừng Ác: nhận hụt lần " .. st.tries .. ". Dòng hội thoại lúc đó: ", st.lastOpts or "")
            if st.tries >= 2 then return Stop("KHONG_NHAN_DUOC") end
        end
    end

    if not m then
        -- NHAN
        KL3DUI.SetAutoTrain(false)
        local r = TalkGiver(nowMs)
        if r ~= "OPEN" then return "TA_NHAN_" .. r end
        st.before = {}
        for _, x in ipairs(list) do st.before[x.idx .. ":" .. x.id] = true end
        st.lastOpts = OptionsText()
        if not ClickQuest(nil) then
            U().NpcClose()
            Log("Trừng Ác: NPC không có dòng Trừng Ác. Các dòng: ", st.lastOpts)
            return Stop("KHONG_THAY_DONG_Q")
        end
        st.qTag = "NHAN_Q"
        Queue({
            function() Call("QuestFrameAcceptClicked") end,
            function() U().NpcClose() end,
            function() st.accepting = true end,
        }, nowMs)
        return "TA_NHAN_Q"
    end

    if m.fail then return Stop("Q_THAT_BAI") end

    if m.done then
        -- TRA
        KL3DUI.SetAutoTrain(false)
        local r = TalkGiver(nowMs)
        if r ~= "OPEN" then return "TA_TRA_" .. r end
        if not ClickQuest(m.name) then
            Log("Trừng Ác: không thấy dòng trả Q. Các dòng: ", OptionsText())
            U().NpcClose()
            return Stop("KHONG_THAY_DONG_TRA")
        end
        st.qTag = "TRA_Q"
        st.rounds = st.rounds + 1
        Queue({
            function() Call("QuestFrameMissionContinue", 1) end,
            function() Call("QuestFrameMissionComplete", 0) end,
            function() U().NpcClose() Log("Trừng Ác: trả Q xong, vòng " .. st.rounds) end,
        }, nowMs)
        return "TA_TRA_Q"
    end

    -- LAM
    local aim = ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            Log("Trừng Ác: sổ Q không có toạ độ, chưa biết làm. Nội dung: ", m.memo)
        end
        return "TA_KHONG_DOC_DUOC_DIEM"
    end
    if aim.scene < 0 then aim.scene = U().GetScene() end
    return Fight(m, aim, nowMs)
end
