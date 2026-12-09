-- ============================================================================
-- Trừng Ác (demo, 06/12; gộp dùng chung KLQuest 09/12 - Mục 3B).
-- NPC giao Q trên Kiếm Long (Tiên nhân chỉ lộ): Phó Kiếp Sinh "Tận sức trừ ác", Đại Lý (50,175).
-- GAutoFree "Auto Trừng Ác từ A -> Z": nhận Q -> tới điểm -> đánh -> về trả -> nhận tiếp.
--
-- Vòng làm:
--   NHAN : chưa có Q => tới Phó Kiếp Sinh (đi liên map bằng sơ đồ Tiên nhân chỉ lộ), bấm dòng có chữ
--          "trừ ác"/"trừng ác"/"tận sức", bấm Nhận. Q mới xuất hiện trong sổ thì nhớ mã Q (Display 7).
--          Nhận hụt 2 lần liền => dừng và ghi các dòng hội thoại ra log.
--   LAM  : đọc sổ Q (KLQuest.ParseAim): điểm _INFOAIMx,y,scene và tên mục tiêu #R..#W;
--          tới điểm, đánh bằng KLQuest.Fight (xuống ngựa, bấm mục tiêu, nhặt bọc).
--   TRA  : Q xong (biến 0 = 1) => về NPC, bấm dòng tên Q, Continue, Complete.
--   Q thất bại (biến 0 = 2) => dừng.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModTrungAc = ModTrungAc or {}
ModTrungAc.Config = ModTrungAc.Config or {}
local C = ModTrungAc.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModTrungAc.VER = "TA-2 KLQuest (09/12)"
ModTrungAc.GIVER = { scene = 2, x = 50, y = 175, npc = "Phó Kiếp Sinh" }
ModTrungAc.KEYS = { "trừ ác", "trừng ác", "tận sức" }
ModTrungAc.State = { tries = 0, rounds = 0 }

local function U() return KL3DUI end
local function Q() return KLQuest end

local function FindMission(list)
    local st = ModTrungAc.State
    local m = Q().ById(list, st.misId)
    if m then return m end
    for _, x in ipairs(list) do
        if Q().HasKey(x.name, ModTrungAc.KEYS) then return x end
    end
    return nil
end

local function TalkGiver(nowMs)
    local g = ModTrungAc.GIVER
    return Q().TalkAt(g.x, g.y, g.scene, g.npc, nowMs, "trung_ac")
end

local function Stop(why)
    local st = ModTrungAc.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Q().Log("Trừng Ác: DỪNG - ", why)
    return "TA_DUNG_" .. why
end

function ModTrungAc.Reset()
    ModTrungAc.State = { tries = 0, rounds = 0 }
end

function ModTrungAc.Step(nowMs)
    if not C.Enabled then return "TA_OFF" end
    if not KLQuest then return "TA_NO_KLQUEST" end
    local st = ModTrungAc.State
    if Q().RunQueue(st, nowMs, "Trừng Ác") then return "TA_" .. tostring(st.qTag or "THAO_TAC") end

    local list = Q().ReadMissions()
    local m = FindMission(list)

    -- Vừa nhận: Q mới trong sổ => nhớ mã Q; không có => nhận hụt
    if st.accepting then
        st.accepting = nil
        local newM = Q().NewMission(list, st.before or {})
        if newM then
            st.misId = newM.id
            st.tries = 0
            Q().Log("Trừng Ác: đã nhận Q ", newM.name)
            m = newM
        elseif not m then
            st.tries = (st.tries or 0) + 1
            Q().Log("Trừng Ác: nhận hụt lần " .. st.tries .. ". Dòng hội thoại lúc đó: ", st.lastOpts or "")
            if st.tries >= 2 then return Stop("KHONG_NHAN_DUOC") end
        end
    end

    if not m then
        -- NHAN
        KL3DUI.SetAutoTrain(false)
        local r = TalkGiver(nowMs)
        if r ~= "OPEN" then return "TA_NHAN_" .. r end
        st.before = Q().Snapshot(list)
        st.lastOpts = Q().OptionsText()
        if not Q().ClickQuest(nil, { ModTrungAc.KEYS }) then
            U().NpcClose()
            Q().Log("Trừng Ác: NPC không có dòng Trừng Ác. Các dòng: ", st.lastOpts)
            return Stop("KHONG_THAY_DONG_Q")
        end
        Q().Queue(st, {
            function() Q().Call("QuestFrameAcceptClicked") end,
            function() U().NpcClose() end,
            function() st.accepting = true end,
        }, nowMs, "NHAN_Q")
        return "TA_NHAN_Q"
    end

    if m.fail then return Stop("Q_THAT_BAI") end

    if m.done then
        -- TRA
        KL3DUI.SetAutoTrain(false)
        local r = TalkGiver(nowMs)
        if r ~= "OPEN" then return "TA_TRA_" .. r end
        if not Q().ClickQuest(m.name, { ModTrungAc.KEYS }) then
            Q().Log("Trừng Ác: không thấy dòng trả Q. Các dòng: ", Q().OptionsText())
            U().NpcClose()
            return Stop("KHONG_THAY_DONG_TRA")
        end
        st.rounds = (st.rounds or 0) + 1
        Q().Queue(st, {
            function() Q().Call("QuestFrameMissionContinue", 1) end,
            function() Q().Call("QuestFrameMissionComplete", 0) end,
            function() U().NpcClose() Q().Log("Trừng Ác: trả Q xong, vòng " .. st.rounds) end,
        }, nowMs, "TRA_Q")
        return "TA_TRA_Q"
    end

    -- LAM
    local aim = Q().ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            Q().Log("Trừng Ác: sổ Q không có toạ độ, chưa biết làm. Nội dung: ", m.memo)
        end
        return "TA_KHONG_DOC_DUOC_DIEM"
    end
    if aim.scene < 0 then aim.scene = U().GetScene() end
    return "TA_" .. Q().Fight(st, m.memo, aim, C.BanKinh, nowMs)
end
