-- ============================================================================
-- Ưu tiên 2: Kỹ năng sống (GAuto & GAutoFree: KHAIKHOANG_HAIDUOC & TRONGTROT)
-- 1. Khai khoáng / Hái dược:
--    - Tuần tra các điểm trong bảng KhoangDuoc (TLBB.db) của bản đồ đã chọn.
--    - Tự chạy liên bản đồ bằng GAutoAdapter.GoToMap nếu khác map.
--    - Hỗ trợ Đứng im (chỉ đứng tại điểm gần nhất) và Reset vòng tuần tra.
--    - Tại mỗi điểm, tự động nhặt bọc (PickAllItem) và giữ khoảng thời gian DwellMs.
-- 2. Trồng trọt (theo cơ chế 2 NPC Người Rơm của GAuto/GAutoFree):
--    - Chọn bản đồ trồng trọt, loại cây (20 giống trong GAutoSpecs.TrongTrot),
--      chế độ Sớm / Muộn, Thu hoạch khi chín, và 2 NPC Người Rơm (Tên, X, Y).
--    - Tự chạy tới NPC 1 / NPC 2, mở hội thoại, chọn đúng giống cây (theo tên
--      hoặc chỉ số som/muon trong GAutoSpecs.TrongTrot), xác nhận và đếm giờ chín.
--    - Khi bật Thu hoạch: đến giờ chín tự quay lại NPC thu hoạch rồi trồng lại.
-- ============================================================================
ModKyNangSong = ModKyNangSong or {}
ModKyNangSong.Config = ModKyNangSong.Config or {}
local C = ModKyNangSong.Config
if C.Enabled == nil then C.Enabled = false end
if C.KhaiKhoang == nil then C.KhaiKhoang = false end
if C.HaiDuoc == nil then C.HaiDuoc = false end
if C.TrongTrot == nil then C.TrongTrot = false end
C.Mode        = C.Mode or "KHAI_KHOANG" -- tương thích ngược
C.MapId       = C.MapId or -1           -- -1 = bản đồ hiện tại
C.DungIm      = C.DungIm or false
C.DwellMs     = C.DwellMs or 8000      -- (cũ, không dùng cho tuần tra nữa)
-- 04/12: tới điểm tuần tra trong 5 ô là coi như tới, chỉ dừng ~1,5 s cho danh sách bọc cập nhật rồi đi tiếp
-- (GAutoFree: <= 5-6 ô là xong điểm, tối đa 2 s). Bản cũ đứng 8 s mỗi điểm và đòi tới sát 2 ô.
C.PatrolDwellMs = 1500
C.PatrolTol     = 5
-- Thú cưỡi: bọc / điểm kế tiếp xa hơn MountDist ô thì lên ngựa, gần thì đi bộ. GUI ghi đè 2 giá trị này.
if C.UseMount == nil then C.UseMount = true end
C.MountDist   = C.MountDist or 25
-- Thọc bọc qua Core.dll (KL3D_ListTrippers / KL3D_TripperActive / KL3D_ActionState)
C.HerbType    = C.HerbType or 0         -- 0 = mọi loại dược; 118 Quế Tâm, 117 Đương Qui, 119 Hương Phụ, 112 Thương Thuật
C.GatherRadius = C.GatherRadius or 50   -- GAutoFree: chỉ xét bọc trong vòng 50 ô
C.TypeField   = C.TypeField or 1        -- ô d1..d8 của bản ghi GrowPoint chứa mã loại bọc (cần xác nhận trong game)
C.AbilMine    = C.AbilMine or 7         -- mã kỹ năng sống Khai khoáng (Tripper_GetCursor: 7)
C.AbilHerb    = C.AbilHerb or 8         -- mã kỹ năng sống Hái dược (Tripper_GetCursor: 8)

-- Cấu hình Trồng trọt
C.TTMapId     = C.TTMapId or -1
C.TTPlantName = C.TTPlantName or "Lúa mì"
if C.TTEarly == nil then C.TTEarly = true end
if C.TTHarvest == nil then C.TTHarvest = true end
C.TTGrowSec   = C.TTGrowSec or 0        -- 0 = tự tính (Sớm 310s, Muộn 4210s)
C.TTNpc1Name  = C.TTNpc1Name or ""
C.TTNpc1X     = C.TTNpc1X or 0
C.TTNpc1Y     = C.TTNpc1Y or 0
C.TTNpc2Name  = C.TTNpc2Name or ""
C.TTNpc2X     = C.TTNpc2X or 0
C.TTNpc2Y     = C.TTNpc2Y or 0

ModKyNangSong._evLog = nil
ModKyNangSong.GieoMem = ModKyNangSong.GieoMem or {}
ModKyNangSong.Patrol = ModKyNangSong.Patrol or GAutoAdapter.Patrol.New("KNS")
ModKyNangSong.TTState = ModKyNangSong.TTState or {
    slots = {
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
    },
    activeIdx = 1,
    last = {},
}

local function U() return KL3DUI end
local function K(list) return (KL3DUI and KL3DUI.K) and KL3DUI.K(list) or list end
local function GL(s) return (KL3DUI and KL3DUI.GL) and KL3DUI.GL(s) or string.lower(s or "") end

local function SplitBy(s, sep)
    local out = {}
    for tok in string.gfind(s or "", "([^" .. sep .. "]+)") do table.insert(out, tok) end
    return out
end

local function Every(key, nowMs, ms)
    local last = ModKyNangSong.TTState.last
    local t = last[key]
    if t == nil or nowMs < t or (nowMs - t) >= ms then
        last[key] = nowMs
        return true
    end
    return false
end

function ModKyNangSong.ResetKhoangDuoc()
    if ModKyNangSong._def or (ModKyNangSong._st8 and ModKyNangSong._st8.autoTrainOn) then
        pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
    end
    ModKyNangSong.Patrol = GAutoAdapter.Patrol.New("KNS")
    ModKyNangSong._fixed = nil
    ModKyNangSong._tuan = nil
    ModKyNangSong._tuanMap = nil
    ModKyNangSong._tuanLap = nil
    ModKyNangSong.Gather = { cur = nil, taken = {}, bad = {} }
    ModKyNangSong._noRideUntil = nil
    ModKyNangSong._bagFull = nil
    ModKyNangSong._bagLogged = nil
    ModKyNangSong._waitEnergy = nil
    ModKyNangSong._hasMine = nil
    ModKyNangSong._st8 = nil
    ModKyNangSong._def = nil
    ModKyNangSong._hpHist = nil
    ModKyNangSong._defCooldownUntil = nil
end

function ModKyNangSong.ResetTrongTrot()
    ModKyNangSong.TTState.slots = {
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
        { status = "EMPTY", plantedAt = 0, ripeAt = 0 },
    }
    local tt = ModKyNangSong.TTState
    tt.activeIdx = 1
    tt.last = {}
    tt.stopped = nil      -- "hết lệnh": Reset để chạy lại
    tt.hv = nil
    tt.verify = nil
    tt.fails = 0
    tt.talkTries = 0
    tt.noReply = 0
    tt.pauseUntil = nil
    tt.choLuot = nil
    tt.direct = nil
    tt.directLo = nil
    tt.auto = nil
    tt.auto2 = nil
    tt.autoBad = {}
    ModKyNangSong.GieoMem = {}
    ModKyNangSong.Gather.cur = nil
end

--- Dọn bước tạm Trồng trọt (chỉ xoá bộ đếm/lỗi tạm), GIỮ nguyên slots (ruộng đã trồng) và activeIdx.
function ModKyNangSong.ResetTrongTrotTam()
    local tt = ModKyNangSong.TTState
    if not tt then return end
    tt.last = {}
    tt.stopped = nil
    tt.hv = nil
    tt.verify = nil
    tt.fails = 0
    tt.talkTries = 0
    tt.noReply = 0
    tt.pauseUntil = nil
    tt.choLuot = nil
    tt.direct = nil
    tt.directLo = nil
    if ModKyNangSong.Gather then ModKyNangSong.Gather.cur = nil end
end

--- Lấy thông tin Người Rơm cho nút Lấy NPC 1/2: tên + tọa độ của chính NPC (không phải của nhân vật).
--- Thứ tự dò (đọc bộ nhớ qua Core.dll):
---   1. Mục tiêu chính của game (khung mục tiêu trên màn hình) - KL3D_MainTargetNpc().
---   2. GetCurrentSelect() -> KL3D_NpcByClientId().
---   3. Tên NPC của hội thoại đang mở / tên mục tiêu -> NPC trùng tên gần nhân vật nhất (<= 12 ô).
---   4. NPC gần nhân vật nhất trong 3 ô.
--- Trả "tên|x|y|map|nguồn"; không thấy NPC thì "ERR|0|0|map|".
function ModKyNangSong.GetTargetNpcInfo()
    local scene = U() and U().GetScene() or -1
    local px, py = 0, 0
    if U() and U().GetPos then px, py = U().GetPos() end
    local function Out(name, x, y, src)
        __KL3D_OUT = string.format("%s|%d|%d|%d|%s", name or "", math.floor(x + 0.5), math.floor(y + 0.5), scene, src or "")
        return __KL3D_OUT
    end
    local function Parse(info)
        local f = SplitBy(info or "", "|")
        if table.getn(f) < 3 then return nil end
        return { name = f[4] or "", x = tonumber(f[2]) or 0, y = tonumber(f[3]) or 0 }
    end

    -- 1. Mục tiêu chính
    if type(KL3D_MainTargetNpc) == "function" then
        local ok, r = pcall(KL3D_MainTargetNpc)
        local n = ok and Parse(tostring(r or "")) or nil
        if n then return Out(n.name, n.x, n.y, "muc_tieu") end
    end
    -- 2. GetCurrentSelect (client id)
    if type(KL3D_NpcByClientId) == "function" then
        local fsel = U() and U().Fn("GetCurrentSelect")
        local cid = nil
        if fsel then pcall(function() cid = tonumber(fsel()) end) end
        if cid and cid > 0 then
            local ok, r = pcall(KL3D_NpcByClientId, tostring(cid))
            local n = ok and Parse(tostring(r or "")) or nil
            if n then return Out(n.name, n.x, n.y, "dang_chon") end
        end
    end
    -- 3. Tên NPC (hội thoại đang mở, rồi tên mục tiêu) -> NPC trùng tên gần nhân vật nhất
    local names = {}
    for _, fname in ipairs({ "GetDialogNpcName", "GetCurrentSelectName" }) do
        local f = U() and U().Fn(fname)
        if f then
            local nm = ""
            pcall(function() nm = tostring(f() or "") end)
            if nm ~= "" and nm ~= "nil" then table.insert(names, { nm, fname }) end
        end
    end
    if KL3DUI and KL3DUI.NpcFind and type(KL3D_FindNpc) == "function" then
        for _, it in ipairs(names) do
            local n = KL3DUI.NpcFind(it[1], px, py, 12.0)
            if n then return Out(n.name, n.x, n.y, it[2]) end
        end
        -- 4. Đang đứng sát một NPC (<= 3 ô): lấy NPC gần nhất.
        local n = KL3DUI.NpcFind("", px, py, 3.0)
        if n then return Out(n.name, n.x, n.y, "gan_nhat") end
    end
    -- Core.dll cũ / phần tìm NPC của Core đang tắt: nhận theo tên NPC, tọa độ tạm là vị trí nhân vật
    -- (đang đứng sát Người Rơm nên lệch < 1-2 ô).
    if table.getn(names) > 0 then return Out(names[1][1], px, py, "core_cu") end
    return Out("ERR", 0, 0, "")
end

-- ---------------------------------------------------------------------------
-- 1. Khai khoáng & Hái dược
-- ---------------------------------------------------------------------------
local function PointsForMap(mapId)
    local out = {}
    if not GAutoSpecs or not GAutoSpecs.KhoangDuoc then return out end
    for _, p in ipairs(GAutoSpecs.KhoangDuoc) do
        if p.map == mapId then table.insert(out, p) end
    end
    return out
end

-- ---------------------------------------------------------------------------
-- Thọc bọc (GAutoFree DiTimBauVat): đọc danh sách bọc từ bộ nhớ game qua Core.dll,
-- chạy tới bọc gần nhất hợp lệ, gọi hàm thu thập của chính game, chờ thanh thu thập
-- (trạng thái 8) xong rồi nhặt đồ và ghi nhớ bọc đã lấy.
-- ---------------------------------------------------------------------------
ModKyNangSong.Gather = ModKyNangSong.Gather or { cur = nil, taken = {}, bad = {} }
ModKyNangSong.Gather.bad = ModKyNangSong.Gather.bad or {}
local TAKEN_TTL_MS = 600000      -- bọc đã lấy: bỏ qua 10 phút (bọc mọc lại)
local GATHER_MAX_MS = 12000      -- GAutoFree chờ tối đa 9 s (khoáng/dược) + thời gian chạy lệnh
local GATHER_START_MS = 4000     -- gọi xong mà 4 s chưa thấy trạng thái 8 thì thử lại
local GATHER_TRIES = 3

function ModKyNangSong.GatherAvailable()
    return type(KL3D_ListTrippers) == "function" and type(KL3D_TripperActive) == "function"
end

--- Danh sách bọc: { sid, kind ("R" tài nguyên | "I" rương đồ), x, y, abil, d = {d1..d8}, type }
function ModKyNangSong.ListTrippers()
    local list, status = {}, "NOAPI"
    if not ModKyNangSong.GatherAvailable() then return list, status end
    local ok, raw, st = pcall(KL3D_ListTrippers)
    if not ok then return list, "ERR" end
    status = tostring(st or "")
    for _, item in ipairs(SplitBy(raw, ";")) do
        local f = SplitBy(item, ",")
        if table.getn(f) >= 13 then
            local n = {
                sid = tonumber(f[1]) or -1, kind = f[2],
                x = tonumber(f[3]) or 0, y = tonumber(f[4]) or 0,
                abil = tonumber(f[5]) or -1, d = {},
            }
            for i = 1, 8 do n.d[i] = tonumber(f[5 + i]) or -1 end
            n.type = n.d[C.TypeField] or -1
            table.insert(list, n)
        end
    end
    return list, status
end

local function ActionState()
    if type(KL3D_ActionState) ~= "function" then return -1 end
    local ok, v = pcall(KL3D_ActionState)
    if not ok then return -1 end
    return tonumber(v) or -1
end

local function TakenKey(n) return tostring(n.sid) .. "@" .. math.floor(n.x) .. "," .. math.floor(n.y) end

local function IsTaken(n, nowMs)
    local t = ModKyNangSong.Gather.taken[TakenKey(n)]
    if t == nil then return false end
    if nowMs < t or (nowMs - t) >= TAKEN_TTL_MS then
        ModKyNangSong.Gather.taken[TakenKey(n)] = nil
        return false
    end
    return true
end

local function MarkTaken(n, nowMs)
    if n then ModKyNangSong.Gather.taken[TakenKey(n)] = nowMs end
end

local function IsMineNode(n)
    if n.abil == C.AbilMine then return true end
    return n.abil < 0 and n.type >= 1 and n.type <= 15
end

local function IsHerbNode(n)
    local herb = (n.abil == C.AbilHerb) or (n.abil < 0 and n.type >= 101 and n.type <= 126)
    if not herb then return false end
    if C.HerbType and C.HerbType > 0 and n.type ~= C.HerbType then return false end
    return true
