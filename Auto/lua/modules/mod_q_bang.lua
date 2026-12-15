-- ============================================================================
-- Nhiệm vụ Bang hội theo "chữ" (8 công trình thành bang) - QB-2: làm theo iAuto từng Q (Sandy 05/12:
-- "chọn list giống iAuto, chức năng từng Q y chang"). Phân tích: REA/iAuto/QBang_iAuto.md (Class106.method_7..14).
--
-- Thứ tự chạy: danh sách chữ đã tick theo thứ tự trong GUI (C.Order). Chữ đầu tiên còn lượt được làm cho tới
-- khi nhận hụt 2 lần (NPC không giao nữa) thì sang chữ sau (iAuto không tự chuyển - người dùng tự bỏ tick).
--
-- Đường Core / Lua (nguyên tắc dự án: ưu tiên Core):
--   * Tìm NPC: Core KL3D_FindNpc (KL3DUI.NpcFind). Mở hội thoại: Player:TalkToNpc của game.
--   * Bấm dòng / Continue / Complete / Accept / hủy Q / mua: Lua của game (QuestFrame*, DataPool, EnumAction)
--     vì chưa dò hàm C++ tương ứng (TODO: CGEventRequest / CGMission* qua Core như CGShopSell).
--   * Đánh quái: auto-train của game (KL3DUI.FightStep) với cấu hình hiện tại của nhân vật.
-- Toạ độ / scene / tên NPC lấy theo iAuto (TLBB) => có thể phải chỉnh trên Kiếm Long.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, s:method().
-- ============================================================================
ModQBang = ModQBang or {}
ModQBang.Config = ModQBang.Config or {}
local C = ModQBang.Config
if C.Enabled == nil then C.Enabled = false end
C.Chu = C.Chu or {}              -- C.Chu.XayDung = true ...
C.Order = C.Order or {}          -- { "XayDung", "NghienCuu", ... } thứ tự chạy (GUI)
if C.HuyQP600032 == nil then C.HuyQP600032 = false end     -- iAuto "Hủy Q Binh Môn Phái"
if C.HuyNguyenLieu == nil then C.HuyNguyenLieu = false end -- iAuto "Hủy Q Bang Nguyên Liệu"
if C.TuMua == nil then C.TuMua = true end                  -- iAuto luôn tự mua (Thương hội / Hà Sinh Tài)
C.CityScene = C.CityScene or -1  -- -1 = tự học khi vào thành
if C.DichTram == nil then C.DichTram = true end  -- dùng dịch trạm Lạc Dương/Tô Châu/Đại Lý (tự tắt khi là thương nhân)
if C.DungPhu == nil then C.DungPhu = true end    -- dùng phù dịch chuyển khi có (bảng GAutoAdapter.PHU)
if C.XaPhu == nil then C.XaPhu = false end       -- dùng xa phu (map xa, tốn tiền) - Sandy 06/12 "thêm option"
if C.LuonCuoi == nil then C.LuonCuoi = true end  -- luôn lên ngựa khi chạy Q bang xa > 8 ô (chỉ xuống khi đánh quái)
if C.DuongGame == nil then C.DuongGame = true end -- lộ trình Auto kẹt thì thử đường của game
if C.ChoSauHuyMs == nil then C.ChoSauHuyMs = 300000 end           -- chờ tối đa 5 phút sau khi hủy Q (game ẩn dòng nhận Q)
if C.ChoSauHuyThuLaiMs == nil then C.ChoSauHuyThuLaiMs = 30000 end -- thử nói NPC nhận lại mỗi 30 s trong lúc chờ
ModQBang.QB_VER = "QB-8 tra Q dung chung + log (06/12)"

ModQBang.State = ModQBang.State or {}
-- Nạp lại module (mở lại Auto): bỏ mốc 15 phút và thao tác dở của phiên trước
ModQBang.State.stepAt = nil ModQBang.State.memoAt = nil ModQBang.State.q = nil ModQBang.State.lastLogStatus = nil ModQBang.State.noNpcSince = nil
local function U() return KL3DUI end
-- GUI đọc log Lua theo VISCII (mã game). Chữ có dấu viết trong file này là UTF-8 => ToGame trước khi ghi.
-- Chữ lấy từ game (memo, tên NPC) đã là VISCII => ghi thẳng (tham số raw).
local function Log(msg, raw)
    if not (GAutoAdapter and GAutoAdapter.Log) then return end
    local s = tostring(msg or "")
    if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
    GAutoAdapter.Log(s .. tostring(raw or ""))
end

-- ---------------------------------------------------------------------------
-- Dữ liệu 8 chữ (iAuto): keys = tên Q để dò sổ và dòng hội thoại; ms = mã #{MS_CL_xx} ở một số server
-- ---------------------------------------------------------------------------
ModQBang.CHU = {
    { id = "XayDung",       chu = "Nha",    ten = "Xây Dựng",      keys = { "ây dựng" },                                    ms = "MS_CL_106", x = 100, y = 55, cont = 1, npc = "Trịnh Vô Danh",
      missionId = 1111, scriptIds = { 600035, 600036, 600037, 600038, 600039 } },
    { id = "NghienCuu",     chu = "Nha",    ten = "Nghiên Cứu",    keys = { "nghiên cứu" },                                 ms = "MS_CL_142", x = 100, y = 55, cont = 1, npc = "Trịnh Vô Danh",
      missionId = 1112, scriptIds = { 600040, 600041, 600042, 600043 } },
    { id = "KhuyechTruong", chu = "Trường", ten = "Khuếch Trương", keys = { "mở rộng", "khuếch trương", "khuyếch trương" }, ms = "MS_CL_33",  x = 148, y = 96, cont = 1,
      missionId = 1109, scriptIds = { 600023, 600024, 600025, 600026, 600027 } },
    { id = "ThuongNghiep",  chu = "Thương", ten = "Thương Nghiệp", keys = { "thương nghiệp", "nhiệm vụ chợ" },              ms = "MS_CL_26",  x = 46,  y = 91, cont = 1, npc = "Mộc Dịch", twice = true,
      missionId = 1108, scriptIds = { 600017, 600018, 600019, 600020, 600021 } },
    { id = "CongTrinh",     chu = "Công",   ten = "Công Trình",    keys = { "công trình" },                                 ms = "MS_CL_01",  x = 66,  y = 55, cont = 0,
      missionId = 1105, scriptIds = { 600002, 600003, 600004, 600005, 600006 } },
    { id = "KyThuat",       chu = "Thư",    ten = "Kỹ Thuật",      keys = { "kỹ thuật", "khoa kỹ" },                        ms = "MS_CL_21",  x = 74,  y = 93, cont = 1,
      missionId = 1107, scriptIds = { 600012, 600013, 600014, 600015, 600016 } },
    { id = "PhatTrien",     chu = "Lật",    ten = "Phát Triển",    keys = { "phát triển" },                                 ms = "MS_CL_13",  x = 129, y = 99, cont = 1,
      missionId = 1106, scriptIds = { 600007, 600008, 600009, 600010, 600011 } },
    { id = "QuocPhong",     chu = "Binh",   ten = "Quốc Phòng",    keys = {},                                               ms = "",          x = 135, y = 50, cont = 1, npc = "Võ Đại Uy",
      missionId = 1110, scriptIds = { 600030, 600031, 600032, 600033, 600034, 600044 },
      ids = { 600031, 600032, 600033, 600034, 600044 } },
}
local CHU_BY_ID = {}
for _, c in ipairs(ModQBang.CHU) do CHU_BY_ID[c.id] = c end
ModQBang.DEFAULT_ORDER = { "XayDung", "NghienCuu", "KhuyechTruong", "ThuongNghiep", "CongTrinh", "KyThuat", "PhatTrien", "QuocPhong" }

-- NPC vào thành bang ở 3 thành chính. Kiếm Long = bộ toạ độ "máy chủ loại 2" của iAuto (Class106.cs:41819),
-- khớp Tiên nhân chỉ lộ: Lạc Dương (140,95) Phạm Thuần Nhân "Quản lý bang hội", Tô Châu (224,184) Phạm Thuần Tuý,
-- Đại Lý (182,118) Phạm Thuần Lễ. Toạ độ TLBB (237,236 / 322,264 / 179,121) để làm dự phòng.
-- (06/12: bản trước đi toạ độ TLBB trước => tới chỗ không có NPC bang, nói nhầm NPC khác, kẹt mãi không vào thành.)
ModQBang.GATE = {
    [0] = { { x = 140, y = 95,  name = "Phạm Thuần Nhân" }, { x = 237, y = 236, name = "Phạm Thuần Nhân" } },
    [1] = { { x = 224, y = 184, name = "Phạm Thuần Tuý" },  { x = 322, y = 264, name = "Phạm Thuần Tuý" } },
    [2] = { { x = 182, y = 118, name = "Phạm Thuần Lễ" },   { x = 179, y = 121, name = "Phạm Thuần Lễ" } },
}
-- Thành chính gần nhất theo vùng (map ngoài 0/1/2): vùng Đại Lý 24..29 -> Đại Lý; vùng Tô Châu 4, 30..33 -> Tô Châu;
-- còn lại -> Lạc Dương. (Theo sơ đồ Tiên nhân chỉ lộ: 1 Tô Châu -> 30 Tây Hồ -> 32 Võ Di -> 33 Mai Lĩnh.)
ModQBang.HOME_OF = { [24] = 2, [25] = 2, [26] = 2, [27] = 2, [28] = 2, [29] = 2,
                     [4] = 1, [30] = 1, [31] = 1, [32] = 1, [33] = 1 }
-- Thương hội / Tiền Trang Lạc Dương (dạng "Tìm"): vào qua Kim Lục Gia (205,172) Lạc Dương -> Tôn Tiến Bảo -> "Thương điếm nguyên liệu" (181000/4), lật 11 trang
ModQBang.BANK_SCENES = ModQBang.BANK_SCENES or {}
ModQBang.BANK_SCENES[181] = true   -- Tiền Trang Lạc Dương (xác minh từ log 09/12 17:51)
ModQBang.SHOP_TIM = {
    entryScene = 0, entryX = 205, entryY = 172, entryNpc = "Kim Lục Gia",
    npc = "Tôn Tiến Bảo", x = 65, y = 40, script = 181000, opt = 4, pages = 11,
    exitNpc = "Châu Hoa Vinh", exitX = 62, exitY = 62,
}
ModQBang.HA_SINH_TAI = { x = 95, y = 152, scene = 0, name = "Hà Sinh Tài" }
-- Khuếch Trương: có INFOAIM ở các scene này thì nói với NPC #R..#W, bấm dòng loại 10 (iAuto method_136)
ModQBang.KT_TALK_SCENES = { [9] = true, [10] = true, [11] = true, [12] = true, [13] = true, [14] = true, [15] = true,
                            [16] = true, [17] = true, [284] = true, [615] = true, [731] = true }
-- Phó bản riêng của Q (iAuto, scene TLBB - cần dò lại trên Kiếm Long). walk: điểm đánh/đi; talk: nói NPC gần nhất
ModQBang.SPECIAL = {
    [124] = { ThuongNghiep = { walk = { { 27, 27 } } } },
    [125] = { CongTrinh = { walk = { { 34, 24 }, { 30, 27 } } } },
    [126] = { PhatTrien = { talk = true }, KhuyechTruong = { talk = true } },
    [127] = { KyThuat = { walk = { { 31, 21 }, { 31, 41 } } } },
    [151] = { NghienCuu = { walk = { { 49, 48 } } } },
    [152] = { XayDung = {} }, [153] = { XayDung = {} },
    [154] = { KhuyechTruong = {} },
}
for _, sc in ipairs({ 133, 134, 135, 136, 137, 138, 139, 140, 141, 155 }) do ModQBang.SPECIAL[sc] = { QuocPhong = {} } end
for _, sc in ipairs({ 142, 143, 144, 145, 146, 147, 148, 149, 150 }) do ModQBang.SPECIAL[sc] = { KhuyechTruong = { detu = true } } end

local KEYC = {}  -- cache từ khoá đã đổi mã game + viết thường
local function Keys(list)
    local k = table.concat(list, "|")
    if not KEYC[k] then KEYC[k] = U().K(list) end
    return KEYC[k]
end
local function HasAny(lowText, list)
    for _, w in ipairs(Keys(list)) do
        if w ~= "" and string.find(lowText, w, 1, true) then return true end
    end
    return false
end
-- "bắt đầu bằng" (iAuto StartsWith / IndexOf <= 2)
local function StartsAny(lowText, list)
    for _, w in ipairs(Keys(list)) do
        if w ~= "" then
            local p = string.find(lowText, w, 1, true)
            if p and p <= 3 then return true end
        end
    end
    return false
end

-- ---------------------------------------------------------------------------
-- Sổ nhiệm vụ
-- ---------------------------------------------------------------------------
local function ReadMissions()
    local out = {}
    if not DataPool then return out end
    for i = 0, 19 do
        local ok, name, memo = pcall(function() return DataPool:GetPlayerMission_Memo(i) end)
        if ok and name and tostring(name) ~= "" then
            local id, v0 = -1, 0
            pcall(function() id = tonumber(DataPool:GetPlayerMission_Display(i, 7)) or -1 end)
            pcall(function() v0 = tonumber(DataPool:GetPlayerMission_Variable(i, 0)) or 0 end)
            table.insert(out, { idx = i, name = tostring(name), memo = tostring(memo or ""), id = id, done = (v0 == 1), fail = (v0 == 2) })
        end
    end
    -- 06/12 23:06 log: đứng ở Trịnh Vô Danh mà trạng thái là "NHAN" (không thấy Q Xây dựng trong sổ) => ghi sổ Q mỗi
    -- khi thay đổi để biết tên/mã Q bang thật của Kiếm Long (và có đọc được sổ không).
    local sig = {}
    for _, m in ipairs(out) do
        table.insert(sig, tostring(m.idx) .. ":" .. tostring(m.id) .. ":" .. (m.done and "XONG" or (m.fail and "HONG" or "-")) .. ":" .. m.name)
    end
    local n = table.getn(out)
    local key = tostring(n) .. "#" .. table.concat(sig, " | ")
    local st = ModQBang.State
    if st.bookSig ~= key then
        st.bookSig = key
        if GAutoAdapter and GAutoAdapter.Log then
            GAutoAdapter.Log("Q bang: so Q (Num=" .. tostring(n) .. ", doc duoc " .. table.getn(out) .. "): " .. table.concat(sig, " | "))
        end
    end
    return out
end

local function MissionOf(chu, list)
    for _, m in ipairs(list) do
        if chu.ids then
            for _, id in ipairs(chu.ids) do if m.id == id then return m end end
        else
            local low = U().GL(m.name)
            if HasAny(low, chu.keys) or (chu.ms ~= "" and string.find(m.name, chu.ms, 1, true)) then return m end
        end
    end
    return nil
end

-- Bỏ khoảng trắng + mã màu đầu câu (#W, #R, #Y, #r ...) và đuôi #{BHRW_091224_1} như iAuto.
local function Clean(memo)
    local s = memo or ""
    s = string.gsub(s, "#[rR]?#{BHRW_091224_1}", "")
    for _ = 1, 10 do
        s = string.gsub(s, "^%s+", "")
        if string.sub(s, 1, 1) == "#" and string.find(string.sub(s, 2, 2), "%a") then
            s = string.sub(s, 3)
        else
            break
        end
    end
    s = string.gsub(s, "%s+$", "")
    return s
end

local function ParseAim(memo)
    local _, _, x, y, sc = string.find(memo or "", "_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)")
    if not x then return nil end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc) }
end
local function Between(memo, a, b)
    local _, _, v = string.find(memo or "", a .. "(.-)" .. b)
    return v
end

-- ---------------------------------------------------------------------------
-- Thành bang
-- ---------------------------------------------------------------------------
ModQBang.CITY_SCENES = ModQBang.CITY_SCENES or { [295] = true }  -- thành bang đã biết (295 = Nhạn môn 4 của Sandy)
local function InCity(scene)
    local st = ModQBang.State
    if (tonumber(C.CityScene) or -1) >= 0 then return scene == tonumber(C.CityScene) end
    if st.cityScene and scene == st.cityScene then return true end
    -- 06/12 23:19: sau khi bật lại Auto, State mất cityScene => đang đứng trong thành bang 295 mà tưởng ở ngoài, đi
    -- "về thành" và báo NO_PATH. Nay nhớ thành bang ngoài State (ModQBang.CITY_SCENES, không bị xoá khi bật lại),
    -- và lấy thêm ID thành bang mình / bạn ở ô cấu hình Thương nhân.
    if ModQBang.CITY_SCENES[scene] then return true end
    local tc = ModThuongNhan and ModThuongNhan.Config
    if tc and (scene == tonumber(tc.HomeCityMapId) or scene == tonumber(tc.FriendCityMapId)) and scene >= 0 then return true end
    return scene >= 501 and scene <= 545  -- iAuto Class527.method_2
end

-- Thành bang: đơn vị toạ độ game = vị trí/1.6/1.66 (06/12 23:03, Nhạn môn 4 scene 295: Trịnh Vô Danh game hiện
-- (100,55), GetPos/1.6 = (166,91)). Áp dụng chung cho mọi NPC chữ trong thành bang.
ModQBang.CITY_SCALE = 1.66
KL3DUI.SceneScaleHook = function(sc)
    if InCity(sc) then return ModQBang.CITY_SCALE end
    return nil
end

-- Hàng đợi thao tác cách nhau ~1 s (thay cho Thread.Sleep(999) của iAuto)
local function Queue(list, nowMs)
    local st = ModQBang.State
    st.q = list
    st.qi = 1
    st.qAt = nowMs
    st.qWait = 0
    st.qMove = 0
    st.noNpcSince = nil
    st.qScene = U().GetScene()
end
local function RunQueue(nowMs)
    local st = ModQBang.State
    if not st.q then return false end
    if nowMs < (st.qAt or 0) then return true end
    local f = st.q[st.qi]
    if not f then st.q = nil return false end
    local okc, wait = pcall(f, nowMs)
    if not okc then
        if not st.qErrAt or nowMs - st.qErrAt >= 3000 then
            st.qErrAt = nowMs
            Log("Q bang: lỗi thao tác buoc " .. tostring(st.qi) .. " [" .. tostring(st.qStep or "?") .. "] ", tostring(wait))
        end
        st.q = nil
        return false
    end
    -- 06/12 23:23: ghi mỗi khi bước hàng đợi / kết quả đổi (trước đây im lặng, không biết đứng ở bước nào)
    local tag = tostring(st.qi) .. "/" .. tostring(table.getn(st.q)) .. "=" .. tostring(wait or "xong") .. (st.qTalk and (" " .. st.qTalk) or "")
    if tag ~= st.qLogTag then
        st.qLogTag = tag
        Log("Q bang: buoc " .. tag)
    end
    if st.ketCung or wait == "KET_CUNG" then
        st.q = nil st.qMove = 0 st.qWait = 0
        return false
    end
    if wait == "MOVE" then
        -- đang chạy tới NPC: không tính vào 60 s chờ. Giới hạn riêng ~12 phút (06/12: đi liên map qua dịch trạm / ra
        -- thành bang tới NPC ở map xa mất vài phút; MoveTo tự báo KET_LO_TRINH nếu kẹt thật)
        st.qMove = (st.qMove or 0) + 1
        if st.qMove > 1800 then Log("Q bang: chạy tới NPC quá 12 phút, bỏ lượt này.") st.q = nil st.qMove = 0 return false end
        st.qAt = nowMs + 400
        return true
    end
    st.qMove = 0
    if wait == "WAIT" then
        st.qWait = (st.qWait or 0) + 1
        if st.qWait > 150 then Log("Q bang: thao tác chờ quá lâu, bỏ lượt này.") st.q = nil st.qWait = 0 return false end
        st.qAt = nowMs + 400
        return true
    end
    if wait == "STOP" then st.q = nil st.qWait = 0 return false end
    st.qWait = 0
    st.qTalk = nil
    st.qi = st.qi + 1
    st.qAt = nowMs + 1000
    return true
end

-- Dòng hội thoại: o.t = loại dòng (iAuto Class519.Int32_3), o.script, o.opt
local function Options() return U().NpcOptions() end
local function Kind(o) return tonumber(o.t) or tonumber(o.kind) or -999 end
local function ClickO(o) U().NpcClick(o.i, o.script, o.opt) end
local function ClickWhere(pred)
    for _, o in ipairs(Options()) do
        if pred(o) then ClickO(o) return true end
    end
    return false
