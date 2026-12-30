-- ============================================================================
-- Tệp: lua/gauto_adapter.lua
-- Chuẩn: Lua 5.0.1 (KL3DClient.exe) — không dùng #, %, gmatch, select
-- Lớp ánh xạ GAuto -> Lua API Kiếm Long: thông tin nhân vật, chuẩn hóa tọa độ,
-- di chuyển liên bản đồ theo bảng auto_paths (GAuto MOVE_LONG_PATH) và chống kẹt.
-- ============================================================================

GAutoAdapter = GAutoAdapter or {}
GAutoAdapter.Config = {
    TickIntervalMs = 180,
    StuckTimeoutMs = 4500,   -- đứng yên quá thời gian này khi chưa tới đích => coi là kẹt
    MaxStuck       = 12,     -- > 0: kẹt tới số lần này trên cùng đích => dừng đi vòng, trả false, "KET_HAN" (<= 0: không giới hạn)
    MoveTolerance  = 2.0,
    GateTolerance  = 3.0,
    MaxMapHops     = 12,
    UseRunFast     = false,  -- dùng khinh công môn phái khi chạy đường dài (RunFastTN)
    RideDist       = 0,      -- > 0: MoveTo tự lên ngựa khi xa hơn số ô này hoặc khác bản đồ (KL3DAuto.Step đặt)
    UseKLGraph     = false,  -- true: tìm đường liên map theo sơ đồ Tiên nhân chỉ lộ (KLMapGraph) (KL3DAuto.Step đặt)
    UseDichTram    = false,  -- true: thêm cạnh dịch trạm Lạc Dương / Tô Châu / Đại Lý (KL3DAuto.Step đặt; thương nhân thì tắt)
    UsePhu         = false,  -- true: có phù dịch chuyển hợp đích trong túi thì dùng trước khi đi bộ (KL3DAuto.Step đặt)
    UseXaPhu       = false,  -- true: dùng xa phu (đi map xa, tốn tiền) - ô tuỳ chọn, mặc định tắt (Sandy 06/12)
    GameRouteFallback = false, -- true: lộ trình của Auto kẹt / không có đường thì thử đường của game (AutoRunToTarget liên map)
}
-- Chữ UTF-8 trong file này (tên NPC/map) -> mã game (VISCII) trước khi ghi log (GUI đọc log theo VISCII)
local function GN(t) if KL3DUI and KL3DUI.ToGame then return KL3DUI.ToGame(t) end return t end
GAutoAdapter._mv = { x = 0, y = 0, scene = -1, since = nil, lastCmd = nil, destKey = "", stuckCount = 0 }

local function SafeCall(fn, a1, a2, a3)
    if type(fn) ~= "function" then return false, nil end
    local ok, r1, r2, r3, r4 = pcall(fn, a1, a2, a3)
    if not ok then return false, nil end
    return true, r1, r2, r3, r4
end

function GAutoAdapter.IsInGame()
    if Player == nil or type(GetSceneID) ~= "function" then return false end
    local ok, name = pcall(function() return Player:GetName() end)
    if not ok or not name or name == "" then return false end
    local okScene, sceneId = SafeCall(GetSceneID)
    return okScene and sceneId ~= nil and sceneId >= 0
end

function GAutoAdapter.GetPlayerInfo()
    if not GAutoAdapter.IsInGame() then return nil end
    local info = {
        Name = "", Level = 0, Menpai = -1,
        HP = 0, MaxHP = 1, HPPercent = 0,
        MP = 0, MaxMP = 1, MPPercent = 0,
        Vigor = 0, Energy = 0,
        X = 0, Y = 0, SceneID = -1, SceneName = "", ActionState = "IDLE",
    }
    pcall(function() info.Name = Player:GetName() or "" end)
    pcall(function() info.Level = tonumber(Player:GetData("LEVEL")) or 0 end)
    pcall(function() info.Menpai = tonumber(Player:GetData("MEMPAI")) or -1 end)
    pcall(function()
        info.HP = tonumber(Player:GetData("HP")) or 0
        info.MaxHP = tonumber(Player:GetData("MAXHP")) or 1
        if info.MaxHP > 0 then info.HPPercent = (info.HP * 100.0) / info.MaxHP end
    end)
    pcall(function()
        info.MP = tonumber(Player:GetData("MP")) or 0
        info.MaxMP = tonumber(Player:GetData("MAXMP")) or 1
        if info.MaxMP > 0 then info.MPPercent = (info.MP * 100.0) / info.MaxMP end
    end)
    pcall(function() info.Vigor = tonumber(Player:GetData("VIGOR")) or 0 end)
    pcall(function() info.Energy = tonumber(Player:GetData("ENERGY")) or 0 end)
    local okPos, errPos = pcall(function()
        local x, y
        if KL3DUI and KL3DUI.GetPos then
            x, y = KL3DUI.GetPos()
        else
            x, y = Player:GetPos()
            x = (tonumber(x) or 0) / 1.6
            y = (tonumber(y) or 0) / 1.6
        end
        info.X = math.floor((tonumber(x) or 0) * 100 + 0.5) / 100
        info.Y = math.floor((tonumber(y) or 0) * 100 + 0.5) / 100
    end)
    if not okPos and not GAutoAdapter._posErrLogged then
        GAutoAdapter._posErrLogged = true
        GAutoAdapter.Log("Loi GetPos trong GetPlayerInfo: " .. tostring(errPos))
    end
    pcall(function() info.SceneID = tonumber(GetSceneID()) or -1 end)
    if type(GetCurrentSceneName) == "function" then
        pcall(function() info.SceneName = GetCurrentSceneName() or "" end)
    end
    return info
end

function GAutoAdapter.Distance(x1, y1, x2, y2)
    local dx = (x2 or 0) - (x1 or 0)
    local dy = (y2 or 0) - (y1 or 0)
    return math.sqrt(dx * dx + dy * dy)
end

function GAutoAdapter.NormalizeCoords(x, y)
    local nx = math.floor((tonumber(x) or 0) + 0.5)
    local ny = math.floor((tonumber(y) or 0) + 0.5)
    if nx < 1 then nx = 1 end
    if ny < 1 then ny = 1 end
    if type(GetSceneSize) == "function" then
        local ok, w, h = SafeCall(GetSceneSize)
        if ok and tonumber(w) and tonumber(h) and tonumber(w) > 4 and tonumber(h) > 4 then
            if nx > tonumber(w) - 2 then nx = tonumber(w) - 2 end
            if ny > tonumber(h) - 2 then ny = tonumber(h) - 2 end
        end
    end
    return nx, ny
end

