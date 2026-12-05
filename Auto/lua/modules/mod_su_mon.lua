-- ============================================================================
-- Quest Sư Môn (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 15.
-- GAutoFree "Auto Nhiệm Vụ Sư Môn từ A -> Z" (đọc Q qua Alt+Q). Ở đây đọc thẳng sổ Q bằng DataPool, không cần Alt+Q.
-- NPC giao Q (Tiên nhân chỉ lộ của Kiếm Long), theo phái của nhân vật (Player:GetData("MEMPAI")):
--   Thiếu Lâm Tuệ Phương 9 (96,82)    Cái Bang Hồng Thông 10 (92,77)     Minh Giáo Lâm Nham 11 (98,105)
--   Võ Đang Trương Trung Hành 12 (78,95)  Thiên Long Bản Phàm 13 (95,88)  Tiêu Dao Tần Quán 14 (119,152)
--   Nga My Mãnh Long 15 (95,86)       Tinh Túc Vương Ngạn 16 (96,92)     Thiên Sơn Phù Mẫn Nghi 17 (95,60)
-- Vòng làm:
--   NHAN : tới NPC phái (đi liên map bằng sơ đồ), bấm dòng "sư môn" / "nhiệm vụ môn phái" / "nhiệm vụ",
--          bấm tiếp nếu có cấp 2, Nhận. Q mới trong sổ => nhớ mã Q (giữ qua lần nạp lại module).
--   LAM  : điểm _INFOAIM trong memo. Q đánh (cướp/tiêu diệt/đánh bại/...) hoặc không nói được với NPC ở điểm
--          => đánh bằng module chung quanh điểm, bấm vào mục tiêu #R..#W, nhặt bọc. Còn lại => nói với NPC ở
--          điểm, bấm dòng tên Q rồi bấm hết các dòng (iAuto). Không có điểm => ghi memo ra log, đứng yên.
--   TRA  : Q xong => về NPC phái, bấm dòng tên Q, Continue, Complete.
--   Dừng (SM_DUNG_*): không rõ phái, nhận hụt 2 lần, Q thất bại, NPC không có dòng Q (ghi các dòng ra log).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModSuMon = ModSuMon or {}
ModSuMon.Config = ModSuMon.Config or {}
local C = ModSuMon.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModSuMon.VER = "SM-1 demo (06/12)"
ModSuMon.GIVER = {
    [9]  = { npc = "Tuệ Phương",        x = 96,  y = 82 },
    [10] = { npc = "Hồng Thông",        x = 92,  y = 77 },
    [11] = { npc = "Lâm Nham",          x = 98,  y = 105 },
    [12] = { npc = "Trương Trung Hành", x = 78,  y = 95 },
    [13] = { npc = "Bản Phàm",          x = 95,  y = 88 },
    [14] = { npc = "Tần Quán",          x = 119, y = 152 },
    [15] = { npc = "Mãnh Long",         x = 95,  y = 86 },
    [16] = { npc = "Vương Ngạn",        x = 96,  y = 92 },
    [17] = { npc = "Phù Mẫn Nghi",      x = 95,  y = 60 },
}
ModSuMon.ACCEPT_KEYS = { { "sư môn" }, { "nhiệm vụ môn phái", "nhiệm vụ phái", "nhiệm vụ sư" }, { "nhiệm vụ" } }
ModSuMon.FIGHT_KEYS = { "cướp", "đoạt lại", "tiêu diệt", "đánh bại", "trừng trị", "giết", "dạy dỗ", "thu phục", "đánh" }
-- Nhớ mã Q qua lần nạp lại file (bảng này không bị tạo lại)
ModSuMon.Mem = ModSuMon.Mem or {}
ModSuMon.State = { tries = 0, rounds = 0 }

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Sư Môn: " .. tostring(msg or ""), raw) end

local function Stop(why)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Log("DỪNG - ", why)
    return "SM_DUNG_" .. why
end

function ModSuMon.Reset()
    ModSuMon.State = { tries = 0, rounds = 0 }
end

local function TalkGiver(sect, nowMs)
    local g = ModSuMon.GIVER[sect]
    return Q.TalkAt(g.x, g.y, sect, g.npc, nowMs, "su_mon")
end

local function Accept(sect, list, nowMs)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    local r = TalkGiver(sect, nowMs)
    if r ~= "OPEN" then return "SM_NHAN_" .. r end
    st.before = Q.Snapshot(list)
    st.lastOpts = Q.OptionsText()
    if not Q.ClickQuest(nil, ModSuMon.ACCEPT_KEYS) then
        U().NpcClose()
        Log("NPC không có dòng nhận Q. Các dòng: ", st.lastOpts)
        return Stop("KHONG_THAY_DONG_Q")
    end
    Q.Queue(st, {
        -- cấp 2 (nếu có): dòng có chữ sư môn / nhiệm vụ
        function()
            if U().NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                Q.ClickQuest(nil, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] })
            end
        end,
        function() Q.Call("QuestFrameAcceptClicked") end,
        function() U().NpcClose() end,
        function() st.accepting = true end,
    }, nowMs, "NHAN_Q")
    return "SM_NHAN_Q"