end
-- iAuto Class520.method_7(tên Q, {1,3,4}): ưu tiên dòng loại 1/3/4 có chữ tên Q, không có thì dòng nào có chữ đó
local function ClickName(chu)
    local function hit(o)
        local low = U().GL(o.text)
        return HasAny(low, chu.keys) or (chu.ms ~= "" and string.find(o.text, chu.ms, 1, true))
    end
    -- 06/12 ảnh hộp Trịnh Vô Danh: "Xây dựng nhiệm vụ" và "Xây dựng thành thị" đều có chữ "xây dựng" => ưu tiên dòng
    -- có cả "nhiệm vụ" (dòng Q), không bấm nhầm dòng chức năng bang. Áp dụng chung cho mọi NPC Q bang.
    if ClickWhere(function(o) return hit(o) and HasAny(U().GL(o.text), { "nhiệm vụ" }) end) then return true end
    if ClickWhere(function(o) local k = Kind(o) return (k == 1 or k == 3 or k == 4) and hit(o)
        and not HasAny(U().GL(o.text), { "thành thị" }) end) then return true end
    return ClickWhere(function(o) return hit(o) and not HasAny(U().GL(o.text), { "thành thị" }) end)
end
-- 06/12 23:21: bấm "loại 1" mù (iAuto/TLBB) có thể trúng "Trở về thành thị" của Trịnh Vô Danh (bị đưa về Lạc Dương).
-- Bấm theo loại không bao giờ chọn dòng chức năng thành/bang.
local function SafeOpt(o)
    local sc = tonumber(o.script) or 0
    if sc == 805009 or sc == 805012 or sc == 805013 then return false end
    if string.sub(tostring(o.text or ""), 1, 2) == "#{" then return false end
    return not HasAny(U().GL(o.text), { "thành thị", "trở về", "rời khỏi", "rời bang", "giải tán", "cống hiến", "tin nhắn", "thương nghiệp", "thăng cấp" })
end
local function ClickKind(k) return ClickWhere(function(o) return Kind(o) == k and SafeOpt(o) end) end    -- iAuto method_4(k)
local function ClickAllKind(k) for _, o in ipairs(Options()) do if Kind(o) == k and SafeOpt(o) then ClickO(o) end end end
local function ClickScript(sc, op) return ClickWhere(function(o) return o.script == sc and o.opt == op end) end
local function ClickAll() for _, o in ipairs(Options()) do if SafeOpt(o) then ClickO(o) end end end                  -- iAuto method_0
local function Call(name, a)
    local f = _G[name]
    if type(f) ~= "function" then return end
    if a == nil then pcall(f) else pcall(f, a) end
end

-- Chạy tới (x,y,scene) rồi mở hội thoại NPC (tên rỗng = NPC gần điểm nhất). Trả "OPEN" | trạng thái đang đi.
-- NPC tên `nameGame` (VISCII) ở bất cứ đâu trong map đang đứng (Core KL3D_ListNpcs): { x, y } hoặc nil
local function NpcAnywhere(nameGame)
    if not nameGame or nameGame == "" or type(KL3D_ListNpcs) ~= "function" then return nil end
    local ok, s = pcall(KL3D_ListNpcs)
    for _, x2, y2, nm in string.gfind(tostring(ok and s or ""), "(%-?%d+),([%d%.]+),([%d%.]+),([^;]*)") do
        if nm == nameGame then return { x = tonumber(x2), y = tonumber(y2) } end
    end
    return nil
end

local function TalkAt(x, y, scene, name, nowMs, key, near)
    local st0 = ModQBang.State
    st0.qStep = "GetPos"
    local px, py = U().GetPos()
    st0.qStep = "GetScene"
    local cur = U().GetScene()
    -- Toạ độ NPC (nhiều chỗ là dữ liệu iAuto/TLBB) lệch: cùng map mà thấy NPC đúng tên ở chỗ khác thì đi tới đó
    st0.qStep = "NpcFind1"
    if cur == scene and name and name ~= "" and not U().NpcFind(name, x, y, 8) then
        st0.qStep = "NpcAnywhere"
        local a = NpcAnywhere(name)
        if a then x, y = a.x, a.y end
    end
    st0.qStep = "Dist"
    if cur ~= scene or U().Dist(px, py, x, y) > (near or 4) then
        st0.qStep = "MoveTo"
        local _, st = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, name)
        ModQBang.State.qTalk = "di toi " .. math.floor(x) .. "," .. math.floor(y) .. " map " .. tostring(scene) .. " " .. tostring(st)
        if st == "KET_CUNG" then
            st0.ketCung = true
            return "DI_KET_CUNG"
        end
        if st ~= "ARRIVED" then return "DI_" .. tostring(st) end
    end
    ModQBang.State.qTalk = "o NPC " .. math.floor(x) .. "," .. math.floor(y)
    st0.qStep = "NpcDialogOpen"
    if U().NpcDialogOpen() then return "OPEN" end
    -- Sandy 06/12: nói chuyện NPC (nhận/trả Q) KHÔNG xuống ngựa; chỉ xuống ngựa khi đánh quái
    st0.qStep = "NpcFind2"
    local npc = U().NpcFind(name or "", x, y, 8)
    if not npc and name and name ~= "" then npc = U().NpcFind("", x, y, 6) end
    if not npc then return "KHONG_THAY_NPC" end
    st0.qStep = "NpcTalk"
    local okt, why = U().NpcTalk(npc, nowMs, key)
    if okt then return "OPEN" end
    -- 06/12 23:08: đứng ở NPC mà im lặng => ghi mỗi lần gửi lệnh nói chuyện (không ghi khi chỉ đang chờ)
    if why ~= "CHO" then
        Log("Q bang: noi chuyen NPC ", tostring(npc.name) .. " sid " .. tostring(npc.sid) .. " (" .. math.floor(npc.x or 0) .. "," .. math.floor(npc.y or 0) .. ") => " .. tostring(why))
    end
    return "MO_" .. tostring(why)
end

-- Ghi log (để dò dữ liệu Kiếm Long): các dòng hội thoại đang mở / NPC quanh (x,y). Tên/chữ lấy từ game => raw.
local function LogOptions(tag)
    local t = {}
    for _, o in ipairs(Options()) do
        table.insert(t, tostring(o.i) .. ":" .. tostring(o.t) .. ":" .. tostring(o.script) .. "/" .. tostring(o.opt) .. ":" .. tostring(o.text))
    end
    Log("Q bang: " .. tag .. " - các dòng hội thoại: ", table.concat(t, " | "))
end

-- ---------------------------------------------------------------------------
-- QB-09: Bộ lọc dòng hội thoại an toàn ở NPC giao Q trong thành (Q1-Q4, S1-S4)
-- Danh sách từ chặn riêng của Q1 chỉ dùng ở NPC giao Q (không thêm vào SafeOpt dùng chung).
-- ---------------------------------------------------------------------------
local QB_BLOCK_WORDS = {
    "thông tin", "tin tức", "hiện tại", "phương pháp", "giới thiệu",
    "tạo đại cờ", "tu luyện", "tháp", "thăng cấp", "rời", "giải tán", "thoát",
    "thành thị", "trở về", "cống hiến", "tin nhắn",
}

local function IsBlockedByQ1(o)
    local sc = tonumber(o.script) or 0
    if sc == 805009 or sc == 805013 or sc == 805012 or sc == 181000 or sc == 18032 then
        return true
    end
    local txt = tostring(o.text or "")
    if string.sub(txt, 1, 2) == "#{" and not (sc >= 600000 and sc <= 600999) then
        return true
    end
    if HasAny(U().GL(txt), QB_BLOCK_WORDS) then
        return true
    end
    return false
end

