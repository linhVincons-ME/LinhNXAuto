-- ============================================================================
-- Q1 / Q2 Tô Châu (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 21, 22.
-- GAutoFree: "Auto Q1 Tô Châu từ A -> Z: tự nhận và tự trả nhiệm vụ, tự chia cầu đánh quái ngựa",
--            "Auto Q2 Tô Châu từ A -> Z: lùa 80 gấu và đánh Boss sau cùng"; NPC Q1 = Tiền Hoành Vũ; Full Q1 => sang Q2.
--            Phần "mua giờ / gia hạn bằng GG" là thu phí của GAutoFree => KHÔNG làm.
-- Kiếm Long (Tiên nhân chỉ lộ), Tô Châu, chức danh "Nhiệm vụ liên hoàn phó bản":
--   Q1 = Tiền Hoành Vũ (62,162) - đúng tên NPC của GAutoFree.
--   Q2 = Hoa Kiếm Vũ (251,108) - NPC liên hoàn còn lại (GAutoFree dùng tên Hoa Hách Cấn; Kiếm Long chỉ có Hoa Hách Cấn
--        "Tư đồ Đại Lý" nên chọn Hoa Kiếm Vũ - chưa xác nhận).
-- Vòng làm:
--   1. Tới NPC, bấm dòng "phó bản" / "liên hoàn" / "nhận" (cấp 2: đồng ý / tiến vào / vào), Nhận.
--   2. Bị đưa vào phó bản (đổi scene) => auto đánh của game quanh chỗ vào + nhặt bọc, tới khi bị đưa ra.
--      Có Q mới trong sổ (không đổi scene) => theo điểm Q (nói với NPC / đánh quanh điểm), xong về NPC trả.
--   3. Không vào được (chưa đủ tổ đội / hết lượt / NPC báo gì đó): ghi các dòng ra log; Q1 hỏng thì sang Q2, cả 2 hỏng => DỪNG.
-- Phần chia cầu, lùa quái, đi tổ đội của GAutoFree chưa làm (cần biết phó bản Kiếm Long ra sao).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModQ12 = ModQ12 or {}
ModQ12.Config = ModQ12.Config or {}
local C = ModQ12.Config
if C.Q1 == nil then C.Q1 = false end
if C.Q2 == nil then C.Q2 = false end
C.BanKinh = C.BanKinh or 15

ModQ12.VER = "Q12-1 demo (06/12)"
ModQ12.NPC = {
    Q1 = { scene = 1, npc = "Tiền Hoành Vũ", x = 62, y = 162 },
    Q2 = { scene = 1, npc = "Hoa Kiếm Vũ", x = 251, y = 108 },
}
ModQ12.KEYS1 = { { "phó bản", "liên hoàn" }, { "nhận nhiệm vụ", "nhiệm vụ" } }
ModQ12.KEYS2 = { { "đồng ý", "xác nhận", "tiến vào", "vào" }, { "phó bản", "liên hoàn", "nhận" } }
ModQ12.State = { rounds = 0, failed = {} }

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Q1/Q2 Tô Châu: " .. tostring(msg or ""), raw) end

local function Stop(why)
    KL3DUI.SetAutoTrain(false)
    Log("DỪNG - ", why)
    ModQ12.State = { rounds = 0, failed = {} }
    return "Q12_DUNG_" .. why
end

function ModQ12.Reset() ModQ12.State = { rounds = 0, failed = {} } end

local function PickQ(st)
    if C.Q1 and not st.failed.Q1 then return "Q1" end
    if C.Q2 and not st.failed.Q2 then return "Q2" end
    return nil
end

function ModQ12.Step(nowMs)
    if not C.Q1 and not C.Q2 then return "Q12_OFF" end
    local st = ModQ12.State
    local ui = U()
    local cur = st.cur or PickQ(st)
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
