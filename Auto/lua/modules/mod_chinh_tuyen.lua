-- ============================================================================
-- Lv28 - 40 (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 5.
-- GAutoFree (cboxTanThu / NhiemVuTanThu): "Auto nhiệm vụ chính tuyến từ LV28 -> 40. Chia thành 3 nhiệm vụ riêng:
--   Đánh cờ 1 mình - Ác tặc 1 mình - Ác bá 1 mình". Bỏ qua Q có chữ "hoa tiên" / "thất tịch".
-- Ở đây đọc sổ Q (DataPool) để biết đang ở bước nào, không cần Alt+Q:
--   * Q có chữ "kỳ cuộc" / "trân long" / "đánh cờ" / "quân cờ" chưa xong => module Kỳ Cuộc (vào scene 44, đánh).
--   * Q "ác bá" chưa xong => module Ác Bá (vào phó bản môn phái, tuần tra).
--   * Q "ác tặc" chưa xong => theo điểm trong sổ Q (đánh quanh điểm); không có điểm => module Ác Tặc.
--   * Q đã xong => theo điểm trong sổ Q về NPC trả (bấm dòng tên Q, Continue, Complete).
--   * Không có Q nào của 3 bước => ghi tên các Q đang có ra log và DỪNG (nhận Q tiếp theo phải làm tay: chưa biết NPC giao
--     trên Kiếm Long; 47 NPC "Nhiệm vụ kịch tình" có trong Tiên nhân chỉ lộ).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModChinhTuyen = ModChinhTuyen or {}
ModChinhTuyen.Config = ModChinhTuyen.Config or {}
local C = ModChinhTuyen.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModChinhTuyen.VER = "CT-1 demo (06/12)"
ModChinhTuyen.STEPS = {
    { id = "KC", keys = { "kỳ cuộc", "trân long", "đánh cờ", "quân cờ" } },
    { id = "AB", keys = { "ác bá" } },
    { id = "AT", keys = { "ác tặc" } },
}
ModChinhTuyen.SKIP = { "hoa tiên", "thất tịch" }
ModChinhTuyen.State = {}

local Q = KLQuest
local function Log(msg, raw) Q.Log("Lv28-40: " .. tostring(msg or ""), raw) end

local function Stop(why)
    KL3DUI.SetAutoTrain(false)
    Log("DỪNG - ", why)
    ModChinhTuyen.State = {}
    return "CT_DUNG_" .. why
end

local function DungeonStopReason(r, prefix)
    local plen = string.len(prefix)
    if string.sub(r, 1, plen) ~= prefix then return nil end
    if string.sub(r, -9) == "_HET_LUOT" or string.sub(r, -14) == "_CHUA_VAO_DUOC" then
        return string.sub(r, plen + 1)
    end
    return nil
end

function ModChinhTuyen.Reset() ModChinhTuyen.State = {} end

local function Pick(list)
    for _, s in ipairs(ModChinhTuyen.STEPS) do
        for _, m in ipairs(list) do
            local txt = m.name .. " " .. m.memo
            if not Q.HasKey(m.name, ModChinhTuyen.SKIP) and Q.HasKey(txt, s.keys) then return s.id, m end
        end
    end
    return nil
end

function ModChinhTuyen.Step(nowMs)
    if not C.Enabled then return "CT_OFF" end
    local st = ModChinhTuyen.State
    if Q.RunQueue(st, nowMs, "Lv28-40") then return "CT_" .. tostring(st.qTag or "THAO_TAC") end
    local list = Q.ReadMissions()
    local id, m = Pick(list)
    if not id then
        local names = {}
        for _, x in ipairs(list) do table.insert(names, x.name) end
        Log("không có Q đánh cờ / ác tặc / ác bá trong sổ. Q đang có: ", table.concat(names, ", "))
        return Stop("KHONG_CO_Q_LV28_40")
    end
    if st.cur ~= m.id then
        st.cur = m.id
        Log("làm Q ", m.name)
    end
    if m.fail then return Stop("Q_THAT_BAI") end
    if m.done then
        if ModKyCuoc and ModKyCuoc.State then ModKyCuoc.State = {} end
        local r = Q.FollowAim(st, m, C.BanKinh, nowMs, "ct_tra")
        if r == "KHONG_DOC_DUOC_DIEM" or r == "DIEM_TRA_KHONG_CO_NPC" then return Stop("CAN_TRA_TAY") end
        return "CT_TRA_" .. r
    end
    if id == "KC" and ModKyCuoc then
        local r = tostring(ModKyCuoc.Step(nowMs, true))
        local why = DungeonStopReason(r, "KC_DUNG_")
        if why then return Stop("KC_" .. why) end
        -- Kỳ Cuộc dừng vì hết lượt / chưa vào được thì dừng hẳn Lv28-40; lý do dừng khác đổi sang KC_XONG_ để lần sau đọc lại sổ Q
        return "CT_" .. string.gsub(r, "^KC_DUNG_", "KC_XONG_")
    end
    if id == "AB" and ModAcTacAcBa then
        local r = tostring(ModAcTacAcBa.Step(nowMs, "AB"))
        local why = DungeonStopReason(r, "ATAB_DUNG_AB_")
        if why then return Stop("AB_" .. why) end
        return "CT_" .. r
    end
    if Q.ParseAim(m.memo) then return "CT_" .. Q.FollowAim(st, m, C.BanKinh, nowMs, "ct_aim") end
    if ModAcTacAcBa then
        local r = tostring(ModAcTacAcBa.Step(nowMs, "AT"))
        local why = DungeonStopReason(r, "ATAB_DUNG_AT_")
        if why then return Stop("AT_" .. why) end
        return "CT_" .. r
    end
    return Stop("CHUA_HO_TRO")
end