-- ---------------------------------------------------------------------------
-- DỊCH TRẠM 3 thành chính (Sandy 06/12: "đi từ thành này tới thành kia có NPC dịch trạm" => rút ngắn đường).
-- NPC Sandy chọn (06/12, ảnh hội thoại): Lạc Dương Ngô Đức Xương, Tô Châu Lý Thừa Phong, Đại Lý Thôi Phùng Cửu.
-- Dòng hội thoại dạng "Thành Thị - Tô Châu" (bỏ "- Thiết Tượng Phô", "- Cửu Châu Thương Hộ": chọn dòng ngắn nhất có
-- tên thành). Không được thì ghi log các dòng và bỏ cạnh đó (đi cổng như cũ).
-- 3 ông còn lại (Xa Truyền Nghĩa/An/Chí) là XA PHU: đi map xa, tốn tiền => chỉ dùng khi bật Config.UseXaPhu.
-- Đang là thương nhân (buff Thương Nhân hoặc Ngân phiếu trong túi) => không dùng dịch trạm / xa phu / phù.
-- ---------------------------------------------------------------------------
GAutoAdapter.CITY_NAME = { [0] = "Lạc Dương", [1] = "Tô Châu", [2] = "Đại Lý" }
GAutoAdapter.DICH_TRAM = {
    [0] = {
        { x = 139, y = 182, name = "Ngô Đức Xương" },
        { x = 230, y = 129, name = "Uông Hạn", subKey = "cửu châu" },
    },
    [1] = {
        { x = 111, y = 160, name = "Lý Thừa Phong" },
        { x = 239, y = 128, name = "Đặng Mậu", subKey = "thiết tượng" },
    },
    [2] = { { x = 241, y = 137, name = "Thôi Phùng Cửu" } },
}
-- Huyền Vũ Đảo (client 39 / server 112): không có cổng đi bộ, phải gặp Qui Giai (82, 30) để về 3 thành
GAutoAdapter.HVD_OUT = { x = 82, y = 30, name = "Qui Giai" }
-- Xa phu: chi di 3 vung xa co dinh (theo iAuto, XP-01 45k), bo buoc hoc LearnXaPhu.
-- Co the bo sung tay: XA_PHU_DEST[0] = { [33] = true, ... } (van loai 3 thanh chinh va XA_PHU_SKIP).
GAutoAdapter.XA_PHU = {
    [0] = { x = 120, y = 196, name = "Xa Truyền Nghĩa" },
    [1] = { x = 240, y = 158, name = "Xa Truyền An" },
    [2] = { x = 250, y = 103, name = "Xa Truyền Chí" },
}
-- Xa phu chi di 3 vung xa (theo iAuto). KHONG BAO GIO bam Lau Lan (Sandy 13/12).
GAutoAdapter.XA_PHU_LINES = { "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }
GAutoAdapter.XA_PHU_SKIP  = { "Lâu Lan" }
GAutoAdapter.XA_PHU_DEST = GAutoAdapter.XA_PHU_DEST or {}
-- NPC vận chuyển ở 9 môn phái (Sandy 06/12, ảnh Ô Lão Đại: "Thành Thị - Đại Lý / Lạc Dương / Tô Châu", "Đi các môn phái
-- khác"). Toạ độ từ Tiên nhân chỉ lộ. short = tên phái trên dòng hội thoại (đoán, dùng cho chiều thành -> phái).
GAutoAdapter.MON_PHAI = {
    [9]  = { x = 93,  y = 132, name = "Tuệ Luân",         short = "Thiếu Lâm", dtOpt = 2 },
    [10] = { x = 95,  y = 120, name = "Trương Toàn Tường", short = "Cái Bang",  dtOpt = 8 },
    [11] = { x = 102, y = 167, name = "Phương Thất Phật",  short = "Minh Giáo", dtOpt = 7 },
    [12] = { x = 101, y = 136, name = "Mạc Thái Trùng",   altNames = { "Mạc Thái Xung" }, short = "Võ Đương",  dtOpt = 6 },
    [13] = { x = 99,  y = 120, name = "Phá Sân",           short = "Thiên Long", dtOpt = 4 },
    [14] = { x = 69,  y = 142, name = "Lý Khôi Lũy",       altNames = { "Lý Khôi Luỹ", "Lý Khôi Lỗi" }, short = "Tiêu Diêu", dtOpt = 1 },
    [15] = { x = 86,  y = 142, name = "Dương Tứ Nương",    short = "Nga Mi",    dtOpt = 5 },
    [16] = { x = 99,  y = 150, name = "Thiên Lang Tử",     short = "Tinh Túc",  dtOpt = 0 },
    [17] = { x = 90,  y = 120, name = "Ô Lão Đại",         short = "Thiên Sơn", dtOpt = 3 },
    -- Phái mới Kiếm Long 3D (mã dtOpt script 990010 từ log dịch trạm 12:27; NPC/toạ độ từ Config.axp event/shimen)
    [435] = { x = 27,  y = 137, name = "Đặng Vạn Nhận",    short = "Mộ Dung",      dtOpt = 11 },
    [495] = { x = 126, y = 68,  name = "Đường Dư Thành",   short = "Đường Môn",    dtOpt = 10 },
    [184] = { x = 143, y = 159, name = "U Thảo",           short = "Mạn Đà",       dtOpt = 9 },
    [720] = { x = 256, y = 169, name = "Đào Ân",           short = "Đào Hoa" },
    [318] = { x = 60,  y = 86,  name = "Cẩn Hành",         short = "Vạn Kiếm Cốc", dtOpt = 14 },
    [437] = { x = 120, y = 150, name = "Tôn Tam Bá",       short = "Ác Nhân Cốc",  dtOpt = 15 },
    [197] = { x = 89,  y = 149, name = "Cửu Nhất Thông",   short = "Quỷ Cốc" },
    [438] = { x = 96,  y = 44,  name = "Lục Song Song",    short = "Côn Luân",     dtOpt = 17 },
}
-- Đã chuyển toàn bộ phái mới lên GAutoAdapter.MON_PHAI (làm cả điểm đi lẫn điểm đến). Xoá khỏi KL_SECT tránh trùng cạnh khi hot-reload.
GAutoAdapter.KL_SECT = GAutoAdapter.KL_SECT or {}
GAutoAdapter.KL_SECT[199] = nil
GAutoAdapter.KL_SECT[435] = nil
GAutoAdapter.KL_SECT[521] = nil
-- GAutoAdapter._xp = GAutoAdapter._xp or { learned = {}, lines = {} } -- bo theo XP-01 45k, thay bang XA_PHU_LINES
GAutoAdapter._xp = GAutoAdapter._xp or {}
GAutoAdapter._xp.logged = GAutoAdapter._xp.logged or {}
GAutoAdapter._xp.missLogged = GAutoAdapter._xp.missLogged or {}
-- bad["0>1"] = true: cạnh hỏng (bỏ); good["0>1"] = chỉ số ông đã đi được; ver tăng mỗi khi bad/good đổi (xoá cache cạnh)
GAutoAdapter._dt = GAutoAdapter._dt or { bad = {}, good = {}, ver = 0 }
-- Nạp lại (mở lại Auto): thử lại các cạnh từng hỏng (có thể do lúc đó thiếu tiền / đang chiến đấu)
GAutoAdapter._dt.bad = {} GAutoAdapter._dt.lastSt = nil GAutoAdapter._dt.key = nil GAutoAdapter._dt.sectListLogged = nil GAutoAdapter._dt.ver = (GAutoAdapter._dt.ver or 0) + 1

-- PHÙ DỊCH CHUYỂN (Sandy 06/12 "ưu tiên cả sử dụng phù"). Mỗi dòng: tên vật phẩm đúng như trong túi (UTF-8) và scene
-- nó đưa tới (0 Lạc Dương / 1 Tô Châu / 2 Đại Lý / "BANG" = thành bang của mình). CHƯA có tên phù của Kiếm Long =>
-- để trống, chờ Sandy cho tên. Ví dụ: { name = "Hồi Thành Phù - Lạc Dương", to = 0 }.
GAutoAdapter.PHU = GAutoAdapter.PHU or {}
-- PHU-01 45m: danh sách defId Định Vị Phù đã xác nhận (màu/cấp mới ghi log "Phu moi?" để Sandy thêm tay)
GAutoAdapter.PHU_DEFIDS = GAutoAdapter.PHU_DEFIDS or {}
GAutoAdapter.PHU_DEFIDS[30501022] = true
GAutoAdapter._phu = GAutoAdapter._phu or { fail = {} }
GAutoAdapter._phu.fail = GAutoAdapter._phu.fail or {}
GAutoAdapter._phu.unkLogged = GAutoAdapter._phu.unkLogged or {}

--- Đang là thương nhân? Sandy 06/12 22:36: CHỈ khi tích ô Thương nhân (module Thương nhân bật) mới bỏ qua dịch trạm /
--- xa phu / phù; không xem buff hay Ngân phiếu nữa.
function GAutoAdapter.IsTrader()
    if GAutoAdapter._forceTrader then return true end
    return (ModThuongNhan and ModThuongNhan.Config and ModThuongNhan.Config.Enabled) and true or false
end

-- Hàm buff của game chưa thử: bảo vệ bằng file đánh dấu %TEMP%/kl3d_buff_guard.txt (B trước khi gọi, X sau khi xong;
-- thấy B mà không có X => lần trước sập => không gọi nữa). Hiện chỉ dùng để gỡ buff cưỡi khi không thấy nút thú cưỡi.
GAutoAdapter._buff = GAutoAdapter._buff or {}
local function BuffGuardFile()
    if not (io and io.open) then return nil end
    local d = (KL3DUI and KL3DUI.DumpDir) or nil
    if not d and os and os.getenv then
        local t = os.getenv("TEMP")
        if t and t ~= "" then d = t .. string.char(92) end
    end
    if not d then return nil end
    return d .. "kl3d_buff_guard.txt"
end
-- Chạy run() (gọi hàm buff của game) trong vùng bảo vệ B/X. Trả kết quả run() hoặc nil nếu đã biết là sập.
local function BuffGuarded(run)
    local B = GAutoAdapter._buff
    if B.off then return nil end
    local gf = BuffGuardFile()
    if not gf then B.off = true return nil end
    if not B.ok then
        local fh = io.open(gf, "r")
        local st = fh and fh:read("*l") or nil
        if fh then fh:close() end
        if st == "B" then
            B.off = true
            GAutoAdapter.Log("Doc buff (Player:GetBuffNumber...) lam sap lenh Lua lan truoc => tat cac viec dung buff (buff Thuong Nhan, xuong ngua bang go buff).")
            return nil
        end
        if st == "X" then B.ok = true end
    end
    if not B.ok then
        local fw = io.open(gf, "w") if fw then fw:write("B") fw:close() end
    end
    local r = run()
    if not B.ok then
        local fw = io.open(gf, "w") if fw then fw:write("X") fw:close() end
        B.ok = true
        GAutoAdapter.Log("Doc buff OK.")
    end
    return r
end
local function BuffText(i)
    local t = ""
    pcall(function() t = tostring(Player:GetBuffToolTipsByIndex(i) or "") end)
    local ic = ""
    pcall(function() ic = tostring(Player:GetBuffIconNameByIndex(i) or "") end)
    return t, ic
end
local function BuffTimeLeft(i)
    local lt = nil
    pcall(function() lt = tonumber(Player:GetBuffTimeTextByIndex(i)) end)
    return lt
end
local function BuffCount()
    local n = 0
    pcall(function() n = tonumber(Player:GetBuffNumber()) or 0 end)
    return n
end

--- Xuống ngựa bằng gỡ buff cưỡi (iAuto method_366: buff có icon "Ride"/"ThaiIcons" -> Player:DispelBuffByIndex).
--- Dùng khi không bấm được nút kỹ năng thú cưỡi (log 06/12 22:28 "KHONG_THAY_NUT" ở nhân vật ZzHàNhizZ).
function GAutoAdapter.DispelRide()
    local r = BuffGuarded(function()
        for i = 0, BuffCount() - 1 do
            local _, ic = BuffText(i)
            local low = string.lower(ic)
            if string.find(low, "ride", 1, true) or string.find(low, "thaiicons", 1, true) then
                local ok = pcall(function() Player:DispelBuffByIndex(i) end)
                return ok and ("GO_BUFF_" .. ic) or "GO_BUFF_LOI"
            end
        end
        return "KHONG_THAY_BUFF_CUOI"
    end)
    return r or "BUFF_TAT"
end

--- Đọc danh sách buff hiện tại của nhân vật (chỉ đọc, chạy trong BuffGuarded).
--- Trả về bảng { { tip = ..., icon = ..., left = ... }, ... } hoặc nil nếu đọc buff bị tắt.
function GAutoAdapter.BuffList()
    return BuffGuarded(function()
        local list = {}
        local n = BuffCount()
        -- list.ok = game trả về số lượng thật (kể cả 0): phân biệt "không có buff nào" với "không đọc được"
        pcall(function() list.ok = (tonumber(Player:GetBuffNumber()) ~= nil) end)
        if n > 64 then n = 64 end
        for i = 0, n - 1 do
            local t, ic = BuffText(i)
            local lt = BuffTimeLeft(i)
            table.insert(list, { tip = t, icon = ic, left = lt })
        end
        return list
    end)
end

function GAutoAdapter.DichTramAllowed()
    return GAutoAdapter.Config.UseDichTram and not GAutoAdapter.IsTrader()
end

--- Bảng cạnh dùng để tìm đường. Config.UseKLGraph (Q bang + Kỹ năng sống) = dùng sơ đồ Kiếm Long lấy từ
--- "Tiên nhân chỉ lộ" (lua/kl_map_graph.lua) trước; GAuto chỉ còn bổ sung cổng NPC (vào thành bang...) và
--- cạnh của scene mà Tiên nhân chỉ lộ không có. Thương nhân (UseKLGraph = false) giữ nguyên dữ liệu GAuto.
GAutoAdapter.MySect = GAutoAdapter.MySect or nil   -- nil mặc định; mod_su_mon.lua gán khi có sect hợp lệ
GAutoAdapter._edgeCache = nil
GAutoAdapter._edgeLogKey = nil
function GAutoAdapter.GetEdges()
    local useKL = GAutoAdapter.Config.UseKLGraph and KLMapGraph and KLMapGraph.Gates
    local useDT = useKL and GAutoAdapter.DichTramAllowed()
    local useXP = useDT and GAutoAdapter.Config.UseXaPhu
    local my, mySrc = nil, "khong ro"
    if useDT then
        if GAutoAdapter.MySect ~= nil then
            my = GAutoAdapter.MySect
            mySrc = "MySect"
        end
        if my == nil and KLQuest and type(KLQuest.MySectMap) == "function" then
            local okMy, rMy = pcall(KLQuest.MySectMap)
            if okMy and rMy ~= nil then
                my = rMy
                mySrc = "KLQuest"
            end
        end
        if my == nil and Player and type(Player.GetData) == "function" and KLQuest and KLQuest.MENPAI_MAP then
            local okMp, mp = pcall(function() return tonumber(Player:GetData("MEMPAI")) end)
            if okMp and mp ~= nil and KLQuest.MENPAI_MAP[mp] ~= nil then
                my = KLQuest.MENPAI_MAP[mp]
                mySrc = "MEMPAI"
            end
        end
    end
    local key = (useKL and "KL" or "GA") .. (GAutoAdapter.IsTrader() and "TN" or "") .. (useDT and ("DT" .. tostring(GAutoAdapter._dt.ver) .. "MV" .. tostring(my or "")) or "") .. (useXP and ("XP" .. tostring(GAutoAdapter._xp.ver or 0)) or "")
    local c = GAutoAdapter._edgeCache
    if c and c.key == key then return c.list end
    local list = {}
    local hasMv = false
    if useKL then
        local names = KLMapGraph.Scenes or {}
        local isTrader = GAutoAdapter.IsTrader()
        for _, g in ipairs(KLMapGraph.Gates) do
            -- Thương nhân tránh đi ngang qua Kính Hồ (map 5, khu PK/hỗn chiến)
            if not (isTrader and g[4] == 5) then
                table.insert(list, { mapid = g[1], gateposx = g[2], gateposy = g[3], tomapid = g[4], gatetype = "kl",
                    mapname = names[g[1]] or tostring(g[1]), tomapname = names[g[4]] or tostring(g[4]), label = g[5] })
            end
        end
    end
    -- Huyền Vũ Đảo (39) -> 3 thành qua Qui Giai (82, 30): luôn thêm vì đảo không có cổng đi bộ ra ngoài
    if GAutoAdapter.HVD_OUT then
        local hvd = GAutoAdapter.HVD_OUT
        for _, b in ipairs({ 0, 1, 2 }) do
            local k = "dt39>" .. b
            if not GAutoAdapter._dt.bad[k] then
                table.insert(list, { mapid = 39, gateposx = hvd.x, gateposy = hvd.y, tomapid = b, gatetype = "dt",
                    cands = { hvd }, destName = GAutoAdapter.CITY_NAME[b],
                    mapname = "Huyền Vũ Đảo", tomapname = GAutoAdapter.CITY_NAME[b], label = "Qui Giai" })
            end
        end
    end
    if useDT then
        -- Dịch trạm: 1 bước nhảy thay cho 3-4 cổng (Lạc Dương <-> Tô Châu <-> Đại Lý). Đặt SAU cổng Tiên nhân chỉ lộ
        -- để cùng số bước thì BFS ưu tiên cổng (không tốn tiền); cạnh đã thử hỏng (_dt.bad) thì bỏ.
        for a, cands in pairs(GAutoAdapter.DICH_TRAM) do
            for b, _ in pairs(GAutoAdapter.DICH_TRAM) do
                local k = a .. ">" .. b
                if a ~= b and not GAutoAdapter._dt.bad["dt" .. k] then
                    local c1 = cands[1]
                    table.insert(list, { mapid = a, gateposx = c1.x, gateposy = c1.y, tomapid = b, gatetype = "dt", cands = cands,
                        destName = GAutoAdapter.CITY_NAME[b],
                        mapname = GAutoAdapter.CITY_NAME[a], tomapname = GAutoAdapter.CITY_NAME[b], label = "Dich tram" })
                end
            end
        end
    end
    if useDT then
        -- Cạnh "Quay về môn phái" (990010/1000) cho môn phái của mình: đặt trước vòng "mp b>sc" để BFS chọn trước.
        if my and GAutoAdapter.MON_PHAI[my] then
            for b, dts in pairs(GAutoAdapter.DICH_TRAM) do
                local bk = "mv" .. b .. ">" .. my
                if not GAutoAdapter._dt.bad[bk] then
                    hasMv = true
                    table.insert(list, { mapid = b, gateposx = dts[1].x, gateposy = dts[1].y, tomapid = my, gatetype = "mp", cands = dts,
                        destName = "Quay về môn phái", dtOpt = 1000, mapname = GAutoAdapter.CITY_NAME[b],
                        tomapname = (KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[my]) or tostring(my),
                        label = "Dich tram -> ve mon phai", badKey = bk })
                end
            end
        end
        -- Môn phái -> 3 thành (đã thấy dòng "Thành Thị - X" trên NPC phái). Thành -> môn phái: dịch trạm, menu
        -- "Đi đến các môn phái" rồi dòng có tên phái (CHƯA xác nhận tên dòng => sai thì bỏ cạnh, đi cổng).
        for sc, np in pairs(GAutoAdapter.MON_PHAI) do
            for b, _ in pairs(GAutoAdapter.DICH_TRAM) do
                local k1 = "mp" .. sc .. ">" .. b
                if not GAutoAdapter._dt.bad[k1] then
                    table.insert(list, { mapid = sc, gateposx = np.x, gateposy = np.y, tomapid = b, gatetype = "mp", cands = { np },
                        destName = GAutoAdapter.CITY_NAME[b], mapname = (KLMapGraph and KLMapGraph.Scenes[sc]) or tostring(sc),
                        tomapname = GAutoAdapter.CITY_NAME[b], label = "NPC mon phai" })
                end
                local dts = GAutoAdapter.DICH_TRAM[b]
                local k2 = "mp" .. b .. ">" .. sc
                if not GAutoAdapter._dt.bad[k2] then
                    table.insert(list, { mapid = b, gateposx = dts[1].x, gateposy = dts[1].y, tomapid = sc, gatetype = "mp", cands = dts,
                        destName = np.short, dtOpt = np.dtOpt, menu = "các môn phái", mapname = GAutoAdapter.CITY_NAME[b],
                        tomapname = (KLMapGraph and KLMapGraph.Scenes[sc]) or tostring(sc), label = "Dich tram -> mon phai" })
                end
            end
        end
        local scenes = (KLMapGraph and KLMapGraph.Scenes) or {}
        -- Phái -> phái (9 phái gốc) qua "Đi đến các môn phái"
        for sc, np in pairs(GAutoAdapter.MON_PHAI) do
            for sc2, np2 in pairs(GAutoAdapter.MON_PHAI) do
                local k = "mp" .. sc .. ">" .. sc2
                if sc ~= sc2 and not GAutoAdapter._dt.bad[k] then
                    table.insert(list, { mapid = sc, gateposx = np.x, gateposy = np.y, tomapid = sc2, gatetype = "mp", cands = { np },
                        destName = np2.short, dtOpt = np2.dtOpt, menu = "các môn phái",
                        mapname = scenes[sc] or tostring(sc), tomapname = scenes[sc2] or tostring(sc2),
                        label = "NPC mon phai -> mon phai" })
                end
            end
        end
        -- Thành -> phái KL và phái -> phái KL (chưa biết dtOpt thì để nil, học khi bấm được)
        for t, ks in pairs(GAutoAdapter.KL_SECT or {}) do
            local tName = scenes[t] or ks.short or tostring(t)
            for b, dts in pairs(GAutoAdapter.DICH_TRAM) do
                local k1 = "mp" .. b .. ">" .. t
                if not GAutoAdapter._dt.bad[k1] then
                    table.insert(list, { mapid = b, gateposx = dts[1].x, gateposy = dts[1].y, tomapid = t, gatetype = "mp", cands = dts,
                        destName = ks.short, dtOpt = ks.opt, menu = "các môn phái",
                        mapname = GAutoAdapter.CITY_NAME[b], tomapname = tName,
                        label = "Dich tram -> mon phai KL" })
                end
            end
            for sc, np in pairs(GAutoAdapter.MON_PHAI) do
                local k2 = "mp" .. sc .. ">" .. t
                if not GAutoAdapter._dt.bad[k2] then
                    table.insert(list, { mapid = sc, gateposx = np.x, gateposy = np.y, tomapid = t, gatetype = "mp", cands = { np },
                        destName = ks.short, dtOpt = ks.opt, menu = "các môn phái",
                        mapname = scenes[sc] or tostring(sc), tomapname = tName,
                        label = "Dich tram -> mon phai KL" })
                end
            end
        end
    end
    if useXP then
        -- Xa phu: đặt cuối (tốn tiền), chỉ cho map đích đã biết (đọc hội thoại hoặc điền tay)
        local names = (KLMapGraph and KLMapGraph.Scenes) or {}
        for a, xp in pairs(GAutoAdapter.XA_PHU) do
            for b, _ in pairs(GAutoAdapter.XaPhuDest(a)) do
                local k = "xp" .. a .. ">" .. b
                if a ~= b and not GAutoAdapter._dt.bad[k] then
                    table.insert(list, { mapid = a, gateposx = xp.x, gateposy = xp.y, tomapid = b, gatetype = "xp", cands = { xp },
                        destName = names[b] or tostring(b),
                        mapname = GAutoAdapter.CITY_NAME[a], tomapname = names[b] or tostring(b), label = "Xa phu" })
                end
            end
        end
    end
    if GAutoSpecs and GAutoSpecs.AutoPaths then
        local known = (useKL and KLMapGraph.Known) or {}
        local isTrader = GAutoAdapter.IsTrader()
        local guildOut = {}
        for _, e in ipairs(GAutoSpecs.AutoPaths) do
            -- Thành bang (205..312 và 597..704): GAutoSpecs chỉ có cạnh 1 chiều đi VÀO; bổ sung cạnh đi RA qua cổng đi bộ (100,157)
            local isGuildCity = e.gatetype == "npc" and e.tomapid and e.npcmenuindex1 ~= nil and e.npcmenuindex1 >= 0 and e.npcmenuindex1 <= 3
                and ((e.tomapid >= 205 and e.tomapid <= 312) or (e.tomapid >= 597 and e.tomapid <= 704))
            -- Cổng NPC của dữ liệu GAuto (TLBB) ở 3 thành chính sai với Kiếm Long;
            -- riêng Thương nhân (cầm ngân phiếu không dịch chuyển được) chỉ dùng cổng đi bộ + cổng NPC vào thành bang.
            local tlbbCityNpc = useKL and e.gatetype == "npc" and GAutoAdapter.DICH_TRAM[e.mapid]
            local traderBlockNpc = isTrader and e.gatetype == "npc" and not isGuildCity
            if not tlbbCityNpc and not traderBlockNpc and (e.gatetype == "npc" or not known[e.mapid]) then table.insert(list, e) end
            if isGuildCity and not guildOut[e.tomapid] then
                guildOut[e.tomapid] = true
                table.insert(list, {
                    mapid = e.tomapid, mapname = e.tomapname,
                    gatetype = "kl", gateposx = 100, gateposy = 157,
                    tomapid = e.mapid, tomapname = e.mapname,
                    tomapx = e.gateposx, tomapy = e.gateposy,
                    label = "Cong ra thanh bang"
                })
            end
        end
    end
    if useDT and GAutoAdapter._edgeLogKey ~= key then
        GAutoAdapter.Log("Dich tram: phai cua minh = " .. tostring(my or "nil") .. " (nguon " .. mySrc .. "), canh mv " .. (hasMv and "co" or "khong"))
    end
    GAutoAdapter._edgeLogKey = key
    GAutoAdapter._edgeCache = { key = key, list = list }
    return list
end

function GAutoAdapter.FindPathBetweenMaps(fromMapId, toMapId)
    if fromMapId == toMapId then return {} end
    local edges = GAutoAdapter.GetEdges()
    if table.getn(edges) == 0 then return nil end
    local queue = { { map = fromMapId, path = {} } }
    local visited = { [fromMapId] = true }
    while table.getn(queue) > 0 do
        local cur = table.remove(queue, 1)
        if table.getn(cur.path) < GAutoAdapter.Config.MaxMapHops then
            for _, edge in ipairs(edges) do
                if edge.mapid == cur.map and not visited[edge.tomapid] then
                    local nextPath = {}
                    for i, step in ipairs(cur.path) do nextPath[i] = step end
                    table.insert(nextPath, edge)
                    if edge.tomapid == toMapId then return nextPath end
                    visited[edge.tomapid] = true
                    table.insert(queue, { map = edge.tomapid, path = nextPath })
                end
            end
        end
    end
    return nil
end

-- Theo dõi đứng yên để phát hiện kẹt
local function ReadActionState()
    if type(KL3D_ActionState) ~= "function" then return -1 end
    local ok, v = pcall(KL3D_ActionState)
    if not ok then return -1 end
    return tonumber(v) or -1
end

local function IsMountedBit()
    if KL3DUI and KL3DUI.IsMounted then
        local ok, m = pcall(KL3DUI.IsMounted)
        if ok and m then return 1 end
    end
    return 0
end

-- Vệt đường đi (breadcrumb, tối đa 12 điểm) để thoát kẹt bằng cách quay lại đường cũ (KK-01)
GAutoAdapter._trail = GAutoAdapter._trail or { pts = {}, at = 0 }
function GAutoAdapter.TrailRecord(nowMs)
    nowMs = tonumber(nowMs) or 0
    local tr = GAutoAdapter._trail
    if tr.at and tr.at ~= 0 and nowMs >= tr.at and (nowMs - tr.at) < 3000 then return end
    tr.at = nowMs
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then return end
    local pts = tr.pts
    local n = table.getn(pts)
    if n > 0 and pts[n].scene ~= p.SceneID then
        pts = {}
        tr.pts = pts
        n = 0
    end
    if n == 0 or GAutoAdapter.Distance(pts[n].x, pts[n].y, p.X, p.Y) >= 4.0 then
        table.insert(pts, { x = p.X, y = p.Y, scene = p.SceneID })
        while table.getn(pts) > 12 do
            table.remove(pts, 1)
        end
    end
end

-- Thoát kẹt: xuống ngựa, lùi theo vệt đường vừa đi (từ mới tới cũ, từng đoạn <= 4 ô),
-- hết vệt thì thử 8 hướng (0..315 độ). Cách vị trí bắt đầu >= 8 ô là xong.
GAutoAdapter._unstick = nil
function GAutoAdapter.Unstick(nowMs)
    nowMs = tonumber(nowMs) or 0
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then
        GAutoAdapter._unstick = nil
        return "UNSTICK_FAIL"
    end
    local u = GAutoAdapter._unstick
    if not u then
        GAutoAdapter._noRideUntil = nowMs + 8000
        local act = ReadActionState()
        local cuoi = IsMountedBit()
        local hpPct = math.floor((tonumber(p.HPPercent) or 0) + 0.5)
        GAutoAdapter.Log(string.format("Thoat ket: bat dau tai (%d,%d) map %d, cuoi=%d, act=%s, HP=%d%%",
            math.floor(p.X), math.floor(p.Y), p.SceneID, cuoi, tostring(act), hpPct))
        local cands = {}
        local trPts = (GAutoAdapter._trail and GAutoAdapter._trail.pts) or {}
        local i = table.getn(trPts)
        while i >= 1 do
            local pt = trPts[i]
            if pt.scene == p.SceneID then
                table.insert(cands, { kind = "trail", x = pt.x, y = pt.y })
            end
            i = i - 1
        end
        local pi = math.pi
        for k = 0, 7 do
            local ang = k * pi / 4
            table.insert(cands, { kind = "dir", dx = math.cos(ang), dy = math.sin(ang) })
        end
        u = {
            startX = p.X,
            startY = p.Y,
            scene = p.SceneID,
            cands = cands,
            idx = 1,
            dismountDone = false,
            segStartX = nil,
            segStartY = nil,
            segAt = nil,
            lastCmd = nil,
            targetX = nil,
            targetY = nil,
        }
        GAutoAdapter._unstick = u
    end

    if not u.dismountDone then
        if IsMountedBit() == 1 and GAutoAdapter.Ride then
            local rs = GAutoAdapter.Ride(false, nowMs)
            if rs == "CASTING" then return "UNSTICK_XUONG_NGUA" end
        end
        u.dismountDone = true
    end

    if p.SceneID ~= u.scene or GAutoAdapter.Distance(p.X, p.Y, u.startX, u.startY) >= 8.0 then
        GAutoAdapter.Log(string.format("Thoat ket: OK, da ra (%d,%d)", math.floor(p.X), math.floor(p.Y)))
        GAutoAdapter.ResetStuck()
        GAutoAdapter._noRideUntil = nowMs + 8000
        GAutoAdapter._unstick = nil
        return "UNSTICK_OK"
    end

    if type(AutoRunToTarget) ~= "function" then
        GAutoAdapter.Log("Thoat ket: that bai, nhan vat khong di chuyen duoc")
        GAutoAdapter._unstick = nil
        return "UNSTICK_FAIL"
    end

    local total = table.getn(u.cands)
    if u.segAt ~= nil then
        if nowMs < u.segAt then u.segAt = nowMs end
        local moved = GAutoAdapter.Distance(p.X, p.Y, u.segStartX, u.segStartY)
        if moved >= 1.5 then
            local c = u.cands[u.idx]
            local prevTx, prevTy = u.targetX, u.targetY
            u.segStartX, u.segStartY = p.X, p.Y
            u.segAt = nowMs
            local nextAx, nextAy = nil, nil
            if c and c.kind == "trail" then
                local dist = GAutoAdapter.Distance(p.X, p.Y, c.x, c.y)
                if dist < 3.0 then
                    u.idx = u.idx + 1
                    u.segAt = nil
                else
                    local step = (dist > 4.0) and 4.0 or dist
                    nextAx, nextAy = GAutoAdapter.NormalizeCoords(p.X + (c.x - p.X) / dist * step, p.Y + (c.y - p.Y) / dist * step)
                end
            elseif c and c.kind == "dir" then
                nextAx, nextAy = GAutoAdapter.NormalizeCoords(p.X + c.dx * 4.0, p.Y + c.dy * 4.0)
                if GAutoAdapter.Distance(p.X, p.Y, nextAx, nextAy) < 1.0 then
                    u.idx = u.idx + 1
                    u.segAt = nil
                    nextAx, nextAy = nil, nil
                end
            else
                u.idx = u.idx + 1
                u.segAt = nil
            end
            if u.segAt ~= nil and nextAx and nextAy then
                u.targetX, u.targetY = nextAx, nextAy
                local nearOld = prevTx and prevTy and GAutoAdapter.Distance(p.X, p.Y, prevTx, prevTy) <= 1.5
                if nearOld or not u.lastCmd or nowMs < u.lastCmd or (nowMs - u.lastCmd) >= 1500 then
                    u.lastCmd = nowMs
                    pcall(AutoRunToTarget, u.targetX, u.targetY)
                end
                return "UNSTICK_DANG_THU"
            end
        elseif (nowMs - u.segAt) >= 4500 then
            u.idx = u.idx + 1
            u.segAt = nil
        else
            if not u.lastCmd or nowMs < u.lastCmd or (nowMs - u.lastCmd) >= 1500 then
                u.lastCmd = nowMs
                pcall(AutoRunToTarget, u.targetX, u.targetY)
            end
            return "UNSTICK_DANG_THU"
        end
    end

    while u.idx <= total do
        local c = u.cands[u.idx]
        local ax, ay = nil, nil
        if c.kind == "trail" then
            local dist = GAutoAdapter.Distance(p.X, p.Y, c.x, c.y)
            if dist >= 3.0 then
                local step = (dist > 4.0) and 4.0 or dist
                ax, ay = GAutoAdapter.NormalizeCoords(p.X + (c.x - p.X) / dist * step, p.Y + (c.y - p.Y) / dist * step)
            end
        elseif c.kind == "dir" then
            ax, ay = GAutoAdapter.NormalizeCoords(p.X + c.dx * 4.0, p.Y + c.dy * 4.0)
            if GAutoAdapter.Distance(p.X, p.Y, ax, ay) < 1.0 then ax, ay = nil, nil end
        end
        if ax and ay then
            u.segStartX, u.segStartY = p.X, p.Y
            u.segAt = nowMs
            u.targetX, u.targetY = ax, ay
            u.lastCmd = nowMs
            pcall(AutoRunToTarget, ax, ay)
            return "UNSTICK_DANG_THU"
        end
        u.idx = u.idx + 1
    end

    GAutoAdapter.Log("Thoat ket: that bai, nhan vat khong di chuyen duoc")
    GAutoAdapter._unstick = nil
    return "UNSTICK_FAIL"
end

function GAutoAdapter.ResetStuck()
    local mv = GAutoAdapter._mv
    mv.stuckCount = 0
    mv.ketLogged = nil
    mv.ketAt = nil
    mv.since = nil
    mv.ketPos = nil
    mv.ketRounds = 0
    mv.ketCungLogAt = nil
    mv.diagLogged = nil
    mv.noRideDest = nil
    mv.earlyNpcTry = nil
    mv.earlyNpcAt = nil
    mv.qb10Dest = nil
    mv.qb10K = nil
    mv.qb10KCount = 0
    mv.qb19GiuLogged = nil
end

local function TrackStuck(p, destKey, nowMs)
    local mv = GAutoAdapter._mv
    if mv.destKey ~= destKey then
        mv.destKey = destKey
        mv.since = nowMs
        mv.stuckCount = 0
        mv.lastCmd = nil
        mv.ketLogged = nil
        mv.ketAt = nil
        mv.ketPos = nil
        mv.ketRounds = 0
        mv.ketCungLogAt = nil
        mv.diagLogged = nil
        mv.noRideDest = nil
        mv.earlyNpcTry = nil
        mv.earlyNpcAt = nil
        mv.qb10Dest = nil
        mv.qb10K = nil
        mv.qb10KCount = 0
        mv.qb19GiuLogged = nil
    end
    if mv.ketPos and (mv.scene ~= p.SceneID or GAutoAdapter.Distance(mv.ketPos.x, mv.ketPos.y, p.X, p.Y) >= 3.0) then
        mv.ketPos = nil
        mv.ketRounds = 0
        mv.ketCungLogAt = nil
    end
    if mv.scene ~= p.SceneID or GAutoAdapter.Distance(mv.x, mv.y, p.X, p.Y) > 0.8 then
        if mv.scene ~= p.SceneID and GAutoAdapter._qb10Relearned then
            if mv.scene ~= nil then GAutoAdapter._qb10Relearned[mv.scene] = nil end
            GAutoAdapter._qb10Relearned[p.SceneID] = nil
        end
        mv.x, mv.y, mv.scene = p.X, p.Y, p.SceneID
        mv.since = nowMs
        return false
    end
    if mv.since == nil or nowMs < mv.since then mv.since = nowMs end
    if (nowMs - mv.since) >= GAutoAdapter.Config.StuckTimeoutMs then
        mv.since = nowMs
        mv.stuckCount = mv.stuckCount + 1
        return true
    end
    return false
end

local function IssueRun(x, y, scene, nowMs, force)
    local mv = GAutoAdapter._mv
    -- Không spam lệnh chạy mỗi chu kỳ (làm nhân vật khựng): chỉ gửi lại khi kẹt hoặc sau 3 giây
    if not force and mv.lastCmd and nowMs >= mv.lastCmd and (nowMs - mv.lastCmd) < 3000 then return true end
    mv.lastCmd = nowMs
    if GAutoAdapter.Config.UseRunFast and KL3DUI and KL3DUI.UseRunFastSkill then
        pcall(KL3DUI.UseRunFastSkill, nowMs)
    end
    if type(AutoRunToTarget) == "function" then
        -- Ở map phụ bản / thành bang (không nằm trong bản đồ thế giới KLMapGraph.Known hoặc SceneScale > 1),
        -- AutoRunToTarget 3 tham số thường bị game bỏ qua => dùng 2 tham số ngay khi chạy cùng map.
        local isSame = KL3DUI and KL3DUI.GetScene and KL3DUI.GetScene() == scene
        local rx, ry = tonumber(x) or 0, tonumber(y) or 0
        if not isSame and rx <= 0 and ry <= 0 then
            return false
        end
        local isInst = isSame and ((KL3DUI.IsInstScene and KL3DUI.IsInstScene(scene)) or (KL3DUI.SceneScale and KL3DUI.SceneScale(scene) > 1) or (KLMapGraph and KLMapGraph.Known and not KLMapGraph.Known[scene]))
        if isInst then
            return pcall(AutoRunToTarget, x, y)
        end
        return pcall(AutoRunToTarget, x, y, scene)
    end
    return false
end

--- Lên ngựa trước khi chạy xa (iAuto Class106.method_324: xa hơn ngưỡng / khác bản đồ mà chưa cưỡi thì
--- gọi thú cưỡi rồi THOÁT, không ra lệnh chạy lúc đang niệm). Bật bằng GAutoAdapter.Config.RideDist > 0
--- (KL3DAuto.Step đặt theo module: Q bang + Khai khoáng dùng ô "Ngựa khi xa", Thương nhân = 0).
GAutoAdapter._noRideUntil = nil
local function RideFirst(far, nowMs)
    if GAutoAdapter._noRideUntil then
        local untilMs = GAutoAdapter._noRideUntil
        nowMs = tonumber(nowMs) or 0
        if nowMs < untilMs and (untilMs - nowMs) <= 60000 then
            return false
        end
        GAutoAdapter._noRideUntil = nil
    end
    local d = tonumber(GAutoAdapter.Config.RideDist) or 0
    if d <= 0 or not far or not GAutoAdapter.Ride then return false end
    return GAutoAdapter.Ride(true, nowMs) == "CASTING"
end

--- Điểm đi vòng khi kẹt (iAuto có bảng điểm sửa "Settings/Point" + điểm trung gian theo map): lệch 6 ô
--- vuông góc với hướng đi, lần chẵn lệch trái, lần lẻ lệch phải.
local function Detour(px, py, tx, ty, n)
    local dx, dy = tx - px, ty - py
    local len = math.sqrt(dx * dx + dy * dy)
    if len < 0.5 then return tx, ty end
    -- Lần 1: đi từng đoạn 15 ô thẳng về đích (06/12 log: Thiên Sơn (150,200) -> (90,120) đứng yên, đường tìm của game
    -- có thể không tìm được đích xa); lần 2-3: lệch trái/phải
    if n == 1 then
        if len <= 15 then return tx, ty end
        return px + dx / len * 15, py + dy / len * 15
    end
    local side = (math.mod(n, 2) == 0) and 1 or -1
    -- 08/12: điểm lệch kẹp trong biên map (không gửi lệnh chạy ra ngoài map)
    return GAutoAdapter.NormalizeCoords(px + dx / len * 4 - dy / len * 6 * side, py + dy / len * 4 + dx / len * 6 * side)
end

-- ---------------------------------------------------------------------------
-- Mục 3B (09/12): Bảng điểm sửa kẹt (kiểu Settings/Point của iAuto) + tự học toạ độ cổng thật qua KL3D_ListTransports.
--   * POINT_OVERRIDES[sceneId] = { { x = ..., y = ..., r = 4, toX = ..., toY = ..., note = "..." }, ... }
--   * SnapTransport: khi tới gần cổng (<= 25 ô) hoặc kẹt tại cổng, dò CTripperObject_Transport thật từ Core
--     trong bán kính 18 ô để chỉnh chính xác (gx, gy) và nhớ theo khóa "from>to" trong phiên chạy.
-- ---------------------------------------------------------------------------
GAutoAdapter.POINT_OVERRIDES = GAutoAdapter.POINT_OVERRIDES or {}
GAutoAdapter._tpCache = GAutoAdapter._tpCache or { scene = -1, at = -999999, list = {} }
GAutoAdapter._learnedGates = GAutoAdapter._learnedGates or {}
GAutoAdapter._ovLogged = GAutoAdapter._ovLogged or {}

function GAutoAdapter.ResolvePointOverride(sceneId, x, y)
    local list = GAutoAdapter.POINT_OVERRIDES[sceneId]
    if not list then return x, y, nil end
    for _, e in ipairs(list) do
        if GAutoAdapter.Distance(x, y, e.x, e.y) <= (e.r or 4) then
            local k = tostring(sceneId) .. ":" .. math.floor(x) .. "," .. math.floor(y)
            if not GAutoAdapter._ovLogged[k] then
                GAutoAdapter._ovLogged[k] = true
                GAutoAdapter.Log(string.format("Diem sua ket map %d: (%d,%d) -> (%d,%d)%s",
                    sceneId, math.floor(x), math.floor(y), math.floor(e.toX), math.floor(e.toY),
                    (e.note and e.note ~= "") and (" (" .. e.note .. ")") or ""))
            end
            return e.toX, e.toY, e
        end
    end
    return x, y, nil
end

function GAutoAdapter.ListTransports(sceneId, nowMs)
    local tc = GAutoAdapter._tpCache
    if tc.scene == sceneId and nowMs >= tc.at and (nowMs - tc.at) < 10000 then
        return tc.list
    end
    local out = {}
    if type(KL3D_ListTransports) == "function" then
        local ok, raw = pcall(KL3D_ListTransports)
        if ok and type(raw) == "string" and raw ~= "" then
            local pos = 1
            local n = string.len(raw)
            while pos <= n do
                local sep = string.find(raw, ";", pos, true)
                local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
                pos = sep and (sep + 1) or (n + 1)
                local _, _, sid, sx, sy = string.find(seg, "^(%-?%d+),([%-%d%.]+),([%-%d%.]+)$")
                if sid then
                    table.insert(out, { sid = tonumber(sid), x = tonumber(sx) or 0, y = tonumber(sy) or 0 })
                end
            end
        end
    end
    tc.scene = sceneId
    tc.at = nowMs
    tc.list = out
    return out
end

function GAutoAdapter.SnapTransport(sceneId, toSceneId, gx, gy, maxDist, nowMs)
    local hk = tostring(sceneId) .. ">" .. tostring(toSceneId)
    local cached = GAutoAdapter._learnedGates[hk]
    if cached then return cached.x, cached.y end
    local list = GAutoAdapter.ListTransports(sceneId, nowMs)
    local best, bd = nil, tonumber(maxDist) or 18
    for _, t in ipairs(list) do
        local d = GAutoAdapter.Distance(gx, gy, t.x, t.y)
        if d < bd then bd = d best = t end
    end
    if best and bd > 1.0 then
        GAutoAdapter._learnedGates[hk] = { x = best.x, y = best.y }
        GAutoAdapter.Log(string.format("Hoc toa do cong that map %d->%s: (%d,%d) -> (%.1f,%.1f) [sid=%d]",
            sceneId, tostring(toSceneId), math.floor(gx), math.floor(gy), best.x, best.y, best.sid))
        return best.x, best.y
    end
    return gx, gy
end

local function rkNoPath(a, b) return tostring(a) .. ">" .. tostring(b) end

-- LOG-02: trả chuỗi vị trí thật từ Core dạng "(x,y)" hoặc "khong_doc"
function GAutoAdapter.CoreText()
    if type(KL3D_SelfPos) ~= "function" then return "khong_doc" end
    local ok, raw = pcall(KL3D_SelfPos)
    if not ok or type(raw) ~= "string" or raw == "" then return "khong_doc" end
    local _, _, sx, sy = string.find(raw, "^([%-%d%.]+)|([%-%d%.]+)$")
    local cx, cy = tonumber(sx), tonumber(sy)
    if not cx or not cy or (cx == 0 and cy == 0) then return "khong_doc" end
    return string.format("(%.1f,%.1f)", cx, cy)
end

-- QB-19: đối chiếu vị trí đang đọc với vị trí thật từ Core (KL3D_SelfPos).
-- Trả về: "KHONG_DOC" | "KHOP", nil, cx, cy | "KHONG_RO", nil, cx, cy, thoX, thoY | "LECH", heSoMoi, cx, cy, thoX, thoY
function GAutoAdapter.SoViTriCore(p)
    if not p or type(KL3D_SelfPos) ~= "function" then return "KHONG_DOC" end
    local ok, raw = pcall(KL3D_SelfPos)
    if not ok or type(raw) ~= "string" or raw == "" then return "KHONG_DOC" end
    local _, _, sx, sy = string.find(raw, "^([%-%d%.]+)|([%-%d%.]+)$")
    local cx, cy = tonumber(sx), tonumber(sy)
    if not cx or not cy or (cx == 0 and cy == 0) then return "KHONG_DOC" end
    if GAutoAdapter.Distance(p.X, p.Y, cx, cy) <= 1.5 then
        return "KHOP", nil, cx, cy
    end
    if not (Player and type(Player.GetPos) == "function") then
        return "KHONG_RO", nil, cx, cy
    end
    local okP, rawA, rawB = pcall(function() return Player:GetPos() end)
    if not okP then
        return "KHONG_RO", nil, cx, cy
    end
    local a, b = tonumber(rawA), tonumber(rawB)
    if not a or not b then
        return "KHONG_RO", nil, cx, cy
    end
    local cs = (KL3DUI and tonumber(KL3DUI.COORD_SCALE)) or 1.6
    if cs <= 0 then cs = 1.6 end
    local thoX, thoY = a / cs, b / cs
    local useX = (cx >= 5)
    local useY = (cy >= 5)
    if not useX and not useY then
        return "KHONG_RO", nil, cx, cy, thoX, thoY
    end
    local fx = useX and (thoX / cx) or nil
    local fy = useY and (thoY / cy) or nil
    local avg
    if useX and useY then
        avg = (fx + fy) / 2
        if avg <= 0 or math.abs(fx - fy) > 0.10 * avg then
            return "KHONG_RO", nil, cx, cy, thoX, thoY
        end
    else
        avg = useX and fx or fy
    end
    if not avg or avg <= 0 then
        return "KHONG_RO", nil, cx, cy, thoX, thoY
    end
    local heSoMoi = avg
    local mocList = { 1, 1.66, 2.5, 5, 8 }
    for _, moc in ipairs(mocList) do
        if math.abs(avg - moc) <= 0.05 * moc then
            heSoMoi = moc
            break
        end
    end
    if heSoMoi < 0.95 then
        return "KHONG_RO", nil, cx, cy, thoX, thoY
    end
    local curScale = (KL3DUI and KL3DUI.SceneScale and KL3DUI.SceneScale(p.SceneID)) or 1
    if curScale > 0 and math.abs(heSoMoi - curScale) < 0.02 * curScale then
        return "KHONG_RO", nil, cx, cy, thoX, thoY
    end
    return "LECH", heSoMoi, cx, cy, thoX, thoY
end

local function LogCoreKeepOnce(mv, destKey, p, nx, ny, cx, cy)
    if mv.qb19GiuLogged ~= destKey then
        mv.qb19GiuLogged = destKey
        local curF = (KL3DUI and KL3DUI.SceneScale and KL3DUI.SceneScale(p.SceneID)) or 1
        GAutoAdapter.Log(string.format("QB-19 giu he so map %d = %.2f: vi tri khop Core (%.1f,%.1f), dich (%d,%d) khong toi duoc",
            p.SceneID, tonumber(curF) or 1, tonumber(cx) or 0, tonumber(cy) or 0, math.floor(nx), math.floor(ny)))
    end
end

local function ApplyCoreScale(p, heSoMoi, cx, cy, thoX, thoY)
    local fOld = (KL3DUI and KL3DUI.SceneScale and KL3DUI.SceneScale(p.SceneID)) or 1
    local wasLocked = (KL3DUI and KL3DUI.IsSceneScaleLocked and KL3DUI.IsSceneScaleLocked(p.SceneID)) and true or false
    if KL3DUI and KL3DUI.SetSceneScale then
        KL3DUI.SetSceneScale(p.SceneID, heSoMoi)
    elseif KL3DUI and KL3DUI.SCENE_SCALE then
        KL3DUI.SCENE_SCALE[p.SceneID] = heSoMoi
    end
    if wasLocked and KL3DUI and KL3DUI.LockSceneScale then
        KL3DUI.LockSceneScale(p.SceneID)
    end
    GAutoAdapter._ketMapCount = 0
    GAutoAdapter.ResetStuck()
    GAutoAdapter.Log(string.format("QB-19 he so map %d lay tu Core: %.2f -> %.2f (tho %.1f,%.1f / Core %.1f,%.1f)",
        p.SceneID, tonumber(fOld) or 1, tonumber(heSoMoi) or 1,
        tonumber(thoX) or 0, tonumber(thoY) or 0, tonumber(cx) or 0, tonumber(cy) or 0))
    if wasLocked and GAutoAdapter and GAutoAdapter.LogLoi then
        GAutoAdapter.LogLoi("QB_KET_PB", string.format(
            "Doi he so map %d: %.2f -> %.2f, Core=(%.1f,%.1f), tho=(%.1f,%.1f)",
            tonumber(p.SceneID) or -1, tonumber(fOld) or 1, tonumber(heSoMoi) or 1,
            tonumber(cx) or 0, tonumber(cy) or 0, tonumber(thoX) or 0, tonumber(thoY) or 0))
    end
end

--- Di chuyển tới (targetX, targetY) trên bản đồ targetSceneId. Gọi lặp lại mỗi chu kỳ.
--- tol: khoảng cách coi là đã tới (mặc định MoveTolerance = 2). Tuần tra / chạm bọc dùng 5-6 như GAutoFree.
--- Trả về: ok, trạng thái ("ARRIVED" | "MOVING" | "LEN_NGUA" | "GATE" | "STUCK" | "DI_VONG" | "NO_PATH" | ...)
--- Kẹt (đứng yên 4,5 s): lần 1 gửi lại lệnh; lần 2-3 đi vòng 1 điểm lệch; từ lần 4 trên đường cổng dữ liệu
--- thì nhờ auto-path liên map của game (iAuto AutoRunToTargetEx(x,y,scene)). Mỗi lần kẹt ghi log.
local function DiToi(targetX, targetY, targetSceneId, nowMs, tol, npcName)
    nowMs = tonumber(nowMs) or 0
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then return false, "NOT_IN_GAME" end
    if GAutoAdapter._OnGateSceneTick then GAutoAdapter._OnGateSceneTick(p.SceneID, nowMs) end
    GAutoAdapter.TrailRecord(nowMs)
    if type(AutoRunToTarget) ~= "function" then return false, "NO_AUTORUN_API" end
    local destScene = tonumber(targetSceneId) or p.SceneID
    if destScene < 0 then destScene = p.SceneID end
    local nx, ny = tonumber(targetX) or 0, tonumber(targetY) or 0
    if p.SceneID == destScene then
        nx, ny = GAutoAdapter.ResolvePointOverride(destScene, nx, ny)
        nx, ny = GAutoAdapter.NormalizeCoords(nx, ny)
    end
    local destKey = destScene .. ":" .. math.floor(nx) .. ":" .. math.floor(ny)
    local mv = GAutoAdapter._mv
    local rideDist = tonumber(GAutoAdapter.Config.RideDist) or 0
    if mv.noRideDest == destKey then rideDist = 0 end

    if p.SceneID == destScene then
        local d = GAutoAdapter.Distance(p.X, p.Y, nx, ny)
        if d <= (tonumber(tol) or GAutoAdapter.Config.MoveTolerance) then
            GAutoAdapter._mv.destKey = ""
            GAutoAdapter.ResetStuck()
            return true, "ARRIVED"
        end
        -- B2: đang chờ hộp thoại mở sau khi thử nói chuyện NPC lúc kẹt lần 1
        if mv.earlyNpcAt then
            if nowMs < mv.earlyNpcAt then mv.earlyNpcAt = nowMs end
            if KL3DUI and KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen() then
                mv.earlyNpcAt = nil
                local msg = "Đứng gần NPC (theo game) dù toạ độ đọc lệch, nói chuyện luôn"
                GAutoAdapter.Log((KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame(msg) or msg)
                GAutoAdapter.ResetStuck()
                return true, "ARRIVED"
            end
            if (nowMs - mv.earlyNpcAt) < 3000 then
                return true, "CHO_NPC_GAN"
            end
            mv.earlyNpcAt = nil
        end
        if RideFirst(rideDist > 0 and d > rideDist, nowMs) then return true, "LEN_NGUA" end
        local stuck = TrackStuck(p, destKey, nowMs)
        -- B2: khi kẹt lần đầu (stuckCount == 1) và có tên NPC đích, thử nói chuyện luôn (game tự kiểm khoảng cách)
        if stuck and mv.stuckCount == 1 and npcName and npcName ~= "" and mv.earlyNpcTry ~= destKey
           and KL3DUI and KL3DUI.NpcFind and KL3DUI.NpcTalk then
            mv.earlyNpcTry = destKey
            local npcNear = KL3DUI.NpcFind(npcName, nx, ny, 6)
            if npcNear then
                local okt, why = KL3DUI.NpcTalk(npcNear, nowMs, "early_stuck")
                if okt or (KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen()) then
                    local msg = "Đứng gần NPC (theo game) dù toạ độ đọc lệch, nói chuyện luôn"
                    GAutoAdapter.Log((KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame(msg) or msg)
                    GAutoAdapter.ResetStuck()
                    return true, "ARRIVED"
                elseif why == "OK" then
                    mv.earlyNpcAt = nowMs
                    return true, "CHO_NPC_GAN"
                end
            end
        end
        local maxStuck = tonumber(GAutoAdapter.Config.MaxStuck) or 0
        if maxStuck > 0 and mv.stuckCount >= maxStuck then
            if mv.ketAt and nowMs < mv.ketAt then mv.ketAt = nowMs end
            if mv.ketLogged ~= destKey then
                mv.ketLogged = destKey
                mv.ketAt = nowMs
                if mv.ketPos and GAutoAdapter.Distance(mv.ketPos.x, mv.ketPos.y, p.X, p.Y) < 3.0 then
                    mv.ketRounds = (mv.ketRounds or 0) + 1
                else
                    mv.ketPos = { x = p.X, y = p.Y }
                    mv.ketRounds = 1
                end
                GAutoAdapter.Log(string.format("Ket han tai (%d,%d) map %d -> dich (%d,%d) sau %d lan (vong %d), dung di vong.",
                    math.floor(p.X), math.floor(p.Y), p.SceneID, math.floor(nx), math.floor(ny), mv.stuckCount, mv.ketRounds))
                if KL3DUI and KL3DUI.IsSceneScaleLocked and KL3DUI.IsSceneScaleLocked(p.SceneID) and GAutoAdapter and GAutoAdapter.LogLoi then
                    local scF = (KL3DUI.SceneScale and KL3DUI.SceneScale(p.SceneID)) or 1
                    local coreTxt = GAutoAdapter.CoreText and GAutoAdapter.CoreText() or "khong_doc"
                    GAutoAdapter.LogLoi("QB_KET_PB", string.format(
                        "Ket han map %d tai (%d,%d) -> dich (%d,%d) sau %d lan (vong %d), he_so=%.2f, Core=%s",
                        tonumber(p.SceneID) or -1, math.floor(tonumber(p.X) or 0), math.floor(tonumber(p.Y) or 0),
                        math.floor(tonumber(nx) or 0), math.floor(tonumber(ny) or 0),
                        tonumber(mv.stuckCount) or 0, tonumber(mv.ketRounds) or 0,
                        tonumber(scF) or 1, tostring(coreTxt)))
                end
                -- B1 + SPEC_KET_CUNG_CUNG_MAP #2: log chẩn đoán 1 lần cho đích này
                if mv.diagLogged ~= destKey then
                    mv.diagLogged = destKey
                    local rawX, rawY = -1, -1
                    pcall(function()
                        if Player and Player.GetPos then
                            local a, b = Player:GetPos()
                            rawX, rawY = tonumber(a) or -1, tonumber(b) or -1
                        end
                    end)
                    local scVal, scSrc = 1, "mac_dinh"
                    if KL3DUI and KL3DUI.SceneScaleInfo then
                        scVal, scSrc = KL3DUI.SceneScaleInfo(p.SceneID)
                    elseif KL3DUI and KL3DUI.SceneScale then
                        scVal = KL3DUI.SceneScale(p.SceneID)
                    end
                    local npcInfo = ""
                    if npcName and npcName ~= "" and KL3DUI and KL3DUI.NpcFind then
                        local fn = KL3DUI.NpcFind(npcName, nx, ny, 6)
                        if fn then
                            npcInfo = string.format(", NpcFind=thay(%.1f,%.1f,sid=%s)", tonumber(fn.x) or 0, tonumber(fn.y) or 0, tostring(fn.sid or "?"))
                        else
                            npcInfo = ", NpcFind=khong_thay"
                        end
                    end
                    local sw, sh = -1, -1
                    if type(GetSceneSize) == "function" then
                        local okS, w, h = SafeCall(GetSceneSize)
                        if okS then sw, sh = tonumber(w) or -1, tonumber(h) or -1 end
                    end
                    local nearInfo = ""
                    if KL3DUI and KL3DUI.ListNpcs then
                        local near = {}
                        for _, n in ipairs(KL3DUI.ListNpcs()) do
                            if n.name and n.name ~= "" then
                                table.insert(near, string.format("%s(%.0f,%.0f)", tostring(n.name), tonumber(n.x) or 0, tonumber(n.y) or 0))
                                if table.getn(near) >= 8 then break end
                            end
                        end
                        if table.getn(near) > 0 then
                            nearInfo = ", near=[" .. table.concat(near, "; ") .. "]"
                        end
                    end
                    GAutoAdapter.Log(string.format("Chan doan KET_HAN map %d: rawPos=(%.1f,%.1f), size=(%d,%d), scale=%.3f(%s), act=%s, cuoi=%d%s%s",
                        p.SceneID, rawX, rawY, sw, sh, tonumber(scVal) or 1, tostring(scSrc),
                        tostring(ReadActionState()), IsMountedBit(), npcInfo, nearInfo))
                end
                -- B3: hệ số tự học sai thì bỏ sau 2 lần KET_HAN liên tiếp ở cùng map
                if GAutoAdapter._ketMapId == p.SceneID then
                    GAutoAdapter._ketMapCount = (GAutoAdapter._ketMapCount or 0) + 1
                else
                    GAutoAdapter._ketMapId = p.SceneID
                    GAutoAdapter._ketMapCount = 1
                end
                if GAutoAdapter._ketMapCount >= 2 and KL3DUI and KL3DUI.SCENE_SCALE_LEARNED and KL3DUI.SCENE_SCALE_LEARNED[p.SceneID] then
                    local kq, heSoMoi, cx, cy, thoX, thoY = GAutoAdapter.SoViTriCore(p)
                    if kq == "LECH" then
                        ApplyCoreScale(p, heSoMoi, cx, cy, thoX, thoY)
                        return true, "HOC_TOA_DO"
                    elseif kq == "KHOP" then
                        LogCoreKeepOnce(mv, destKey, p, nx, ny, cx, cy)
                    elseif kq == "KHONG_DOC" then
                        local oldF = KL3DUI.SCENE_SCALE_LEARNED[p.SceneID]
                        if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(p.SceneID) else KL3DUI.SCENE_SCALE_LEARNED[p.SceneID] = nil end
                        GAutoAdapter._ketMapCount = 0
                        mv.ketRounds = 0
                        mv.ketPos = nil
                        mv.stuckCount = 0
                        mv.ketLogged = nil
                        mv.ketAt = nil
                        mv.since = nowMs
                        GAutoAdapter.Log(string.format("Bo he so toa do tu hoc %.3f cua map %d do KET_HAN 2 lan lien tiep, thu lai voi 1.0.", tonumber(oldF) or 1, p.SceneID))
                        return true, "BO_HE_SO_HOC"
                    end
                end
                -- SPEC_KET_CUNG_CUNG_MAP #2: vòng KET_HAN đầu tiên -> xuống ngựa và cấm lên ngựa lại cho đích này
                if mv.ketRounds == 1 then
                    mv.noRideDest = destKey
                    if IsMountedBit() == 1 and GAutoAdapter.Ride then
                        GAutoAdapter.Ride(false, nowMs)
                    end
                end
            end
            -- SPEC_KET_CUNG_CUNG_MAP #1: từ vòng 2 trở đi đứng nguyên chỗ (<3 ô) => KET_CUNG, không thử lại nữa
            if (mv.ketRounds or 0) >= 2 then
                if not mv.ketCungLogAt or nowMs < mv.ketCungLogAt or (nowMs - mv.ketCungLogAt) >= 60000 then
                    mv.ketCungLogAt = nowMs
                    local msgKC = string.format("Nhân vật kẹt cứng tại (%d,%d) map %d (act=%s, cưỡi=%d), đã thử 24 cách. Hãy kéo ra bằng tay hoặc thoát vào lại.",
                        math.floor(p.X), math.floor(p.Y), p.SceneID, tostring(ReadActionState()), IsMountedBit())
                    GAutoAdapter.Log((KL3DUI and KL3DUI.ToGame) and KL3DUI.ToGame(msgKC) or msgKC)
                end
                return false, "KET_CUNG"
            end
            if mv.ketAt and (nowMs - mv.ketAt) >= 30000 then
                mv.stuckCount = 0
                mv.ketLogged = nil
                mv.ketAt = nil
                mv.since = nowMs
            else
                return false, "KET_HAN"
            end
        end
        if stuck then
            GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d -> dich (%d,%d), lan %d act=%s cuoi=%d",
                math.floor(p.X), math.floor(p.Y), p.SceneID, math.floor(nx), math.floor(ny), mv.stuckCount,
                tostring(ReadActionState()), IsMountedBit()))
            -- 06/12 23:00 log: thành bang 295 kẹt ở (166,91) -> (100,55) 74 lần, đi vòng lần 1-3 cũng đứng yên =>
            -- lệnh không có tác dụng chứ không phải vướng địa hình. Thành bang (map phụ bản) có thể không nằm trong dữ
            -- liệu tìm đường liên map của game, nên gọi AutoRunToTarget(x, y, scene) thì game bỏ qua. Nay xoay vòng
            -- 6 cách: (1) AutoRunToTarget 2 tham số (cùng map), (2) đoạn 15 ô 2 tham số, (3) đoạn 15 ô có scene,
            -- (4) chữ L qua (đích x, đang y), (5) chữ L qua (đang x, đích y), (6) lùi 10 ô rồi đi lại. Ghi kết quả gọi.
            -- QB-19: đối chiếu vị trí với Core khi stuckCount >= 2 (không gọi mỗi tick, bỏ qua khi UsingCorePos)
            local coreRes = "KHONG_DOC"
            if mv.stuckCount >= 2 and not (KL3DUI and KL3DUI.UsingCorePos and KL3DUI.UsingCorePos(p.SceneID)) then
                local kq, heSoMoi, cx, cy, thoX, thoY = GAutoAdapter.SoViTriCore(p)
                coreRes = kq
                if kq == "LECH" then
                    ApplyCoreScale(p, heSoMoi, cx, cy, thoX, thoY)
                    return true, "HOC_TOA_DO"
                elseif kq == "KHOP" then
                    LogCoreKeepOnce(mv, destKey, p, nx, ny, cx, cy)
                    mv.qb10Dest = nil
                    mv.qb10K = nil
                    mv.qb10KCount = 0
                elseif kq == "KHONG_RO" then
                    mv.qb10Dest = nil
                    mv.qb10K = nil
                    mv.qb10KCount = 0
                end
            end
            -- QB-10 (4.3): lưới an toàn khi scene đã khoá hệ số nhưng kẹt >= 3 lần liên tiếp cùng đích với tỉ lệ ổn định
            if coreRes == "KHONG_DOC" and nx > 5 and ny > 5 and KL3DUI and KL3DUI.SceneScale
               and KL3DUI.IsSceneScaleLocked and KL3DUI.IsSceneScaleLocked(p.SceneID)
               and not (KL3DUI.UsingCorePos and KL3DUI.UsingCorePos(p.SceneID)) then
                GAutoAdapter._qb10Relearned = GAutoAdapter._qb10Relearned or {}
                if not GAutoAdapter._qb10Relearned[p.SceneID] then
                    local rx, ry = p.X / nx, p.Y / ny
                    local kRatio = (rx + ry) / 2
                    if math.abs(rx - kRatio) <= 0.05 and math.abs(ry - kRatio) <= 0.05 and (kRatio < 0.9 or kRatio > 1.1) then
                        if mv.qb10Dest == destKey and mv.qb10K and math.abs(kRatio - mv.qb10K) <= 0.05 then
                            mv.qb10K = kRatio
                            mv.qb10KCount = (mv.qb10KCount or 0) + 1
                        else
                            mv.qb10Dest = destKey
                            mv.qb10K = kRatio
                            mv.qb10KCount = 1
                        end
                        if mv.qb10KCount >= 3 then
                            local fOld = KL3DUI.SceneScale(p.SceneID)
                            local fNew = fOld * kRatio
                            if fNew >= 0.95 then
                                if fNew <= 1.05 then fNew = 1 end
                                GAutoAdapter._qb10Relearned[p.SceneID] = true
                                if GAutoAdapter._scaleLockLogged then GAutoAdapter._scaleLockLogged[p.SceneID] = nil end
                                if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(p.SceneID) end
                                if KL3DUI.SetSceneScale then KL3DUI.SetSceneScale(p.SceneID, fNew) else KL3DUI.SCENE_SCALE[p.SceneID] = fNew end
                                if KL3DUI.LockSceneScale then KL3DUI.LockSceneScale(p.SceneID) end
                                GAutoAdapter.ResetStuck()
                                GAutoAdapter.Log(string.format("QB-10 mo khoa hoc lai he so map %d: %.2f -> %.2f (ti le %.2f)",
                                    p.SceneID, fOld, fNew, kRatio))
                                if GAutoAdapter and GAutoAdapter.LogLoi then
                                    GAutoAdapter.LogLoi("QB_KET_PB", string.format(
                                        "Doi he so map %d: %.2f -> %.2f (ti le %.2f), Core khong doc duoc, doc=(%.1f,%.1f), dich=(%d,%d)",
                                        tonumber(p.SceneID) or -1, tonumber(fOld) or 1, tonumber(fNew) or 1, tonumber(kRatio) or 1,
                                        tonumber(p.X) or 0, tonumber(p.Y) or 0, math.floor(tonumber(nx) or 0), math.floor(tonumber(ny) or 0)))
                                end
                                return true, "HOC_TOA_DO"
                            end
                        end
                    else
                        mv.qb10Dest = nil
                        mv.qb10K = nil
                        mv.qb10KCount = 0
                    end
                end
            end
            -- Tự học hệ số toạ độ của map (06/12 23:03: thành bang đứng đúng NPC mà vị trí đọc = đích x 1.66): kẹt lần 2+
            -- mà vị trí/đích cùng một tỉ lệ (lệch < 3%) trong khoảng 1.15-3 hoặc 0.33-0.87 => nhân vào hệ số scene.
            if coreRes == "KHONG_DOC" and mv.stuckCount >= 2 and nx > 5 and ny > 5 and KL3DUI and KL3DUI.SCENE_SCALE and KL3DUI.SceneScale
               and not (KL3DUI.UsingCorePos and KL3DUI.UsingCorePos(p.SceneID)) then
                local rx, ry = p.X / nx, p.Y / ny
                local avg = (rx + ry) / 2
                if math.abs(rx - ry) < 0.03 * avg and ((avg > 1.15 and avg < 8) or (avg > 0.12 and avg < 0.87)) then
                    local f = KL3DUI.SceneScale(p.SceneID) * avg
                    if f >= 0.95 then
                        if KL3DUI.IsSceneScaleLocked and KL3DUI.IsSceneScaleLocked(p.SceneID) then
                            GAutoAdapter._scaleLockLogged = GAutoAdapter._scaleLockLogged or {}
                            if not GAutoAdapter._scaleLockLogged[p.SceneID] then
                                GAutoAdapter._scaleLockLogged[p.SceneID] = true
                                GAutoAdapter.Log(string.format("Khong hoc he so map %d: da khoa (pho ban)", p.SceneID))
                            end
                        else
                            if f <= 1.05 then f = 1 end
                            if KL3DUI.SetSceneScale then KL3DUI.SetSceneScale(p.SceneID, f) else KL3DUI.SCENE_SCALE[p.SceneID] = f end
                            GAutoAdapter.Log(string.format("Hoc he so toa do map %d = %.3f (vi tri doc (%d,%d) / dich (%d,%d))",
                                p.SceneID, f, math.floor(p.X), math.floor(p.Y), math.floor(nx), math.floor(ny)))
                            mv.stuckCount = 0
                            return true, "HOC_TOA_DO"
                        end
                    end
                end
            end
            local k = math.mod(mv.stuckCount - 1, 6) + 1
            local ax, ay, withScene = nx, ny, false
            if k == 2 or k == 3 then ax, ay = Detour(p.X, p.Y, nx, ny, 1) withScene = (k == 3)
            elseif k == 4 then ax, ay = nx, p.Y
            elseif k == 5 then ax, ay = p.X, ny
            elseif k == 6 then
                local dx, dy = nx - p.X, ny - p.Y
                local len = math.sqrt(dx * dx + dy * dy)
                if len > 0.5 then ax, ay = p.X - dx / len * 10, p.Y - dy / len * 10 end
            end
            -- 08/12: kẹp trong biên map (GetSceneSize). Log 06/12 23:56 ở Công địa (map 64 ô) gọi AutoRunToTarget(155,26),
            -- (143,120)... ngoài map => nghi làm game crash (bộ tìm đường PathLib lưới 8x8 của Công địa).
            ax, ay = GAutoAdapter.NormalizeCoords(ax, ay)
            mv.lastCmd = nowMs
            local okc, err
            if withScene then okc, err = pcall(AutoRunToTarget, ax, ay, destScene)
            else okc, err = pcall(AutoRunToTarget, ax, ay) end
            local dlg = KL3DUI and KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen()
            GAutoAdapter.Log(string.format("  thu cach %d: AutoRunToTarget(%d,%d%s) => %s%s", k, math.floor(ax), math.floor(ay),
                withScene and ("," .. destScene) or "", okc and "ok" or ("loi " .. tostring(err)), dlg and " (hop hoi thoai dang mo)" or ""))
            if dlg and KL3DUI.NpcClose and mv.stuckCount >= 2 then pcall(KL3DUI.NpcClose) end
            mv.sameMap2 = (k == 1) and destKey or mv.sameMap2
            return true, "DI_VONG"
        end
        -- đã từng thấy AutoRunToTarget 2 tham số giúp đi được ở map này => giữ cách đó cho đích này
        if mv.sameMap2 == destKey then
            if not (mv.lastCmd and nowMs >= mv.lastCmd and (nowMs - mv.lastCmd) < 3000) then
                mv.lastCmd = nowMs
                pcall(AutoRunToTarget, nx, ny)
            end
            return true, "MOVING"
        end
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, stuck and "STUCK" or "MOVING"
    end

    -- Ghi log mỗi lần đổi map trên đường đi (để biết nhân vật đi qua những map nào)
    if mv.lastScene ~= p.SceneID then
        if mv.lastScene then
            GAutoAdapter.Log(string.format("Doi map: %s -> %s (dich map %d)", tostring(mv.lastScene), tostring(p.SceneID), destScene))
            -- FIX-22.1b: chỉ cảnh báo khi expectScene khớp đúng chặng vừa đi (không sót từ lộ trình trước)
            if mv.expectScene and mv.expectScene ~= p.SceneID
               and mv.expectFrom == mv.lastScene
               and mv.expectDest == destScene
               and mv.expectAt and nowMs >= mv.expectAt and (nowMs - mv.expectAt) < 60000
               and p.SceneID ~= destScene then
                GAutoAdapter.Log(string.format("Canh bao: qua cong mong sang map %s nhung dang o map %s, tim lai duong.", tostring(mv.expectScene), tostring(p.SceneID)))
            end
        end
        mv.lastScene = p.SceneID
        mv.expectScene = nil
        mv.expectFrom = nil
        mv.expectDest = nil
        mv.expectAt = nil
        mv.hopKey = nil
        GAutoAdapter.OnSceneChanged(p.SceneID)
    end
    -- Module đặt móc rời map đặc biệt (Q bang: đang ở thành bang thì ra qua NPC trước, sơ đồ không có thành bang)
    if type(GAutoAdapter.LeaveScene) == "function" then
        local okL, sL = pcall(GAutoAdapter.LeaveScene, p, destScene, nowMs)
        if okL and sL then return true, sL end
        if not okL then GAutoAdapter.Log("LeaveScene loi: " .. tostring(sL)) end
    end
    local path = GAutoAdapter.FindPathBetweenMaps(p.SceneID, destScene)
    -- Phù dịch chuyển hợp đích: dùng trước khi gọi ngựa / đi bộ
    -- local phu = GAutoAdapter.TryPhu(p, destScene, path, nowMs) -- PHU-01 45m
    local phu = GAutoAdapter.TryPhu(p, destScene, path, nowMs, nx, ny)
    if phu then return true, phu end
    -- bo theo XP-01 45k, thay bang XA_PHU_LINES
    -- -- Xa phu (tuỳ chọn): đang ở thành chính, đường còn xa (>= 3 bước) mà chưa biết xa phu thành này đi đâu => đọc 1 lần
    -- if GAutoAdapter.Config.UseXaPhu and GAutoAdapter.DichTramAllowed() and GAutoAdapter.XA_PHU[p.SceneID]
    --    and not GAutoAdapter._xp.learned[p.SceneID] and (not path or table.getn(path) >= 3) then
    --     local xs = GAutoAdapter.LearnXaPhu(p, nowMs)
    --     if xs then return true, xs end
    --     path = GAutoAdapter.FindPathBetweenMaps(p.SceneID, destScene)
    -- end
    -- Đang thử đường của game (lộ trình Auto kẹt trước đó, cùng map)
    local gr = GAutoAdapter.GameRouteStep(p, nx, ny, destScene, destKey, nowMs)
    if gr then return true, gr end
    -- Kiểm tra có đường trước khi gọi ngựa (tránh đứng yên ở map không có đường như Huyền Vũ Đảo 39 mà vẫn lên thú cưỡi)
    if not path or table.getn(path) == 0 then
        -- Sơ đồ Tiên nhân chỉ lộ không có đường: đứng yên, báo lý do (không chạy linh tinh)
        if GAutoAdapter.Config.UseKLGraph and KLMapGraph then
            if mv.noPathKey ~= rkNoPath(p.SceneID, destScene) then
                mv.noPathKey = rkNoPath(p.SceneID, destScene)
                GAutoAdapter.Log(string.format("Khong co duong tu map %s toi map %d trong so do (cong + NPC da biet). Dung.", tostring(p.SceneID), destScene))
            end
            local g0 = GAutoAdapter.GameRouteStart(p, destKey, nx, ny, destScene, nowMs, "khong co duong trong so do")
            if g0 then return true, g0 end
            return false, "KET_LO_TRINH_KHONG_CO_DUONG"
        end
        -- Không có trong dữ liệu: nhờ auto-run của game tự tìm đường liên map (trừ đích (0,0)/nil)
        if (tonumber(nx) or 0) <= 0 and (tonumber(ny) or 0) <= 0 then
            return false, "KET_LO_TRINH_KHONG_CO_DUONG"
        end
        local stuck = TrackStuck(p, destKey, nowMs)
        if stuck then GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d (auto-path game -> map %d), lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, destScene, mv.stuckCount)) end
        IssueRun(nx, ny, destScene, nowMs, stuck)
        return true, "NO_PATH"
    end
    -- Khác bản đồ: lên ngựa trước (iAuto), rồi đi theo cổng trong auto_paths (BFS)
    -- Không gọi ngựa khi đang nói chuyện với NPC, hoặc sắp qua NPC dịch chuyển, hoặc đang kẹt liên tiếp
    local nearNpcHop = false
    if path and path[1] and path[1].cands and path[1].cands[1] then
        local c0 = path[1].cands[GAutoAdapter._dt.ci or 1] or path[1].cands[1]
        if GAutoAdapter.Distance(p.X, p.Y, c0.x, c0.y) <= 12 then nearNpcHop = true end
    end
    local talking = KL3DUI and KL3DUI.NpcDialogOpen and KL3DUI.NpcDialogOpen()
    if not nearNpcHop and not talking and (mv.stuckCount or 0) < 3 and RideFirst(rideDist > 0, nowMs) then return true, "LEN_NGUA" end
    local hop = path[1]
    local gx, gy = GAutoAdapter.NormalizeCoords(hop.gateposx, hop.gateposy)
    local isPortalHop = (hop.gatetype ~= "npc" and hop.gatetype ~= "dt" and hop.gatetype ~= "xp" and hop.gatetype ~= "mp")
    if isPortalHop then
        gx, gy = GAutoAdapter.ResolvePointOverride(p.SceneID, gx, gy)
        local hkSnap = tostring(p.SceneID) .. ">" .. tostring(hop.tomapid)
        if GAutoAdapter._learnedGates[hkSnap] or GAutoAdapter.Distance(p.X, p.Y, gx, gy) <= 25 or (mv.stuckCount or 0) >= 1 then
            gx, gy = GAutoAdapter.SnapTransport(p.SceneID, hop.tomapid, gx, gy, 18, nowMs)
        end
    end
    local rk = p.SceneID .. ">" .. destScene
    if mv.routeKey ~= rk then
        mv.routeKey = rk
        local parts = {}
        for _, e in ipairs(path) do table.insert(parts, tostring(e.mapid) .. "(" .. tostring(e.gateposx) .. "," .. tostring(e.gateposy) .. ")->" .. tostring(e.tomapid)) end
        GAutoAdapter.Log("Lo trinh (" .. ((hop.gatetype ~= "npc" and hop.gatetype ~= nil and hop.gatetype ~= "") and "so do Tien nhan chi lo + dich tram" or "du lieu GAuto") .. "): " .. table.concat(parts, " | "))
    end
    local hk = p.SceneID .. ">" .. tostring(hop.tomapid)
    if mv.hopKey ~= hk then
        mv.hopKey = hk
        mv.luiCongActive = nil
        mv.luiCongHop = nil
        mv.luiCongTried = nil
        GAutoAdapter._luiCong = nil
        mv.expectScene = hop.tomapid
        -- FIX-22.1b
        mv.expectFrom = p.SceneID
        mv.expectDest = destScene
        mv.expectAt = nowMs
        GAutoAdapter.Log(string.format("Di map: %s -> %s qua cong (%d,%d)%s", GN(tostring(hop.mapname or p.SceneID)), GN(tostring(hop.tomapname or hop.tomapid)),
            math.floor(gx), math.floor(gy), (hop.gatetype == "npc" and " [NPC]") or (hop.gatetype == "dt" and " [DICH TRAM]") or ""))
    end
    if hop.gatetype == "dt" or hop.gatetype == "xp" or hop.gatetype == "mp" then
        local dts = GAutoAdapter.UseDichTram(hop, p, nowMs, destScene, nx, ny)
        -- log mỗi khi bước dịch trạm đổi (bước này chạy trong hàng đợi Q bang nên trạng thái không lên log Q bang)
        if dts ~= GAutoAdapter._dt.lastSt then
            GAutoAdapter._dt.lastSt = dts
            GAutoAdapter.Log("Dich tram " .. (hop.badKey or (tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid)) .. ": " .. tostring(dts))
        end
        return true, dts
    end
    -- KEEP-01 (mục 9): đang lùi khỏi cổng để bước lại vào cổng
    if mv.luiCongActive and mv.luiCongHop == hk then
        local ls = GAutoAdapter.LuiCong(nowMs, gx, gy, p.SceneID)
        if ls == "LUI_XONG" then
            mv.luiCongActive = nil
            mv.since = nowMs
            mv.lastCmd = nil
            IssueRun(gx, gy, p.SceneID, nowMs, true)
            return true, "GATE"
        end
        return true, ls
    end
    local stuck = TrackStuck(p, "gate:" .. destKey, nowMs)
    if GAutoAdapter.Distance(p.X, p.Y, gx, gy) <= GAutoAdapter.Config.GateTolerance then
        if hop.gatetype == "npc" then
            local gst = GAutoAdapter.UseNpcGate(hop, gx, gy, nowMs)
            if gst == "GATE_KHONG_CON_THANH" or gst == "GATE_KHONG_VAO_DUOC" then return false, gst end
            return true, gst
        end
        -- KEEP-01 (mục 9): đứng ngay cổng (<= 2.5 ô) mà không đổi map -> lùi 5-8 ô rồi bước lại (tối đa 1 lần)
        if mv.stuckCount >= 1 and GAutoAdapter.Distance(p.X, p.Y, gx, gy) <= 2.5 and mv.luiCongTried ~= hk then
            mv.luiCongTried = hk
            mv.luiCongHop = hk
            mv.luiCongActive = true
            local ls = GAutoAdapter.LuiCong(nowMs, gx, gy, p.SceneID)
            if ls == "LUI_XONG" then
                mv.luiCongActive = nil
                mv.since = nowMs
                mv.lastCmd = nil
                IssueRun(gx, gy, p.SceneID, nowMs, true)
                return true, "GATE"
            end
            return true, ls
        end
        -- Cổng Tiên nhân chỉ lộ: điểm dịch chuyển nằm đúng toạ độ, bước hẳn vào điểm đó (không đứng chờ ở rìa)
        if hop.gatetype == "kl" and mv.stuckCount < 4 then
            IssueRun(gx, gy, p.SceneID, nowMs, stuck)
        end
        if mv.stuckCount >= 4 then
            local g1 = GAutoAdapter.GameRouteStart(p, destKey, nx, ny, destScene, nowMs, "ket o cong")
            return true, g1 or "KET_LO_TRINH"
        end
        return true, "GATE"
    end
    if stuck then
        GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d tren duong toi cong (%d,%d) -> map %s, lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, math.floor(gx), math.floor(gy), tostring(hop.tomapid), mv.stuckCount))
        -- M3: kẹt lần 1 ở cổng NPC mà NPC đang sát bên -> nói chuyện luôn
        if mv.stuckCount == 1 and hop.gatetype == "npc" and KL3DUI and KL3DUI.NpcFind then
            local npcGate = KL3DUI.NpcFind("", gx, gy, 6)
            if npcGate then
                GAutoAdapter.Log("Cong NPC: ket lan 1 nhung thay NPC sat ben, noi chuyen luon.")
                local gst = GAutoAdapter.UseNpcGate(hop, gx, gy, nowMs)
                if gst == "GATE_KHONG_CON_THANH" or gst == "GATE_KHONG_VAO_DUOC" then return false, gst end
                return true, gst
            end
        end
        if mv.stuckCount >= 1 and mv.stuckCount <= 3 then
            local ax, ay = Detour(p.X, p.Y, gx, gy, mv.stuckCount)
            mv.lastCmd = nowMs
            pcall(AutoRunToTarget, ax, ay)
            return true, "DI_VONG"
        end
    end
    if mv.stuckCount >= 4 then
        -- 05/12 11:36 Sandy "chạy maps linh tinh": KHÔNG nhờ auto-path game nữa (không chắc đích). Báo kẹt lộ trình
        -- để module dừng và hỏi đường đúng; vẫn thử chạy lại bằng 2 tham số / đi vòng nếu module không dừng.
        local g2 = GAutoAdapter.GameRouteStart(p, destKey, nx, ny, destScene, nowMs, "ket tren duong toi cong")
        if g2 then return true, g2 end
        if stuck then
            mv.lastCmd = nowMs
            if math.mod(mv.stuckCount, 2) == 0 then
                pcall(AutoRunToTarget, gx, gy)
            else
                local ax, ay = Detour(p.X, p.Y, gx, gy, mv.stuckCount)
                pcall(AutoRunToTarget, ax, ay)
            end
        end
        return true, "KET_LO_TRINH"
    end
    IssueRun(gx, gy, p.SceneID, nowMs, stuck)
    return true, stuck and "STUCK" or "MOVING"
