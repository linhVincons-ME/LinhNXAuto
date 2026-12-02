-- ============================================================================
-- Ưu tiên 3: Phụ bản Ác Tặc & Ác Bá (GAuto bảng ATAB trong TLBB.db)
-- Tuần tra lần lượt các điểm, tại mỗi điểm bật auto-train của game DwellMs rồi đi tiếp.
-- Ác Bá: chỉ dùng các điểm thuộc bản đồ hiện tại (mỗi môn phái một bản đồ).
-- ============================================================================
ModAcTacAcBa = ModAcTacAcBa or {}
ModAcTacAcBa.Config = ModAcTacAcBa.Config or {}
local C = ModAcTacAcBa.Config
if C.EnabledAcTac == nil then C.EnabledAcTac = false end
if C.EnabledAcBa == nil then C.EnabledAcBa = false end
C.DwellMs = C.DwellMs or 20000

ModAcTacAcBa.Patrol = ModAcTacAcBa.Patrol or GAutoAdapter.Patrol.New("ATAB")

local function Points()
    local cfg = ModAcTacAcBa.Config
    local out = {}
    if not GAutoSpecs or not GAutoSpecs.ATAB then return out end
    if cfg.EnabledAcTac then
        for _, p in ipairs(GAutoSpecs.ATAB.AcTac or {}) do table.insert(out, p) end
    end
    if cfg.EnabledAcBa then
        local scene = KL3DUI and KL3DUI.GetScene() or -1
        for _, p in ipairs(GAutoSpecs.ATAB.AcBa or {}) do
            if p.map == scene then table.insert(out, p) end
        end
    end
    return out
end

function ModAcTacAcBa.Step(nowMs)
    local cfg = ModAcTacAcBa.Config
    if not cfg.EnabledAcTac and not cfg.EnabledAcBa then return "ATAB_OFF" end
    local pts = Points()
    if table.getn(pts) == 0 then return "ATAB_CHUA_VAO_PB" end
    local s = GAutoAdapter.Patrol.Step(ModAcTacAcBa.Patrol, pts, cfg.DwellMs, nowMs,
        function() KL3DUI.SetAutoTrain(true) end,
        function() KL3DUI.SetAutoTrain(false) end)
    if s ~= "AT_POINT" then KL3DUI.SetAutoTrain(false) end
    return "ATAB_" .. s
end
