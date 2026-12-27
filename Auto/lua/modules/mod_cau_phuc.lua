-- ============================================================================
-- Cầu Phúc (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 16.
-- GAutoFree (NhiemVuCauPhuc / NhiemVuNhanBongCauPhuc): nói với NPC cầu phúc, "thả quả cầu ra và đi lại gần quả cầu",
--   tìm "quả cầu chúc phúc", nhặt "bọc Cầu Phúc"; báo "Lỗi tìm quả cầu chúc phúc" khi không thấy.
-- Kiếm Long (Tiên nhân chỉ lộ): Kỳ Phúc Thiên Quan - chức danh "Kỳ Phúc", Đại Lý (180,180).
-- Vòng làm:
--   1. Tới Kỳ Phúc Thiên Quan, bấm dòng "cầu phúc" / "kỳ phúc" / "chúc phúc" (cấp 2 nếu có), Nhận nếu có bảng Q.
--      NPC không có dòng nào khớp => ghi các dòng ra log và DỪNG.
--   2. Trong 60 s: túi có "quả cầu" / "mao bút" (Chúc phúc mao bút) thì dùng (thả cầu) 1 lần; quả cầu (NPC tên có chữ
--      "cầu") trong 20 ô thì chạy lại gần, bấm vào; nhặt bọc 2 s / lần.
--   3. Hết 60 s: về NPC làm vòng sau. 3 vòng liền không thấy quả cầu, không có vật phẩm => DỪNG (ghi log).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModCauPhuc = ModCauPhuc or {}
ModCauPhuc.Config = ModCauPhuc.Config or {}
local C = ModCauPhuc.Config
if C.Enabled == nil then C.Enabled = false end

ModCauPhuc.VER = "CP-1 demo (06/12)"
ModCauPhuc.NPC = { scene = 2, npc = "Kỳ Phúc Thiên Quan", x = 180, y = 180 }
ModCauPhuc.KEYS1 = { "cầu phúc", "kỳ phúc", "chúc phúc" }
ModCauPhuc.KEYS2 = { "đồng ý", "xác nhận", "nhận" }
ModCauPhuc.ITEM_KEYS = { "quả cầu", "cầu chúc phúc", "mao bút" }
ModCauPhuc.ORB_KEYS = { "cầu" }
ModCauPhuc.State = { rounds = 0, miss = 0 }

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Cầu Phúc: " .. tostring(msg or ""), raw) end

local function Stop(why)
    KL3DUI.SetAutoTrain(false)
    Log("DỪNG - ", why)
    ModCauPhuc.State = { rounds = 0, miss = 0 }
    return "CP_DUNG_" .. why
end

function ModCauPhuc.Reset() ModCauPhuc.State = { rounds = 0, miss = 0 } end

-- PB-01d: Bù giờ khi bị phó bản chen lượt.
-- Lưu ý: quả cầu Cầu Phúc có thể bị server tự xoá khi hết giờ và nhân vật đã rời chỗ quả cầu;
-- Auto chỉ bù phaseAt của chính mình và đánh dấu vòng bị chen để không tăng miss khi hết vòng.
function ModCauPhuc.BuGio(dt, nowMs)
    local st = ModCauPhuc.State
    if not st or not Q or not Q.ShiftTimers then return end
    Q.ShiftTimers(st, { "phaseAt" }, dt, nowMs)
    if st.phase == "CAU" then
        st.interrupted = true
    end
end

local function FindOrb()
    local ui = U()
    local px, py = ui.GetPos()
    local npc = ui.NpcFind("", px, py, 20)
    -- NpcFind("") trả NPC gần nhất; lọc theo tên có chữ "cầu"
    if npc and Q.HasKey(npc.name, ModCauPhuc.ORB_KEYS) then return npc end
    for _, nm in ipairs({ "Quả cầu chúc phúc", "Cầu chúc phúc", "Quả cầu" }) do
        npc = ui.NpcFind(ui.ToGame(nm), px, py, 20)
        if npc then return npc end
    end
    return nil
end

function ModCauPhuc.Step(nowMs)
    if not C.Enabled then return "CP_OFF" end
    local st = ModCauPhuc.State
    local ui = U()
    KL3DUI.SetAutoTrain(false)

    if st.phase == "CAU" then
        if Q.RunQueue(st, nowMs, "Cầu Phúc") then return "CP_" .. tostring(st.qTag or "THAO_TAC") end
        if ui.NpcDialogOpen() then ui.NpcClose() end
        if not st.used then
            st.used = true
            local nm, ok = Q.UseBagItem(ModCauPhuc.ITEM_KEYS)
            if nm then st.hadItem = true Log("dùng vật phẩm ", nm .. (ok and "" or " (chưa dùng được)")) end
        end
        local orb = FindOrb()
        if orb then
            st.sawOrb = true
            local px, py = ui.GetPos()
            if ui.Dist(px, py, orb.x, orb.y) > 2 then
                GAutoAdapter.MoveTo(orb.x, orb.y, ui.GetScene(), nowMs, 1)
            elseif not st.orbAt or nowMs - st.orbAt >= 2000 then
                st.orbAt = nowMs
                if Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(orb.sid) end) end
            end
        end
        if not st.pickAt or nowMs - st.pickAt >= 2000 then
            st.pickAt = nowMs
            if ui.PickAll then pcall(ui.PickAll) end
        end
        if nowMs - st.phaseAt < 60000 then
            if orb then return "CP_DI_TOI_QUA_CAU" end
            return "CP_TIM_QUA_CAU"
        end
        st.rounds = st.rounds + 1
        if st.sawOrb or st.hadItem then
            st.miss = 0
        elseif not st.interrupted then
            st.miss = st.miss + 1
        end
        Log("xong vòng " .. st.rounds .. (st.sawOrb and "" or (st.interrupted and " (bị phó bản chen, không tính hụt)" or " (không thấy quả cầu)")))
        st.phase = nil st.used = nil st.sawOrb = nil st.hadItem = nil st.interrupted = nil
        if st.miss >= 3 then return Stop("KHONG_THAY_QUA_CAU") end
        return "CP_XONG_VONG"
    end

    local r = Q.EnterVia(st, ModCauPhuc.NPC, { ModCauPhuc.KEYS1 }, { ModCauPhuc.KEYS1, ModCauPhuc.KEYS2 },
        function() return st.clickAt ~= nil end, nowMs, "Cầu Phúc")
    if r == "FAIL" then return Stop("KHONG_THAY_DONG_CAU_PHUC") end
    if r == "INSIDE" then
        Log("đã bấm cầu phúc. Dòng: ", tostring(st.lastOpts) .. " || cấp 2: " .. tostring(st.lastOpts2 or ""))
        st.phase = "CAU" st.phaseAt = nowMs st.interrupted = nil
        return "CP_DA_BAM"
    end
    return "CP_" .. r
end