end

-- LOGIC-02 (M3): ghi lại lần MoveTo báo kẹt lộ trình trong nhịp này để bộ canh chung ở KL3DAuto.Step thấy được,
-- kể cả khi module trả trạng thái khác (hàng đợi thao tác, đi tới NPC...).
function GAutoAdapter.MoveTo(targetX, targetY, targetSceneId, nowMs, tol, npcName)
    local ok, st = DiToi(targetX, targetY, targetSceneId, nowMs, tol, npcName)
    if type(st) == "string" and string.find(st, "KET_LO_TRINH", 1, true) then GAutoAdapter._ketTick = st end
    return ok, st
end

-- ---------------------------------------------------------------------------
-- Dịch trạm (cạnh "dt"): chạy tới ông chủ dịch trạm, xuống ngựa, nói chuyện, bấm dòng có tên thành đích
-- (có thể qua 1 menu con "dịch trạm / đi xe..."), bấm xác nhận, chờ đổi map. Hội thoại bằng hàm game
-- (Player:TalkToNpc qua KL3DUI.NpcTalk, QuestFrameOptionClicked) - chưa dò hàm C++ CGEventRequest trong Core.
-- ---------------------------------------------------------------------------
local DT_MENU_KEYS = { "dịch trạm", "xa phu", "thuê xe", "đi xe", "ngồi xe", "vận chuyển", "truyền tống", "dịch chuyển", "đi đến" }
local DT_NEVER_KEYS = { "thiết tượng", "cửu châu", "môn phái", "rời khỏi", "hủy", "thôi", "kết thúc" }
local DT_NEVER_SECT_KEYS = { "thiết tượng", "cửu châu", "rời khỏi", "hủy", "thôi", "kết thúc" }
local function DtLow(s) return (KL3DUI and KL3DUI.GL) and KL3DUI.GL(s or "") or string.lower(s or "") end
local function DtHas(low, list)
    local kl = (KL3DUI and KL3DUI.K) and KL3DUI.K(list) or list
    for _, w in ipairs(kl) do
        if w ~= "" and string.find(low, w, 1, true) then return true end
    end
    return false