-- Bộ lọc dòng an toàn ở NPC giao Q (Q1).
-- Lưu ý 600046/4 (#{BHSJ_081014_05}): script 600046 nằm trong dải 600xxx nhưng opt=4, loại t=6 không phải dòng Q
-- => Quy tắc 1 chỉ nhận khi o.opt == -1 HOẶC loại dòng o.t là 3/10 (đúng dạng dòng Q trong log).
local function IsQuestLine(o, chu)
    if IsBlockedByQ1(o) then return false end
    local sc = tonumber(o.script) or 0
    local op = tonumber(o.opt)
    local k = Kind(o)
    if sc >= 600000 and sc <= 600999 and (op == -1 or k == 3 or k == 10) then
        return true
    end
    local txt = tostring(o.text or "")
    local low = U().GL(txt)
    if chu and HasAny(low, { "nhiệm vụ" }) then
        if (chu.keys and table.getn(chu.keys) > 0 and HasAny(low, chu.keys))
           or (chu.ms and chu.ms ~= "" and string.find(txt, chu.ms, 1, true)) then
            return true
        end
    end
    if k == 10 and chu and chu.id == "KhuyechTruong" then
        return true
    end
    return false
end

-- Nhận biết hộp đang ở menu chính của NPC giao Q (còn dòng chức năng 805009/805013/805012 hoặc loại 6/7/11)
local function IsGiverMainMenu(opts)
    local list = opts or Options()
    for _, o in ipairs(list) do
        local sc = tonumber(o.script) or 0
        local k = Kind(o)
        if sc == 805009 or sc == 805013 or sc == 805012 or k == 6 or k == 7 or k == 11 then
            return true
        end
    end
    return false
end

local function HasAnyQuestLine(opts, chu)
    local list = opts or Options()
    for _, o in ipairs(list) do
        if IsQuestLine(o, chu) then return true end
    end
    return false
end

local function LogGiverMenuOnce(chu, opts)
    local list = opts or Options()
    if table.getn(list) == 0 then return end
    local st = ModQBang.State
    st.giverMenuLogged = st.giverMenuLogged or {}
    local key = (chu and chu.npc) or (chu and chu.id) or "unknown"
    if not st.giverMenuLogged[key] then
        st.giverMenuLogged[key] = true
        local label = (chu and chu.npc) or (chu and chu.ten) or key
        LogOptions("menu NPC giao Q " .. tostring(label))
    end
end

local function LogBlockedOpt(o)
    local st = ModQBang.State
    st.blockedOptLogged = st.blockedOptLogged or {}
    local sc = tostring(o.script)
    local op = tostring(o.opt)
    local txt = tostring(o.text or "")
    local key = sc .. "/" .. op .. ":" .. txt
    if not st.blockedOptLogged[key] then
        st.blockedOptLogged[key] = true
        Log("Q bang: chặn bấm dòng chức năng bang: " .. sc .. "/" .. op .. ":", txt)
    end
end

local function LogBlockedInMenu(opts, chu)
    for _, o in ipairs(opts) do
        if not IsQuestLine(o, chu) then
            local k = Kind(o)
            local txt = tostring(o.text or "")
            local low = U().GL(txt)
            local keyHit = chu and ((chu.keys and table.getn(chu.keys) > 0 and HasAny(low, chu.keys))
                or (chu.ms and chu.ms ~= "" and string.find(txt, chu.ms, 1, true)))
            if keyHit or k == 1 or k == 2 or k == 3 then
                LogBlockedOpt(o)
            end
        end
    end
end

-- Nếu đang ở menu chính của NPC giao Q mà không có dòng Q nào: không bấm, log 1 lần, đóng hộp.
local function SkipMainMenuIfNoQuest(chu)
    local opts = Options()
    if table.getn(opts) == 0 then return false end
    LogGiverMenuOnce(chu, opts)
    if IsGiverMainMenu(opts) and not HasAnyQuestLine(opts, chu) then
        LogBlockedInMenu(opts, chu)
        Log("Q bang: " .. tostring(chu and chu.ten or "") .. " - menu chính không có dòng Q, không bấm thử, đóng hộp.")
        U().NpcClose()
        return true
    end
    return false
end

-- S1: bản mới riêng cho NPC giao Q, chỉ có bước 1 (khớp keys/ms VÀ có "nhiệm vụ") và thoả IsQuestLine (hoặc trang Q)
local function ClickNameQ(chu)
    local opts = Options()
    local onMain = IsGiverMainMenu(opts)
    local function keyHit(o)
        local txt = tostring(o.text or "")
        local low = U().GL(txt)
        return (chu.keys and table.getn(chu.keys) > 0 and HasAny(low, chu.keys))
            or (chu.ms and chu.ms ~= "" and string.find(txt, chu.ms, 1, true))
    end
    for _, o in ipairs(opts) do
        local low = U().GL(o.text)
        if keyHit(o) and HasAny(low, { "nhiệm vụ" }) then
            if IsQuestLine(o, chu) or (not onMain and not IsBlockedByQ1(o)) then
                ClickO(o)
                return true
            else
                LogBlockedOpt(o)
            end
        elseif onMain and keyHit(o) and not IsQuestLine(o, chu) then
            LogBlockedOpt(o)
        end
    end
    return false
end

local function ClickKindQ(k, chu)
    local opts = Options()
    local onMain = IsGiverMainMenu(opts)
    for _, o in ipairs(opts) do
        if Kind(o) == k then
            if IsQuestLine(o, chu) or (not onMain and SafeOpt(o) and not IsBlockedByQ1(o)) then
                ClickO(o)
                return true
            elseif onMain then
                LogBlockedOpt(o)
            end
        end
    end
    return false
end

local function ClickAllKindQ(k, chu)
    local opts = Options()
    local onMain = IsGiverMainMenu(opts)
    for _, o in ipairs(opts) do
        if Kind(o) == k then
            if IsQuestLine(o, chu) or (not onMain and SafeOpt(o) and not IsBlockedByQ1(o)) then
                ClickO(o)
            elseif onMain then
                LogBlockedOpt(o)
            end
        end
    end
end

local function ClickAllQ(chu)
    local opts = Options()
    local onMain = IsGiverMainMenu(opts)
    for _, o in ipairs(opts) do
        if IsQuestLine(o, chu) or (not onMain and SafeOpt(o) and not IsBlockedByQ1(o)) then
            ClickO(o)
        elseif onMain then
            LogBlockedOpt(o)
        end
    end
end

-- Q4: phòng hờ - nếu khung tin tức bang đang hiện thì ẩn bằng this:Hide(), KHÔNG bấm nút nào trong khung
local function HideGuildInfoIfOpen()
    if not (U().EnvVisible) then return end
    local st = ModQBang.State
    if not st.guildEnvScanned then
        local found = {}
        for k, v in pairs(_G) do
            if type(k) == "string" and type(v) == "table" and v.this and string.sub(k, -4) == "_Env" then
                local lk = string.lower(k)
                if string.find(lk, "guild", 1, true)
                   and (string.find(lk, "detail", 1, true) or string.find(lk, "info", 1, true)) then
                    table.insert(found, k)
                end
            end
        end
        st.guildEnvNames = found
        st.guildEnvScanned = true
    end
    if not st.guildEnvNames or table.getn(st.guildEnvNames) == 0 then return end
    st.guildEnvLogged = st.guildEnvLogged or {}
    for _, envName in ipairs(st.guildEnvNames) do
        if U().EnvVisible(envName) == true then
            if not st.guildEnvLogged[envName] then
                st.guildEnvLogged[envName] = true
                Log("Q bang: phát hiện khung tin tức bang đang mở (" .. envName .. "), tự ẩn bằng this:Hide().")
            end
            local env = _G[envName]
            if type(env) == "table" and env.this then
                pcall(function() env.this:Hide() end)
            end
        end
    end
end
local function LogNpcsNear(tag, x, y, r)
    if type(KL3D_ListNpcs) ~= "function" then return end
    local ok, s = pcall(KL3D_ListNpcs)
    local t = {}
    for _, x2, y2, nm in string.gfind(tostring(ok and s or ""), "(%-?%d+),([%d%.]+),([%d%.]+),([^;]*)") do
        local nx, ny = tonumber(x2), tonumber(y2)
        if nm ~= "" and nx and U().Dist(nx, ny, x, y) <= (r or 30) then
            table.insert(t, nm .. "(" .. math.floor(nx) .. "," .. math.floor(ny) .. ")")
        end
    end
    Log("Q bang: " .. tag .. " - NPC quanh (" .. x .. "," .. y .. "): ", table.concat(t, ", "))
end

-- ---------------------------------------------------------------------------
-- Vào thành bang qua NPC bang ở Lạc Dương / Tô Châu / Đại Lý (iAuto method_387)
-- ---------------------------------------------------------------------------
local function IsEnterLine(o)
    if string.find(o.text, "BHCS_090219_07", 1, true) then return true end
    return HasAny(U().GL(o.text), { "vào thành", "về thành bang", "về bang", "thành thị bang", "đến thành bang", "dịch chuyển" })
end
local InBank, ExitBank

local function GoCity(nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    -- Đang ở Tiền Trang Lạc Dương (map 181): ra khỏi Tiền Trang về Lạc Dương trước rồi mới vào thành bang
    if InBank and InBank(scene) then
        return "RA_TIEN_TRANG_" .. ExitBank(nowMs)
    end
    -- Phù về thành bang (nếu có trong bảng PHU với to = "BANG") dùng trước
    local ph = GAutoAdapter.UsePhuTo and GAutoAdapter.UsePhuTo("BANG", nowMs)
    if ph then
        if ph == "PHU_DUNG" then st.waitCityFrom = scene end
        return "PHU_" .. ph
    end
    local home = ModQBang.GATE[scene] and scene or ModQBang.NearestCity(scene)
    if scene ~= home then
        local _, s = GAutoAdapter.GoToMap(home, nowMs)
        return "VE_THANH_" .. tostring(s)
    end
    -- vừa bấm "Vào thành", map đang tải: chờ tối đa 10 s, không tìm lại NPC bang (log 23:21 "không thấy NPC bang")
    if st.waitCityFrom == scene and st.waitCityAt and nowMs - st.waitCityAt < 10000 then return "CHO_VAO_THANH" end
    local gates = ModQBang.GATE[home]
    st.gateAlt = st.gateAlt or 1
    local g = gates[st.gateAlt] or gates[1]
    local nameG = U().ToGame(g.name)
    -- Nói với đúng NPC bang (theo tên). Không lấy NPC bất kỳ gần điểm: bản cũ hay nói nhầm NPC khác rồi kẹt.
    if not U().NpcDialogOpen() then
        local px, py = U().GetPos()
        if U().Dist(px, py, g.x, g.y) > 4 then
            local _, s = GAutoAdapter.MoveTo(g.x, g.y, home, nowMs, 3)
            if s ~= "ARRIVED" then return "GATE_DI_" .. tostring(s) end
        end
        -- NPC vào thành bang: không cần xuống ngựa (Sandy 06/12)
        local npc = U().NpcFind(nameG, g.x, g.y, 10)
        if not npc then
            LogNpcsNear("không thấy NPC bang " .. g.name, g.x, g.y, 20)
            st.gateFail = (st.gateFail or 0) + 1
            st.gateAlt = (st.gateAlt == 1) and 2 or 1
            if st.gateFail >= 4 then st.gateFail = 0 return "KHONG_VAO_DUOC_THANH_BANG" end
            return "GATE_DOI_TOA_DO"
        end
        local okt, why = U().NpcTalk(npc, nowMs, "qb_gate")
        if not okt then return "GATE_MO_" .. tostring(why) end
    end
    if ClickWhere(IsEnterLine) then
        st.waitCityFrom = scene
        st.waitCityAt = nowMs
        st.gateFail = 0
        return "VAO_THANH"
    end
    LogOptions("NPC bang không có dòng Vào thành")
    U().NpcClose()
    st.gateFail = (st.gateFail or 0) + 1
    if st.gateFail >= 4 then st.gateFail = 0 return "KHONG_VAO_DUOC_THANH_BANG" end
    return "GATE_KHONG_CO_DONG_VAO_THANH"
end

-- ---------------------------------------------------------------------------
-- Chọn thành chính (Sandy 06/12): về bang / ra khỏi bang đều qua 1 trong 3 thành Lạc Dương, Tô Châu, Đại Lý,
-- chọn thành ít bước nhất theo sơ đồ (đã gồm dịch trạm giữa 3 thành, trừ khi đang là thương nhân).
-- ---------------------------------------------------------------------------
local function Hops(a, b)
    if a == b then return 0 end
    local path = GAutoAdapter.FindPathBetweenMaps(a, b)
    if not path then return nil end
    return table.getn(path)
end
-- Thành gần nhất để VỀ bang từ scene đang đứng (hoà thì theo vùng HOME_OF)
function ModQBang.NearestCity(scene)
    local pref = ModQBang.HOME_OF[scene] or 0
    local best, bh = pref, Hops(scene, pref) or 999
    for c = 0, 2 do
        local h = Hops(scene, c)
        if h and h < bh then best, bh = c, h end
    end
    return best
end
-- Thành nên RA từ thành bang để tới scene đích nhanh nhất
function ModQBang.CityToward(dest)
    local pref = ModQBang.HOME_OF[dest] or 0
    if dest == 0 or dest == 1 or dest == 2 then return dest end
    local best, bh = pref, Hops(pref, dest) or 999
    for c = 0, 2 do
        local h = Hops(c, dest)
        if h and h < bh then best, bh = c, h end
    end
    return best
end

-- ---------------------------------------------------------------------------
-- RA KHỎI THÀNH BANG (sơ đồ Tiên nhân chỉ lộ không có thành bang nên MoveTo không tự ra được).
-- 1) Phù tới thành chính hợp đích; 2) NPC ra thành: ModQBang.CITY_EXIT nếu đã biết, không thì thử NPC "Phạm Thuần..."
-- rồi NPC gần điểm vào thành; bấm dòng có tên thành muốn tới (không có thì thành chính bất kỳ, hoặc mở menu
-- "rời thành / trở về / dịch chuyển"). Không được thì ghi các dòng + NPC quanh rồi thử NPC khác; hết thì dừng.
-- CHƯA xác nhận NPC ra thành của Kiếm Long (DEMO) - Sandy cho tên/toạ độ thì điền vào CITY_EXIT.
-- ---------------------------------------------------------------------------
-- Sandy 06/12: ở chữ Nha có Trịnh Vô Danh, dòng "Trở về thành thị" đưa tới các thành. (Thành môn phía nam có điểm
-- dịch chuyển ra map ngoài - chưa dùng vì chưa biết ra map nào.) Toạ độ lấy từ danh sách NPC trong map.
ModQBang.CITY_EXIT = { name = "Trịnh Vô Danh", x = 100, y = 55 }   -- 08/12: thêm toạ độ (Sandy xác nhận 06/12). Chỉ tên thì đứng xa (chữ Trường 148,95) không thấy ông trong danh sách đối tượng => KHONG_RA_DUOC_THANH_BANG
ModQBang.EXIT_NAME_KEYS = { "phạm thuần", "quản lý bang", "dịch chuyển", "truyền tống" }
ModQBang.EXIT_OPT = { script = 805009, opt = 29 }  -- "Trở về thành thị" của Trịnh Vô Danh (#{BHCS_090226_10})
ModQBang.EXIT_MENU_KEYS = { "trở về thành thị", "về thành thị", "rời thành", "ra khỏi", "rời khỏi thành", "trở về", "dịch chuyển", "truyền tống" }
ModQBang.EXIT_NEVER_KEYS = { "giải tán", "rời bang", "thoát bang", "hủy", "thôi", "kết thúc" }

local function ListNpcs()
    local out = {}
    if type(KL3D_ListNpcs) ~= "function" then return out end
    local ok, s = pcall(KL3D_ListNpcs)
    for sid, x2, y2, nm in string.gfind(tostring(ok and s or ""), "(%-?%d+),([%d%.]+),([%d%.]+),([^;]*)") do
        if nm ~= "" then table.insert(out, { sid = tonumber(sid), x = tonumber(x2), y = tonumber(y2), name = nm }) end
    end
    return out
end

local function ListNpcsRaw()
    local out = {}
    if type(KL3D_ListNpcs) ~= "function" then return out end
    local ok, s = pcall(KL3D_ListNpcs)
    for sid, x2, y2, nm in string.gfind(tostring(ok and s or ""), "(%-?%d+),([%d%.]+),([%d%.]+),([^;]*)") do
        table.insert(out, { sid = tonumber(sid), x = tonumber(x2), y = tonumber(y2), name = nm or "" })
    end
    return out
end

-- Danh sách NPC thử ra thành (đã xếp): CITY_EXIT, NPC tên khớp EXIT_NAME_KEYS, rồi NPC gần điểm vào thành (<= 25 ô)
local function ExitCandidates()
    local st = ModQBang.State
    local out = {}
    local ce = ModQBang.CITY_EXIT
    if ce and ce.name then
        local nm = U().ToGame(ce.name)
        local a = (ce.x and ce) or NpcAnywhere(nm)
        if a then table.insert(out, { name = nm, x = a.x, y = a.y }) end
    end
    local sp = st.citySpawn
    local px, py = U().GetPos()
    local ox, oy = (sp and sp.x) or px, (sp and sp.y) or py
    local named, near = {}, {}
    for _, n in ipairs(ListNpcs()) do
        local d = U().Dist(n.x, n.y, ox, oy)
        n.d = d
        if HasAny(U().GL(n.name), ModQBang.EXIT_NAME_KEYS) then table.insert(named, n)
        elseif d <= 25 then table.insert(near, n) end
    end
    table.sort(named, function(a, b) return a.d < b.d end)
    table.sort(near, function(a, b) return a.d < b.d end)
    for _, n in ipairs(named) do table.insert(out, n) end
    for _, n in ipairs(near) do table.insert(out, n) end
    return out
end

local function ExitCity(dest, nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    local want = ModQBang.CityToward(dest)
    local E = st.exit
    if not E or E.scene ~= scene or not E.since or nowMs < E.since or nowMs - E.since > 300000 then
        E = { scene = scene, since = nowMs, ci = 1, tried = 0 }
        st.exit = E
    end
    -- 1) Phù tới thành chính: thành muốn tới trước, rồi 2 thành kia
    if GAutoAdapter.UsePhuTo then
        local r = GAutoAdapter.UsePhuTo(want, nowMs)
        for c = 0, 2 do if not r and c ~= want then r = GAutoAdapter.UsePhuTo(c, nowMs) end end
        if r then return "PHU_" .. r end
    end
    -- 2) NPC ra thành
    if E.clickAt then
        if nowMs - E.clickAt < 10000 then
            if nowMs - E.clickAt > 800 then Call("DoConfirm") end
            return "CHO_RA_THANH"
        end
        E.clickAt = nil
        E.ci = E.ci + 1
    end
    if not E.list then E.list = ExitCandidates() end
    local c = E.list[E.ci]
    if not c then
        local lx, ly = U().GetPos()
        LogNpcsNear("không tìm được NPC ra thành bang", math.floor(lx), math.floor(ly), 60)
        st.exit = nil
        st.exitStop = true   -- có thể đang chạy trong hàng đợi (trạng thái không lên tới Step): Step đọc cờ này để dừng
        return "KHONG_RA_DUOC_THANH_BANG"
    end
    local wantName = U().GL(U().ToGame(GAutoAdapter.CITY_NAME[want] or ""))
    if not U().NpcDialogOpen() then
        local px, py = U().GetPos()
        if U().Dist(px, py, c.x, c.y) > 3 then
            local _, s = GAutoAdapter.MoveTo(c.x, c.y, scene, nowMs, 3)
            if s ~= "ARRIVED" then return "DI_NPC_" .. tostring(s) end
        end
        local npc = U().NpcFind(c.name, c.x, c.y, 4)   -- NPC dịch chuyển: không cần xuống ngựa (Sandy 06/12)
        if not npc then E.ci = E.ci + 1 return "KHONG_THAY_" .. tostring(c.name) end
        E.openAt = nil
        local okt, why = U().NpcTalk(npc, nowMs, "qb_exit")
        if not okt and why ~= "OK" and why ~= "CHO" then
            E.talkFail = (E.talkFail or 0) + 1
            if E.talkFail >= 3 then E.talkFail = 0 E.ci = E.ci + 1 end
        end
        return "NOI_" .. tostring(why)
    end
    if not E.openAt then E.openAt = nowMs return "CHO_HOI_THOAI" end
    if nowMs - E.openAt < 800 then return "CHO_HOI_THOAI" end
    local opts = Options()
    local function ok(o) return not HasAny(U().GL(o.text), ModQBang.EXIT_NEVER_KEYS) end
    -- 09/12 log 18:35:48 xác minh thật: 805009/11 = Lạc Dương (0), 805009/28 (#{BHCS_090219_03}) = Tô Châu (1), 805009/27 (#{BHCS_090219_02}) = Đại Lý (2).
    local wantOpt = (want == 0 and 11) or (want == 1 and 28) or (want == 2 and 27) or -1
    local wantTag = (want == 1 and "BHCS_090219_03") or (want == 2 and "BHCS_090219_02") or ""
    local pick = nil
    for _, o in ipairs(opts) do
        if ok(o) and (
            (tonumber(o.script) == 805009 and tonumber(o.opt) == wantOpt)
            or (wantTag ~= "" and string.find(tostring(o.text), wantTag, 1, true))
            or (wantName ~= "" and string.find(U().GL(o.text), wantName, 1, true))
        ) then
            pick = o
            break
        end
    end
    if not pick then
        for _, o in ipairs(opts) do
            local low = U().GL(o.text)
            for k = 0, 2 do
                local nm = U().GL(U().ToGame(GAutoAdapter.CITY_NAME[k]))
                if not pick and ok(o) and string.find(low, nm, 1, true) then pick = o end
            end
        end
    end
    if pick then
        ClickO(pick)
        E.clickAt = nowMs
        E.openAt = nil
        local toG = (U() and U().ToGame) or function(s) return s end
        if GAutoAdapter and GAutoAdapter.Log then
            GAutoAdapter.Log(
                toG("Q bang: ra thành bang qua NPC ")
                .. tostring(c.name)
                .. " (" .. math.floor(c.x) .. "," .. math.floor(c.y) .. "), "
                .. toG("thành đích=" .. tostring(GAutoAdapter.CITY_NAME[want] or want) .. ", dòng: ")
                .. tostring(pick.text)
            )
        end
        return "BAM_RA_THANH"
    end
    if (E.menu or 0) < 2 then
        -- 06/12 23:28 log: dòng "Trở về thành thị" của Trịnh Vô Danh trong danh sách là mã chuỗi "#{BHCS_090226_10}"
        -- (script 805009, lựa chọn 29), chưa đổi ra chữ => tìm theo mã này trước.
        for _, o in ipairs(opts) do
            if string.find(tostring(o.text), "BHCS_090226_10", 1, true)
                or (tonumber(o.script) == ModQBang.EXIT_OPT.script and tonumber(o.opt) == ModQBang.EXIT_OPT.opt) then
                ClickO(o)
                E.menu = (E.menu or 0) + 1
                E.openAt = nowMs
                Log("Q bang: ra thành bang - mở menu Trở về thành thị (", tostring(o.script) .. "/" .. tostring(o.opt) .. ")")
                return "MO_MENU"
            end
        end
        -- theo thứ tự từ khoá ("trở về thành thị" trước), không bấm nhầm "Xây dựng thành thị"
        for _, k in ipairs(ModQBang.EXIT_MENU_KEYS) do
            for _, o in ipairs(opts) do
                if ok(o) and HasAny(U().GL(o.text), { k }) then
                    ClickO(o)
                    E.menu = (E.menu or 0) + 1
                    E.openAt = nowMs
                    Log("Q bang: ra thành bang - mở menu: ", tostring(o.text))
                    return "MO_MENU"
                end
            end
        end
    end
    LogOptions("NPC " .. tostring(c.name) .. " không có dòng ra thành")
    U().NpcClose()
    E.menu = 0
    E.ci = E.ci + 1
    return "THU_NPC_KHAC"
end

-- Đang ở Tiền Trang Lạc Dương? (nhớ scene sau khi vào qua Kim Lục Gia, hoặc tên map có "tiền trang")
InBank = function(scene)
    if scene < 0 or scene == 0 or scene == 1 or scene == 2 or InCity(scene) then return false end
    if ModQBang.BANK_SCENES[scene] then return true end
    local nm = (U().SceneName and U().SceneName()) or ""
    if nm ~= "" and HasAny(U().GL(nm), { "tiền trang", "tien trang" }) then
        ModQBang.BANK_SCENES[scene] = true
        return true
    end
    return false
end

-- Rời Tiền Trang về Lạc Dương: ưu tiên cổng thoát (KL3D_ListTransports), nếu không có cổng thì tìm NPC cửa ra
-- (bỏ qua Tôn Tiến Bảo, pet của mình và các NPC đã thử mà không có dòng rời Tiền Trang).
ExitBank = function(nowMs)
    local st = ModQBang.State
    local sc = U().GetScene()
    local px, py = U().GetPos()
    st.bankBadExit = st.bankBadExit or {}
    if GAutoAdapter.ListTransports then
        local tps = GAutoAdapter.ListTransports(sc, nowMs)
        local best, bd = nil, 1e9
        for _, t in ipairs(tps) do
            local d = U().Dist(px, py, t.x, t.y)
            if d < bd then bd = d best = t end
        end
        if best then
            if st.bankExitLog ~= sc then
                st.bankExitLog = sc
                Log(string.format("Q bang: rời Tiền Trang (map %d) qua cổng (%.0f,%.0f)", sc, best.x, best.y))
            end
            GAutoAdapter.MoveTo(best.x, best.y, sc, nowMs, 1)
            return "DI_CONG_RA"
        end
    end
    if U().NpcDialogOpen() then
        local hit = ClickWhere(function(o)
            local lt = U().GL(o.text)
            if HasAny(lt, { "nguyên liệu", "kim nguyên bảo", "knb" }) then return false end
            return HasAny(lt, { "lạc dương", "rời khỏi", "ra ngoài", "trở về", "quay về", "rời tiền trang", "ra khỏi" })
        end)
        if hit then
            Log("Q bang: thoát Tiền Trang - bấm dòng: ", hit.text)
            return "BAM_RA"
        end
        if st.bankExitNpc then
            st.bankBadExit[st.bankExitNpc] = true
            LogOptions("NPC trong Tiền Trang không có dòng ra (sid " .. tostring(st.bankExitNpc) .. ")")
            st.bankExitNpc = nil
        end
        U().NpcClose()
        return "DONG_NPC_SAI"
    end
    local spx = ModQBang.SHOP_TIM.exitX or (st.bankSpawn and st.bankSpawn.x) or 62
    local spy = ModQBang.SHOP_TIM.exitY or (st.bankSpawn and st.bankSpawn.y) or 62
    -- Đã biết chính xác NPC thoát Tiền Trang là Châu Hoa Vinh tại (62, 62):
    -- Khi đang đứng ở Tôn Tiến Bảo (65,40) cách 22 ô thì Châu Hoa Vinh chưa nằm trong AOI => chạy thẳng tới (62, 62) trước,
    -- không bấm nhầm sang Tiền phu nhân / Mạc Tầm / Hổ Bảo Bảo!
    local exitNpc = U().NpcFind(U().ToGame(ModQBang.SHOP_TIM.exitNpc or "Châu Hoa Vinh"), spx, spy, 20)
    if exitNpc then
        if U().Dist(px, py, exitNpc.x, exitNpc.y) > 4 then
            GAutoAdapter.MoveTo(exitNpc.x, exitNpc.y, sc, nowMs, 3)
            return "DI_CHAU_HOA_VINH"
        end
        st.bankExitNpc = exitNpc.sid
        U().NpcTalk(exitNpc, nowMs, "qb_bank_exit")
        return "NOI_CHAU_HOA_VINH"
    end
    if U().Dist(px, py, spx, spy) > 4 then
        GAutoAdapter.MoveTo(spx, spy, sc, nowMs, 3)
        return "DI_CHAU_HOA_VINH"
    end
    local npcs = ListNpcs()
    local skip = (U().MyPetNames and U().MyPetNames()) or {}
    local ttbLow = U().GL(U().ToGame(ModQBang.SHOP_TIM.npc))
    local pick, bestScore = nil, 1e9
    for _, n in ipairs(npcs) do
        local ln = U().GL(n.name or "")
        if not skip[n.name] and not st.bankBadExit[n.sid] and not string.find(ln, ttbLow, 1, true) then
            local prio = HasAny(ln, { "châu hoa vinh", "kim lục gia", "tiếp ứng", "lạc dương", "truyền tống", "cửa" }) and 0 or 500
            local score = prio + U().Dist(spx, spy, n.x, n.y)
            if score < bestScore then bestScore = score pick = n end
        end
    end
    if pick then
        if U().Dist(px, py, pick.x, pick.y) > 4 then
            GAutoAdapter.MoveTo(pick.x, pick.y, sc, nowMs, 3)
            return "DI_NPC_RA"
        end
        st.bankExitNpc = pick.sid
        U().NpcTalk(pick, nowMs, "qb_bank_exit")
        return "NOI_NPC_RA"
    end
    return "KHONG_THAY_NPC_RA"
end

-- Móc vào GAutoAdapter.MoveTo: đang ở thành bang hoặc Tiền Trang mà đích ở map khác => ra trước (chỉ khi Q bang bật)
GAutoAdapter.LeaveScene = function(p, destScene, nowMs)
    if not (ModQBang.Config and ModQBang.Config.Enabled) then return nil end
    if InBank(p.SceneID) and not InBank(destScene) then
        return "RA_TIEN_TRANG_" .. ExitBank(nowMs)
    end
    if not InCity(p.SceneID) or InCity(destScene) then return nil end
    return "RA_THANH_BANG_" .. ExitCity(destScene, nowMs)
end

-- ---------------------------------------------------------------------------
-- Bước dùng chung
-- ---------------------------------------------------------------------------
-- Mở hội thoại NPC giao Q của chữ (trong thành bang; QP ở Võ Đại Uy; Thương Nghiệp ở Mộc Dịch)
local function TalkGiver(chu)
    return function(n)
        local st0 = ModQBang.State
        st0.qStep = "TG_ToGame"
        local nm = chu.npc and U().ToGame(chu.npc) or ""
        st0.qStep = "TG_Scene"
        local sc = U().GetScene()
        st0.qStep = "TG_TalkAt"
        local r = TalkAt(chu.x, chu.y, sc, nm, n, "qb_" .. chu.id)
        if r == "OPEN" then
            st0.noNpcSince = nil
            LogGiverMenuOnce(chu)
            return nil
        end
        if r == "KHONG_THAY_NPC" then
            local now = tonumber(n) or 0
            if table.getn(ListNpcs()) == 0 then
                if not st0.noNpcSince or now < st0.noNpcSince then
                    st0.noNpcSince = now
                end
                if (now - st0.noNpcSince) < 15000 then
                    return "WAIT"
                end
            end
            st0.noNpcSince = nil
            -- Toạ độ NPC chữ là của iAuto/TLBB: Kiếm Long có thể khác => ghi NPC quanh đó rồi dừng, không lặp mãi
            LogNpcsNear("không thấy NPC giao Q " .. chu.chu .. " (" .. chu.ten .. ")", chu.x, chu.y, 40)
            ModQBang.State.noGiver = chu.id
            return "STOP"
        end
        st0.noNpcSince = nil
        if string.sub(r, 1, 3) == "DI_" or r == "XUONG_NGUA" then return "MOVE" end
        return "WAIT"
    end
end
-- Nói với NPC #R..#W tại INFOAIM (tên rỗng = NPC gần điểm nhất)
local function TalkTarget(aim, target, key)
    return function(n)
        local r = TalkAt(aim.x, aim.y, aim.scene, target or "", n, key, 8)
        if r == "OPEN" then return nil end
        if string.sub(r, 1, 3) == "DI_" or r == "XUONG_NGUA" then return "MOVE" end
        return "WAIT"
    end
end
local function Close() return function() U().NpcClose() end end

-- Về NPC giao Q (vào thành nếu cần) rồi chạy các bước sau khi mở hội thoại
local function AtGiver(chu, steps, nowMs, tag)
    if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    KL3DUI.SetAutoTrain(false)
    local list = { TalkGiver(chu) }
    for _, f in ipairs(steps) do table.insert(list, f) end
    table.insert(list, Close())
    Queue(list, nowMs)
    return tag
end

-- Nhận hụt: đếm lượt; quá 2 lần thì coi chữ này hết lượt
local function CountMiss(chu)
    local st = ModQBang.State
    local t = (st.tries[chu.id] or 0) + 1
    st.tries[chu.id] = t
    if t > 2 then
        st.out[chu.id] = true
        Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") nhận hụt 2 lần - coi như hết lượt, sang chữ sau.")
        return true
    end
    return false
end

-- Chữ đang trong thời gian chờ sau khi hủy Q (game ẩn dòng nhận Q vài phút)
local function DangChoHuy(chu, nowMs)
    local st = ModQBang.State
    local huyAt = st.huyAt and st.huyAt[chu.id]
    if not huyAt then return false, 0 end
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local maxMs = tonumber(C.ChoSauHuyMs) or 300000
    if now < huyAt or (now - huyAt) >= maxMs then
        st.huyAt[chu.id] = nil
        if st.huyTry then st.huyTry[chu.id] = nil end
        if st.huyLogAt then st.huyLogAt[chu.id] = nil end
        return false, 0
    end
    local remSec = math.floor((maxMs - (now - huyAt) + 999) / 1000)
    return true, remSec
end

-- Kiểm tra chờ sau khi hủy Q (không tính hụt) hoặc đếm nhận hụt. Trả nil để chạy tiếp hàng đợi nhận Q.
local function CheckChoHuyOrMiss(chu, nowMs)
    local st = ModQBang.State
    local waiting, remSec = DangChoHuy(chu, nowMs)
    if waiting then
        st.huyLogAt = st.huyLogAt or {}
        if not st.huyLogAt[chu.id] then
            st.huyLogAt[chu.id] = nowMs
            local maxSec = math.floor((tonumber(C.ChoSauHuyMs) or 300000) / 1000)
            Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") vừa hủy Q - game ẩn dòng nhận Q, chờ tối đa " .. tostring(maxSec) .. " s rồi nhận lại (không tính hụt).")
        end
        st.huyTry = st.huyTry or {}
        local retryMs = tonumber(C.ChoSauHuyThuLaiMs) or 30000
        local lastTry = st.huyTry[chu.id] or 0
        if nowMs >= lastTry and (nowMs - lastTry) < retryMs then
            return "CHO_SAU_HUY_" .. tostring(remSec) .. "s"
        end
        st.huyTry[chu.id] = nowMs
        return nil
    end
    if CountMiss(chu) then return "HET_LUOT_CHU" end
    return nil