end

--- "Nhặt hết" bằng hàm của game (PlayerPackage:PickAllItem) và xem bảng "Vật phẩm" có mở không.
local function PickAll()
    if U() and U().PickAll then return U().PickAll() end
    return false
end
local function LootOpen()
    if U() and U().LootOpen then return U().LootOpen() end
    return false
end

-- ---------------------------------------------------------------------------
-- Phụ trợ đào khoáng (04/12, Sandy duyệt 13:43): xuống ngựa, tinh lực, nhiều tài khoản cùng bãi,
-- tự học điểm mỏ. Tất cả chỉ gọi hàm của game / đọc dữ liệu, không gửi gói.
-- ---------------------------------------------------------------------------
local function SharedDir()
    local d = nil
    pcall(function() d = os.getenv("TEMP") or os.getenv("TMP") end)
    if not d or d == "" then return nil end
    -- Dấu gạch chéo ngược viết bằng string.char(92): đường nạp Lua của Auto làm hỏng chuỗi chứa gạch chéo đôi.
    local bs = string.char(92)
    if string.sub(d, -1) ~= bs then d = d .. bs end
    return d
end

local function MyName()
    local n = ""
    pcall(function() n = tostring(Player:GetName() or "") end)
    return n
end

local function NowSec()
    local t = 0
    pcall(function() t = os.time() end)
    return t or 0
end

-- Xuống ngựa an toàn qua GAutoAdapter.Ride(false) (thử bấm kỹ năng thú cưỡi rồi dự phòng DispelRide có BuffGuarded).
local function Dismount(nowMs)
    if KL3DUI and KL3DUI.IsMounted and GAutoAdapter and GAutoAdapter.Ride then
        if not KL3DUI.IsMounted() then return false end
        if GAutoAdapter.Ride(false, nowMs or 0) == "CASTING" then return true end
        return false
    end
    return false
end

-- Đã học kỹ năng sống chưa (EnumAction 'life', GetDefineID: 7 = Khai khoáng, 8 = Hái dược).
-- Trả về nil nếu game chưa nạp xong danh sách kỹ năng sống (na <= 0 ngay sau khi chuyển map).
local function HasLifeSkill(defineId)
    local has, count = false, 0
    pcall(function()
        local na = GetActionNum("life") or 0
        count = na
        local k = 0
        while k < na do
            local a = EnumAction(k, "life")
            if a and a:GetDefineID() == defineId then has = true break end
            k = k + 1
        end
    end)
    if count <= 0 then return nil end
    return has
end

local function ReadStat(key)
    local v = nil
    pcall(function() v = tonumber(Player:GetData(key)) end)
    return v
end

-- Nhiều tài khoản cùng bãi: mỗi tài khoản ghi bọc mình đang nhắm vào một tệp chung trong %TEMP%
-- (hạn 25 giây); tài khoản khác thấy thì bỏ qua bọc đó.
local CLAIM_TTL_S = 25
local Claims = { at = -1, list = {} }
local function ClaimKey(n) return tostring(U().GetScene()) .. ":" .. math.floor(n.x) .. ":" .. math.floor(n.y) end
local function ClaimsLoad(force)
    local now = NowSec()
    if not force and Claims.at == now then return Claims.list end
    Claims.at = now
    Claims.list = {}
    local dir = SharedDir()
    if not (dir and io and io.open) then return Claims.list end
    local fh = io.open(dir .. "KL3DAuto_BocDangLay.txt", "r")
    if fh then
        for l in fh:lines() do
            local f = SplitBy(l, "|")
            local exp = tonumber(f[3] or "") or 0
            if f[1] and f[2] and exp > now then Claims.list[f[1]] = { who = f[2], exp = exp } end
        end
        fh:close()
    end
    return Claims.list
end
local function ClaimsSave()
    local dir = SharedDir()
    if not (dir and io and io.open) then return end
    local fh = io.open(dir .. "KL3DAuto_BocDangLay.txt", "w")
    if not fh then return end
    for k, v in pairs(Claims.list) do fh:write(k .. "|" .. v.who .. "|" .. v.exp .. "\n") end
    fh:close()
end
local function ClaimedByOther(n)
    local c = ClaimsLoad(false)[ClaimKey(n)]
    return c ~= nil and c.who ~= MyName()
end
local function Claim(n)
    local me = MyName()
    ClaimsLoad(true)
    for k, v in pairs(Claims.list) do if v.who == me then Claims.list[k] = nil end end
    if n then Claims.list[ClaimKey(n)] = { who = me, exp = NowSec() + CLAIM_TTL_S } end
    ClaimsSave()
end

-- Danh sách đen dài hạn (30 phút) theo vị trí bọc scene:x:y (không theo sid vì sid đổi khi mọc lại),
-- lưu file %TEMP%\KL3DAuto_BocKhongToi.txt (dòng scene|x|y|hethanOsTime).
local function BadLoad()
    local G = ModKyNangSong.Gather
    G.bad = G.bad or {}
    if G._badLoaded then return G.bad end
    G._badLoaded = true
    local now = NowSec()
    local dir = SharedDir()
    if not (dir and io and io.open) then return G.bad end
    local fh = io.open(dir .. "KL3DAuto_BocKhongToi.txt", "r")
    if fh then
        for l in fh:lines() do
            local f = SplitBy(l, "|")
            local sc = tonumber(f[1] or "")
            local bx = tonumber(f[2] or "")
            local by = tonumber(f[3] or "")
            local exp = tonumber(f[4] or "") or 0
            if sc and bx and by and exp > now then
                G.bad[tostring(sc) .. ":" .. math.floor(bx) .. ":" .. math.floor(by)] = exp
            end
        end
        fh:close()
    end
    return G.bad
end
local function BadSave()
    local G = ModKyNangSong.Gather
    if not G.bad then return end
    local dir = SharedDir()
    if not (dir and io and io.open) then return end
    local now = NowSec()
    local fh = io.open(dir .. "KL3DAuto_BocKhongToi.txt", "w")
    if not fh then return end
    local nl = string.char(10)
    for k, exp in pairs(G.bad) do
        if exp > now then
            local f = SplitBy(k, ":")
            if table.getn(f) >= 3 then
                fh:write(f[1] .. "|" .. f[2] .. "|" .. f[3] .. "|" .. tostring(exp) .. nl)
            end
        end
    end
    fh:close()
end
local function IsBad(n)
    if not n then return false end
    local bad = BadLoad()
    local k = ClaimKey(n)
    local exp = bad[k]
    if not exp then return false end
    if NowSec() >= exp then
        bad[k] = nil
        return false
    end
    return true
end
local LearnedLoad
local function MarkBad(n, nowMs, why)
    if not n then return end
    local G = ModKyNangSong.Gather
    local bad = BadLoad()
    local k = ClaimKey(n)
    G.lanBad = G.lanBad or {}
    local lan = (G.lanBad[k] or 0) + 1
    G.lanBad[k] = lan
    local mins = (lan == 1) and 10 or 30
    bad[k] = NowSec() + mins * 60
    if G.canh then G.canh[k] = nil end
    if lan >= 2 then
        local sc = U().GetScene()
        local lp = LearnedLoad()[sc]
        if lp then
            local kept = {}
            local removed = false
            for _, p in ipairs(lp) do
                if U().Dist(p.x, p.y, n.x, n.y) <= 3.0 then
                    removed = true
                else
                    table.insert(kept, p)
                end
            end
            if removed then
                ModKyNangSong.Learned[sc] = kept
                ModKyNangSong._learnDirty = true
            end
        end
    end
    BadSave()
    GAutoAdapter.Log(string.format("Khai khoang: bo boc (%d,%d) %d phut - %s",
        math.floor(n.x or 0), math.floor(n.y or 0), mins, tostring(why or "")))
end

-- Tự học điểm mỏ: thấy bọc khoáng/dược ở đâu thì ghi lại (theo map) để đi tuần, lưu %TEMP%\KL3DAuto_DiemKhoang.txt.
ModKyNangSong.KD_VER = "KD-3 vuc + thoat ket (11/12)"
local LEARN_GAP = 10           -- 2 điểm cách nhau < 10 ô thì gộp
local LEARN_MAX = 40
LearnedLoad = function()
    if ModKyNangSong.Learned then return ModKyNangSong.Learned end
    ModKyNangSong.Learned = {}
    local dir = SharedDir()
    if not (dir and io and io.open) then return ModKyNangSong.Learned end
    local fh = io.open(dir .. "KL3DAuto_DiemKhoang.txt", "r")
    if fh then
        for l in fh:lines() do
            local f = SplitBy(l, ",")
            local m, x, y = tonumber(f[1] or ""), tonumber(f[2] or ""), tonumber(f[3] or "")
            if m and x and y then
                ModKyNangSong.Learned[m] = ModKyNangSong.Learned[m] or {}
                table.insert(ModKyNangSong.Learned[m], { map = m, x = x, y = y, learned = true })
            end
        end
        fh:close()
    end
    return ModKyNangSong.Learned
end
local function LearnedSave()
    local dir = SharedDir()
    if not (dir and io and io.open) then return end
    local fh = io.open(dir .. "KL3DAuto_DiemKhoang.txt", "w")
    if not fh then return end
    for m, pts in pairs(ModKyNangSong.Learned or {}) do
        for _, p in ipairs(pts) do fh:write(m .. "," .. math.floor(p.x) .. "," .. math.floor(p.y) .. "\n") end
    end
    fh:close()
end
local function LearnPoint(map, x, y)
    local LP = LearnedLoad()
    LP[map] = LP[map] or {}
    for _, p in ipairs(LP[map]) do
        if U().Dist(p.x, p.y, x, y) < LEARN_GAP then return false end
    end
    if table.getn(LP[map]) >= LEARN_MAX then return false end
    table.insert(LP[map], { map = map, x = math.floor(x), y = math.floor(y), learned = true })
    ModKyNangSong._learnDirty = true
    GAutoAdapter.Log(string.format("Khai khoang: ghi diem mo moi map %d (%d, %d), tong %d diem.", map, x, y, table.getn(LP[map])))
    return true
end

local PICK_GAP_MS = 900          -- GAutoFree: nhặt xong chờ 1 s
-- GAutoFree (DiTimBauVat): bọc trong 6 ô thì xuống ngựa và chạm luôn, game tự đi nốt tới bọc.
-- Bản cũ phải chạy tới sát 2 ô rồi mới chạm: game hay dừng cách bọc 2-3 ô (bọc chắn) nên đứng chờ
-- chống kẹt 4,5 s, cộng thêm 1,5 s chờ chạm và 1 nhịp xuống ngựa => khựng lâu.
local TOUCH_DIST = 6.0

--- Đi tới (x, y) trong map hiện tại; xa hơn C.MountDist thì lên ngựa trước. Trả trạng thái khác nil
--- khi đang gọi ngựa (lúc đó không ra lệnh chạy).
local function RideIfFar(x, y, nowMs)
    if ModKyNangSong._noRideUntil then
        if nowMs < ModKyNangSong._noRideUntil and (ModKyNangSong._noRideUntil - nowMs) <= 60000 then
            return nil
        end
        ModKyNangSong._noRideUntil = nil
    end
    if not C.UseMount or not GAutoAdapter.Ride then return nil end
    local px, py = U().GetPos()
    if U().Dist(px, py, x, y) <= (tonumber(C.MountDist) or 25) then return nil end
    if GAutoAdapter.Ride(true, nowMs) == "CASTING" then return "LEN_NGUA" end
    return nil
end
local function LogNodeResult(n, result, nowMs, fallbackAt)
    if not n then return end
    local G = ModKyNangSong.Gather
    local c = G and G.canh and G.canh[ClaimKey(n)]
    local sec = 0
    if c and c.since then
        sec = math.max(0, math.floor((nowMs - c.since) / 1000))
    elseif c and c.ms then
        local extra = (fallbackAt and nowMs > fallbackAt) and (nowMs - fallbackAt) or 0
        sec = math.max(0, math.floor((c.ms + extra) / 1000))
    elseif fallbackAt then
        sec = math.max(0, math.floor((nowMs - fallbackAt) / 1000))
    end
    GAutoAdapter.Log(string.format("Khai khoang: boc %d (%d,%d) kn=%d loai=%d => %s, %d giay",
        tonumber(n.sid) or -1, math.floor(n.x or 0), math.floor(n.y or 0),
        tonumber(n.abil) or -1, tonumber(n.type) or -1, tostring(result or ""), sec))
end

local function ConBoc(sid)
    for _, n in ipairs((ModKyNangSong.ListTrippers())) do
        if n.sid == sid then return true end
    end
    return false
end

local PICK_MAX_MS = 5000         -- quá 5 s mà bảng "Vật phẩm" vẫn mở => nhặt lỗi (túi đầy?)

