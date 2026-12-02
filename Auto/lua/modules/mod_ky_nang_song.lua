-- ============================================================================
-- Ưu tiên 2: Kỹ năng sống (GAuto AIModes.KHAIKHOANG_HAIDUOC / TRONGTROT)
-- Khoáng + Dược: tuần tra các điểm trong bảng KhoangDuoc (TLBB.db) của bản đồ đang chọn.
--   Đứng im: chỉ đứng tại điểm gần nhất, không tuần tra.
-- Trồng trọt: game không mở API ô ruộng => chỉ báo, không tự trồng.
-- ============================================================================
ModKyNangSong = ModKyNangSong or {}
ModKyNangSong.Config = ModKyNangSong.Config or {}
local C = ModKyNangSong.Config
if C.Enabled == nil then C.Enabled = false end
C.Mode      = C.Mode or "KHAI_KHOANG"   -- "KHAI_KHOANG" | "TRONG_TROT"
C.MapId     = C.MapId or -1             -- -1 = bản đồ hiện tại
C.DungIm    = C.DungIm or false
C.DwellMs   = C.DwellMs or 8000

ModKyNangSong.Patrol = ModKyNangSong.Patrol or GAutoAdapter.Patrol.New("KNS")
ModKyNangSong._warned = false

local function PointsForMap(mapId)
    local out = {}
    if not GAutoSpecs or not GAutoSpecs.KhoangDuoc then return out end
    for _, p in ipairs(GAutoSpecs.KhoangDuoc) do
        if p.map == mapId then table.insert(out, p) end
    end
    return out
end

function ModKyNangSong.Step(nowMs)
    local cfg = ModKyNangSong.Config
    if not cfg.Enabled then return "KNS_OFF" end
    if cfg.Mode == "TRONG_TROT" then
        if not ModKyNangSong._warned then
            ModKyNangSong._warned = true
            GAutoAdapter.Log("Trong trot: game chua co API o ruong, Auto khong tu trong duoc.")
        end
        return "TT_CHUA_HO_TRO"
    end
    local map = cfg.MapId
    if not map or map < 0 then map = KL3DUI and KL3DUI.GetScene() or -1 end
    local pts = PointsForMap(map)
    if table.getn(pts) == 0 then return "KNS_MAP_KHONG_CO_DIEM" end
    if cfg.DungIm then
        -- Chọn điểm gần nhất 1 lần
        if not ModKyNangSong._fixed or ModKyNangSong._fixed.map ~= map then
            local x, y = KL3DUI.GetPos()
            local best, bd = pts[1], 1e9
            for _, p in ipairs(pts) do
                local d = KL3DUI.Dist(x, y, p.x, p.y)
                if d < bd then best, bd = p, d end
            end
            ModKyNangSong._fixed = best
        end
        pts = { ModKyNangSong._fixed }
    end
    local s = GAutoAdapter.Patrol.Step(ModKyNangSong.Patrol, pts, cfg.DungIm and 1e9 or cfg.DwellMs, nowMs,
        function() if type(PickAllItem) == "function" then pcall(PickAllItem) end end)
    return "KNS_" .. s
end