end

-- ---------------------------------------------------------------------------
-- TRẢ Q DÙNG CHUNG cho mọi NPC Q bang (Sandy 06/12 22:52 "đã bấm vào NPC rồi => còn bước trả nhiệm vụ",
-- "đồng bộ với tất cả các NPC q bang khác"). Bản cũ bấm mù: tên Q -> loại 1 -> Continue -> Complete, mỗi bước 1 s,
-- không xem kết quả, không ghi log => mở hội thoại xong đứng yên. Nay là 1 bước nhiều nhịp:
--   1) hộp mở: ghi các dòng, bấm dòng tên Q (ưu tiên loại 1/3/4, rồi loại 2/3/1 như iAuto Quốc Phòng);
--   2) Continue(cont) rồi Complete(0); sổ vẫn còn Q xong => thử Complete(1), Complete(), DoConfirm, rồi bấm lại;
--   3) Q biến khỏi sổ (hoặc hết cờ XONG) => trả xong, sang bước nhận Q mới. Quá ~25 s => ghi log để dò.
-- ---------------------------------------------------------------------------
local function MissionStillDone(chu)
    local m = MissionOf(chu, ReadMissions())
    return m and m.done, m
end

local function TurnIn(chu)
    return function(nowMs)
        local st = ModQBang.State
        local T = st.ti
        if not T or T.chu ~= chu.id or T.q ~= st.q then
            T = { chu = chu.id, q = st.q, ph = 0, at = nowMs, start = nowMs, n = 0 }
            st.ti = T
        end
        local done, m = MissionStillDone(chu)
        if not done then
            Log("Q bang: TRA Q " .. chu.ten .. (m and " - so Q da het co XONG" or " - Q da roi khoi so") .. " => tra xong.")
            st.ti = nil
            return nil
        end
        if nowMs - T.start > 25000 then
            LogOptions("tra Q " .. chu.ten .. " khong xong sau 25 s")
            st.ti = nil
            return nil   -- sang bước sau (đóng hộp); vòng sau Cycle thử lại, CountMiss không tính vì Q vẫn XONG
        end
        if nowMs - T.at < 1000 then return "WAIT" end
        T.at = nowMs
        local n = U().NpcDialogCount and U().NpcDialogCount() or 0
        if T.ph == 0 then
            if n <= 0 then
                T.n = T.n + 1
                if T.n > 5 then Log("Q bang: tra Q " .. chu.ten .. " - hop hoi thoai khong mo") st.ti = nil return nil end
                return "WAIT"
            end
            LogOptions("tra Q " .. chu.ten)
            if SkipMainMenuIfNoQuest(chu) then
                st.ti = nil
                return "STOP"
            end
            local hit = ClickNameQ(chu)
            if not hit then hit = ClickKindQ(2, chu) or ClickKindQ(3, chu) or ClickKindQ(1, chu) end
            Log("Q bang: tra Q " .. chu.ten .. " - bam dong ten Q: " .. (hit and "co" or "KHONG THAY"))
            T.ph = 1
            return "WAIT"
        end
        if T.ph == 1 then Call("QuestFrameMissionContinue", chu.cont or 1) T.ph = 2 return "WAIT" end
        if T.ph == 2 then Call("QuestFrameMissionComplete", 0) T.ph = 3 return "WAIT" end
        if T.ph == 3 then Call("QuestFrameMissionComplete", 1) T.ph = 4 return "WAIT" end
        if T.ph == 4 then Call("QuestFrameMissionComplete") if type(DoConfirm) == "function" then pcall(DoConfirm) end T.ph = 5 return "WAIT" end
        -- vẫn chưa trả được: nói lại với NPC rồi làm lại từ đầu (tối đa trong 25 s)
        Log("Q bang: tra Q " .. chu.ten .. " - chua xong, noi lai NPC")
        U().NpcClose()
        local npc = U().NpcFind(chu.npc and U().ToGame(chu.npc) or "", chu.x, chu.y, 8)
        if npc then U().NpcTalk(npc, nowMs, "qb_ti_" .. chu.id) end
        T.ph = 0
        T.n = 0
        return "WAIT"
    end
end

-- iAuto Done/None: tên Q -> loại 1 -> Continue(cont) -> Complete(0) -> nói lại -> tên Q -> loại 1 (x2 Thương Nghiệp) -> Accept
local function Cycle(chu, m, nowMs)
    KL3DUI.SetAutoTrain(false)
    if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    if not m then
        local stCho = CheckChoHuyOrMiss(chu, nowMs)
        if stCho then return stCho end
    end
    local function pick()
        if SkipMainMenuIfNoQuest(chu) then return "STOP" end
        ClickNameQ(chu)
    end
    local function k1()
        if SkipMainMenuIfNoQuest(chu) then return "STOP" end
        ClickKindQ(1, chu)
    end
    local list = { TalkGiver(chu) }
    if m then
        -- có Q XONG: trả bằng bước dùng chung (có kiểm tra sổ Q + log), rồi nói lại để nhận Q mới
        table.insert(list, TurnIn(chu))
        table.insert(list, Close())
        table.insert(list, TalkGiver(chu))
    end
    table.insert(list, pick)
    table.insert(list, function()
        LogOptions("sau khi bam dong Q " .. chu.ten)
        if chu.id == "XayDung" then
            for _, o in ipairs(Options()) do
                if HasAny(U().GL(o.text), { "không có xây dựng" }) then
                    local st = ModQBang.State
                    st.out = st.out or {}
                    st.outLyDo = st.outLyDo or {}
                    st.out[chu.id] = true
                    st.outLyDo[chu.id] = "XAY_DUNG_BANG_KHONG_CO_CONG_TRINH"
                    Log("Q bang: Xây Dựng - bang không có công trình đang xây, bỏ chữ này.")
                    U().NpcClose()
                    return "STOP"
                end
            end
        end
    end)
    table.insert(list, k1)
    if not m then
        -- không thấy Q trong sổ (có thể đọc sổ sai): vẫn thử Tiếp / Hoàn thành trước khi Nhận, vô hại nếu là trang nhận
        table.insert(list, function() Call("QuestFrameMissionContinue", chu.cont or 1) end)
        table.insert(list, function() Call("QuestFrameMissionComplete", 0) end)
    end
    if chu.twice then table.insert(list, pick) table.insert(list, k1) end
    table.insert(list, function() Call("QuestFrameAcceptClicked") end)
    table.insert(list, Close())
    Queue(list, nowMs)
    return m and "TRA_NHAN" or "NHAN"
end

-- Lấy/Đem/Thư mật...: nói với NPC #R..#W, bấm tên Q, loại 1, (thêm mọi dòng loại trong kinds)
local function TalkR(chu, memo, aim, nowMs, kinds, noName, logOpts)
    local target = Between(memo, "#R", "#W")
    local list = { TalkTarget(aim, target, "qb_r_" .. chu.id) }
    if logOpts then table.insert(list, function() LogOptions("NPC " .. tostring(target or "") .. " (" .. chu.id .. ")") end) end
    if not noName then
        table.insert(list, function() ClickName(chu) end)
        table.insert(list, function() ClickKind(1) end)
    end
    if kinds then
        table.insert(list, function() for _, k in ipairs(kinds) do ClickAllKind(k) end end)
    end
    table.insert(list, Close())
    Queue(list, nowMs)
    return "NOI_" .. tostring(target or "")
end

-- Vật phẩm Q trong túi theo tên icon (iAuto Class516.String_4, VD "TaskTools7_10") hoặc theo tên
local function BagFind(icon, nameGame)
    local ui = U()
    for i = 0, ui.BagMax() - 1 do
        local act = ui.BagAction(i)
        if ui.ActionId(act) > 0 then
            if nameGame and ui.BagItemName(act, i) == nameGame then return i, act end
            if icon then
                local ic = ""
                pcall(function() if act.GetIconName then ic = tostring(act:GetIconName() or "") end end)
                if ic == icon then return i, act end
            end
        end
    end
    return nil
end
local function UseTool(icon, nowMs)
    local st = ModQBang.State
    local slot, act = BagFind(icon, nil)
    if not slot then return false end
    if st.toolAt and nowMs - st.toolAt < 3000 then return true end
    st.toolAt = nowMs
    U().ActivateBagItem(act, slot)
    Log("Q bang: dùng vật phẩm Q " .. icon)
    return true
end

-- Bảng tên cần bỏ khi quét quái quanh điểm (pet của mình + NPC thân thiện trong PB_SKIP_NAMES).
-- QUAN TRỌNG: KHÔNG gọi Pet:GetName(i) quá Pet:GetPet_Count() vì C++ của game đọc con trỏ NULL (SEH) -> rò nCcalls -> C stack overflow -> crash game!
local function BuildMobSkipSet()
    local skip = (U().MyPetNames and U().MyPetNames()) or {}
    for _, s in ipairs(ModQBang.PB_SKIP_NAMES or {}) do skip[U().ToGame(s)] = true end
    for k in pairs(ModQBang.State.badMob or {}) do skip[k] = true end
    return skip
end

-- Đọc KL3D_ListMobs (định dạng: sid,x,y,hp,flag,tên;...). Chưa có Core mới thì trả nil.
local function ListMobs()
    if type(KL3D_ListMobs) ~= "function" then return nil end
    local ok, s, stt = pcall(KL3D_ListMobs)
    if not ok or type(s) ~= "string" then return nil end
    if stt ~= nil then ModQBang.State._lastListMobsStatus = tostring(stt) end
    local out = {}
    for sid, x2, y2, hp, flag, nm in string.gfind(s, "(%-?%d+),([%d%.%-]+),([%d%.%-]+),(%-?%d+),(%-?%d+),([^;]*)") do
        if nm ~= "" then
            table.insert(out, {
                sid = tonumber(sid),
                x = tonumber(x2),
                y = tonumber(y2),
                hp = tonumber(hp) or -1,
                flag = tonumber(flag) or 0,
                name = nm,
            })
        end
    end
    return out
end

local function GetMobList()
    local mobs = ListMobs()
    if mobs ~= nil then return mobs end
    return ListNpcs()
end

local function IsMobDead(m)
    if not m then return false end
    if m.flag and m.flag ~= 0 then return true end
    if m.hp and m.hp == 0 then return true end
    return false
end

local function IsBadSid(sid, nowMs)
    if not sid then return false end
    local bs = ModQBang.State.badSid
    if not bs then return false end
    local exp = bs[sid]
    if not exp then return false end
    local now = tonumber(nowMs) or tonumber(ModQBang.State.stepAt) or 0
    if now >= exp or (exp - now) > 60000 then
        bs[sid] = nil
        return false
    end
    return true
end

local function ResetPbFightState()
    local st = ModQBang.State
    st.lastSid = nil
    st.badSid = nil
    st.lastHpSid = nil
    st.lastHpVal = nil
    st.lastHpAt = nil
    st.pbNameMissSince = nil
    st.pbNameMissLogged = nil
    st.qb12SidLogged = nil
    st.qb12ListMobsStLogged = nil
    st.qb12HpDiagAt = nil
    st.pbStatSince = nil
    st.pbStatDoi = 0
    st.pbStatSumMs = 0
    st.pbStatGapN = 0
    st.pbStatLastAt = nil
    st.pbStatNoMobMs = 0
    st.pbStatTickAt = nil
end

-- Tìm quái gần nhất quanh (x, y) trong bán kính r bằng KL3D_ListMobs (hoặc KL3D_ListNpcs), bỏ pet của mình, PB_SKIP_NAMES, badMob, badSid, quái chết và NPC "đệ tử".
-- Nếu có want (tên quái từ #R..#W trong Q), chỉ chọn con có tên chứa want.
local function FindNearestMob(x, y, r, want, nowMs, preList)
    local skip = BuildMobSkipSet()
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local wantKey = (want and want ~= "") and U().GL(want) or nil
    local best, bd = nil, (tonumber(r) or 15) + 0.001
    local list = preList or GetMobList()
    for _, n in ipairs(list) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) then
            local lowN = U().GL(n.name)
            local isDetu = (detuKey ~= "" and string.find(lowN, detuKey, 1, true) ~= nil)
            local okName = (wantKey == nil) or (string.find(lowN, wantKey, 1, true) ~= nil)
            if okName and not skip[n.name] and not isDetu then
                local d = U().Dist(x, y, n.x, n.y)
                if d < bd then bd = d best = n end
            end
        end
    end
    return best
end

-- Quyết định lý do đổi mục tiêu trong phó bản (QB-12 mục 3.2):
--   "a": chưa có st.lastSid
--   "b": st.lastSid không còn trong danh sách hoặc đã chết (hp == 0 / flag ~= 0)
--   "c": KL3D_MainTargetNpc() trả chuỗi rỗng (game đã bỏ mục tiêu)
--   "c2": KL3D_MainTargetNpc() khác st.lastSid (nếu hợp lệ trả thêm adoptSid để nhận luôn không bấm TalkToNpc)
--   "d": có hp >= 0 và không giảm trong 4 s -> thêm vào st.badSid 30 s
--   "t": trần dự phòng >= 2000 ms từ lần bấm trước
local function PbSwitchReason(st, mobList, nowMs)
    local elapsed = (st.fightAt and nowMs >= st.fightAt) and (nowMs - st.fightAt) or nil
    if elapsed and elapsed < 300 then return nil, elapsed end
    if st.lastSid == nil then return "a", elapsed or 0 end
    local curMob = nil
    for _, n in ipairs(mobList) do
        if n.sid == st.lastSid then curMob = n break end
    end
    if not curMob or IsMobDead(curMob) then return "b", elapsed or 0 end
    if type(KL3D_MainTargetNpc) == "function" then
        local okMt, mtRaw = pcall(KL3D_MainTargetNpc)
        if okMt and type(mtRaw) == "string" then
            if mtRaw == "" then return "c", elapsed or 0 end
            if not st.qb12SidLogged then
                st.qb12SidLogged = true
                Log("QB-12 sid lastSid=" .. tostring(st.lastSid) .. " maintarget=", mtRaw)
            end
            local _, _, mtSidStr = string.find(mtRaw, "^(%-?%d+)|")
            local mtSid = mtSidStr and tonumber(mtSidStr) or nil
            if mtSid and mtSid ~= st.lastSid then
                local mtMob = nil
                for _, n in ipairs(mobList) do
                    if n.sid == mtSid then mtMob = n break end
                end
                if mtMob and not IsMobDead(mtMob) and not IsBadSid(mtMob.sid, nowMs) then
                    local skip = BuildMobSkipSet()
                    local detuKey = U().GL(U().ToGame("đệ tử"))
                    local lowN = U().GL(mtMob.name)
                    local isDetu = (detuKey ~= "" and string.find(lowN, detuKey, 1, true) ~= nil)
                    if not skip[mtMob.name] and not isDetu then
                        return "c2", elapsed or 0, mtSid
                    end
                end
                return "c2", elapsed or 0
            end
        end
    end
    local curHp = (curMob.hp ~= nil) and tonumber(curMob.hp) or -1
    if curHp >= 0 then
        if st.lastHpSid ~= st.lastSid then
            st.lastHpSid = st.lastSid
            st.lastHpVal = curHp
            st.lastHpAt = nowMs
        elseif curHp < (st.lastHpVal or curHp) then
            st.lastHpVal = curHp
            st.lastHpAt = nowMs
        elseif not st.lastHpAt or nowMs < st.lastHpAt then
            st.lastHpAt = nowMs
        elseif nowMs - st.lastHpAt >= 4000 then
            st.badSid = st.badSid or {}
            st.badSid[st.lastSid] = nowMs + 30000
            return "d", elapsed or 0
        end
    end
    if not elapsed or elapsed >= 2000 then return "t", elapsed or 0 end
    return nil, elapsed
end

local function Fight(aim, nowMs)
    local st = ModQBang.State
    local sc = (aim.scene and aim.scene >= 0) and aim.scene or U().GetScene()
    -- 06/12 Sandy "tới nơi chưa tự xuống ngựa để đánh quái": vào bán kính mà đang cưỡi => tắt auto đánh, xuống ngựa.
    -- Chỉ dừng chờ khi Ride(false) trả "CASTING"; nếu trả "READY" (hết chờ / không gỡ được) thì vẫn đánh tiếp, không kẹt.
    local bk = tonumber(aim.rad) or tonumber(C.BanKinh) or 15
    do
        local px, py = U().GetPos()
        local inside = U().GetScene() == sc and U().Dist(px, py, aim.x, aim.y) <= bk
        if inside and U().IsMounted and U().IsMounted() and GAutoAdapter.Ride then
            KL3DUI.SetAutoTrain(false)
            local r = GAutoAdapter.Ride(false, nowMs)
            st.fightDown = true
            if r == "CASTING" then return "DANH_XUONG_NGUA_CASTING" end
        end
        if not inside and st.fightDown then
            -- rời bãi đánh (sang điểm khác / về trả Q): tắt auto đánh trước để gọi ngựa không bị ngắt
            KL3DUI.SetAutoTrain(false)
            st.fightDown = nil
        end
    end
    __KL3D_OUT = nil
    pcall(U().FightStep, true, bk, sc, aim.x, aim.y, nowMs)
    local out = tostring(__KL3D_OUT or "")
    if out == "TRAIN" and U().IsMounted and U().IsMounted() and GAutoAdapter.Ride then
        KL3DUI.SetAutoTrain(false)
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "DANH_XUONG_NGUA" end
    end
    if out == "TRAIN" then
        if st.lastMob and U().NpcDialogOpen() then
            st.badMob = st.badMob or {}
            if not st.badMob[st.lastMob] then
                st.badMob[st.lastMob] = true
                Log("Q bang: bỏ NPC (không phải quái): ", tostring(st.lastMob))
            end
            st.lastMob = nil
            st.lastSid = nil
        end
        if aim.pb then
            -- QB-12: trong phó bản đổi mục tiêu theo sự kiện (>= 300 ms), lọc tên có dự phòng 10 s, không gọi PickAll.
            local mobList = GetMobList()
            if not st.qb12ListMobsStLogged and st._lastListMobsStatus then
                st.qb12ListMobsStLogged = true
                Log("QB-12 ListMobs trang thai: " .. tostring(st._lastListMobsStatus))
            end
            if type(KL3D_ListMobs) == "function" and type(KL3D_MainTargetNpc) == "function"
               and (not st.qb12HpDiagAt or nowMs < st.qb12HpDiagAt or nowMs - st.qb12HpDiagAt >= 10000) then
                local okMt, mtRaw = pcall(KL3D_MainTargetNpc)
                if okMt and type(mtRaw) == "string" and mtRaw ~= "" then
                    local _, _, mtSidStr = string.find(mtRaw, "^(%-?%d+)|")
                    local mtSid = mtSidStr and tonumber(mtSidStr) or nil
                    if mtSid then
                        st.qb12HpDiagAt = nowMs
                        local coreHp = "nil"
                        for _, n in ipairs(mobList) do
                            if n.sid == mtSid then coreHp = tostring(n.hp) break end
                        end
                        local tgtHp = "nil"
                        if Target ~= nil then
                            local okT, tv = pcall(function() return Target:GetHPPercent() end)
                            if okT and tv ~= nil then tgtHp = tostring(tv) end
                        end
                        Log("QB-12 kiem tra HP: sid=" .. tostring(mtSid) .. " core=" .. coreHp .. " target=" .. tgtHp)
                    end
                end
            end
            local lyDo, ms, adoptSid = PbSwitchReason(st, mobList, nowMs)
            if lyDo then
                if adoptSid then
                    local adoptMob = nil
                    for _, n in ipairs(mobList) do
                        if n.sid == adoptSid then adoptMob = n break end
                    end
                    st.fightAt = nowMs
                    st.lastSid = adoptSid
                    st.lastMob = adoptMob and adoptMob.name or nil
                    local adoptHp = (adoptMob and adoptMob.hp ~= nil and tonumber(adoptMob.hp)) or -1
                    st.lastHpSid = adoptSid
                    st.lastHpVal = adoptHp
                    st.lastHpAt = nowMs
                    Log("QB doi muc tieu ly do=c2 (game tu chon) sau=" .. tostring(ms or 0) .. " tu lan bam truoc, sid=" .. tostring(adoptSid) .. ", ten=", tostring(st.lastMob or "") .. ", hp=" .. tostring(adoptHp))
                    st.pbStatDoi = (st.pbStatDoi or 0) + 1
                    if st.pbStatLastAt and nowMs >= st.pbStatLastAt then
                        st.pbStatSumMs = (st.pbStatSumMs or 0) + (nowMs - st.pbStatLastAt)
                        st.pbStatGapN = (st.pbStatGapN or 0) + 1
                    end
                    st.pbStatLastAt = nowMs
                    out = out .. "_" .. tostring(st.lastMob or "")
                else
                    local px, py = U().GetPos()
                    local npc = nil
                    if aim.name and aim.name ~= "" then
                        npc = FindNearestMob(px, py, bk, aim.name, nowMs, mobList)
                           or FindNearestMob(aim.x, aim.y, bk, aim.name, nowMs, mobList)
                        if npc then
                            st.pbNameMissSince = nil
                            st.pbNameMissLogged = nil
                        else
                            if not st.pbNameMissSince or nowMs < st.pbNameMissSince then
                                st.pbNameMissSince = nowMs
                            end
                            if nowMs - st.pbNameMissSince >= 10000 then
                                if not st.pbNameMissLogged then
                                    st.pbNameMissLogged = true
                                    Log("QB-12 10s khong co quai ten ", tostring(aim.name) .. ", danh quai bat ky")
                                end
                                npc = FindNearestMob(px, py, bk, nil, nowMs, mobList)
                                   or FindNearestMob(aim.x, aim.y, bk, nil, nowMs, mobList)
                            end
                        end
                    else
                        npc = FindNearestMob(px, py, bk, nil, nowMs, mobList)
                           or FindNearestMob(aim.x, aim.y, bk, nil, nowMs, mobList)
                    end
                    st.fightAt = nowMs
                    if npc and Player and Player.TalkToNpc then
                        pcall(function() Player:TalkToNpc(npc.sid) end)
                        st.lastSid = npc.sid
                        st.lastMob = npc.name
                        if st.lastHpSid ~= npc.sid then
                            st.lastHpSid = npc.sid
                            st.lastHpVal = (npc.hp ~= nil and tonumber(npc.hp)) or -1
                            st.lastHpAt = nowMs
                        end
                        local hpLog = (npc.hp ~= nil) and tostring(npc.hp) or "-1"
                        Log("QB doi muc tieu ly do=" .. lyDo .. " sau=" .. tostring(ms or 0) .. " tu lan bam truoc, sid=" .. tostring(npc.sid) .. ", ten=", tostring(npc.name or "") .. ", hp=" .. hpLog)
                        st.pbStatDoi = (st.pbStatDoi or 0) + 1
                        if st.pbStatLastAt and nowMs >= st.pbStatLastAt then
                            st.pbStatSumMs = (st.pbStatSumMs or 0) + (nowMs - st.pbStatLastAt)
                            st.pbStatGapN = (st.pbStatGapN or 0) + 1
                        end
                        st.pbStatLastAt = nowMs
                        out = out .. "_" .. tostring(npc.name or "")
                    elseif lyDo == "b" or lyDo == "c" or lyDo == "c2" or lyDo == "d" then
                        st.lastSid = nil
                    end
                    if U().NpcDialogOpen() then U().NpcClose() end
                end
            end
        else
            -- Đã tới bãi: tìm quái thật gần nhất trong bán kính đánh (bỏ pet của mình + PB_SKIP_NAMES),
            -- bấm Player:TalkToNpc để đánh đúng mục tiêu; dự phòng NpcFind nếu Core không có ListNpcs.
            if not st.fightAt or nowMs - st.fightAt >= 2000 then
                st.fightAt = nowMs
                local px, py = U().GetPos()
                local npc = FindNearestMob(px, py, bk, aim.name, nowMs) or FindNearestMob(aim.x, aim.y, bk, aim.name, nowMs)
                -- KHÔNG fallback NpcFind("", ...) vì NpcFind không lọc pet (log 10/12 Tháp Lâm: nhắm đánh nhầm pet Xí Nga Biến Dị!)
                if npc and Player and Player.TalkToNpc then
                    pcall(function() Player:TalkToNpc(npc.sid) end)
                    st.lastMob = npc.name
                    out = out .. "_" .. tostring(npc.name or "")
                end
                if U().PickAll then pcall(U().PickAll) end
                if U().NpcDialogOpen() then U().NpcClose() end
            end
        end
    end
    return "DANH_" .. out