end
local function XpTrim(s)
    local r = string.gsub(tostring(s or ""), "^%s+", "")
    r = string.gsub(r, "%s+$", "")
    return r
end
local function XpIsMainCity(sc)
    return sc == 0 or sc == 1 or sc == 2
end
local function XpIsSkipUtf8(name)
    local s = XpTrim(name)
    if s == "" then return false end
    local low = DtLow(GN(s))
    for _, sk in ipairs(GAutoAdapter.XA_PHU_SKIP or {}) do
        local k = XpTrim(sk)
        if k ~= "" then
            if s == k or string.find(s, k, 1, true) or string.find(low, DtLow(GN(k)), 1, true) then
                return true
            end
        end
    end
    return false
end
local function XpIsSkipText(text)
    local raw = XpTrim(text)
    if raw == "" then return false end
    local low = DtLow(raw)
    for _, sk in ipairs(GAutoAdapter.XA_PHU_SKIP or {}) do
        local k = XpTrim(sk)
        if k ~= "" then
            local kg = GN(k)
            if string.find(raw, kg, 1, true) or string.find(low, DtLow(kg), 1, true) then
                return true
            end
        end
    end
    return false
end
local function DtLogOptions(tag, perLine, optsArg)
    local opts = optsArg or KL3DUI.NpcOptions()
    if perLine then
        for _, o in ipairs(opts) do
            GAutoAdapter.Log(tag .. ": dong " .. tostring(o.i) .. " '" .. tostring(o.text) .. "' script=" .. tostring(o.script) .. " opt=" .. tostring(o.opt))
        end
        return
    end
    local t = {}
    for _, o in ipairs(opts) do table.insert(t, tostring(o.i) .. ":" .. tostring(o.script) .. "/" .. tostring(o.opt) .. ":" .. tostring(o.text)) end
    GAutoAdapter.Log(tag .. " - cac dong: " .. table.concat(t, " | "))