--- Một bước thọc bọc. want(n) chọn bọc; maxDist tính từ (cx, cy).
--- Vòng một bọc: chạm (hàm của game) -> thanh thu thập (trạng thái 8) -> "Nhặt hết" tới khi bảng "Vật phẩm" đóng.
--- Trả về: trạng thái (nil = không có bọc nào cần làm), done (true khi vừa thu xong 1 bọc).
--- Sau khi done: ModKyNangSong.Gather.lastPick = "OK" (đã nhặt, bảng đóng) | "KHONG_CO_DO" | "LOI" (bảng vẫn mở).
function ModKyNangSong.StepGather(nowMs, want, cx, cy, maxDist, opts)
    if not ModKyNangSong.GatherAvailable() then return nil, false end
    opts = opts or {}
    local G = ModKyNangSong.Gather
    G.tried = G.tried or {}
    G.stuck = G.stuck or {}
    G.canh = G.canh or {}
    G.thieu = G.thieu or {}
    local scene = U().GetScene()
    local act = ActionState()

    if G.cur then
        local cur = G.cur
        if nowMs < cur.at then cur.at = nowMs end
        if cur.scene ~= scene then G.cur = nil G.muc = nil return nil, false end

        -- Bước nhặt: thanh thu thập đã chạy xong.
        if cur.pick then
            if nowMs < cur.pickAt then cur.pickAt = nowMs end
            local loot = LootOpen()
            if loot then cur.sawLoot = true end
            local finish = nil
            if cur.picks > 0 and not loot and (nowMs - cur.lastPick) >= 500 then
                finish = cur.sawLoot and "OK" or "KHONG_CO_DO"
                if not cur.sawLoot and (nowMs - cur.pickAt) < 2500 then finish = nil end
            end
            if not finish and (nowMs - cur.pickAt) >= PICK_MAX_MS then
                finish = loot and "LOI" or (cur.sawLoot and "OK" or "KHONG_CO_DO")
            end
            if finish then
                local tk = TakenKey(cur.n)
                if finish == "KHONG_CO_DO" and opts.touch and (G.thieu[tk] or 0) < 2 then
                    if ConBoc(cur.n.sid) then
                        G.cur = nil
                        G.thieu[tk] = (G.thieu[tk] or 0) + 1
                        return "THU_LAI_" .. cur.n.sid, false
                    end
                end
                if opts.touch then
                    LogNodeResult(cur.n, finish, nowMs, cur.at)
                    if finish == "OK" and not opts.noLearn then
                        LearnPoint(scene, cur.n.x, cur.n.y)
                    end
                    G.canh[ClaimKey(cur.n)] = nil
                    G.muc = nil
                end
                G.thieu[tk] = nil
                MarkTaken(cur.n, nowMs)
                G.cur = nil
                G.count = (G.count or 0) + 1
                G.lastPick = finish
                G.noStart = 0
                -- Đo tinh lực / hoạt lực mỗi lần thu (để biết khi nào phải chờ hồi).
                if cur.e0 then
                    local e1, v1 = ReadStat("ENERGY"), ReadStat("VIGOR")
                    if e1 and cur.e0 > e1 then G.costE = math.max(G.costE or 0, cur.e0 - e1) end
                    if v1 and cur.v0 and cur.v0 > v1 then G.costV = math.max(G.costV or 0, cur.v0 - v1) end
                end
                if opts.claim then Claim(nil) end
                if finish == "OK" then G.picked = (G.picked or 0) + 1 end
                return "THU_XONG_" .. cur.n.sid, true
            end
            if (nowMs - cur.lastPick) >= PICK_GAP_MS then
                PickAll()
                cur.picks = cur.picks + 1
                cur.lastPick = nowMs
            end
            return "NHAT_" .. cur.n.sid, false
        end

        if act == 8 then
            cur.busy = true
            if (nowMs - cur.at) > GATHER_MAX_MS then
                if opts.touch then
                    LogNodeResult(cur.n, "BOC_QUA_GIO", nowMs, cur.at)
                    G.canh[ClaimKey(cur.n)] = nil
                    G.muc = nil
                end
                MarkTaken(cur.n, nowMs)
                G.cur = nil
                if opts.claim then Claim(nil) end
                return "BOC_QUA_GIO", false
            end
            return "DANG_THU_" .. cur.n.sid, false
        end
        if cur.busy then
            -- Thanh thu thập xong => "Nhặt hết" ngay, rồi nhặt lại mỗi ~1 s tới khi bảng "Vật phẩm" đóng.
            cur.pick = true
            cur.pickAt = nowMs
            cur.sawLoot = LootOpen()
            PickAll()
            cur.picks = 1
            cur.lastPick = nowMs
            return "NHAT_" .. cur.n.sid, false
        end
        if (nowMs - cur.at) < GATHER_START_MS then return "CHO_THU_" .. cur.n.sid, false end
        if cur.tries >= GATHER_TRIES then
            -- Chạm 3 lần không lên thanh thu: bọc của người khác đang thu, quá cấp, hết tinh lực...
            -- iAuto: cho vào danh sách đen (bỏ 10 phút), chọn bọc khác.
            MarkTaken(cur.n, nowMs)
            if opts.touch then
                MarkBad(cur.n, nowMs, "cham 3 lan khong thu duoc")
                G.muc = nil
                ModKyNangSong._noRideUntil = nowMs + 8000
                GAutoAdapter._noRideUntil = nowMs + 8000
            end
            G.cur = nil
            G.noStart = (G.noStart or 0) + 1
            G.lastFail = cur.n
            if opts.claim then Claim(nil) end
            return "BOC_KHONG_THU_DUOC", false
        end
        -- chưa bắt đầu thu: gọi lại (rơi xuống phần dưới với cùng bọc)
    end

    -- Bảng "Vật phẩm" còn mở từ lần trước (ví dụ bấm tay): nhặt trước rồi mới chạm bọc mới.
    if LootOpen() and Every("kns_pick_left", nowMs, PICK_GAP_MS) then
        PickAll()
        return "NHAT_CON_SOT", false
    end

    local list = ModKyNangSong.ListTrippers()
    local target = nil
    if G.cur then
        for _, n in ipairs(list) do
            if n.sid == G.cur.n.sid then target = n break end
        end
        if not target then G.cur = nil end
    end
    if not target then
        local lim = maxDist or C.GatherRadius
        local bs = 1e9
        local kept, keptScore = nil, 1e9
        for _, n in ipairs(list) do
            if n.kind == "R" and not IsTaken(n, nowMs) and not (opts.touch and IsBad(n)) and want(n) and not (opts.claim and ClaimedByOther(n)) then
                local d = U().Dist(cx, cy, n.x, n.y)
                -- iAuto: ưu tiên bọc chưa thử (bọc đã chạm hỏng bị đẩy xa thêm 30 ô).
                local score = d + ((G.tried[TakenKey(n)] or 0) > 0 and 30 or 0)
                if d < lim and score < bs then target, bs = n, score end
                if opts.touch and G.muc and d < (lim + 15) then
                    if n.sid == G.muc.sid or ClaimKey(n) == G.muc.key then
                        if score < keptScore then kept, keptScore = n, score end
                    end
                end
            end
        end
        if opts.touch and kept then
            if not target or (keptScore - bs) < 15 then
                target, bs = kept, keptScore
            end
        end
        if opts.touch then
            if target then
                G.muc = { sid = target.sid, key = ClaimKey(target) }
            else
                G.muc = nil
            end
        end
        if target and opts.claim then Claim(target) end
    end
    if not target then return nil, false end

    if opts.touch and not G.cur then
        local ck = ClaimKey(target)
        local c = G.canh[ck]
        if not c or (nowMs - c.at) > 300000 then
            c = { ms = 0, at = nowMs, since = nowMs }
            G.canh[ck] = c
        else
            local dt = nowMs - c.at
            if dt > 0 then
                if dt > 3000 then dt = 3000 end
                c.ms = (c.ms or 0) + dt
            end
            c.at = nowMs
        end
        if (c.ms or 0) >= 45000 then
            MarkBad(target, nowMs, "qua 45 giay khong lay duoc")
            MarkTaken(target, nowMs)
            G.canh[ck] = nil
            G.goKey = nil
            G.goSince = nil
            G.goBest = nil
            G.goBestAt = nil
            G.cur = nil
            G.muc = nil
            if opts.claim then Claim(nil) end
            if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
            return "BO_BOC_KET", false
        end
    end

    local function CheckMoveStuck(t, mvs, dist)
        local tk = TakenKey(t)
        if G.goKey ~= tk then
            G.goKey = tk
            G.goSince = nowMs
            G.goBest = dist
            G.goBestAt = nowMs
        end
        if nowMs < (G.goSince or nowMs) then G.goSince = nowMs end
        if opts.touch and dist then
            if nowMs < (G.goBestAt or nowMs) then G.goBestAt = nowMs end
            -- Đang vòng qua tường: khoảng cách thẳng không giảm nhưng nhân vật vẫn chạy thì chưa phải kẹt (hạn chung 45 giây vẫn tính).
            local gx, gy = U().GetPos()
            if G.goPosKey ~= tk or U().Dist(gx, gy, G.goX, G.goY) >= 6 then
                G.goPosKey, G.goX, G.goY = tk, gx, gy
                G.goBestAt = nowMs
            end
            if G.goBest == nil or dist <= G.goBest - 1.0 then
                G.goBest = dist
                G.goBestAt = nowMs
            elseif dist < 15 and (nowMs - (G.goBestAt or nowMs)) >= 16000 then
                MarkBad(t, nowMs, "khong lai gan duoc")
                MarkTaken(t, nowMs)
                G.stuck[tk] = nil
                G.goKey = nil
                G.goSince = nil
                G.goBest = nil
                G.goBestAt = nil
                G.cur = nil
                G.muc = nil
                ModKyNangSong._noRideUntil = nowMs + 8000
                GAutoAdapter._noRideUntil = nowMs + 8000
                if opts.claim then Claim(nil) end
                if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
                return true
            end
        end
        if mvs == "DI_VONG" or mvs == "STUCK" then
            G.stuck[tk] = (G.stuck[tk] or 0) + 1
        end
        local sc = G.stuck[tk] or 0
        local stuckLim = opts.touch and 4 or 6
        local timedOut = (nowMs - (G.goSince or nowMs)) >= 60000
        if mvs == "KET_HAN" or sc >= stuckLim or timedOut then
            if opts.touch then
                MarkBad(t, nowMs, string.format("khong toi duoc (ly do=%s, ket=%d)", tostring(mvs), sc))
                G.muc = nil
                ModKyNangSong._noRideUntil = nowMs + 8000
                GAutoAdapter._noRideUntil = nowMs + 8000
            else
                GAutoAdapter.Log(string.format("Khai khoang: bo boc %d (%d,%d) khong toi duoc (ly do=%s, ket=%d).",
                    tonumber(t.sid) or -1, math.floor(t.x or 0), math.floor(t.y or 0), tostring(mvs), sc))
            end
            MarkTaken(t, nowMs)
            G.stuck[tk] = nil
            G.goKey = nil
            G.goSince = nil
            G.goBest = nil
            G.goBestAt = nil
            G.cur = nil
            if opts.claim then Claim(nil) end
            if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
            return true
        end
        return false
    end

    local px, py = U().GetPos()
    local dTarget = U().Dist(px, py, target.x, target.y)
    if opts.touch then
        -- Khoáng / dược: chạm từ <= 6 ô. Lần trước chạm từ xa mà không lên thanh thu thì lần này đi sát.
        local touchAt = opts.touch
        if G.cur and G.cur.n.sid == target.sid and G.cur.tries >= 1 then touchAt = 2.5 end
        if dTarget > touchAt then
            if opts.ride then
                local rs = RideIfFar(target.x, target.y, nowMs)
                if rs then return rs, false end
            end
            local _, mvs = GAutoAdapter.MoveTo(target.x, target.y, scene, nowMs, touchAt - 0.5)
            if CheckMoveStuck(target, mvs, dTarget) then return "BO_BOC_KET", false end
            return "DEN_BOC_" .. target.sid, false
        end
    elseif dTarget > 3.0 then
        -- Trồng trọt (đã chạy ổn): giữ cách cũ, chạy sát rồi mới chạm.
        local okm, mvs = GAutoAdapter.MoveTo(target.x, target.y, scene, nowMs)
        if not okm or mvs ~= "ARRIVED" then
            if CheckMoveStuck(target, mvs, dTarget) then return "BO_BOC_KET", false end
            return "DEN_BOC_" .. target.sid, false
        end
    end
    G.goKey = nil
    G.goSince = nil
    G.goBest = nil
    G.goBestAt = nil
    if act == 8 then return "DANG_BAN", false end
    -- GAutoFree: xuống ngựa trước khi thu.
    if Dismount(nowMs) then return "XUONG_NGUA", false end
    if not Every("kns_thoc", nowMs, opts.touch and 600 or 1500) then return "CHO_THOC_" .. target.sid, false end
    local e0, v0 = ReadStat("ENERGY"), ReadStat("VIGOR")
    G.tried[TakenKey(target)] = (G.tried[TakenKey(target)] or 0) + 1
    local ok, r = pcall(KL3D_TripperActive, tostring(target.sid))
    r = ok and tostring(r) or "ERR"
    if r == "OK" then
        if G.cur and G.cur.n.sid == target.sid then
            G.cur.tries = G.cur.tries + 1
            G.cur.at = nowMs
        else
            G.cur = { n = target, at = nowMs, tries = 1, busy = false, scene = scene }
        end
        G.cur.e0, G.cur.v0 = e0, v0
        return "THOC_" .. target.sid, false
    end
    if r == "BUSY" then return "DANG_BAN", false end
    if opts.touch then
        LogNodeResult(target, "BOC_LOI_" .. r, nowMs, G.cur and G.cur.at or nowMs)
        G.canh[ClaimKey(target)] = nil
        G.muc = nil
    end
    MarkTaken(target, nowMs)
    G.cur = nil
    if opts.claim then Claim(nil) end
    return "BOC_LOI_" .. r, false
end

--- Dòng chẩn đoán: liệt kê bọc quanh nhân vật kèm mọi ô có thể là mã loại (nút "Dò bọc")
function ModKyNangSong.DiagTrippers()
    local list, st = ModKyNangSong.ListTrippers()
    local px, py = 0, 0
    if U() and U().GetPos then px, py = U().GetPos() end
    local parts = { "Core=" .. tostring(st), "Act=" .. tostring(ActionState()), "So=" .. table.getn(list) }
    for _, n in ipairs(list) do
        table.insert(parts, string.format("[%s id=%d (%.0f,%.0f) cach=%.0f kn=%d d=%d/%d/%d/%d/%d/%d/%d/%d]",
            n.kind, n.sid, n.x, n.y, U().Dist(px, py, n.x, n.y), n.abil,
            n.d[1], n.d[2], n.d[3], n.d[4], n.d[5], n.d[6], n.d[7], n.d[8]))
    end
    __KL3D_OUT = table.concat(parts, " ")
    return __KL3D_OUT
end

local function GatherAtPoint(nowMs)
    -- Tại điểm tuần tra: còn bảng "Vật phẩm" mở thì "Nhặt hết".
    if LootOpen() then PickAll() end
end

-- KK-02a: Canh kẹt trạng thái thu thập (KL3D_ActionState() == 8 quá 20 s).
-- Chỉ can thiệp sau 20 s (thu bình thường <= 9 s giữ nguyên luồng cũ).
local function GatherStateWatch(nowMs)
    local act = ActionState()
    if act ~= 8 then
        local st8 = ModKyNangSong._st8
        if st8 then
            if st8.autoTrainOn then
                pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
            end
            if st8.intervened then
                local sec = math.max(0, math.floor((nowMs - (st8.since or nowMs)) / 1000))
                GAutoAdapter.Log(string.format("Khai khoang: da thoat trang thai thu thap sau %d giay (buoc %s).",
                    sec, tostring(st8.lastStep or st8.step or 0)))
                ModKyNangSong._noRideUntil = nowMs + 8000
                if GAutoAdapter then GAutoAdapter._noRideUntil = nowMs + 8000 end
                if GAutoAdapter and GAutoAdapter.ResetStuck then pcall(GAutoAdapter.ResetStuck) end
            end
            ModKyNangSong._st8 = nil
        end
        return nil
    end

    local st8 = ModKyNangSong._st8
    if not st8 then
        ModKyNangSong._st8 = { since = nowMs, step = 0, stepAt = nowMs }
        return nil
    end
    if nowMs < st8.since then st8.since = nowMs end
    local elapsed = nowMs - st8.since
    if elapsed < 20000 then return nil end

    st8.intervened = true
    if st8.autoTrainOn then
        if not st8.autoTrainOffAt or nowMs >= st8.autoTrainOffAt or (st8.autoTrainOffAt - nowMs) > 60000 then
            pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
            st8.autoTrainOn = nil
            st8.autoTrainOffAt = nil
        end
    end

    local sec = math.floor(elapsed / 1000)
    if st8.stepAt and (st8.stepAt - nowMs) > 180000 then st8.stepAt = nowMs end

    if not st8.stepAt or nowMs >= st8.stepAt then
        st8.waitingRetry = nil
        local px, py = 0, 0
        pcall(function() if U() and U().GetPos then px, py = U().GetPos() end end)
        local ix, iy = math.floor(px or 0), math.floor(py or 0)

        if st8.step == 0 then
            st8.step = 1
            st8.lastStep = 1
            st8.stepAt = nowMs + 5000
            local G = ModKyNangSong.Gather
            if G and G.cur then
                if G.cur.n then MarkTaken(G.cur.n, nowMs) end
                G.cur = nil
                Claim(nil)
            end
            if LootOpen() then pcall(PickAll) end
            GAutoAdapter.Log(string.format("Khai khoang: ket trang thai thu thap (act=8) %d giay tai (%d,%d), thu ngat: nhat do.",
                sec, ix, iy))
        elseif st8.step == 1 then
            st8.step = 2
            st8.lastStep = 2
            st8.stepAt = nowMs + 5000
            local okm, r1, r2 = pcall(function()
                if U() and U().ToggleMount then return U().ToggleMount() end
                return false, "NOAPI"
            end)
            local res = okm and (tostring(r1) .. "/" .. tostring(r2 or "")) or ("ERR:" .. tostring(r1))
            GAutoAdapter.Log(string.format("Khai khoang: ket trang thai thu thap (act=8) %d giay tai (%d,%d), thu ngat: bam ky nang thu cuoi (%s).",
                sec, ix, iy, res))
        elseif st8.step == 2 then
            st8.step = 3
            st8.lastStep = 3
            st8.stepAt = nowMs + 5000
            pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(true) end end)
            st8.autoTrainOn = true
            st8.autoTrainOffAt = nowMs + 4000
            GAutoAdapter.Log(string.format("Khai khoang: ket trang thai thu thap (act=8) %d giay tai (%d,%d), thu ngat: bat tu danh 4 giay.",
                sec, ix, iy))
        else
            if st8.autoTrainOn then
                pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
                st8.autoTrainOn = nil
                st8.autoTrainOffAt = nil
            end
            st8.step = 0
            st8.stepAt = nowMs + 120000
            st8.waitingRetry = true
            if not st8.lastWarnAt or nowMs < st8.lastWarnAt or (nowMs - st8.lastWarnAt) >= 60000 then
                st8.lastWarnAt = nowMs
                GAutoAdapter.Log(string.format("Khai khoang: KET trang thai thu thap %d giay, chua ngat duoc - cho game tu het, 2 phut thu lai.", sec))
            end
        end
    elseif st8.waitingRetry then
        if not st8.lastWarnAt or nowMs < st8.lastWarnAt or (nowMs - st8.lastWarnAt) >= 60000 then
            st8.lastWarnAt = nowMs
            GAutoAdapter.Log(string.format("Khai khoang: KET trang thai thu thap %d giay, chua ngat duoc - cho game tu het, 2 phut thu lai.", sec))
        end
    end

    return "KET_THU_THAP"