end

-- Q dạng đánh: nội dung có "cướp / đoạt lại / tiêu diệt / đánh bại ..." => đối tượng ở điểm là quái, không nói chuyện
ModQBang.FIGHT_KEYS = { "cướp", "đoạt lại", "tiêu diệt", "đánh bại", "trừng trị", "giết", "dạy dỗ", "thu phục" }

-- iAuto dạng có INFOAIM: tới điểm; có NPC trong 3 ô quanh điểm -> nói, tên Q, loại 1, bấm hết; không -> đánh.
-- iAuto tách NPC (Class506.IEnumerable_0) với quái (List_1); KL3D_FindNpc trả cả quái (cùng CObject_PlayerNPC)
-- nên: Q dạng đánh => đánh luôn; nói 2 lần không mở được hội thoại => coi là quái, chuyển sang đánh.
local function AimNpcOrFight(chu, aim, nowMs, tool, noKind1)
    local st = ModQBang.State
    local fightQ = st.curLow and HasAny(st.curLow, ModQBang.FIGHT_KEYS)
    local px, py = U().GetPos()
    local there = U().GetScene() == aim.scene and U().Dist(px, py, aim.x, aim.y) <= 8
    if there and not fightQ and (st.aimTalk or 0) < 2 then
        local npc = U().NpcFind("", aim.x, aim.y, 3)
        if npc then
            st.aimTalk = (st.aimTalk or 0) + 1
            KL3DUI.SetAutoTrain(false)
            local list = { TalkTarget(aim, "", "qb_a_" .. chu.id),
                function() st.aimTalk = 0 st.aimTalkOk = true end,
                function() ClickName(chu) end }
            if not noKind1 then table.insert(list, function() ClickKind(1) end) end
            table.insert(list, function() ClickAll() end)
            table.insert(list, Close())
            Queue(list, nowMs)
            return "NOI_NPC_DIEM_" .. tostring(npc.name or "")
        end
    end
    if tool and UseTool(tool, nowMs) then return "DUNG_" .. tool end
    return Fight(aim, nowMs)
end

local function Stop(why)
    local st = ModQBang.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    -- lần bật sau đếm lại 15 phút từ đầu (trạng thái Lua còn giữ trong game khi tắt/mở Auto)
    st.memoAt = nil st.lastMemo = nil st.aimTalk = 0
    Log("Q bang: DỪNG - ", why)
    return "QB_DUNG_" .. why
end

-- Hủy Q: ưu tiên gói CGMissionAbandon qua Core.dll (không cần hộp xác nhận), dự phòng UI Mission_Abnegate_Popup.
local function Abandon(list, pred, why)
    local st = ModQBang.State
    local now = tonumber(st.stepAt) or 0
    st.huyIdAt = st.huyIdAt or {}
    st.huyAt = st.huyAt or {}
    st.huyTry = st.huyTry or {}
    st.tries = st.tries or {}
    local n = 0
    local usedUi = false
    for _, m in ipairs(list) do
        if m.fail or pred(m) then
            local hKey = (m.id and m.id > 0) and m.id or ("idx_" .. tostring(m.idx))
            local lastHuy = st.huyIdAt[hKey]
            if not (lastHuy and now >= lastHuy and (now - lastHuy) < 5000) then
                st.huyIdAt[hKey] = now
                local okCore = false
                if m.id and m.id > 0 and U().MissionAbandon then
                    okCore = U().MissionAbandon(m.id)
                end
                if not okCore then
                    pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
                    usedUi = true
                end
                for _, c in ipairs(ModQBang.CHU) do
                    if MissionOf(c, { m }) ~= nil then
                        st.huyAt[c.id] = now
                        st.huyTry[c.id] = now
                        st.tries[c.id] = 0
                        if st.huyLogAt then st.huyLogAt[c.id] = nil end
                        break
                    end
                end
                n = n + 1
                Log("Q bang: hủy Q (" .. why .. (okCore and ", Core" or ", UI") .. "): ", m.name)
            end
        end
    end
    if usedUi then Call("MessageBox_Self_OK_Clicked") end
    return n
end

-- Mua ở shop NPC đang mở (EnumAction(i, "boothitem")): ưu tiên gói CGShopBuy qua Core.dll, dự phòng UI ClickAction.
local function BuyBooth(matchFn)
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        if U().ActionId(act) > 0 then
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            if nm ~= "" and matchFn(nm) then
                if type(KL3D_ShopBuy) == "function" then
                    local okb, rb = pcall(KL3D_ShopBuy, tostring(i), "1")
                    if okb and type(rb) == "string" and string.sub(rb, 1, 2) == "OK" then return nm end
                end
                if U().ClickAction(act, "Sub") then return nm end
            end
        end
    end
    return nil
end

-- Kiểm tra cửa hàng NPC (boothitem) đã mở chưa (nhiều NPC bán đồ như Chúc Tam Niệm mở thẳng shop không qua hộp thoại Quest_Env).
local function BoothOpen()
    if type(EnumAction) == "function" then
        local ok, act = pcall(EnumAction, 0, "boothitem")
        if ok and act ~= nil and U().ActionId(act) > 0 then return true end
    end
    local f = U().Fn and U().Fn("IsNpcShopOpen")
    if f then
        local ok, v = pcall(f)
        if ok and (v == true or v == 1) then return true end
    end
    return false
end

-- Mua món #Y..# ở NPC có sẵn tọa độ INFOAIM trong mô tả Q (VD: "Tìm #YHàn Thiết Khoáng Thạch#W ... #RChúc Tam Niệm#W #{_INFOAIM237,168,1,Chúc Tam Niệm} để mua")
local function BuyAtAim(rawMemo, aim, nowMs)
    local want = Between(rawMemo, "#Y", "#")
    if not C.TuMua then return Stop("CAN_MUA_NPC(" .. tostring(want) .. ")") end
    if not want or want == "" then return "MUA_AIM_KHONG_DOC_DUOC_TEN_MON" end
    local st = ModQBang.State
    if st.timBoughtAt and st.timBoughtMemo == rawMemo and nowMs >= st.timBoughtAt and nowMs - st.timBoughtAt < 4000 then
        return "CHO_CAP_NHAT_Q"
    end
    local npcName = Between(rawMemo, "#R", "#W") or ""
    KL3DUI.SetAutoTrain(false)
    Queue({
        function(n)
            if BoothOpen() then return nil end
            local r = TalkAt(aim.x, aim.y, aim.scene, npcName, n, "qb_buy_aim", 4)
            if r == "OPEN" or BoothOpen() then return nil end
            if string.sub(r, 1, 3) == "DI_" or r == "XUONG_NGUA" then return "MOVE" end
            return "WAIT"
        end,
        function()
            if BoothOpen() then return nil end
            LogOptions("NPC mua đồ Q")
            local hit = ClickWhere(function(o)
                return HasAny(U().GL(o.text), { "mua", "cửa hàng", "giao dịch", "thương điếm", "tạp hóa", "bán", "nguyên liệu" })
            end)
            if not hit then ClickWhere(function(o) return o.kind == "id" end) end
        end,
        function(n)
            local got = BuyBooth(function(nm)
                return nm == want or string.find(nm, want, 1, true) ~= nil or string.find(want, nm, 1, true) ~= nil
            end)
            if got then
                ModQBang.State.timBoughtAt = n
                ModQBang.State.timBoughtMemo = rawMemo
                Log("Q bang: đã mua đồ Q: ", got)
            else
                Log("Q bang: NPC không thấy món cần mua: ", want)
            end
        end,
        function()
            if U().ShopClose then U().ShopClose() end
            U().NpcClose()
        end,
    }, nowMs)
    return "MUA_NPC_AIM"
end

-- Hà Sinh Tài (Lạc Dương 95,152): mua món #Y..# (iAuto: đúng tên)
local function BuyHST(memo, nowMs)
    local want = Between(memo, "#Y", "#")
    if not C.TuMua then return Stop("CAN_MUA_HA_SINH_TAI(" .. tostring(want) .. ")") end
    if not want or want == "" then return "HST_KHONG_DOC_DUOC_TEN_MON" end
    local h = ModQBang.HA_SINH_TAI
    KL3DUI.SetAutoTrain(false)
    Queue({
        function(n)
            local r = TalkAt(h.x, h.y, h.scene, U().ToGame(h.name), n, "qb_hst")
            if r == "OPEN" then return nil end
            if string.sub(r, 1, 3) == "DI_" or r == "XUONG_NGUA" then return "MOVE" end
            return "WAIT"
        end,
        function() ClickWhere(function(o) return HasAny(U().GL(o.text), { "mua", "cửa hàng", "giao dịch" }) end) end,
        function()
            local got = BuyBooth(function(nm) return nm == want end)
            if got then Log("Q bang: đã mua ở Hà Sinh Tài: ", got) else Log("Q bang: Hà Sinh Tài không có món: ", want) end
        end,
        Close(),
    }, nowMs)
    return "HST_MUA"
end

-- Tìm / Đáp đúng: hủy Q (ô "Hủy Q Bang Nguyên Liệu") hoặc vào Tiền Trang Lạc Dương qua Kim Lục Gia (205,172)
-- rồi nói với Tôn Tiến Bảo -> "Thương điếm nguyên liệu" (181000/4), lật 11 trang mua món có tên trong Q (KL3D_ShopBuy).
local function TalkTonTienBao(nowMs)
    local s = ModQBang.SHOP_TIM
    local sc = U().GetScene()
    if U().NpcDialogOpen() then return "OPEN" end
    local px, py = U().GetPos()
    local npc = U().NpcFind(U().ToGame(s.npc), px, py, 120)
    if not npc then npc = U().NpcFind(U().ToGame(s.npc), s.x, s.y, 40) end
    if not npc then npc = U().NpcFind("", s.x, s.y, 12) end
    if not npc then
        local _, mv = GAutoAdapter.MoveTo(s.x, s.y, sc, nowMs, 3)
        return "DI_" .. tostring(mv)
    end
    if U().Dist(px, py, npc.x, npc.y) > 4 then
        local _, mv = GAutoAdapter.MoveTo(npc.x, npc.y, sc, nowMs, 3)
        return "DI_" .. tostring(mv)
    end
    local okt, why = U().NpcTalk(npc, nowMs, "qb_tim")
    if okt then return "OPEN" end
    return "NOI_" .. tostring(why)
end

local function Tim(chu, m, list, nowMs)
    if C.HuyNguyenLieu then
        Abandon(list, function(x) return x.idx == m.idx end, "nguyên liệu")
        return "HUY_Q_NGUYEN_LIEU"
    end
    if not C.TuMua then return Stop("TIM_MUA_THUONG_HOI_LAM_TAY") end
    local st = ModQBang.State
    -- Vừa mua xong: chờ tối đa 4 s để server cập nhật trạng thái XONG cho Q, tránh mua lặp 2 lần
    if st.timBoughtAt and st.timBoughtMemo == m.memo and nowMs >= st.timBoughtAt and nowMs - st.timBoughtAt < 4000 then
        return "CHO_CAP_NHAT_Q"
    end
    local s = ModQBang.SHOP_TIM
    local sc = U().GetScene()
    KL3DUI.SetAutoTrain(false)
    -- Bước 1: Chưa ở Tiền Trang -> về Lạc Dương (205,172) gặp Kim Lục Gia để vào Tiền Trang
    if not InBank(sc) then
        local enterAt = nil
        local fromSc = sc
        Queue({
            function(n)
                if InBank(U().GetScene()) then return nil end
                local r = TalkAt(s.entryX, s.entryY, s.entryScene, s.entryNpc, n, "qb_bank_in", 4)
                if r == "OPEN" then return nil end
                if string.sub(r, 1, 3) == "DI_" or r == "XUONG_NGUA" then return "MOVE" end
                return "WAIT"
            end,
            function()
                if InBank(U().GetScene()) then return nil end
                LogOptions("Kim Lục Gia (vào Tiền Trang)")
                local hit = ClickWhere(function(o) return HasAny(U().GL(o.text), { "tiền trang", "vào", "tiến vào", "đi vào" }) end)
                if not hit then hit = ClickWhere(function(o) return o.kind == "id" end) end
                if not hit then Log("Q bang: Kim Lục Gia không có dòng vào Tiền Trang.") U().NpcClose() return "STOP" end
                enterAt = nil
                fromSc = U().GetScene()
            end,
            function(n)
                local cur = U().GetScene()
                if cur ~= fromSc and cur >= 0 and cur ~= 0 and cur ~= 1 and cur ~= 2 and not InCity(cur) then
                    ModQBang.BANK_SCENES[cur] = true
                    local bx, by = U().GetPos()
                    ModQBang.State.bankSpawn = { x = bx, y = by }
                    ModQBang.State.bankBadExit = {}
                    Log(string.format("Q bang: đã vào Tiền Trang (scene %d) tại (%.0f,%.0f)", cur, bx, by))
                    return nil
                end
                if not enterAt then enterAt = n end
                if n - enterAt > 8000 then Log("Q bang: chờ vào Tiền Trang quá 8s.") return "STOP" end
                return "WAIT"
            end,
        }, nowMs)
        return "VAO_TIEN_TRANG"
    end
    -- Bước 2: Đã ở Tiền Trang -> nói với Tôn Tiến Bảo, bấm "Thương điếm nguyên liệu", lật 11 trang mua đúng món
    local memo = m.memo
    local steps = {}
    local loggedTtb = false
    for page = 1, s.pages do
        local pg = page
        table.insert(steps, function(n)
            local r = TalkTonTienBao(n)
            if r == "OPEN" then return nil end
            if string.sub(r, 1, 3) == "DI_" then return "MOVE" end
            return "WAIT"
        end)
        table.insert(steps, function()
            if not loggedTtb then loggedTtb = true LogOptions("Tôn Tiến Bảo") end
            local hit = ClickWhere(function(o) return HasAny(U().GL(o.text), { "thương điếm nguyên liệu", "nguyên liệu", "thương điếm" }) end)
            if not hit then ClickScript(s.script, s.opt) end
        end)
        table.insert(steps, function() local o = Options()[pg + 1] if o then ClickO(o) end end)
        table.insert(steps, function(n)
            local got = BuyBooth(function(nm) return string.find(memo, nm, 1, true) ~= nil end)
            if got then
                ModQBang.State.timBoughtAt = n
                ModQBang.State.timBoughtMemo = memo
                Log("Q bang: đã mua ở Tôn Tiến Bảo (trang " .. pg .. "): ", got)
                U().NpcClose()
                return "STOP"
            end
        end)
        table.insert(steps, Close())
    end
    table.insert(steps, function() Log("Q bang: Tôn Tiến Bảo không có món của Q: ", Clean(memo)) end)
    Queue(steps, nowMs)
    return "TIM_TON_TIEN_BAO"
end

-- ---------------------------------------------------------------------------
-- Từng chữ (iAuto Class106.method_7..14). Tham số: chu, m (Q trong sổ), memo (đã Clean), low (viết thường),
-- aim (INFOAIM hoặc nil), list (cả sổ), nowMs. Done/None đã xử lý chung ở Cycle.
-- ---------------------------------------------------------------------------
local H = {}
local function GiverAll(chu, nowMs, tag, withK1)
    local steps = { function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickNameQ(chu) end }
    if withK1 then table.insert(steps, function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickKindQ(1, chu) end) end
    table.insert(steps, function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickAllQ(chu) end)
    return AtGiver(chu, steps, nowMs, tag)
end

-- Nha - Xây Dựng (method_10)
H.XayDung = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if aim and (HasAny(low, { "thư mật" }) or StartsAny(low, { "đi đến", "mật tín", "đến" })) then
        return TalkR(chu, memo, aim, nowMs, { 10 })
    end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10") end
    if HasAny(low, { "hộ tống" }) then return GiverAll(chu, nowMs, "HO_TONG", false) end
    if StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "TIM_NPC_NHA", false) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Nha - Nghiên Cứu (method_9)
H.NghienCuu = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if StartsAny(low, { "tìm" }) and aim then
        if UseTool("TaskTools7_11", nowMs) then return "DUNG_TaskTools7_11" end
        return Fight(aim, nowMs)
    end
    if aim and (StartsAny(low, { "lấy", "mật thư", "nhận được", "mật tín", "đến" }) or HasAny(low, { "thư mật" })) then
        return TalkR(chu, memo, aim, nowMs)
    end
    local _, _, x501, y501 = string.find(memo, "(%d+),(%d+),501$")
    if x501 then
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        local px, py = U().GetPos()
        if U().Dist(px, py, tonumber(x501), tonumber(y501)) > 3 then
            local _, s = GAutoAdapter.MoveTo(tonumber(x501), tonumber(y501), U().GetScene(), nowMs, 3)
            return "DI_501_" .. tostring(s)
        end
        if UseTool("TaskTools7_15", nowMs) then return "DUNG_TaskTools7_15" end
        return "CHO_501"
    end
    if HasAny(low, { "đầu mối", "manh mối" }) then
        if UseTool("TaskTools7_15", nowMs) then return "DUNG_TaskTools7_15" end
        return "MANH_MOI_KHONG_CO_VAT_PHAM"
    end
    if HasAny(low, { "hộ tống" }) then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    if UseTool("TaskTools7_11", nowMs) then return "DUNG_TaskTools7_11" end
    return "KHONG_RO_DANG"
