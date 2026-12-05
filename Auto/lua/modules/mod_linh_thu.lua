-- ============================================================================
-- Linh Thú (demo, 06/12, Sandy). Kiểm kê: PHAN_TICH_NHIEM_VU.md mục 3.
-- GAutoFree (NhiemVuLinhThu): "Auto tự tìm Linh Thú để vào đánh", đếm "Hoàn thành {0} vòng Dã Trư".
-- Kiếm Long (Tiên nhân chỉ lộ): "Dã Trư" ở Nha Môn scene 112 (127,254), cùng bãi trân thú (Thố, Ô Quy, Yến Tử...).
-- Nha Môn không có cổng nối từ thế giới chính => vào qua "Người chỉ đạo Trân Thú" Thân Tình, Đại Lý (256,127)
--   (chưa xác nhận dòng hội thoại: bấm dòng có chữ nha môn / trân thú / linh thú, không có thì ghi các dòng ra log, DỪNG).
-- Trong Nha Môn: auto đánh của game quanh Dã Trư (bán kính đánh của nhân vật), bấm vào Dã Trư, nhặt bọc.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModLinhThu = ModLinhThu or {}
ModLinhThu.Config = ModLinhThu.Config or {}
local C = ModLinhThu.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15

ModLinhThu.VER = "LT-1 demo (06/12)"
ModLinhThu.SCENE = 112
ModLinhThu.TARGET = { name = "Dã Trư", x = 127, y = 254 }
ModLinhThu.GATE = { scene = 2, npc = "Thân Tình", x = 256, y = 127 }
ModLinhThu.KEYS1 = { "nha môn", "trân thú", "linh thú", "dã trư", "bắt thú" }
ModLinhThu.KEYS2 = { "đồng ý", "xác nhận", "tiến vào", "vào", "đi" }
ModLinhThu.State = {}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Linh Thú: " .. tostring(msg or ""), raw) end

local function Stop(why)
    KL3DUI.SetAutoTrain(false)
    Log("DỪNG - ", why)
    ModLinhThu.State = {}
    return "LT_DUNG_" .. why
end

function ModLinhThu.Reset() ModLinhThu.State = {} end

function ModLinhThu.Step(nowMs)
    if not C.Enabled then return "LT_OFF" end
    local st = ModLinhThu.State
    local ui = U()
    local t = ModLinhThu.TARGET
    local r = Q.EnterVia(st, ModLinhThu.GATE, { ModLinhThu.KEYS1 }, { ModLinhThu.KEYS1, ModLinhThu.KEYS2 },
        function() return Q.InScene(ModLinhThu.SCENE) end, nowMs, "Linh Thú")
    if r == "FAIL" then return Stop("CHUA_VAO_DUOC_NHA_MON") end
    if r ~= "INSIDE" then KL3DUI.SetAutoTrain(false) return "LT_" .. r end

    if not st.inside then st.inside = true Log("đã vào Nha Môn, đánh Dã Trư.") end
    if ui.NpcDialogOpen() then ui.NpcClose() end
    __KL3D_OUT = nil
    pcall(ui.FightStep, true, tonumber(C.BanKinh) or 15, -1, t.x, t.y, nowMs)
    local out = tostring(__KL3D_OUT or "")
    if out == "TRAIN" and (not st.hitAt or nowMs - st.hitAt >= 3000) then
        st.hitAt = nowMs
        local npc = ui.NpcFind(ui.ToGame(t.name), t.x, t.y, 40)
        if npc and Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(npc.sid) end) end
        if ui.PickAll then pcall(ui.PickAll) end
        if ui.NpcDialogOpen() then ui.NpcClose() end
    end
    return "LT_DANH_" .. out
end