end
-- Bỏ ông đang thử, sang ông kế; hết ông thì bỏ hẳn cạnh này (tìm lại đường qua cổng)
local function DtNext(D, why)
    GAutoAdapter.Log("Dich tram/xa phu " .. D.key .. ": ong " .. tostring(D.ci) .. " khong duoc (" .. why .. "), thu ong khac.")
    if KL3DUI.NpcDialogOpen() then KL3DUI.NpcClose() end
    D.tried[D.ci] = true
    D.ci = nil D.clicks = 0 D.menu = 0 D.at = nil D.clickAt = nil D.talkAt = nil D.waitNpcAt = nil D.rejects = 0
end

-- Tìm NPC dịch chuyển chịu được sai khác dấu/chính tả (altNames + khớp tiền tố 2 chữ qua ListNpcs)
local function FindTransportNpc(ui, c, radius)
    local npc = ui.NpcFind(ui.ToGame(c.name), c.x, c.y, radius)
    if npc then return npc end
    if c.altNames then
        for _, alt in ipairs(c.altNames) do
            npc = ui.NpcFind(ui.ToGame(alt), c.x, c.y, radius)
            if npc then return npc end
        end
    end
    if ui.ListNpcs then
        local wantG = ui.ToGame(c.name or "")
        local wantLow = DtLow(wantG)
        local pfx = nil
        local s1 = string.find(wantLow, " ", 1, true)
        if s1 then
            local s2 = string.find(wantLow, " ", s1 + 1, true)
            if s2 and s2 > 4 then pfx = string.sub(wantLow, 1, s2 - 1) end
        end
        local best, bd = nil, (radius or 16) + 0.1
        for _, n in ipairs(ui.ListNpcs()) do
            local d = GAutoAdapter.Distance(c.x, c.y, n.x, n.y)
            if d < bd then
                local nl = DtLow(n.name or "")
                if nl == wantLow or (pfx and string.find(nl, pfx, 1, true) == 1) then
                    bd = d
                    best = n
                end
            end
        end
        if best then
            GAutoAdapter.Log("Dich tram: khop NPC gan dung '" .. tostring(best.name) .. "' (thay cho " .. GN(c.name) .. ")")
            return best
        end
    end
    return nil
end

-- Cạnh "dt" (dịch trạm) và "xp" (xa phu): hop.cands = các NPC thử lần lượt, hop.destName = tên map đích trên dòng.
function GAutoAdapter.UseDichTram(hop, p, nowMs, destScene, destX, destY)
    local D = GAutoAdapter._dt
    local ui = KL3DUI
    if not (ui and ui.NpcFind and ui.NpcTalk and ui.NpcOptions and ui.NpcClick) then return "DT_KHONG_CO_API" end
    local key = hop.badKey or (tostring(hop.gatetype) .. hop.mapid .. ">" .. hop.tomapid)
    if D.key ~= key or not D.since or nowMs < D.since or nowMs - D.since > 180000 then
        D.key = key D.since = nowMs D.tried = {} D.ci = nil D.clicks = 0 D.menu = 0 D.at = nil D.clickAt = nil D.fails = 0 D.talks = 0 D.rejects = 0 D.pos0LogKey = nil
    end
    local cands = hop.cands or GAutoAdapter.DICH_TRAM[hop.mapid] or {}
    if not D.ci then
        local best, bd = nil, 1e9
        for i, c in ipairs(cands) do
            local d = GAutoAdapter.Distance(p.X, p.Y, c.x, c.y)
            if not D.tried[i] and d < bd then best, bd = i, d end
        end
        D.ci = best
        if not D.ci then
            D.bad[key] = true D.ver = D.ver + 1 D.key = nil
            GAutoAdapter._edgeCache = nil
            GAutoAdapter.Log("Dich tram/xa phu " .. key .. ": khong dua di duoc => bo duong nay, di cong.")
            return "DT_BO"
        end
    end
    local c = cands[D.ci]
    local mv = GAutoAdapter._mv
    -- Log 22:40-22:42: hộp của Lý Thừa Phong CÓ mở (Sandy thấy) nhưng NpcDialogOpen() (xem khung Quest_Env) trả false,
    -- Auto nói lại lần nữa => hộp đóng. Nay: vừa nói (<= 8 s) mà danh sách dòng của game đã có dòng => coi như đang mở.
    local open = ui.NpcDialogOpen()
    -- Nếu khung hội thoại đang mở nhưng nhân vật còn xa NPC dịch chuyển (> 12m, ví dụ còn mở hộp NPC giao Q Mục Tâm):
    -- đóng hộp cũ thay vì đọc nhầm dòng rồi bỏ oan cạnh dịch trạm thẳng phái -> phái!
    if open and not D.talkAt and not D.earlyAt and (p.X > 0 or p.Y > 0) and GAutoAdapter.Distance(p.X, p.Y, c.x, c.y) > 12 then
        if ui.NpcClose then pcall(ui.NpcClose) end
        open = false
    end
    if not open and ((D.talkAt and nowMs >= D.talkAt and nowMs - D.talkAt < 8000) or (D.earlyAt and nowMs >= D.earlyAt and nowMs - D.earlyAt < 3000)) and ui.NpcDialogCount() > 0 then
        open = true
        if not D.loggedVis then
            D.loggedVis = true
            GAutoAdapter.Log("Dich tram: hop hoi thoai mo nhung khung Quest_Env bao an (so dong " .. tostring(ui.NpcDialogCount()) .. ") - van doc dong.")
        end
    end
    if not open then
        if D.earlyAt and nowMs >= D.earlyAt and nowMs - D.earlyAt < 3000 and not D.clickAt then
            return "DT_CHO_MO_HOI_THOAI"
        end
        D.earlyAt = nil
        if D.talkAt and nowMs >= D.talkAt and nowMs - D.talkAt < 8000 and not D.clickAt then
            return "DT_CHO_MO_HOI_THOAI"   -- đã nói: chờ server mở hộp, KHÔNG nói lại (nói lại làm đóng hộp)
        end
        if D.clickAt then
            -- đã bấm dòng đi: chờ đổi map (OnSceneChanged ghi nhận), bấm xác nhận nếu có hộp
            if nowMs - D.clickAt < 10000 then
                if nowMs - D.clickAt > 800 and type(DoConfirm) == "function" then pcall(DoConfirm) end
                return "DT_CHO_DOI_MAP"
            end
            D.clickAt = nil
            D.fails = (D.fails or 0) + 1
            if D.fails >= 2 then D.fails = 0 DtNext(D, "bam roi ma khong doi map (thieu tien? dang chien dau?)") end
            return "DT_THU_LAI"
        end
        local npc = nil
        if p.X == 0 and p.Y == 0 then
            if D.pos0LogKey ~= key then
                D.pos0LogKey = key
                GAutoAdapter.Log("Dich tram: toa do doc (0,0), bo qua khoang cach, tim NPC truc tiep")
            end
            npc = ui.NpcFind(ui.ToGame(c.name), c.x, c.y, 10)
            if not npc then
                IssueRun(c.x, c.y, p.SceneID, nowMs, false)
                return "DT_DI"
            end
        else
            local d = GAutoAdapter.Distance(p.X, p.Y, c.x, c.y)
            if d > 3 then
                local stuck = TrackStuck(p, "dt:" .. key .. ":" .. D.ci, nowMs)
                if stuck then
                    GAutoAdapter.Log(string.format("Ket tai (%d,%d) map %d tren duong toi %s (%d,%d), lan %d", math.floor(p.X), math.floor(p.Y), p.SceneID, GN(c.name), c.x, c.y, mv.stuckCount))
                    -- M3: kẹt lần 1 gần NPC dịch chuyển -> thử nói chuyện luôn, hộp mở trong 3s thì coi như tới
                    if mv.stuckCount == 1 and D.earlyTried ~= (key .. ":" .. tostring(D.ci)) then
                        D.earlyTried = key .. ":" .. tostring(D.ci)
                        local npcNear = FindTransportNpc(ui, c, 6)
                        if npcNear then
                            local okt, why = ui.NpcTalk(npcNear, nowMs, "dt_stuck")
                            if okt or ui.NpcDialogOpen() or why == "OK" then
                                D.at = nil
                                D.earlyAt = nowMs
                                GAutoAdapter.ResetStuck()
                                GAutoAdapter.Log("Dich tram: dung gan NPC " .. GN(c.name) .. " du toa do lech, noi chuyen luon.")
                                return "DT_CHO_MO_HOI_THOAI"
                            end
                        end
                    end
                    if mv.stuckCount >= 4 then DtNext(D, "ket duong") return "DT_KET" end
                    if mv.stuckCount >= 1 and mv.stuckCount <= 3 then
                        local ax, ay = Detour(p.X, p.Y, c.x, c.y, mv.stuckCount)
                        mv.lastCmd = nowMs
                        pcall(AutoRunToTarget, ax, ay, p.SceneID)
                        return "DT_DI_VONG"
                    end
                end
                local rd = tonumber(GAutoAdapter.Config.RideDist) or 0
                if RideFirst(rd > 0 and d > rd, nowMs) then return "LEN_NGUA" end
                IssueRun(c.x, c.y, p.SceneID, nowMs, stuck)
                return "DT_DI"
            end
            npc = FindTransportNpc(ui, c, 16)
            if not npc then
                -- Chờ tối đa 3 s để NPC dịch chuyển kịp hiện trong AOI (tránh bỏ vĩnh viễn cạnh Ô Lão Đại / dịch trạm)
                if not D.waitNpcAt or nowMs < D.waitNpcAt then D.waitNpcAt = nowMs end
                if (nowMs - D.waitNpcAt) < 3000 then
                    return "DT_CHO_NPC"
                end
                -- FIX-22.7: sau 3 s vẫn không khớp tên -> tìm NPC gần (c.x, c.y) nhất trong 5 ô (có tên, không pet mình, không "đệ tử")
                if ui.ListNpcs then
                    local pets = (ui.MyPetNames and ui.MyPetNames()) or {}
                    local detuKey = DtLow(ui.ToGame("đệ tử"))
                    local bestNear, bestD = nil, 5.001
                    local near16 = {}
                    for _, n in ipairs(ui.ListNpcs()) do
                        local nm = tostring(n.name or "")
                        local d = GAutoAdapter.Distance(c.x, c.y, n.x, n.y)
                        if nm ~= "" and d <= 16 and table.getn(near16) < 8 then
                            table.insert(near16, string.format("%s(%.0f,%.0f)", nm, tonumber(n.x) or 0, tonumber(n.y) or 0))
                        end
                        if nm ~= "" and d < bestD and not pets[nm] then
                            local nl = DtLow(nm)
                            if detuKey == "" or not string.find(nl, detuKey, 1, true) then
                                bestD = d
                                bestNear = n
                            end
                        end
                    end
                    if bestNear then
                        npc = bestNear
                        D.fbLogged = D.fbLogged or {}
                        local fbKey = key .. ":" .. tostring(D.ci)
                        if not D.fbLogged[fbKey] then
                            D.fbLogged[fbKey] = true
                            GAutoAdapter.Log(string.format("Dich tram %s: dung NPC gan nhat '%s' (%.0f,%.0f) (thay cho %s)",
                                key, tostring(npc.name), tonumber(npc.x) or 0, tonumber(npc.y) or 0, GN(c.name)))
                        end
                    else
                        GAutoAdapter.Log("Dich tram " .. key .. ": khong thay NPC quanh (" .. tostring(c.x) .. "," .. tostring(c.y) .. "), trong 16 o co: " .. table.concat(near16, ", "))
                    end
                end
                if not npc then
                    D.waitNpcAt = nil
                    DtNext(D, "khong thay NPC " .. GN(c.name))
                    -- Nếu map phái chỉ có 1 NPC dịch chuyển mà không thấy, bỏ luôn mọi cạnh mp<map>>* để không lặp 11 lần (45s)
                    if hop.gatetype == "mp" and table.getn(cands) == 1 then
                        local pfx = "mp" .. tostring(hop.mapid) .. ">"
                        for sc2, _ in pairs(GAutoAdapter.MON_PHAI) do
                            D.bad[pfx .. tostring(sc2)] = true
                        end
                        for b, _ in pairs(GAutoAdapter.DICH_TRAM) do
                            D.bad[pfx .. tostring(b)] = true
                        end
                        for t, _ in pairs(GAutoAdapter.KL_SECT or {}) do
                            D.bad[pfx .. tostring(t)] = true
                        end
                        D.ver = (D.ver or 0) + 1
                        GAutoAdapter._edgeCache = nil
                    end
                    return "DT_KHONG_THAY_NPC"
                end
            else
                D.waitNpcAt = nil
            end
        end
        -- Sandy 06/12 22:36: nói với NPC dịch chuyển KHÔNG cần xuống ngựa
        D.at = nil
        local _, why = ui.NpcTalk(npc, nowMs, "dt")
        if why == "OK" then
            D.rejects = 0
            D.talkAt = nowMs
            D.talks = (D.talks or 0) + 1
            if D.talks > 4 then
                D.talks = 0
                DtNext(D, "noi chuyen 4 lan khong mo duoc hoi thoai (sid " .. tostring(npc.sid) .. ")")
                return "DT_KHONG_MO_DUOC"
            end
        elseif why == "TU_CHOI" or why == "ERR" then
            -- FIX-22.R4: đếm NPC từ chối / lỗi (vd NPC thay thế là pet người khác) để không kẹt vô hạn
            D.rejects = (D.rejects or 0) + 1
            if D.rejects >= 3 then
                D.rejects = 0
                DtNext(D, "NPC tu choi noi chuyen")
                return "DT_KHONG_MO_DUOC"
            end
        end
        return "DT_MO_" .. tostring(why)
    end
    -- Hội thoại đang mở: chờ 0,8 s cho đủ dòng
    if not D.at then D.at = nowMs return "DT_CHO_HOI_THOAI" end
    if nowMs - D.at < 800 then return "DT_CHO_HOI_THOAI" end
    local opts = ui.NpcOptions()
    local pick = nil
    if hop.gatetype == "xp" then
        -- XP-01 (45k): lan dau mo hop Xa phu o moi thanh thi log cac dong kem script/opt (1 lan/thanh)
        GAutoAdapter._xp = GAutoAdapter._xp or {}
        GAutoAdapter._xp.logged = GAutoAdapter._xp.logged or {}
        if not GAutoAdapter._xp.logged[hop.mapid] and table.getn(opts) > 0 then
            GAutoAdapter._xp.logged[hop.mapid] = true
            DtLogOptions("Xa phu " .. GN(c.name), true, opts)
        end
        local rawDest = hop.destName or (KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[hop.tomapid]) or ""
        local wantLow = DtLow(XpTrim(GN(rawDest)))
        if wantLow ~= "" and not XpIsSkipUtf8(rawDest) then
            for _, o in ipairs(opts) do
                if not XpIsSkipText(o.text) then
                    local txtTrim = XpTrim(o.text)
                    if txtTrim ~= "" and DtLow(txtTrim) == wantLow then
                        pick = o
                        break
                    end
                end
            end
        end
    else
        if not D.sectListLogged and table.getn(opts) > 0 then
            local sectPfx = DtLow(ui.ToGame("Môn Phái - "))
            for _, o in ipairs(opts) do
                if sectPfx ~= "" and string.find(DtLow(XpTrim(o.text)), sectPfx, 1, true) == 1 then
                    D.sectListLogged = true
                    DtLogOptions("Dich tram: danh sach mon phai (" .. GN(c.name) .. ")", true, opts)
                    break
                end
            end
        end
        local want = DtLow(ui.ToGame(hop.destName or GAutoAdapter.CITY_NAME[hop.tomapid] or ""))
        -- Ưu tiên 1: nếu có mã dtOpt chính xác của Dịch trạm môn phái (script 990010, xác minh 10/12) => bấm thẳng không phụ thuộc mã chữ.
        -- Ưu tiên 2: dòng có tên map đích ngắn nhất.
        if hop.dtOpt ~= nil then
            for _, o in ipairs(opts) do
                if o.script == 990010 and o.opt == hop.dtOpt then pick = o break end
            end
        end
        if not pick and destScene ~= nil and hop.tomapid == destScene and destX and destY and (destX > 0 or destY > 0) then
            local dstCands = GAutoAdapter.DICH_TRAM[hop.tomapid]
            if dstCands and table.getn(dstCands) >= 2 then
                local bestSub, bestSubD = nil, GAutoAdapter.Distance(destX, destY, dstCands[1].x, dstCands[1].y)
                for si = 2, table.getn(dstCands) do
                    local scnd = dstCands[si]
                    if scnd.subKey and scnd.subKey ~= "" then
                        local sd = GAutoAdapter.Distance(destX, destY, scnd.x, scnd.y)
                        if sd + 15 < bestSubD then
                            bestSubD = sd
                            bestSub = scnd.subKey
                        end
                    end
                end
                if bestSub then
                    local subLow = DtLow(ui.ToGame(bestSub))
                    for _, o in ipairs(opts) do
                        local low = DtLow(o.text)
                        if want ~= "" and string.find(low, want, 1, true) and string.find(low, subLow, 1, true) then
                            pick = o
                            break
                        end
                    end
                end
            end
        end
        if not pick then
            local neverKeys = hop.menu and DT_NEVER_SECT_KEYS or DT_NEVER_KEYS
            for _, o in ipairs(opts) do
                local low = DtLow(o.text)
                if want ~= "" and string.find(low, want, 1, true) and not DtHas(low, neverKeys) then
                    if not pick or string.len(o.text) < string.len(pick.text) then pick = o end
                end
            end
        end
    end
    if pick then
        ui.NpcClick(pick.i, pick.script, pick.opt)
        D.clicks = (D.clicks or 0) + 1
        D.at = nowMs D.clickAt = nowMs D.talkAt = nil
        local isManDa = (pick.script == 990010 and pick.opt == 9)
            or (pick.text and string.find(DtLow(pick.text), DtLow(ui.ToGame("mạn đà")), 1, true) ~= nil)
        D.pending = { key = key, ci = D.ci, to = hop.tomapid, isManDa = isManDa }
        if hop.badKey and string.sub(hop.badKey, 1, 2) == "mv" then
            GAutoAdapter.Log("Dich tram " .. key .. ": bam 'Quay ve mon phai'")
        else
            GAutoAdapter.Log("Dich tram/xa phu " .. key .. ": bam dong '" .. tostring(pick.text) .. "' (" .. GN(c.name) .. ")")
        end
        local ks = GAutoAdapter.KL_SECT and GAutoAdapter.KL_SECT[hop.tomapid]
        if ks and hop.dtOpt == nil and ks.opt == nil and pick.script == 990010 and pick.opt ~= nil then
            ks.opt = pick.opt
            GAutoAdapter._edgeCache = nil
            GAutoAdapter.Log("Dich tram: hoc ma mon phai " .. GN(tostring(ks.short or hop.tomapid)) .. " = 990010/" .. tostring(pick.opt))
        end
        if D.clicks > 3 then D.clicks = 0 DtNext(D, "bam dong dich nhieu lan") end
        return "DT_BAM"
    end
    -- Xa phu (XP-01 45k) mo thang danh sach cap 1, khong co menu con => khong bam menu DT_MENU_KEYS
    if hop.gatetype ~= "xp" then
        -- Cạnh có menu riêng (thành -> môn phái: "Đi đến các môn phái") bấm menu đó trước
        if hop.menu and (D.menu or 0) < 2 then
            local mk = DtLow(ui.ToGame(hop.menu))
            for _, o in ipairs(opts) do
                if string.find(DtLow(o.text), mk, 1, true) then
                    ui.NpcClick(o.i, o.script, o.opt)
                    D.menu = (D.menu or 0) + 1
                    D.at = nowMs
                    GAutoAdapter.Log("Dich tram " .. key .. ": mo menu '" .. tostring(o.text) .. "'")
                    return "DT_MO_MENU"
                end
            end
        end
        if (D.menu or 0) < 2 then
            for _, o in ipairs(opts) do
                local low = DtLow(o.text)
                if DtHas(low, DT_MENU_KEYS) and not DtHas(low, DT_NEVER_KEYS) then
                    ui.NpcClick(o.i, o.script, o.opt)
                    D.menu = (D.menu or 0) + 1
                    D.at = nowMs
                    GAutoAdapter.Log("Dich tram/xa phu " .. key .. ": mo menu '" .. tostring(o.text) .. "'")
                    return "DT_MO_MENU"
                end
            end
        end
    end
    DtLogOptions("Dich tram/xa phu " .. key .. " " .. GN(c.name) .. " khong co dong di " .. GN(tostring(hop.destName)))
    DtNext(D, "khong co dong map dich")
    return "DT_SAI_NPC"