end

-- Công - Công Trình (method_8)
H.CongTrinh = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "diệt" }) and HasAny(low, { "tất cả" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Lật - Phát Triển (method_11)
H.PhatTrien = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "bảo hộ" }) then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Trường - Khuếch Trương (method_12)
H.KhuyechTruong = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if aim and StartsAny(low, { "lấy", "sau đó" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and ModQBang.KT_TALK_SCENES[aim.scene] then return TalkR(chu, memo, aim, nowMs, { 10 }, true) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "chỉ điểm", "help train" }) then return GiverAll(chu, nowMs, "HO_TONG_DE_TU", true) end
    if StartsAny(low, { "tìm", "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Thư - Kỹ Thuật (method_13)
H.KyThuat = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "tiêu diệt tất cả", "thư các" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if (StartsAny(low, { "tìm" }) and not aim) or StartsAny(low, { "đáp đúng" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then return BuyHST(memo, nowMs) end
    return "KHONG_RO_DANG"
end

-- Thương - Thương Nghiệp (method_14)
H.ThuongNghiep = function(chu, m, memo, low, aim, list, nowMs)
    if aim and StartsAny(low, { "tìm" }) and HasAny(low, { "để mua", "mua" }) then return BuyAtAim(m.memo, aim, nowMs) end
    if string.find(memo, "95,152", 1, true) then return BuyHST(memo, nowMs) end
    local soSach = BagFind(nil, U().ToGame("Sổ Sách"))
    if aim and StartsAny(low, { "thông báo" }) then
        if soSach then return "CO_SO_SACH" end
        -- 08/12 Sandy "chữ Thương không vào phó bản": iAuto (TLBB) chỉ bấm tên Q + loại 1; Kiếm Long dòng vào phó bản
        -- là loại 10 (như "Vào công trường" của Công địa 600039/1) => bấm thêm loại 10, và ghi các dòng hội thoại.
        return TalkR(chu, memo, aim, nowMs, { 10 }, false, true)
    end
    if aim and string.find(memo, U().ToGame("#YSổ Sách#W"), 1, true) then
        if soSach then return "CO_SO_SACH" end
        return Fight(aim, nowMs)
    end
    if HasAny(low, { "mục dịch" }) and not StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "MOC_DICH", true) end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10", true) end
    if StartsAny(low, { "tìm" }) then return Tim(chu, m, list, nowMs) end
    return "KHONG_RO_DANG"
end

-- Binh - Quốc Phòng (method_7)
local function QuocPhong(chu, m, list, nowMs)
    local st = ModQBang.State
    if C.HuyQP600032 and m and m.id == 600032 then
        Abandon(list, function(x) return x.id == 600032 end, "Binh 600032")
        return "HUY_600032"
    end
    -- Done: bấm loại 2 -> Continue(1) -> Complete(1); loại 3 -> Continue(1) -> Complete(1)
    if m and m.done then
        KL3DUI.SetAutoTrain(false)
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        Queue({ TalkGiver(chu), TurnIn(chu), Close() }, nowMs)  -- trả Q dùng chung (06/12)
        st.qp = nil
        return "TRA"
    end
    -- None: bấm mọi dòng loại 1 rồi mọi dòng loại 3 (iAuto không bấm Accept)
    if not m then
        KL3DUI.SetAutoTrain(false)
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        local stCho = CheckChoHuyOrMiss(chu, nowMs)
        if stCho then return stCho end
        Queue({ TalkGiver(chu), function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickAllKindQ(1, chu) end, function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickAllKindQ(3, chu) end, Close() }, nowMs)
        st.qp = nil
        return "NHAN"
    end
    -- 600031 Tuần La: dùng "Tuần La Lệnh", đọc [a,b,c] (x=b, y=c) hoặc [x,y]; điểm ở thành bang (scene 501)
    if m.id == 600031 then
        local slot, act = BagFind(nil, U().ToGame("Tuần La Lệnh"))
        if st.qp then
            if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
            local px, py = U().GetPos()
            if U().Dist(px, py, st.qp.x, st.qp.y) > 3 then
                local _, s = GAutoAdapter.MoveTo(st.qp.x, st.qp.y, U().GetScene(), nowMs, 3)
                return "TUAN_LA_DI_" .. tostring(s)
            end
            if slot and not st.qpUsedAt then st.qpUsedAt = nowMs U().ActivateBagItem(act, slot) return "TUAN_LA_DUNG_LENH" end
            local r = Fight({ x = st.qp.x, y = st.qp.y, scene = U().GetScene() }, nowMs)
            if st.qpUsedAt and nowMs - st.qpUsedAt > 60000 then st.qp = nil st.qpUsedAt = nil end
            return r
        end
        if not slot then return Stop("THIEU_TUAN_LA_LENH") end
        if not st.tllAt or nowMs - st.tllAt > 3000 then
            st.tllAt = nowMs
            U().ActivateBagItem(act, slot)
            return "TUAN_LA_DOC_LENH"
        end
        local txt = ""
        for _, o in ipairs(Options()) do txt = txt .. o.text end
        local inner = Between(txt, "%[", "%]") or txt
        local nums = {}
        for v in string.gfind(inner, "(%d+)") do table.insert(nums, tonumber(v)) end
        if table.getn(nums) >= 3 then st.qp = { x = nums[2], y = nums[3] }
        elseif table.getn(nums) == 2 then st.qp = { x = nums[1], y = nums[2] } end
        U().NpcClose()
        if st.qp then st.qpUsedAt = nil return "TUAN_LA_TOA_DO_" .. st.qp.x .. "_" .. st.qp.y end
        return "TUAN_LA_CHUA_DOC_DUOC"
    end
    local aim = ParseAim(m.memo)
    if not aim then return "QP_CHUA_CO_TOA_DO" end
    if aim.scene == 501 and not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    if m.id == 600044 then return Fight(aim, nowMs) end
    -- 600032: loại 10 hoặc 2; 600034: loại 10; 600033: loại 2 - nói với NPC gần điểm nhất
    local kinds = (m.id == 600034) and { 10 } or ((m.id == 600033) and { 2 } or { 10, 2 })
    KL3DUI.SetAutoTrain(false)
    Queue({
        TalkTarget(aim, "", "qb_qp"),
        function() for _, k in ipairs(kinds) do if ClickKind(k) then return end end end,
        Close(),
    }, nowMs)
    return "QP_NOI_" .. m.id
end

-- Phó bản riêng của Q (scene TLBB của iAuto)
local function Special(chu, sp, nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    local px, py = U().GetPos()
    if sp.talk then
        if U().NpcDialogOpen() then ClickAll() U().NpcClose() return "PB_BAM_HET" end
        local npc = U().NpcFind("", px, py, 20)
        if npc and (not st.pbTalkAt or nowMs - st.pbTalkAt > 5000) then
            st.pbTalkAt = nowMs
            U().NpcTalk(npc, nowMs, "qb_pb")
            return "PB_NOI_NPC"
        end
    end
    if sp.detu then
        if U().NpcDialogOpen() then ClickKind(10) U().NpcClose() end
        if not st.detuAt or nowMs - st.detuAt > 10000 then
            st.detuAt = nowMs
            local npc = U().NpcFind(U().ToGame("đệ tử"), px, py, 20)
            if npc then U().NpcTalk(npc, nowMs, "qb_detu") end
        end
    end
    local w = sp.walk and sp.walk[1]
    if sp.walk and table.getn(sp.walk) > 1 then
        st.pbWalk = st.pbWalk or 1
        local p = sp.walk[st.pbWalk]
        if U().Dist(px, py, p[1], p[2]) <= 4 then st.pbWalk = (st.pbWalk == 1) and 2 or 1 end
        w = sp.walk[st.pbWalk]
    end
    if w then return "PB_" .. Fight({ x = w[1], y = w[2], scene = scene }, nowMs) end
    return "PB_" .. Fight({ x = px, y = py, scene = scene }, nowMs)
end

-- ---------------------------------------------------------------------------
-- Phó bản Q bang (06/12 23:47 Sandy "công địa là đang đứng yên"): Q Xây dựng 600039 "Tìm thủ lĩnh ... Thiết Quyền
-- Bá Vương ... giết" có dòng "Vào công trường" (loại 10, 600039/1) => vào map phụ bản không nằm trong sơ đồ map,
-- bản cũ đi "về thành" => NO_PATH, đứng yên. Nay: map không có đường về 3 thành và không phải thành bang = phó bản:
-- Q chưa xong => đánh quanh điểm vào (bán kính >= 30); Q xong => nói NPC gần nhất, bấm dòng rời/trở về.
-- ---------------------------------------------------------------------------
ModQBang.INST_CACHE = ModQBang.INST_CACHE or {}
-- 08/12: ID phó bản là ô cấp động của máy chủ (06/12 Công địa = 100, lần khác có thể trùng ID một map thường trong
-- sơ đồ, VD 112) => ngoài kiểm tra đường đi, so TÊN map game đang hiện (GetCurrentSceneName) với tên của ID đó trong
-- sơ đồ: khác tên = đang ở phó bản. Tên map khớp từ khoá phó bản (Công địa...) cũng là phó bản. Cache theo ID + tên.
ModQBang.INST_NAME_KEYS = { "công địa", "công trường" }
local function InInstance(scene)
    if scene < 0 or scene == 0 or scene == 1 or scene == 2 or InCity(scene) or InBank(scene) then return false end
    local cur = U().GetScene()
    local isCur = (scene == cur)
    local nm = isCur and ((U().SceneName and U().SceneName()) or "") or ""
    local key = tostring(scene) .. "|" .. nm
    local c = ModQBang.INST_CACHE[key]
    if c == nil then
        local low = U().GL(nm)
        if isCur and low ~= "" and HasAny(low, ModQBang.INST_NAME_KEYS) then
            c = true
        else
            -- tên tĩnh của ID (bảng scene của game) khác tên map đang hiện => ID là ô phó bản dùng lại
            -- CHỈ so tên khi scene == map đang đứng (U().SceneName() luôn trả tên map đang đứng, không phải scene truyền vào!)
            local byId = ""
            if isCur and type(GetCurrentSceneNameById) == "function" then
                pcall(function() byId = tostring(GetCurrentSceneNameById(scene) or "") end)
            end
            -- bỏ số cuối ("Nhạn môn 1" / "Nhạn môn 4" là cùng loại thành bang, không phải phó bản)
            local function Base(s) return (string.gsub(U().GL(s), "[%s%d]+$", "")) end
            if isCur and low ~= "" and byId ~= "" and Base(byId) ~= Base(nm) then
                c = true
                Log("Q bang: scene " .. scene .. " => phó bản, tên đang hiện / tên theo ID: ", nm .. " / " .. byId)
            else
                local ok, path = pcall(GAutoAdapter.FindPathBetweenMaps, scene, 0)
                c = not (ok and path)
            end
        end
        ModQBang.INST_CACHE[key] = c
    end
    return c
end

-- Điểm đánh trong phó bản theo chữ (Sandy 06/12 23:53: Công địa - tới (31,26), giết 10 quái + 1 boss; diệt hết thì
-- 15 s sau game tự đưa ra khỏi map)
-- Sandy 23:55: đi lại giữa (13,28) và (48,31) là thấy hết quái
-- Sandy 23:58: đánh 2 bên trước, xong ra chính giữa (31,26) chờ
-- (toạ độ minimap: hệ số Công địa = 5 theo tên map / PB_POINT.scale, đã đổi GetPos sang đơn vị này - 08/12)
-- 07/12 00:27 Sandy "thay 3 tọa độ thành 5 tọa độ kiểu iAuto, lưu ý tọa độ đã nhân hệ số": 5 điểm tuần tra của
-- iAuto cho Công địa (resx [MAP] 153=13,29-32,34-48,34-32,20-40,18), đi vòng, bắt đầu từ điểm gần nhất. Toạ độ là
-- đơn vị minimap; GetPos đã chia hệ số scene (SCENE_SCALE[100] = 5) nên dùng thẳng, không nhân thêm.
-- Không còn điểm "giữa chờ": hết vòng thì quay lại điểm đầu (như iAuto method_424). rad = bán kính đánh / tới điểm.
ModQBang.PB_POINT = { XayDung = { rad = 15, scale = 5, pts = { { x = 13, y = 29 }, { x = 32, y = 34 }, { x = 48, y = 34 }, { x = 32, y = 20 }, { x = 40, y = 18 } } } }
-- 08/12 Sandy "chữ Thương ... toạ độ đánh quái theo iAuto, nhớ nhân hệ số": điểm phó bản của iAuto (Class106: Thương
-- Nghiệp method_14 đánh rồi đi (27,27); SPECIAL 125/127/151) cho mọi chữ, áp dụng ở phó bản bất kể ID. Toạ độ minimap như
-- Công địa: GetPos đã chia hệ số scene (theo tên map / đoán theo GetSceneSize / tự học khi kẹt), không nhân thêm.
ModQBang.PB_POINT.ThuongNghiep = { rad = 15, pts = { { x = 27, y = 27 } } }
ModQBang.PB_POINT.CongTrinh = { rad = 15, pts = { { x = 34, y = 24 }, { x = 30, y = 27 } } }
ModQBang.PB_POINT.KyThuat = { rad = 15, pts = { { x = 31, y = 21 }, { x = 31, y = 41 } } }
ModQBang.PB_POINT.NghienCuu = { rad = 15, pts = { { x = 49, y = 48 } } }
ModQBang.PB_POINT.KhuyechTruong = { rad = 8, pts = { { x = 32, y = 32 }, { x = 16, y = 16 }, { x = 48, y = 16 }, { x = 48, y = 48 }, { x = 16, y = 48 } } }
-- Phó bản Khuếch Trương KHÔNG dùng bộ điểm tuần tra (đánh quanh chỗ vào)
ModQBang.PB_KT_NO_PATROL = ModQBang.PB_KT_NO_PATROL or { "Ngũ Thần Động" }
-- 07/12 00:23 Sandy chọn "2 bên rồi giữa, kiểu iAuto" (iAuto Class106 method_10/423/424: đánh quái gần, chỉ khi
-- > 2 s không có gì để đánh mới đi điểm kế). Đổi điểm: 3 s liền không còn quái quanh điểm, hoặc tối đa 60 s/điểm;
-- ở giữa 60 s liền không có quái mà Q chưa xong => đánh lại 2 bên.
ModQBang.PB_IDLE_MS = 3000
ModQBang.PB_MAX_MS = 60000
ModQBang.PB_WAIT_IDLE_MS = 60000
ModQBang.PB_SKIP_NAMES = ModQBang.PB_SKIP_NAMES or {}   -- tên NPC thân thiện trong phó bản (không tính là quái)
if table.getn(ModQBang.PB_SKIP_NAMES) == 0 then
    table.insert(ModQBang.PB_SKIP_NAMES, "KiếmKhách Bang Chúng")
end

-- Số quái quanh (x,y) trong bán kính r. KL3D_ListMobs / KL3D_ListNpcs (Core) trả mọi CObject_PlayerNPC trong map = NPC + quái +
-- pet, toạ độ đúng đơn vị game hiện (như NPC thành bang). Không có cờ thù địch => bỏ pet của mình (BuildMobSkipSet),
-- tên trong PB_SKIP_NAMES, badSid và quái đã chết; người chơi khác không thuộc lớp này. Trả số, tên con đầu tiên.
local function PbMobsNear(x, y, r, nowMs)
    local skip = BuildMobSkipSet()
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local cnt, first = 0, nil
    local mobList = GetMobList()
    for _, n in ipairs(mobList) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) then
            local isDetu = (detuKey ~= "" and string.find(U().GL(n.name), detuKey, 1, true) ~= nil)
            if not skip[n.name] and not isDetu and U().Dist(x, y, n.x, n.y) <= r then
                cnt = cnt + 1
                if not first then first = n.name end
            end
        end
    end
    return cnt, first
end

-- QB-12 (3.6): stay tự bật khi cfg.stay == true, chỉ có 1 điểm, hoặc mọi cặp điểm cách nhau <= 10 ô.
local function CalcPbStay(cfg)
    if not cfg or not cfg.pts then return false, 0 end
    local n = table.getn(cfg.pts)
    if n == 0 then return false, 0 end
    if cfg.stay == true then return true, n end
    if n == 1 then return true, 1 end
    for i = 1, n - 1 do
        for j = i + 1, n do
            if U().Dist(cfg.pts[i].x, cfg.pts[i].y, cfg.pts[j].x, cfg.pts[j].y) > 10 then
                return false, n
            end
        end
    end
    return true, n
end

-- Tránh đi sát cửa phó bản (giả định cửa ở chỗ vào P.x, P.y) khi Q Khuếch Trương chưa xong:
-- nếu khoảng cách (x,y) tới cửa < minD thì trả điểm trên đường thẳng từ cửa qua (x,y) cách cửa đúng minD;
-- nếu (x,y) trùng cửa thì dùng hướng từ cửa tới (32,32).
local function AwayFromDoor(P, x, y, minD)
    minD = tonumber(minD) or 8
    if not P or not P.x or not P.y then return x, y end
    local dx = (x or P.x) - P.x
    local dy = (y or P.y) - P.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d >= minD then return x, y end
    if d < 0.001 then
        dx = 32 - P.x
        dy = 32 - P.y
        d = math.sqrt(dx * dx + dy * dy)
        if d < 0.001 then dx, dy, d = 1, 0, 1 end
    end
    return P.x + dx * (minD / d), P.y + dy * (minD / d)
end

local function InstanceFight(chu, nowMs, m)
    local st = ModQBang.State
    if KL3DUI then KL3DUI._qbNoLootUntil = (tonumber(nowMs) or 0) + 3000 end
    local scene = U().GetScene()
    if not st.pb or st.pb.scene ~= scene then
        -- 08/12: ID phó bản đổi theo lần vào => hệ số toạ độ không bám ID.
        -- Công địa đã có trong KL3DUI.SCALE_BY_NAME (= 5); phó bản khác (VD Thị tập) để khối đoán theo GetSceneSize bên dưới tự chọn 1 / 1.66 / 5 / 8.
        local w, h = -1, -1
        if type(GetSceneSize) == "function" then pcall(function() w, h = GetSceneSize() end) end
        -- chưa có hệ số (phó bản lạ): thử 1 / 1.66 / 5 / 8, lấy hệ số nhỏ nhất đưa vị trí vào trong kích thước map.
        -- Đã chọn hệ số cho phó bản thì khoá lại để MoveTo không tự học đè sai khi kẹt.
        w, h = tonumber(w) or -1, tonumber(h) or -1
        if KL3DUI and ((KL3DUI.SCENE_SCALE_LEARNED and KL3DUI.SCENE_SCALE_LEARNED[scene]) or (KL3DUI.SCENE_SCALE_NAME and KL3DUI.SCENE_SCALE_NAME[scene])) then
            local oldScale = (KL3DUI.SCENE_SCALE_LEARNED and KL3DUI.SCENE_SCALE_LEARNED[scene]) or (KL3DUI.SCENE_SCALE and KL3DUI.SCENE_SCALE[scene])
            if KL3DUI.ClearSceneScaleLearned then
                KL3DUI.ClearSceneScaleLearned(scene)
            else
                if KL3DUI.SCENE_SCALE_LEARNED then KL3DUI.SCENE_SCALE_LEARNED[scene] = nil end
                if KL3DUI.SCENE_SCALE_NAME then KL3DUI.SCENE_SCALE_NAME[scene] = nil end
                if KL3DUI._scaleLocked then KL3DUI._scaleLocked[scene] = nil end
            end
            Log("Q bang: phó bản - bỏ hệ số toạ độ cũ " .. tostring(oldScale) .. " của scene " .. tostring(scene) .. ", đoán lại")
        end
        if GAutoAdapter and GAutoAdapter._qb10Relearned then
            GAutoAdapter._qb10Relearned[scene] = nil
        end
        local scalePicked = (U().SceneScale(scene) ~= 1)
        if U().SceneScale(scene) == 1 and w > 4 and h > 4 and U().SetSceneScale then
            local rx, ry = 0, 0
            pcall(function() local a, b = Player:GetPos() rx = (tonumber(a) or 0) / 1.6 ry = (tonumber(b) or 0) / 1.6 end)
            -- QB-10 (4.1): đoán hệ số phó bản theo tỉ lệ toạ độ Core KL3D_SelfPos trước luật cũ
            local coreMatched = false
            local fx, fy = nil, nil
            local cx, cy = nil, nil
            if type(KL3D_SelfPos) == "function" then
                local okC, rawC = pcall(KL3D_SelfPos)
                if okC and type(rawC) == "string" and rawC ~= "" then
                    local _, _, sx, sy = string.find(rawC, "^([%-%d%.]+)|([%-%d%.]+)$")
                    cx, cy = tonumber(sx), tonumber(sy)
                end
            end
            if cx and cy and cx > 0 and cy > 0 and rx > 0 and ry > 0 then
                fx = rx / cx
                fy = ry / cy
                local bestF, bestErr = nil, 1e9
                for _, cand in ipairs({ 1, 1.66, 5, 8 }) do
                    local err = math.abs(fx - cand) + math.abs(fy - cand)
                    if err < bestErr then
                        bestErr = err
                        bestF = cand
                    end
                end
                if bestF and math.abs(fx - bestF) <= 0.1 * bestF and math.abs(fy - bestF) <= 0.1 * bestF then
                    if bestF ~= 1 then
                        U().SetSceneScale(scene, bestF)
                    end
                    scalePicked = true
                    coreMatched = true
                    Log(string.format("QB-10 he so tu Core: rx/cx=%.2f ry/cy=%.2f -> %s", fx, fy, tostring(bestF)))
                end
            end
            if not coreMatched then
                if fx and fy then
                    Log(string.format("QB-10 doan he so khong co Core, co the sai (fx=%.2f, fy=%.2f)", fx, fy))
                else
                    Log("QB-10 doan he so khong co Core, co the sai")
                end
                if rx > w or ry > h then
                    for _, f in ipairs({ 1.66, 5, 8 }) do
                        if rx / f <= w and ry / f <= h then
                            U().SetSceneScale(scene, f)
                            scalePicked = true
                            Log("Q bang: phó bản - đoán hệ số toạ độ " .. f .. " theo kích thước map")
                            break
                        end
                    end
                elseif rx > 0 or ry > 0 then
                    scalePicked = true
                end
            end
        end
        if scalePicked and U().LockSceneScale then
            U().LockSceneScale(scene)
        end
        Log("Q bang: phó bản - tên map / kích thước / hệ số: ", (U().SceneName and U().SceneName() or "?") .. " / " .. tostring(w) .. "x" .. tostring(h) .. " / " .. tostring(U().SceneScale(scene)))
        local px, py = U().GetPos()
        st.pb = { scene = scene, x = px, y = py, enterAt = nowMs, mapW = w, mapH = h, tried = {}, talked = {} }   -- cfg / ph / pi đặt ngay dưới (điểm gần nhất)
        ResetPbFightState()
        local mCnt, mFirst = PbMobsNear(px, py, 60, nowMs)
        Log("Q bang: vào phó bản scene " .. scene .. " tại (" .. math.floor(px) .. "," .. math.floor(py) .. "), quái dò thấy=" .. tostring(mCnt) .. (mFirst and " - " or ""), mFirst or "")
    end
    local P = st.pb
    -- Trong phó bản luôn đi bộ, cấm gọi ngựa trước mọi nhánh (kể cả nhánh hộ tống đệ tử).
    local gc = GAutoAdapter.Config
    local oldRide = gc.RideDist
    gc.RideDist = 0
    if U().IsMounted and U().IsMounted() and GAutoAdapter.Ride then
        KL3DUI.SetAutoTrain(false)
        local rRide = GAutoAdapter.Ride(false, nowMs)
        if rRide == "CASTING" then gc.RideDist = oldRide return "PB_XUONG_NGUA_CASTING" end
    elseif GAutoAdapter and GAutoAdapter._ride and GAutoAdapter._ride.castUntil ~= 0 and GAutoAdapter.Ride then
        GAutoAdapter.Ride(false, nowMs)
    end
    -- nạp lại Lua khi đang trong phó bản: st.pb cũ chưa có pha => lấy lại cấu hình điểm
    -- Q Khuếch Trương có nhiều loại phó bản với scene ID động: mọi phó bản đều dùng bộ điểm tuần tra 5 điểm
    -- để tìm đệ tử, trừ phó bản thuộc danh sách loại trừ PB_KT_NO_PATROL (đánh quanh chỗ vào P.x, P.y, rad=30).
    local wantCfg = ModQBang.PB_POINT[chu.id]
    local ktSceneName = nil
    local isNoPatrolMap = false
    if P.cfgDisabled then
        wantCfg = nil
    elseif chu.id == "KhuyechTruong" then
        ktSceneName = U().SceneName and U().SceneName() or ""
        local lowSn = U().GL(ktSceneName)
        for _, ten in ipairs(ModQBang.PB_KT_NO_PATROL or {}) do
            local keyEx = U().GL(U().ToGame(ten))
            if keyEx ~= "" and string.find(lowSn, keyEx, 1, true) then
                isNoPatrolMap = true
                break
            end
        end
        if isNoPatrolMap then
            if not P.enterAt or nowMs < P.enterAt then P.enterAt = nowMs end
            if not P.ntdPatrol and not P.detuSeen and (nowMs - P.enterAt) >= 60000 then
                P.ntdPatrol = true
                local baseCfg = ModQBang.PB_POINT.KhuyechTruong
                local mw = tonumber(P.mapW) or 64
                local mh = tonumber(P.mapH) or 64
                local sx = (mw > 4) and (mw / 64) or 1
                local sy = (mh > 4) and (mh / 64) or 1
                local scaledPts = {}
                for _, pt in ipairs(baseCfg.pts) do
                    table.insert(scaledPts, { x = math.floor(pt.x * sx + 0.5), y = math.floor(pt.y * sy + 0.5) })
                end
                P.ntdCfg = { rad = baseCfg.rad, pts = scaledPts }
                local snRaw = (ktSceneName and ktSceneName ~= "") and ktSceneName or "?"
                Log("Q bang: phó bản Khuếch Trương - ", snRaw .. U().ToGame(": sau 60s chưa thấy đệ tử, chuyển sang tuần tra 5 điểm tìm đệ tử"))
            end
            wantCfg = P.ntdPatrol and P.ntdCfg or nil
        end
    end
    if not P.ph or P.cfg ~= wantCfg then
        -- vừa vào / nạp lại Lua: lấy cấu hình điểm, bắt đầu từ điểm gần nhất (iAuto method_424)
        P.cfg = wantCfg
        P.ph = "side"
        P.pi = 1
        P.atPt = nil
        P.idleSince = nil
        P.goSince = nil
        P.lastPx = nil
        P.lastPy = nil
        P.stillSince = nil
        local isStay, nPts = CalcPbStay(P.cfg)
        P.stay = isStay
        if P.cfg and P.cfg.pts then
            Log("QB-12 pho ban stay=" .. tostring(P.stay) .. " (" .. tostring(nPts) .. " diem)")
        end
        if chu.id == "KhuyechTruong" and not P.cfgDisabled then
            local modeMsg = wantCfg and "tuần tra 5 điểm tìm đệ tử" or "đánh quanh chỗ vào (danh sách loại trừ)"
            local snRaw = (ktSceneName and ktSceneName ~= "") and ktSceneName or "?"
            Log("Q bang: phó bản Khuếch Trương - ", snRaw .. ": " .. U().ToGame(modeMsg))
        end
        if P.cfg and P.cfg.pts then
            local px0, py0 = U().GetPos()
            local bd = 99999
            for i = 1, table.getn(P.cfg.pts) do
                local d = U().Dist(px0, py0, P.cfg.pts[i].x, P.cfg.pts[i].y)
                if d < bd then bd = d P.pi = i end
            end
            Log("Q bang: phó bản - bắt đầu từ điểm gần nhất (" .. P.cfg.pts[P.pi].x .. "," .. P.cfg.pts[P.pi].y .. ")")
        end
    end
    -- Q Khuếch Trương (iAuto Class106.method_12): trong phó bản, tìm NPC "đệ tử".
    -- Q cứu viện (id 600026 / "cứu viện"): 1 đệ tử, nói xong bám theo sid hộ tống ra cửa (QB-03).
    -- Q khác (vd 600025 chỉ điểm nhiều đệ tử): không hộ tống, ghi nhớ sid đã nói trong 60 s để nói lần lượt từng người.
    local isKT = (chu and chu.id == "KhuyechTruong")
    local rescueQ = isKT and m and (m.id == 600026 or HasAny(U().GL(m.memo or ""), { "cứu viện" }))
    local escortNpc = nil
    local liveDetu = false
    if isKT then
        if U().NpcDialogOpen() then
            if not ClickKind(10) then ClickAll() end
            U().NpcClose()
            gc.RideDist = oldRide
            return "PB_DETU_BAM"
        end
        local pxD, pyD = U().GetPos()
        local bd = 60
        if rescueQ and P.detuSeen and P.detuSeen.sid then
            for _, n in ipairs(ListNpcsRaw()) do
                if n.sid == P.detuSeen.sid then
                    if (not n.name or n.name == "") and P.detuSeen.name then
                        n.name = P.detuSeen.name
                    end
                    escortNpc = n
                    bd = U().Dist(pxD, pyD, n.x, n.y)
                    break
                end
            end
        end
        if not escortNpc then
            local detuKey = U().GL(U().ToGame("đệ tử"))
            local talked = P.talked
            local bestFresh, bdFresh = nil, 60
            local bestAny, bdAny = nil, 60
            for _, n in ipairs(ListNpcs()) do
                local ln = U().GL(n.name)
                if detuKey ~= "" and string.find(ln, detuKey, 1, true) then
                    local d = U().Dist(pxD, pyD, n.x, n.y)
                    if d < bdAny then bdAny = d bestAny = n end
                    if not rescueQ then
                        local recent = false
                        if talked and n.sid and talked[n.sid] then
                            local t = talked[n.sid]
                            if nowMs < t then
                                talked[n.sid] = nowMs
                                recent = true
                            elseif (nowMs - t) < 60000 then
                                recent = true
                            end
                        end
                        if not recent and d < bdFresh then bdFresh = d bestFresh = n end
                    end
                end
            end
            if not rescueQ and bestFresh then
                escortNpc, bd = bestFresh, bdFresh
            elseif bestAny then
                escortNpc, bd = bestAny, bdAny
            end
        end
        if escortNpc then
            liveDetu = true
            if not P.detuSeen then
                Log("Q bang: phó bản Khuếch Trương - thấy đệ tử ", tostring(escortNpc.name or "") .. U().ToGame(" tại (") .. math.floor(escortNpc.x or 0) .. "," .. math.floor(escortNpc.y or 0) .. ")")
            end
            P.detuSeen = { x = escortNpc.x, y = escortNpc.y, name = escortNpc.name, sid = escortNpc.sid, at = nowMs }
            P.detuWasLive = true
        elseif P.detuSeen then
            if rescueQ and P.detuTalkAt and P.detuWasLive then
                P.detuWasLive = false
                LogNpcsNear("hộ tống - không thấy đệ tử", math.floor((P.detuSeen.x or 0) + 0.5), math.floor((P.detuSeen.y or 0) + 0.5), 30)
            end
            if nowMs < P.detuSeen.at then
                P.detuSeen.at = nowMs
            end
            local keepMs = (rescueQ and P.detuTalkAt) and 120000 or 30000
            if nowMs - P.detuSeen.at <= keepMs then
                escortNpc = P.detuSeen
                bd = U().Dist(pxD, pyD, escortNpc.x, escortNpc.y)
            else
                P.detuSeen = nil
                P.detuWasLive = false
                Log("Q bang: phó bản Khuếch Trương - mất dấu đệ tử, tuần tra tiếp")
            end
        end
        if rescueQ and P.detuTalkAt then
            local mobNearHT = escortNpc and PbMobsNear(escortNpc.x, escortNpc.y, 12) or 0
            if not P.hotongLogAt or nowMs < P.hotongLogAt or nowMs - P.hotongLogAt >= 5000 then
                P.hotongLogAt = nowMs
                local rx = math.floor((pxD or 0) + 0.5)
                local ry = math.floor((pyD or 0) + 0.5)
                local cx = math.floor((P.x or 0) + 0.5)
                local cy = math.floor((P.y or 0) + 0.5)
                if escortNpc then
                    local dx = math.floor((escortNpc.x or 0) + 0.5)
                    local dy = math.floor((escortNpc.y or 0) + 0.5)
                    Log("Q bang: hộ tống - tôi (" .. rx .. "," .. ry .. ") đệ tử (" .. dx .. "," .. dy .. ") sid=" .. tostring(escortNpc.sid or "?") .. " " .. (liveDetu and "thật" or "nhớ") .. ", cửa (" .. cx .. "," .. cy .. "), quái quanh đệ tử=" .. tostring(mobNearHT))
                else
                    Log("Q bang: hộ tống - tôi (" .. rx .. "," .. ry .. ") đệ tử (mất dấu) sid=-, cửa (" .. cx .. "," .. cy .. "), quái quanh đệ tử=0")
                end
            end
            if escortNpc then
                local ex, ey = AwayFromDoor(P, escortNpc.x, escortNpc.y, 8)
                if mobNearHT > 0 then
                    local r = Fight({ x = ex, y = ey, scene = scene, rad = 10, pb = true }, nowMs)
                    gc.RideDist = oldRide
                    return r
                end
                if bd > 5 then
                    KL3DUI.SetAutoTrain(false)
                    local _, ms = GAutoAdapter.MoveTo(ex, ey, scene, nowMs)
                    gc.RideDist = oldRide
                    if ms == "KET_CUNG" then return "KET_CUNG" end
                    return "PB_HOTONG_DI"
                end
                KL3DUI.SetAutoTrain(false)
                gc.RideDist = oldRide
                return "PB_HOTONG_CHO"
            end
        elseif escortNpc then
            local mobNear = PbMobsNear(escortNpc.x, escortNpc.y, 15)
            -- Chỉ nói chuyện kích hoạt đệ tử khi chưa vào chế độ hộ tống và quanh đệ tử không có quái mỗi 10s
            if mobNear == 0 and (not st.detuAt or nowMs < st.detuAt or nowMs - st.detuAt >= 10000) then
                if bd > 4 then
                    local mx, my = AwayFromDoor(P, escortNpc.x, escortNpc.y, 8)
                    local _, ms = GAutoAdapter.MoveTo(mx, my, scene, nowMs)
                    gc.RideDist = oldRide
                    if ms == "KET_CUNG" then return "KET_CUNG" end
                    return "PB_DETU_DI"
                end
                if liveDetu then
                    st.detuAt = nowMs
                    local okt, why = U().NpcTalk(escortNpc, nowMs, "qb_detu")
                    if rescueQ then
                        Log("Q bang: phó bản Khuếch Trương - nói NPC đệ tử (", tostring(escortNpc.name or "") .. ", sid=" .. tostring(escortNpc.sid or "?") .. U().ToGame(") mở đợt quái."))
                        if not P.detuTalkAt then
                            P.detuTalkAt = nowMs
                            Log("Q bang: phó bản Khuếch Trương - bắt đầu hộ tống đệ tử ra cửa")
                        end
                    else
                        P.talked = P.talked or {}
                        local talkedOk = okt or (why ~= "CORE_CU" and why ~= "KHONG_THAY_NPC" and why ~= "CHO" and why ~= "ERR")
                        if talkedOk and escortNpc.sid then
                            P.talked[escortNpc.sid] = nowMs
                        end
                        local nTalked = 0
                        for sidKey in pairs(P.talked) do nTalked = nTalked + 1 end
                        Log("Q bang: phó bản Khuếch Trương - nói NPC đệ tử (", tostring(escortNpc.name or "") .. ", sid=" .. tostring(escortNpc.sid or "?") .. U().ToGame(") - đã nói " .. tostring(nTalked) .. " người"))
                    end
                    gc.RideDist = oldRide
                    return "PB_DETU_NOI"
                end
            end
        elseif not P.noDetuLogged and U().Dist(pxD, pyD, 32, 32) <= 20 then
            P.noDetuLogged = true
            LogNpcsNear("phó bản Khuếch Trương chưa thấy đệ tử", math.floor(pxD), math.floor(pyD), 60)
        end
    end
    if U().NpcDialogOpen() then U().NpcClose() end
    local tx, ty, rad = P.x, P.y, 30
    if isKT then tx, ty = AwayFromDoor(P, P.x, P.y, 10) end
    if escortNpc then
        -- Chưa vào chế độ hộ tống (đang dọn quái quanh đệ tử trước khi nói chuyện): bám sát đệ tử nhưng tránh cửa
        tx, ty = AwayFromDoor(P, escortNpc.x, escortNpc.y, 8)
        rad = 15
        local r = Fight({ x = tx, y = ty, scene = scene, rad = rad, pb = true }, nowMs)
        gc.RideDist = oldRide
        return r
    end
    local cfg = P.cfg
    local mobCntForStat = nil
    if cfg and cfg.pts and table.getn(cfg.pts) > 0 then
        local n = table.getn(cfg.pts)
        local px, py = U().GetPos()
        if P.ph == "wait" and cfg.wait then
            -- giữa: đánh mọi thứ tới (boss) tới khi Q xong; 60 s liền không có quái mà chưa xong => đánh lại 2 bên
            tx, ty, rad = cfg.wait.x, cfg.wait.y, 20
            if U().Dist(px, py, tx, ty) <= rad then
                mobCntForStat = PbMobsNear(tx, ty, rad, nowMs)
                if mobCntForStat > 0 then P.idleSince = nil
                elseif not P.idleSince then P.idleSince = nowMs end
                if P.idleSince and nowMs - P.idleSince > ModQBang.PB_WAIT_IDLE_MS then
                    P.ph = "side"
                    P.pi = 1
                    P.atPt = nil
                    P.idleSince = nil
                    P.goSince = nil
                    Log("Q bang: phó bản - chờ giữa 60 s không có quái, đánh lại 2 bên")
                    tx, ty = cfg.pts[1].x, cfg.pts[1].y
                end
            else
                P.idleSince = nil
            end
        else
            -- 2 bên: ở điểm (bán kính rad); nếu P.stay thì chờ 60 s hết quái mới đổi điểm;
            -- ngược lại: hết quái 3 s VÀ đứng yên > 2 s, hoặc tối đa 60 s -> sang điểm kế.
            P.ph = "side"
            if P.pi > n then P.pi = 1 end
            local pt = cfg.pts[P.pi]
            tx, ty, rad = pt.x, pt.y, (cfg.rad or 20)
            if isKT then tx, ty = AwayFromDoor(P, tx, ty, 8) end
            if U().Dist(px, py, tx, ty) <= rad then
                P.goSince = nil
                if not P.atPt or nowMs < P.atPt then P.atPt = nowMs end
                if not P.lastPx or not P.lastPy or U().Dist(px, py, P.lastPx, P.lastPy) > 0.5 then
                    P.lastPx = px
                    P.lastPy = py
                    P.stillSince = nowMs
                elseif not P.stillSince or nowMs < P.stillSince then
                    P.stillSince = nowMs
                end
                mobCntForStat = PbMobsNear(tx, ty, rad, nowMs)
                if mobCntForStat > 0 then P.idleSince = nil
                elseif not P.idleSince or nowMs < P.idleSince then P.idleSince = nowMs end
                local why = nil
                if P.stay then
                    if P.idleSince and nowMs - P.idleSince >= ModQBang.PB_WAIT_IDLE_MS then why = "stay het quai 60s" end
                else
                    local stillOk = P.stillSince and (nowMs - P.stillSince) > 2000
                    if P.idleSince and nowMs - P.idleSince >= ModQBang.PB_IDLE_MS and stillOk then why = "het quai 3s"
                    elseif nowMs - P.atPt > ModQBang.PB_MAX_MS then why = "qua 60s" end
                end
                if why then
                    P.atPt = nil
                    P.idleSince = nil
                    P.goSince = nil
                    P.stillSince = nil
                    if P.pi < n then
                        P.pi = P.pi + 1
                        local nx = cfg.pts[P.pi]
                        Log("Q bang: phó bản - sang điểm (" .. nx.x .. "," .. nx.y .. ") - " .. why)
                        tx, ty = nx.x, nx.y
                    elseif cfg.wait then
                        P.ph = "wait"
                        Log("Q bang: phó bản - đã đánh 2 bên, ra giữa (" .. cfg.wait.x .. "," .. cfg.wait.y .. ") chờ - " .. why)
                        tx, ty = cfg.wait.x, cfg.wait.y
                    else
                        P.pi = 1
                        if n > 1 then Log("Q bang: phó bản - quay lại điểm (" .. cfg.pts[1].x .. "," .. cfg.pts[1].y .. ") - " .. why) end
                        tx, ty = cfg.pts[1].x, cfg.pts[1].y
                    end
                end
            else
                P.atPt = nil
                P.idleSince = nil
                P.lastPx = nil
                P.lastPy = nil
                P.stillSince = nil
                if not P.goSince or nowMs < P.goSince then P.goSince = nowMs end
                local stuckCnt = (GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.stuckCount) or 0
                if (nowMs - P.goSince) >= 45000 or stuckCnt >= 6 then
                    local oldx, oldy = tx, ty
                    P.goSince = nil
                    if n > 1 then
                        P.pi = P.pi + 1
                        if P.pi > n then P.pi = 1 end
                        local nx = cfg.pts[P.pi]
                        Log("Q bang: phó bản - bỏ điểm (" .. oldx .. "," .. oldy .. ") không tới được, sang điểm (" .. nx.x .. "," .. nx.y .. ")")
                        tx, ty = nx.x, nx.y
                    else
                        Log("Q bang: phó bản - bỏ điểm (" .. oldx .. "," .. oldy .. ") không tới được, đánh quanh chỗ vào")
                        P.cfg = nil
                        P.cfgDisabled = true
                        tx, ty, rad = P.x, P.y, 30
                        if isKT then tx, ty = AwayFromDoor(P, P.x, P.y, 10) end
                    end
                    if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
                    elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
                end
            end
        end
    end
    if isKT then tx, ty = AwayFromDoor(P, tx, ty, 8) end
    -- QB-12 (mục 5): thống kê mỗi 60 s trong phó bản
    if not st.pbStatSince or nowMs < st.pbStatSince then
        st.pbStatSince = nowMs
        st.pbStatDoi = 0
        st.pbStatSumMs = 0
        st.pbStatGapN = 0
        st.pbStatLastAt = nil
        st.pbStatNoMobMs = 0
        st.pbStatTickAt = nowMs
    else
        local dt = (st.pbStatTickAt and nowMs >= st.pbStatTickAt) and (nowMs - st.pbStatTickAt) or 0
        if dt > 5000 then dt = 0 end
        st.pbStatTickAt = nowMs
        if mobCntForStat == nil then mobCntForStat = PbMobsNear(tx, ty, rad, nowMs) end
        if mobCntForStat == 0 then
            st.pbStatNoMobMs = (st.pbStatNoMobMs or 0) + dt
        end
        if nowMs - st.pbStatSince >= 60000 then
            local nDoi = st.pbStatDoi or 0
            local tbMs = 0
            if (st.pbStatGapN or 0) > 0 then
                tbMs = math.floor((st.pbStatSumMs or 0) / st.pbStatGapN + 0.5)
            end
            local noMobSec = math.floor((st.pbStatNoMobMs or 0) / 1000 + 0.5)
            Log("QB-12 thong ke 60s: doi=" .. tostring(nDoi) .. " tb=" .. tostring(tbMs) .. " khong_quai=" .. tostring(noMobSec) .. "s")
            st.pbStatSince = nowMs
            st.pbStatDoi = 0
            st.pbStatSumMs = 0
            st.pbStatGapN = 0
            st.pbStatLastAt = nil
            st.pbStatNoMobMs = 0
        end
    end
    local pbName = nil
    if not isKT and m and m.memo then
        local nm = Between(m.memo, "#R", "#W")
        if nm and nm ~= "" and string.len(nm) <= 40 then pbName = nm end
    end
    local old = C.BanKinh
    C.BanKinh = rad
    local okf, r = pcall(Fight, { x = tx, y = ty, scene = scene, pb = true, name = pbName }, nowMs)
    if gc then gc.RideDist = oldRide end
    C.BanKinh = old
    if not okf then return "PB_LOI_" .. tostring(r) end
    return r
end

ModQBang.PB_EXIT_KEYS = { "rời khỏi", "ra khỏi", "rời công", "trở về", "về thành", "thành bang", "rời đi", "truyền tống" }
local function LeaveInstance(nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    if not st.pb or st.pb.scene ~= scene then
        local px, py = U().GetPos()
        st.pb = { scene = scene, x = px, y = py, tried = {} }
    end
    local P = st.pb
    -- Q xong: game tự đưa ra sau ~15 s => chờ 30 s trước khi tự tìm NPC rời
    if not P.doneAt then P.doneAt = nowMs Log("Q bang: phó bản xong - chờ game đưa ra (tối đa 30 s)") end
    if nowMs - P.doneAt < 30000 then KL3DUI.SetAutoTrain(false) return "PB_CHO_GAME_DUA_RA" end
    if P.leaveAt and nowMs - P.leaveAt < 10000 then
        if nowMs - P.leaveAt > 800 then Call("DoConfirm") end
        return "PB_CHO_ROI"
    end
    KL3DUI.SetAutoTrain(false)
    if U().NpcDialogOpen() then
        if not P.openAt then P.openAt = nowMs return "PB_CHO_HOI_THOAI" end
        if nowMs - P.openAt < 800 then return "PB_CHO_HOI_THOAI" end
        P.openAt = nil
        for _, o in ipairs(Options()) do
            if HasAny(U().GL(o.text), ModQBang.PB_EXIT_KEYS) and not HasAny(U().GL(o.text), ModQBang.EXIT_NEVER_KEYS) then
                ClickO(o)
                P.leaveAt = nowMs
                Log("Q bang: rời phó bản - dòng: ", tostring(o.text))
                return "PB_ROI"
            end
        end
        LogOptions("phó bản: NPC " .. tostring(P.cur or "") .. " không có dòng rời")
        U().NpcClose()
        if P.cur then P.tried[P.cur] = true end
        P.cur = nil
        return "PB_THU_NPC_KHAC"
    end
    -- NPC gần nhất chưa thử
    local px, py = U().GetPos()
    local best, bd = nil, 9999
    for _, n in ipairs(ListNpcs()) do
        local d = U().Dist(px, py, n.x, n.y)
        if not P.tried[n.sid] and d < bd then best, bd = n, d end
    end
    if not best then
        LogNpcsNear("phó bản: không có NPC rời", math.floor(px), math.floor(py), 80)
        return Stop("KHONG_RA_DUOC_PHO_BAN scene " .. scene .. " - xem log NPC, cho biet cach ra")
    end
    if bd > 3 then
        local _, s = GAutoAdapter.MoveTo(best.x, best.y, scene, nowMs, 2)
        return "PB_DI_NPC_" .. tostring(s)
    end
    if P.talkSid == best.sid and P.talkAt and nowMs - P.talkAt > 6000 then
        P.tried[best.sid] = true   -- nói mãi không mở hộp (quái / NPC câm)
        return "PB_BO_" .. tostring(best.name)
    end
    if P.talkSid ~= best.sid then P.talkSid = best.sid P.talkAt = nowMs end
    P.cur = best.sid
    local ok, why = U().NpcTalk({ sid = best.sid, x = best.x, y = best.y, name = best.name }, nowMs, "qb_pb_exit")
    return "PB_NOI_" .. tostring(why)
end

-- ---------------------------------------------------------------------------
-- Thứ tự chạy: C.Order lọc theo C.Chu
-- ---------------------------------------------------------------------------
local function OrderedChu()
    local out = {}
    local seen = {}
    local order = C.Order
    if not order or table.getn(order) == 0 then order = ModQBang.DEFAULT_ORDER end
    for _, id in ipairs(order) do
        local c = CHU_BY_ID[id]
        if c and C.Chu[id] and not seen[id] then table.insert(out, c) seen[id] = true end
    end
    return out
end

-- Xem nhanh (không thao tác): Q nào trong sổ khớp chữ nào, thứ tự chạy
function ModQBang.Scan()
    local out = {}
    local list = ReadMissions()
    for _, chu in ipairs(ModQBang.CHU) do
        local m = MissionOf(chu, list)
        if m then
            local aim = ParseAim(m.memo)
            table.insert(out, chu.id .. ":id=" .. m.id .. (m.done and ":XONG" or "") .. (m.fail and ":THAT_BAI" or "")
                .. (aim and (":aim=" .. aim.x .. "," .. aim.y .. "," .. aim.scene) or ""))
        end
    end
    local ord = {}
    local outSt = ModQBang.State.out or {}
    local huyAtSt = ModQBang.State.huyAt or {}
    local nowScan = tonumber(ModQBang.State.stepAt) or 0
    local maxHuyMs = tonumber(C.ChoSauHuyMs) or 300000
    for _, c in ipairs(OrderedChu()) do
        local suf = ""
        if outSt[c.id] then
            suf = "(het)"
        elseif huyAtSt[c.id] and nowScan >= huyAtSt[c.id] and (nowScan - huyAtSt[c.id]) < maxHuyMs then
            local remSec = math.floor((maxHuyMs - (nowScan - huyAtSt[c.id]) + 999) / 1000)
            suf = "(cho_huy " .. tostring(remSec) .. "s)"
        end
        table.insert(ord, c.id .. suf)
    end
    return "scene=" .. tostring(U().GetScene()) .. " city=" .. tostring(InCity(U().GetScene())) .. " missions=" .. table.getn(list)
        .. " thu_tu=" .. table.concat(ord, ">") .. " " .. table.concat(out, " ; ")
end

function ModQBang.Reset()
    ModQBang.State = {}
    Log("Q bang: đã xoá trạng thái.")
end

function ModQBang.ResetTam()
    local old = ModQBang.State or {}
    ModQBang.State = {
        out = old.out,
        outLyDo = old.outLyDo,
        huyAt = old.huyAt,
        cityScene = old.cityScene,
        citySpawn = old.citySpawn,
    }
end

local StepInner
-- Ghi log mỗi khi trạng thái đổi (bỏ qua QB_THAO_TAC) + nội dung Q mới, để đọc LoiDuLieu.txt biết Q bang kẹt ở bước nào.
function ModQBang.Step(nowMs)
    local s = tostring(StepInner(nowMs))
    local st = ModQBang.State
    -- M4: Lộ trình liên map kẹt -> thử về thành bang (VE_GATE / phù) 1 lần trước khi DỪNG
    if string.find(s, "KET_LO_TRINH", 1, true) then
        local curSc = U().GetScene()
        if not InCity(curSc) and st.ketGateTried ~= curSc then
            st.ketGateTried = curSc
            st.ketGateMode = true
            st.q = nil
            if GAutoAdapter then
                if GAutoAdapter._dt then GAutoAdapter._dt.bad = {} GAutoAdapter._dt.ver = (GAutoAdapter._dt.ver or 0) + 1 end
                if GAutoAdapter._mv then GAutoAdapter._mv.noPathKey = nil end
                if GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
            end
            Log("Q bang: KET_LO_TRINH tại map " .. tostring(curSc) .. " - thử về thành bang (VE_GATE / phù) trước khi dừng.")
            local rGate = GoCity(nowMs)
            s = "QB_VE_GATE_" .. tostring(rGate)
        else
            st.ketGateMode = nil
            local px, py = U().GetPos()
            s = Stop("KET_LO_TRINH tai map " .. tostring(curSc) .. " (" .. math.floor(px) .. "," .. math.floor(py) .. ")")
        end
    elseif string.find(s, "KET_CUNG", 1, true) then
        local px, py = U().GetPos()
        s = Stop("KET_CUNG tai (" .. math.floor(px) .. "," .. math.floor(py) .. ") map " .. tostring(U().GetScene()))
    elseif string.find(s, "KHONG_RA_DUOC_THANH_BANG", 1, true) then
        s = Stop("KHONG_RA_DUOC_THANH_BANG tai map " .. tostring(U().GetScene()) .. " - xem log NPC / dong hoi thoai, cho biet NPC ra thanh")
    elseif string.find(s, "KHONG_VAO_DUOC_THANH_BANG", 1, true) then
        s = Stop("KHONG_VAO_DUOC_THANH_BANG tai map " .. tostring(U().GetScene()) .. " - xem log dong hoi thoai / NPC")
    end
    local st = ModQBang.State
    local n = tonumber(nowMs) or 0
    -- tối đa 1 dòng / 3 s để trạng thái đánh quái/di chuyển đổi liên tục không làm đầy log (QB_DUNG_* luôn ghi)
    if s ~= "QB_THAO_TAC" and s ~= st.lastLogStatus
       and (n - (st.lastLogAt or -100000) >= 3000 or string.find(s, "QB_DUNG", 1, true)) then
        st.lastLogStatus = s
        st.lastLogAt = n
        Log("Q bang: ", s)
    end
    return s
end

StepInner = function(nowMs)
    nowMs = tonumber(nowMs) or 0
    local st = ModQBang.State
    -- Auto vừa bật lại / mở lại (hơn 30 s không chạy bước nào, hoặc đồng hồ GUI quay lại): đếm lại 15 phút
    if not st.stepAt or nowMs < st.stepAt or nowMs - st.stepAt > 30000 then
        st.memoAt = nowMs st.aimTalk = 0 st.q = nil
    end
    st.stepAt = nowMs
    if not C.Enabled then st.stepAt = nil return "QB_TAT" end
    HideGuildInfoIfOpen(nowMs)
    if U().IsDead() then return Stop("CHET") end

    -- vừa bấm "Vào thành": ghi nhớ scene thành bang
    local scene = U().GetScene()
    if st.waitCityFrom and scene ~= st.waitCityFrom and scene >= 0 then
        st.cityScene = scene
        ModQBang.CITY_SCENES[scene] = true
        st.waitCityFrom = nil
        local sx, sy = U().GetPos()
        st.citySpawn = { x = sx, y = sy }
        st.exit = nil
        Log("Q bang: đã vào thành bang (scene " .. scene .. ")")
    end
    if InCity(scene) and not st.citySpawn then
        local sx, sy = U().GetPos()
        st.citySpawn = { x = sx, y = sy }
    end
    if not InCity(scene) then st.exit = nil end

    if st.exitStop then
        st.exitStop = nil
        return Stop("KHONG_RA_DUOC_THANH_BANG tai map " .. tostring(scene) .. " - xem log NPC / dong hoi thoai, cho biet NPC ra thanh")
    end
    -- Nếu đang chạy hàng đợi ở map ngoài mà server vừa dịch chuyển vào phó bản (VD: nói với Vương Thẩm Chi ở Tô Châu
    -- rồi bị đưa vào Thị tập scene 65), hủy ngay hàng đợi cũ để vào nhánh InstanceFight xuống ngựa & đánh quái.
    if st.q and InInstance(scene) and not InInstance(st.qScene) then
        Log("Q bang: đã vào phó bản (scene " .. tostring(scene) .. "), hủy hàng đợi cũ để xử lý phó bản.")
        st.q = nil
    end
    if RunQueue(nowMs) then return "QB_THAO_TAC" end
    if st.ketCung then
        st.ketCung = nil
        local px, py = U().GetPos()
        return Stop("KET_CUNG tai (" .. math.floor(px) .. "," .. math.floor(py) .. ") map " .. tostring(scene))
    end
    -- M4: đang thử về thành bang sau khi bị KET_LO_TRINH
    if st.ketGateMode then
        if InCity(scene) then
            st.ketGateMode = nil
            st.ketGateTried = nil
            Log("Q bang: đã về thành bang thành công sau khi thử VE_GATE.")
        else
            local rGate = GoCity(nowMs)
            if string.find(tostring(rGate), "KET_LO_TRINH", 1, true) or string.find(tostring(rGate), "KHONG_VAO_DUOC", 1, true) then
                st.ketGateMode = nil
                local px, py = U().GetPos()
                return Stop("KET_LO_TRINH tai map " .. tostring(scene) .. " (" .. math.floor(px) .. "," .. math.floor(py) .. ")")
            end
            return "QB_VE_" .. tostring(rGate)
        end
    end
    if st.noGiver then
        local id = st.noGiver
        st.noGiver = nil
        return Stop("KHONG_THAY_NPC_GIAO_Q_" .. id .. " (scene " .. tostring(scene) .. ") - xem log NPC quanh do")
    end

    local chus = OrderedChu()
    if table.getn(chus) == 0 then return "QB_CHUA_CHON_CHU" end
    st.out = st.out or {}
    st.tries = st.tries or {}
    local list = ReadMissions()
    local chu = nil
    local chuSan = nil
    local chuCho = nil
    for _, c in ipairs(chus) do
        if not st.out[c.id] then
            if MissionOf(c, list) ~= nil then
                chu = c
                break
            elseif not DangChoHuy(c, nowMs) then
                if not chuSan then chuSan = c end
            else
                if not chuCho then chuCho = c end
            end
        end
    end
    if not chu then chu = chuSan or chuCho end
    if not chu then
        local sameReason = nil
        local allSame = true
        local lyDo = st.outLyDo or {}
        for _, c in ipairs(chus) do
            local r = lyDo[c.id]
            if not r or r == "" then
                allSame = false
                break
            end
            if not sameReason then
                sameReason = r
            elseif sameReason ~= r then
                allSame = false
                break
            end
        end
        if allSame and sameReason then return Stop(sameReason) end
        return Stop("HET_LUOT")
    end

    -- Q bang thất bại: luôn hủy rồi làm Q bang tiếp (Sandy yêu cầu 11/12: "Q hỏng thì hủy và về làm Q bang tiếp"; chỉ hủy Q thuộc Q bang).
    if not st.failAt or nowMs < st.failAt or nowMs - st.failAt > 5000 then
        for _, m in ipairs(list) do
            if m.fail then
                local isQBang = false
                for _, c in ipairs(ModQBang.CHU) do
                    if MissionOf(c, { m }) ~= nil then
                        isQBang = true
                        break
                    end
                end
                if isQBang then
                    st.failAt = nowMs
                    Log("Q bang: Q hỏng - hủy rồi làm Q bang tiếp: ", m.name)
                    Abandon({ m }, function() return false end, "thất bại")
                    return "QB_HUY_Q_THAT_BAI"
                end
            end
        end
    end

    -- Phó bản riêng của Q
    -- 08/12: ID scene ở bảng này là của iAuto (TLBB). Ở Kiếm Long 148-150... là map thường, và ID phó bản do máy chủ
    -- cấp động => chỉ dùng khi đúng là đang trong phó bản; phó bản ID khác thì InstanceFight (PB_POINT) lo.
    local sp = ModQBang.SPECIAL[scene]
    if sp and sp[chu.id] and InInstance(scene) then return "QB_" .. chu.id .. "_" .. Special(chu, sp[chu.id], nowMs) end

    local m = MissionOf(chu, list)
    if m then
        st.tries[chu.id] = 0
        if st.huyAt and st.huyAt[chu.id] then
            local hKey = (m.id and m.id > 0) and m.id or ("idx_" .. tostring(m.idx))
            local lastHuy = st.huyIdAt and st.huyIdAt[hKey]
            local stillOld = lastHuy and nowMs >= lastHuy and (nowMs - lastHuy) < 5000
            if not stillOld then
                local waitedSec = math.floor((nowMs - st.huyAt[chu.id]) / 1000)
                if waitedSec < 0 then waitedSec = 0 end
                st.huyAt[chu.id] = nil
                if st.huyTry then st.huyTry[chu.id] = nil end
                if st.huyLogAt then st.huyLogAt[chu.id] = nil end
                Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") nhận lại Q sau khi hủy (sau " .. tostring(waitedSec) .. " s).")
            end
        end
        if m.memo ~= st.lastMemo then
            st.lastMemo = m.memo st.memoAt = nowMs st.qp = nil st.toolAt = nil st.aimTalk = 0 st.badMob = nil st.lastMob = nil
            ResetPbFightState()
            Log("Q bang: Q " .. chu.ten .. " (id " .. tostring(m.id) .. (m.done and ", XONG" or "") .. "): ", Clean(m.memo))
        end
        if nowMs - (st.memoAt or nowMs) > 900000 then
            -- Không tự hủy: hủy Q bang thì game ẩn dòng nhận Q vài phút
            return Stop("QUA_15_PHUT_CUNG_1_Q(" .. chu.id .. " id " .. tostring(m.id) .. ")")
        end
    end

    -- phó bản (map ngoài sơ đồ, không phải thành bang): luôn đánh hoặc rời phó bản,
    -- KHÔNG bỏ qua dù Q chính vẫn mang INFOAIM ở thành ngoài (VD Q 600036 Cầu Hưng sinh Q con 600037 vào Thị tập).
    if chu.id ~= "QuocPhong" and InInstance(scene) then
        local subDone = false
        for _, it in ipairs(list) do
            if it.id == 600037 and it.done then subDone = true break end
        end
        if m and not m.done and not subDone then
            return "QB_" .. chu.id .. "_PB_" .. InstanceFight(chu, nowMs, m)
        end
        return "QB_" .. chu.id .. "_" .. LeaveInstance(nowMs)
    end
    st.pb = nil   -- đã ra khỏi phó bản: lần vào sau làm lại từ đầu
    if chu.id == "QuocPhong" then return "QB_QuocPhong_" .. QuocPhong(chu, m, list, nowMs) end
    if not m or m.done then return "QB_" .. chu.id .. "_" .. Cycle(chu, m, nowMs) end

    local memo = Clean(m.memo)
    local low = U().GL(memo)
    local aim = ParseAim(m.memo)
    if aim then
        local nm = Between(m.memo, "#R", "#W")
        if nm and nm ~= "" and string.len(nm) <= 40 then aim.name = nm end
    end
    st.curLow = low
    return "QB_" .. chu.id .. "_" .. tostring(H[chu.id](chu, m, memo, low, aim, list, nowMs))
end