end

-- KK-02b: Tự vệ khi bị đánh và không đi được (ví dụ bị quái đánh lúc đang cưỡi).
local function FinishDefend(nowMs, whyLog, startUnstick)
    pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
    ModKyNangSong._def = nil
    if GAutoAdapter and GAutoAdapter.ResetStuck then pcall(GAutoAdapter.ResetStuck) end
    if LootOpen() then pcall(PickAll) end
    ModKyNangSong._noRideUntil = nowMs + 8000
    if GAutoAdapter then GAutoAdapter._noRideUntil = nowMs + 8000 end
    ModKyNangSong._defCooldownUntil = nowMs + 60000
    if startUnstick then
        if ModKyNangSong.Patrol then ModKyNangSong.Patrol.unsticking = true end
        if GAutoAdapter then GAutoAdapter._unstick = nil end
    end
    if whyLog then GAutoAdapter.Log(whyLog) end
end

local function DefendWatch(nowMs)
    local isDead = false
    pcall(function() if U() and U().IsDead then isDead = U().IsDead() end end)
    if isDead then
        if ModKyNangSong._def then FinishDefend(nowMs, nil, false) end
        return nil
    end
    if not (GAutoAdapter and GAutoAdapter.GetPlayerInfo) then return nil end

    local okInfo, info = pcall(GAutoAdapter.GetPlayerInfo)
    if not okInfo or not info then return nil end
    local hp = tonumber(info.HPPercent)
    local px, py = tonumber(info.X), tonumber(info.Y)
    if not hp or not px or not py then return nil end

    ModKyNangSong._hpHist = ModKyNangSong._hpHist or {}
    local hist = ModKyNangSong._hpHist
    local hn = table.getn(hist)
    if hn > 0 and nowMs < hist[hn].at then
        hist = {}
        ModKyNangSong._hpHist = hist
        hn = 0
    end
    if hn == 0 or (nowMs - hist[hn].at) >= 1000 then
        table.insert(hist, { at = nowMs, hp = hp, x = px, y = py })
        while table.getn(hist) > 12 do table.remove(hist, 1) end
        hn = table.getn(hist)
    end

    local def = ModKyNangSong._def
    if def then
        if nowMs < def.since then def.since = nowMs end
        if nowMs < def.lastDrop then def.lastDrop = nowMs end
        if def.lastHp and hp < def.lastHp then
            def.lastDrop = nowMs
        end
        def.lastHp = hp
        if (nowMs - def.lastDrop) >= 8000 then
            FinishDefend(nowMs, "Khai khoang: het bi danh, tat tu danh, dao tiep.", false)
            return nil
        end
        if (nowMs - def.since) >= 45000 then
            FinishDefend(nowMs, "Khai khoang: tu ve 45 giay van bi danh - tat tu danh, thu thoat ket.", true)
            return nil
        end
        return "TU_VE"
    end

    if ModKyNangSong._defCooldownUntil then
        if nowMs < ModKyNangSong._defCooldownUntil and (ModKyNangSong._defCooldownUntil - nowMs) <= 60000 then
            return nil
        end
        ModKyNangSong._defCooldownUntil = nil
    end

    if ActionState() == 8 then return nil end
    local G = ModKyNangSong.Gather
    if G and G.cur and G.cur.busy then return nil end

    local maxHp10s = hp
    local has6s = false
    local maxDist6s = 0
    local stillSince = nowMs
    local i = hn
    while i >= 1 do
        local s = hist[i]
        local age = nowMs - s.at
        if age <= 10500 then
            if s.hp > maxHp10s then maxHp10s = s.hp end
        end
        local d = U().Dist(s.x, s.y, px, py)
        if age <= 6500 then
            if d > maxDist6s then maxDist6s = d end
        end
        if age >= 6000 then has6s = true end
        i = i - 1
    end
    i = hn
    while i >= 1 do
        local s = hist[i]
        if U().Dist(s.x, s.y, px, py) < 1.5 then
            stillSince = s.at
        else
            break
        end
        i = i - 1
    end

    if has6s and maxDist6s < 1.5 and (maxHp10s - hp) >= 3 then
        local mounted = 0
        pcall(function() if U() and U().IsMounted and U().IsMounted() then mounted = 1 end end)
        local stillSec = math.max(0, math.floor((nowMs - stillSince) / 1000))
        ModKyNangSong._def = { since = nowMs, lastDrop = nowMs, lastHp = hp }
        GAutoAdapter.Log(string.format("Khai khoang: bi danh tai (%d,%d), HP %d%% -> %d%%, dung yen %d giay (cuoi=%d) - bat tu danh de danh tra.",
            math.floor(px), math.floor(py), math.floor(maxHp10s + 0.5), math.floor(hp + 0.5), stillSec, mounted))
        if G and G.cur then
            G.cur = nil
            Claim(nil)
        end
        ModKyNangSong._noRideUntil = nowMs + 20000
        if GAutoAdapter then GAutoAdapter._noRideUntil = nowMs + 20000 end
        pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(true) end end)
        return "TU_VE"
    end

    return nil
end

local function DiemTuan(map)
    local raw = {}
    local function HasNear(x, y, gap)
        for _, q in ipairs(raw) do
            if gap <= 0 then
                if q.x == x and q.y == y then return true end
            elseif U().Dist(q.x, q.y, x, y) < gap then
                return true
            end
        end
        return false
    end
    for _, p in ipairs(PointsForMap(map)) do
        if not HasNear(p.x, p.y, 0) then table.insert(raw, p) end
    end
    for _, p in ipairs((LearnedLoad())[map] or {}) do
        if not HasNear(p.x, p.y, LEARN_GAP) then table.insert(raw, p) end
    end
    local n = table.getn(raw)
    if n <= 1 then return raw end

    local px, py = 0, 0
    if U() and U().GetPos then px, py = U().GetPos() end
    local used = {}
    local out = {}
    local cx, cy = px, py
    local k = 1
    while k <= n do
        local bestIdx, bestD = nil, 1e9
        local i = 1
        while i <= n do
            if not used[i] then
                local d = U().Dist(cx, cy, raw[i].x, raw[i].y)
                if d < bestD then
                    bestD = d
                    bestIdx = i
                end
            end
            i = i + 1
        end
        if not bestIdx then break end
        used[bestIdx] = true
        local chosen = raw[bestIdx]
        table.insert(out, chosen)
        cx, cy = chosen.x, chosen.y
        k = k + 1
    end
    return out
end
ModKyNangSong.DiemTuan = DiemTuan

local function StepKhoangDuoc(nowMs, job)
    local map = job and job.map or C.MapId
    if not map or map < 0 then map = (U() and U().GetScene()) or -1 end
    local curScene = (U() and U().GetScene()) or -1
    local dungIm = (not job) and C.DungIm

    -- Điểm tuần tra: khi chạy job Q bang chỉ dùng job.pts (không trộn điểm tự học);
    -- KNS thường (không đứng im) đi theo thứ tự điểm gần nhất (DiemTuan).
    local pts
    if job then
        pts = job.pts or {}
    elseif dungIm then
        pts = PointsForMap(map)
        for _, p in ipairs((LearnedLoad())[map] or {}) do table.insert(pts, p) end
    end

    local jobKey = job and (tostring(job.map or -1) .. ":" .. tostring(job.abil or -1) .. ":" .. tostring(job.type or -1)) or nil
    local pt = ModKyNangSong.Patrol
    if pt.kdMap ~= map or pt.kdJob ~= jobKey then
        pt = GAutoAdapter.Patrol.New("KNS")
        pt.kdMap = map
        pt.kdJob = jobKey
        if job then
            local n = table.getn(pts)
            if n > 1 then pt.idx = math.random(1, n) end
        else
            pt.idx = 1
        end
        ModKyNangSong.Patrol = pt
        ModKyNangSong._fixed = nil
        ModKyNangSong._tuan = nil
        ModKyNangSong._tuanMap = nil
        ModKyNangSong._tuanLap = nil
    end

    if curScene ~= map and map >= 0 then
        local _, st = GAutoAdapter.GoToMap(map, nowMs)
        return "KNS_CHUYEN_MAP_" .. tostring(st)
    end

    if not job and not dungIm then
        -- Dựng lại sau mỗi vòng: dựng ngay khi học điểm mới sẽ quay lại các điểm vừa qua, không tới được điểm xa.
        local lap = ModKyNangSong.Patrol.lap or 0
        if not ModKyNangSong._tuan or ModKyNangSong._tuanMap ~= map or ModKyNangSong._tuanLap ~= lap then
            ModKyNangSong._tuan = DiemTuan(map)
            ModKyNangSong._tuanMap = map
            ModKyNangSong._tuanLap = lap
            ModKyNangSong.Patrol.idx = 1
        end
        pts = ModKyNangSong._tuan
    end

    local w1 = GatherStateWatch(nowMs)
    if w1 then return "KNS_" .. w1 end
    local w2 = DefendWatch(nowMs)
    if w2 then return "KNS_" .. w2 end

    if dungIm then
        if not ModKyNangSong._fixed or ModKyNangSong._fixed.map ~= map then
            local x, y = U().GetPos()
            local best, bd = pts[1], 1e9
            for _, p in ipairs(pts) do
                local d = U().Dist(x, y, p.x, p.y)
                if d < bd then best, bd = p, d end
            end
            ModKyNangSong._fixed = best
        end
        pts = { ModKyNangSong._fixed }
    end

    -- Thọc bọc như GAutoFree: có bọc hợp lệ trong vòng C.GatherRadius thì ưu tiên thu trước,
    -- không có mới đi tuần. Chỉ tích "Khoáng + Dược" (không tích ô con) = thu cả hai loại.
    local wantMine, wantHerb
    if job then
        wantMine = (job.abil == C.AbilMine)
        wantHerb = (job.abil == C.AbilHerb)
    else
        local both = C.Enabled and not C.KhaiKhoang and not C.HaiDuoc
        wantMine = C.KhaiKhoang or both
        wantHerb = C.HaiDuoc or both
    end
    local G = ModKyNangSong.Gather
    local busy = G.cur ~= nil

    -- Chỉ tài khoản đã học mới đào (EnumAction 'life': 7 Khai khoáng, 8 Hái dược).
    if Every("kd_skill", nowMs, 30000) or ModKyNangSong._hasMine == nil then
        local hm = HasLifeSkill(7)
        local hh = HasLifeSkill(8)
        if hm ~= nil then ModKyNangSong._hasMine = hm end
        if hh ~= nil then ModKyNangSong._hasHerb = hh end
    end
    if wantMine and ModKyNangSong._hasMine == false then
        wantMine = false
        if Every("kd_warn_mine", nowMs, 300000) then GAutoAdapter.Log("Khai khoang: nhan vat chua hoc Khai khoang, bo qua mo.") end
    end
    if wantHerb and ModKyNangSong._hasHerb == false then
        wantHerb = false
        if Every("kd_warn_herb", nowMs, 300000) then GAutoAdapter.Log("Hai duoc: nhan vat chua hoc Hai duoc, bo qua duoc.") end
    end
    if not wantMine and not wantHerb then return "KNS_CHUA_HOC_KY_NANG" end

    -- Túi đầy: dừng và báo (Sandy 13:43). Còn chỗ thì tự chạy lại.
    if not busy and Every("kd_bag", nowMs, 3000) then
        local used, mx = 0, 0
        pcall(function() used, mx = U().BagUsage() end)
        if mx > 0 and used >= mx then
            ModKyNangSong._bagFull = used
        elseif G.lastPick == "LOI" then
            -- Nhặt hết không vào túi 2 lần liền (túi đầy loại đồ này).
            G.pickFail = (G.pickFail or 0) + 1
            G.lastPick = nil
            if G.pickFail >= 2 then ModKyNangSong._bagFull = used end
        elseif ModKyNangSong._bagFull and used < ModKyNangSong._bagFull then
            ModKyNangSong._bagFull = nil
            G.pickFail = 0
            GAutoAdapter.Log("Khai khoang: tui da co cho trong, dao tiep.")
        end
        if G.lastPick == "OK" then G.pickFail = 0 end
        if ModKyNangSong._bagFull and not ModKyNangSong._bagLogged then
            ModKyNangSong._bagLogged = true
            GAutoAdapter.Log(string.format("Khai khoang: TUI DAY (%d/%d) - dung dao. Don tui la Auto tu dao tiep.", used, mx))
        end
        if not ModKyNangSong._bagFull then ModKyNangSong._bagLogged = nil end
    end
    if ModKyNangSong._bagFull and not busy then
        if LootOpen() and Every("kd_pick_full", nowMs, 3000) then PickAll() end
        return "KNS_TUI_DAY"
    end

    -- Tinh lực / hoạt lực: hết thì chờ hồi rồi chạy tiếp (Sandy 13:43). Mức cần = mức đã đo được mỗi lần thu.
    if not busy then
        local e, v = ReadStat("ENERGY"), ReadStat("VIGOR")
        local needE, needV = math.max(G.costE or 0, 1), math.max(G.costV or 0, 1)
        local lowE = (G.costE or 0) > 0 and e and e < needE
        local lowV = (G.costV or 0) > 0 and v and v < needV
        if (e and e <= 0 and (G.costE or 0) > 0) or (v and v <= 0 and (G.costV or 0) > 0) then lowE = true end
        if lowE or lowV then
            if Every("kd_energy_log", nowMs, 60000) then
                GAutoAdapter.Log(string.format("Khai khoang: het tinh luc (tinh luc %s, hoat luc %s; moi lan dao ton %d/%d) - cho hoi roi dao tiep.",
                    tostring(e), tostring(v), G.costE or 0, G.costV or 0))
            end
            ModKyNangSong._waitEnergy = true
            return "KNS_CHO_TINH_LUC"
        end
        if ModKyNangSong._waitEnergy then
            ModKyNangSong._waitEnergy = nil
            GAutoAdapter.Log("Khai khoang: tinh luc da hoi, dao tiep.")
        end
    end

    -- Lưu điểm tự học khi có thay đổi (điểm học chỉ được ghi khi thu xong OK, hoặc xoá khi hỏng 2 lần).
    if ModKyNangSong._learnDirty and Every("kd_learn_save", nowMs, 60000) then
        ModKyNangSong._learnDirty = nil
        LearnedSave()
    end

    local P = ModKyNangSong.Patrol
    if P.unsticking or P.ketCung then
        local s = GAutoAdapter.Patrol.Step(P, pts, dungIm and 1e9 or C.PatrolDwellMs, nowMs,
            function() GatherAtPoint(nowMs) end, nil, dungIm and 2.0 or C.PatrolTol)
        if s == "KET_CUNG" then return "KNS_KET_CUNG" end
        return "KNS_" .. s
    end

    local cx, cy = U().GetPos()
    if dungIm and ModKyNangSong._fixed then cx, cy = ModKyNangSong._fixed.x, ModKyNangSong._fixed.y end
    local wantFn
    if job then
        wantFn = function(n)
            return (n.abil == job.abil or n.abil < 0) and n.type == job.type
        end
    else
        wantFn = function(n)
            return (wantMine and IsMineNode(n)) or (wantHerb and IsHerbNode(n))
        end
    end
    local gs = ModKyNangSong.StepGather(nowMs, wantFn, cx, cy, C.GatherRadius, { claim = true, touch = TOUCH_DIST, ride = true, noLearn = (job ~= nil) })
    if gs then
        -- Chạm liên tiếp 4 bọc không lên thanh thu: có thể quá cấp / bị ngắt. Ghi log để biết.
        if (G.noStart or 0) >= 4 and Every("kd_nostart_log", nowMs, 120000) then
            local f = G.lastFail
            GAutoAdapter.Log(string.format("Khai khoang: cham %d bo lien tiep khong thu duoc (bo vua roi: ky nang %s, loai %s). Co the qua cap hoac dang cuoi ngua.",
                G.noStart, f and tostring(f.abil) or "?", f and tostring(f.type) or "?"))
        end
        return "KNS_" .. gs
    end

    if table.getn(pts) == 0 then
        -- Chưa có điểm tuần tra cho map này: đứng quét bọc quanh đây, gặp bọc là tự ghi điểm.
        return "KNS_MAP_KHONG_CO_DIEM"
    end
    -- Đi tuần: điểm kế tiếp xa hơn C.MountDist thì lên ngựa (GAutoFree: CallLenNgua khi không có bọc).
    if not P.ketCung and not P.unsticking and not P.arrivedAt and not dungIm then
        local np = pts[P.idx] or pts[1]
        if np and (np.map == nil or np.map == curScene) then
            local rs = RideIfFar(np.x, np.y, nowMs)
            if rs then return "KNS_" .. rs end
        end
    end
    local s = GAutoAdapter.Patrol.Step(P, pts, dungIm and 1e9 or C.PatrolDwellMs, nowMs,
        function() GatherAtPoint(nowMs) end, nil, dungIm and 2.0 or C.PatrolTol)
    if s == "KET_CUNG" then return "KNS_KET_CUNG" end
    return "KNS_" .. s