end

-- Map đích của xa phu thành `city` (XP-01 45k): cố định theo XA_PHU_LINES (so tên bằng đúng sau trim trong
-- KLMapGraph.Scenes) + điền tay XA_PHU_DEST (nếu có); luôn loại 3 thành chính (0/1/2) và các tên trong XA_PHU_SKIP.
function GAutoAdapter.XaPhuDest(city)
    local out = {}
    local names = (KLMapGraph and KLMapGraph.Scenes) or {}
    for _, lineName in ipairs(GAutoAdapter.XA_PHU_LINES or {}) do
        local want = XpTrim(lineName)
        if want ~= "" and not XpIsSkipUtf8(want) then
            local found = false
            for sc, nm in pairs(names) do
                if XpTrim(nm) == want then
                    found = true
                    if not XpIsMainCity(sc) and sc ~= city and not XpIsSkipUtf8(nm) then
                        out[sc] = true
                    end
                end
            end
            if not found then
                GAutoAdapter._xp = GAutoAdapter._xp or {}
                GAutoAdapter._xp.missLogged = GAutoAdapter._xp.missLogged or {}
                if not GAutoAdapter._xp.missLogged[want] then
                    GAutoAdapter._xp.missLogged[want] = true
                    GAutoAdapter.Log("Xa phu: khong tim thay map '" .. GN(want) .. "' trong KLMapGraph")
                end
            end
        end
    end
    for b, v in pairs((GAutoAdapter.XA_PHU_DEST and GAutoAdapter.XA_PHU_DEST[city]) or {}) do
        if v and not XpIsMainCity(b) and b ~= city and not XpIsSkipUtf8(names[b]) then
            out[b] = true
        end
    end
    -- for b, v in pairs(GAutoAdapter._xp.learned[city] or {}) do if v then out[b] = true end end -- bo theo XP-01 45k, thay bang XA_PHU_LINES
    return out
end

-- bo theo XP-01 45k, thay bang XA_PHU_LINES
-- --- Đọc hội thoại xa phu ở thành đang đứng (1 lần mỗi thành mỗi lần nạp): dòng nào có tên map trong KLMapGraph.Scenes
-- --- thì ghi là map xa phu đi được. Trả trạng thái khi đang làm, nil khi xong / không cần.
-- function GAutoAdapter.LearnXaPhu(p, nowMs)
--     local X = GAutoAdapter._xp
--     local city = p.SceneID
--     local xp = GAutoAdapter.XA_PHU[city]
--     if not xp or X.learned[city] then return nil end
--     local ui = KL3DUI
--     if not (ui and ui.NpcFind and ui.NpcOptions) then X.learned[city] = {} return nil end
--     X.tries = X.tries or {}
--     if (X.tries[city] or 0) >= 3 then X.learned[city] = {} return nil end
--     if not ui.NpcDialogOpen() then
--         local d = GAutoAdapter.Distance(p.X, p.Y, xp.x, xp.y)
--         if d > 3 then
--             IssueRun(xp.x, xp.y, city, nowMs, false)
--             return "XP_DI_DOC_XA_PHU"
--         end
--         local npc = ui.NpcFind(ui.ToGame(xp.name), xp.x, xp.y, 10)
--         if not npc then X.tries[city] = 3 return "XP_KHONG_THAY" end
--         X.at = nil
--         X.tries[city] = (X.tries[city] or 0) + 1
--         ui.NpcTalk(npc, nowMs, "xp")
--         return "XP_MO"
--     end
--     if not X.at then X.at = nowMs return "XP_CHO" end
--     if nowMs - X.at < 800 then return "XP_CHO" end
--     local got = {}
--     local names = (KLMapGraph and KLMapGraph.Scenes) or {}
--     local txt = {}
--     for _, o in ipairs(ui.NpcOptions()) do
--         local low = DtLow(o.text)
--         table.insert(txt, tostring(o.text))
--         for sc, nm in pairs(names) do
--             local w = DtLow(ui.ToGame(nm))
--             if sc ~= city and w ~= "" and string.find(low, w, 1, true) then got[sc] = true end
--         end
--     end
--     X.learned[city] = got
--     X.ver = (X.ver or 0) + 1
--     GAutoAdapter._edgeCache = nil
--     local list = {}
--     for sc, _ in pairs(got) do table.insert(list, tostring(sc)) end
--     GAutoAdapter.Log("Xa phu " .. GN(xp.name) .. " (map " .. city .. "): di duoc map " .. table.concat(list, ",") .. " | cac dong: " .. table.concat(txt, " | "))
--     ui.NpcClose()
--     return "XP_DA_DOC"
-- end

