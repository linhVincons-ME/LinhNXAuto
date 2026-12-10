-- ============================================================================
-- Kỳ Cuộc - Trân Long Kỳ Cuộc (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 13.
-- GAutoFree: "Auto tự vào bản đồ Trân Long Kỳ Cuộc". Kiếm Long (Tiên nhân chỉ lộ): "Người tiếp dẫn kỳ cuộc"
--   Lạc Dương Vương Tích Tân (271,88) - Tô Châu Trương Dịch Quốc (174,147) - Đại Lý Lưu Trọng Phủ (274,95);
--   scene Trân Long kỳ cuộc = 44.
-- Làm (chưa biết giờ mở / có cần tổ đội - chờ Sandy trả lời câu Q6):
--   1. Ngoài scene 44: tới Người tiếp dẫn gần nhất (cùng thành, không thì ít cổng nhất theo sơ đồ), bấm dòng
--      "kỳ cuộc" / "trân long", bấm tiếp cấp 2 nếu có. Chờ vào scene 44 tối đa 12 s.
--      Không vào được (chưa tới giờ / cần tổ đội / NPC báo gì đó) => ghi các dòng hội thoại ra log và DỪNG.
--   2. Trong scene 44: bật đánh bằng module chung (auto-train của game quanh chỗ đứng), nhặt bọc.
--   3. Đã vào rồi mà bị đưa ra khỏi scene 44 (hết giờ / xong) => DỪNG.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModKyCuoc = ModKyCuoc or {}
ModKyCuoc.Config = ModKyCuoc.Config or {}
local C = ModKyCuoc.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModKyCuoc.VER = "KC-1 demo (06/12)"
ModKyCuoc.SCENE = 44
ModKyCuoc.NPC = {
    { scene = 0, npc = "Vương Tích Tân",  x = 271, y = 88 },
    { scene = 1, npc = "Trương Dịch Quốc", x = 174, y = 147 },
    { scene = 2, npc = "Lưu Trọng Phủ",   x = 274, y = 95 },
}
ModKyCuoc.KEYS = { { "kỳ cuộc", "trân long" }, { "tiến vào", "vào" } }
ModKyCuoc.State = {}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Kỳ Cuộc: " .. tostring(msg or ""), raw) end

local function Stop(why)
    local st = ModKyCuoc.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    Log("DỪNG - ", why)
    ModKyCuoc.State = {}
    return "KC_DUNG_" .. why
end

function ModKyCuoc.Reset() ModKyCuoc.State = {} end

-- Người tiếp dẫn: cùng scene trước, không thì đường ít cổng nhất
local function PickNpc()
    local sc = U().GetScene()
    local best, bestN = nil, 9999
    for _, n in ipairs(ModKyCuoc.NPC) do
        if n.scene == sc then return n end
        local path = GAutoAdapter.FindPathBetweenMaps(sc, n.scene)
        if path and table.getn(path) < bestN then best = n bestN = table.getn(path) end
    end
    return best or ModKyCuoc.NPC[1]
end

function ModKyCuoc.Step(nowMs, force)
    -- force: gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là đánh cờ
    if not C.Enabled and not force then return "KC_OFF" end
    local st = ModKyCuoc.State
    local ui = U()

    if Q.InScene(ModKyCuoc.SCENE) then
        if not st.inside then
            st.inside = true
            st.q = nil
            st.cx, st.cy = ui.GetPos()
            Log("đã vào Trân Long Kỳ Cuộc.")
        end
        if ui.NpcDialogOpen() then ui.NpcClose() end
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter.Ride then
            KL3DUI.SetAutoTrain(false)
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "KC_XUONG_NGUA" end
        end
        __KL3D_OUT = nil
        pcall(ui.FightStep, false, tonumber(C.BanKinh) or 15, -1, st.cx, st.cy, nowMs)
        if not st.pickAt or nowMs - st.pickAt >= 3000 then
            st.pickAt = nowMs
            if ui.PickAll then pcall(ui.PickAll) end
        end
        return "KC_DANH_" .. tostring(__KL3D_OUT or "")
    end
    if st.inside then return Stop("DA_RA_KHOI_KY_CUOC") end

    if Q.RunQueue(st, nowMs, "Kỳ Cuộc") then return "KC_" .. tostring(st.qTag or "THAO_TAC") end
    KL3DUI.SetAutoTrain(false)

    if st.clickAt then
        if nowMs - st.clickAt < 12000 then return "KC_CHO_VAO" end
        local after = ui.NpcDialogOpen() and Q.OptionsText() or ""
        Log("bấm vào nhưng không vào được (chưa tới giờ / cần tổ đội?). Dòng lúc bấm: ", tostring(st.lastOpts) ..
            " || sau khi bấm: " .. tostring(st.lastOpts2 or "") .. " || hiện tại: " .. after)
        ui.NpcClose()
        return Stop("CHUA_VAO_DUOC")
    end

    st.npc = st.npc or PickNpc()
    local n = st.npc
    local r = Q.TalkAt(n.x, n.y, n.scene, n.npc, nowMs, "ky_cuoc")
    if r ~= "OPEN" then return "KC_DI_" .. r end
    st.lastOpts = Q.OptionsText()
    if not Q.ClickQuest(nil, { ModKyCuoc.KEYS[1] }) then
        Log("NPC không có dòng Kỳ Cuộc. Các dòng: ", st.lastOpts)
        ui.NpcClose()
        return Stop("KHONG_THAY_DONG")
    end
    Q.Queue(st, {
        function()
            if ui.NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                Q.ClickQuest(nil, ModKyCuoc.KEYS)
            end
        end,
        function(n) st.clickAt = n end,
    }, nowMs, "BAM_VAO")
    return "KC_BAM_VAO"
end