end

-- QB-17: API cho Q bang tự hái dược / đào khoáng theo job
function ModKyNangSong.HasSkill(defineId)
    return HasLifeSkill(defineId)
end

function ModKyNangSong.StepQuest(nowMs, job)
    return StepKhoangDuoc(nowMs, job)
end

function ModKyNangSong.StopQuest()
    local G = ModKyNangSong.Gather
    if G then
        G.cur = nil
        G.muc = nil
        G.goKey = nil
        G.goSince = nil
        G.goBest = nil
        G.goBestAt = nil
    end
    Claim(nil)
    if ModKyNangSong._def or (ModKyNangSong._st8 and ModKyNangSong._st8.autoTrainOn) then
        pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
    end
    ModKyNangSong._def = nil
    if ModKyNangSong._st8 and ModKyNangSong._st8.autoTrainOn then
        ModKyNangSong._st8.autoTrainOn = nil
        ModKyNangSong._st8.autoTrainOffAt = nil
    end
    if ModKyNangSong.Patrol and ModKyNangSong.Patrol.kdJob then
        ModKyNangSong.Patrol = GAutoAdapter.Patrol.New("KNS")
    end
    ModKyNangSong._fixed = nil
    ModKyNangSong._bagFull = nil
    ModKyNangSong._bagLogged = nil
end

-- ---------------------------------------------------------------------------
-- 2. Trồng trọt (2 NPC Người Rơm)
-- ---------------------------------------------------------------------------
-- Lưu ý: chuỗi từ C# (ExecuteLua) đã được mã hóa VISCII sẵn, KHÔNG gọi ToGame() lần nữa.
local function FindCropSpec(plantName)
    if not GAutoSpecs or not GAutoSpecs.TrongTrot then return nil end
    local target = GL(plantName)
    if target == "" then return nil end
    -- Ưu tiên trùng tên tuyệt đối (GAutoFree so DisplayName ==), sau đó mới so gần đúng.
    local fuzzy = nil
    for _, sp in ipairs(GAutoSpecs.TrongTrot) do
        local sn = GL(U().ToGame and U().ToGame(sp.name) or sp.name)
        if sn == target then return sp end
        if fuzzy == nil and (string.find(sn, target, 1, true) or string.find(target, sn, 1, true)) then
            fuzzy = sp
        end
    end
    return fuzzy
end

-- Số dòng hội thoại NPC đang hiện. GetNPCEventList_Num giữ số cũ sau khi hộp đóng
-- nên phải xem khung hội thoại (Quest_Env) có đang hiện không.
local function DialogCount()
    if U() and U().NpcDialogOpen and not U().NpcDialogOpen() then return 0 end
    local n = 0
    local f = U() and U().Fn("GetNPCEventList_Num")
    if f then pcall(function() n = tonumber(f()) or 0 end) end
    return n
end

--- Tìm Người Rơm trong danh sách đối tượng của game (Core.dll): đúng tên, gần tọa độ đã lưu nhất.
--- Trả về { sid, x, y, name } hoặc nil.
local function FindNpcObj(npc)
    if not (KL3DUI and KL3DUI.NpcFind) then return nil end
    -- Lần 2: tên lưu sai (bản cũ lấy nhầm tên nhân vật) => NPC gần tọa độ nhất trong 2 ô.
    return KL3DUI.NpcFind(npc.name or "", npc.x, npc.y, 4.0) or KL3DUI.NpcFind("", npc.x, npc.y, 2.0)
end

--- Mở hội thoại Người Rơm bằng hàm của chính game (gói CGCharDefaultEvent do game tự dựng, gọi qua Core.dll).
--- Trả về: true nếu hội thoại đang mở; false + lý do nếu chưa.
local function OpenNpcDialog(npc, nowMs)
    if DialogCount() > 0 then return true end
    if not (KL3DUI and KL3DUI.NpcTalk) or not KL3DUI.NpcApiReady() then return false, "CORE_CU" end
    local obj = FindNpcObj(npc)
    if not obj then return false, "KHONG_THAY_NPC" end
    return KL3DUI.NpcTalk(obj, nowMs, "tt")
end

-- Bấm dòng hội thoại bằng hàm của game QuestFrameOptionClicked(dòng, script, lựa chọn) - luôn đủ 3 số.
local function ClickDialogOption(idx, scriptId, optVal)
    if KL3DUI and KL3DUI.NpcClick then return KL3DUI.NpcClick(idx, scriptId, optVal) end
    return false
end

local KEY_PLANT    = { "trồng", "trong", "gieo" }
local KEY_BAT_DAU  = { "bắt đầu trồng", "bat dau trong" }
local KEY_DA_TRONG = { "đã được trồng", "da duoc trong", "một lúc nữa", "mot luc nua" }
local KEY_PLANTED  = { "bắt đầu trồng", "bat dau trong", "đã được trồng", "da duoc trong", "một lúc nữa", "mot luc nua" }
local KEY_LIEN_TUC = { "trồng trọt liên tục", "trong trot lien tuc" }

-- Đóng hộp hội thoại bằng hàm của game (Quest_Env.this:Hide(), giống nút X của hộp).
local function CloseNpcDialog()
    if U() and U().NpcClose then U().NpcClose() end
end

local function ReadPlantHidden(npcSid, kind, scriptId, optVal)
    if kind ~= "id" then return nil end
    if not (scriptId >= 714000 and scriptId <= 714999 and optVal >= 1 and optVal <= 48) then return nil end
    if not (npcSid and npcSid >= 0 and U() and U().DlgOptionInfo) then return nil end
    local hidden = U().DlgOptionInfo(npcSid, scriptId, optVal)
    if hidden ~= nil then
        GAutoAdapter.Log(string.format("Trong trot: dong %d/%d so an %d", scriptId, optVal, hidden))
        return { script = scriptId, opt = optVal, hidden = hidden }
    end
    return nil
end