-- ---------------------------------------------------------------------------
-- Dự phòng: lộ trình của Auto kẹt / không có đường => thử đường của game (Sandy 06/12: "nếu di chuyển làm Q không
-- được thì tham khảo lộ trình kia, vẫn ưu tiên lộ trình của auto"). Gọi AutoRunToTarget(x, y, scene) của game
-- (giống bấm toạ độ Q). Đổi map là quay lại lộ trình Auto. Đứng yên 3 lần (~13 s) hoặc quá 5 phút cùng map => thôi,
-- báo KET_LO_TRINH; cặp (map, đích) đó không thử lại tới khi nạp lại.
-- ---------------------------------------------------------------------------
GAutoAdapter._gr = { failed = {} }
function GAutoAdapter.GameRouteStart(p, destKey, nx, ny, destScene, nowMs, why)
    if not GAutoAdapter.Config.GameRouteFallback or type(AutoRunToTarget) ~= "function" then return nil end
    if not nx or not ny or ((tonumber(nx) or 0) <= 0 and (tonumber(ny) or 0) <= 0) then return nil end
    local G = GAutoAdapter._gr
    local fk = p.SceneID .. ">" .. destKey
    if G.failed[fk] then return nil end
    G.cur = { key = destKey, scene = p.SceneID, since = nowMs, fk = fk }
    GAutoAdapter.Log(string.format("Lo trinh Auto %s tai map %d -> thu duong cua game toi (%d,%d) map %d", why, p.SceneID, math.floor(nx), math.floor(ny), destScene))
    GAutoAdapter._mv.lastCmd = nil
    IssueRun(nx, ny, destScene, nowMs, true)
    return "DUONG_GAME"
end
function GAutoAdapter.GameRouteStep(p, nx, ny, destScene, destKey, nowMs)
    local G = GAutoAdapter._gr
    local c = G.cur
    if not c then return nil end
    if c.key ~= destKey or c.scene ~= p.SceneID then G.cur = nil return nil end
    if not nx or not ny or ((tonumber(nx) or 0) <= 0 and (tonumber(ny) or 0) <= 0) then
        G.cur = nil
        return "KET_LO_TRINH"
    end
    local stuck = TrackStuck(p, "game:" .. destKey, nowMs)
    local mv = GAutoAdapter._mv
    if (stuck and mv.stuckCount >= 3) or nowMs < c.since or nowMs - c.since > 300000 then
        G.failed[c.fk] = true
        G.cur = nil
        GAutoAdapter.Log("Duong cua game cung khong di duoc tai map " .. tostring(p.SceneID) .. ".")
        return "KET_LO_TRINH"
    end
    IssueRun(nx, ny, destScene, nowMs, stuck)
    return "DUONG_GAME"
end

-- Gọi khi đổi map trong MoveTo: ghi nhận dịch trạm / phù vừa dùng có đưa đúng chỗ không
function GAutoAdapter.OnSceneChanged(scene)
    GAutoAdapter._gr.cur = nil   -- sang map mới: quay lại lộ trình của Auto
    GAutoAdapter._qb10Relearned = {}
    GAutoAdapter._luiCong = nil
    if GAutoAdapter._gateState then GAutoAdapter._gateState = {} end
    GAutoAdapter._gateLastScene = scene
    if GAutoAdapter._mv then
        GAutoAdapter._mv.luiCongActive = nil
        GAutoAdapter._mv.luiCongHop = nil
        GAutoAdapter._mv.luiCongTried = nil
    end
    local D = GAutoAdapter._dt
    if D.pending then
        if D.pending.isManDa then
            local curSc = (KL3DUI and KL3DUI.GetScene and KL3DUI.GetScene()) or scene
            GAutoAdapter.Log("[MP] Man Da scene = " .. tostring(curSc))
        end
        if D.pending.to == scene then
            D.good[D.pending.key] = D.pending.ci
            D.ver = D.ver + 1
            GAutoAdapter._edgeCache = nil
            GAutoAdapter.Log("Dich tram " .. D.pending.key .. " OK (ong so " .. tostring(D.pending.ci) .. ")")
        end
        D.pending = nil D.key = nil D.clickAt = nil
    end
    local P = GAutoAdapter._phu
    -- PHU-01 45m: đổi map -> xoá cache quét phù và mở khoá chờ đổi map
    P.scanAt = nil P.scanScene = nil
    if P.pending then
        local pname = P.pending.key or P.pending.name
        if P.pending.to ~= "BANG" and P.pending.to ~= scene then
            GAutoAdapter.Log("Phu " .. GN(tostring(pname)) .. " dua toi map " .. tostring(scene) .. ", khong phai map " .. tostring(P.pending.to) .. " - xem lai bang PHU.")
        end
        P.pending = nil
        P.usingAt = nil
    end
end

-- ---------------------------------------------------------------------------
-- Phù dịch chuyển: trong túi có phù đưa tới map đích, hoặc tới 1 map mà từ đó đi tiếp ngắn hơn đường hiện tại
-- ít nhất 2 bước, thì xuống ngựa và dùng (iAuto method_404). Đang thương nhân thì không dùng. "BANG" do module
-- Q bang tự dùng (GAutoAdapter.UsePhuTo("BANG")). Phù dùng mà 12 s không đổi map thì bỏ phù đó 5 phút.
-- ---------------------------------------------------------------------------
local function PhuSlot(name)
    local ui = KL3DUI
    if not (ui and ui.BagMax and ui.BagAction and ui.ActionId and ui.BagItemName and ui.ToGame) then return nil end
    local want = ui.ToGame(name)
    for i = 0, ui.BagMax() - 1 do
        local a = ui.BagAction(i)
        if ui.ActionId(a) > 0 and ui.BagItemName(a, i) == want then return i, a end
    end
    return nil
end

-- PHU-01 45m: giải mã chuỗi trả về của Core KL3D_BagItemRaw(idx)
-- Định dạng: OK|<defId>|<p0>|map=<m>|a=<a>|b=<b>|u8=<b4C>,<b4D>,<b4E>,<b4F>|hex=<...>
local function ParsePhuRaw(s)
    if type(s) ~= "string" then return nil end
    local _, _, defId, p0, mapId, a, b, b4c, b4d, b4e, b4f = string.find(
        s,
        "^OK|(%-?%d+)|(%-?%d+)|map=(%d+)|a=(%d+)|b=(%d+)|u8=(%d+),(%d+),(%d+),(%d+)|"
    )
    if not defId then return nil end
    return {
        defId = tonumber(defId),
        p0    = tonumber(p0),
        map   = tonumber(mapId),
        a     = tonumber(a),
        b     = tonumber(b),
        b4c   = tonumber(b4c),
        b4d   = tonumber(b4d),
        b4e   = tonumber(b4e),
        b4f   = tonumber(b4f),
        u8    = b4c .. "," .. b4d .. "," .. b4e .. "," .. b4f,
    }
end

-- TODO PHU-01 (spec 4.2): chưa xác định byte nào trong +0x4D..+0x4F là "số lần còn" (cần thử dùng 1 lần phù Tô Châu
-- xem byte nào giảm 8 -> 7). Tạm thời: chỉ coi hết lần khi cả 3 byte 4D, 4E, 4F đều = 0.
local function PhuIsOutOfCharges(r)
    return (r.b4d == 0 and r.b4e == 0 and r.b4f == 0)
end

-- PHU-01 45m: quét Định Vị Phù trong túi qua Core KL3D_BagItemRaw(idx).
-- Cache 30 s, làm mới khi đổi SceneID và ngay sau khi dùng phù. Không bao giờ trả phù trắng (p0 == 0 hoặc a == 0).
function GAutoAdapter.ScanPhu(nowMs)
    if type(KL3D_BagItemRaw) ~= "function" then return {} end
    nowMs = tonumber(nowMs) or 0
    local P = GAutoAdapter._phu
    P.fail = P.fail or {}
    P.unkLogged = P.unkLogged or {}
    local ui = KL3DUI
    local curScene = (ui and ui.GetScene and ui.GetScene()) or nil
    if P.scanList and P.scanAt and nowMs >= P.scanAt and (nowMs - P.scanAt) < 30000 and P.scanScene == curScene then
        return P.scanList
    end
    local list = {}
    local maxBag = 100
    if ui and ui.BagMax then
        local bm = tonumber(ui.BagMax())
        if bm and bm > 0 then maxBag = bm end
    end
    local hasBagCheck = (ui and ui.BagAction and ui.ActionId) and true or false
    local scenes = (KLMapGraph and KLMapGraph.Scenes) or nil
    for i = 0, maxBag - 1 do
        local hasItem = true
        if hasBagCheck then
            local act = ui.BagAction(i)
            if not (act and ui.ActionId(act) > 0) then hasItem = false end
        end
        if hasItem then
            local ok, raw = pcall(KL3D_BagItemRaw, i)
            if ok and raw then
                local r = ParsePhuRaw(raw)
                if r and r.p0 ~= 0 and r.a > 0 then
                    if GAutoAdapter.PHU_DEFIDS and GAutoAdapter.PHU_DEFIDS[r.defId] then
                        if not PhuIsOutOfCharges(r) then
                            table.insert(list, {
                                idx   = i,
                                map   = r.map,
                                x     = r.a,
                                y     = r.b,
                                u8    = r.u8,
                                defId = r.defId,
                            })
                        end
                    elseif scenes and scenes[r.map] and r.b4d <= 50 and r.b4e <= 50 and r.b4f <= 50 then
                        if not P.unkLogged[r.defId] then
                            P.unkLogged[r.defId] = true
                            GAutoAdapter.Log(string.format(
                                "Phu moi? defId=%d idx=%d map=%d a=%d b=%d u8=%s",
                                r.defId, i, r.map, r.a, r.b, r.u8
                            ))
                        end
                    end
                end
            end
        end
    end
    P.scanList = list
    P.scanAt = nowMs
    P.scanScene = curScene
    local parts = {}
    for _, it in ipairs(list) do
        table.insert(parts, string.format("idx=%d map=%d (%d,%d) u8=%s", it.idx, it.map, it.x, it.y, it.u8))
    end
    local sig = table.concat(parts, "; ")
    if sig ~= P.lastScanSig then
        P.lastScanSig = sig
        if sig ~= "" then
            GAutoAdapter.Log("Phu trong tui: " .. sig)
        end
    end
    return list
end

local function PhuFailKey(e)
    if e.idx ~= nil then
        return "idx" .. tostring(e.idx) .. ":" .. tostring(e.map)
    end
    return e.name
end

local function PhuUsable(e, nowMs)
    local k = PhuFailKey(e)
    local f = k and GAutoAdapter._phu.fail[k]
    return not (f and nowMs >= f and nowMs - f < 300000)
end

-- PHU-01 45m (bản cũ giữ lại để tham chiếu):
-- function GAutoAdapter.UsePhu(entry, nowMs)
--     local P = GAutoAdapter._phu
--     if P.usingAt and nowMs >= P.usingAt and nowMs - P.usingAt < 12000 then return "PHU_CHO_DOI_MAP" end
--     if P.usingAt and P.pending then
--         P.fail[P.pending.name] = nowMs
--         GAutoAdapter.Log("Phu " .. GN(tostring(P.pending.name)) .. ": dung 12 s ma khong doi map - bo 5 phut.")
--         P.pending = nil P.usingAt = nil
--         return nil
--     end
--     local slot, act = PhuSlot(entry.name)
--     if not slot then return nil end
--     if KL3DUI.IsMounted and KL3DUI.IsMounted() and GAutoAdapter.Ride then
--         if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "PHU_XUONG_NGUA" end
--     end
--     KL3DUI.ActivateBagItem(act, slot)
--     P.usingAt = nowMs
--     P.pending = { name = entry.name, to = entry.to }
--     GAutoAdapter.Log("Dung phu: " .. GN(tostring(entry.name)) .. " -> map " .. tostring(entry.to))
--     return "PHU_DUNG"
-- end
--
-- local function PhuUsable(e, nowMs)
--     local f = GAutoAdapter._phu.fail[e.name]
--     return not (f and nowMs >= f and nowMs - f < 300000)
-- end
--
-- function GAutoAdapter.UsePhuTo(to, nowMs)
--     if not GAutoAdapter.Config.UsePhu or GAutoAdapter.IsTrader() then return nil end
--     local P = GAutoAdapter._phu
--     if P.pending and P.usingAt then return GAutoAdapter.UsePhu({ name = P.pending.name, to = P.pending.to }, nowMs) end
--     for _, e in ipairs(GAutoAdapter.PHU) do
--         if e.to == to and PhuUsable(e, nowMs) then
--             local r = GAutoAdapter.UsePhu(e, nowMs)
--             if r then return r end
--         end
--     end
--     return nil
-- end
--
-- function GAutoAdapter.TryPhu(p, destScene, path, nowMs)
--     if not GAutoAdapter.Config.UsePhu or table.getn(GAutoAdapter.PHU) == 0 then return nil end
--     if GAutoAdapter.IsTrader() then return nil end
--     local P = GAutoAdapter._phu
--     if P.pending and P.usingAt then return GAutoAdapter.UsePhu({ name = P.pending.name, to = P.pending.to }, nowMs) end
--     local cur = path and table.getn(path) or 99
--     if cur <= 1 then return nil end
--     local best, bestHops = nil, cur - 1   -- phải ngắn hơn ít nhất 2 bước (dùng phù tính 1 bước)
--     for _, e in ipairs(GAutoAdapter.PHU) do
--         if type(e.to) == "number" and e.to ~= p.SceneID and PhuUsable(e, nowMs) and PhuSlot(e.name) then
--             local rest = GAutoAdapter.FindPathBetweenMaps(e.to, destScene)
--             if rest then
--                 local h = 1 + table.getn(rest)
--                 if h < bestHops then best, bestHops = e, h end
--             end
--         end
--     end
--     if not best then return nil end
--     return GAutoAdapter.UsePhu(best, nowMs)
-- end

function GAutoAdapter.UsePhu(entry, nowMs, destScene)
    local P = GAutoAdapter._phu
    if P.usingAt and nowMs >= P.usingAt and nowMs - P.usingAt < 12000 then return "PHU_CHO_DOI_MAP" end
    if P.usingAt and P.pending then
        local fk = P.pending.key or P.pending.name
        if fk then P.fail[fk] = nowMs end
        GAutoAdapter.Log("Phu " .. GN(tostring(fk)) .. ": dung 12 s ma khong doi map - bo 5 phut.")
        P.pending = nil P.usingAt = nil P.scanAt = nil
        return nil
    end
    local slot, act, fk, targetMap, px, py
    if entry.idx ~= nil then
        if type(KL3D_BagItemRaw) ~= "function" then return nil end
        local okR, raw = pcall(KL3D_BagItemRaw, entry.idx)
        local r = okR and ParsePhuRaw(raw) or nil
        if not (r and GAutoAdapter.PHU_DEFIDS and GAutoAdapter.PHU_DEFIDS[r.defId]
                and r.p0 ~= 0 and r.a > 0 and not PhuIsOutOfCharges(r)
                and r.map == entry.map) then
            P.scanAt = nil
            return nil
        end
        slot = entry.idx
        act = (KL3DUI and KL3DUI.BagAction) and KL3DUI.BagAction(slot) or nil
        if not act or (KL3DUI.ActionId and KL3DUI.ActionId(act) <= 0) then
            P.scanAt = nil
            return nil
        end
        fk = "idx" .. tostring(slot) .. ":" .. tostring(entry.map)
        targetMap = entry.map
        px, py = r.a, r.b
    else
        slot, act = PhuSlot(entry.name)
        if not slot then return nil end
        fk = entry.name
        targetMap = entry.to
    end
    if KL3DUI.IsMounted and KL3DUI.IsMounted() and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "PHU_XUONG_NGUA" end
    end
    KL3DUI.ActivateBagItem(act, slot)
    P.usingAt = nowMs
    P.scanAt = nil
    P.pending = { key = fk, name = entry.name or fk, idx = entry.idx, map = entry.map, to = targetMap, dest = destScene }
    if entry.idx ~= nil then
        GAutoAdapter.Log(string.format("Dung phu idx=%d map=%d (%d,%d) -> dich %s", slot, targetMap, px or 0, py or 0, tostring(destScene or targetMap)))
    else
        GAutoAdapter.Log("Dung phu: " .. GN(tostring(entry.name)) .. " -> map " .. tostring(entry.to))
    end
    return "PHU_DUNG"
end

function GAutoAdapter.UsePhuTo(to, nowMs)
    if not GAutoAdapter.Config.UsePhu or GAutoAdapter.IsTrader() then return nil end
    local P = GAutoAdapter._phu
    if P.pending and P.usingAt then return GAutoAdapter.UsePhu(P.pending, nowMs, P.pending.dest) end
    if type(to) == "number" then
        local scanned = GAutoAdapter.ScanPhu(nowMs)
        for _, e in ipairs(scanned) do
            if e.map == to and PhuUsable(e, nowMs) then
                local r = GAutoAdapter.UsePhu(e, nowMs, to)
                if r then return r end
            end
        end
    end
    for _, e in ipairs(GAutoAdapter.PHU) do
        if e.to == to and PhuUsable(e, nowMs) then
            local r = GAutoAdapter.UsePhu(e, nowMs, to)
            if r then return r end
        end
    end
    return nil
end

function GAutoAdapter.TryPhu(p, destScene, path, nowMs, nx, ny)
    if not GAutoAdapter.Config.UsePhu or GAutoAdapter.IsTrader() then return nil end
    local P = GAutoAdapter._phu
    if P.pending and P.usingAt then return GAutoAdapter.UsePhu(P.pending, nowMs, P.pending.dest) end
    local scanned = GAutoAdapter.ScanPhu(nowMs)
    if table.getn(scanned) == 0 and table.getn(GAutoAdapter.PHU) == 0 then return nil end
    local hasXY = (type(nx) == "number" and type(ny) == "number")
    -- 1. Phù có map == destScene và đang không ở destScene => dùng ngay (không cần điều kiện chặng)
    if type(destScene) == "number" and p.SceneID ~= destScene then
        local bestDirect, bestDist = nil, nil
        for _, e in ipairs(scanned) do
            if e.map == destScene and PhuUsable(e, nowMs) then
                if hasXY then
                    local d = GAutoAdapter.Distance(e.x, e.y, nx, ny)
                    if not bestDirect or d < bestDist then
                        bestDirect, bestDist = e, d
                    end
                else
                    bestDirect = e
                    break
                end
            end
        end
        if bestDirect then
            return GAutoAdapter.UsePhu(bestDirect, nowMs, destScene)
        end
        for _, e in ipairs(GAutoAdapter.PHU) do
            if type(e.to) == "number" and e.to == destScene and PhuUsable(e, nowMs) and PhuSlot(e.name) then
                return GAutoAdapter.UsePhu(e, nowMs, destScene)
            end
        end
    end
    -- 2. Phù map trung gian => giữ điều kiện cũ (rút ngắn >= 2 chặng)
    local cur = path and table.getn(path) or 99
    if cur <= 1 then return nil end
    local best, bestHops, bestDist = nil, cur - 1, nil   -- phải ngắn hơn ít nhất 2 bước (dùng phù tính 1 bước)
    for _, e in ipairs(scanned) do
        if type(e.map) == "number" and e.map ~= p.SceneID and PhuUsable(e, nowMs) then
            local rest = GAutoAdapter.FindPathBetweenMaps(e.map, destScene)
            if rest then
                local h = 1 + table.getn(rest)
                local d = hasXY and GAutoAdapter.Distance(e.x, e.y, nx, ny) or nil
                if h < bestHops then
                    best, bestHops, bestDist = e, h, d
                elseif best and h == bestHops and best.map == e.map and hasXY and bestDist and d < bestDist then
                    best, bestDist = e, d
                end
            end
        end
    end
    for _, e in ipairs(GAutoAdapter.PHU) do
        if type(e.to) == "number" and e.to ~= p.SceneID and PhuUsable(e, nowMs) and PhuSlot(e.name) then
            local rest = GAutoAdapter.FindPathBetweenMaps(e.to, destScene)
            if rest then
                local h = 1 + table.getn(rest)
                if h < bestHops then
                    best, bestHops, bestDist = e, h, nil
                end
            end
        end
    end
    if not best then return nil end
    return GAutoAdapter.UsePhu(best, nowMs, destScene)
end

-- TN-28: tên thành bang mặc định (từ log 28-29/12/2026) và tên học được (mã chữ của game)
GAutoAdapter.CITY_NAMES = GAutoAdapter.CITY_NAMES or {
    [295] = "TrungNguyên",
    [297] = "langda",
}
GAutoAdapter._cityNames = GAutoAdapter._cityNames or {}
GAutoAdapter._gateState = GAutoAdapter._gateState or {}
GAutoAdapter._gateLearn = GAutoAdapter._gateLearn or nil
GAutoAdapter._gateLastScene = GAutoAdapter._gateLastScene or nil

local function GateIsGuildCityMap(id)
    id = tonumber(id)
    if not id then return false end
    return (id >= 205 and id <= 312) or (id >= 597 and id <= 704)
end

local function GateWantNameGame(mapId)
    mapId = tonumber(mapId)
    if not mapId then return nil end
    local learned = GAutoAdapter._cityNames and GAutoAdapter._cityNames[mapId]
    if type(learned) == "string" and learned ~= "" then
        return learned
    end
    local def = GAutoAdapter.CITY_NAMES and GAutoAdapter.CITY_NAMES[mapId]
    if type(def) == "string" and def ~= "" then
        return GN(def)
    end
    return nil
end

local function GateStripHigh(s)
    local low = DtLow(s or "")
    local out = {}
    local n = string.len(low)
    for i = 1, n do
        local b = string.byte(low, i)
        if b < 128 then table.insert(out, string.char(b)) end
    end
    return table.concat(out)
end

--- TN-28 (3.1): tách tên thành khỏi dòng dạng "<chữ> <số> <khoảng trắng> <tên>" (vd "Thành phố 2  TrungNguyên" -> "TrungNguyên").
function GAutoAdapter.CityNameOf(text)
    if type(text) ~= "string" then return nil end
    local s = XpTrim(text)
    if s == "" then return nil end
    local _, _, _, _, name = string.find(s, "^([^%d]+)%s+(%d+)%s+(.+)$")
    if not name then return nil end
    name = XpTrim(name)
    if name == "" then return nil end
    return name
end

--- TN-28 (3.2): chọn nút thành trong danh sách nút hội thoại (chỉ gồm dòng kind == "id" hoặc script > 0).
--- Trả về: nút, lý do (nil nếu chọn được; "KHONG_CON_TEN" | "THIEU_NUT" | "TEN_THANH_KHAC" nếu không chọn được).
function GAutoAdapter.ChonNutThanh(hop, btns)
    btns = btns or {}
    local toId = hop and tonumber(hop.tomapid) or nil
    local wantIdx = (hop and tonumber(hop.npcmenuindex1) or 0) + 1
    local wantName = toId and GateWantNameGame(toId) or nil

    -- Cổng NPC không phải thành bang (và không có tên thành): giữ nguyên hành vi lấy theo số.
    if not GateIsGuildCityMap(toId) and not wantName then
        local o = btns[wantIdx]
        if not o then return nil, "THIEU_NUT" end
        return o, nil
    end

    local hasCityBtn = false
    for _, b in ipairs(btns) do
        if GAutoAdapter.CityNameOf(b.text) ~= nil then
            hasCityBtn = true
            break
        end
    end

    -- 1. Biết tên của hop.tomapid: tìm nút trùng tên (GL trước; sau đó bỏ byte >= 128 nếu dài >= 4 và chỉ khớp 1 nút).
    if wantName then
        local wantLow = DtLow(wantName)
        for _, b in ipairs(btns) do
            local cn = GAutoAdapter.CityNameOf(b.text)
            if cn and DtLow(cn) == wantLow then
                return b, nil
            end
        end
        local wantAsc = GateStripHigh(wantName)
        if string.len(wantAsc) >= 4 then
            local matches = {}
            for _, b in ipairs(btns) do
                local cn = GAutoAdapter.CityNameOf(b.text)
                if cn and GateStripHigh(cn) == wantAsc then
                    table.insert(matches, b)
                end
            end
            if table.getn(matches) == 1 then
                return matches[1], nil
            end
        end
        if hasCityBtn then
            return nil, "KHONG_CON_TEN"
        end
    end

    -- 2. Không biết tên (hoặc không nút nào dạng tên thành): lấy nút npcmenuindex1 + 1 như cũ.
    local o = btns[wantIdx]
    if not o then return nil, "THIEU_NUT" end
    local cn = GAutoAdapter.CityNameOf(o.text)
    if cn then
        local cnLow = DtLow(cn)
        local cnAsc = GateStripHigh(cn)
        local checked = {}
        local function MatchOtherMap(id)
            if id == toId or checked[id] then return false end
            checked[id] = true
            local onm = GateWantNameGame(id)
            if not onm then return false end
            if DtLow(onm) == cnLow then return true end
            if string.len(cnAsc) >= 4 and GateStripHigh(onm) == cnAsc then return true end
            return false
        end
        for id, _ in pairs(GAutoAdapter._cityNames or {}) do
            if MatchOtherMap(id) then return nil, "TEN_THANH_KHAC" end
        end
        for id, _ in pairs(GAutoAdapter.CITY_NAMES or {}) do
            if MatchOtherMap(id) then return nil, "TEN_THANH_KHAC" end
        end
    end
    return o, nil
end

--- TN-28 (3.3 / 3.4): gọi ở đầu GoToMap và MoveTo để học tên thành khi đổi map và xoá đếm cổng khi rời map.
function GAutoAdapter._OnGateSceneTick(curScene, nowMs)
    nowMs = tonumber(nowMs) or 0
    if GAutoAdapter._gateLastScene ~= nil and curScene ~= nil and curScene >= 0 and GAutoAdapter._gateLastScene ~= curScene then
        GAutoAdapter._gateState = {}
    end
    if curScene ~= nil and curScene >= 0 then
        GAutoAdapter._gateLastScene = curScene
    end
    local gl = GAutoAdapter._gateLearn
    if not gl then return end
    if not gl.at or nowMs < gl.at or (nowMs - gl.at) > 60000 then
        GAutoAdapter._gateLearn = nil
        return
    end
    if curScene == nil or curScene < 0 or curScene == gl.from then
        return
    end
    local matched = false
    if gl.name and gl.name ~= "" and GAutoSpecs and GAutoSpecs.AutoPaths then
        for _, e in ipairs(GAutoSpecs.AutoPaths) do
            if e.gatetype == "npc" and e.mapid == gl.from and e.tomapid == curScene
               and e.gateposx == gl.gx and e.gateposy == gl.gy then
                matched = true
                break
            end
        end
    end
    if matched then
        GAutoAdapter._cityNames = GAutoAdapter._cityNames or {}
        GAutoAdapter._cityNames[curScene] = gl.name
        GAutoAdapter.Log(string.format("Cong NPC: hoc ten thanh map %d = %s (tu map %d, muon vao %s)",
            curScene, tostring(gl.name), tonumber(gl.from) or -1, tostring(gl.want)))
    end
    GAutoAdapter._gateLearn = nil
end

--- TN-28 (3.4): xoá đếm và kết luận của các cổng NPC (giữ tên đã học). QuenKet() không gọi hàm này.
function GAutoAdapter.QuenCong()
    GAutoAdapter._gateState = {}
    GAutoAdapter._gate = { at = 0, step = 0, key = "" }
    GAutoAdapter._gateLearn = nil
end

--- TN-28 (3.4): trả chuỗi tên các nút thành ở lần đọc cuối của cổng key ("from>to"), để module ghi log.
function GAutoAdapter.CacThanhOCong(key)
    local gs = GAutoAdapter._gateState and GAutoAdapter._gateState[key]
    if gs and type(gs.lastCities) == "string" and gs.lastCities ~= "" then
        return gs.lastCities
    end
    return ""
end

local function GateFormatOpts(opts)
    local parts = {}
    for idx, x in ipairs(opts or {}) do
        table.insert(parts, string.format("[%d] %s/%s/%s %s",
            tonumber(x.i) or idx, tostring(x.kind or ""), tostring(x.script or 0), tostring(x.opt or 0), tostring(x.text or "")))
    end
    if table.getn(parts) == 0 then return "(rong)" end
    return table.concat(parts, " | ")
end

local function GateFinishClickRound(gs, hop, ui, nowMs, optsArg)
    gs.clickRounds = (gs.clickRounds or 0) + 1
    gs.clicks = 0
    if gs.clickRounds >= 3 then
        gs.conclude = "GATE_KHONG_VAO_DUOC"
        gs.concludeAt = nowMs
        if ui and ui.NpcClose and ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
        return "GATE_KHONG_VAO_DUOC"
    end
    local npcTxt = ""
    if optsArg and table.getn(optsArg) > 0 then
        npcTxt = " | NPC: " .. GateFormatOpts(optsArg)
    elseif ui and ui.NpcDialogOpen and ui.NpcDialogOpen() and ui.NpcOptions then
        local curOpts = ui.NpcOptions()
        if table.getn(curOpts) > 0 then npcTxt = " | NPC: " .. GateFormatOpts(curOpts) end
    end
    GAutoAdapter.Log(string.format("Cong NPC %s -> %s: bam 8 lan khong doi map (vong %d/3), nghi 60 giay.%s",
        tostring(hop.mapid), tostring(hop.tomapid), gs.clickRounds, npcTxt))
    if ui and ui.NpcClose and ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
    gs.restStart = nowMs
    gs.restUntil = nowMs + 60000
    return "GATE_CHO_THU_LAI"
end

-- Cổng NPC (vào thành bang...): mở hội thoại NPC đứng ở cổng bằng hàm của game, chọn nút theo tên thành
-- (TN-28) hoặc theo npcmenuindex1 với cổng không phải thành; bấm đủ 3 tham số, hộp xác nhận thì DoConfirm.
GAutoAdapter._gate = GAutoAdapter._gate or { at = 0, step = 0, key = "" }
function GAutoAdapter.UseNpcGate(hop, gx, gy, nowMs)
    nowMs = tonumber(nowMs) or 0
    local g = GAutoAdapter._gate
    local key = tostring(hop.mapid) .. ">" .. tostring(hop.tomapid)
    GAutoAdapter._gateState = GAutoAdapter._gateState or {}
    local gs = GAutoAdapter._gateState[key]
    if not gs then
        gs = { failCount = 0, clicks = 0, clickRounds = 0, lastCities = "" }
        GAutoAdapter._gateState[key] = gs
    end

    -- Kết luận cũ: không mở hộp thoại trong 60 giây, sau đó đọc lại 1 lần. Đồng hồ lùi: đếm lại từ đầu.
    if gs.conclude then
        if not gs.concludeAt or nowMs < gs.concludeAt then
            gs.conclude = nil
            gs.concludeAt = nil
            gs.recheck = nil
            gs.failKind = nil
            gs.failCount = 0
            gs.failFirstAt = nil
            gs.failLastAt = nil
            gs.clicks = 0
            gs.clickRounds = 0
            gs.clickLastAt = nil
        elseif (nowMs - gs.concludeAt) < 60000 then
            return gs.conclude
        else
            gs.conclude = nil
            gs.concludeAt = nil
            gs.recheck = true
            gs.failKind = nil
            gs.failCount = 0
            gs.failFirstAt = nil
            gs.failLastAt = nil
            gs.clicks = 0
            gs.clickRounds = 0
            gs.clickLastAt = nil
        end
    end

    -- Đang nghỉ 60 giây sau 8 lần bấm không đổi map.
    if gs.restUntil then
        if not gs.restStart or nowMs < gs.restStart then
            gs.restUntil = nil
            gs.restStart = nil
            gs.clicks = 0
            gs.clickRounds = 0
            gs.clickLastAt = nil
            gs.failKind = nil
            gs.failCount = 0
            gs.failFirstAt = nil
            gs.failLastAt = nil
        elseif nowMs < gs.restUntil and (gs.restUntil - nowMs) <= 65000 then
            return "GATE_CHO_THU_LAI"
        else
            gs.restUntil = nil
            gs.restStart = nil
            gs.clicks = 0
            gs.clickLastAt = nowMs
        end
    end

    -- Đồng hồ lùi hoặc quá 60 giây không đọc lần nào (trừ lúc đang nghỉ) thì đếm lại từ đầu.
    if (gs.failCount or 0) > 0 and (not gs.failLastAt or nowMs < gs.failLastAt or (nowMs - gs.failLastAt) > 60000) then
        gs.failKind = nil
        gs.failCount = 0
        gs.failFirstAt = nil
        gs.failLastAt = nil
    end
    if ((gs.clicks or 0) > 0 or (gs.clickRounds or 0) > 0)
       and (not gs.clickLastAt or nowMs < gs.clickLastAt or (nowMs - gs.clickLastAt) > 60000) then
        gs.clicks = 0
        gs.clickRounds = 0
        gs.clickLastAt = nil
    end
    if gs.lastOptsLogAt and nowMs < gs.lastOptsLogAt then
        gs.lastOptsLogAt = nil
    end

    local ui = KL3DUI
    if not (ui and ui.NpcFind and ui.NpcTalk and ui.NpcOptions and ui.NpcClick) then return "GATE_KHONG_CO_API" end

    if not ui.NpcDialogOpen() then
        -- Nếu đã bấm đủ 8 lần mà hộp thoại tự đóng nhưng vẫn chưa đổi map: chờ 800 ms rồi chuyển sang nghỉ / kết luận.
        if (gs.clicks or 0) >= 8 then
            if gs.clickLastAt and nowMs >= gs.clickLastAt and (nowMs - gs.clickLastAt) < 800 then
                return "GATE_CHO"
            end
            return GateFinishClickRound(gs, hop, ui, nowMs, nil)
        end
        local npc = ui.NpcFind("", gx, gy, 8)
        if not npc then return "GATE_KHONG_THAY_NPC" end
        g.key, g.step, g.at = key, 0, nowMs
        ui.NpcTalk(npc, nowMs, "gate")
        return "GATE_MO_HOI_THOAI"
    end

    if g.key ~= key or nowMs < g.at or (nowMs - g.at) > 20000 then g.key, g.step, g.at = key, 0, nowMs end
    if (nowMs - g.at) < 800 then return "GATE_CHO" end

    local opts = ui.NpcOptions()
    local btns = {}
    for _, x in ipairs(opts) do
        if x.kind == "id" then table.insert(btns, x) end
    end
    if table.getn(btns) == 0 then
        for _, x in ipairs(opts) do
            if (tonumber(x.script) or 0) > 0 then table.insert(btns, x) end
        end
    end

    local cityList = {}
    local hasCityBtn = false
    for _, x in ipairs(btns) do
        local cn = GAutoAdapter.CityNameOf(x.text)
        if cn then
            hasCityBtn = true
            table.insert(cityList, cn)
        elseif x.text and x.text ~= "" then
            table.insert(cityList, tostring(x.text))
        end
    end
    gs.lastCities = table.concat(cityList, ", ")

    local o, why = nil, "KHONG_CO_NUT"
    if table.getn(btns) > 0 then
        o, why = GAutoAdapter.ChonNutThanh(hop, btns)
    end
    if not o then
        local sig = GateFormatOpts(opts)
        if gs.lastOptsSig ~= sig or not gs.lastOptsLogAt or (nowMs - gs.lastOptsLogAt) >= 60000 then
            gs.lastOptsSig = sig
            gs.lastOptsLogAt = nowMs
            GAutoAdapter.Log(string.format("Cong NPC %s -> %s (%s): %s",
                tostring(hop.mapid), tostring(hop.tomapid), tostring(why or "LOI"), sig))
        end
        if ui.NpcClose then ui.NpcClose() end
        g.step = 0
        g.at = nowMs
        local curKind = hasCityBtn and "city" or "other"
        if gs.recheck then
            gs.recheck = nil
            gs.conclude = (curKind == "city") and "GATE_KHONG_CON_THANH" or "GATE_KHONG_VAO_DUOC"
            gs.concludeAt = nowMs
            return gs.conclude
        end
        if gs.failKind ~= curKind or (gs.failCount or 0) == 0 then
            gs.failKind = curKind
            gs.failCount = 1
            gs.failFirstAt = nowMs
            gs.failLastAt = nowMs
        else
            gs.failCount = gs.failCount + 1
            gs.failLastAt = nowMs
        end
        local elapsed = nowMs - (gs.failFirstAt or nowMs)
        if curKind == "city" and gs.failCount >= 4 and elapsed >= 8000 then
            gs.conclude = "GATE_KHONG_CON_THANH"
            gs.concludeAt = nowMs
            return "GATE_KHONG_CON_THANH"
        elseif curKind == "other" and gs.failCount >= 10 and elapsed >= 30000 then
            gs.conclude = "GATE_KHONG_VAO_DUOC"
            gs.concludeAt = nowMs
            return "GATE_KHONG_VAO_DUOC"
        end
        return "GATE_SAI_DONG"
    end

    -- Chọn được nút -> xoá đếm đọc thất bại
    gs.failKind = nil
    gs.failCount = 0
    gs.failFirstAt = nil
    gs.failLastAt = nil
    gs.recheck = nil

    if g.step == 0 then
        if (gs.clicks or 0) >= 8 then
            return GateFinishClickRound(gs, hop, ui, nowMs, opts)
        end
        g.step, g.at = 1, nowMs
        gs.clicks = (gs.clicks or 0) + 1
        gs.clickLastAt = nowMs
        local cname = GAutoAdapter.CityNameOf(o.text)
        if cname then
            GAutoAdapter._gateLearn = { from = hop.mapid, gx = hop.gateposx, gy = hop.gateposy, want = hop.tomapid, name = cname, at = nowMs }
        else
            GAutoAdapter._gateLearn = nil
        end
        ui.NpcClick(o.i, o.script, o.opt)
        GAutoAdapter.Log(string.format("Cong NPC -> map %s: bam nut %s (%s).", tostring(hop.tomapid), tostring(o.i), tostring(o.text or "")))
        return "GATE_BAM"
    end
    if type(DoConfirm) == "function" then pcall(DoConfirm) end
    g.step = 0
    if (gs.clicks or 0) >= 8 then
        return GateFinishClickRound(gs, hop, ui, nowMs, opts)
    end
    return "GATE"
end

-- ---------------------------------------------------------------------------
-- Lên / xuống thú cưỡi (dùng chung Khoáng-Dược, Thương nhân). want = true lên, false xuống.
-- Trả "READY" (đã đúng trạng thái, hoặc không lên được => cứ đi bộ) hoặc "CASTING" (đang gọi ngựa:
-- KHÔNG ra lệnh chạy, lệnh chạy cắt ngang lúc niệm làm hỏng). Lên ngựa hỏng 2 lần liền (chưa có thú
-- cưỡi, chỗ cấm cưỡi...) thì đi bộ 2 phút rồi mới thử lại.
-- ---------------------------------------------------------------------------
GAutoAdapter._ride = GAutoAdapter._ride or { castUntil = 0, castAt = 0, castWant = false, castHp = 0, anDonAt = 0, anDonWaitUntil = 0, fails = 0, failUntil = 0, lastWhy = "" }
-- Nạp lại (mở lại Auto): bỏ khoá "đi bộ 2 phút" và lý do lỗi cũ để log ghi lại lỗi ngựa của phiên mới
GAutoAdapter._ride.lastWhy = "" GAutoAdapter._ride.failUntil = 0 GAutoAdapter._ride.fails = 0 GAutoAdapter._ride.anDonWaitUntil = 0 GAutoAdapter._ride.dmStep = 0 GAutoAdapter._ride.dmFailUntil = 0
local function ReadCurHpForRide()
    if not Player or type(Player.GetData) ~= "function" then return 0 end
    local ok, hp = pcall(function() return tonumber(Player:GetData("HP")) end)
    return (ok and hp and hp > 0) and hp or 0
end
function GAutoAdapter.Ride(want, nowMs)
    local R = GAutoAdapter._ride
    local ui = KL3DUI
    if not (ui and ui.IsMounted and ui.ToggleMount) then return "READY" end
    -- FIX-22.6: theo dõi đổi map và đồng hồ lùi để không bấm xuống ngựa ngay khi vừa chuyển cảnh / vừa lên ngựa
    if ui.GetScene then
        local sc = ui.GetScene()
        if R.sceneSeen ~= sc then
            R.sceneSeen = sc
            R.sceneAt = nowMs
        elseif R.sceneAt and nowMs < R.sceneAt then
            R.sceneAt = nowMs
        end
    end
    if R.mountOkAt and nowMs < R.mountOkAt then R.mountOkAt = nowMs end
    local m = ui.IsMounted()
    -- Đang chờ 0.35s sau khi bật Sơ Cấp Ẩn Độn (248) để quái mất mục tiêu rồi mới gọi thú cưỡi
    if R.anDonWaitUntil and R.anDonWaitUntil ~= 0 then
        if m == true then
            R.anDonWaitUntil = 0
            return "READY"
        end
        if nowMs >= R.anDonAt and nowMs < R.anDonWaitUntil then
            return "CASTING"
        end
        R.anDonWaitUntil = 0
    end
    if R.castUntil ~= 0 then
        if nowMs < R.castAt then R.castUntil = 0 R.dmStep = 0 end
        if m == R.castWant then
            R.castUntil = 0
            R.fails = 0
            R.dmStep = 0
            if R.castWant then R.mountOkAt = nowMs end
            GAutoAdapter.Log(R.castWant and "Len ngua => OK" or "Xuong ngua => OK")
            GAutoAdapter._mv.lastCmd = nil   -- lệnh chạy cũ đã bị hủy khi niệm: gửi lại ngay
            return "READY"
        end
        -- Phát hiện bị quái đánh cắt ngang niệm thú cưỡi (HP tụt trong lúc niệm) => hủy chờ 4s ngay!
        if R.castWant and R.castHp and R.castHp > 0 then
            local curHp = ReadCurHpForRide()
            if curHp > 0 and curHp < R.castHp then
                R.castUntil = 0
                R.castHp = 0
                local canAnDon = ui.CastAnDon and (not R.anDonAt or nowMs < R.anDonAt or (nowMs - R.anDonAt) >= 30000)
                if canAnDon then
                    local okAd, whyAd = ui.CastAnDon()
                    if okAd then
                        R.anDonAt = nowMs
                        R.anDonWaitUntil = nowMs + 350
                        GAutoAdapter.Log("Ngua: bi danh ngat niem -> bat So Cap An Don (248) roi goi ngua lai.")
                        return "CASTING"
                    end
                    GAutoAdapter.Log("Ngua: bi danh ngat niem, An Don=" .. tostring(whyAd) .. " -> di bo thoat 25 giay.")
                else
                    GAutoAdapter.Log("Ngua: bi danh ngat niem (An Don dang hoi) -> di bo thoat 25 giay.")
                end
                R.fails = 0
                R.failUntil = nowMs + 25000
                return "READY"
            end
        end
        if R.castUntil ~= 0 and nowMs < R.castUntil then return "CASTING" end
        -- FIX-22.6: xuống ngựa hết 1500 ms vẫn cưỡi -> lần thử 2 gỡ buff cưỡi bằng Player:DispelBuffByIndex
        -- (Core.dll chưa có hàm xuống ngựa riêng; Player:DispelBuffByIndex là hàm của chính game, chạy trên luồng game, không thể lỡ tay lên ngựa lại).
        if not R.castWant then
            if (R.dmStep or 0) == 1 then
                local g = GAutoAdapter.DispelRide()
                if string.sub(g, 1, 8) == "GO_BUFF_" and g ~= "GO_BUFF_LOI" then
                    R.dmStep = 2
                    R.castWant = false
                    R.castAt = nowMs
                    R.castUntil = nowMs + 1500
                    return "CASTING"
                end
                R.castUntil = 0
                R.castHp = 0
                R.dmStep = 0
                R.dmFailUntil = nowMs + 3000
                GAutoAdapter.Log("Xuong ngua => loi: het thoi gian cho va go buff that bai (" .. tostring(g) .. ") - nghi 3 giay.")
                return "READY"
            end
            R.castUntil = 0
            R.castHp = 0
            R.dmStep = 0
            R.dmFailUntil = nowMs + 3000
            GAutoAdapter.Log("Xuong ngua => loi: het thoi gian cho ca 2 cach (nut cuoi + go buff) - nghi 3 giay.")
            return "READY"
        end
        R.castUntil = 0
        R.castHp = 0
        GAutoAdapter.Log("Len ngua => loi: het thoi gian cho (bi ngat / cho cam cuoi / dang chien dau)")
        R.fails = R.fails + 1
        if R.fails >= 2 then
            -- 06/12: hay hỏng ngay sau khi đánh quái (quái còn đánh / auto đánh chưa dừng) => chỉ đi bộ 30 s rồi thử lại
            R.fails = 0
            R.failUntil = nowMs + 30000
            GAutoAdapter.Log("Ngua: goi thu cuoi khong duoc 2 lan (bi ngat / dang chien dau / cho nay cam cuoi) - di bo 30 giay.")
        end
        return "READY"
    end
    if m == want then R.dmStep = 0 return "READY" end
    if want then
        if (ui.NmGate and ui.NmGate(nowMs)) or (ui.NmWantHeal and ui.NmWantHeal(nowMs)) then return "CASTING" end
        if R.failUntil ~= 0 and nowMs < R.failUntil and nowMs >= R.failUntil - 120000 then return "READY" end
        -- còn auto đánh (vừa đánh xong) thì tắt trước, không thì gọi ngựa bị ngắt
        if KL3DUI.SetAutoTrain then KL3DUI.SetAutoTrain(false) end
        local act = -1
        if type(KL3D_ActionState) == "function" then pcall(function() act = tonumber(KL3D_ActionState()) or -1 end) end
        if act == 8 or act == 5 then return "READY" end
    else
        -- FIX-22.6: nghỉ 3 s sau khi xuống ngựa hỏng cả 2 cách; chờ 1200 ms sau đổi map hoặc 800 ms sau lên ngựa OK
        if R.dmFailUntil and R.dmFailUntil ~= 0 then
            if nowMs < R.dmFailUntil and (R.dmFailUntil - nowMs) <= 10000 then return "READY" end
            R.dmFailUntil = 0
        end
        if (R.sceneAt and nowMs >= R.sceneAt and (nowMs - R.sceneAt) < 1200)
           or (R.mountOkAt and nowMs >= R.mountOkAt and (nowMs - R.mountOkAt) < 800) then
            return "CASTING"
        end
    end
    local ok, why = ui.ToggleMount()
    if not ok and not want then
        -- không có nút kỹ năng thú cưỡi: gỡ buff cưỡi (Player:DispelBuffByIndex, hàm của chính game trên luồng game)
        local g = GAutoAdapter.DispelRide()
        if string.sub(g, 1, 8) == "GO_BUFF_" and g ~= "GO_BUFF_LOI" then
            if R.lastWhy ~= g then R.lastWhy = g GAutoAdapter.Log("Xuong ngua bang go buff cuoi: " .. g) end
            R.castWant, R.castAt = false, nowMs
            R.dmStep = 2
            R.castUntil = nowMs + 1500
            return "CASTING"
        end
        why = tostring(why) .. "/" .. g
    end
    if not ok then
        if why ~= R.lastWhy then
            R.lastWhy = why
            GAutoAdapter.Log((want and "Len ngua" or "Xuong ngua") .. " => loi: khong bam duoc ky nang thu cuoi (" .. tostring(why) .. ")" .. (want and " - di bo 30 giay." or " - van tiep tuc (noi chuyen / danh khi dang cuoi)."))
        end
        if want then R.failUntil = nowMs + 30000 else R.dmFailUntil = nowMs + 3000 end
        return "READY"
    end
    R.castWant, R.castAt = want, nowMs
    R.dmStep = (not want) and 1 or 0
    R.castHp = want and ReadCurHpForRide() or 0
    GAutoAdapter._mv.lastCmd = nil
    R.castUntil = nowMs + (want and 4000 or 1500)
    return "CASTING"
end

-- Ghi log: KHÔNG gọi ShowSystemInfo (trong Kiếm Long hàm này mở hộp thông báo có nút "Đóng" che hội thoại NPC).
-- Dòng log được xếp hàng, GUI đọc bằng GAutoAdapter.PopLog() và in ra khung log của Auto.
GAutoAdapter.LogQ = GAutoAdapter.LogQ or {}
GAutoAdapter.LogLost = GAutoAdapter.LogLost or 0
function GAutoAdapter.Log(msg)
    local q = GAutoAdapter.LogQ
    table.insert(q, tostring(msg))
    while table.getn(q) > 100 do
        table.remove(q, 1)
        GAutoAdapter.LogLost = (GAutoAdapter.LogLost or 0) + 1
    end
end
function GAutoAdapter.LogLoi(loai, msg)
    local s = tostring(msg)
    s = string.gsub(s, "[" .. string.char(10) .. string.char(13) .. "]", " ")
    if type(loai) == "string" and string.find(loai, "^[A-Z0-9_]+$") then
        GAutoAdapter.Log("[LOI:" .. loai .. "] " .. s)
    else
        GAutoAdapter.Log(s)
    end
end
function GAutoAdapter.PopLog()
    local q = GAutoAdapter.LogQ
    local lost = GAutoAdapter.LogLost or 0
    if table.getn(q) == 0 and lost <= 0 then return nil end
    if lost > 0 then
        table.insert(q, 1, "(mất " .. tostring(lost) .. " dòng log)")
        GAutoAdapter.LogLost = 0
    end
    local n = table.getn(q)
    local out = {}
    local total = 0
    local take = 0
    for i = 1, n do
        local s = tostring(q[i])
        local add = string.len(s) + (take > 0 and 1 or 0)
        if take > 0 and (total + add) > 30000 then break end
        table.insert(out, s)
        total = total + add
        take = take + 1
    end
    if take >= n then
        GAutoAdapter.LogQ = {}
    else
        local rem = {}
        for i = take + 1, n do
            table.insert(rem, q[i])
        end
        GAutoAdapter.LogQ = rem
    end
    __KL3D_OUT = table.concat(out, "\n")
    return __KL3D_OUT
end

-- ---------------------------------------------------------------------------
-- Bộ chạy tuần tra điểm (dùng chung cho Khoáng Dược, Ác Tặc/Ác Bá, Thương nhân)
-- points: { {map=, x=, y=}, ... }; dwellMs: thời gian dừng tại mỗi điểm
-- onArrive(st, pt, nowMs): gọi mỗi chu kỳ khi đang dừng tại điểm
-- ---------------------------------------------------------------------------
GAutoAdapter.Patrol = GAutoAdapter.Patrol or {}
function GAutoAdapter.Patrol.New(name)
    return { name = name, idx = 1, arrivedAt = nil, status = "IDLE", lap = 0 }
end

function GAutoAdapter.Patrol.Step(st, points, dwellMs, nowMs, onArrive, onLeave, tol)
    local n = table.getn(points or {})
    if n == 0 then st.status = "NO_POINTS" return st.status end
    if st.unsticking then
        local us = GAutoAdapter.Unstick(nowMs)
        if us == "UNSTICK_OK" then
            st.unsticking = nil
            st.unstickFails = 0
            st.ketRun = 0
            st.ketX = nil
            st.ketY = nil
            st.ketScene = nil
            st.status = us
            return st.status
        elseif us == "UNSTICK_FAIL" then
            st.unsticking = nil
            st.unstickFails = (st.unstickFails or 0) + 1
            local p = GAutoAdapter.GetPlayerInfo()
            if p then st.ketX, st.ketY, st.ketScene = p.X, p.Y, p.SceneID end
            st.ketCung = true
            st.ketCungAt = nowMs
            st.ketLogAt = nowMs
            local px = p and math.floor(p.X) or math.floor(st.ketX or 0)
            local py = p and math.floor(p.Y) or math.floor(st.ketY or 0)
            local ps = p and p.SceneID or (st.ketScene or -1)
            GAutoAdapter.Log(GN(string.format("Nhân vật kẹt cứng tại (%d,%d) map %d, hãy kéo ra bằng tay.", px, py, ps)))
            GAutoAdapter.ResetStuck()
            st.status = "KET_CUNG"
            return st.status
        else
            st.status = us
            return st.status
        end
    end
    if st.ketCung then
        local p = GAutoAdapter.GetPlayerInfo()
        if p and (p.SceneID ~= st.ketScene or GAutoAdapter.Distance(p.X, p.Y, st.ketX or 0, st.ketY or 0) >= 3.0) then
            st.ketCung = nil
            st.ketCungAt = nil
            st.ketRun = 0
            st.ketX = nil
            st.ketY = nil
            st.ketScene = nil
            GAutoAdapter.ResetStuck()
        else
            if not st.ketCungAt or nowMs < st.ketCungAt then st.ketCungAt = nowMs end
            if (nowMs - st.ketCungAt) >= 120000 then
                st.ketCung = nil
                st.ketCungAt = nil
                st.unsticking = true
                GAutoAdapter._unstick = nil
                st.status = "UNSTICK_DANG_THU"
                return st.status
            end
            if not st.ketLogAt or nowMs < st.ketLogAt or (nowMs - st.ketLogAt) >= 60000 then
                st.ketLogAt = nowMs
                local px = p and math.floor(p.X) or math.floor(st.ketX or 0)
                local py = p and math.floor(p.Y) or math.floor(st.ketY or 0)
                local ps = p and p.SceneID or (st.ketScene or -1)
                GAutoAdapter.Log(GN(string.format("Nhân vật kẹt cứng tại (%d,%d) map %d, hãy kéo ra bằng tay.", px, py, ps)))
            end
            st.status = "KET_CUNG"
            return st.status
        end
    end
    if st.idx > n then st.idx = 1 st.lap = st.lap + 1 end
    local pt = points[st.idx]
    if st.arrivedAt then
        if nowMs < st.arrivedAt then st.arrivedAt = nowMs end
        if onArrive then pcall(onArrive, st, pt, nowMs) end
        if (nowMs - st.arrivedAt) >= dwellMs then
            if onLeave then pcall(onLeave, st, pt, nowMs) end
            st.arrivedAt = nil
            st.idx = st.idx + 1
        end
        st.status = "AT_POINT"
        return st.status
    end
    local ok, state = GAutoAdapter.MoveTo(pt.x, pt.y, pt.map, nowMs, tol)
    if ok and state == "ARRIVED" then
        st.arrivedAt = nowMs
        st.ketRun = 0
        st.ketCung = nil
        st.ketCungAt = nil
        st.ketX = nil
        st.ketY = nil
        st.ketScene = nil
        st.status = "AT_POINT"
    elseif state == "KET_HAN" then
        local p = GAutoAdapter.GetPlayerInfo()
        if p and st.ketX and st.ketY and st.ketScene == p.SceneID and GAutoAdapter.Distance(p.X, p.Y, st.ketX, st.ketY) < 3.0 then
            st.ketRun = (st.ketRun or 0) + 1
        else
            st.ketRun = 1
            if p then st.ketX, st.ketY, st.ketScene = p.X, p.Y, p.SceneID end
        end
        if (st.ketRun or 0) >= 3 then
            st.unsticking = true
            st.ketRun = 0
            GAutoAdapter._unstick = nil
            GAutoAdapter.ResetStuck()
            st.status = "UNSTICK_DANG_THU"
            return st.status
        end
        GAutoAdapter.Log(GN(string.format("Tuần tra: bỏ điểm (%d,%d) không tới được.", math.floor(pt.x or 0), math.floor(pt.y or 0))))
        st.idx = st.idx + 1
        st.arrivedAt = nil
        GAutoAdapter.ResetStuck()
        st.status = "BO_DIEM_KET"
    else
        st.status = state or "MOVING"
    end
    return st.status
end

--- Chạy tới một bản đồ (không cần tọa độ cụ thể): dùng điểm xuất hiện của cổng cuối cùng.
function GAutoAdapter.GoToMap(mapId, nowMs)
    mapId = tonumber(mapId) or -1
    local scene = -1
    pcall(function() scene = tonumber(GetSceneID()) or -1 end)
    if GAutoAdapter._OnGateSceneTick then GAutoAdapter._OnGateSceneTick(scene, nowMs) end
    if mapId < 0 then return false, "BAD_MAP" end
    if scene == mapId then return true, "ARRIVED" end
    local path = GAutoAdapter.FindPathBetweenMaps(scene, mapId)
    if path and table.getn(path) > 0 then
        local last = path[table.getn(path)]
        return GAutoAdapter.MoveTo(last.tomapx, last.tomapy, mapId, nowMs)
    end
    return false, "NO_PATH"
end

--- Mô tả lộ trình chi tiết từng bước cho pop-up "Hướng nào?" (11/12).
--- Trả "BAD" | "SAME" | "NO_PATH" hoặc nhiều dòng ngăn bằng LF (string.char(10)):
---   stt|mapid|mapname|kieu|ghichu|x|y|tomapid|tomapname
function GAutoAdapter.DescribePathEx(fromId, toId, asTrader)
    local fId = tonumber(fromId) or -1
    local tId = tonumber(toId) or -1
    if fId < 0 or tId < 0 then return "BAD" end
    if fId == tId then return "SAME" end

    local oldForce = GAutoAdapter._forceTrader
    local oldUseKL = GAutoAdapter.Config.UseKLGraph
    GAutoAdapter._forceTrader = asTrader and true or nil
    if asTrader then GAutoAdapter.Config.UseKLGraph = true end
    local ok, path = pcall(GAutoAdapter.FindPathBetweenMaps, fId, tId)
    GAutoAdapter._forceTrader = oldForce
    GAutoAdapter.Config.UseKLGraph = oldUseKL

    if not ok or not path then return "NO_PATH" end
    local n = table.getn(path)
    if n == 0 then return "SAME" end

    local function CleanField(s)
        local t = tostring(s or "")
        t = string.gsub(t, "|", " ")
        t = string.gsub(t, string.char(13), " ")
        t = string.gsub(t, string.char(10), " ")
        return t
    end

    local names = (KLMapGraph and KLMapGraph.Scenes) or {}
    local lines = {}
    for i = 1, n do
        local e = path[i]
        local gt = tostring(e.gatetype or "")
        local kieu = gt
        if gt == "kl" or gt == "portal" then kieu = "Đi bộ qua cổng"
        elseif gt == "npc" then kieu = "NPC truyền tống"
        elseif gt == "dt" then kieu = "Dịch trạm"
        elseif gt == "mp" then kieu = "NPC môn phái"
        elseif gt == "xp" then kieu = "Xa phu" end

        local note = tostring(e.label or "")
        if gt == "npc" then
            if e.npcname and e.npcname ~= "" then
                note = (note ~= "") and (note .. " - " .. tostring(e.npcname)) or tostring(e.npcname)
            elseif note == "" and e.tomapid and ((e.tomapid >= 205 and e.tomapid <= 312) or (e.tomapid >= 597 and e.tomapid <= 704)) then
                note = "Vào thành bang"
            end
        end

        local mName = e.mapname or names[e.mapid] or tostring(e.mapid or -1)
        local tName = e.tomapname or names[e.tomapid] or tostring(e.tomapid or -1)
        local row = string.format("%d|%d|%s|%s|%s|%d|%d|%d|%s",
            i,
            tonumber(e.mapid) or -1,
            CleanField(GN(mName)),
            CleanField(GN(kieu)),
            CleanField(GN(note)),
            math.floor(tonumber(e.gateposx) or 0),
            math.floor(tonumber(e.gateposy) or 0),
            tonumber(e.tomapid) or -1,
            CleanField(GN(tName)))
        table.insert(lines, row)
    end
    return table.concat(lines, string.char(10))
end

-- KEEP-01 (mục 9): lùi 5-8 ô khỏi cổng (x,y) rồi trả "LUI_XONG" khi tới nơi hoặc sau tối đa 6 s,
-- còn lại trả "LUI_DANG_DI". Gọi lặp mỗi nhịp.
GAutoAdapter._luiCong = nil
function GAutoAdapter.LuiCong(nowMs, x, y, scene)
    nowMs = tonumber(nowMs) or 0
    local p = GAutoAdapter.GetPlayerInfo()
    if not p then
        GAutoAdapter._luiCong = nil
        return "LUI_XONG"
    end
    local gx = tonumber(x) or p.X
    local gy = tonumber(y) or p.Y
    local sc = tonumber(scene) or p.SceneID
    if p.SceneID ~= sc then
        GAutoAdapter._luiCong = nil
        return "LUI_XONG"
    end
    local key = tostring(sc) .. ":" .. math.floor(gx) .. ":" .. math.floor(gy)
    local lc = GAutoAdapter._luiCong
    if not lc or lc.key ~= key or lc.sc ~= sc then
        local cx, cy = 160, 160
        if type(GetSceneSize) == "function" then
            local okS, w, h = SafeCall(GetSceneSize)
            if okS and tonumber(w) and tonumber(h) and tonumber(w) > 4 and tonumber(h) > 4 then
                cx, cy = tonumber(w) / 2, tonumber(h) / 2
            end
        end
        local dx, dy = cx - gx, cy - gy
        local len = math.sqrt(dx * dx + dy * dy)
        local tx, ty = gx, gy
        if len >= 1.0 then
            tx, ty = GAutoAdapter.NormalizeCoords(gx + dx / len * 7.0, gy + dy / len * 7.0)
        end
        if GAutoAdapter.Distance(gx, gy, tx, ty) < 5.0 then
            local pi = math.pi
            for k = 0, 7 do
                local ang = k * pi / 4
                local ax, ay = GAutoAdapter.NormalizeCoords(gx + math.cos(ang) * 7.0, gy + math.sin(ang) * 7.0)
                if GAutoAdapter.Distance(gx, gy, ax, ay) >= 5.0 then
                    tx, ty = ax, ay
                    break
                end
            end
        end
        lc = { key = key, sc = sc, gx = gx, gy = gy, tx = tx, ty = ty, since = nowMs, lastCmd = nil }
        GAutoAdapter._luiCong = lc
        GAutoAdapter.Log(string.format("Lui cong: lui tu (%d,%d) ve (%d,%d) map %d",
            math.floor(gx), math.floor(gy), math.floor(tx), math.floor(ty), sc))
    end
    if nowMs < lc.since then lc.since = nowMs end
    if GAutoAdapter.Distance(p.X, p.Y, lc.tx, lc.ty) <= 2.0
       or GAutoAdapter.Distance(p.X, p.Y, lc.gx, lc.gy) >= 5.0
       or (nowMs - lc.since) >= 6000 then
        GAutoAdapter._luiCong = nil
        GAutoAdapter._mv.lastCmd = nil
        return "LUI_XONG"
    end
    if not lc.lastCmd or nowMs < lc.lastCmd or (nowMs - lc.lastCmd) >= 1500 then
        lc.lastCmd = nowMs
        if type(AutoRunToTarget) == "function" then
            pcall(AutoRunToTarget, lc.tx, lc.ty)
        end
    end
    return "LUI_DANG_DI"
end

-- Xoá mọi nhớ kẹt của bộ đi đường để tìm lại lộ trình từ đầu.
function GAutoAdapter.QuenKet()
    GAutoAdapter._dt.bad = {}
    GAutoAdapter._dt.ver = (GAutoAdapter._dt.ver or 0) + 1
    GAutoAdapter._mv.noPathKey = nil
    GAutoAdapter._mv.luiCongActive = nil
    GAutoAdapter._mv.luiCongHop = nil
    GAutoAdapter._mv.luiCongTried = nil
    GAutoAdapter._luiCong = nil
    GAutoAdapter._gr.failed = {}
    GAutoAdapter._gr.cur = nil
    GAutoAdapter.ResetStuck()
end