end

local function Return(sect, m, nowMs)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    local r = TalkGiver(sect, nowMs)
    if r ~= "OPEN" then return "SM_TRA_" .. r end
    if not Q.ClickQuest(m.name, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] }) then
        Log("không thấy dòng trả Q. Các dòng: ", Q.OptionsText())
        U().NpcClose()
        return Stop("KHONG_THAY_DONG_TRA")
    end
    st.rounds = st.rounds + 1
    Q.Queue(st, {
        function() Q.Call("QuestFrameMissionContinue", 1) end,
        function() Q.Call("QuestFrameMissionComplete", 0) end,
        function() U().NpcClose() Log("trả Q xong, vòng " .. st.rounds) end,
    }, nowMs, "TRA_Q")
    return "SM_TRA_Q"
end

local function Work(m, nowMs)
    local st = ModSuMon.State
    local aim = Q.ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            Log("sổ Q không có toạ độ, chưa biết làm. Nội dung: ", m.memo)
        end
        return "SM_KHONG_DOC_DUOC_DIEM"
    end
    if aim.scene < 0 then aim.scene = U().GetScene() end
    local key = m.id .. ":" .. aim.x .. "," .. aim.y
    if st.aimKey ~= key then st.aimKey = key st.aimTalk = 0 end
    local fightQ = Q.HasKey(m.memo, ModSuMon.FIGHT_KEYS) or Q.HasKey(m.name, ModSuMon.FIGHT_KEYS)
    if not fightQ and st.aimTalk < 2 then
        local target = Q.Between(m.memo, "#R", "#W") or ""
        local r = Q.TalkAtRaw(aim.x, aim.y, aim.scene, target, nowMs, "su_mon_aim", 6)
        if r == "KHONG_THAY_NPC" then
            st.aimTalk = 2
            return "SM_DIEM_KHONG_CO_NPC"
        end
        if r ~= "OPEN" then
            if string.sub(r, 1, 3) == "MO_" then st.talkTry = (st.talkTry or 0) + 1 end
            if (st.talkTry or 0) > 6 then st.talkTry = 0 st.aimTalk = st.aimTalk + 1 end
            return "SM_LAM_" .. r
        end
        st.aimTalk = st.aimTalk + 1
        st.talkTry = 0
        KL3DUI.SetAutoTrain(false)
        Log("nói với NPC ở điểm Q. Các dòng: ", Q.OptionsText())
        Q.ClickQuest(m.name, nil)
        Q.Queue(st, {
            function()
                local ui = U()
                if ui.NpcDialogOpen() then
                    for _, o in ipairs(ui.NpcOptions()) do ui.NpcClick(o.i, o.script, o.opt) end
                end
            end,
            function() Q.Call("QuestFrameMissionContinue", 1) end,
            function() Q.Call("QuestFrameMissionComplete", 0) end,
            function() U().NpcClose() end,
        }, nowMs, "NOI_NPC_DIEM")
        return "SM_NOI_NPC_DIEM"
    end
    return "SM_" .. Q.Fight(st, m.memo, aim, C.BanKinh, nowMs)
end

function ModSuMon.Step(nowMs)
    if not C.Enabled then return "SM_OFF" end
    local st = ModSuMon.State
    if Q.RunQueue(st, nowMs, "Sư Môn") then return "SM_" .. tostring(st.qTag or "THAO_TAC") end
    local sect = Q.MySectMap()
    if not sect or not ModSuMon.GIVER[sect] then return Stop("KHONG_RO_MON_PHAI") end

    local list = Q.ReadMissions()
    local m = Q.ById(list, ModSuMon.Mem.misId)
    if st.accepting then
        st.accepting = nil
        local newM = Q.NewMission(list, st.before or {})
        if newM then
            ModSuMon.Mem.misId = newM.id
            st.tries = 0
            Log("đã nhận Q ", newM.name)
            m = newM
        elseif not m then
            st.tries = st.tries + 1
            Log("nhận hụt lần " .. st.tries .. ". Dòng hội thoại: ", tostring(st.lastOpts) .. " || cấp 2: " .. tostring(st.lastOpts2 or ""))
            if st.tries >= 2 then return Stop("KHONG_NHAN_DUOC") end
        end
    end

    if not m then return Accept(sect, list, nowMs) end
    if m.fail then return Stop("Q_THAT_BAI") end
    if m.done then return Return(sect, m, nowMs) end
    return Work(m, nowMs)
end