local function ChoosePlantOption(spec, isEarly, npcSid)
    local n = DialogCount()
    local item = U() and U().Fn("GetNPCEventList_Item")
    if n <= 0 or not item then return false, false end

    local plantKey = spec and GL(U().ToGame(spec.name)) or ""
    local optNum = spec and (isEarly and spec.som or spec.muon) or nil
    local earlyKey = K(isEarly and { "sớm", "som", "5 phút" } or { "muộn", "muon", "70 phút" })

    -- GAutoFree (TrongTrotAction): TalkNPC(script 714xxx, 254 = Sớm / 255 = Muộn) rồi
    -- TalkNPC(script 714xxx, SomIndex / MuonIndex của giống cây).
    local subVal = isEarly and 254 or 255
    local byName, byOpt, byPlantVerb, bySub = nil, nil, nil, nil
    local idOpts = {}
    local evSig = ""
    local alreadyPlanted = false
    local plantedKeys = K(KEY_PLANTED)
    local lienTucKeys = K(KEY_LIEN_TUC)
    local isCropList, hasSubOpt, cropNames = false, false, {}
    for i = 0, n - 1 do
        local r = { pcall(item, i) }
        if r[1] then
            local kind = tostring(r[2] or "")
            local scriptId = tonumber(r[4]) or 0
            local optVal = tonumber(r[5]) or 0
            local text = ""
            for j = 2, table.getn(r) do
                if type(r[j]) == "string" and string.len(r[j]) > string.len(text) then text = r[j] end
            end
            evSig = evSig .. string.format("[Ev%d:%s|%s|%d|%d|%s] ", i, kind, tostring(r[3]), scriptId, optVal, text)
            if kind == "id" then
                table.insert(idOpts, { i, scriptId, optVal, text })
                if optVal == 254 or optVal == 255 then hasSubOpt = true end
                if scriptId >= 714000 and scriptId <= 714999 and optVal >= 1 and optVal <= 48 then
                    isCropList = true
                    if text ~= "" then table.insert(cropNames, text) end
                end
            end
            local lt = GL(text)
            if kind == "text" and U().MatchAny(lt, plantedKeys) and not U().MatchAny(lt, lienTucKeys) then
                alreadyPlanted = true
            end
            if plantKey ~= "" and string.find(lt, plantKey, 1, true) then
                if U().MatchAny(lt, earlyKey) then
                    local mem = ReadPlantHidden(npcSid, kind, scriptId, optVal)
                    return ClickDialogOption(i, scriptId, optVal), true, mem
                end
                if byName == nil then byName = { i, scriptId, optVal, kind } end
            end
            local farmScript = (scriptId == 0) or (scriptId >= 714000 and scriptId < 715000)
            if optNum ~= nil and optVal == optNum and farmScript and byOpt == nil then byOpt = { i, scriptId, optVal, kind } end
            if optVal == subVal and farmScript and bySub == nil then bySub = { i, scriptId, optVal } end
            if kind == "id" and farmScript and byPlantVerb == nil and U().MatchAny(lt, K(KEY_PLANT)) then byPlantVerb = { i, scriptId, optVal, kind } end
        end
    end
    if evSig ~= "" and evSig ~= ModKyNangSong._lastEvSig then
        ModKyNangSong._lastEvSig = evSig
        ModKyNangSong._evLog = evSig
    end
    if alreadyPlanted and table.getn(idOpts) == 0 then
        -- Người Rơm đang có cây: hộp chỉ có "Các hạ bắt đầu trồng trọt". Không phải vừa gieo.
        CloseNpcDialog()
        return true, "BUSY"
    end
    local pick = byName or byOpt
    if pick then
        local mem = ReadPlantHidden(npcSid, pick[4], pick[2], pick[3])
        return ClickDialogOption(pick[1], pick[2], pick[3]), true, mem
    end
    if isCropList and not hasSubOpt then
        return false, "KHONG_CO_CAY", table.concat(cropNames, ", ")
    end
    -- Menu cấp 1 (Sớm 254 / Muộn 255): bấm xong chưa phải là đã gieo.
    if bySub then return ClickDialogOption(bySub[1], bySub[2], bySub[3]), false end
    if byPlantVerb then
        local mem = ReadPlantHidden(npcSid, byPlantVerb[4], byPlantVerb[2], byPlantVerb[3])
        return ClickDialogOption(byPlantVerb[1], byPlantVerb[2], byPlantVerb[3]), true, mem
    end

    -- Menu cấp 1 của Đạo Thảo Nhân (ví dụ #{ZZ_081104_1..4} với optVal 254=Sớm, 255=Muộn):
    -- Bấm chọn Sớm (mục 1) hoặc Muộn (mục 2).
    if table.getn(idOpts) >= 2 then
        local sub = isEarly and idOpts[1] or idOpts[2]
        return ClickDialogOption(sub[1], sub[2], sub[3]), false
    elseif table.getn(idOpts) == 1 then
        local sub = idOpts[1]
        return ClickDialogOption(sub[1], sub[2], sub[3]), false
    end
    -- Không có dòng nào bấm được: trả câu chữ của hộp để kiểm tra "hết lệnh".
    local lastText = nil
    for i = 0, n - 1 do
        local r = { pcall(item, i) }
        if r[1] then
            for j = 2, table.getn(r) do
                if type(r[j]) == "string" and string.len(r[j]) > 3 and (lastText == nil or string.len(r[j]) > string.len(lastText)) then lastText = r[j] end
            end
        end
    end
    return false, false, lastText
end

-- Người Rơm tự chọn (khi chưa bấm Lấy 1 / Lấy 2): { name, x, y, sid }
local function AutoNpc()
    local tt = ModKyNangSong.TTState
    return tt and tt.auto
end

local function GetNpcCfg(idx)
    if idx == 1 then
        local x, y = tonumber(C.TTNpc1X) or 0, tonumber(C.TTNpc1Y) or 0
        if (x <= 0 or y <= 0) and (tonumber(C.TTNpc2X) or 0) <= 0 and AutoNpc() then
            local a = AutoNpc()
            return { name = a.name, x = a.x, y = a.y, auto = true }
        end
        return { name = C.TTNpc1Name, x = x, y = y }
    else
        local x, y = tonumber(C.TTNpc2X) or 0, tonumber(C.TTNpc2Y) or 0
        local tt = ModKyNangSong.TTState
        if (x <= 0 or y <= 0) and tt and tt.auto2 then
            -- NPC 2 chưa cài: Người Rơm trống gần nhất do Auto tự chọn khi NPC 1 bận (gieo bù).
            return { name = tt.auto2.name, x = tt.auto2.x, y = tt.auto2.y, auto = true }
        end
        return { name = C.TTNpc2Name, x = x, y = y }
    end
end

local function HasNpc(idx)
    local n = GetNpcCfg(idx)
    return n.x > 0 and n.y > 0
end

-- GAutoFree (CheckThuHoach): chín sau 305 s (Sớm) / 4205 s (Muộn); quá 300 s sau giờ chín mà chưa thu
-- thì coi như mất vụ. Ở đây đọc bộ nhớ là chính, đồng hồ chỉ để biết khi nào quay lại ruộng.
-- Đo trên game (Tô Châu 04/12): cây đang lớn chưa hiện ngay sau khi gieo (hiện sau vài phút) và
-- chín sau ~7,5 phút. Nên quá giờ chín mà vẫn chưa thấy cây thì chờ thêm 2 phút rồi mới trồng bù.
-- Gom hằng và hàm phụ vào bảng cục bộ TT để StepTrongTrot giữ thấp dưới giới hạn 32 upvalue của Lua 5.0.
local TT = {
    HARVEST_WINDOW_MS = 300000,
    NOT_SEEN_GRACE_MS = 120000,
    HARVEST_MAX_MS    = 120000,      -- 4 cây x (6,5 s thu + ~2 s nhặt) + chạy tới cây, dư nhiều
    ENERGY_MIN        = 5,           -- ~5 hoạt lực mỗi lần gieo (đo 28/11)
    REHARVEST_MS      = 360000,      -- Nhặt lỗi: chờ cây tự mất; quá 6 phút cây vẫn còn thì chạm + nhặt lại.
    FAIL_MAX          = 3,           -- 3 lần gieo liên tiếp không ra cây => dừng
    CROP_RADIUS       = 3.0,
    KEY_OUT           = { "hết", "het ", "không đủ", "khong du", "không thể", "khong the", "giới hạn", "gioi han",
                          "tối đa", "toi da", "đã dùng", "da dung", "ngày mai", "ngay mai", "không còn", "khong con" },
    KEY_BAT_DAU       = KEY_BAT_DAU,
    KEY_DA_TRONG      = KEY_DA_TRONG,
    KEY_LIEN_TUC      = KEY_LIEN_TUC,
}

local TT_CHO_LUOT_MIN_MS = 30000
local TT_CHO_LUOT_MAX_MS = 4500000 -- 75 phút
local function ChoLuot(tt, nowMs, text)
    local low = GL(text or "")
    local _, _, numStr = string.find(low, "(%d+)%s*ph")
    local n = tonumber(numStr)
    local ms = n and ((n + 1) * 60000) or 60000
    if ms < TT_CHO_LUOT_MIN_MS then ms = TT_CHO_LUOT_MIN_MS end
    if ms > TT_CHO_LUOT_MAX_MS then ms = TT_CHO_LUOT_MAX_MS end
    tt.choLuot = { from = nowMs, ms = ms }
    local sec = math.floor(ms / 1000)
    local msg = (U().FromGame and U().FromGame(text or "")) or tostring(text or "")
    GAutoAdapter.Log("Trong trot: cho luot " .. tostring(sec) .. "s - " .. msg)
    return sec
end

-- Đọc bộ nhớ (Core.dll): cây quanh Người Rơm. Cây chín = vật thể tài nguyên có mã kỹ năng >= 0
-- (đo trên game: chín = kỹ năng 10 / script 711002, đang lớn = kỹ năng -1 / script 711001; 4 cây mỗi lần gieo).
-- Trả về ripe, grow (nil nếu không đọc được).
local function CropsAt(cx, cy)
    if not ModKyNangSong.GatherAvailable() then return nil end
    local list, st = ModKyNangSong.ListTrippers()
    if string.sub(tostring(st), 1, 2) ~= "OK" then return nil end
    local ripe, grow = 0, 0
    for _, n in ipairs(list) do
        if n.kind == "R" and U().Dist(cx, cy, n.x, n.y) <= TT.CROP_RADIUS then
            if n.abil >= 0 then ripe = ripe + 1 else grow = grow + 1 end
        end
    end
    return ripe, grow
end

-- Tọa độ thật của Người Rơm (đọc bộ nhớ), không có thì dùng tọa độ đã lưu.
local function NpcPos(idx)
    local npc = GetNpcCfg(idx)
    local obj = FindNpcObj(npc)
    if obj then return obj.x, obj.y, obj end
    return npc.x, npc.y, nil
end

local function ReadEnergy()
    local ok, v = pcall(function() return Player:GetData("ENERGY") end)
    if ok then return tonumber(v) end
    return nil
end

local function StopTrongTrot(tt, reason)
    tt.stopped = reason
    GAutoAdapter.Log("Trong trot: DUNG - " .. reason .. " (da gieo " .. tostring(tt.count or 0) .. " lan). Bam Reset Trong trot de chay lai.")
end

local function SlotEmpty(tt, idx, why)
    local sl = tt.slots[idx]
    sl.status = "EMPTY"
    sl.seen = nil
    sl.plantedAt = 0
    sl.ripeAt = 0
    tt.activeIdx = idx
    -- GAutoFree (TrongTrot): xong NPC 1 thì gieo NPC 2 và ngược lại. Người Rơm vừa có cây thường vẫn báo
    -- "Các hạ bắt đầu trồng trọt" một lúc sau khi cây mất (Sandy 04/12), nên gieo bù ở NPC còn lại.
    local other = (idx == 1) and 2 or 1
    if HasNpc(other) and tt.slots[other].status == "EMPTY" then tt.activeIdx = other end
    if why then GAutoAdapter.Log("Trong trot: NPC " .. idx .. " " .. why .. " => trong bu ngay.") end
end

-- Tìm Người Rơm gần nhân vật nhất (Core.dll đọc danh sách đối tượng), không lấy ô bị đánh dấu bận trong 5 phút.
-- Dò thêm quanh 8 hướng để có ứng viên khác khi ô gần nhất đang bận.
local TT_AUTO_RANGE = 40
local TT_BAD_MS = 300000
local function PickNearestNpc(tt, nowMs, skipSid)
    if not (KL3DUI and KL3DUI.NpcFind) then return nil end
    local name = U().ToGame and U().ToGame("Đạo Thảo Nhân") or ""
    local px, py = U().GetPos()
    tt.autoBad = tt.autoBad or {}
    local seen, best, bd = {}, nil, 1e9
    local offs = { {0, 0}, {12, 0}, {-12, 0}, {0, 12}, {0, -12}, {24, 0}, {-24, 0}, {0, 24}, {0, -24} }
    for _, o in ipairs(offs) do
        local n = KL3DUI.NpcFind(name, px + o[1], py + o[2], (o[1] == 0 and o[2] == 0) and TT_AUTO_RANGE or 14)
        if n and n.sid >= 0 and not seen[n.sid] and n.sid ~= skipSid then
            seen[n.sid] = true
            local bad = tt.autoBad[n.sid]
            if bad and (nowMs < bad or nowMs - bad >= TT_BAD_MS) then tt.autoBad[n.sid] = nil bad = nil end
            local d = U().Dist(px, py, n.x, n.y)
            if not bad and d <= TT_AUTO_RANGE and d < bd then best, bd = n, d end
        end
    end
    return best
end

local function GieoKey(map, nx, ny)
    return tostring(map or -1) .. "|" .. tostring(math.floor(nx or 0)) .. "|" .. tostring(math.floor(ny or 0))
        .. "|" .. tostring(C.TTPlantName or "") .. "|" .. (C.TTEarly and "som" or "muon")
end

local function LearnGieoMem(info)
    if not info or not info.key or info.hidden == nil then return end
    ModKyNangSong.GieoMem = ModKyNangSong.GieoMem or {}
    local cur = ModKyNangSong.GieoMem[info.key]
    if not cur then
        ModKyNangSong.GieoMem[info.key] = {
            script = info.script,
            opt = info.opt,
            hidden = info.hidden,
            n = 1,
            err = 0,
            off = false,
        }
    elseif cur.script == info.script and cur.opt == info.opt and cur.hidden == info.hidden then
        cur.n = (cur.n or 0) + 1
    else
        cur.off = true
        GAutoAdapter.Log(string.format("Trong trot: so an doi %s -> %s, khong gieo thang",
            tostring(cur.hidden), tostring(info.hidden)))
    end
end

local function DirectLoHit(tt, slot, nowMs)
    local dl = tt.directLo
    if not dl or dl.slot ~= slot then return nil end
    if nowMs < dl.at then dl.at = nowMs end
    if (nowMs - dl.at) <= 60000 then return dl.at end
    tt.directLo = nil
    return nil
end

local function MarkPlanted(tt, targetIdx, plantedAt, growMs, opts)
    local sl = tt.slots[targetIdx]
    sl.status = "GROWING"
    sl.plantedAt = plantedAt
    sl.ripeAt = plantedAt + growMs
    sl.seen = nil
    sl.ripeSeenAt = nil
    local other = (targetIdx == 1) and 2 or 1
    if tt.slots[other].status ~= "GROWING" and tt.slots[other].status ~= "RIPE" then tt.slots[other].status = "EMPTY" end
    tt.activeIdx = targetIdx
    if not (opts and opts.noCount) then
        tt.count = (tt.count or 0) + 1
    end
    local cay = (U().FromGame and U().FromGame(C.TTPlantName)) or tostring(C.TTPlantName or "")
    if opts and opts.direct then
        local hlAfter = ReadEnergy()
        GAutoAdapter.Log(string.format("Trong trot: gieo thang %s tai NPC %d (lan %d, hoat luc %s -> %s)",
            cay, targetIdx, tt.count or 0, tostring(opts.hlBefore or "?"), tostring(hlAfter or "?")))
    elseif opts and opts.directLo then
        GAutoAdapter.Log(string.format("Trong trot: gieo thang truoc da an tai NPC %d (lan %d)", targetIdx, tt.count or 0))
    else
        tt.verify = { slot = targetIdx, at = plantedAt, mem = opts and opts.mem or nil }
        GAutoAdapter.Log(string.format("Trong trot: da gieo %s tai NPC %d (lan %d)", tostring(C.TTPlantName), targetIdx, tt.count))
    end
end

local function HandleBusy(tt, targetIdx, npc, obj, sl, nowMs)
    CloseNpcDialog()
    if obj then
        -- Người Rơm báo "Các hạ bắt đầu trồng trọt" / "đã được trồng" (đang giữ một vụ: của người khác,
        -- hoặc vụ của mình vừa mất mà ô chưa trả lại). Còn lượt thì không đứng chờ: đánh dấu bận 5 phút,
        -- gieo bù ở Người Rơm trống khác.
        tt.autoBad = tt.autoBad or {}
        tt.autoBad[obj.sid] = nowMs
        local other = (targetIdx == 1) and 2 or 1
        if npc.auto then
            if targetIdx == 2 then tt.auto2 = nil else tt.auto = nil end
            GAutoAdapter.Log(string.format("Trong trot: Nguoi Rom (%.0f, %.0f) dang ban, tim o khac.", obj.x, obj.y))
            if HasNpc(other) and tt.slots[other].status == "EMPTY" and not (tt.autoBad[(FindNpcObj(GetNpcCfg(other)) or {}).sid or -1]) then
                tt.activeIdx = other
            end
            return "TT_NPC_BAN", false
        end
        if HasNpc(other) and not GetNpcCfg(other).auto then
            -- NPC còn lại do người chơi cài: sang đó (như GAutoFree xen kẽ NPC 1 / NPC 2).
            if tt.slots[other].status == "EMPTY" then
                tt.activeIdx = other
                GAutoAdapter.Log("Trong trot: NPC " .. targetIdx .. " dang ban, gieo bu o NPC " .. other .. ".")
                return "TT_NPC_BAN", false
            end
        elseif targetIdx == 1 and (not HasNpc(2) or tt.slots[2].status == "EMPTY") then
            local a = PickNearestNpc(tt, nowMs, obj.sid)
            if a then
                tt.auto2 = a
                tt.slots[2].status = "EMPTY"
                tt.activeIdx = 2
                GAutoAdapter.Log(string.format("Trong trot: NPC %d dang ban (chua tra o), gieo bu o Nguoi Rom trong gan nhat (%.0f, %.0f).",
                    targetIdx, a.x, a.y))
                return "TT_NPC_BAN", false
            end
        end
    end
    -- Người Rơm đang có cây: không đếm là đã gieo, chờ cây chín.
    if sl.status ~= "GROWING" then
        sl.status = "GROWING"
        sl.plantedAt = nowMs
        sl.ripeAt = nowMs + 60000
        sl.seen = nil
        GAutoAdapter.Log("Trong trot: NPC " .. targetIdx .. " dang co cay, cho chin roi thu hoach.")
    end
    return "TT_NPC" .. targetIdx .. "_DANG_CO_CAY", true
end

local function HandleDirectReply(tt, nowMs, growMs)
    local d = tt.direct
    if nowMs < d.at then d.at = nowMs end
    local m = ModKyNangSong.GieoMem and ModKyNangSong.GieoMem[d.key] or nil
    local function BumpErr()
        if m then
            m.err = (m.err or 0) + 1
            if m.err >= 2 then m.off = true end
        end
    end
    if DialogCount() > 0 then
        local texts, allTexts = {}, {}
        local hasId = false
        for _, o in ipairs(U().NpcOptions()) do
            if o.kind == "id" then hasId = true end
            if o.text and o.text ~= "" then
                table.insert(allTexts, o.text)
                if o.kind == "text" then table.insert(texts, o.text) end
            end
        end
        local rawText = table.concat(texts, " ")
        local all = GL(rawText)
        local allAny = GL(table.concat(allTexts, " "))
        if not hasId and all ~= "" and U().MatchAny(all, K(TT.KEY_LIEN_TUC)) then
            CloseNpcDialog()
            tt.direct = nil
            local sec = ChoLuot(tt, nowMs, rawText)
            return "TT_CHO_LUOT_" .. tostring(sec) .. "s", true
        elseif not hasId and all ~= "" and U().MatchAny(all, K(TT.KEY_DA_TRONG)) then
            tt.direct = nil
            local npc = GetNpcCfg(d.slot)
            local _, _, obj = NpcPos(d.slot)
            return HandleBusy(tt, d.slot, npc, obj, tt.slots[d.slot], nowMs)
        elseif not hasId and all ~= "" and U().MatchAny(all, K(TT.KEY_BAT_DAU)) then
            CloseNpcDialog()
            tt.direct = nil
            if m then m.err = 0 end
            MarkPlanted(tt, d.slot, d.at, growMs, { direct = true, hlBefore = d.hl })
            return "TT_TRONG_" .. tostring(d.slot), false
        elseif string.find(allAny, "got error", 1, true) then
            CloseNpcDialog()
            tt.direct = nil
            if m then m.off = true end
            GAutoAdapter.Log("Trong trot: gieo thang Got Error, ve cach cu.")
            return "TT_GIEO_THANG_LOI", false
        elseif not hasId and all ~= "" and U().MatchAny(all, K(TT.KEY_OUT)) then
            CloseNpcDialog()
            tt.direct = nil
            local msg = (U().FromGame and U().FromGame(texts[1])) or tostring(texts[1] or rawText)
            StopTrongTrot(tt, "game bao: " .. msg)
            return "TT_HET_LENH", true
        else
            CloseNpcDialog()
            tt.direct = nil
            BumpErr()
            local rawAny = (rawText ~= "") and rawText or table.concat(allTexts, " ")
            local msg = (U().FromGame and U().FromGame(rawAny)) or tostring(rawAny)
            GAutoAdapter.Log("Trong trot: gieo thang tra loi la, ve cach cu: " .. msg)
            return "TT_GIEO_THANG_LOI", false
        end
    elseif (nowMs - d.at) >= 3000 then
        tt.direct = nil
        BumpErr()
        tt.directLo = { slot = d.slot, at = d.at }
        GAutoAdapter.Log("Trong trot: gieo thang qua 3s khong thay hop, ve cach cu.")
        return "TT_GIEO_THANG_QUA_GIO", false
    end
    return "TT_GIEO_THANG_" .. tostring(d.slot), false
end

local function TryDirectSend(tt, targetIdx, map, nx, ny, obj, dist, nowMs)
    if not (obj and obj.sid and obj.sid >= 0 and dist <= 2.5) then return nil end
    if DialogCount() > 0 or LootOpen() then return nil end
    if tt.verify or tt.direct or tt.directLo then return nil end
    local key = GieoKey(map, nx, ny)
    local m = ModKyNangSong.GieoMem and ModKyNangSong.GieoMem[key] or nil
    if not m or m.off then return nil end
    if m.hidden ~= -1 and (m.n or 0) < 2 then return nil end
    local r0, g0 = CropsAt(nx, ny)
    if r0 == nil or (r0 + g0) > 0 then return nil end
    local okSend, resSend = false, "NO_CORE"
    if U() and U().EventSend then
        okSend, resSend = U().EventSend(obj.sid, m.script, m.opt, m.hidden)
    end
    if okSend then
        tt.direct = { at = nowMs, slot = targetIdx, key = key, sid = obj.sid, hl = ReadEnergy() }
        return "TT_GIEO_THANG_" .. tostring(targetIdx)
    end
    m.off = true
    GAutoAdapter.Log("Trong trot: gieo thang loi (" .. tostring(resSend) .. "), ve cach cu.")
    return nil
end

TT.GieoKey = GieoKey
TT.LearnGieoMem = LearnGieoMem
TT.DirectLoHit = DirectLoHit
TT.MarkPlanted = MarkPlanted
TT.HandleBusy = HandleBusy
TT.HandleDirectReply = HandleDirectReply
TT.TryDirectSend = TryDirectSend

-- Trả về: trạng thái, waiting (true = đang chờ cây chín, có thể làm việc khác)
local function StepTrongTrot(nowMs)
    local tt = ModKyNangSong.TTState
    -- FIX-22.3: tích lại ô Trồng trọt sau khi đã dừng -> dọn trạng thái tạm (giữ ruộng đã trồng) và chạy tiếp
    if tt.stopped and tt.lastStepAt and (nowMs < tt.lastStepAt or (nowMs - tt.lastStepAt) > 3000) then
        ModKyNangSong.ResetTrongTrotTam()
        GAutoAdapter.Log("Trong trot: tich lai, chay tiep.")
    end
    tt.lastStepAt = nowMs
    if tt.stopped then
        -- Hết lệnh: đóng hộp còn treo rồi đứng yên (không gieo nữa).
        if DialogCount() > 0 and Every("tt_close", nowMs, 1500) then CloseNpcDialog() end
        return "TT_DUNG_" .. tostring(tt.stopped), true
    end
    if tt.directLo then
        if nowMs < tt.directLo.at then tt.directLo.at = nowMs end
        if (nowMs - tt.directLo.at) > 60000 then tt.directLo = nil end
    end
    local has1 = HasNpc(1)
    local has2 = HasNpc(2)
    if not has1 and not has2 then
        -- Chưa bấm Lấy: tự chọn Người Rơm gần nhân vật nhất (đọc bộ nhớ), bỏ qua ô đang bận của người khác.
        if Every("tt_autopick", nowMs, 3000) then
            local a = PickNearestNpc(tt, nowMs)
            if a then
                tt.auto = a
                tt.activeIdx = 1
                GAutoAdapter.Log(string.format("Trong trot: tu chon Nguoi Rom gan nhat (%.0f, %.0f).", a.x, a.y))
                has1 = true
            end
        end
        if not has1 then
            if Every("tt_warn_npc", nowMs, 15000) then
                GAutoAdapter.Log("Trong trot: khong thay Nguoi Rom nao trong vong 40 o. Chay toi ruong (hoac bam Lay 1 / Lay 2).")
            end
            return "TT_CHUA_CAI_NPC", false
        end
    end

    local growMs = (C.TTGrowSec and C.TTGrowSec > 0) and (C.TTGrowSec * 1000) or (C.TTEarly and 310000 or 4210000)
    if not tt.activeIdx or not HasNpc(tt.activeIdx) then tt.activeIdx = has1 and 1 or 2 end
    local map = (C.TTMapId and C.TTMapId >= 0) and C.TTMapId or U().GetScene()
    local onMap = (U().GetScene() == map)
    local px, py = U().GetPos()

    -- Vừa gieo xong: game trả lời bằng hộp "Các hạ bắt đầu trồng trọt" => đọc câu trả lời rồi đóng hộp.
    if tt.verify then
        local v = tt.verify
        if nowMs < v.at then v.at = nowMs end
        if DialogCount() > 0 then
            local texts = {}
            local hasId = false
            for _, o in ipairs(U().NpcOptions()) do
                if o.kind == "id" then hasId = true end
                if o.kind == "text" and o.text ~= "" then table.insert(texts, o.text) end
            end
            local all = GL(table.concat(texts, " "))
            if not hasId and all ~= "" then
                if U().MatchAny(all, K(TT.KEY_LIEN_TUC)) then
                    local dAt = TT.DirectLoHit(tt, v.slot, nowMs)
                    CloseNpcDialog()
                    tt.verify = nil
                    if dAt then
                        tt.directLo = nil
                        TT.MarkPlanted(tt, v.slot, dAt, growMs, { directLo = true, noCount = true })
                        return "TT_TRONG_" .. tostring(v.slot), false
                    end
                    tt.count = math.max(0, (tt.count or 1) - 1)
                    local slv = tt.slots[v.slot]
                    if slv then
                        slv.status = "EMPTY"
                        slv.plantedAt = 0
                        slv.ripeAt = 0
                    end
                    local sec = ChoLuot(tt, nowMs, table.concat(texts, " "))
                    return "TT_CHO_LUOT_" .. tostring(sec) .. "s", true
                elseif U().MatchAny(all, K(TT.KEY_BAT_DAU)) then
                    v.ok = true
                    if v.mem and not v.learned then
                        v.learned = true
                        TT.LearnGieoMem(v.mem)
                    end
                elseif U().MatchAny(all, K(TT.KEY_DA_TRONG)) then
                    local dAt = TT.DirectLoHit(tt, v.slot, nowMs)
                    if dAt then
                        CloseNpcDialog()
                        tt.verify = nil
                        tt.directLo = nil
                        TT.MarkPlanted(tt, v.slot, dAt, growMs, { directLo = true, noCount = true })
                        return "TT_TRONG_" .. tostring(v.slot), false
                    end
                    v.ok = true
                elseif U().MatchAny(all, K(TT.KEY_OUT)) then
                    CloseNpcDialog()
                    tt.verify = nil
                    -- Lần gieo vừa rồi không thành: trả lại số lần và ô trống.
                    tt.count = math.max(0, (tt.count or 1) - 1)
                    tt.slots[v.slot].status = "EMPTY"
                    StopTrongTrot(tt, "game bao: " .. (U().FromGame and U().FromGame(texts[1]) or texts[1]))
                    return "TT_HET_LENH", true
                elseif not v.logged then
                    v.logged = true
                    GAutoAdapter.Log("Trong trot: game tra loi sau khi gieo: " .. (U().FromGame and U().FromGame(texts[1]) or texts[1]))
                end
            end
            if Every("tt_close", nowMs, 700) then CloseNpcDialog() end
        elseif (nowMs - v.at) > 1500 then
            tt.verify = nil
        end
        if tt.verify and (nowMs - v.at) > 8000 then
            CloseNpcDialog()
            tt.verify = nil
        end
        if tt.verify then return "TT_DONG_HOP", false end
    end

    if tt.direct then
        return TT.HandleDirectReply(tt, nowMs, growMs)
    end

    -- Cập nhật trạng thái theo đồng hồ (chỉ để biết lúc quay lại ruộng)
    for idx = 1, 2 do
        local sl = tt.slots[idx]
        if sl.status == "GROWING" or sl.status == "RIPE" then
            if nowMs < sl.plantedAt then sl.plantedAt = nowMs sl.ripeAt = nowMs + growMs end
            if not HasNpc(idx) then
                sl.status = "EMPTY"
            elseif sl.status == "GROWING" and nowMs >= sl.ripeAt then
                sl.status = "RIPE"
            end
        elseif sl.status == "WAITGONE" then
            -- Đứng xa ruộng không quét được: quá 6 phút thì quay lại chạm/nhặt (không còn cây thì trồng lại).
            if not HasNpc(idx) then sl.status = "EMPTY"
            elseif nowMs < (sl.goneSince or 0) then sl.goneSince = nowMs sl.ripeAt = nowMs + TT.REHARVEST_MS
            elseif nowMs >= sl.ripeAt then sl.status = "RIPE" end
        end
    end

    -- Đọc bộ nhớ: đứng gần ruộng (<= 30 ô) thì xem thẳng cây đã chín / đang lớn / đã mất, không đoán theo giờ.
    if onMap and not tt.hv and Every("tt_scan", nowMs, 2000) then
        for idx = 1, 2 do
            local sl = tt.slots[idx]
            if HasNpc(idx) and sl.status == "WAITGONE" then
                local nx, ny = NpcPos(idx)
                if U().Dist(px, py, nx, ny) <= 30 then
                    local ripe, grow = CropsAt(nx, ny)
                    if ripe and (ripe + grow) == 0 then
                        GAutoAdapter.Log(string.format("Trong trot: cay chua nhat o NPC %d da tu mat sau %d giay (tinh tu luc chin: %d giay)",
                            idx, math.floor((nowMs - (sl.goneSince or nowMs)) / 1000),
                            math.floor((nowMs - (sl.ripeSeenAt or sl.goneSince or nowMs)) / 1000)))
                        sl.ripeSeenAt = nil
                        SlotEmpty(tt, idx, "het cay")
                    elseif ripe then
                        -- Bảng "Vật phẩm" còn mở: nhặt lại mỗi lần quét.
                        if LootOpen() then PickAll() end
                        if ripe > 0 and nowMs >= (sl.goneSince or nowMs) + TT.REHARVEST_MS then
                            GAutoAdapter.Log("Trong trot: NPC " .. idx .. " cay van con sau 6 phut, cham va nhat lai.")
                            ModKyNangSong.Gather.taken = {}
                            sl.status = "RIPE"
                        end
                    end
                end
            elseif HasNpc(idx) and (sl.status == "GROWING" or sl.status == "RIPE") then
                local nx, ny = NpcPos(idx)
                if U().Dist(px, py, nx, ny) <= 30 then
                    local ripe, grow = CropsAt(nx, ny)
                    if ripe then
                        if ripe > 0 then
                            if not sl.ripeSeenAt then sl.ripeSeenAt = nowMs end
                            if sl.status ~= "RIPE" then
                                sl.status = "RIPE"
                                GAutoAdapter.Log(string.format("Trong trot: NPC %d chin %d cay (sau %d giay)", idx, ripe,
                                    math.floor((nowMs - (sl.plantedAt or nowMs)) / 1000)))
                            end
                            sl.seen = true
                            tt.fails = 0
                        elseif grow > 0 and sl.plantedAt > 0 and
                               nowMs >= sl.plantedAt + growMs + TT.HARVEST_WINDOW_MS + TT.NOT_SEEN_GRACE_MS then
                            -- Ruộng dùng chung: quá lâu mà cây vẫn "đang lớn" thì đó là cây người khác vừa gieo,
                            -- cây của mình đã mất. Không chờ mãi, gieo lại.
                            sl.ripeSeenAt = nil
                            SlotEmpty(tt, idx, string.format("chi con cay dang lon cua nguoi khac (da %d giay tu luc gieo)",
                                math.floor((nowMs - sl.plantedAt) / 1000)))
                        elseif grow > 0 then
                            -- Cây còn đang lớn: không trồng đè, kiểm tra lại sau.
                            sl.seen = true
                            sl.status = "GROWING"
                            if sl.ripeAt <= nowMs then sl.ripeAt = nowMs + 30000 end
                            tt.activeIdx = idx
                            tt.fails = 0
                        elseif sl.seen then
                            -- Đã thấy cây mà giờ không còn cây nào (hết hạn / bị lấy): trồng bù.
                            if sl.ripeSeenAt then
                                GAutoAdapter.Log(string.format("Trong trot: cay chin o NPC %d da mat sau %d giay", idx,
                                    math.floor((nowMs - sl.ripeSeenAt) / 1000)))
                            end
                            sl.ripeSeenAt = nil
                            SlotEmpty(tt, idx, "khong con cay (het han hoac da bi lay)")
                        elseif nowMs >= sl.ripeAt + TT.NOT_SEEN_GRACE_MS then
                            -- Quá giờ chín 2 phút mà chưa từng thấy cây: lần gieo không thành.
                            tt.fails = (tt.fails or 0) + 1
                            if tt.fails >= TT.FAIL_MAX then
                                sl.status = "EMPTY"
                                StopTrongTrot(tt, TT.FAIL_MAX .. " lan gieo lien tiep khong thay cay (het lenh?)")
                                return "TT_HET_LENH", true
                            end
                            SlotEmpty(tt, idx, "qua gio chin ma khong thay cay")
                        end
                    end
                end
            end
        end
    end

    -- GAutoFree chỉ giữ MỘT vụ tại một thời điểm.
    local targetIdx, action = nil, nil
    local waitIdx = nil
    for idx = 1, 2 do
        local sl = tt.slots[idx]
        if sl.status == "RIPE" then
            if not C.TTHarvest then
                SlotEmpty(tt, idx, nil)
            elseif sl.ripeSeenAt or nowMs < sl.ripeAt + TT.HARVEST_WINDOW_MS + TT.NOT_SEEN_GRACE_MS then
                targetIdx, action = idx, "HARVEST"
            else
                SlotEmpty(tt, idx, "qua gio thu hoach")
            end
        elseif sl.status == "GROWING" or sl.status == "WAITGONE" then
            if waitIdx == nil or sl.ripeAt < tt.slots[waitIdx].ripeAt then waitIdx = idx end
        end
    end
    if not targetIdx and waitIdx then
        local left = math.max(0, math.floor((tt.slots[waitIdx].ripeAt - nowMs) / 1000))
        return "TT_DOI_" .. tostring(left) .. "s", true
    end
    if not targetIdx then targetIdx, action = tt.activeIdx, "PLANT" end

    if tt.choLuot and action == "PLANT" then
        local cl = tt.choLuot
        if nowMs < cl.from then cl.from = nowMs end
        local rem = (cl.from + cl.ms) - nowMs
        if rem > 0 then
            local left = math.max(0, math.floor(rem / 1000))
            return "TT_CHO_LUOT_" .. tostring(left) .. "s", true
        end
        tt.choLuot = nil
    end

    if not onMap and map >= 0 then
        local _, st = GAutoAdapter.GoToMap(map, nowMs)
        return "TT_VE_MAP_" .. tostring(st), false
    end

    local npc = GetNpcCfg(targetIdx)
    local sl = tt.slots[targetIdx]
    local nx, ny, obj = NpcPos(targetIdx)
    local dist = U().Dist(px, py, nx, ny)
    if dist > 2.5 and not (action == "HARVEST" and tt.hv and ModKyNangSong.Gather.cur) then
        local ok, mv = GAutoAdapter.MoveTo(nx, ny, map, nowMs)
        if not ok or mv ~= "ARRIVED" then
            if tt.moveNpc ~= targetIdx then
                tt.moveNpc = targetIdx
                tt.moveSince = nowMs
                tt.moveStuck = 0
            end
            if nowMs < (tt.moveSince or nowMs) then tt.moveSince = nowMs end
            if mv == "DI_VONG" or mv == "STUCK" then
                tt.moveStuck = (tt.moveStuck or 0) + 1
            end
            local timedOut = (nowMs - (tt.moveSince or nowMs)) >= 60000
            if mv == "KET_HAN" or (tt.moveStuck or 0) >= 6 or timedOut then
                if Every("tt_ket_" .. targetIdx, nowMs, 30000) then
                    GAutoAdapter.Log(string.format("Trong trot: bo chay toi Nguoi Rom NPC %d (%d,%d) do ket (ly do=%s, ket=%d).",
                        targetIdx, math.floor(nx), math.floor(ny), tostring(mv), tt.moveStuck or 0))
                end
                tt.moveNpc = nil
                tt.moveSince = nil
                tt.moveStuck = 0
                if npc.auto then
                    local a = (targetIdx == 2) and tt.auto2 or tt.auto
                    if a then tt.autoBad = tt.autoBad or {} tt.autoBad[a.sid] = nowMs end
                    if targetIdx == 2 then tt.auto2 = nil else tt.auto = nil end
                    if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
                elseif HasNpc(3 - targetIdx) then
                    tt.activeIdx = 3 - targetIdx
                    if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
                end
                return "TT_KET_NPC" .. targetIdx, true
            end
            return "TT_CHAY_NPC" .. targetIdx .. "_" .. tostring(mv), false
        end
    end
    tt.moveNpc = nil
    tt.moveSince = nil
    tt.moveStuck = 0
    if not obj and ModKyNangSong.GatherAvailable() and type(KL3D_FindNpc) == "function" then
        if Every("tt_warn_obj", nowMs, 15000) then
            GAutoAdapter.Log("Trong trot: khong thay Nguoi Rom NPC " .. targetIdx .. " canh (" .. npc.x .. "," .. npc.y .. "). Chon Nguoi Rom trong game roi bam Lay " .. targetIdx .. " lai.")
        end
        return "TT_KHONG_THAY_NPC" .. targetIdx, false
    end

    -- GAutoFree (ThuHoachAction): chạm tối đa 4 cây chín trong vòng 3 ô quanh Người Rơm; mỗi cây:
    -- chạm -> thanh "Gặt" (~6,5 s) -> "Nhặt hết" -> chờ ~1 s. Xong thì trồng lại ngay.
    if action == "HARVEST" then
        if not ModKyNangSong.GatherAvailable() then
            SlotEmpty(tt, targetIdx, "Core.dll cu, khong thu hoach duoc")
            return "TT_THU_" .. targetIdx .. "_CORE_CU", false
        end
        -- Hộp hội thoại còn mở che màn hình: đóng trước khi chạm cây.
        if DialogCount() > 0 and Every("tt_close", nowMs, 1000) then CloseNpcDialog() end
        local hv = tt.hv
        if not hv or hv.slot ~= targetIdx then
            hv = { slot = targetIdx, got = 0, picked = 0, at = nowMs }
            tt.hv = hv
        end
        if nowMs < hv.at then hv.at = nowMs end
        local G = ModKyNangSong.Gather
        local gs, done = ModKyNangSong.StepGather(nowMs, function(n) return n.abil >= 0 end, nx, ny, TT.CROP_RADIUS)
        if done then
            hv.got = hv.got + 1
            if G.lastPick == "OK" then hv.picked = (hv.picked or 0) + 1 end
            if G.lastPick == "LOI" then
                GAutoAdapter.Log("Trong trot: bang Vat pham van mo sau khi Nhat het (tui day?)")
            end
        end
        local timeout = (nowMs - hv.at) >= TT.HARVEST_MAX_MS
        if gs and hv.got < 4 and not timeout then return "TT_THU_" .. targetIdx .. "_" .. gs, false end
        if timeout and G.cur then G.cur = nil end
        tt.hv = nil
        if hv.got == 0 then
            -- Không chạm được cây nào: xem lại bộ nhớ.
            local ripe, grow = CropsAt(nx, ny)
            if grow and grow > 0 and (not ripe or ripe == 0) then
                sl.status = "GROWING"
                sl.ripeAt = nowMs + 30000
                return "TT_CHUA_CHIN_" .. targetIdx, true
            end
            if ripe and ripe > 0 then
                -- Có cây chín nhưng chạm không được (mỗi cây đã thử 3 lần). Ruộng chung: cây có thể
                -- là của người khác (bộ nhớ game không ghi chủ cây). Thử thêm 1 vòng rồi bỏ ô này.
                sl.touchFail = (sl.touchFail or 0) + 1
                if sl.touchFail >= 2 then
                    sl.touchFail = 0
                    local other = (targetIdx == 1) and 2 or 1
                    SlotEmpty(tt, targetIdx, "co " .. ripe .. " cay chin nhung cham khong duoc (cay cua nguoi khac?)")
                    if HasNpc(other) and tt.slots[other].status == "EMPTY" then tt.activeIdx = other end
                    return "TT_THU_" .. targetIdx .. "_BO", false
                end
                ModKyNangSong.Gather.taken = {}
                return "TT_THU_" .. targetIdx .. "_THU_LAI", false
            end
            if not sl.seen and nowMs < sl.ripeAt + TT.NOT_SEEN_GRACE_MS then
                return "TT_CHO_CAY_" .. targetIdx, true
            end
            SlotEmpty(tt, targetIdx, "khong thay cay chin")
            return "TT_THU_" .. targetIdx .. "_KHONG_CO_CAY", false
        end
        sl.touchFail = 0
        GAutoAdapter.Log(string.format("Trong trot: thu hoach NPC %d xong: %d cay, nhat %d boc", targetIdx, hv.got, hv.picked or 0))
        tt.harvested = (tt.harvested or 0) + hv.got
        -- Nhặt lỗi (bảng "Vật phẩm" không mở / không đóng) thì cây vẫn còn trên ruộng: không gieo đè được.
        -- Chờ cây tự mất (đo và ghi thời gian), mất là trồng lại ngay.
        local r2, g2 = CropsAt(nx, ny)
        if (hv.picked or 0) < hv.got or (r2 and (r2 + g2) > 0) then
            sl.status = "WAITGONE"
            sl.goneSince = nowMs
            sl.ripeAt = nowMs + TT.REHARVEST_MS
            GAutoAdapter.Log(string.format("Trong trot: NPC %d con cay chua nhat duoc, cho cay tu mat roi trong lai.", targetIdx))
            return "TT_CHO_CAY_MAT_" .. targetIdx, true
        end
        sl.ripeSeenAt = nil
        SlotEmpty(tt, targetIdx, nil)
        return "TT_THU_XONG_" .. targetIdx, false
    end

    -- Gieo: kiểm hoạt lực trước (mỗi lần gieo tốn ~5 hoạt lực).
    if Every("tt_energy", nowMs, 10000) then
        local e = ReadEnergy()
        if e and e < TT.ENERGY_MIN then
            StopTrongTrot(tt, "het hoat luc (" .. e .. ")")
            return "TT_HET_HOAT_LUC", true
        end
    end

    if tt.pauseUntil then
        if nowMs < tt.pauseUntil and (tt.pauseUntil - nowMs) <= 60000 then
            return "TT_CHO_NPC" .. targetIdx .. "_" .. math.floor((tt.pauseUntil - nowMs) / 1000) .. "s", true
        end
        tt.pauseUntil = nil
    end

    local directSt = TT.TryDirectSend(tt, targetIdx, map, nx, ny, obj, dist, nowMs)
    if directSt then return directSt, false end

    local opened, why = OpenNpcDialog(npc, nowMs)
    if opened then tt.talkTries = 0 tt.noReply = 0 end
    if not opened and why == "OK" then
        -- Đã gửi lệnh nói chuyện (hàm của game) mà hộp không mở: server không trả lời.
        tt.talkTries = (tt.talkTries or 0) + 1
        if tt.talkTries >= 8 then
            tt.talkTries = 0
            tt.noReply = (tt.noReply or 0) + 1
            if tt.noReply >= 3 then
                -- 3 vòng liền (~3 phút) Người Rơm không trả lời: coi như hết lệnh, dừng để không gửi lệnh mãi.
                tt.noReply = 0
                StopTrongTrot(tt, "Nguoi Rom khong tra loi 3 vong lien (het lenh?)")
                return "TT_HET_LENH", true
            end
            local other = (targetIdx == 1) and 2 or 1
            GAutoAdapter.Log("Trong trot: Nguoi Rom NPC " .. targetIdx .. " khong mo hoi thoai sau 8 lan, cho 30 giay" ..
                (HasNpc(other) and (" roi sang NPC " .. other) or "") .. ".")
            if HasNpc(other) and tt.slots[other].status == "EMPTY" then tt.activeIdx = other end
            tt.pauseUntil = nowMs + 30000
        end
    end
    if not opened then
        if why == "CORE_CU" and Every("tt_warn_core", nowMs, 20000) then
            GAutoAdapter.Log("Trong trot: Core.dll cu, chua tu mo duoc Nguoi Rom. Tat game, chay Build_Auto.bat roi mo lai.")
        end
        return "TT_TRONG_" .. targetIdx .. "_MO_" .. tostring(why), false
    end
    if not Every("tt_click", nowMs, 900) then
        return "TT_TRONG_" .. targetIdx, false
    end
    local spec = FindCropSpec(C.TTPlantName)
    local clicked, planted, info = ChoosePlantOption(spec, C.TTEarly, obj and obj.sid or nil)
    if planted == "KHONG_CO_CAY" then
        CloseNpcDialog()
        local cay = U().FromGame and U().FromGame(C.TTPlantName) or tostring(C.TTPlantName or "")
        local co = U().FromGame and U().FromGame(info) or tostring(info or "")
        StopTrongTrot(tt, "Nguoi Rom o day khong trong duoc " .. cay .. ". Dang co: " .. co)
        return "TT_KHONG_CO_CAY", true
    end
    if clicked and planted == "BUSY" then
        local dAt = TT.DirectLoHit(tt, targetIdx, nowMs)
        if dAt then
            CloseNpcDialog()
            tt.directLo = nil
            TT.MarkPlanted(tt, targetIdx, dAt, growMs, { directLo = true })
            return "TT_TRONG_" .. tostring(targetIdx), false
        end
        return TT.HandleBusy(tt, targetIdx, npc, obj, sl, nowMs)
    end
    if clicked and planted then
        if type(info) == "table" then info.key = TT.GieoKey(map, nx, ny) end
        TT.MarkPlanted(tt, targetIdx, nowMs, growMs, { mem = type(info) == "table" and info or nil })
        return "TT_TRONG_" .. targetIdx, false
    end
    if not clicked then
        if info and info ~= "" then
            local lt = GL(info)
            if U().MatchAny(lt, K(TT.KEY_LIEN_TUC)) then
                CloseNpcDialog()
                local dAt = TT.DirectLoHit(tt, targetIdx, nowMs)
                if dAt then
                    tt.directLo = nil
                    TT.MarkPlanted(tt, targetIdx, dAt, growMs, { directLo = true })
                    return "TT_TRONG_" .. tostring(targetIdx), false
                end
                local sec = ChoLuot(tt, nowMs, info)
                return "TT_CHO_LUOT_" .. tostring(sec) .. "s", true
            end
            if U().MatchAny(lt, K(TT.KEY_OUT)) then
                CloseNpcDialog()
                StopTrongTrot(tt, "game bao: " .. (U().FromGame and U().FromGame(info) or info))
                return "TT_HET_LENH", true
            end
            if Every("tt_warn_text", nowMs, 30000) then
                GAutoAdapter.Log("Trong trot: hoi thoai NPC " .. targetIdx .. " khong co dong gieo: " .. (U().FromGame and U().FromGame(info) or info))
            end
        end
        -- Không chọn được dòng nào (hộp thông báo/hội thoại lạ): đóng để không treo hộp.
        CloseNpcDialog()
    end
    return "TT_TRONG_" .. targetIdx, false
end

-- ---------------------------------------------------------------------------
-- Điều phối chính của module Kỹ năng sống
-- ---------------------------------------------------------------------------
function ModKyNangSong.Step(nowMs)
    local mining = C.Enabled or C.KhaiKhoang or C.HaiDuoc
    if not mining and (ModKyNangSong._def or (ModKyNangSong._st8 and ModKyNangSong._st8.autoTrainOn)) then
        pcall(function() if U() and U().SetAutoTrain then U().SetAutoTrain(false) end end)
        ModKyNangSong._def = nil
        ModKyNangSong._st8 = nil
    end
    if C.TrongTrot or C.Mode == "TRONG_TROT" then
        local st, waiting = StepTrongTrot(nowMs)
        -- GAutoFree chạy Trồng trọt song song với chế độ chính: trong lúc chờ cây chín
        -- thì đi Khai khoáng / Hái dược nếu đang bật.
        if waiting and mining then
            return st .. "+" .. StepKhoangDuoc(nowMs)
        end
        return st
    end
    if mining then
        return StepKhoangDuoc(nowMs)
    end
    return "KNS_OFF"
end
