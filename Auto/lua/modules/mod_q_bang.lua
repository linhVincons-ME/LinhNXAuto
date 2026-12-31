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
if C.TuHai == nil then C.TuHai = false end                 -- QB-17: tự hái dược / đào khoáng khi đủ kỹ năng (mặc định tắt)
C.CityScene = C.CityScene or -1  -- -1 = tự học khi vào thành
if C.DichTram == nil then C.DichTram = true end  -- dùng dịch trạm Lạc Dương/Tô Châu/Đại Lý (tự tắt khi là thương nhân)
if C.DungPhu == nil then C.DungPhu = true end    -- dùng phù dịch chuyển khi có (bảng GAutoAdapter.PHU)
if C.XaPhu == nil then C.XaPhu = false end       -- dùng xa phu (map xa, tốn tiền) - Sandy 06/12 "thêm option"
if C.LuonCuoi == nil then C.LuonCuoi = true end  -- luôn lên ngựa khi chạy Q bang xa > 8 ô (chỉ xuống khi đánh quái)
if C.DuongGame == nil then C.DuongGame = true end -- lộ trình Auto kẹt thì thử đường của game
if C.ChoSauHuyMs == nil then C.ChoSauHuyMs = 960000 end           -- chờ tối đa 16 phút sau khi hủy Q (mốc 15 phút kế tiếp của đồng hồ)
if C.ChoSauHuyThuLaiMs == nil then C.ChoSauHuyThuLaiMs = 60000 end -- thử nói NPC nhận lại mỗi 60 s trong lúc chờ
if C.ChoSauHuyMs == 300000 then C.ChoSauHuyMs = 960000 end
if C.ChoSauHuyThuLaiMs == 30000 then C.ChoSauHuyThuLaiMs = 60000 end
ModQBang.QB_VER = "QB-8 tra Q dung chung + log (06/12)"

ModQBang.State = ModQBang.State or {}
if ModQBang.Config.QbStateVer ~= 16 then
    ModQBang.State.out = nil
    ModQBang.State.outLyDo = nil
    ModQBang.State.tries = nil
    ModQBang.Config.QbStateVer = 16
end
-- Nạp lại module (mở lại Auto): bỏ mốc 15 phút và thao tác dở của phiên trước
ModQBang.State.stepAt = nil ModQBang.State.memoAt = nil ModQBang.State.lastDone = nil ModQBang.State.q = nil ModQBang.State.lastLogStatus = nil ModQBang.State.noNpcSince = nil ModQBang.State.thieu = nil ModQBang.State.hai = nil ModQBang.State.buyThieu = nil ModQBang.State.poorSince = nil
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
      scriptIds = { 600035, 600036, 600037, 600038, 600039 } }, -- missionId = 1111
    { id = "NghienCuu",     chu = "Nha",    ten = "Nghiên Cứu",    keys = { "nghiên cứu" },                                 ms = "MS_CL_142", x = 100, y = 55, cont = 1, npc = "Trịnh Vô Danh",
      scriptIds = { 600040, 600041, 600042, 600043 } }, -- missionId = 1112
    { id = "KhuyechTruong", chu = "Trường", ten = "Khuếch Trương", keys = { "mở rộng", "khuếch trương", "khuyếch trương" }, ms = "MS_CL_33",  x = 148, y = 96, cont = 1,
      scriptIds = { 600023, 600024, 600025, 600026, 600027 } }, -- missionId = 1109
    { id = "ThuongNghiep",  chu = "Thương", ten = "Thương Nghiệp", keys = { "thương nghiệp", "nhiệm vụ chợ" },              ms = "MS_CL_26",  x = 46,  y = 91, cont = 1, npc = "Mộc Dịch", twice = true,
      scriptIds = { 600017, 600018, 600019, 600020, 600021 } }, -- missionId = 1108
    { id = "CongTrinh",     chu = "Công",   ten = "Công Trình",    keys = { "công trình" },                                 ms = "MS_CL_01",  x = 66,  y = 55, cont = 0,
      scriptIds = { 600002, 600003, 600004, 600005, 600006 } }, -- missionId = 1105
    { id = "KyThuat",       chu = "Thư",    ten = "Kỹ Thuật",      keys = { "kỹ thuật", "khoa kỹ" },                        ms = "MS_CL_21",  x = 74,  y = 93, cont = 1,
      scriptIds = { 600012, 600013, 600014, 600015, 600016 } }, -- missionId = 1107
    { id = "PhatTrien",     chu = "Lật",    ten = "Phát Triển",    keys = { "phát triển" },                                 ms = "MS_CL_13",  x = 129, y = 99, cont = 1,
      scriptIds = { 600007, 600008, 600009, 600010, 600011 } }, -- missionId = 1106
    { id = "QuocPhong",     chu = "Binh",   ten = "Quốc Phòng",    keys = {},                                               ms = "",          x = 135, y = 50, cont = 1, npc = "Võ Đại Uy",
      scriptIds = { 600030, 600031, 600032, 600033, 600034, 600044 } }, -- missionId = 1110
}
local QB_SUB = {
    [600003] = "TIM_KHOANG", [600004] = "DIET_TAC_PB", [600005] = "GIAO_VU_KHI", [600006] = "THU_THAP",
    [600008] = "TIM_CAY", [600009] = "HO_TONG", [600010] = "GIAO_CAY", [600011] = "THU_THAP",
    [600013] = "DOI_THO", [600014] = "DIET_SAU", [600015] = "GIAO_SACH", [600016] = "TIM_CHU",
    [600018] = "TIM_MAM", [600019] = "DUOI_AC_BA", [600020] = "THU_NO", [600021] = "TIM_SO",
    [600024] = "DUA_THU", [600025] = "CHI_DIEM", [600026] = "CUU_GIA_QUYEN", [600027] = "THU_THAP",
    [600031] = "TUAN_LA", [600032] = "NOI_CHUYEN", [600033] = "NOI_CHUYEN", [600034] = "NOI_CHUYEN", [600044] = "DANH_TRA",
    [600036] = "TIM_DUNG_CU", [600037] = "DUOI_QUAY_ROI", [600038] = "TIM_VAT_LIEU", [600039] = "DIET_AC_DO",
    [600041] = "TIM_TINH_TUY", [600042] = "TIM_HOP_CHAT", [600043] = "TIM_VAT_LIEU",
}
ModQBang.QB_SUB = QB_SUB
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
    local st = ModQBang.State
    st.subLogged = st.subLogged or {}
    for i = 0, 19 do
        local ok, name, memo = pcall(function() return DataPool:GetPlayerMission_Memo(i) end)
        if ok and name and tostring(name) ~= "" then
            local id, v0 = -1, 0
            pcall(function() id = tonumber(DataPool:GetPlayerMission_Display(i, 7)) or -1 end)
            pcall(function() v0 = tonumber(DataPool:GetPlayerMission_Variable(i, 0)) or 0 end)
            local sub = QB_SUB[id]
            if sub and not st.subLogged[id] then
                st.subLogged[id] = true
                Log("Q bang: Q con " .. tostring(id) .. "=" .. tostring(sub))
            end
            table.insert(out, { idx = i, name = tostring(name), memo = tostring(memo or ""), id = id, sub = sub, done = (v0 == 1), fail = (v0 == 2) })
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
    if st.bookSig ~= key then
        st.bookSig = key
        if GAutoAdapter and GAutoAdapter.Log then
            GAutoAdapter.Log("Q bang: so Q (Num=" .. tostring(n) .. ", doc duoc " .. table.getn(out) .. "): " .. table.concat(sig, " | "))
        end
    end
    local htTen = nil
    for _, m in ipairs(out) do
        if m.id == 600009 or m.sub == "HO_TONG" then
            local pNm, dNm = ModQBang._ParseHoTongMemo(m.memo)
            htTen = { thu = pNm or "", dich = dNm or "" }
            break
        end
    end
    st.htTen = htTen
    return out
end

local function HasScriptId(chu, sc)
    if not (chu and chu.scriptIds) then return false end
    for _, id in ipairs(chu.scriptIds) do
        if id == sc then return true end
    end
    return false
end

local function MissionOf(chu, list)
    for _, m in ipairs(list) do
        if chu.scriptIds and m.id and m.id > 0 and HasScriptId(chu, m.id) then
            return m
        end
        if chu.keys and table.getn(chu.keys) > 0 then
            local low = U().GL(m.name)
            if HasAny(low, chu.keys) then return m end
        end
        if chu.ms and chu.ms ~= "" and string.find(m.name, chu.ms, 1, true) then
            return m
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
    local _, _, tgt = string.find(memo or "", "_INFOAIM%-?%d+,%-?%d+,%-?%d+,([^}]+)}")
    if tgt then
        tgt = string.gsub(tgt, "^%s+", "")
        tgt = string.gsub(tgt, "%s+$", "")
    end
    return { x = tonumber(x), y = tonumber(y), scene = tonumber(sc), target = tgt }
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
    "tạo đại cờ", "tu luyện", "tháp", "thăng cấp", "rời khỏi", "rời bang", "giải tán", "thoát",
    "thành thị", "trở về", "cống hiến", "tin nhắn",
}

local QB_NON_QUEST = {
    [600045] = true, [600046] = true, [600047] = true, [600048] = true, [600049] = true,
}
ModQBang.QB_NON_QUEST = QB_NON_QUEST

local function IsBlockedByQ1(o)
    local sc = tonumber(o.script) or 0
    if sc == 805009 or sc == 805013 or sc == 805012 or sc == 181000 or sc == 18032 then
        return true
    end
    if QB_NON_QUEST[sc] then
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

-- Bộ lọc dòng an toàn ở NPC giao Q (Q1 + QB-14).
-- Nếu chu.scriptIds có, dòng 600xxx chỉ hợp lệ khi sc nằm trong chu.scriptIds; không có chu thì giữ luật cũ.
local function IsQuestLine(o, chu)
    if IsBlockedByQ1(o) then return false end
    local sc = tonumber(o.script) or 0
    local op = tonumber(o.opt)
    local k = Kind(o)
    if sc >= 600000 and sc <= 600999 then
        if chu and chu.scriptIds and table.getn(chu.scriptIds) > 0 then
            if not HasScriptId(chu, sc) then
                return false
            end
        end
        if op == -1 or k == 3 or k == 10 then
            return true
        end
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
    if st.gateScene ~= scene then
        st.gateScene = scene
        st.gateKetAt = nil
    end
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
    if st.gateHome ~= nil and st.gateHome ~= home then
        st.gateAlt = 1
        st.gateKetAt = nil
    end
    st.gateHome = home
    if scene ~= home then
        local _, s = GAutoAdapter.GoToMap(home, nowMs)
        return "VE_THANH_" .. tostring(s)
    end
    -- vừa bấm "Vào thành", map đang tải: chờ tối đa 10 s, không tìm lại NPC bang (log 23:21 "không thấy NPC bang")
    if st.waitCityFrom == scene and st.waitCityAt and nowMs - st.waitCityAt < 10000 then return "CHO_VAO_THANH" end
    local prevCall = st.gateCallAt
    st.gateCallAt = nowMs
    if prevCall and (nowMs < prevCall or (nowMs - prevCall) > 30000) then
        st.gateKetAt = nil
    end
    local gates = ModQBang.GATE[home]
    st.gateAlt = st.gateAlt or 1
    local g = gates[st.gateAlt] or gates[1]
    local nameG = U().ToGame(g.name)
    -- Nói với đúng NPC bang (theo tên). Không lấy NPC bất kỳ gần điểm: bản cũ hay nói nhầm NPC khác rồi kẹt.
    if not U().NpcDialogOpen() then
        local px, py = U().GetPos()
        if U().Dist(px, py, g.x, g.y) > 4 then
            if st.gateAlt == 2 then
                if not st.gateKetAt or nowMs < st.gateKetAt then
                    st.gateKetAt = nowMs
                elseif (nowMs - st.gateKetAt) >= 60000 then
                    local oldG = g
                    st.gateAlt = 1
                    st.gateKetAt = nil
                    local newG = gates[1]
                    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
                    Log("Q bang: đi cổng thành bang (" .. tostring(oldG.x) .. "," .. tostring(oldG.y) .. ") quá 60s chưa tới, đổi về (" .. tostring(newG.x) .. "," .. tostring(newG.y) .. ").")
                    return "GATE_DOI_TOA_DO"
                end
            else
                st.gateKetAt = nil
            end
            local _, s = GAutoAdapter.MoveTo(g.x, g.y, home, nowMs, 3)
            if s == "KET_HAN" or (s == "KET_CUNG" and st.gateAlt == 2) then
                local oldG = g
                local nextAlt = (st.gateAlt == 1) and 2 or 1
                st.gateAlt = nextAlt
                st.gateKetAt = nil
                st.gateFail = (st.gateFail or 0) + 1
                if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
                local newG = gates[nextAlt] or gates[1]
                Log("Q bang: đi cổng thành bang kẹt (" .. tostring(s) .. ") ở (" .. tostring(oldG.x) .. "," .. tostring(oldG.y) .. ") -> đổi sang (" .. tostring(newG.x) .. "," .. tostring(newG.y) .. ") (lần " .. tostring(st.gateFail) .. "/4).")
                if st.gateFail >= 4 then
                    st.gateFail = 0
                    st.gateAlt = 1
                    return "KHONG_VAO_DUOC_THANH_BANG"
                end
                return "GATE_DOI_TOA_DO"
            end
            if s ~= "ARRIVED" then return "GATE_DI_" .. tostring(s) end
        end
        st.gateKetAt = nil
        -- NPC vào thành bang: không cần xuống ngựa (Sandy 06/12)
        local npc = U().NpcFind(nameG, g.x, g.y, 10)
        if not npc then
            LogNpcsNear("không thấy NPC bang " .. g.name, g.x, g.y, 20)
            st.gateFail = (st.gateFail or 0) + 1
            st.gateAlt = (st.gateAlt == 1) and 2 or 1
            st.gateKetAt = nil
            if st.gateFail >= 4 then
                st.gateFail = 0
                st.gateAlt = 1
                return "KHONG_VAO_DUOC_THANH_BANG"
            end
            return "GATE_DOI_TOA_DO"
        end
        local okt, why = U().NpcTalk(npc, nowMs, "qb_gate")
        if not okt then return "GATE_MO_" .. tostring(why) end
    end
    if ClickWhere(IsEnterLine) then
        st.waitCityFrom = scene
        st.waitCityAt = nowMs
        st.gateFail = 0
        st.gateAlt = 1
        st.gateKetAt = nil
        return "VAO_THANH"
    end
    LogOptions("NPC bang không có dòng Vào thành")
    U().NpcClose()
    st.gateFail = (st.gateFail or 0) + 1
    if st.gateFail >= 4 then
        st.gateFail = 0
        st.gateAlt = 1
        st.gateKetAt = nil
        return "KHONG_VAO_DUOC_THANH_BANG"
    end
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
    local pets = (U().MyPetNames and U().MyPetNames()) or {}
    local named, near = {}, {}
    for _, n in ipairs(ListNpcs()) do
        local d = U().Dist(n.x, n.y, ox, oy)
        n.d = d
        if HasAny(U().GL(n.name), ModQBang.EXIT_NAME_KEYS) then table.insert(named, n)
        elseif d <= 25 and not pets[n.name] then table.insert(near, n) end
    end
    table.sort(named, function(a, b) return a.d < b.d end)
    table.sort(near, function(a, b) return a.d < b.d end)
    for _, n in ipairs(named) do table.insert(out, n) end
    -- FIX-22.R3: chỉ lấy tối đa 3 NPC gần nhất
    local maxNear = math.min(table.getn(near), 3)
    for i = 1, maxNear do table.insert(out, near[i]) end
    return out
end

-- FIX-22.1: chuyển sang NPC kế trong ExitCity và xoá trạng thái tạm của NPC cũ
function ModQBang._ExitNext(E)
    E.ci = (E.ci or 1) + 1
    E.talkAt = nil
    E.openAt = nil
    E.menu = 0
    E.noRow = nil
    E.missAt = nil
    E.talkFail = 0
end

local function ExitCity(dest, nowMs)
    local st = ModQBang.State
    local scene = U().GetScene()
    local want = ModQBang.CityToward(dest)
    local E = st.exit
    if not E or E.scene ~= scene or not E.since or nowMs < E.since or nowMs - E.since > 300000 then
        -- FIX-22.R3: tạo lại vì quá 300 s trên cùng scene thì giữ round cũ để vẫn dừng sau 3 vòng
        local keepRound = (E and E.scene == scene and E.since and nowMs >= E.since and (nowMs - E.since) > 300000) and E.round or nil
        E = { scene = scene, since = nowMs, ci = 1, tried = 0, round = keepRound }
        st.exit = E
    end
    -- 1) Phù tới thành chính: thành muốn tới trước, rồi 2 thành kia
    if GAutoAdapter.UsePhuTo then
        local r = GAutoAdapter.UsePhuTo(want, nowMs)
        for c = 0, 2 do if not r and c ~= want then r = GAutoAdapter.UsePhuTo(c, nowMs) end end
        if r then return "PHU_" .. r end
    end
    -- 2) NPC ra thành
    -- FIX-22.1: nghỉ 5 s giữa các vòng ra thành
    if E.waitUntil then
        if nowMs < E.waitUntil and (E.waitUntil - nowMs) <= 10000 then
            return "CHO_VONG_RA_THANH"
        end
        E.waitUntil = nil
    end
    if E.clickAt then
        if nowMs < E.clickAt then E.clickAt = nowMs end
        if nowMs - E.clickAt < 10000 then
            if nowMs - E.clickAt > 800 then Call("DoConfirm") end
            return "CHO_RA_THANH"
        end
        E.clickAt = nil
        ModQBang._ExitNext(E)
    end
    if not E.list then E.list = ExitCandidates() end
    local c = E.list[E.ci]
    if not c then
        -- FIX-22.1: tối đa 3 vòng (round 0 -> 1 -> 2), nghỉ 5 s rồi quét lại danh sách
        if (E.round or 0) < 2 then
            E.round = (E.round or 0) + 1
            E.list = nil
            E.ci = 1
            E.missAt = nil
            E.talkAt = nil
            E.openAt = nil
            E.menu = 0
            E.noRow = nil
            E.talkFail = 0
            E.waitUntil = nowMs + 5000
            Log("Q bang: ra thành bang - hết vòng " .. tostring(E.round) .. "/3, nghỉ 5 s rồi thử lại.")
            return "CHO_VONG_RA_THANH"
        end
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
        -- FIX-22.1: thử lại bán kính 10, chờ tối đa 10 s cho NPC kịp hiện trước khi bỏ
        if not npc then npc = U().NpcFind(c.name, c.x, c.y, 10) end
        if not npc then
            if not E.missAt or nowMs < E.missAt then E.missAt = nowMs end
            if (nowMs - E.missAt) < 10000 then
                return "CHO_NPC_RA_THANH"
            end
            ModQBang._ExitNext(E)
            return "KHONG_THAY_" .. tostring(c.name)
        end
        E.missAt = nil
        E.openAt = nil
        local okt, why = U().NpcTalk(npc, nowMs, "qb_exit")
        if why == "OK" or okt then E.talkAt = nowMs end
        if not okt and why ~= "OK" and why ~= "CHO" then
            E.talkFail = (E.talkFail or 0) + 1
            if E.talkFail >= 3 then ModQBang._ExitNext(E) end
        end
        return "NOI_" .. tostring(why)
    end
    -- FIX-22.1: hộp thoại đang mở sẵn mà Auto chưa nói với ai trong lượt này -> đóng hộp thoại lạ
    if not E.talkAt and (E.menu or 0) == 0 then
        U().NpcClose()
        E.openAt = nil
        if not E.oddDlgLogged then
            E.oddDlgLogged = true
            Log("Q bang: ra thành bang - đóng hộp thoại lạ.")
        end
        return "DONG_HOP_LA"
    end
    if not E.openAt or nowMs < E.openAt then E.openAt = nowMs return "CHO_HOI_THOAI" end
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
    -- FIX-22.1: cùng 1 NPC nói lại tối đa 3 lần, lần 3 mới chuyển NPC khác
    E.noRow = (E.noRow or 0) + 1
    if E.noRow < 3 then
        E.talkAt = nil
        E.openAt = nil
        E.menu = 0
        return "NOI_LAI"
    end
    ModQBang._ExitNext(E)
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
            if st0.noGiverCnt then st0.noGiverCnt[chu.id] = 0 end
            if st0.noGiverAt then st0.noGiverAt[chu.id] = nil end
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

-- Nhận hụt: đếm lượt; quá 2 lần thì nghỉ 5 phút rồi thử lại (KHÔNG đánh dấu hết lượt khi game chưa nói rõ)
ModQBang.REST_MS = 300000
ModQBang.ERR_REST_MS = 600000
ModQBang.STUCK_WAIT_MS = 600000

function ModQBang._IsUserReason(why)
    local s = tostring(why or "")
    if string.sub(s, 1, 7) == "TUI_DAY" then return true end
    if string.sub(s, 1, 11) == "CAN_MUA_NPC" then return true end
    if string.sub(s, 1, 26) == "TIM_MUA_THUONG_HOI_LAM_TAY" then return true end
    if string.sub(s, 1, 18) == "THIEU_TUAN_LA_LENH" then return true end
    return false
end

function ModQBang._NghiChu(chuId, why, nowMs, isUser)
    local st = ModQBang.State
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local reason = tostring(why or "")
    local needUser = (isUser ~= nil) and (isUser and true or false) or ModQBang._IsUserReason(reason)
    if ModQBang._StopHai then ModQBang._StopHai() end
    if KL3DUI and KL3DUI.SetAutoTrain then KL3DUI.SetAutoTrain(false) end
    st.q = nil
    st.qi = nil
    st.qMove = 0
    st.qWait = 0
    st.buyAttempts = nil
    st.buyShopFails = nil
    st.buyTurnInTries = nil
    st.rest = st.rest or {}
    st.rest[chuId] = {
        at = now,
        ms = ModQBang.ERR_REST_MS or 600000,
        why = reason,
        user = needUser,
    }
    local sc = U().GetScene()
    local px, py = U().GetPos()
    Log("Q bang: chữ " .. tostring(chuId) .. " nghỉ 10 phút (" .. (needUser and "cần người dùng" or "tạm nghỉ") .. ") - ", reason)
    if GAutoAdapter and GAutoAdapter.LogLoi then
        GAutoAdapter.LogLoi("QB_NGHI_CHU", string.format(
            "chu=%s ly_do=%s can_nguoi=%s map=%d pos=(%d,%d)",
            tostring(chuId), reason, needUser and "1" or "0",
            tonumber(sc) or -1, math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0)))
    end
    return "QB_NGHI_CHU_" .. tostring(chuId)
end

function ModQBang._MarkStuck(chuId, memo, nowMs)
    local st = ModQBang.State
    st.stuck = st.stuck or {}
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local prev = st.stuck[chuId]
    local prevMemo = (type(prev) == "table") and prev.memo or (type(prev) == "string" and prev or nil)
    local prevN = (type(prev) == "table") and (tonumber(prev.n) or 0) or (prev ~= nil and 1 or 0)
    local n = (prevMemo == memo) and (prevN + 1) or 1
    st.stuck[chuId] = { memo = memo, at = now, n = n }
    return n
end

function ModQBang._StuckState(chuId, nowMs)
    local st = ModQBang.State
    local e = st.stuck and st.stuck[chuId]
    if not e then return "NONE", 0, 0 end
    local n = (type(e) == "table") and (tonumber(e.n) or 1) or 1
    if n >= 4 then return "DONE", 0, n end
    local at = (type(e) == "table") and tonumber(e.at) or nil
    if not at then return "NONE", 0, n end
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local maxMs = ModQBang.STUCK_WAIT_MS or 600000
    if now < at or (now - at) >= maxMs then
        if type(e) == "table" then e.at = nil end
        return "NONE", 0, n
    end
    local remSec = math.floor((maxMs - (now - at) + 999) / 1000)
    if remSec < 1 then remSec = 1 end
    return "WAIT", remSec, n
end

function ModQBang._TodayKey()
    if not (os and type(os.date) == "function") then return nil end
    local ok, t = pcall(os.date, "*t")
    if ok and type(t) == "table" and t.year and t.month and t.day then
        return tostring(t.year) .. "-" .. tostring(t.month) .. "-" .. tostring(t.day)
    end
    local ok2, s = pcall(os.date, "%Y-%m-%d")
    if ok2 and type(s) == "string" and s ~= "" then return s end
    return nil
end

function ModQBang._DangNghi(chu, nowMs, hasMission)
    local st = ModQBang.State
    local entry = st.rest and st.rest[chu.id]
    if not entry then return false, 0, nil, false end
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local restAt, maxMs, why, isUser
    if type(entry) == "table" then
        restAt = tonumber(entry.at) or 0
        maxMs = tonumber(entry.ms) or (ModQBang.ERR_REST_MS or 600000)
        why = entry.why
        isUser = entry.user and true or false
    else
        if hasMission then return false, 0, nil, false end
        restAt = tonumber(entry) or 0
        maxMs = ModQBang.REST_MS or 300000
        why = "NHAN_HUT"
        isUser = false
    end
    if now < restAt or (now - restAt) >= maxMs then
        st.rest[chu.id] = nil
        return false, 0, nil, false
    end
    local remSec = math.floor((maxMs - (now - restAt) + 999) / 1000)
    if remSec < 1 then remSec = 1 end
    return true, remSec, why, isUser
end

local function CountMiss(chu, nowMs)
    local st = ModQBang.State
    st.tries = st.tries or {}
    local t = (st.tries[chu.id] or 0) + 1
    st.tries[chu.id] = t
    if t > 2 then
        st.rest = st.rest or {}
        st.rest[chu.id] = tonumber(nowMs) or tonumber(st.stepAt) or 0
        st.tries[chu.id] = 0
        Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") nhận hụt 2 lần, game chưa báo đủ lượt - nghỉ 5 phút rồi thử lại.")
        return true
    end
    return false
end

-- Chữ đang trong thời gian chờ sau khi hủy Q (game ẩn dòng nhận Q tới mốc 15 phút kế tiếp)
local function DangChoHuy(chu, nowMs)
    local st = ModQBang.State
    local huyAt = st.huyAt and st.huyAt[chu.id]
    if not huyAt then return false, 0 end
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local maxMs = tonumber(C.ChoSauHuyMs) or 960000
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
            local maxSec = math.floor((tonumber(C.ChoSauHuyMs) or 960000) / 1000)
            Log("Q bang: chữ " .. chu.chu .. " (" .. chu.ten .. ") vừa hủy Q - game ẩn dòng nhận Q, chờ tối đa " .. tostring(maxSec) .. " s rồi nhận lại (không tính hụt).")
        end
        st.huyTry = st.huyTry or {}
        local retryMs = tonumber(C.ChoSauHuyThuLaiMs) or 60000
        local lastTry = st.huyTry[chu.id] or 0
        if nowMs >= lastTry and (nowMs - lastTry) < retryMs then
            return "CHO_SAU_HUY_" .. tostring(remSec) .. "s"
        end
        st.huyTry[chu.id] = nowMs
        return nil
    end
    if CountMiss(chu, nowMs) then return "NGHI_NHAN_HUT" end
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
            st.thuLaiN = 0
            st.thuLaiChu = nil
            st.thuLaiMemo = nil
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

-- QB-16: chỉ coi là hết lượt khi game nói rõ ("nhiệm vụ hôm nay" + "đã hoàn thành" + "lần"), giữ luật "không có xây dựng"
function ModQBang._CheckDialogOutOfTurns(chu)
    for _, o in ipairs(Options()) do
        local low = U().GL(o.text)
        if HasAny(low, { "nhiệm vụ hôm nay" })
           and HasAny(low, { "đã hoàn thành" })
           and HasAny(low, { "lần" }) then
            local st = ModQBang.State
            st.out = st.out or {}
            st.outLyDo = st.outLyDo or {}
            st.out[chu.id] = true
            st.outLyDo[chu.id] = "DU_LUOT_HOM_NAY"
            local msg = tostring(o.text or "")
            if msg == "" then
                msg = "Xin lỗi, nhiệm vụ hôm nay của các hạ đã hoàn thành 50 lần, chắc chắn rất mệt rồi, hay là đi nghỉ một lúc rồi mai quay lại tìm tại hạ."
            end
            Log("Q bang: " .. chu.ten .. " - đủ lượt hôm nay: ", msg)
            -- Không tính Nghiên cứu / Xây dựng (chữ Nha): hết 50/50 lượt các chữ còn lại => đánh dấu xong ngày để bỏ tích Q bang
            if chu.chu ~= "Nha" then
                st.hetLuot50 = true
                st.hetLuot50Text = msg
                for _, c in ipairs(ModQBang.CHU) do
                    if c.chu ~= "Nha" then
                        st.out[c.id] = true
                        st.outLyDo[c.id] = "DU_LUOT_HOM_NAY"
                    end
                end
                Log("Q bang: ĐÃ XONG 50/50 LƯỢT Q BANG HÔM NAY (không tính Nghiên cứu / Xây dựng chữ Nha): " .. msg)
            end
            U().NpcClose()
            return true
        end
        if chu.id == "XayDung" and HasAny(low, { "không có xây dựng" }) then
            local st = ModQBang.State
            st.out = st.out or {}
            st.outLyDo = st.outLyDo or {}
            st.out[chu.id] = true
            st.outLyDo[chu.id] = "XAY_DUNG_BANG_KHONG_CO_CONG_TRINH"
            Log("Q bang: Xây Dựng - bang không có công trình đang xây, bỏ chữ này.")
            U().NpcClose()
            return true
        end
        if chu.id == "NghienCuu" and HasAny(low, { "không có nghiên cứu" }) then
            local st = ModQBang.State
            st.out = st.out or {}
            st.outLyDo = st.outLyDo or {}
            st.out[chu.id] = true
            st.outLyDo[chu.id] = "NGHIEN_CUU_BANG_KHONG_CO"
            Log("Q bang: Nghiên Cứu - bang không có nghiên cứu đang làm, bỏ chữ này.")
            U().NpcClose()
            return true
        end
    end
    return false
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
        if ModQBang._CheckDialogOutOfTurns(chu) then return "STOP" end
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
ModQBang.TUAN_LA_DEF = 40004413

function ModQBang._UseBagSlot(act, slot)
    local ui = U()
    if act and ui.ActionId(act) > 0 then
        return ui.ActivateBagItem(act, slot)
    end
    if PlayerPackage and type(PlayerPackage.UseItem) == "function" then
        local ok = pcall(function() PlayerPackage:UseItem(slot) end)
        return ok, "PlayerPackage:UseItem"
    end
    return false, ""
end

-- Quét toàn túi (0..254, kể cả ngăn Nhiệm vụ) an toàn: bỏ qua ô rỗng/lỗi, không gọi hàm UI với ô Core báo EMPTY.
function ModQBang._FindItemAllBags(defId, nameGame, icon)
    local ui = U()
    local bagMax = (ui.BagMax and ui.BagMax()) or 60
    local hasCore = (type(KL3D_BagItemParam) == "function")
    if defId and defId > 0 then
        if hasCore then
            for i = 0, 254 do
                local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
                if ok and type(raw) == "string" and string.sub(raw, 1, 3) == "OK|" then
                    local _, _, idStr = string.find(raw, "^OK|(%-?%d+)|")
                    if idStr and tonumber(idStr) == defId then
                        return i, ui.BagAction(i)
                    end
                end
            end
        end
        local limDef = hasCore and (bagMax - 1) or math.max(bagMax - 1, 149)
        for i = 0, limDef do
            local skipSlot = false
            if hasCore then
                local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
                if ok and type(raw) == "string" and (raw == "EMPTY" or string.sub(raw, 1, 5) == "EMPTY") then
                    skipSlot = true
                end
            end
            if not skipSlot then
                local act = ui.BagAction(i)
                if act and ui.ActionId(act) > 0 and ui.BagItemDefId and ui.BagItemDefId(act, i) == defId then
                    return i, act
                end
            end
        end
    end
    if nameGame or icon then
        local lim = hasCore and 254 or math.max(bagMax - 1, 149)
        for i = 0, lim do
            local safe = true
            if hasCore then
                local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
                if ok and type(raw) == "string" then
                    if raw == "EMPTY" or string.sub(raw, 1, 5) == "EMPTY" then
                        safe = false
                    elseif i >= bagMax and string.sub(raw, 1, 3) ~= "OK|" then
                        safe = false
                    end
                elseif i >= bagMax then
                    safe = false
                end
            end
            if safe then
                local act = ui.BagAction(i)
                if act and ui.ActionId(act) > 0 then
                    if nameGame and ui.BagItemName(act, i) == nameGame then return i, act end
                    if icon then
                        local ic = ""
                        pcall(function() if act.GetIconName then ic = tostring(act:GetIconName() or "") end end)
                        if ic == icon then return i, act end
                    end
                end
            end
        end
    end
    return nil, nil
end

-- Đếm số lượng món trong toàn túi (mọi ngăn) theo tên TRÙNG KHỚP HOÀN TOÀN, cộng số chồng (ItemNum).
function ModQBang._CountBagItemExact(nameGame)
    if not nameGame or nameGame == "" then return 0 end
    local ui = U()
    local bagMax = (ui.BagMax and ui.BagMax()) or 60
    local hasCore = (type(KL3D_BagItemParam) == "function")
    local lim = hasCore and 254 or math.max(bagMax - 1, 149)
    local total = 0
    for i = 0, lim do
        local safe = true
        if hasCore then
            local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
            if ok and type(raw) == "string" then
                if raw == "EMPTY" or string.sub(raw, 1, 5) == "EMPTY" then
                    safe = false
                elseif i >= bagMax and string.sub(raw, 1, 3) ~= "OK|" then
                    safe = false
                end
            elseif i >= bagMax then
                safe = false
            end
        end
        if safe then
            local act = ui.BagAction(i)
            if act and ui.ActionId(act) > 0 and ui.BagItemName(act, i) == nameGame then
                local k = (ui.ItemNum and ui.ItemNum(act)) or 1
                if k < 1 then k = 1 end
                total = total + k
            end
        end
    end
    return total
end

local function BagFind(icon, nameGame)
    return ModQBang._FindItemAllBags(nil, nameGame, icon)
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
    local pb = ModQBang.State.pb
    if pb and pb.htSkip then
        for k in pairs(pb.htSkip) do skip[k] = true end
    end
    local htKeys = {}
    local htTen = ModQBang.State.htTen
    if htTen then
        if htTen.thu and htTen.thu ~= "" then
            local k = ModQBang._NoSpace(htTen.thu)
            if k ~= "" then table.insert(htKeys, k) end
        end
        if htTen.dich and htTen.dich ~= "" then
            local k = ModQBang._NoSpace(htTen.dich)
            if k ~= "" then table.insert(htKeys, k) end
        end
    end
    if table.getn(htKeys) > 0 then
        setmetatable(skip, {
            __index = function(_, key)
                if type(key) ~= "string" or key == "" then return nil end
                local kn = ModQBang._NoSpace(key)
                if kn == "" then return nil end
                for _, hk in ipairs(htKeys) do
                    if string.find(kn, hk, 1, true) then return true end
                end
                return nil
            end,
        })
    end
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
    st.c2RejLoggedKey = nil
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
    local pb = ModQBang.State.pb
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local wantKey = (want and want ~= "") and U().GL(want) or nil
    local best, bd = nil, (tonumber(r) or 15) + 0.001
    local list = preList or GetMobList()
    for _, n in ipairs(list) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) and not ModQBang._IsSweepSkipped(pb, n) then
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

-- Quyết định lý do đổi mục tiêu trong phó bản (QB-12 mục 3.2, KEEP-01 mục 5):
--   "a": chưa có st.lastSid
--   "b": st.lastSid không còn trong danh sách hoặc đã chết (hp == 0 / flag ~= 0)
--   "d": có hp >= 0 và không giảm trong 4 s -> thêm vào st.badSid 30 s (chạy TRƯỚC c2)
--   "c": KL3D_MainTargetNpc() trả chuỗi rỗng (game đã bỏ mục tiêu)
--   "c2": KL3D_MainTargetNpc() khác st.lastSid (nhận nếu hợp lệ; không nhận thì bấm lại cách >= 1500 ms, log 1 lần/đợt)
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
            st.c2RejLoggedKey = nil
            return "d", elapsed or 0
        end
    end
    if type(KL3D_MainTargetNpc) == "function" then
        local okMt, mtRaw = pcall(KL3D_MainTargetNpc)
        if okMt and type(mtRaw) == "string" then
            if mtRaw == "" then
                st.c2RejLoggedKey = nil
                return "c", elapsed or 0
            end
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
                local rejWhy = nil
                if not mtMob then
                    rejWhy = "khong_trong_danh_sach"
                elseif IsMobDead(mtMob) then
                    rejWhy = "da_chet"
                elseif IsBadSid(mtMob.sid, nowMs) then
                    rejWhy = "badSid"
                elseif ModQBang._IsSweepSkipped(st.pb, mtMob) then
                    rejWhy = "sweepSkip"
                else
                    local skip = BuildMobSkipSet()
                    local detuKey = U().GL(U().ToGame("đệ tử"))
                    local lowN = U().GL(mtMob.name)
                    local isDetu = (detuKey ~= "" and string.find(lowN, detuKey, 1, true) ~= nil)
                    if skip[mtMob.name] then
                        rejWhy = "bo_ten"
                    elseif isDetu then
                        rejWhy = "de_tu"
                    end
                end
                if not rejWhy then
                    st.c2RejLoggedKey = nil
                    return "c2", elapsed or 0, mtSid
                end
                local rejKey = tostring(mtSid) .. "|" .. tostring(rejWhy)
                if st.c2RejLoggedKey ~= rejKey then
                    st.c2RejLoggedKey = rejKey
                    Log("QB-12 c2 khong nhan muc tieu cua game (ly_do=" .. tostring(rejWhy) .. "): ", mtRaw)
                end
                if elapsed and elapsed < 1500 then
                    return nil, elapsed
                end
                return "c2", elapsed or 0
            elseif mtSid == st.lastSid then
                st.c2RejLoggedKey = nil
            end
        end
    end
    if not elapsed or elapsed >= 2000 then return "t", elapsed or 0 end
    return nil, elapsed
end

function ModQBang._TrackOuterMobHp(st, mobList, fallbackSid, nowMs)
    local tgtSid = nil
    if type(KL3D_MainTargetNpc) == "function" then
        local okMt, mtRaw = pcall(KL3D_MainTargetNpc)
        if okMt and type(mtRaw) == "string" and mtRaw ~= "" then
            local _, _, sStr = string.find(mtRaw, "^(%-?%d+)|")
            tgtSid = sStr and tonumber(sStr) or nil
        end
    end
    if not tgtSid then tgtSid = fallbackSid end
    if not tgtSid or not mobList then return end
    for _, n in ipairs(mobList) do
        if n.sid == tgtSid and not IsMobDead(n) then
            local curHp = (n.hp ~= nil) and tonumber(n.hp) or -1
            if curHp >= 0 then
                if st.lastHpSid ~= tgtSid then
                    st.lastHpSid = tgtSid
                    st.lastHpVal = curHp
                elseif curHp < (st.lastHpVal or curHp) then
                    st.lastHpVal = curHp
                    st.lastHpAt = nowMs
                end
            end
            return
        end
    end
end

-- QB-15c / C+: khoá quái theo Q (tên từ INFOAIM -1 hoặc sid gián điệp) ngoài phó bản.
-- Không gọi FightStep(targetName); giữ chuỗi trả về chứa "DANH_TRAIN" khi đang đánh.
function ModQBang._ReadSelfHp()
    if Player and type(Player.GetData) == "function" then
        local ok, hp = pcall(function() return tonumber(Player:GetData("HP")) end)
        if ok and hp and hp >= 0 then return hp end
    end
    if U().HpPct then return U().HpPct() end
    return -1
end

function ModQBang._FightLockOuter(aim, bk, sc, nowMs)
    local st = ModQBang.State
    local lockSid = aim.lockSid
    local lockName = (not lockSid) and aim.name and aim.name ~= "" and aim.name or nil
    if not lockSid and not lockName then return nil end
    -- Theo dõi HP giảm trong 3 s gần nhất để đánh trả tối đa 5 s khi không thấy quái Q
    local curHp = ModQBang._ReadSelfHp()
    if curHp >= 0 then
        if st.lastSelfHp and curHp < st.lastSelfHp then
            st.hpDropAt = nowMs
        end
        st.lastSelfHp = curHp
    end
    local underAttack = st.hpDropAt and nowMs >= st.hpDropAt and (nowMs - st.hpDropAt) <= 3000
    local retaliating = false
    if underAttack then
        if not st.retaliateStart or nowMs < st.retaliateStart then st.retaliateStart = nowMs end
        if (nowMs - st.retaliateStart) <= 5000 then retaliating = true end
    elseif st.retaliateStart then
        if nowMs >= st.retaliateStart and (nowMs - st.retaliateStart) <= 5000 then
            retaliating = true
        else
            st.retaliateStart = nil
        end
    end
    -- Chu kỳ bỏ khoá tên 60 s rồi khoá lại (chỉ cho lockName, không bỏ khoá lockSid)
    if lockName and st.nameUnlockUntil then
        if nowMs >= st.nameUnlockUntil then
            st.nameUnlockUntil = nil
            st.nameMissSince = nil
            st.nameMissLogged = nil
        else
            return nil
        end
    end
    local px, py = U().GetPos()
    local mobList = GetMobList()
    local npc = nil
    if lockSid then
        for _, n in ipairs(mobList) do
            if n.sid == lockSid and not IsMobDead(n) then npc = n break end
        end
    else
        npc = FindNearestMob(px, py, bk, lockName, nowMs, mobList)
           or FindNearestMob(aim.x, aim.y, bk, lockName, nowMs, mobList)
    end
    if npc then
        st.nameMissSince = nil
        st.nameMissLogged = nil
        st.retaliateStart = nil
        ModQBang._TrackOuterMobHp(st, mobList, npc.sid, nowMs)
        __KL3D_OUT = nil
        pcall(U().FightStep, true, bk, sc, aim.x, aim.y, nowMs)
        local out = tostring(__KL3D_OUT or "TRAIN")
        if not st.lockCheckAt or nowMs < st.lockCheckAt or (nowMs - st.lockCheckAt) >= 600 then
            st.lockCheckAt = nowMs
            local matchCur = false
            if type(KL3D_MainTargetNpc) == "function" then
                local okMt, mtRaw = pcall(KL3D_MainTargetNpc)
                if okMt and type(mtRaw) == "string" and mtRaw ~= "" then
                    local _, _, mtSidStr = string.find(mtRaw, "^(%-?%d+)|")
                    local mtSid = mtSidStr and tonumber(mtSidStr) or nil
                    if mtSid then
                        if lockSid then
                            matchCur = (mtSid == lockSid)
                        else
                            local wantKey = U().GL(lockName)
                            for _, n in ipairs(mobList) do
                                if n.sid == mtSid and not IsMobDead(n) and string.find(U().GL(n.name), wantKey, 1, true) then
                                    matchCur = true
                                    break
                                end
                            end
                        end
                    end
                end
            end
            if not matchCur and Player and Player.TalkToNpc then
                pcall(function() Player:TalkToNpc(npc.sid) end)
                st.lastMob = npc.name
            end
        end
        if not st.fightAt or nowMs < st.fightAt or (nowMs - st.fightAt) >= 2000 then
            st.fightAt = nowMs
            if U().PickAll then pcall(U().PickAll) end
            if U().NpcDialogOpen() then U().NpcClose() end
        end
        return "DANH_" .. out .. "_" .. tostring(npc.name or "")
    end
    -- Không có con khớp trong bán kính
    if lockName then
        if not st.nameMissSince or nowMs < st.nameMissSince then st.nameMissSince = nowMs end
        if (nowMs - st.nameMissSince) >= 60000 then
            if not st.nameMissLogged then
                st.nameMissLogged = true
                Log("Q bang: 60s không thấy quái Q tên ", tostring(lockName) .. U().ToGame(", tạm bỏ khoá tên 60s"))
            end
            st.nameUnlockUntil = nowMs + 60000
            st.nameMissSince = nil
        end
    end
    if retaliating then
        __KL3D_OUT = nil
        pcall(U().FightStep, true, bk, sc, aim.x, aim.y, nowMs)
        return "DANH_" .. tostring(__KL3D_OUT or "TRAIN") .. "_DANH_TRA"
    end
    KL3DUI.SetAutoTrain(false)
    if U().Dist(px, py, aim.x, aim.y) > 5 and GAutoAdapter and GAutoAdapter.MoveTo then
        GAutoAdapter.MoveTo(aim.x, aim.y, sc, nowMs, 3)
    end
    return "DANH_TIM_QUAI_Q"
end

local function Fight(aim, nowMs)
    local st = ModQBang.State
    local sc = (aim.scene and aim.scene >= 0) and aim.scene or U().GetScene()
    -- 06/12 Sandy "tới nơi chưa tự xuống ngựa để đánh quái": vào bán kính mà đang cưỡi => tắt auto đánh, xuống ngựa.
    -- Chỉ dừng chờ khi Ride(false) trả "CASTING"; nếu trả "READY" (hết chờ / không gỡ được) thì vẫn đánh tiếp, không kẹt.
    local bk = tonumber(aim.rad) or tonumber(C.BanKinh) or 15
    local inside = false
    do
        local px, py = U().GetPos()
        inside = U().GetScene() == sc and U().Dist(px, py, aim.x, aim.y) <= bk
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
    if inside and not aim.pb and (aim.lockSid or (aim.name and aim.name ~= "")) then
        local rLock = ModQBang._FightLockOuter(aim, bk, sc, nowMs)
        if rLock then return rLock end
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
            local mobListOut = GetMobList()
            ModQBang._TrackOuterMobHp(st, mobListOut, st.lastSid, nowMs)
            if not st.fightAt or nowMs - st.fightAt >= 2000 then
                st.fightAt = nowMs
                local px, py = U().GetPos()
                local npc = FindNearestMob(px, py, bk, aim.name, nowMs, mobListOut) or FindNearestMob(aim.x, aim.y, bk, aim.name, nowMs, mobListOut)
                -- KHÔNG fallback NpcFind("", ...) vì NpcFind không lọc pet (log 10/12 Tháp Lâm: nhắm đánh nhầm pet Xí Nga Biến Dị!)
                if npc and Player and Player.TalkToNpc then
                    pcall(function() Player:TalkToNpc(npc.sid) end)
                    st.lastSid = npc.sid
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
    if ModQBang._StopHai then ModQBang._StopHai() end
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    -- lần bật sau đếm lại 15 phút từ đầu (trạng thái Lua còn giữ trong game khi tắt/mở Auto)
    st.memoAt = nil st.lastMemo = nil st.lastDone = nil st.aimTalk = 0 st.poorSince = nil
    st.stoppedAt = st.stepAt
    st.stoppedWhy = why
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
-- Trả (tên_món_đã_gửi_mua | nil, số_ô_hàng_đọc_được, giá_món | nil)
local function BuyBooth(matchFn, qty)
    local buyQty = math.max(1, tonumber(qty) or 1)
    local itemsRead = 0
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        if U().ActionId(act) > 0 then
            itemsRead = itemsRead + 1
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            if nm ~= "" and matchFn(nm) then
                local price = nil
                pcall(function()
                    if act.GetPrice then
                        local p = tonumber(act:GetPrice())
                        if p and p > 0 then price = p end
                    end
                end)
                if type(KL3D_ShopBuy) == "function" then
                    local okb, rb = pcall(KL3D_ShopBuy, tostring(i), tostring(buyQty))
                    if okb and type(rb) == "string" and string.sub(rb, 1, 2) == "OK" then return nm, itemsRead, price end
                end
                local clicked = false
                for _ = 1, buyQty do
                    if U().ClickAction(act, "Sub") then clicked = true end
                end
                if clicked then return nm, itemsRead, price end
            end
        end
    end
    return nil, itemsRead, nil
end
ModQBang._BuyBooth = BuyBooth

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
ModQBang._BoothOpen = BoothOpen

-- QB-15e / E+: bảng người bán đã biết & tiện ích phân tích Q mua đồ
ModQBang.KNOWN_SELLERS = {
    { name = "Hà Sinh Tài", x = 95, y = 152, scene = 0 },
    { name = "Chúc Tam Niệm", x = 237, y = 168, scene = 1 },
}

function ModQBang._ParseBuyQty(rawMemo)
    local s = tostring(rawMemo or "")
    local posY = string.find(s, "#Y", 1, true)
    if posY and posY > 1 then
        local pre = string.sub(s, 1, posY - 1)
        local _, _, qStr = string.find(pre, "(%d+)")
        local q = qStr and tonumber(qStr) or nil
        if q and q >= 1 and q <= 99 then return q end
    end
    return 1
end

function ModQBang._SliceBeforeGiaoCho(rawMemo)
    local s = tostring(rawMemo or "")
    local lowS = U().GL(s)
    local cut = nil
    for _, k in ipairs({ "giao trả cho", "giao cho" }) do
        local gk = U().GL(U().ToGame(k))
        if gk ~= "" then
            local p = string.find(lowS, gk, 1, true)
            if p and (not cut or p < cut) then cut = p end
        end
    end
    if cut and cut > 1 then return string.sub(s, 1, cut - 1) end
    return s
end

-- QB-16: memo bắt đầu bằng thông báo / báo cho / đưa thư / lấy thư là Q nói chuyện, không vào nhánh mua
function ModQBang._IsTalkPrefixMemo(low)
    return StartsAny(low, { "thông báo", "báo cho", "đưa thư", "lấy thư" })
end

function ModQBang._HasBuyItemName(rawMemo)
    local want = Between(rawMemo, "#Y", "#")
    if want then
        want = string.gsub(want, "^%s+", "")
        want = string.gsub(want, "%s+$", "")
    end
    return want ~= nil and want ~= ""
end

-- QB-17 (9.1): đọc người bán, toạ độ, map trong đoạn trước "giao cho" (kể cả khi aim == nil).
-- Hỗ trợ INFOAIM, tên thành + toạ độ (x,y)/[x,y]/x,y kèm "mua", "đến chỗ ... #R..#W", KNOWN_SELLERS.
function ModQBang._ParseBuySeller(rawMemo, low, aim)
    if ModQBang._IsTalkPrefixMemo(low) then return nil end
    if not StartsAny(low, { "tìm" }) and not HasAny(low, { "để mua", "mua" }) then return nil end
    local raw = tostring(rawMemo or "")
    local beforeRecv = ModQBang._SliceBeforeGiaoCho(raw)
    local lowBefore = U().GL(beforeRecv)
    local hasBuyWord = HasAny(lowBefore, { "để mua", "thu mua", "mua" })
    local function trim(s)
        if not s then return "" end
        s = string.gsub(tostring(s), "^%s+", "")
        s = string.gsub(s, "%s+$", "")
        return s
    end
    local function extractRedName(seg)
        local nm = Between(seg, "#R", "#W")
        if not nm or nm == "" then nm = Between(seg, "#R", "#") end
        return trim(nm)
    end
    local function findCityAndCoords(seg, lowSeg)
        local citySc = nil
        if HasAny(lowSeg, { "lạc dương" }) then citySc = 0
        elseif HasAny(lowSeg, { "tô châu" }) then citySc = 1
        elseif HasAny(lowSeg, { "đại lý" }) then citySc = 2
        end
        if citySc == nil then return nil, nil, nil end
        local _, _, cx, cy = string.find(seg, "%(%s*(%d+)%s*,%s*(%d+)%s*%)")
        if not cx then _, _, cx, cy = string.find(seg, "%[%s*(%d+)%s*,%s*(%d+)%s*%]") end
        if not cx then _, _, cx, cy = string.find(seg, "(%d+)%s*,%s*(%d+)") end
        if cx and cy then return tonumber(cx), tonumber(cy), citySc end
        return nil, nil, nil
    end
    -- 1. Có _INFOAIM trong đoạn trước "giao cho" và có chữ "mua" (mọi dạng: đến chỗ / đến / tại ... tìm ...)
    local aimBefore = ParseAim(beforeRecv)
    if aimBefore and (hasBuyWord or HasAny(low, { "để mua", "thu mua", "mua" })) then
        local nm = extractRedName(beforeRecv)
        if nm == "" and aimBefore.target and aimBefore.target ~= "" and aimBefore.target ~= "-1" then
            nm = trim(aimBefore.target)
        end
        return { name = nm, x = aimBefore.x, y = aimBefore.y, scene = aimBefore.scene }
    end
    -- 2. Đoạn "đến chỗ ... #R<tên>#W" (khi không có INFOAIM trong beforeRecv)
    local dcKey = U().GL(U().ToGame("đến chỗ"))
    if dcKey ~= "" then
        local pDc = string.find(lowBefore, dcKey, 1, true)
        if pDc then
            local clause = string.sub(beforeRecv, pDc)
            local sellerRaw = extractRedName(clause)
            if sellerRaw ~= "" then
                local lowSeller = U().GL(sellerRaw)
                for _, ks in ipairs(ModQBang.KNOWN_SELLERS) do
                    local ksG = U().ToGame(ks.name)
                    if U().GL(ksG) == lowSeller then
                        return { name = ksG, x = ks.x, y = ks.y, scene = ks.scene }
                    end
                end
                if hasBuyWord then
                    local cx, cy, csc = findCityAndCoords(beforeRecv, lowBefore)
                    if cx and cy and csc ~= nil then
                        return { name = sellerRaw, x = cx, y = cy, scene = csc }
                    end
                end
                return { name = sellerRaw, unknownPos = true }
            end
        end
    end
    -- 3. Tên thuộc bảng người bán đã biết (hoặc toạ độ 95,152 của Hà Sinh Tài)
    for _, ks in ipairs(ModQBang.KNOWN_SELLERS) do
        local ksG = U().ToGame(ks.name)
        local ksLow = U().GL(ksG)
        if ksLow ~= "" and string.find(lowBefore, ksLow, 1, true) then
            return { name = ksG, x = ks.x, y = ks.y, scene = ks.scene }
        end
    end
    if string.find(beforeRecv, "95,152", 1, true) then
        local h = ModQBang.HA_SINH_TAI
        return { name = U().ToGame(h.name), x = h.x, y = h.y, scene = h.scene }
    end
    -- 4. Không có INFOAIM nhưng có tên thành (Lạc Dương=0, Tô Châu=1, Đại Lý=2) + toạ độ + chữ "mua"
    if hasBuyWord then
        local cx, cy, csc = findCityAndCoords(beforeRecv, lowBefore)
        if cx and cy and csc ~= nil then
            local nm = extractRedName(beforeRecv)
            return { name = nm, x = cx, y = cy, scene = csc }
        end
        local nm = extractRedName(beforeRecv)
        if nm ~= "" then
            return { name = nm, unknownPos = true }
        end
    end
    return nil
end

-- QB-17 (9.2): đọc tiền MONEY + MONEY_JZ và định dạng "a vàng b bạc c đồng"
function ModQBang._TienCo()
    if not (Player and type(Player.GetData) == "function") then return nil, nil, nil end
    local ok1, m1 = pcall(function() return tonumber(Player:GetData("MONEY")) end)
    local ok2, m2 = pcall(function() return tonumber(Player:GetData("MONEY_JZ")) end)
    local v1 = (ok1 and m1 and m1 >= 0) and m1 or nil
    local v2 = (ok2 and m2 and m2 >= 0) and m2 or nil
    if v1 == nil and v2 == nil then return nil, nil, nil end
    return (v1 or 0) + (v2 or 0), v1, v2
end

function ModQBang._FmtTien(n)
    local v = tonumber(n)
    if v == nil then return "?" end
    v = math.floor(v)
    if v <= 0 then return "0 đồng" end
    local vang = math.floor(v / 10000)
    local rem = v - vang * 10000
    local bac = math.floor(rem / 100)
    local dong = rem - bac * 100
    local parts = {}
    if vang > 0 then table.insert(parts, tostring(vang) .. " vàng") end
    if bac > 0 then table.insert(parts, tostring(bac) .. " bạc") end
    if dong > 0 then table.insert(parts, tostring(dong) .. " đồng") end
    return table.concat(parts, " ")
end

function ModQBang._IsBagFullForBuy(have)
    if (have or 0) <= 0 and U().BagUsage then
        local okU, used, maxSlot = pcall(U().BagUsage)
        if okU and maxSlot and maxSlot > 0 and used and used >= maxSlot then
            return true
        end
    end
    if U().HasRecentSysMsg then
        if U().HasRecentSysMsg("túi đã đầy", 5) or U().HasRecentSysMsg("hành nang đã đầy", 5) or U().HasRecentSysMsg("không đủ chỗ", 5) then
            return true
        end
    end
    return false
end

function ModQBang._HasNoMoneySysMsg()
    if U().HasRecentSysMsg then
        if U().HasRecentSysMsg("không đủ tiền", 5) or U().HasRecentSysMsg("không đủ ngân lượng", 5) or U().HasRecentSysMsg("không đủ bạc", 5) then
            return true
        end
    end
    return false
end

-- Tiền đọc bằng 0 trước khi đi: phải bằng 0 liên tục 10 s và đứng yên map ít nhất 3 s mới kết luận thiếu tiền.
function ModQBang._CheckPreBuyMoney(chu, m, want, have, needQty, nowMs)
    local st = ModQBang.State
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local curSc = U().GetScene()
    if st.lastScene ~= curSc or not st.sceneSince or now < st.sceneSince then
        st.lastScene = curSc
        st.sceneSince = now
        st.poorSince = nil
    end
    local total = ModQBang._TienCo()
    if total == nil or total > 0 then
        st.poorSince = nil
        return nil
    end
    if not st.poorSince or now < st.poorSince then
        st.poorSince = now
    end
    if (now - st.sceneSince) < 3000 or (now - st.poorSince) < 10000 then
        return "KIEM_TIEN"
    end
    st.poorSince = nil
    local buyQty = math.max(1, (tonumber(needQty) or 1) - (tonumber(have) or 0))
    return ModQBang._MarkThieu(chu, m, want, needQty, "THIEU_TIEN", nil, nil, nil, now, {
        needMoney = nil,
        haveMoney = 0,
        buyQty = buyQty,
    })
end

function ModQBang._HstSeller()
    local h = ModQBang.HA_SINH_TAI
    return { name = U().ToGame(h.name), x = h.x, y = h.y, scene = h.scene }
end

function ModQBang._ReturnWithEnoughItems(chu, want, have, needQty, nowMs)
    local st = ModQBang.State
    if (st.buyTurnInTries or 0) >= 3 then
        st.buyTurnInTries = 0
        return ModQBang._NghiChu(chu.id, "DU_MON_MA_KHONG_TRA_DUOC " .. tostring(want or ""), nowMs, false)
    end
    local now = tonumber(nowMs) or 0
    if not st.buyReturnLogAt or now < st.buyReturnLogAt or (now - st.buyReturnLogAt) >= 30000 then
        st.buyReturnLogAt = now
        Log("Q bang: đã đủ " .. tostring(have) .. "/" .. tostring(needQty) .. " món, về trả Q: ", tostring(want or ""))
    end
    local steps = {
        function()
            st.buyTurnInTries = (st.buyTurnInTries or 0) + 1
            Log("Q bang: đã đủ " .. tostring(have) .. "/" .. tostring(needQty) .. " món, đi trả Q lần " .. tostring(st.buyTurnInTries) .. ": ", tostring(want or ""))
            if SkipMainMenuIfNoQuest(chu) then return "STOP" end
            local hit = ClickNameQ(chu)
            if not hit then
                if not ClickKindQ(2, chu) then
                    if not ClickKindQ(3, chu) then
                        ClickKindQ(1, chu)
                    end
                end
            end
        end,
        function() Call("QuestFrameMissionContinue", chu.cont or 1) end,
        function() Call("QuestFrameMissionComplete", 0) end,
        function() Call("QuestFrameMissionComplete", 1) end,
    }
    return AtGiver(chu, steps, nowMs, "TRA_DU_MON")
end

-- Mua món #Y..# ở NPC bán đồ (có sẵn toạ độ hoặc tra KNOWN_SELLERS / NpcAnywhere)
local function BuyAtAim(chu, rawMemo, seller, nowMs)
    local want = Between(rawMemo, "#Y", "#")
    if want then
        want = string.gsub(want, "^%s+", "")
        want = string.gsub(want, "%s+$", "")
    end
    if not want or want == "" then return "MUA_AIM_KHONG_DOC_DUOC_TEN_MON" end
    local st = ModQBang.State
    if st.timBoughtAt and st.timBoughtMemo == rawMemo and nowMs >= st.timBoughtAt and nowMs - st.timBoughtAt < 4000 then
        return "CHO_CAP_NHAT_Q"
    end
    local needQty = ModQBang._ParseBuyQty(rawMemo)
    local have = ModQBang._CountBagItemExact(want)
    if have >= needQty then
        return ModQBang._ReturnWithEnoughItems(chu, want, have, needQty, nowMs)
    end
    if not C.TuMua then return ModQBang._NghiChu(chu.id, "CAN_MUA_NPC(" .. tostring(want) .. ")", nowMs, true) end
    if seller.unknownPos then
        local found = NpcAnywhere(seller.name)
        if not found then
            return ModQBang._MarkThieu(chu, { memo = rawMemo }, want, needQty, "KHONG_BIET_CHO_NGUOI_BAN", nil, nil, nil, nowMs)
        end
        seller = { name = seller.name, x = found.x, y = found.y, scene = U().GetScene() }
    end
    if ModQBang._IsBagFullForBuy(have) then return ModQBang._NghiChu(chu.id, "TUI_DAY", nowMs, true) end
    local preMoney = ModQBang._CheckPreBuyMoney(chu, { memo = rawMemo }, want, have, needQty, nowMs)
    if preMoney then return preMoney end
    if (st.buyAttempts or 0) >= 3 then
        st.buyAttempts = 0
        Log("Q bang: mua " .. tostring(want) .. " không tăng túi 3 lần (có thể do không mang đủ vàng không khóa trong game) -> tạm ngừng Q " .. tostring(chu.ten or chu.id) .. ".")
        return ModQBang._NghiChu(chu.id, "MUA_KHONG_TANG_TUI " .. tostring(want) .. " (thieu vang khong khoa?)", nowMs, false)
    end
    local npcName = seller.name or ""
    local beforeQty = have
    local sentBuy = false
    local sentPrice = nil
    local sentRem = 1
    local moneyBefore = nil
    KL3DUI.SetAutoTrain(false)
    Queue({
        function(n)
            if BoothOpen() then return nil end
            local r = TalkAt(seller.x, seller.y, seller.scene, npcName, n, "qb_buy_aim", 4)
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
        function()
            beforeQty = ModQBang._CountBagItemExact(want)
            local rem = needQty - beforeQty
            if rem <= 0 then return "STOP" end
            sentRem = rem
            moneyBefore = ModQBang._TienCo()
            local got, readCnt, price = BuyBooth(function(nm)
                local tn = string.gsub(string.gsub(nm or "", "^%s+", ""), "%s+$", "")
                return tn == want
            end, rem)
            if readCnt == 0 then
                st.buyShopFails = (st.buyShopFails or 0) + 1
                Log("Q bang: không mở được shop / không đọc được hàng (lần " .. tostring(st.buyShopFails) .. "/3)")
                if st.buyShopFails >= 3 then st.buyStop = { chu = chu.id, why = "KHONG_MO_DUOC_SHOP" } end
                if U().ShopClose then U().ShopClose() end
                U().NpcClose()
                return "STOP"
            end
            st.buyShopFails = 0
            if got then
                sentBuy = true
                sentPrice = price
            else
                Log("Q bang: NPC không bán món cần mua: ", want)
                st.buyThieu = { chu = chu, m = { memo = rawMemo }, want = want, need = needQty, why = "KHONG_AI_BAN" }
                if U().ShopClose then U().ShopClose() end
                U().NpcClose()
                return "STOP"
            end
        end,
        function(n)
            if sentBuy then
                local afterQty = ModQBang._CountBagItemExact(want)
                local moneyAfter = ModQBang._TienCo()
                if afterQty > beforeQty then
                    st.buyAttempts = 0
                    st.timBoughtAt = n
                    st.timBoughtMemo = rawMemo
                    local pStr = sentPrice and ModQBang._FmtTien(sentPrice) or "?"
                    local mStr = ModQBang._FmtTien(moneyBefore) .. " -> " .. ModQBang._FmtTien(moneyAfter)
                    Log("Q bang: đã mua đồ Q (" .. tostring(afterQty) .. "/" .. tostring(needQty) .. ", giá=" .. pStr .. ", tiền=" .. mStr .. "): ", want)
                else
                    if ModQBang._IsBagFullForBuy(afterQty) then
                        st.buyStop = { chu = chu.id, why = "TUI_DAY" }
                    else
                        local curMoney = moneyAfter
                        if curMoney == nil then curMoney = moneyBefore end
                        local needMoney = (sentPrice and sentPrice > 0) and (sentPrice * sentRem) or nil
                        local noMoney = ModQBang._HasNoMoneySysMsg()
                            or (curMoney ~= nil and curMoney == 0)
                            or (needMoney ~= nil and curMoney ~= nil and needMoney > curMoney)
                        if noMoney then
                            st.buyThieu = {
                                chu = chu,
                                m = { memo = rawMemo },
                                want = want,
                                need = needQty,
                                buyQty = sentRem,
                                why = "THIEU_TIEN",
                                needMoney = needMoney,
                                haveMoney = curMoney,
                            }
                            if U().ShopClose then U().ShopClose() end
                            U().NpcClose()
                            return "STOP"
                        else
                            st.buyAttempts = (st.buyAttempts or 0) + 1
                            Log("Q bang: đã gửi lệnh mua nhưng túi chưa tăng (lần " .. tostring(st.buyAttempts) .. "/3, kiểm tra lại vàng không khóa trong game): ", want)
                            if st.buyAttempts >= 3 then
                                Log("Q bang: mua " .. tostring(want) .. " không tăng túi 3 lần (có thể do không mang đủ vàng không khóa trong game) -> tạm ngừng Q " .. tostring(chu.ten or chu.id) .. ".")
                                st.buyStop = { chu = chu.id, why = "MUA_KHONG_TANG_TUI " .. tostring(want) .. " (thieu vang khong khoa?)" }
                            end
                        end
                    end
                end
            end
        end,
        function()
            if U().ShopClose then U().ShopClose() end
            U().NpcClose()
        end,
    }, nowMs)
    return "MUA_NPC_AIM"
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

-- ---------------------------------------------------------------------------
-- QB-17: Q bang nguyên liệu (hái, đào, trồng, nấu), thiếu món, tự hái/đào và Q câu thơ (600013)
-- ---------------------------------------------------------------------------
ModQBang.BAI_HAI_MAPS = {
    [18] = "Nhạn Nam",
    [19] = "Nhạn Bắc",
    [24] = "Nhĩ Hải",
    [25] = "Thương Sơn",
    [26] = "Thạch Lâm",
    [31] = "Long Tuyền",
    [32] = "Võ Di",
}

ModQBang.BAI_HAI = {
    ["Cam Thảo"] = { type = 106, map = 24, cap = 3, pts = {
        {107,204}, {93,185}, {98,165}, {116,175}, {137,212}, {121,227}, {123,257}, {133,278}, {91,280}, {72,277},
        {41,200}, {65,137}, {82,118}, {106,100}, {136,111}, {152,129}, {171,125}, {190,111}, {210,114}, {214,90},
        {245,104}, {256,84}, {257,128}, {260,166}, {268,195}, {253,223}, {228,247}, {201,228}, {216,199}, {178,75},
    } },
    ["Kim Ngân Hoa"] = { type = 107, map = 24, cap = 3, pts = {
        {67,268}, {68,242}, {67,222}, {45,231}, {40,202}, {71,162}, {59,145}, {74,128}, {87,144}, {115,152}, {111,172},
    } },
    ["Hoàng Cầm"] = { type = 108, map = 18, cap = 3, pts = {
        {221,217}, {202,224}, {190,210}, {176,229}, {144,260}, {59,274}, {43,248}, {64,152}, {82,157}, {82,124},
        {72,106}, {89,99}, {100,66}, {120,62}, {135,44}, {170,45}, {216,57}, {216,81}, {273,102}, {268,141},
        {265,171}, {247,194}, {232,165}, {266,234}, {49,105}, {85,50},
    } },
    ["Đỗ Trọng"] = { type = 111, map = 31, cap = 4, pts = {
        {41,253}, {54,269}, {75,258}, {93,255}, {111,274}, {120,244}, {153,253}, {165,272}, {190,270}, {210,275},
        {239,279}, {237,258}, {268,272}, {227,215}, {239,200}, {264,185}, {221,174}, {197,165}, {185,186}, {154,201},
        {140,167}, {121,181}, {105,168}, {100,144}, {72,164}, {49,161}, {53,194}, {57,214}, {78,198}, {101,195},
    } },
    ["Thương Thuật"] = { type = 112, map = 31, cap = 5, pts = {
        {108,160}, {96,143}, {117,133}, {137,143}, {156,151}, {174,121}, {188,93}, {193,75}, {207,94}, {232,87},
        {260,114}, {255,163}, {236,160}, {196,164}, {151,98}, {126,109}, {102,116}, {74,107}, {61,91}, {69,162},
        {52,182}, {58,214}, {94,197}, {72,251},
    } },
    ["Phục Linh"] = { type = 113, map = 31, cap = 5, pts = {
        {159,213}, {184,200}, {199,172}, {223,167}, {246,168}, {262,131}, {225,204}, {207,228}, {162,150}, {138,150},
        {119,202}, {71,205}, {61,260}, {115,268}, {164,93}, {185,70},
    } },
    ["Phòng Phong"] = { type = 114, map = 25, cap = 5, pts = {
        {265,176}, {272,202}, {240,188}, {229,203}, {251,231}, {276,251}, {227,279}, {194,272}, {161,214}, {141,212},
        {139,175}, {155,166}, {141,151}, {179,132}, {194,148}, {56,47},
    } },
    ["Hương Nhu"] = { type = 115, map = 25, cap = 6, pts = {
        {63,48}, {85,69}, {110,60}, {152,47}, {141,112}, {173,133}, {205,101}, {219,156}, {205,188}, {247,218},
        {232,241}, {258,177}, {281,144}, {263,119}, {276,40}, {86,109}, {54,95}, {52,128}, {110,164}, {115,195},
        {142,227}, {70,195},
    } },
    ["Hoàng Liên"] = { type = 116, map = 25, cap = 6, pts = {
        {126,63}, {97,51}, {81,96}, {50,117}, {66,160}, {112,207}, {132,229}, {131,277}, {163,269}, {202,260},
        {215,220}, {255,226}, {248,263}, {259,184}, {249,161}, {180,152}, {94,270}, {35,58},
    } },
    ["Đương Qui"] = { type = 117, map = 19, cap = 6, pts = {
        {242,61}, {111,64}, {86,49}, {82,70}, {64,68}, {66,121}, {54,135}, {50,153}, {58,188}, {105,186},
        {142,262}, {172,255}, {182,225},
    } },
    ["Quế Tâm"] = { type = 118, map = 19, cap = 7, pts = {
        {184,220}, {181,191}, {144,167}, {170,122}, {190,139}, {211,101}, {212,80}, {245,89}, {262,98}, {255,124},
        {236,119}, {263,161}, {238,183}, {165,85}, {104,52}, {67,122},
    } },
    ["Hương Phụ"] = { type = 119, map = 19, cap = 7, pts = {
        {241,81}, {234,61}, {258,63}, {200,116}, {162,138}, {136,144}, {106,142}, {84,131}, {67,139}, {103,188},
        {87,201}, {164,218}, {182,223}, {143,260}, {239,240}, {255,158}, {59,71},
    } },
    ["Hoắc Hương"] = { type = 120, map = 32, cap = 7, pts = {
        {191,209}, {226,215}, {248,212}, {262,190}, {280,176}, {257,143}, {239,146}, {228,130}, {259,96}, {273,108},
        {266,75}, {205,84}, {180,89}, {155,100}, {153,69}, {154,42}, {105,54}, {240,187}, {270,232}, {252,251},
        {244,276}, {181,267},
    } },
    ["Hồi Thần Thảo"] = { type = 121, map = 32, cap = 8, pts = {
        {112,57}, {98,81}, {130,80}, {171,65}, {138,36}, {81,114}, {71,144}, {91,166}, {113,156}, {123,141},
        {115,184}, {116,203}, {170,187}, {226,208}, {247,212}, {267,191}, {271,232}, {250,252}, {218,240}, {198,259},
        {154,259}, {58,212}, {50,173}, {241,130},
    } },
    ["Thủ Ô"] = { type = 122, map = 32, cap = 8, pts = {
        {237,207}, {251,180}, {270,120}, {263,66}, {190,134}, {177,182}, {165,196}, {143,212}, {160,223}, {114,193},
        {110,170}, {88,145}, {80,119}, {36,180}, {157,94}, {139,57}, {109,45},
    } },
    ["Đông Trùng Hạ Thảo"] = { type = 123, map = 26, cap = 9, pts = {
        {255,117}, {200,57}, {178,43}, {139,62}, {98,50}, {73,55}, {52,72}, {61,94}, {42,98}, {41,122},
        {58,151}, {79,143}, {81,171}, {65,185}, {84,192}, {70,212}, {45,216}, {37,183}, {71,244}, {69,264},
        {94,279}, {100,251}, {126,262}, {130,235}, {153,280}, {181,273}, {199,276}, {196,249},
    } },
    ["Long Quì Tử"] = { type = 124, map = 26, cap = 10, pts = {
        {212,247}, {207,228}, {225,211}, {232,231}, {269,203}, {241,163}, {245,114}, {176,132}, {178,162}, {123,113},
        {106,133}, {93,154}, {80,138}, {54,146}, {84,182}, {103,205}, {91,223}, {128,221}, {148,242}, {168,234},
        {156,272}, {123,263}, {93,265}, {63,268}, {44,268}, {58,248}, {55,205}, {53,87}, {54,68}, {79,68},
        {101,55}, {198,56}, {218,38}, {261,39},
    } },
    ["Kim Khoáng Thạch"] = { type = 5, map = 31, cap = 5, pts = {
        {183,71}, {205,89}, {212,119}, {242,133}, {244,100}, {248,65}, {279,108}, {268,156}, {280,195}, {272,224},
        {246,238}, {218,243}, {192,209}, {226,190}, {167,147}, {163,93}, {153,63}, {113,61}, {90,85}, {72,119},
        {40,106}, {34,72}, {36,41}, {128,98}, {48,158}, {90,200}, {61,224}, {59,257}, {87,269}, {124,277},
        {151,265}, {177,278}, {234,284}, {267,285}, {282,259},
    } },
    ["Huyền Thiết Khoáng Thạch"] = { type = 6, map = 25, cap = 6, pts = {
        {35,54}, {34,97}, {68,119}, {46,142}, {95,163}, {141,169}, {132,199}, {95,213}, {65,208}, {32,225},
        {133,287}, {192,279}, {238,282}, {275,264}, {255,236}, {223,238}, {181,218}, {196,186}, {209,153}, {221,128},
        {230,177}, {262,160}, {285,137}, {269,109}, {265,76}, {245,55}, {268,38}, {211,63}, {147,51}, {117,46},
        {125,79}, {93,97}, {80,48}, {160,107}, {141,133}, {170,155},
    } },
    ["Thủy Tinh Khoáng Thạch"] = { type = 7, map = 19, cap = 7, pts = {
        {89,104}, {111,130}, {63,159}, {69,210}, {59,240}, {103,225}, {140,227}, {168,216}, {138,191}, {206,188},
        {231,173}, {259,182}, {221,140}, {216,105}, {210,76}, {184,60}, {149,59}, {67,71}, {247,97}, {122,268},
    } },
    ["Phỉ Thúy Khoáng Thạch"] = { type = 8, map = 32, cap = 8, pts = {
        {182,266}, {177,238}, {194,212}, {216,248}, {276,231}, {264,190}, {270,133}, {226,129}, {231,101}, {189,97},
        {171,131}, {152,109}, {125,136}, {80,132}, {54,112}, {37,81}, {55,53}, {87,75}, {126,72}, {119,35},
        {159,36}, {165,66}, {266,61}, {202,167}, {151,182}, {125,213}, {142,247}, {108,268}, {57,185}, {88,168},
    } },
    ["Chấn Vũ Khoáng Thạch"] = { type = 9, map = 26, cap = 9, pts = {
        {284,274}, {258,284}, {223,286}, {219,252}, {212,220}, {181,233}, {161,256}, {130,264}, {99,258}, {71,246},
        {47,263}, {43,232}, {69,204}, {103,215}, {132,196}, {153,172}, {130,154}, {108,132}, {92,165}, {46,148},
        {56,101}, {97,70}, {144,58}, {189,43}, {240,59}, {253,94}, {251,123}, {275,144}, {281,109}, {283,68},
        {271,40}, {209,133}, {199,168}, {182,198}, {146,225}, {141,114}, {50,37},
    } },
}

function ModQBang._FindBaiHai(nameGame)
    if not nameGame or nameGame == "" then return nil, nil end
    local trimmed = string.gsub(string.gsub(tostring(nameGame), "^%s+", ""), "%s+$", "")
    if trimmed == "" then return nil, nil end
    local lowWant = U().GL(trimmed)
    for ten, rec in pairs(ModQBang.BAI_HAI) do
        local g = U().ToGame(ten)
        if g == trimmed or U().GL(g) == lowWant then
            return rec, ten
        end
    end
    return nil, nil
end

function ModQBang._ParseSkillNote(low)
    if not low or low == "" then return nil end
    if not HasAny(low, { "dùng kỹ năng" }) then return nil end
    if HasAny(low, { "hái thuốc", "hái dược" }) then return "HAI" end
    if HasAny(low, { "khai khoáng", "đào khoáng", "khai mỏ" }) then return "DAO" end
    if HasAny(low, { "trồng trọt", "trồng" }) then return "TRONG" end
    if HasAny(low, { "nấu ăn", "nấu nướng" }) then return "NAU" end
    return "KHAC"
end

function ModQBang._StopHai()
    local st = ModQBang.State
    local hasHai = (st and st.hai ~= nil)
    local hasJob = (ModKyNangSong and ModKyNangSong.Patrol and ModKyNangSong.Patrol.kdJob ~= nil)
    if st then st.hai = nil end
    if (hasHai or hasJob) and ModKyNangSong and ModKyNangSong.StopQuest then
        pcall(ModKyNangSong.StopQuest)
    end
end

function ModQBang._MarkThieu(chu, m, want, need, why, retryMs, skill, rec, nowMs, extra)
    local st = ModQBang.State
    ModQBang._StopHai()
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    local memoStr = (m and m.memo) or ""
    local needQty = tonumber(need) or 1
    if not skill and memoStr ~= "" then
        skill = ModQBang._ParseSkillNote(U().GL(Clean(memoStr)))
    end
    if not rec and want and want ~= "" then
        rec = ModQBang._FindBaiHai(want)
    end
    local have = (want and want ~= "") and ModQBang._CountBagItemExact(want) or 0
    local needMoney = extra and extra.needMoney or nil
    local haveMoney = extra and extra.haveMoney or nil
    st.thieu = st.thieu or {}
    st.thieu[chu.id] = {
        memo = memoStr,
        want = want or "",
        need = needQty,
        why = tostring(why or ""),
        at = now,
        retryMs = retryMs,
        skill = skill,
        tuHaiAtMark = C.TuHai and true or false,
        bagCheckAt = now,
        needMoney = needMoney,
        haveMoney = haveMoney,
    }
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    st.lastMemo = nil
    st.memoAt = now
    st.toolAt = nil
    st.aimTalk = 0
    st.badMob = nil
    st.lastMob = nil
    ModQBang._ResetQpState(st)
    st.nameMissSince = nil st.nameMissLogged = nil st.nameUnlockUntil = nil st.retaliateStart = nil st.hpDropAt = nil st.lastSelfHp = nil st.lockCheckAt = nil
    st.buyAttempts = nil st.buyTurnInTries = nil st.buyShopFails = nil st.buyStop = nil st.buyThieu = nil st.poorSince = nil
    ResetPbFightState()

    if why == "THIEU_TIEN" then
        local canStr = (needMoney and needMoney > 0) and ModQBang._FmtTien(needMoney) or "?"
        local coStr = (haveMoney ~= nil) and ModQBang._FmtTien(haveMoney) or "?"
        local buyQty = tonumber(extra and extra.buyQty) or math.max(1, needQty - have)
        local tailUtf8 = " x" .. tostring(buyQty) .. " (cần " .. canStr .. ", có " .. coStr .. ") - giữ Q, làm chữ khác"
        Log("Q bang: không đủ ngân lượng mua ", tostring(want or "") .. U().ToGame(tailUtf8))
        return "THIEU_MON_" .. chu.id
    end

    local choLay = "làm tay rồi để vào túi"
    if why == "KHONG_BIET_CHO_NGUOI_BAN" then
        choLay = "không biết chỗ người bán"
    elseif why == "KHONG_AI_BAN" then
        choLay = "Tôn Tiến Bảo không bán"
    elseif skill == "HAI" or skill == "DAO" then
        if rec then
            local mapName = ModQBang.BAI_HAI_MAPS[rec.map] or ("map " .. tostring(rec.map))
            local knName = (rec.type < 100) and "Khai khoáng" or "Hái dược"
            choLay = mapName .. ", " .. knName .. " cấp " .. tostring(rec.cap)
        else
            choLay = (skill == "DAO") and "Khai khoáng" or "Hái dược"
        end
    elseif skill == "NAU" then
        choLay = "tự nấu ăn rồi để vào túi"
    elseif skill == "TRONG" then
        choLay = "tự trồng rồi để vào túi"
    end
    local whyExtra = ""
    if why and why ~= "" and why ~= "KHONG_AI_BAN" and why ~= "KHONG_BIET_CHO_NGUOI_BAN" and string.sub(tostring(why), 1, 8) ~= "KY_NANG_" then
        whyExtra = " [" .. tostring(why) .. "]"
    end
    local tailUtf8 = " (" .. tostring(have) .. "/" .. tostring(needQty) .. ") - " .. choLay .. whyExtra
    Log("Q bang: " .. chu.ten .. " thiếu món: ", tostring(want or "") .. U().ToGame(tailUtf8))
    return "THIEU_MON_" .. chu.id
end

function ModQBang._DangThieu(c, list, nowMs)
    local st = ModQBang.State
    local th = st.thieu and st.thieu[c.id]
    if not th then return false end
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    if C.HuyNguyenLieu then
        st.thieu[c.id] = nil
        return false
    end
    if th.at and now < th.at then
        st.thieu[c.id] = nil
        return false
    end
    local mc = MissionOf(c, list)
    if not mc or mc.done or mc.fail or mc.memo ~= th.memo then
        st.thieu[c.id] = nil
        return false
    end
    if (th.skill == "HAI" or th.skill == "DAO") and not th.tuHaiAtMark and C.TuHai then
        st.thieu[c.id] = nil
        return false
    end
    if th.retryMs and th.retryMs > 0 and C.TuHai and th.at and (now - th.at) >= th.retryMs then
        st.thieu[c.id] = nil
        return false
    end
    if th.why == "THIEU_TIEN" then
        local curMoney = ModQBang._TienCo()
        if curMoney and curMoney > 0 then
            if th.needMoney and th.needMoney > 0 then
                if curMoney >= th.needMoney then
                    st.thieu[c.id] = nil
                    Log("Q bang: " .. c.ten .. " đã đủ ngân lượng (" .. ModQBang._FmtTien(curMoney) .. "), quay lại mua món: ", tostring(th.want or ""))
                    return false
                end
            elseif curMoney > (th.haveMoney or 0) then
                st.thieu[c.id] = nil
                Log("Q bang: " .. c.ten .. " ngân lượng đã tăng (" .. ModQBang._FmtTien(curMoney) .. "), quay lại mua món: ", tostring(th.want or ""))
                return false
            end
        end
    end
    if th.want and th.want ~= "" then
        if not th.bagCheckAt or now < th.bagCheckAt or (now - th.bagCheckAt) >= 5000 then
            th.bagCheckAt = now
            local have = ModQBang._CountBagItemExact(th.want)
            if have >= (th.need or 1) then
                st.thieu[c.id] = nil
                Log("Q bang: " .. c.ten .. " đã có món, quay lại trả Q: ", th.want)
                return false
            end
        end
    end
    return true
end

function ModQBang._StepHai(chu, m, want, need, rec, nowMs)
    local st = ModQBang.State
    local abil = (rec.type < 100) and 7 or 8
    local skillName = (abil == 7) and "Khai khoáng" or "Hái dược"
    local skillCode = (abil == 7) and "DAO" or "HAI"
    if not (ModKyNangSong and ModKyNangSong.StepQuest) then
        return ModQBang._MarkThieu(chu, m, want, need, "chưa nạp ModKyNangSong", 300000, skillCode, rec, nowMs)
    end
    local key = chu.id .. "|" .. tostring(m.memo or "") .. "|" .. tostring(rec.type)
    if not st.hai or st.hai.key ~= key then
        ModQBang._StopHai()
        local pts = {}
        for _, p in ipairs(rec.pts or {}) do
            table.insert(pts, { map = rec.map, x = p[1], y = p[2] })
        end
        st.hai = {
            key = key,
            chuId = chu.id,
            memo = m.memo or "",
            abil = abil,
            job = { map = rec.map, abil = abil, type = rec.type, pts = pts },
            skillWaitAt = nil,
            arrivedAt = nil,
            startHave = 0,
            startPicked = 0,
            noNodeSince = nil,
            diagAt = nil,
        }
    end
    local Hst = st.hai
    if ModKyNangSong.HasSkill then
        local hs = ModKyNangSong.HasSkill(abil)
        if hs == false then
            return ModQBang._MarkThieu(chu, m, want, need, "chưa học " .. skillName, 300000, skillCode, rec, nowMs)
        elseif hs == nil then
            if not Hst.skillWaitAt or nowMs < Hst.skillWaitAt then Hst.skillWaitAt = nowMs end
            if (nowMs - Hst.skillWaitAt) < 20000 then
                st.memoAt = nowMs
                return "HAI_CHO_DOC_KY_NANG"
            end
        end
    end
    local have = ModQBang._CountBagItemExact(want)
    if have >= need then
        ModQBang._StopHai()
        return ModQBang._ReturnWithEnoughItems(chu, want, have, need, nowMs)
    end
    local curScene = U().GetScene()
    if curScene ~= rec.map then
        st.memoAt = nowMs
        local p1 = rec.pts and rec.pts[1]
        local tx, ty = (p1 and p1[1]) or 100, (p1 and p1[2]) or 100
        local _, ms = GAutoAdapter.MoveTo(tx, ty, rec.map, nowMs, 5)
        return "HAI_DI_MAP_" .. tostring(ms)
    end
    local G = ModKyNangSong.Gather or {}
    if not Hst.arrivedAt or nowMs < Hst.arrivedAt then
        Hst.arrivedAt = nowMs
        Hst.startHave = have
        Hst.startPicked = G.picked or 0
        G.noStart = 0
        Hst.noNodeSince = nowMs
    end
    st.memoAt = nowMs
    if (nowMs - Hst.arrivedAt) >= 1200000 then
        return ModQBang._MarkThieu(chu, m, want, need, "quá 20 phút chưa đủ món", 1800000, skillCode, rec, nowMs)
    end
    local ks = tostring(ModKyNangSong.StepQuest(nowMs, Hst.job) or "")
    have = ModQBang._CountBagItemExact(want)
    if have >= need then
        ModQBang._StopHai()
        return ModQBang._ReturnWithEnoughItems(chu, want, have, need, nowMs)
    end
    if ks == "KNS_TUI_DAY" then
        ModQBang._StopHai()
        return ModQBang._NghiChu(chu.id, "TUI_DAY", nowMs, true)
    end
    if ks == "KNS_CHO_TINH_LUC" then
        return ModQBang._MarkThieu(chu, m, want, need, "hết tinh lực", 1800000, skillCode, rec, nowMs)
    end
    if ks == "KNS_KET_CUNG" then
        return ModQBang._MarkThieu(chu, m, want, need, "KNS_KET_CUNG", 1800000, skillCode, rec, nowMs)
    end
    if ks == "KNS_CHUA_HOC_KY_NANG" then
        return ModQBang._MarkThieu(chu, m, want, need, "chưa học " .. skillName, 300000, skillCode, rec, nowMs)
    end
    if (G.noStart or 0) >= 4 then
        return ModQBang._MarkThieu(chu, m, want, need, "có thể chưa đủ cấp " .. skillName .. " " .. tostring(rec.cap), 1800000, skillCode, rec, nowMs)
    end
    if have > (Hst.startHave or 0) then
        Hst.startHave = have
        Hst.startPicked = G.picked or 0
    elseif ((G.picked or 0) - (Hst.startPicked or 0)) >= 5 then
        if ModKyNangSong.DiagTrippers then
            Log("Q bang: hái/đào không tăng món - DiagTrippers: ", tostring(ModKyNangSong.DiagTrippers() or ""))
        end
        return ModQBang._MarkThieu(chu, m, want, need, "mã loại cây không khớp", 1800000, skillCode, rec, nowMs)
    end
    local sawNode = string.find(ks, "DEN_BOC_", 1, true)
        or string.find(ks, "THOC_", 1, true)
        or string.find(ks, "CHO_THU_", 1, true)
        or string.find(ks, "DANG_THU_", 1, true)
        or string.find(ks, "NHAT_", 1, true)
        or string.find(ks, "THU_XONG_", 1, true)
    if sawNode then
        Hst.noNodeSince = nowMs
    else
        if not Hst.noNodeSince or nowMs < Hst.noNodeSince then Hst.noNodeSince = nowMs end
        if (nowMs - Hst.noNodeSince) >= 60000 and (not Hst.diagAt or nowMs < Hst.diagAt or (nowMs - Hst.diagAt) >= 60000) then
            Hst.diagAt = nowMs
            if ModKyNangSong.DiagTrippers then
                Log("Q bang: 60s chưa thấy bọc loại " .. tostring(rec.type) .. " - ", tostring(ModKyNangSong.DiagTrippers() or ""))
            end
        end
    end
    return "HAI_" .. ks
end

function ModQBang._DapTho(chu, m, nowMs)
    if C.HuyNguyenLieu then
        Abandon({ m }, function(x) return x.idx == m.idx end, "nguyên liệu")
        return "HUY_Q_NGUYEN_LIEU"
    end
    local st = ModQBang.State
    st.tho = st.tho or {}
    st.thoRound = (st.thoRound or 0) + 1
    local roundNum = st.thoRound
    local qScript = (m and m.id and m.id > 0) and m.id or 600013
    local qKey = nil
    local chosenText = nil
    local waitStart = nil
    local steps = {
        function()
            if SkipMainMenuIfNoQuest(chu) then return "STOP" end
            local hit = ClickWhere(function(o)
                local sc = tonumber(o.script) or 0
                local op = tonumber(o.opt)
                return (sc == 600013 or sc == qScript) and (op == 0 or op == -1)
            end)
            if not hit then hit = ClickNameQ(chu) end
            if not hit then
                LogOptions("đáp thơ lượt " .. tostring(roundNum) .. " không thấy dòng tên Q")
                U().NpcClose()
                return "STOP"
            end
        end,
        function(n)
            local opts = Options()
            local qParts = {}
            local answers = {}
            for _, o in ipairs(opts) do
                local sc = tonumber(o.script) or 0
                local op = tonumber(o.opt) or -1
                if (sc == 600013 or sc == qScript) and op >= 1 and op <= 6 then
                    table.insert(answers, o)
                elseif o.kind == "text" or (o.kind ~= "id" and sc == 0) then
                    local txt = tostring(o.text or "")
                    if txt ~= "" then table.insert(qParts, txt) end
                end
            end
            if table.getn(answers) == 0 then
                LogOptions("đáp thơ lượt " .. tostring(roundNum) .. " không thấy đáp án")
                U().NpcClose()
                st.thoNoAns = (st.thoNoAns or 0) + 1
                if st.thoNoAns >= 3 then
                    st.thoNoAns = 0
                    ModQBang._MarkStuck(chu.id, m.memo, tonumber(n) or tonumber(st.stepAt) or 0)
                    st.lastMemo = nil
                    st.memoAt = tonumber(n) or tonumber(st.stepAt) or 0
                    Log("Q bang: đáp thơ " .. chu.ten .. " 3 lượt liền không thấy đáp án - đánh dấu kẹt, chuyển chữ khác.")
                end
                return "STOP"
            end
            st.thoNoAns = 0
            local qStr = table.concat(qParts, " ")
            qKey = (qStr ~= "" and qStr) or ("_noq_" .. tostring(table.getn(answers)))
            local mem = st.tho[qKey]
            if not mem then
                mem = { wrong = {}, right = nil }
                st.tho[qKey] = mem
            end
            local pick = nil
            if mem.right then
                for _, o in ipairs(answers) do
                    if tostring(o.text or "") == mem.right then pick = o break end
                end
            end
            if not pick then
                local cands = {}
                for _, o in ipairs(answers) do
                    if not mem.wrong[tostring(o.text or "")] then
                        table.insert(cands, o)
                    end
                end
                if table.getn(cands) == 0 then
                    mem.wrong = {}
                    mem.right = nil
                    cands = answers
                end
                local idx = math.random(1, table.getn(cands))
                pick = cands[idx]
            end
            chosenText = tostring(pick.text or "")
            ClickO(pick)
            waitStart = tonumber(n) or 0
        end,
        function(n)
            if not chosenText then return nil end
            local now = tonumber(n) or 0
            if MissionStillDone(chu) then
                local mem = qKey and st.tho[qKey] or nil
                if mem then mem.right = chosenText end
                Log("Q bang: đáp thơ lượt " .. tostring(roundNum) .. " - ĐÚNG, đáp án: ", chosenText)
                st.thoRound = 0
                st.thoNoAns = 0
                return nil
            end
            if not waitStart or now < waitStart then waitStart = now end
            if (now - waitStart) < 3000 then return "WAIT" end
            local mem = qKey and st.tho[qKey] or nil
            if mem then
                mem.wrong[chosenText] = true
                if mem.right == chosenText then mem.right = nil end
            end
            Log("Q bang: đáp thơ lượt " .. tostring(roundNum) .. " - SAI, đáp án: ", chosenText)
            return nil
        end,
    }
    return AtGiver(chu, steps, nowMs, "DAP_THO_" .. tostring(roundNum))
end

local function Tim(chu, m, list, nowMs)
    local st = ModQBang.State
    -- 1. Vừa mua xong: chờ tối đa 4 s để server cập nhật trạng thái XONG cho Q, tránh mua lặp hoặc đi trả sớm
    if st.timBoughtAt and st.timBoughtMemo == m.memo and nowMs >= st.timBoughtAt and nowMs - st.timBoughtAt < 4000 then
        return "CHO_CAP_NHAT_Q"
    end
    -- 2. Đọc món và số lượng, kiểm túi trước (đủ thì về trả Q kể cả khi ô Hủy đang tích)
    local want = Between(m.memo, "#Y", "#")
    if want then
        want = string.gsub(want, "^%s+", "")
        want = string.gsub(want, "%s+$", "")
    end
    local needQty = ModQBang._ParseBuyQty(m.memo)
    if want and want ~= "" then
        local have = ModQBang._CountBagItemExact(want)
        if have >= needQty then
            ModQBang._StopHai()
            return ModQBang._ReturnWithEnoughItems(chu, want, have, needQty, nowMs)
        end
    end
    -- 3. Ô Hủy Q Bang Nguyên Liệu đang tích: huỷ Q
    if C.HuyNguyenLieu then
        ModQBang._StopHai()
        Abandon(list, function(x) return x.idx == m.idx end, "nguyên liệu")
        return "HUY_Q_NGUYEN_LIEU"
    end
    -- 4. Có ghi chú kỹ năng trong memo: không bao giờ vào Tiền Trang
    local low = U().GL(Clean(m.memo or ""))
    local skill = ModQBang._ParseSkillNote(low)
    if skill then
        local rec = (want and want ~= "") and ModQBang._FindBaiHai(want) or nil
        if C.TuHai and (skill == "HAI" or skill == "DAO") and rec then
            return ModQBang._StepHai(chu, m, want, needQty, rec, nowMs)
        end
        return ModQBang._MarkThieu(chu, m, want, needQty, "KY_NANG_" .. skill, nil, skill, rec, nowMs)
    end
    -- 5. Không có kỹ năng: mua ở Tôn Tiến Bảo như cũ
    local isDapDung = false
    if not C.TuMua then return ModQBang._NghiChu(chu.id, "TIM_MUA_THUONG_HOI_LAM_TAY", nowMs, true) end
    if want and want ~= "" then
        local have = ModQBang._CountBagItemExact(want)
        if ModQBang._IsBagFullForBuy(have) then return ModQBang._NghiChu(chu.id, "TUI_DAY", nowMs, true) end
        local preMoney = ModQBang._CheckPreBuyMoney(chu, m, want, have, needQty, nowMs)
        if preMoney then return preMoney end
        if (st.buyAttempts or 0) >= 3 then
            st.buyAttempts = 0
            Log("Q bang: mua Tôn Tiến Bảo " .. tostring(want) .. " không tăng túi 3 lần (có thể do không mang đủ vàng không khóa trong game) -> tạm ngừng Q " .. tostring(chu.ten or chu.id) .. ".")
            return ModQBang._NghiChu(chu.id, "MUA_KHONG_TANG_TUI " .. tostring(want) .. " (thieu vang khong khoa?)", nowMs, false)
        end
    else
        local preMoney = ModQBang._CheckPreBuyMoney(chu, m, Clean(m.memo), 0, needQty, nowMs)
        if preMoney then return preMoney end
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
    local pagesRead = 0
    local sentPage = nil
    local sentName = nil
    local sentPrice = nil
    local sentRem = 1
    local moneyBefore = nil
    local beforeQty = 0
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
        table.insert(steps, function()
            local rem = 1
            if not isDapDung and want and want ~= "" then
                beforeQty = ModQBang._CountBagItemExact(want)
                rem = needQty - beforeQty
                if rem <= 0 then
                    if U().ShopClose then U().ShopClose() end
                    U().NpcClose()
                    return "STOP"
                end
            end
            sentRem = rem
            moneyBefore = ModQBang._TienCo()
            local got, readCnt, price = BuyBooth(function(nm)
                if not isDapDung and want and want ~= "" then return nm == want end
                return string.find(memo, nm, 1, true) ~= nil
            end, rem)
            if readCnt > 0 then pagesRead = pagesRead + 1 end
            if got then
                sentPage = pg
                sentName = got
                sentPrice = price
            end
        end)
        table.insert(steps, function(n)
            if sentPage == pg then
                local moneyAfter = ModQBang._TienCo()
                local pStr = sentPrice and ModQBang._FmtTien(sentPrice) or "?"
                local mStr = ModQBang._FmtTien(moneyBefore) .. " -> " .. ModQBang._FmtTien(moneyAfter)
                if not isDapDung and want and want ~= "" then
                    local afterQty = ModQBang._CountBagItemExact(want)
                    if afterQty > beforeQty then
                        st.buyAttempts = 0
                        st.buyShopFails = 0
                        st.timBoughtAt = n
                        st.timBoughtMemo = memo
                        Log("Q bang: đã mua ở Tôn Tiến Bảo trang " .. tostring(pg) .. " (" .. tostring(afterQty) .. "/" .. tostring(needQty) .. ", giá=" .. pStr .. ", tiền=" .. mStr .. "): ", sentName)
                    else
                        if ModQBang._IsBagFullForBuy(afterQty) then
                            st.buyStop = { chu = chu.id, why = "TUI_DAY" }
                        else
                            local curMoney = moneyAfter
                            if curMoney == nil then curMoney = moneyBefore end
                            local needMoney = (sentPrice and sentPrice > 0) and (sentPrice * sentRem) or nil
                            local noMoney = ModQBang._HasNoMoneySysMsg()
                                or (curMoney ~= nil and curMoney == 0)
                                or (needMoney ~= nil and curMoney ~= nil and needMoney > curMoney)
                            if noMoney then
                                st.buyThieu = {
                                    chu = chu,
                                    m = m,
                                    want = want,
                                    need = needQty,
                                    buyQty = sentRem,
                                    why = "THIEU_TIEN",
                                    needMoney = needMoney,
                                    haveMoney = curMoney,
                                }
                            else
                                st.buyAttempts = (st.buyAttempts or 0) + 1
                                Log("Q bang: đã gửi lệnh mua Tôn Tiến Bảo nhưng túi chưa tăng (lần " .. tostring(st.buyAttempts) .. "/3, kiểm tra lại vàng không khóa trong game): ", sentName)
                                if st.buyAttempts >= 3 then
                                    Log("Q bang: mua Tôn Tiến Bảo " .. tostring(want) .. " không tăng túi 3 lần (có thể do không mang đủ vàng không khóa trong game) -> tạm ngừng Q " .. tostring(chu.ten or chu.id) .. ".")
                                    st.buyStop = { chu = chu.id, why = "MUA_KHONG_TANG_TUI " .. tostring(want) .. " (thieu vang khong khoa?)" }
                                end
                            end
                        end
                    end
                else
                    st.timBoughtAt = n
                    st.timBoughtMemo = memo
                    Log("Q bang: đã mua ở Tôn Tiến Bảo (trang " .. tostring(pg) .. ", giá=" .. pStr .. ", tiền=" .. mStr .. "): ", sentName)
                end
                if U().ShopClose then U().ShopClose() end
                U().NpcClose()
                return "STOP"
            end
            if U().ShopClose then U().ShopClose() end
            U().NpcClose()
        end)
    end
    table.insert(steps, function()
        if pagesRead == 0 then
            st.buyShopFails = (st.buyShopFails or 0) + 1
            Log("Q bang: Tôn Tiến Bảo không mở được shop / không đọc được hàng (lần " .. tostring(st.buyShopFails) .. "/3)")
            if st.buyShopFails >= 3 then st.buyStop = { chu = chu.id, why = "KHONG_MO_DUOC_SHOP" } end
        else
            local label = (want and want ~= "") and want or Clean(memo)
            Log("Q bang: Tôn Tiến Bảo lật đủ " .. tostring(pagesRead) .. " trang không ai bán: ", label)
            st.buyThieu = { chu = chu, m = m, want = label, need = needQty, why = "KHONG_AI_BAN" }
        end
    end)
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

function ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
    if not ModQBang._IsTalkPrefixMemo(low) and ModQBang._HasBuyItemName(m.memo) then
        return BuyAtAim(chu, m.memo, ModQBang._HstSeller(), nowMs)
    end
    if aim then return TalkR(chu, memo, aim, nowMs) end
    return nil
end

-- Nha - Xây Dựng (method_10)
H.XayDung = function(chu, m, memo, low, aim, list, nowMs)
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if aim and (ModQBang._IsTalkPrefixMemo(low) or HasAny(low, { "thư mật" }) or StartsAny(low, { "đi đến", "mật tín", "đến" })) then
        return TalkR(chu, memo, aim, nowMs, { 10 })
    end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10") end
    if HasAny(low, { "hộ tống" }) then return GiverAll(chu, nowMs, "HO_TONG", false) end
    if StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "TIM_NPC_NHA", false) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- Nha - Nghiên Cứu (method_9)
H.NghienCuu = function(chu, m, memo, low, aim, list, nowMs)
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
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
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    if UseTool("TaskTools7_11", nowMs) then return "DUNG_TaskTools7_11" end
    return "KHONG_RO_DANG"
end

-- Công - Công Trình (method_8)
H.CongTrinh = function(chu, m, memo, low, aim, list, nowMs)
    if m.sub == "DIET_TAC_PB" and not aim then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if m.sub == "GIAO_VU_KHI" and aim then return TalkR(chu, memo, aim, nowMs) end
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "diệt" }) and HasAny(low, { "tất cả" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- Lật - Phát Triển (method_11)
H.PhatTrien = function(chu, m, memo, low, aim, list, nowMs)
    if m.sub == "HO_TONG" and not aim then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if m.sub == "GIAO_CAY" and aim then return TalkR(chu, memo, aim, nowMs) end
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "bảo hộ" }) then return GiverAll(chu, nowMs, "HO_TONG", true) end
    if m.id == 600013 or m.sub == "DOI_THO" or StartsAny(low, { "đáp đúng", "trả lời đúng" }) then return ModQBang._DapTho(chu, m, nowMs) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- Trường - Khuếch Trương (method_12)
H.KhuyechTruong = function(chu, m, memo, low, aim, list, nowMs)
    if (m.sub == "CHI_DIEM" or m.sub == "CUU_GIA_QUYEN") and not aim then return GiverAll(chu, nowMs, "HO_TONG_DE_TU", true) end
    if m.sub == "DUA_THU" and aim then return TalkR(chu, memo, aim, nowMs) end
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if aim and StartsAny(low, { "lấy", "sau đó" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and ModQBang.KT_TALK_SCENES[aim.scene] then return TalkR(chu, memo, aim, nowMs, { 10 }, true) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "hộ tống", "chỉ điểm", "help train" }) then return GiverAll(chu, nowMs, "HO_TONG_DE_TU", true) end
    if m.id == 600013 or m.sub == "DOI_THO" or StartsAny(low, { "đáp đúng", "trả lời đúng" }) then return ModQBang._DapTho(chu, m, nowMs) end
    if StartsAny(low, { "tìm" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- Thư - Kỹ Thuật (method_13)
H.KyThuat = function(chu, m, memo, low, aim, list, nowMs)
    if m.id == 600013 or m.sub == "DOI_THO" or StartsAny(low, { "đáp đúng", "trả lời đúng" }) then return ModQBang._DapTho(chu, m, nowMs) end
    if m.sub == "DIET_SAU" and not aim then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if m.sub == "GIAO_SACH" and aim then return TalkR(chu, memo, aim, nowMs) end
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if aim and StartsAny(low, { "lấy", "đem" }) then return TalkR(chu, memo, aim, nowMs) end
    if aim and StartsAny(low, { "từ" }) then return Fight(aim, nowMs) end
    if HasAny(low, { "tiêu diệt tất cả", "thư các" }) then return GiverAll(chu, nowMs, "DIET_TAT_CA_VE_NPC", true) end
    if StartsAny(low, { "tìm" }) and not aim then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- Thương - Thương Nghiệp (method_14)
H.ThuongNghiep = function(chu, m, memo, low, aim, list, nowMs)
    if aim and (StartsAny(low, { "thông báo" }) or m.sub == "THU_NO") then
        -- 08/12 Sandy "chữ Thương không vào phó bản": iAuto (TLBB) chỉ bấm tên Q + loại 1; Kiếm Long dòng vào phó bản
        -- là loại 10 (như "Vào công trường" của Công địa 600039/1) => bấm thêm loại 10, và ghi các dòng hội thoại.
        return TalkR(chu, memo, aim, nowMs, { 10 }, false, true)
    end
    local buySeller = ModQBang._ParseBuySeller(m.memo, low, aim)
    if buySeller then return BuyAtAim(chu, m.memo, buySeller, nowMs) end
    if string.find(m.memo or "", "95,152", 1, true) then
        local r95 = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if r95 then return r95 end
    end
    local soSach = BagFind(nil, U().ToGame("Sổ Sách"))
    if aim and string.find(memo, U().ToGame("#YSổ Sách#W"), 1, true) then
        if soSach then return "CO_SO_SACH" end
        return Fight(aim, nowMs)
    end
    if HasAny(low, { "mục dịch" }) and not StartsAny(low, { "tìm" }) then return GiverAll(chu, nowMs, "MOC_DICH", true) end
    if aim then return AimNpcOrFight(chu, aim, nowMs, "TaskTools7_10", true) end
    if StartsAny(low, { "tìm" }) then return Tim(chu, m, list, nowMs) end
    if HasAny(low, { "hà sinh tài" }) then
        local rHst = ModQBang._BuyHstOrTalk(chu, m, memo, low, aim, nowMs)
        if rHst then return rHst end
    end
    return "KHONG_RO_DANG"
end

-- QB-15a: tiện ích đọc chữ cửa sổ nhiệm vụ, tách toạ độ [x,y] và nhận diện gián điệp Tuần La theo sid mới
function ModQBang._ReadQuestWindowText()
    local parts = {}
    for _, o in ipairs(Options()) do
        if o.text and o.text ~= "" then table.insert(parts, tostring(o.text)) end
    end
    local combined = table.concat(parts, " ")
    if string.find(combined, "%[%d+%s*,%s*%d+", 1) then return combined end
    if DataPool and type(DataPool.GetMissionInfo_Text) == "function" then
        local ok, s = pcall(function() return DataPool:GetMissionInfo_Text() end)
        if ok and type(s) == "string" and s ~= "" then table.insert(parts, s) end
    end
    if type(GetMissionInfo_Text) == "function" then
        local ok, s = pcall(GetMissionInfo_Text)
        if ok and type(s) == "string" and s ~= "" then table.insert(parts, s) end
    end
    local env = _G["Quest_Env"]
    if type(env) == "table" then
        pcall(function()
            for k, v in pairs(env) do
                if type(k) == "string" and k ~= "this" and (type(v) == "table" or type(v) == "userdata") then
                    if type(v.GetText) == "function" then
                        local okT, t = pcall(function() return v:GetText() end)
                        if okT and type(t) == "string" and t ~= "" then table.insert(parts, t) end
                    end
                end
            end
        end)
    end
    return table.concat(parts, " ")
end

function ModQBang._ParseTuanLaCoords(txt)
    if not txt or txt == "" then return nil end
    local _, _, _, bx, by = string.find(txt, "%[(%d+)%s*,%s*(%d+)%s*,%s*(%d+)%]")
    if bx and by then
        local x, y = tonumber(bx), tonumber(by)
        if x and y and x > 0 and y > 0 then return { x = x, y = y } end
    end
    local _, _, x1, y1 = string.find(txt, "%[(%d+)%s*,%s*(%d+)%]")
    if x1 and y1 then
        local x, y = tonumber(x1), tonumber(y1)
        if x and y and x > 0 and y > 0 then return { x = x, y = y } end
    end
    return nil
end

function ModQBang._ResetQpState(st)
    st.qp = nil
    st.tllAt = nil
    st.qpReadCount = nil
    st.qpUsedAt = nil
    st.qpUseCount = nil
    st.qpClickedBat = nil
    st.qpBatAt = nil
    st.qpSpy = nil
    st.qpSpyLostAt = nil
    st.qpBeforeSids = nil
    st.qpTextLogged = nil
    st.qpBatOptsLogged = nil
    st.qpVarsLogged = nil
end

function ModQBang._SnapshotNpcSids()
    local set = {}
    for _, n in ipairs(GetMobList()) do
        if n.sid then set[n.sid] = true end
    end
    for _, n in ipairs(ListNpcs()) do
        if n.sid then set[n.sid] = true end
    end
    return set
end

function ModQBang._FindNewSpyNear(beforeSids, cx, cy, rad)
    if not beforeSids then return nil end
    local skip = BuildMobSkipSet()
    local best, bd = nil, (tonumber(rad) or 6) + 0.001
    local list = GetMobList()
    for _, n in ipairs(list) do
        if n.sid and not beforeSids[n.sid] and not IsMobDead(n) and not skip[n.name] then
            local d = U().Dist(cx, cy, n.x, n.y)
            if d < bd then bd = d best = n end
        end
    end
    return best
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
        ModQBang._ResetQpState(st)
        return "TRA"
    end
    -- None: bấm mọi dòng loại 1 rồi mọi dòng loại 3 (iAuto không bấm Accept)
    if not m then
        KL3DUI.SetAutoTrain(false)
        if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
        local stCho = CheckChoHuyOrMiss(chu, nowMs)
        if stCho then return stCho end
        Queue({
            TalkGiver(chu),
            function() if SkipMainMenuIfNoQuest(chu) then return "STOP" end ClickAllKindQ(1, chu) end,
            function()
                LogOptions("sau khi bam dong Q " .. chu.ten)
                if ModQBang._CheckDialogOutOfTurns(chu) then return "STOP" end
                if SkipMainMenuIfNoQuest(chu) then return "STOP" end
                ClickAllKindQ(3, chu)
            end,
            function()
                if ModQBang._CheckDialogOutOfTurns(chu) then return "STOP" end
            end,
            Close(),
        }, nowMs)
        ModQBang._ResetQpState(st)
        return "NHAN"
    end
    -- 600031 Tuần La (QB-15a / A+): tìm Tuần La Lệnh def 40004413 (cả ngăn Nhiệm vụ), đọc [x,y],
    -- tới <= 4 ô dùng lệnh -> bấm dòng 300024/1 -> nhận diện gián điệp theo sid mới (<= 6 ô) -> đánh khoá sid.
    if m.sub == "TUAN_LA" or m.id == 600031 then
        if not st.qpVarsLogged and DataPool and type(DataPool.GetPlayerMission_Variable) == "function" then
            st.qpVarsLogged = true
            local vp = {}
            for k = 0, 7 do
                local okv, vv = pcall(function() return DataPool:GetPlayerMission_Variable(m.idx, k) end)
                table.insert(vp, "v" .. tostring(k) .. "=" .. tostring(okv and vv or "?"))
            end
            Log("Q bang: Tuần La 600031 biến Q: " .. table.concat(vp, " "))
        end
        local slot, act = ModQBang._FindItemAllBags(ModQBang.TUAN_LA_DEF, U().ToGame("Tuần La Lệnh"), nil)
        if st.qp then
            if not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
            local px, py = U().GetPos()
            if not st.qpUsedAt then
                if U().Dist(px, py, st.qp.x, st.qp.y) > 4 then
                    local _, s = GAutoAdapter.MoveTo(st.qp.x, st.qp.y, U().GetScene(), nowMs, 3)
                    return "TUAN_LA_DI_" .. tostring(s)
                end
                if not slot then
                    ModQBang._ResetQpState(st)
                    return ModQBang._NghiChu(chu.id, "THIEU_TUAN_LA_LENH", nowMs, true)
                end
                KL3DUI.SetAutoTrain(false)
                if U().NpcDialogOpen() then U().NpcClose() end
                st.qpBeforeSids = ModQBang._SnapshotNpcSids()
                st.qpUsedAt = nowMs
                st.qpUseCount = 1
                st.qpClickedBat = false
                st.qpSpy = nil
                st.qpSpyLostAt = nil
                st.qpBatOptsLogged = false
                ModQBang._UseBagSlot(act, slot)
                Log("Q bang: Tuần La dùng lệnh lần 1 tại (" .. tostring(st.qp.x) .. "," .. tostring(st.qp.y) .. "), ô=" .. tostring(slot))
                return "TUAN_LA_DUNG_LENH"
            end
            -- Đã có st.qpUsedAt: server xoá lệnh nên KHÔNG dừng "thiếu lệnh"
            if not st.qpSpy then
                local newSpy = ModQBang._FindNewSpyNear(st.qpBeforeSids, st.qp.x, st.qp.y, 6)
                if newSpy then
                    st.qpSpy = { sid = newSpy.sid, name = newSpy.name }
                    st.qpSpyLostAt = nil
                    Log("Q bang: Tuần La phát hiện gián điệp sid=" .. tostring(newSpy.sid) .. " tên=", tostring(newSpy.name or ""))
                end
            end
            if not st.qpClickedBat then
                local opts = Options()
                if U().NpcDialogOpen() or table.getn(opts) > 0 then
                    if not st.qpBatOptsLogged then
                        st.qpBatOptsLogged = true
                        LogOptions("Tuần La bắt gián điệp")
                    end
                    local pick = nil
                    for _, o in ipairs(opts) do
                        if tonumber(o.script) == 300024 and tonumber(o.opt) == 1 then pick = o break end
                    end
                    if not pick then
                        for _, o in ipairs(opts) do
                            if tonumber(o.script) == 300024 and Kind(o) == 10 then pick = o break end
                        end
                    end
                    if not pick then
                        for _, o in ipairs(opts) do
                            if HasAny(U().GL(o.text), { "gián tế", "gián điệp", "bắt lại" }) then pick = o break end
                        end
                    end
                    if pick then
                        ClickO(pick)
                        st.qpClickedBat = true
                        st.qpBatAt = nowMs
                        Log("Q bang: Tuần La bấm dòng bắt gián điệp (" .. tostring(pick.script) .. "/" .. tostring(pick.opt) .. "): ", tostring(pick.text or ""))
                        return "TUAN_LA_BAM_BAT"
                    end
                end
                if nowMs >= st.qpUsedAt and (nowMs - st.qpUsedAt) >= 5000 then
                    if (st.qpUseCount or 1) < 3 and slot then
                        st.qpUseCount = (st.qpUseCount or 1) + 1
                        if not st.qpSpy then st.qpBeforeSids = ModQBang._SnapshotNpcSids() end
                        st.qpUsedAt = nowMs
                        st.qpBatOptsLogged = false
                        ModQBang._UseBagSlot(act, slot)
                        Log("Q bang: Tuần La dòng 300024/1 chưa hiện sau 5s, dùng lệnh lại lần " .. tostring(st.qpUseCount))
                        return "TUAN_LA_DUNG_LENH_LAI"
                    end
                    ModQBang._ResetQpState(st)
                    return ModQBang._NghiChu(chu.id, "TUAN_LA_KHONG_BAM_DUOC_DONG_BAT", nowMs, false)
                end
                return "TUAN_LA_CHO_DONG_BAT"
            end
            -- Đã bấm dòng bắt: đóng hộp thoại (nếu còn mở) rồi đánh khoá đúng sid gián điệp
            if U().NpcDialogOpen() then U().NpcClose() end
            local spyLive = nil
            if st.qpSpy and st.qpSpy.sid then
                for _, n in ipairs(GetMobList()) do
                    if n.sid == st.qpSpy.sid and not IsMobDead(n) then spyLive = n break end
                end
            end
            if spyLive then
                st.qpSpyLostAt = nil
                return Fight({ x = spyLive.x, y = spyLive.y, scene = U().GetScene(), lockSid = st.qpSpy.sid, rad = 15 }, nowMs)
            end
            KL3DUI.SetAutoTrain(false)
            if not st.qpSpyLostAt or nowMs < st.qpSpyLostAt then st.qpSpyLostAt = nowMs end
            if nowMs - st.qpSpyLostAt >= 60000 then
                ModQBang._ResetQpState(st)
                return ModQBang._NghiChu(chu.id, "TUAN_LA_MAT_GIAN_DIEP", nowMs, false)
            end
            return "TUAN_LA_TIM_GIAN_DIEP"
        end
        -- Trường hợp đứng sẵn trong 5 ô ngay lần dùng lệnh đầu: kiểm dòng 300024/1 TRƯỚC khi kiểm not slot
        for _, o in ipairs(Options()) do
            if tonumber(o.script) == 300024 and tonumber(o.opt) == 1 then
                local px0, py0 = U().GetPos()
                st.qp = { x = math.floor(px0 + 0.5), y = math.floor(py0 + 0.5) }
                st.qpUsedAt = st.tllAt or nowMs
                st.qpUseCount = 1
                st.qpClickedBat = false
                return "TUAN_LA_CHO_DONG_BAT"
            end
        end
        if not slot then
            if st.tllAt and nowMs >= st.tllAt and (nowMs - st.tllAt) < 5000 then
                return "TUAN_LA_CHO_DONG_BAT"
            end
            ModQBang._ResetQpState(st)
            return ModQBang._NghiChu(chu.id, "THIEU_TUAN_LA_LENH", nowMs, true)
        end
        if not st.tllAt or nowMs < st.tllAt or nowMs - st.tllAt > 3000 then
            if (st.qpReadCount or 0) >= 10 then
                ModQBang._ResetQpState(st)
                return ModQBang._NghiChu(chu.id, "TUAN_LA_KHONG_DOC_DUOC_TOA_DO", nowMs, false)
            end
            st.qpReadCount = (st.qpReadCount or 0) + 1
            st.qpBeforeSids = ModQBang._SnapshotNpcSids()
            st.tllAt = nowMs
            ModQBang._UseBagSlot(act, slot)
            return "TUAN_LA_DOC_LENH"
        end
        local txt = ModQBang._ReadQuestWindowText()
        if txt ~= "" and not st.qpTextLogged then
            st.qpTextLogged = true
            Log("Q bang: Tuần La chữ cửa sổ: ", txt)
        end
        local coords = ModQBang._ParseTuanLaCoords(txt)
        if coords then
            st.qp = coords
            st.qpUsedAt = nil
            U().NpcClose()
            Log("Q bang: Tuần La đọc toạ độ (" .. tostring(coords.x) .. "," .. tostring(coords.y) .. ")")
            return "TUAN_LA_TOA_DO_" .. tostring(coords.x) .. "_" .. tostring(coords.y)
        end
        if nowMs >= st.tllAt and (nowMs - st.tllAt) < 2500 then
            return "TUAN_LA_CHO_DOC_TOA_DO"
        end
        if U().NpcDialogOpen() then U().NpcClose() end
        return "TUAN_LA_CHUA_DOC_DUOC"
    end
    local aim = ParseAim(m.memo)
    if not aim then return "QP_CHUA_CO_TOA_DO" end
    if aim.scene == 501 and not InCity(U().GetScene()) then return "VE_" .. GoCity(nowMs) end
    if m.sub == "DANH_TRA" or m.id == 600044 then return Fight(aim, nowMs) end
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
    local pb = ModQBang.State.pb
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local cnt, first = 0, nil
    local mobList = GetMobList()
    for _, n in ipairs(mobList) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) and not ModQBang._IsSweepSkipped(pb, n) then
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

-- QB-19: kiểm tra GAutoAdapter._mv.destKey có khớp đúng đích (cùng scene, lệch mỗi trục <= 1 ô)
local function DestKeyMatches(dk, sc, tx, ty)
    if type(dk) ~= "string" or dk == "" then return false end
    local _, _, dsc, dx, dy = string.find(dk, "^(%-?%d+):(%-?%d+):(%-?%d+)$")
    local nsc, nx, ny = tonumber(dsc), tonumber(dx), tonumber(dy)
    if not nsc or not nx or not ny then return false end
    if nsc ~= sc then return false end
    return math.abs(nx - tx) <= 1 and math.abs(ny - ty) <= 1
end

-- QB-15b / B+ / QB-15d: tách tên con thú (sau #R tới #W hoặc "đến gần", hoặc giữa "hộ tống" và "đến gần") và NPC đích (sau "đến gần") cho Q Hộ tống 600009
function ModQBang._ParseHoTongMemo(memo)
    local raw = tostring(memo or "")
    local petName = ""
    local destName = ""
    local lowRaw = U().GL(raw)
    local dgKey = U().GL(U().ToGame("đến gần"))
    local dgStart, dgEnd = nil, nil
    if dgKey ~= "" then
        dgStart, dgEnd = string.find(lowRaw, dgKey, 1, true)
    end
    local petSeg = ""
    local _, rEnd = string.find(raw, "#R", 1, true)
    if rEnd then
        local wStart = string.find(raw, "#W", rEnd + 1, true)
        local petEnd = nil
        if wStart then petEnd = wStart - 1 end
        if dgStart and dgStart > rEnd and (not petEnd or (dgStart - 1) < petEnd) then
            petEnd = dgStart - 1
        end
        if petEnd then
            petSeg = string.sub(raw, rEnd + 1, petEnd)
        else
            petSeg = string.sub(raw, rEnd + 1)
        end
    elseif dgStart then
        local htKey = U().GL(U().ToGame("hộ tống"))
        if htKey ~= "" then
            local _, htEnd = string.find(lowRaw, htKey, 1, true)
            if htEnd and dgStart > htEnd then
                petSeg = string.sub(raw, htEnd + 1, dgStart - 1)
            end
        end
    end
    if petSeg ~= "" then
        petSeg = string.gsub(petSeg, "#%a", "")
        petSeg = string.gsub(petSeg, "^%s+", "")
        petSeg = string.gsub(petSeg, "%s+$", "")
        petName = petSeg
    end
    if dgEnd then
        local tail = string.sub(raw, dgEnd + 1)
        tail = string.gsub(tail, "#%a", "")
        tail = string.gsub(tail, "^[%s:]+", "")
        local _, _, nm = string.find(tail, "^([^%.,;%(%!#]+)")
        if nm then
            nm = string.gsub(nm, "%s+$", "")
            destName = nm
        end
    end
    return petName, destName
end

function ModQBang._ScalePatrolPts(basePts, mapW, mapH)
    local mw = tonumber(mapW) or 64
    local mh = tonumber(mapH) or 64
    local sx = (mw > 4) and (mw / 64) or 1
    local sy = (mh > 4) and (mh / 64) or 1
    local out = {}
    for _, pt in ipairs(basePts or {}) do
        table.insert(out, { x = math.floor(pt.x * sx + 0.5), y = math.floor(pt.y * sy + 0.5) })
    end
    return out
end

ModQBang.MUC_TRUONG = {
    q = 600009,
    w = 128,
    h = 128,
    dich = { x = 21, y = 103 },
    cong = { x = 80, y = 117 },
    tranh = 5,
    vong = { x = 74, y = 101 },
    vongs = { { x = 74, y = 101 }, { x = 90, y = 90 } },
    duong = {
        { x = 90, y = 90 },
        { x = 88, y = 85 },
        { x = 96, y = 84 },
        { x = 109, y = 52 },
        { x = 107, y = 43 },
        { x = 108, y = 21 },
        { x = 95, y = 20 },
        { x = 76, y = 21 },
        { x = 63, y = 28 },
        { x = 50, y = 29 },
        { x = 47, y = 20 },
        { x = 32, y = 25 },
        { x = 23, y = 21 },
        { x = 20, y = 31 },
        { x = 42, y = 40 },
        { x = 42, y = 72 },
        { x = 21, y = 94 },
    },
}

function ModQBang._IsMucTruong(P)
    local mt = ModQBang.MUC_TRUONG
    return P ~= nil and tonumber(P.mapW) == mt.w and tonumber(P.mapH) == mt.h
end

function ModQBang._NpcDichPath()
    if not (io and io.open) then return nil end
    local dir = (KL3DUI and KL3DUI.DumpDir) or nil
    if (not dir or dir == "") and os and os.getenv then dir = os.getenv("TEMP") or os.getenv("TMP") end
    if not dir or dir == "" then return nil end
    return string.gsub(dir, string.char(92), "/") .. "/kl3d_npc_dich.txt"
end

function ModQBang._DocNpcDich(P, qId, mw, mh)
    local key = tostring(qId) .. ":" .. tostring(mw) .. "x" .. tostring(mh)
    if P and P.htNpcDichLoaded then
        return ModQBang._npcDich and ModQBang._npcDich[key] or nil
    end
    if P then P.htNpcDichLoaded = true end
    local path = ModQBang._NpcDichPath()
    if path then
        local loaded = nil
        pcall(function()
            local f = io.open(path, "r")
            if not f then return end
            loaded = {}
            for line in f:lines() do
                local _, _, k, sx, sy = string.find(line, "^%s*([^=%s]+)%s*=%s*([%-%d%.]+)%s*,%s*([%-%d%.]+)%s*$")
                if k and sx and sy then
                    local _, _, sw, sh = string.find(k, ":(%d+)x(%d+)$")
                    local nx, ny = tonumber(sx), tonumber(sy)
                    local kw, kh = tonumber(sw), tonumber(sh)
                    if nx and ny and kw and kh and nx > 0 and nx < kw and ny > 0 and ny < kh then
                        loaded[k] = { x = nx, y = ny }
                    end
                end
            end
            f:close()
        end)
        if loaded then
            ModQBang._npcDich = loaded
        end
    end
    return ModQBang._npcDich and ModQBang._npcDich[key] or nil
end

function ModQBang._LuuNpcDich(P, qId, mw, mh, nx, ny)
    local ix = tonumber(nx)
    local iy = tonumber(ny)
    local w = tonumber(mw)
    local h = tonumber(mh)
    if not (ix and iy and w and h) then return end
    ix = math.floor(ix + 0.5)
    iy = math.floor(iy + 0.5)
    if ix <= 0 or ix >= w or iy <= 0 or iy >= h then return end
    local cur = ModQBang._DocNpcDich(P, qId, w, h)
    if cur and U().Dist(cur.x, cur.y, ix, iy) <= 3 then return end
    local key = tostring(qId) .. ":" .. tostring(w) .. "x" .. tostring(h)
    ModQBang._npcDich = ModQBang._npcDich or {}
    ModQBang._npcDich[key] = { x = ix, y = iy }
    local path = ModQBang._NpcDichPath()
    if not path then return end
    local nl = string.char(10)
    local newLine = key .. "=" .. tostring(ix) .. "," .. tostring(iy)
    pcall(function()
        local lines = {}
        local replaced = false
        local rf = io.open(path, "r")
        if rf then
            for line in rf:lines() do
                local _, _, k = string.find(line, "^%s*([^=%s]+)%s*=")
                if k == key then
                    if not replaced then
                        table.insert(lines, newLine)
                        replaced = true
                    end
                elseif line ~= "" then
                    table.insert(lines, line)
                end
            end
            rf:close()
        end
        if not replaced then
            table.insert(lines, newLine)
        end
        local wf = io.open(path, "w")
        if not wf then return end
        for _, ln in ipairs(lines) do
            wf:write(ln .. nl)
        end
        wf:close()
    end)
end

function ModQBang._AdvanceHoTongIdx(P, idxKey, dirKey, nPts, turnsKey)
    if nPts <= 1 then P[idxKey] = 1 return end
    if dirKey then
        local dir = P[dirKey] or 1
        local nxt = (P[idxKey] or 1) + dir
        if nxt > nPts then
            dir = -1
            nxt = nPts - 1
            if turnsKey then P[turnsKey] = (P[turnsKey] or 0) + 1 end
        elseif nxt < 1 then
            dir = 1
            nxt = 2
            if turnsKey then P[turnsKey] = (P[turnsKey] or 0) + 1 end
        end
        P[dirKey] = dir
        P[idxKey] = nxt
    else
        P[idxKey] = (P[idxKey] or 1) + 1
        if P[idxKey] > nPts then P[idxKey] = 1 end
    end
end

function ModQBang._StepHoTongPatrol(P, pts, idxKey, atKey, stuckKey, px, py, scene, nowMs, timeoutMs, dirKey, useMoveMT, turnsKey)
    local nPts = table.getn(pts)
    if nPts == 0 then return end
    if (P[idxKey] or 1) > nPts then P[idxKey] = 1 end
    local pt = pts[P[idxKey]]
    local mvStuck = (GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.stuckCount) or 0
    local advanceWhy = nil
    if U().Dist(px, py, pt.x, pt.y) <= 4 then
        advanceWhy = "toi_diem"
    elseif P[atKey] and nowMs >= P[atKey] and (nowMs - P[atKey]) >= (timeoutMs or 20000) then
        advanceWhy = "qua_gio"
    elseif mvStuck >= 2 then
        advanceWhy = "ket_2_lan"
    end
    if advanceWhy then
        if advanceWhy == "ket_2_lan" then
            Log("Q bang: hộ tống 600009 - bỏ điểm (" .. tostring(pt.x) .. "," .. tostring(pt.y) .. ") kẹt 2 lần, sang điểm kế")
            if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
            elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
        end
        ModQBang._AdvanceHoTongIdx(P, idxKey, dirKey, nPts, turnsKey)
        P[atKey] = nowMs
        P[stuckKey] = 0
        pt = pts[P[idxKey]]
    end
    local ms
    if useMoveMT then
        _, ms = ModQBang._MoveMT(P, pt.x, pt.y, scene, nowMs, 3)
    else
        _, ms = GAutoAdapter.MoveTo(pt.x, pt.y, scene, nowMs, 3)
    end
    local mvStuck2 = (GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.stuckCount) or 0
    if ms == "KET_CUNG" or ms == "KET_HAN" or ms == "STUCK" then
        P[stuckKey] = (P[stuckKey] or 0) + 1
    end
    if (P[stuckKey] or 0) >= 2 or mvStuck2 >= 2 then
        Log("Q bang: hộ tống 600009 - bỏ điểm (" .. tostring(pt.x) .. "," .. tostring(pt.y) .. ") kẹt 2 lần, sang điểm kế")
        ModQBang._AdvanceHoTongIdx(P, idxKey, dirKey, nPts, turnsKey)
        P[atKey] = nowMs
        P[stuckKey] = 0
        if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
        elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
    end
end

function ModQBang._StepHoTong600009(P, m, scene, nowMs)
    local st = ModQBang.State
    local memoStr = (m and m.memo) or ""
    local ht = ModQBang._EnsureHtState(scene, memoStr)
    if not P.htParsed then
        P.htParsed = true
        P.htPetName, P.htDestName = ModQBang._ParseHoTongMemo(memoStr)
        P.htSkip = {}
        if P.htPetName ~= "" then P.htSkip[P.htPetName] = true end
        if P.htDestName ~= "" then P.htSkip[P.htDestName] = true end
        Log("Q bang: hộ tống 600009 - thú=", tostring(P.htPetName) .. U().ToGame(" | đích=") .. tostring(P.htDestName))
    end
    local petName = (st.htTen and st.htTen.thu and st.htTen.thu ~= "") and st.htTen.thu or (P.htPetName or "")
    local petNoSp = ModQBang._NoSpace(petName)
    local htNpc = nil
    local npcs = ListNpcs()
    local px, py = U().GetPos()
    if ht.sid then
        for _, n in ipairs(npcs) do
            if n.sid == ht.sid then htNpc = n break end
        end
    end
    if not htNpc and petNoSp ~= "" then
        local bd = 9999
        for _, n in ipairs(npcs) do
            if n.name == petName or string.find(ModQBang._NoSpace(n.name), petNoSp, 1, true) then
                local d = U().Dist(px, py, n.x, n.y)
                if d < bd then bd = d htNpc = n end
            end
        end
    end
    local isMT = ModQBang._IsMucTruong(P)
    if htNpc then
        -- 2.3 (1): cập nhật chỗ thấy cuối, xoá mốc mất dấu và giai đoạn thoát
        ht.sid = htNpc.sid
        ht.lastPos = { x = htNpc.x, y = htNpc.y }
        ht.lastSeenAt = nowMs
        ht.lostAt = nil
        ht.goLastSince = nil
        ht.goLastStuck = 0
        ht.goLastDone = false
        ht.turns = 0
        ht.thoat = nil
        ht.fightAt = nil
        ht.pi = nil
        ht.dir = nil
        ht.curStuck = 0
        if htNpc.name and htNpc.name ~= "" then P.htSkip[htNpc.name] = true end
        -- Log toạ độ + máu thú (lấy từ ListMobs theo sid, không có thì ?) khi đổi > 2 ô hoặc máu đổi, tối đa 1 dòng / 5 s
        local htHp = "?"
        local mobsAll = ListMobs()
        if mobsAll then
            for _, mb in ipairs(mobsAll) do
                if mb.sid == htNpc.sid and mb.hp ~= nil then
                    htHp = tostring(mb.hp)
                    break
                end
            end
        end
        local movedLog = (ht.logX == nil) or (U().Dist(htNpc.x, htNpc.y, ht.logX, ht.logY) > 2) or (ht.logHp ~= htHp)
        if movedLog and (not ht.logAt or nowMs < ht.logAt or (nowMs - ht.logAt) >= 5000) then
            ht.logAt = nowMs
            ht.logX = htNpc.x
            ht.logY = htNpc.y
            ht.logHp = htHp
            Log(string.format("Q bang: hộ tống 600009 - thú (%d,%d) hp=%s sid=%s tên=",
                math.floor(htNpc.x + 0.5), math.floor(htNpc.y + 0.5), htHp, tostring(htNpc.sid)),
                tostring(htNpc.name or ""))
        end
        local tx, ty = htNpc.x, htNpc.y
        if isMT then
            tx, ty = ModQBang._PushFromCong(htNpc.x, htNpc.y)
        end
        local distTarget = U().Dist(px, py, tx, ty)
        local clickReady = (not ht.clickAt) or (nowMs < ht.clickAt) or ((nowMs - ht.clickAt) >= 2000)
        -- 2.3 (2): cách thú > 2 ô -> LUÔN chạy theo kể cả có quái; >= 2s từ lần bấm trước thì bấm thú
        if distTarget > 2 then
            KL3DUI.SetAutoTrain(false)
            if isMT then
                ModQBang._MoveMT(P, htNpc.x, htNpc.y, scene, nowMs, 1)
            else
                GAutoAdapter.MoveTo(htNpc.x, htNpc.y, scene, nowMs, 1)
            end
            if clickReady then
                if U().NpcDialogOpen() then U().NpcClose() end
                if Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(htNpc.sid) end) end
                if U().NpcDialogOpen() then U().NpcClose() end
                ht.clickAt = nowMs
                ht.clicks = (ht.clicks or 0) + 1
                if ht.clicks == 1 or math.mod(ht.clicks, 10) == 0 then
                    Log("Q bang: hộ tống 600009 - bấm thú lần " .. tostring(ht.clicks) .. " sid=" .. tostring(htNpc.sid) .. " tên=", tostring(htNpc.name or ""))
                end
            elseif U().NpcDialogOpen() then
                U().NpcClose()
            end
            return "PB_HT_THEO_THU"
        end
        -- 2.3 (3): cách <= 2 ô và có quái quanh tâm đánh trong fRad hoặc cách mình <= min(5, fRad) -> Fight quanh (tx, ty) rad = fRad (R10/R12)
        local fRad = isMT and ModQBang._FightRadMT(tx, ty, 8) or 8
        local meRad = (fRad < 5) and fRad or 5
        local mobNear = PbMobsNear(tx, ty, fRad, nowMs) + PbMobsNear(px, py, meRad, nowMs)
        if mobNear > 0 then
            return Fight({ x = tx, y = ty, scene = scene, rad = fRad, pb = true }, nowMs)
        end
        -- 2.3 (4): cách <= 2 ô, không có quái -> bấm thú mỗi 2 s (PB_HT_BAM_THU), giữa hai lần PB_HT_CHO_THU
        KL3DUI.SetAutoTrain(false)
        if clickReady then
            if U().NpcDialogOpen() then U().NpcClose() end
            if Player and Player.TalkToNpc then pcall(function() Player:TalkToNpc(htNpc.sid) end) end
            if U().NpcDialogOpen() then U().NpcClose() end
            ht.clickAt = nowMs
            ht.clicks = (ht.clicks or 0) + 1
            if ht.clicks == 1 or math.mod(ht.clicks, 10) == 0 then
                Log("Q bang: hộ tống 600009 - bấm thú lần " .. tostring(ht.clicks) .. " sid=" .. tostring(htNpc.sid) .. " tên=", tostring(htNpc.name or ""))
            end
            return "PB_HT_BAM_THU"
        end
        if U().NpcDialogOpen() then U().NpcClose() end
        return "PB_HT_CHO_THU"
    end
    -- Mất dấu thú:
    if not ht.lostAt or nowMs < ht.lostAt then ht.lostAt = nowMs end
    if isMT then
        if ht.thoat then
            return ModQBang._StepThoatCongMT(P, m, scene, nowMs, ht.thoat.reason or "MAT_THU")
        end
        if ModQBang._HasLostPetDialog() then
            U().NpcClose()
            return ModQBang._StepThoatCongMT(P, m, scene, nowMs, "HOP_THOAI_DICH")
        end
        if (ht.turns or 0) >= 2 then
            return ModQBang._StepThoatCongMT(P, m, scene, nowMs, "DU_2_LUOT")
        end
        if (nowMs - ht.lostAt) >= 360000 then
            return ModQBang._StepThoatCongMT(P, m, scene, nowMs, "QUA_6_PHUT")
        end
    else
        if ht.thoat or (nowMs - ht.lostAt) >= 360000 then
            return ModQBang._StepThoatKhacMT(P, m, scene, nowMs)
        end
    end
    -- Chỗ thấy cuối trước (trong 3 ô, tối đa 15 s hoặc kẹt 2 lần)
    if ht.lastPos and not ht.goLastDone then
        if U().Dist(px, py, ht.lastPos.x, ht.lastPos.y) <= 3 then
            ht.goLastDone = true
        else
            if not ht.goLastSince or nowMs < ht.goLastSince then ht.goLastSince = nowMs end
            local mvStuck = (GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.stuckCount) or 0
            if (nowMs - ht.goLastSince) >= 15000 or (ht.goLastStuck or 0) >= 2 or mvStuck >= 2 then
                ht.goLastDone = true
                if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
                elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
            else
                KL3DUI.SetAutoTrain(false)
                local ms
                if isMT then
                    _, ms = ModQBang._MoveMT(P, ht.lastPos.x, ht.lastPos.y, scene, nowMs, 2)
                else
                    _, ms = GAutoAdapter.MoveTo(ht.lastPos.x, ht.lastPos.y, scene, nowMs, 2)
                end
                if ms == "KET_CUNG" or ms == "KET_HAN" or ms == "STUCK" then
                    ht.goLastStuck = (ht.goLastStuck or 0) + 1
                end
                return "PB_HT_TIM_THU"
            end
        end
    end
    -- 17 điểm (map 128x128) hoặc 5 điểm (map khác), bắt đầu từ điểm gần nhất
    local htPts = isMT and ModQBang.MUC_TRUONG.duong or ModQBang._ScalePatrolPts(ModQBang.PB_POINT.KhuyechTruong.pts, P.mapW, P.mapH)
    if not ht.pi then
        local bd = 99999
        ht.pi = 1
        for i = 1, table.getn(htPts) do
            local d = U().Dist(px, py, htPts[i].x, htPts[i].y)
            if d < bd then bd = d ht.pi = i end
        end
        ht.dir = isMT and 1 or nil
        ht.ptAt = nowMs
        ht.curStuck = 0
    end
    -- Trên đường 17 điểm có quái cách mình <= 8 ô thì đánh (như iAuto), tối đa 20 s một chỗ
    if isMT and PbMobsNear(px, py, 8, nowMs) > 0 then
        if not ht.fightAt or nowMs < ht.fightAt or U().Dist(px, py, ht.fightX or px, ht.fightY or py) > 5 then
            ht.fightAt = nowMs
            ht.fightX = px
            ht.fightY = py
        end
        if (nowMs - ht.fightAt) < 20000 then
            local fx, fy = ModQBang._PushFromCong(px, py)
            local fRad = ModQBang._FightRadMT(fx, fy, 8)
            Fight({ x = fx, y = fy, scene = scene, rad = fRad, pb = true }, nowMs)
            return "PB_HT_TIM_THU"
        end
    else
        ht.fightAt = nil
    end
    KL3DUI.SetAutoTrain(false)
    if isMT then
        ModQBang._StepHoTongPatrol(ht, htPts, "pi", "ptAt", "curStuck", px, py, scene, nowMs, 40000, "dir", true, "turns")
    else
        ModQBang._StepHoTongPatrol(ht, htPts, "pi", "ptAt", "curStuck", px, py, scene, nowMs, 20000)
    end
    return "PB_HT_TIM_THU"
end

-- QB-15d / D+: log chẩn đoán mỗi 10 s trong phó bản KT và kiểm tra đứng yên 3 phút (KT_DUNG_YEN)
function ModQBang._KtDiagAndStuck(P, st, scene, nowMs, escortNpc, rescueQ)
    local px, py = U().GetPos()
    -- Đang đánh (mục tiêu mất máu trong 5 s gần nhất) thì reset bộ đếm đứng yên
    local fighting = st.lastHpAt and nowMs >= st.lastHpAt and (nowMs - st.lastHpAt) < 5000
    if fighting or not P.ktStillPos or U().Dist(px, py, P.ktStillPos.x, P.ktStillPos.y) > 1 then
        P.ktStillPos = { x = px, y = py }
        P.ktStillSince = nowMs
    elseif not P.ktStillSince or nowMs < P.ktStillSince then
        P.ktStillSince = nowMs
    end
    if not P.ktDiagAt or nowMs < P.ktDiagAt or (nowMs - P.ktDiagAt) >= 10000 then
        P.ktDiagAt = nowMs
        local m15 = PbMobsNear(px, py, 15, nowMs)
        local m30 = PbMobsNear(px, py, 30, nowMs)
        local m60 = PbMobsNear(px, py, 60, nowMs)
        local stTag = (rescueQ and P.detuTalkAt and "HO_TONG")
            or (rescueQ and P.detuAskAt and "CHO_HOP_DETU")
            or (escortNpc and "CO_DETU" or "TUAN_TRA")
        local stillSec = math.floor(((nowMs - (P.ktStillSince or nowMs)) / 1000) + 0.5)
        Log(string.format("Q bang: KT chan doan [%s] pos=(%.0f,%.0f) cua=(%.0f,%.0f) quai 15/30/60=%d/%d/%d detu=%s scale=%s map=%sx%s dung_yen=%ds",
            stTag, px, py, P.x or 0, P.y or 0, m15, m30, m60,
            escortNpc and "co" or "khong", tostring(U().SceneScale(scene)),
            tostring(P.mapW or "?"), tostring(P.mapH or "?"), stillSec))
    end
    if P.ktStillSince and nowMs >= P.ktStillSince and (nowMs - P.ktStillSince) >= 180000 then
        return true
    end
    return false
end

-- QB-16: quét tìm quái sót trong phó bản đánh quái (nhánh "2 bên" và nhánh không có điểm, trừ KT và hộ tống 600009)
function ModQBang._IsSweepSkipped(P, n)
    if not (P and P.sweepSkip and n and n.sid) then return false end
    local savedHp = P.sweepSkip[n.sid]
    if savedHp == nil then return false end
    local curHp = (n.hp ~= nil) and tonumber(n.hp) or -1
    if savedHp >= 0 and curHp >= 0 and curHp < savedHp then
        P.sweepSkip[n.sid] = nil
        return false
    end
    return true
end

function ModQBang._PbMobStatsNear(P, tx, ty, rad, px, py, meRad, nowMs)
    local skip = BuildMobSkipSet()
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local cnt, hpSum, allHpOk = 0, 0, true
    local sids = {}
    local mobList = GetMobList()
    for _, n in ipairs(mobList) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) and not ModQBang._IsSweepSkipped(P, n) then
            local isDetu = (detuKey ~= "" and string.find(U().GL(n.name), detuKey, 1, true) ~= nil)
            if not skip[n.name] and not isDetu then
                if U().Dist(tx, ty, n.x, n.y) <= rad or U().Dist(px, py, n.x, n.y) <= meRad then
                    cnt = cnt + 1
                    local hp = (n.hp ~= nil) and tonumber(n.hp) or -1
                    if hp < 0 then
                        allHpOk = false
                    else
                        hpSum = hpSum + hp
                    end
                    if n.sid then sids[n.sid] = hp end
                end
            end
        end
    end
    return cnt, hpSum, allHpOk, sids
end

function ModQBang._StartPbSweep(P, nowMs, reason)
    local mw = (tonumber(P.mapW) and tonumber(P.mapW) > 16) and tonumber(P.mapW) or 64
    local mh = (tonumber(P.mapH) and tonumber(P.mapH) > 16) and tonumber(P.mapH) or 64
    local maxX = mw - 8
    local maxY = mh - 8
    local pts = {}
    local gx = 8
    while gx <= maxX do
        local gy = 8
        while gy <= maxY do
            table.insert(pts, { x = gx, y = gy, done = false })
            gy = gy + 12
        end
        gx = gx + 12
    end
    P.sweepSkip = P.sweepSkip or {}
    P.sweep = {
        pts = pts,
        curIdx = nil,
        ptSince = nil,
        tgtSid = nil,
        tgtSince = nil,
        tgtHp = nil,
        tgtLoggedSid = nil,
    }
    P.noMobSince = nil
    P.hpStallSince = nil
    P.hpStallSum = nil
    P.hpStallCnt = nil
    local why = reason or "20s không có quái"
    Log("Q bang: phó bản - " .. why .. ", bắt đầu quét tìm quái sót (map " .. tostring(mw) .. "x" .. tostring(mh) .. ", " .. tostring(table.getn(pts)) .. " điểm)")
end

function ModQBang._FindSweepMob(P, px, py, maxRad, nowMs)
    local skip = BuildMobSkipSet()
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local best, bd = nil, maxRad and (tonumber(maxRad) + 0.001) or 1e9
    local mobList = GetMobList()
    for _, n in ipairs(mobList) do
        if not IsMobDead(n) and not IsBadSid(n.sid, nowMs) and not ModQBang._IsSweepSkipped(P, n) then
            local isDetu = (detuKey ~= "" and string.find(U().GL(n.name), detuKey, 1, true) ~= nil)
            if not skip[n.name] and not isDetu then
                local d = U().Dist(px, py, n.x, n.y)
                if d < bd then bd = d best = n end
            end
        end
    end
    return best
end

function ModQBang._StepPbSweep(P, scene, nowMs)
    local S = P.sweep
    if not S then return nil end
    local px, py = U().GetPos()
    local mob = ModQBang._FindSweepMob(P, px, py, nil, nowMs)
    while mob do
        if S.tgtSid ~= mob.sid then
            S.tgtSid = mob.sid
            S.tgtSince = nowMs
            S.tgtHp = (mob.hp ~= nil) and tonumber(mob.hp) or -1
            if S.tgtLoggedSid ~= mob.sid then
                S.tgtLoggedSid = mob.sid
                Log("Q bang: phó bản quét - thấy quái sót ", tostring(mob.name or "") .. " (" .. math.floor(mob.x or 0) .. "," .. math.floor(mob.y or 0) .. ")")
            end
            break
        end
        local curHp = (mob.hp ~= nil) and tonumber(mob.hp) or -1
        if curHp >= 0 and S.tgtHp and S.tgtHp >= 0 and curHp < S.tgtHp then
            S.tgtHp = curHp
            S.tgtSince = nowMs
            break
        end
        if not S.tgtSince or nowMs < S.tgtSince then
            S.tgtSince = nowMs
            break
        end
        if (nowMs - S.tgtSince) >= 25000 then
            if not mob.sid then break end
            P.sweepSkip = P.sweepSkip or {}
            P.sweepSkip[mob.sid] = curHp
            S.tgtSid = nil
            S.tgtSince = nil
            S.tgtHp = nil
            Log("Q bang: phó bản quét - bỏ qua mục tiêu (quá 25s không tới/không mất máu): ", tostring(mob.name or ""))
            mob = ModQBang._FindSweepMob(P, px, py, nil, nowMs)
        else
            break
        end
    end
    if mob then
        S.ptSince = nil
        local oldBk = C.BanKinh
        C.BanKinh = 15
        local okf, r = pcall(Fight, { x = mob.x, y = mob.y, scene = scene, rad = 15, pb = true }, nowMs)
        C.BanKinh = oldBk
        if not okf then return "PB_LOI_" .. tostring(r) end
        return r
    end
    S.tgtSid = nil
    S.tgtSince = nil
    S.tgtHp = nil
    if S.curIdx then
        local pt = S.pts[S.curIdx]
        if U().Dist(px, py, pt.x, pt.y) <= 5 then
            pt.done = true
            S.curIdx = nil
            S.ptSince = nil
        else
            local stuckCnt = (GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.stuckCount) or 0
            if not S.ptSince or nowMs < S.ptSince then S.ptSince = nowMs end
            if stuckCnt >= 3 or (nowMs - S.ptSince) >= 15000 then
                pt.done = true
                S.curIdx = nil
                S.ptSince = nil
                if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
                elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
            end
        end
    end
    while not S.curIdx do
        local bestI, bd = nil, 1e9
        for i, p in ipairs(S.pts) do
            if not p.done then
                local d = U().Dist(px, py, p.x, p.y)
                if d < bd then bd = d bestI = i end
            end
        end
        if not bestI then
            P.sweep = nil
            P.noMobSince = nil
            P.hpStallSince = nil
            P.hpStallSum = nil
            P.hpStallCnt = nil
            P.atPt = nil
            P.idleSince = nil
            P.goSince = nil
            Log("Q bang: phó bản - quét xong toàn bộ lưới, về tuần tra cũ")
            return nil
        end
        if bd <= 5 then
            S.pts[bestI].done = true
        else
            S.curIdx = bestI
            S.ptSince = nowMs
        end
    end
    local pt = S.pts[S.curIdx]
    KL3DUI.SetAutoTrain(false)
    GAutoAdapter.MoveTo(pt.x, pt.y, scene, nowMs, 3)
    return "PB_QUET_DI"
end

-- FIX-22.R1: kiểm tra sid đã gỡ badSid quá 12 lần không giảm máu (coi như không đánh được)
function ModQBang._BadExhausted(P, sid)
    if not (P and P.badUnlockN and sid) then return false end
    return (P.badUnlockN[sid] or 0) > 12
end

-- FIX-22.R2: tìm quái P.badFocusSid nếu còn sống, chưa exhausted và trong 15 ô quanh đệ tử; ngược lại xoá
function ModQBang._GetBadFocusMob(P, escortNpc)
    if not (P and P.badFocusSid) then return nil end
    if not escortNpc or ModQBang._BadExhausted(P, P.badFocusSid) then
        P.badFocusSid = nil
        return nil
    end
    for _, n in ipairs(GetMobList()) do
        if n.sid == P.badFocusSid then
            if IsMobDead(n) or ModQBang._IsSweepSkipped(P, n) or U().Dist(escortNpc.x, escortNpc.y, n.x, n.y) > 15 then
                P.badFocusSid = nil
                return nil
            end
            return n
        end
    end
    P.badFocusSid = nil
    return nil
end

-- FIX-22.8: tìm quái sống gần nhất đang bị badSid (bỏ pet mình, đệ tử, _IsSweepSkipped, đã exhausted)
function ModQBang._LiveBadNear(x, y, r, nowMs)
    local skip = BuildMobSkipSet()
    local pb = ModQBang.State.pb
    local detuKey = U().GL(U().ToGame("đệ tử"))
    local best, bd = nil, (tonumber(r) or 12) + 0.001
    for _, n in ipairs(GetMobList()) do
        if n.sid and not IsMobDead(n) and IsBadSid(n.sid, nowMs) and not ModQBang._IsSweepSkipped(pb, n) and not ModQBang._BadExhausted(pb, n.sid) then
            local isDetu = (detuKey ~= "" and string.find(U().GL(n.name), detuKey, 1, true) ~= nil)
            if not skip[n.name] and not isDetu then
                local d = U().Dist(x, y, n.x, n.y)
                if d < bd then bd = d best = n end
            end
        end
    end
    return best
end

-- FIX-22.8 / R1: gỡ badSid cho sid tối đa 1 lần / 5 s, xoá lastHpSid cũ và giới hạn 12 lần không giảm máu
function ModQBang._TryUnlockBadSid(P, st, mob, nowMs)
    if not (mob and mob.sid and st.badSid) then return false end
    if ModQBang._BadExhausted(P, mob.sid) then return false end
    P.badUnlockAt = P.badUnlockAt or {}
    local lastU = P.badUnlockAt[mob.sid]
    if lastU and nowMs >= lastU and (nowMs - lastU) < 5000 then
        return false
    end
    P.badUnlockN = P.badUnlockN or {}
    P.badUnlockHp = P.badUnlockHp or {}
    local curHp = (mob.hp ~= nil) and tonumber(mob.hp) or -1
    local prevHp = P.badUnlockHp[mob.sid]
    local n = P.badUnlockN[mob.sid] or 0
    if curHp >= 0 and prevHp ~= nil and prevHp >= 0 and curHp < prevHp then
        n = 0
    end
    n = n + 1
    if n > 12 then
        P.badUnlockN[mob.sid] = n
        Log("Q bang: hộ tống - bỏ gỡ badSid (quá 12 lần không giảm máu) sid=" .. tostring(mob.sid) .. " tên=", tostring(mob.name or ""))
        return false
    end
    P.badUnlockN[mob.sid] = n
    P.badUnlockHp[mob.sid] = curHp
    P.badUnlockAt[mob.sid] = nowMs
    st.badSid[mob.sid] = nil
    if st.lastHpSid == mob.sid then
        st.lastHpSid = nil
        st.lastHpVal = nil
        st.lastHpAt = nil
    end
    Log("Q bang: hộ tống - gỡ badSid lần " .. tostring(n) .. "/12 cho quái sống cạnh đệ tử sid=" .. tostring(mob.sid) .. " tên=", tostring(mob.name or ""))
    return true
end

-- FIX-22.8: bỏ phó bản KT và chuyển chữ khác (giống kẹt 15 phút), KHÔNG dừng cả Q bang
function ModQBang._KtBoPhoBan(chu, m, nowMs, why)
    local st = ModQBang.State
    local memo = (m and m.memo) or ""
    Log("Q bang: phó bản Khuếch Trương bỏ phó bản (" .. tostring(why) .. ") - rời phó bản và chuyển chữ khác, memo: ", Clean(memo))
    ModQBang._MarkStuck(chu.id, memo, nowMs)
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    st.lastMemo = nil
    st.lastDone = nil
    st.memoAt = nowMs
    ResetPbFightState()
    st.leaveStuck = chu.id
    return "KET_ROI_PB_" .. tostring(why)
end

function ModQBang._DocMapPb(scene)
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
            for _, cand in ipairs({ 1, 1.66, 2.5, 5, 8 }) do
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
                for _, f in ipairs({ 1.66, 2.5, 5, 8 }) do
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
    return w, h, scalePicked
end

local function InstanceFight(chu, nowMs, m)
    local st = ModQBang.State
    if KL3DUI then KL3DUI._qbNoLootUntil = (tonumber(nowMs) or 0) + 3000 end
    local scene = U().GetScene()
    if not st.pb or st.pb.scene ~= scene then
        -- 08/12: ID phó bản đổi theo lần vào => hệ số toạ độ không bám ID.
        -- Công địa đã có trong KL3DUI.SCALE_BY_NAME (= 5); phó bản khác (VD Thị tập) để khối đoán theo GetSceneSize bên dưới tự chọn 1 / 1.66 / 5 / 8.
        local w, h = ModQBang._DocMapPb(scene)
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
    -- QB-15b / B+: Phát Triển 600009 Hộ tống con thú trong phó bản (chạy theo + bấm con thú, không về điểm vào)
    local isPhatTrienHT = (chu and chu.id == "PhatTrien") and m and (m.sub == "HO_TONG" or m.id == 600009 or StartsAny(U().GL(Clean(m.memo or "")), { "hộ tống" }))
    if isPhatTrienHT then
        local rHT = ModQBang._StepHoTong600009(P, m, scene, nowMs)
        gc.RideDist = oldRide
        return rHT
    end
    -- QB-22 (2.7a): Phát Triển không phải hộ tống: 5 s liền không có quái trong 15 ô thì nói NPC gần nhất trong 20 ô
    -- (lấy từ ListNpcs, bỏ pet, mỗi sid cách >= 30 s), bấm hết các dòng rồi đóng.
    -- Ghi chú: đệ tử Khuếch Trương (600025/600026) đã có đầy đủ trong khối isKT phía dưới.
    if chu and chu.id == "PhatTrien" then
        if U().NpcDialogOpen() then
            for _, o in ipairs(Options()) do
                if SafeOpt(o) and not HasAny(U().GL(o.text), ModQBang.PB_EXIT_KEYS) then
                    ClickO(o)
                end
            end
            U().NpcClose()
            gc.RideDist = oldRide
            return "PB_BAM_HET"
        end
        local pxPt, pyPt = U().GetPos()
        if PbMobsNear(pxPt, pyPt, 15, nowMs) > 0 then
            P.ptNoMobSince = nil
        else
            if not P.ptNoMobSince or nowMs < P.ptNoMobSince then P.ptNoMobSince = nowMs end
            if (nowMs - P.ptNoMobSince) >= 5000 then
                local pets = (U().MyPetNames and U().MyPetNames()) or {}
                P.ptTalked = P.ptTalked or {}
                local bestNpc, bdNpc = nil, 20.001
                for _, n in ipairs(ListNpcs()) do
                    if not pets[n.name] then
                        local lt = n.sid and P.ptTalked[n.sid] or nil
                        local cdOk = (not lt) or (nowMs < lt) or ((nowMs - lt) >= 30000)
                        if cdOk then
                            local d = U().Dist(pxPt, pyPt, n.x, n.y)
                            if d < bdNpc then bdNpc = d bestNpc = n end
                        end
                    end
                end
                if bestNpc then
                    KL3DUI.SetAutoTrain(false)
                    if bestNpc.sid then P.ptTalked[bestNpc.sid] = nowMs end
                    U().NpcTalk(bestNpc, nowMs, "qb_pt_pb")
                    gc.RideDist = oldRide
                    return "PB_NOI_NPC"
                end
            end
        end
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
                P.ntdCfg = { rad = baseCfg.rad, pts = ModQBang._ScalePatrolPts(baseCfg.pts, P.mapW, P.mapH) }
                local snRaw = (ktSceneName and ktSceneName ~= "") and ktSceneName or "?"
                Log("Q bang: phó bản Khuếch Trương - ", snRaw .. U().ToGame(": sau 60s chưa thấy đệ tử, chuyển sang tuần tra 5 điểm tìm đệ tử"))
            end
            wantCfg = P.ntdPatrol and P.ntdCfg or nil
        else
            -- QB-15d: scale điểm tuần tra KT theo kích thước map cho mọi phó bản KT (hệ số = 1 khi 64x64)
            if not P.ktScaledCfg then
                local baseCfg = ModQBang.PB_POINT.KhuyechTruong
                P.ktScaledCfg = { rad = baseCfg.rad, pts = ModQBang._ScalePatrolPts(baseCfg.pts, P.mapW, P.mapH) }
            end
            wantCfg = P.ktScaledCfg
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
        P.noMobSince = nil
        P.hpStallSince = nil
        P.hpStallSum = nil
        P.hpStallCnt = nil
        P.sweep = nil
        P.boLienTiep = 0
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
    local rescueQ = isKT and m and (m.sub == "CUU_GIA_QUYEN" or m.id == 600026 or HasAny(U().GL(m.memo or ""), { "cứu viện" }))
    local escortNpc = nil
    local liveDetu = false
    if isKT then
        if U().NpcDialogOpen() then
            if rescueQ then
                local opts = Options()
                if table.getn(opts) == 0 then
                    if not P.detuEmptyAt or nowMs < P.detuEmptyAt then
                        P.detuEmptyAt = nowMs
                    end
                    if (nowMs - P.detuEmptyAt) < 2000 then
                        gc.RideDist = oldRide
                        return "PB_DETU_CHO_DONG"
                    end
                end
                P.detuEmptyAt = nil
                local pick = nil
                for _, o in ipairs(opts) do
                    if tonumber(o.script) == 600026 and tonumber(o.opt) == 2 then pick = o break end
                end
                if not pick then
                    for _, o in ipairs(opts) do
                        if tonumber(o.script) == 600026 and Kind(o) == 10 then pick = o break end
                    end
                end
                if pick then
                    ClickO(pick)
                    U().NpcClose()
                    P.detuTalkAt = nowMs
                    P.detuEscorted = true
                    P.detuAskAt = nil
                    P.detuRetryAfter = nil
                    local refPos = P.detuSeen and { x = P.detuSeen.x, y = P.detuSeen.y } or nil
                    P.detuStartPos = refPos
                    P.detuLastMovePos = refPos
                    P.detuMoved = false
                    P.detuStopSince = nowMs
                    Log("Q bang: phó bản Khuếch Trương - bấm dòng hộ tống (" .. tostring(pick.script) .. "/" .. tostring(pick.opt) .. "), bắt đầu hộ tống đệ tử ra cửa")
                    gc.RideDist = oldRide
                    return "PB_DETU_BAM"
                else
                    LogOptions("KT 600026 hộp thoại không có dòng 600026/2")
                    U().NpcClose()
                    P.detuAskAt = nil
                    st.detuAt = nil
                    P.detuRetryAfter = nowMs + 2000
                    P.detuRetry = (P.detuRetry or 0) + 1
                    gc.RideDist = oldRide
                    if P.detuRetry > 10 then return ModQBang._KtBoPhoBan(chu, m, nowMs, "KT_DE_TU_KHONG_CHAY") end
                    return "PB_DETU_SAI_DONG"
                end
            else
                if not ClickKind(10) then ClickAll() end
                U().NpcClose()
                gc.RideDist = oldRide
                return "PB_DETU_BAM"
            end
        end
        P.detuEmptyAt = nil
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
            P.detuLostAt = nil
            P.detuLostLogged = nil
        elseif P.detuSeen then
            -- FIX-22.8: chỉ in log "không thấy đệ tử" khi mất dấu liên tục > 5 s
            if rescueQ and P.detuTalkAt then
                if not P.detuLostAt or nowMs < P.detuLostAt then P.detuLostAt = nowMs end
                if P.detuWasLive and not P.detuLostLogged and (nowMs - P.detuLostAt) > 5000 then
                    P.detuWasLive = false
                    P.detuLostLogged = true
                    LogNpcsNear("hộ tống - không thấy đệ tử", math.floor((P.detuSeen.x or 0) + 0.5), math.floor((P.detuSeen.y or 0) + 0.5), 30)
                end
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
                P.detuLostAt = nil
                P.detuLostLogged = nil
                Log("Q bang: phó bản Khuếch Trương - mất dấu đệ tử, tuần tra tiếp")
            end
        end
        -- QB-15d / D+: log chẩn đoán mỗi 10 s + rời phó bản KT_DUNG_YEN nếu 3 phút không đổi vị trí và không đánh
        if ModQBang._KtDiagAndStuck(P, st, scene, nowMs, escortNpc, rescueQ) then
            gc.RideDist = oldRide
            return ModQBang._KtBoPhoBan(chu, m, nowMs, "KT_DUNG_YEN")
        end
        if rescueQ and P.detuTalkAt then
            local mobNearHT = escortNpc and PbMobsNear(escortNpc.x, escortNpc.y, 12, nowMs) or 0
            -- FIX-22.8 / R2: quái sống nằm trong badSid cạnh đệ tử -> gỡ badSid hoặc giữ đánh nếu chưa exhausted
            local badMobHT = nil
            if escortNpc and mobNearHT == 0 then
                local cand = ModQBang._LiveBadNear(escortNpc.x, escortNpc.y, 12, nowMs)
                if cand and not ModQBang._BadExhausted(P, cand.sid) then
                    if ModQBang._TryUnlockBadSid(P, st, cand, nowMs) then
                        P.badFocusSid = cand.sid
                        mobNearHT = 1
                        badMobHT = cand
                    elseif not ModQBang._BadExhausted(P, cand.sid) then
                        P.detuStopSince = nowMs
                        P.badFocusSid = cand.sid
                        mobNearHT = 1
                        badMobHT = cand
                    end
                end
            end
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
            -- QB-15d / D+: kiểm tra đệ tử chưa rời chỗ quá 2 ô sau 8 s, hoặc đã chạy rồi đứng lại > 20 s không có quái => nói lại
            if escortNpc and liveDetu then
                if not P.detuStartPos then P.detuStartPos = { x = escortNpc.x, y = escortNpc.y } end
                if not P.detuMoved then
                    if U().Dist(escortNpc.x, escortNpc.y, P.detuStartPos.x, P.detuStartPos.y) > 2 then
                        P.detuMoved = true
                        P.detuRetry = 0
                        P.detuLastMovePos = { x = escortNpc.x, y = escortNpc.y }
                        P.detuStopSince = nowMs
                    elseif nowMs >= P.detuTalkAt and (nowMs - P.detuTalkAt) >= 8000 and mobNearHT == 0 then
                        P.detuRetry = (P.detuRetry or 0) + 1
                        Log("Q bang: phó bản Khuếch Trương - đệ tử chưa chạy, nói lại lần " .. tostring(P.detuRetry))
                        P.detuTalkAt = nil
                        P.detuAskAt = nil
                        st.detuAt = nil
                        KL3DUI.SetAutoTrain(false)
                        if U().NpcDialogOpen() then U().NpcClose() end
                        gc.RideDist = oldRide
                        if P.detuRetry > 10 then return ModQBang._KtBoPhoBan(chu, m, nowMs, "KT_DE_TU_KHONG_CHAY") end
                        return "PB_DETU_NOI_LAI"
                    end
                else
                    if not P.detuLastMovePos or U().Dist(escortNpc.x, escortNpc.y, P.detuLastMovePos.x, P.detuLastMovePos.y) > 1 then
                        P.detuLastMovePos = { x = escortNpc.x, y = escortNpc.y }
                        P.detuStopSince = nowMs
                    elseif mobNearHT == 0 and P.detuStopSince and nowMs >= P.detuStopSince and (nowMs - P.detuStopSince) > 20000 then
                        P.detuRetry = (P.detuRetry or 0) + 1
                        Log("Q bang: phó bản Khuếch Trương - đệ tử dừng quá 20s không có quái, nói lại lần " .. tostring(P.detuRetry))
                        P.detuTalkAt = nil
                        P.detuAskAt = nil
                        st.detuAt = nil
                        KL3DUI.SetAutoTrain(false)
                        if U().NpcDialogOpen() then U().NpcClose() end
                        gc.RideDist = oldRide
                        if P.detuRetry > 10 then return ModQBang._KtBoPhoBan(chu, m, nowMs, "KT_DE_TU_KHONG_CHAY") end
                        return "PB_DETU_NOI_LAI"
                    end
                end
            end
            if escortNpc then
                -- FIX-22.R2: giữ tâm Fight theo P.badFocusSid nếu còn sống và trong 15 ô quanh đệ tử
                local focusMob = badMobHT or ModQBang._GetBadFocusMob(P, escortNpc)
                if focusMob then
                    local r = Fight({ x = focusMob.x, y = focusMob.y, scene = scene, rad = 10, pb = true }, nowMs)
                    gc.RideDist = oldRide
                    return r
                end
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
            local mobNear = PbMobsNear(escortNpc.x, escortNpc.y, 15, nowMs)
            -- FIX-22.8 / R2: không gọi nói khi còn quái sống trong badSid (chưa exhausted) cạnh đệ tử
            if mobNear == 0 then
                local cand = ModQBang._LiveBadNear(escortNpc.x, escortNpc.y, 12, nowMs)
                if cand and not ModQBang._BadExhausted(P, cand.sid) then
                    local unlocked = ModQBang._TryUnlockBadSid(P, st, cand, nowMs)
                    if unlocked or not ModQBang._BadExhausted(P, cand.sid) then
                        P.badFocusSid = cand.sid
                        local r = Fight({ x = cand.x, y = cand.y, scene = scene, rad = 10, pb = true }, nowMs)
                        gc.RideDist = oldRide
                        return r
                    end
                end
            end
            -- Nếu 600026 vừa gọi nói (detuAskAt) mà quá 4 s không mở hộp => xoá detuAskAt để nói lại
            if rescueQ and P.detuAskAt and nowMs >= P.detuAskAt and (nowMs - P.detuAskAt) >= 4000 then
                P.detuAskAt = nil
                st.detuAt = nil
                P.detuRetry = (P.detuRetry or 0) + 1
                Log("Q bang: phó bản Khuếch Trương - hộp thoại đệ tử không mở, nói lại lần " .. tostring(P.detuRetry))
                if P.detuRetry > 10 then gc.RideDist = oldRide return ModQBang._KtBoPhoBan(chu, m, nowMs, "KT_DE_TU_KHONG_CHAY") end
            end
            local talkCd = rescueQ and 3500 or 10000
            local retryReady = (not P.detuRetryAfter) or nowMs >= P.detuRetryAfter or (P.detuRetryAfter - nowMs) > 10000
            if mobNear == 0 and retryReady and (not st.detuAt or nowMs < st.detuAt or nowMs - st.detuAt >= talkCd) then
                local talkDist = rescueQ and 3 or 4
                if bd > talkDist then
                    KL3DUI.SetAutoTrain(false)
                    local mx, my = escortNpc.x, escortNpc.y
                    if not rescueQ then mx, my = AwayFromDoor(P, escortNpc.x, escortNpc.y, 8) end
                    local _, ms = GAutoAdapter.MoveTo(mx, my, scene, nowMs, 2)
                    gc.RideDist = oldRide
                    if ms == "KET_CUNG" then return "KET_CUNG" end
                    return "PB_DETU_DI"
                end
                if liveDetu then
                    KL3DUI.SetAutoTrain(false)
                    if U().NpcDialogOpen() then U().NpcClose() end
                    st.detuAt = nowMs
                    P.detuRetryAfter = nil
                    local okt, why = U().NpcTalk(escortNpc, nowMs, "qb_detu")
                    if rescueQ then
                        -- FIX-22.8: đệ tử đã được hộ tống mà nói lại trả TU_CHOI => khôi phục trạng thái hộ tống
                        if P.detuEscorted and why == "TU_CHOI" then
                            P.detuTalkAt = nowMs
                            P.detuMoved = true
                            P.detuStopSince = nowMs
                            P.detuLastMovePos = { x = escortNpc.x, y = escortNpc.y }
                            P.detuAskAt = nil
                            Log("Q bang: phó bản Khuếch Trương - đệ tử trả TU_CHOI (vẫn đang hộ tống), khôi phục trạng thái hộ tống.")
                            gc.RideDist = oldRide
                            return "PB_DETU_HOTONG_LAI"
                        end
                        P.detuAskAt = nowMs
                        Log("Q bang: phó bản Khuếch Trương - nói NPC đệ tử (", tostring(escortNpc.name or "") .. ", sid=" .. tostring(escortNpc.sid or "?") .. U().ToGame(") NpcTalk=") .. tostring(okt) .. "/" .. tostring(why))
                    else
                        P.talked = P.talked or {}
                        local talkedOk = okt or (why ~= "CORE_CU" and why ~= "KHONG_THAY_NPC" and why ~= "CHO" and why ~= "ERR")
                        if talkedOk and escortNpc.sid then
                            P.talked[escortNpc.sid] = nowMs
                        end
                        local nTalked = 0
                        for sidKey in pairs(P.talked) do nTalked = nTalked + 1 end
                        Log("Q bang: phó bản Khuếch Trương - nói NPC đệ tử (", tostring(escortNpc.name or "") .. ", sid=" .. tostring(escortNpc.sid or "?") .. U().ToGame(") NpcTalk=") .. tostring(okt) .. "/" .. tostring(why) .. U().ToGame(" - đã nói " .. tostring(nTalked) .. " người"))
                    end
                    gc.RideDist = oldRide
                    return "PB_DETU_NOI"
                end
            end
        elseif not P.noDetuLogged and U().Dist(pxD, pyD, 32, 32) <= 20 then
            P.noDetuLogged = true
            LogNpcsNear("phó bản Khuếch Trương chưa thấy đệ tử", math.floor(pxD), math.floor(pyD), 60)
        end
        -- QB-15d / D+: khi CHƯA hộ tống mà có quái trong 30 ô thì đánh con gần nhất (không bỏ đệ tử khi đang hộ tống)
        if not (rescueQ and P.detuTalkAt) and not escortNpc then
            local nearMob30 = FindNearestMob(pxD, pyD, 30, nil, nowMs)
            if nearMob30 then
                local r = Fight({ x = nearMob30.x, y = nearMob30.y, scene = scene, rad = 15, pb = true }, nowMs)
                gc.RideDist = oldRide
                return r
            end
        end
    end
    if U().NpcDialogOpen() then U().NpcClose() end
    local tx, ty, rad = P.x, P.y, 30
    if isKT then tx, ty = AwayFromDoor(P, P.x, P.y, 10) end
    if escortNpc then
        -- Chưa vào chế độ hộ tống (đang dọn quái quanh đệ tử trước khi nói chuyện): bám sát đệ tử nhưng tránh cửa
        local focusMob = ModQBang._GetBadFocusMob(P, escortNpc)
        if focusMob then
            local r = Fight({ x = focusMob.x, y = focusMob.y, scene = scene, rad = 10, pb = true }, nowMs)
            gc.RideDist = oldRide
            return r
        end
        tx, ty = AwayFromDoor(P, escortNpc.x, escortNpc.y, 8)
        rad = 15
        local r = Fight({ x = tx, y = ty, scene = scene, rad = rad, pb = true }, nowMs)
        gc.RideDist = oldRide
        return r
    end
    local cfg = P.cfg
    local mobCntForStat = nil
    if (not isKT) and P.sweep and not (cfg and P.ph == "wait" and cfg.wait) then
        local rSw = ModQBang._StepPbSweep(P, scene, nowMs)
        if rSw then
            if gc then gc.RideDist = oldRide end
            return rSw
        end
    end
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
            local biDoi = false
            if isKT then
                local ax, ay = AwayFromDoor(P, tx, ty, 8)
                if U().Dist(tx, ty, ax, ay) > 0.01 then
                    biDoi = true
                end
                tx, ty = ax, ay
            end
            if U().Dist(px, py, tx, ty) <= rad then
                P.goSince = nil
                if isKT then P.boLienTiep = 0 end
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
                local stuckHit = (stuckCnt >= 6)
                if isKT and biDoi and stuckCnt >= 2 then
                    local dk = GAutoAdapter and GAutoAdapter._mv and GAutoAdapter._mv.destKey
                    if DestKeyMatches(dk, scene, tx, ty) then
                        stuckHit = true
                    end
                end
                if (nowMs - P.goSince) >= 45000 or stuckHit then
                    local oldx, oldy = tx, ty
                    P.goSince = nil
                    local stopPatrol = false
                    if isKT then
                        P.boLienTiep = (P.boLienTiep or 0) + 1
                        if P.boLienTiep >= 2 * n then
                            stopPatrol = true
                        end
                    end
                    if stopPatrol then
                        Log("Q bang: phó bản Khuếch Trương - bỏ liên tiếp " .. tostring(P.boLienTiep) .. " điểm không tới được, ngừng tuần tra, đánh quanh chỗ vào")
                        if GAutoAdapter and GAutoAdapter.LogLoi then
                            local coreTxt = GAutoAdapter.CoreText and GAutoAdapter.CoreText() or "khong_doc"
                            local scF = (KL3DUI and KL3DUI.SceneScale and KL3DUI.SceneScale(scene)) or 1
                            GAutoAdapter.LogLoi("QB_KET_PB", string.format(
                                "Bo lien tiep %d diem khong toi duoc, ngung tuan tra, map=%d, dung=(%d,%d), Core=%s, he_so=%.2f",
                                tonumber(P.boLienTiep) or 0, tonumber(scene) or -1,
                                math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0),
                                tostring(coreTxt), tonumber(scF) or 1))
                        end
                        P.cfg = nil
                        P.cfgDisabled = true
                        tx, ty, rad = P.x, P.y, 30
                        tx, ty = AwayFromDoor(P, P.x, P.y, 10)
                    elseif n > 1 then
                        P.pi = P.pi + 1
                        if P.pi > n then P.pi = 1 end
                        local nx = cfg.pts[P.pi]
                        Log("Q bang: phó bản - bỏ điểm (" .. oldx .. "," .. oldy .. ") không tới được, sang điểm (" .. nx.x .. "," .. nx.y .. ")")
                        tx, ty = nx.x, nx.y
                    else
                        Log("Q bang: phó bản - bỏ điểm (" .. oldx .. "," .. oldy .. ") không tới được, đánh quanh chỗ vào")
                        if GAutoAdapter and GAutoAdapter.LogLoi then
                            local coreTxt = GAutoAdapter.CoreText and GAutoAdapter.CoreText() or "khong_doc"
                            local scF = (KL3DUI and KL3DUI.SceneScale and KL3DUI.SceneScale(scene)) or 1
                            GAutoAdapter.LogLoi("QB_KET_PB", string.format(
                                "Bo diem duy nhat (%d,%d), map=%d, dung=(%d,%d), Core=%s, he_so=%.2f",
                                math.floor(tonumber(oldx) or 0), math.floor(tonumber(oldy) or 0),
                                tonumber(scene) or -1, math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0),
                                tostring(coreTxt), tonumber(scF) or 1))
                        end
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
    if (not isKT) and (not P.sweep) and not (cfg and P.ph == "wait" and cfg.wait) then
        local pxS, pyS = U().GetPos()
        local cntAll, hpSum, allHpOk, nearSids = ModQBang._PbMobStatsNear(P, tx, ty, rad, pxS, pyS, 15, nowMs)
        if mobCntForStat == nil then mobCntForStat = PbMobsNear(tx, ty, rad, nowMs) end
        if cntAll > 0 then
            P.noMobSince = nil
            if allHpOk and U().Dist(pxS, pyS, tx, ty) <= rad then
                if P.hpStallCnt ~= cntAll or P.hpStallSum ~= hpSum or not P.hpStallSince or nowMs < P.hpStallSince then
                    P.hpStallCnt = cntAll
                    P.hpStallSum = hpSum
                    P.hpStallSince = nowMs
                elseif (nowMs - P.hpStallSince) >= 40000 then
                    P.sweepSkip = P.sweepSkip or {}
                    for sid, hp in pairs(nearSids) do
                        P.sweepSkip[sid] = hp
                    end
                    ModQBang._StartPbSweep(P, nowMs, "40s quái không mất máu")
                    local rSw = ModQBang._StepPbSweep(P, scene, nowMs)
                    if rSw then
                        if gc then gc.RideDist = oldRide end
                        return rSw
                    end
                end
            else
                P.hpStallSince = nil
                P.hpStallSum = nil
                P.hpStallCnt = nil
            end
        else
            P.hpStallSince = nil
            P.hpStallSum = nil
            P.hpStallCnt = nil
            if not P.noMobSince or nowMs < P.noMobSince then P.noMobSince = nowMs end
            if (nowMs - P.noMobSince) >= 20000 then
                ModQBang._StartPbSweep(P, nowMs)
                local rSw = ModQBang._StepPbSweep(P, scene, nowMs)
                if rSw then
                    if gc then gc.RideDist = oldRide end
                    return rSw
                end
            end
        end
    end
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
function ModQBang._NextTimDichMT(P, T, nowMs, px, py)
    local mt = ModQBang.MUC_TRUONG
    T.choAt = nil
    T.mocX = px
    T.mocY = py
    T.mocAt = nowMs
    T.ketN = 0
    T.ketX = nil
    T.ketY = nil
    T.lastTickAt = nowMs
    if T.pha == "thang" then
        if T.idx < table.getn(T.pts) then
            T.idx = T.idx + 1
            local np = T.pts[T.idx]
            Log(string.format("Q bang: hộ tống Mục trường - đổi đích thẳng (%d,%d), đang đứng (%.0f,%.0f)", np.x, np.y, px, py))
            return nil
        end
        local duongPts = {}
        local nDuong = table.getn(mt.duong)
        for i = 1, nDuong do
            duongPts[i] = { x = mt.duong[i].x, y = mt.duong[i].y }
        end
        table.insert(duongPts, { x = mt.dich.x, y = mt.dich.y })
        local bestI, bestD = 1, 99999
        for i = 1, nDuong do
            local d = U().Dist(px, py, duongPts[i].x, duongPts[i].y)
            if d < bestD then bestD = d bestI = i end
        end
        T.pha = "duong"
        T.pts = duongPts
        T.idx = bestI
        T.vong = 1
        Log(string.format("Q bang: hộ tống Mục trường - sang giai đoạn đường vòng 1 từ điểm %d (%d,%d), đang đứng (%.0f,%.0f)",
            bestI, duongPts[bestI].x, duongPts[bestI].y, px, py))
        return nil
    end
    if T.idx < table.getn(T.pts) then
        T.idx = T.idx + 1
        local np = T.pts[T.idx]
        Log(string.format("Q bang: hộ tống Mục trường - vòng %d sang điểm %d (%d,%d), đang đứng (%.0f,%.0f)",
            T.vong, T.idx, np.x, np.y, px, py))
        return nil
    end
    if T.vong < 2 then
        T.vong = 2
        T.idx = 1
        local np = T.pts[1]
        Log(string.format("Q bang: hộ tống Mục trường - sang vòng 2 từ điểm 1 (%d,%d), đang đứng (%.0f,%.0f)",
            np.x, np.y, px, py))
        return nil
    end
    local npcParts = {}
    for _, n in ipairs(ListNpcs()) do
        table.insert(npcParts, string.format("%s(%.0f,%.0f)", tostring(n.name or "?"), tonumber(n.x) or 0, tonumber(n.y) or 0))
    end
    local npcStr = (table.getn(npcParts) > 0) and table.concat(npcParts, ", ") or "khong_co"
    Log("Q bang: hộ tống Mục trường - hết 2 vòng không thấy NPC đích, đang đứng (" .. math.floor(px) .. "," .. math.floor(py) .. ") NPC thấy: ", npcStr)
    P.mtTim = nil
    return ModQBang.ChoThuLai("KHONG_THAY_NPC_DICH muc truong (" .. math.floor(px) .. "," .. math.floor(py) .. ")", nowMs)
end

function ModQBang._StepTimDichMT(P, scene, nowMs, px, py)
    local mt = ModQBang.MUC_TRUONG
    if not P.mtTim then
        local thangPts = {}
        local mem = ModQBang._DocNpcDich(P, mt.q, P.mapW, P.mapH)
        if mem then
            table.insert(thangPts, { x = mem.x, y = mem.y })
        end
        if table.getn(thangPts) == 0 or U().Dist(thangPts[1].x, thangPts[1].y, mt.dich.x, mt.dich.y) > 3 then
            table.insert(thangPts, { x = mt.dich.x, y = mt.dich.y })
        end
        P.mtTim = {
            pha = "thang",
            pts = thangPts,
            idx = 1,
            vong = 1,
            choAt = nil,
            mocX = px,
            mocY = py,
            mocAt = nowMs,
            ketN = 0,
            ketX = nil,
            ketY = nil,
            lastTickAt = nowMs,
        }
        Log(string.format("Q bang: hộ tống Mục trường - đi thẳng tới đích (%d,%d), đang đứng (%.0f,%.0f)",
            thangPts[1].x, thangPts[1].y, px, py))
    end
    local T = P.mtTim
    if T.choAt then
        if nowMs < T.choAt then T.choAt = nowMs end
        if (nowMs - T.choAt) < 5000 then
            return "PB_HT_CHO_DICH"
        end
        local rEnd = ModQBang._NextTimDichMT(P, T, nowMs, px, py)
        if rEnd then return rEnd end
    end
    local nPts = table.getn(T.pts)
    local pt = T.pts[T.idx]
    local isDichPt = (T.pha == "thang") or (T.idx == nPts)
    local arriveR = isDichPt and 3 or 4
    if U().Dist(px, py, pt.x, pt.y) <= arriveR then
        if isDichPt then
            T.choAt = nowMs
            T.mocX = px
            T.mocY = py
            T.mocAt = nowMs
            T.ketN = 0
            T.ketX = nil
            T.ketY = nil
            T.lastTickAt = nowMs
            return "PB_HT_CHO_DICH"
        end
        local rEnd = ModQBang._NextTimDichMT(P, T, nowMs, px, py)
        if rEnd then return rEnd end
        nPts = table.getn(T.pts)
        pt = T.pts[T.idx]
        isDichPt = (T.pha == "thang") or (T.idx == nPts)
        arriveR = isDichPt and 3 or 4
    end
    local dt = 0
    if T.lastTickAt and nowMs > T.lastTickAt then
        dt = nowMs - T.lastTickAt
    end
    T.lastTickAt = nowMs
    if T.ketX and T.ketY and U().Dist(px, py, T.ketX, T.ketY) > 12 then
        T.ketN = 0
        T.ketX = nil
        T.ketY = nil
    end
    local castingRide = GAutoAdapter and GAutoAdapter._ride and GAutoAdapter._ride.castUntil
        and GAutoAdapter._ride.castUntil ~= 0 and nowMs < GAutoAdapter._ride.castUntil
    local pausedRide = false
    if not T.mocX or not T.mocY or not T.mocAt or nowMs < T.mocAt or U().Dist(px, py, T.mocX, T.mocY) > 8 then
        T.mocX = px
        T.mocY = py
        T.mocAt = nowMs
    elseif castingRide then
        T.mocAt = T.mocAt + dt
        if T.mocAt > nowMs then T.mocAt = nowMs end
        pausedRide = true
    elseif (nowMs - T.mocAt) >= 10000 then
        T.ketN = (T.ketN or 0) + 1
        if T.ketN == 1 then
            T.ketX = px
            T.ketY = py
        end
        T.mocX = px
        T.mocY = py
        T.mocAt = nowMs
        if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck()
        elseif GAutoAdapter and GAutoAdapter._mv then GAutoAdapter._mv.stuckCount = 0 end
        if T.ketN >= 3 then
            Log(string.format("Q bang: hộ tống Mục trường - kẹt 3 lần 10s bỏ đích (%d,%d), đang đứng (%.0f,%.0f)",
                pt.x, pt.y, px, py))
            local rEnd = ModQBang._NextTimDichMT(P, T, nowMs, px, py)
            if rEnd then return rEnd end
            nPts = table.getn(T.pts)
            pt = T.pts[T.idx]
            isDichPt = (T.pha == "thang") or (T.idx == nPts)
            arriveR = isDichPt and 3 or 4
        end
    end
    local tol = isDichPt and 2 or 3
    local _, ms = ModQBang._MoveMT(P, pt.x, pt.y, scene, nowMs, tol)
    if (not pausedRide) and (ms == "CASTING" or ms == "LEN_NGUA" or ms == "UNSTICK_XUONG_NGUA") then
        if T.mocAt and T.mocAt < nowMs then
            T.mocAt = T.mocAt + dt
            if T.mocAt > nowMs then T.mocAt = nowMs end
        end
    end
    if T.pha == "thang" then return "PB_HT_TOI_DICH" end
    return "PB_HT_DUONG_" .. tostring(T.idx)
end

-- 46b: chữ thường + bỏ dấu cách, để so tên NPC với tên ghi trong mô tả Q
function ModQBang._NoSpace(s)
    local r = string.gsub(U().GL(tostring(s or "")), " ", "")
    return r
end

local function LeaveInstance(nowMs, m, noStop)
    local st = ModQBang.State
    local scene = U().GetScene()
    if not InInstance(scene) then return "PB_DA_RA" end
    if not st.pb or st.pb.scene ~= scene then
        local px, py = U().GetPos()
        st.pb = { scene = scene, x = px, y = py, tried = {} }
    end
    local P = st.pb
    -- QB-15b: Hộ tống 600009 xong -> tìm NPC đích (sau "đến gần", vd Dương Lâm) nói 1 lần;
    -- hội thoại có "Nhiệm vụ hoàn thành" => chờ chuyển cảnh tối đa 15 s.
    local isHT = m and (m.sub == "HO_TONG" or m.id == 600009 or StartsAny(U().GL(Clean(m.memo or "")), { "hộ tống" }))
    if isHT then
        KL3DUI.SetAutoTrain(false)
        if not P.mapW or not P.mapH or P.mapW <= 4 or P.mapH <= 4 then
            if not P.htDocMapAt or nowMs < P.htDocMapAt or (nowMs - P.htDocMapAt) >= 1000 then
                P.htDocMapAt = nowMs
                local w, h, scalePicked = ModQBang._DocMapPb(scene)
                if w > 4 and h > 4 and scalePicked then
                    P.mapW = w
                    P.mapH = h
                    local rx, ry = U().GetPos()
                    P.x, P.y = rx, ry
                    P.htDocMapAt = nil
                else
                    return "PB_HT_CHO_DOC_MAP"
                end
            else
                return "PB_HT_CHO_DOC_MAP"
            end
        end
        if not P.htDestName then
            local _, dn = ModQBang._ParseHoTongMemo(m.memo or "")
            P.htDestName = dn or ""
        end
        if P.htWaitSceneAt then
            if not InInstance(U().GetScene()) then return "PB_DA_RA" end
            if nowMs >= P.htWaitSceneAt and (nowMs - P.htWaitSceneAt) < 15000 then
                return "PB_HT_CHO_CHUYEN_CANH"
            end
        elseif not P.htDestDone and P.htDestName ~= "" then
            if U().NpcDialogOpen() then
                local opts = Options()
                local hasDoneMsg = false
                for _, o in ipairs(opts) do
                    if HasAny(U().GL(o.text), { "nhiệm vụ hoàn thành" }) then hasDoneMsg = true break end
                end
                if hasDoneMsg then
                    P.htDestDone = true
                    P.htWaitSceneAt = nowMs
                    U().NpcClose()
                    Log("Q bang: hộ tống xong - hội thoại báo Nhiệm vụ hoàn thành, chờ chuyển cảnh tối đa 15 s")
                    return "PB_HT_CHO_CHUYEN_CANH"
                end
                ClickKind(10)
                P.htDestDone = true
                P.htWaitSceneAt = nowMs
                U().NpcClose()
                return "PB_HT_CHO_CHUYEN_CANH"
            end
            -- 46b: mô tả Q có thể viết dính tên ("DươngĐình") trong khi NPC tên "Dương Đình" => so sau khi bỏ dấu cách
            local dLow = ModQBang._NoSpace(P.htDestName)
            local destNpc = nil
            for _, n in ipairs(ListNpcs()) do
                if n.name == P.htDestName or (dLow ~= "" and string.find(ModQBang._NoSpace(n.name), dLow, 1, true)) then
                    destNpc = n
                    break
                end
            end
            if destNpc then
                if not P.htDestLogged then
                    P.htDestLogged = true
                    local px0, py0 = U().GetPos()
                    Log(string.format("Q bang: hộ tống xong - thấy NPC đích tại (%.0f,%.0f), mình=(%.0f,%.0f) tên=",
                        tonumber(destNpc.x) or 0, tonumber(destNpc.y) or 0,
                        tonumber(px0) or 0, tonumber(py0) or 0), tostring(destNpc.name or ""))
                end
                if ModQBang._IsMucTruong(P) then
                    ModQBang._LuuNpcDich(P, ModQBang.MUC_TRUONG.q, P.mapW, P.mapH, destNpc.x, destNpc.y)
                end
                -- Dọn quái quanh NPC đích (vd con Hùng) trước khi nói chuyện để kích hoạt đếm ngược ra phó bản
                local mobNearDest = PbMobsNear(destNpc.x, destNpc.y, 12, nowMs)
                if mobNearDest > 0 then
                    local fx, fy = destNpc.x, destNpc.y
                    local fRad = 12
                    if ModQBang._IsMucTruong(P) then
                        fx, fy = ModQBang._PushFromCong(fx, fy)
                        fRad = ModQBang._FightRadMT(fx, fy, 12)
                    end
                    local oldBk = C.BanKinh
                    C.BanKinh = fRad
                    local okf, rf = pcall(Fight, { x = fx, y = fy, scene = scene, rad = fRad, pb = true }, nowMs)
                    C.BanKinh = oldBk
                    if okf then return "PB_HT_DON_QUAI_DICH_" .. tostring(rf) end
                end
                local px, py = U().GetPos()
                if U().Dist(px, py, destNpc.x, destNpc.y) > 3 then
                    if ModQBang._IsMucTruong(P) then
                        ModQBang._MoveMT(P, destNpc.x, destNpc.y, scene, nowMs, 2)
                    else
                        GAutoAdapter.MoveTo(destNpc.x, destNpc.y, scene, nowMs, 2)
                    end
                    return "PB_HT_DI_DICH"
                end
                if not P.htDestTalkAt or nowMs < P.htDestTalkAt or (nowMs - P.htDestTalkAt) >= 4000 then
                    P.htDestTries = (P.htDestTries or 0) + 1
                    if P.htDestTries <= 5 then
                        P.htDestTalkAt = nowMs
                        U().NpcTalk(destNpc, nowMs, "qb_ht_dest")
                        Log(string.format("Q bang: hộ tống xong - nói NPC đích (lần %d) tại (%.0f,%.0f): ",
                            P.htDestTries, tonumber(destNpc.x) or 0, tonumber(destNpc.y) or 0), tostring(destNpc.name or ""))
                        return "PB_HT_NOI_DICH"
                    else
                        P.htDestDone = true
                    end
                else
                    return "PB_HT_CHO_HOP_DICH"
                end
            else
                local px, py = U().GetPos()
                local mobNearMe = PbMobsNear(px, py, 8, nowMs)
                if mobNearMe > 0 then
                    if P.mtTim then
                        P.mtTim.mocX = px
                        P.mtTim.mocY = py
                        P.mtTim.mocAt = nowMs
                        P.mtTim.lastTickAt = nowMs
                    end
                    local fx, fy = px, py
                    local fRad = 10
                    if ModQBang._IsMucTruong(P) then
                        fx, fy = ModQBang._PushFromCong(fx, fy)
                        fRad = ModQBang._FightRadMT(fx, fy, 10)
                    end
                    local oldBk = C.BanKinh
                    C.BanKinh = fRad
                    local okf, rf = pcall(Fight, { x = fx, y = fy, scene = scene, rad = fRad, pb = true }, nowMs)
                    C.BanKinh = oldBk
                    if okf then return "PB_HT_DON_QUAI_TIM_" .. tostring(rf) end
                end
                if ModQBang._IsMucTruong(P) then
                    return ModQBang._StepTimDichMT(P, scene, nowMs, px, py)
                end
                -- KEEP-01 mục 10: chưa thấy NPC đích -> tuần tra tiếp các điểm tới khi thấy NPC đích, bỏ điểm kẹt 2 lần, không Stop
                if not P.htDestPts then
                    P.htDestPts = ModQBang._ScalePatrolPts(ModQBang.PB_POINT.KhuyechTruong.pts, P.mapW, P.mapH)
                    local bd0 = 99999
                    P.htDestPi = 1
                    for i = 1, table.getn(P.htDestPts) do
                        local d0 = U().Dist(px, py, P.htDestPts[i].x, P.htDestPts[i].y)
                        if d0 < bd0 then bd0 = d0 P.htDestPi = i end
                    end
                    P.htDestPtAt = nowMs
                    P.htDestCurStuck = 0
                    Log("Q bang: hộ tống xong - chưa thấy NPC đích gần đây, tuần tra 5 điểm tìm: ", tostring(P.htDestName or ""))
                end
                ModQBang._StepHoTongPatrol(P, P.htDestPts, "htDestPi", "htDestPtAt", "htDestCurStuck", px, py, scene, nowMs, 18000)
                return "PB_HT_TIM_DICH"
            end
        end
    end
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
        if P.curName and P.curName ~= "" then
            if not P.triedName then P.triedName = {} end
            P.triedName[P.curName] = true
        end
        P.cur = nil
        P.curName = nil
        return "PB_THU_NPC_KHAC"
    end
    -- NPC gần nhất chưa thử (bỏ qua pet của chính mình)
    -- 46b: 45z gọi U().GetPetName nhưng hàm này không có => không lọc được pet (log 17/12 23:29 nói chuyện với
    -- pet "Hải Tặc Thử Biến Dị"). Dùng KL3DUI.MyPetNames() (an toàn, giới hạn theo GetPet_Count) và nhớ thêm theo tên.
    local myPets = {}
    if U().MyPetNames then
        local okP, sk = pcall(U().MyPetNames)
        if okP and type(sk) == "table" then myPets = sk end
    end
    if not P.triedName then P.triedName = {} end
    local px, py = U().GetPos()
    local best, bd = nil, 9999
    for _, n in ipairs(ListNpcs()) do
        if not myPets[n.name] and not P.tried[n.sid] and not P.triedName[n.name] then
            local d = U().Dist(px, py, n.x, n.y)
            if d < bd then best, bd = n, d end
        end
    end
    if not best then
        local curSc = U().GetScene()
        if curSc ~= scene or not InInstance(curSc) then return "PB_DA_RA" end
        -- Nếu đang đứng xa cửa vào (P.x, P.y) thì quay về cửa vào quét lại NPC rời trước khi bỏ cuộc
        if P.x and P.y and not P.leaveBackDoor and U().Dist(px, py, P.x, P.y) > 10 then
            if not P.leaveBackAt or nowMs < P.leaveBackAt then
                P.leaveBackAt = nowMs
                Log("Q bang: phó bản - chưa thấy NPC rời quanh đây, quay về cửa vào (" .. math.floor(P.x) .. "," .. math.floor(P.y) .. ") để tìm")
            end
            if (nowMs - P.leaveBackAt) < 60000 then   -- 46b: 25 s -> 60 s (map 128x128)
                GAutoAdapter.MoveTo(P.x, P.y, scene, nowMs, 3)
                return "PB_VE_CUA_VAO"
            else
                P.leaveBackDoor = true
            end
        elseif P.x and P.y and not P.leaveBackDoor then
            P.leaveBackDoor = true
        end
        LogNpcsNear("phó bản: không có NPC rời", math.floor(px), math.floor(py), 80)
        if noStop then return "KHONG_RA_DUOC_PHO_BAN" end
        return ModQBang.ChoThuLai("KHONG_RA_DUOC_PHO_BAN scene " .. tostring(scene), nowMs)
    end
    if bd > 3 then
        local _, s = GAutoAdapter.MoveTo(best.x, best.y, scene, nowMs, 2)
        return "PB_DI_NPC_" .. tostring(s)
    end
    if P.talkSid == best.sid and P.talkAt and nowMs - P.talkAt > 6000 then
        P.tried[best.sid] = true   -- nói mãi không mở hộp (quái / NPC câm)
        if best.name and best.name ~= "" then P.triedName[best.name] = true end
        return "PB_BO_" .. tostring(best.name)
    end
    if P.talkSid ~= best.sid then P.talkSid = best.sid P.talkAt = nowMs end
    P.cur = best.sid
    P.curName = best.name
    local _, why = U().NpcTalk({ sid = best.sid, x = best.x, y = best.y, name = best.name }, nowMs, "qb_pb_exit")
    return "PB_NOI_" .. tostring(why)
end

-- ---------------------------------------------------------------------------
-- QB-22 (2.1 - 2.7): Giữ Q của phó bản, tránh cổng Mục trường, lối thoát mất thú, canh đứng yên 90s x 3
-- ---------------------------------------------------------------------------
function ModQBang._NowSec()
    if os and type(os.time) == "function" then
        local ok, t = pcall(os.time)
        if ok and type(t) == "number" then return t end
    end
    return 0
end

function ModQBang._PbQPath()
    if not (io and io.open) then return nil end
    local dir = (KL3DUI and KL3DUI.DumpDir) or nil
    if (not dir or dir == "") and os and os.getenv then dir = os.getenv("TEMP") or os.getenv("TMP") end
    if not dir or dir == "" then return nil end
    local nm = "char"
    pcall(function() if Player and Player.GetName then nm = tostring(Player:GetName() or "char") end end)
    local safe = string.gsub(nm, "[^A-Za-z0-9_%-]", "_")
    if safe == "" then safe = "char" end
    return string.gsub(dir, string.char(92), "/") .. "/kl3d_qb_pb_" .. safe .. ".txt"
end

function ModQBang._SavePbQFile(pbQ)
    local path = ModQBang._PbQPath()
    if not path or not pbQ then return end
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("scene=" .. tostring(pbQ.scene or -1) .. nl)
        f:write("w=" .. tostring(pbQ.w or -1) .. nl)
        f:write("h=" .. tostring(pbQ.h or -1) .. nl)
        f:write("chu=" .. tostring(pbQ.chuId or "") .. nl)
        f:write("q=" .. tostring(pbQ.qId or -1) .. nl)
        f:write("savedAt=" .. tostring(ModQBang._NowSec()) .. nl)
        f:close()
    end)
end

function ModQBang._ClearPbQFile()
    local path = ModQBang._PbQPath()
    if not path then return end
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("scene=-1" .. nl)
        f:write("savedAt=0" .. nl)
        f:close()
    end)
end

function ModQBang._LoadPbQFile(scene, w, h, list)
    local path = ModQBang._PbQPath()
    if not path then return nil, nil end
    local data = {}
    local ok = pcall(function()
        local f = io.open(path, "r")
        if not f then return end
        for line in f:lines() do
            local _, _, k, v = string.find(line, "^([^=]+)=(.*)$")
            if k and v then
                v = string.gsub(v, "^%s+", "")
                v = string.gsub(v, "%s+$", "")
                data[k] = v
            end
        end
        f:close()
    end)
    if not ok then return nil, nil end
    local savedSc = tonumber(data.scene)
    if savedSc == nil or savedSc ~= scene then return nil, nil end
    local savedW = tonumber(data.w) or -1
    local savedH = tonumber(data.h) or -1
    if w <= 0 or h <= 0 or savedW ~= w or savedH ~= h then return nil, nil end
    local savedAt = tonumber(data.savedAt) or 0
    local nowS = ModQBang._NowSec()
    if savedAt <= 0 or nowS <= 0 or nowS < savedAt or (nowS - savedAt) > 3600 then
        return nil, nil
    end
    local chuId = data.chu
    local qId = tonumber(data.q) or -1
    local chu = chuId and CHU_BY_ID[chuId] or nil
    if not chu then return nil, nil end
    local m = MissionOf(chu, list)
    if not m or (qId > 0 and m.id ~= qId) then return nil, nil end
    return chuId, m.id
end

function ModQBang._EnsurePbQ(scene, prevScene, list, nowMs)
    local st = ModQBang.State
    if st.pbQ and st.pbQ.scene == scene then return st.pbQ end
    -- Hai phó bản liên tiếp khác scene thì xác định lại
    if st.pbQ and st.pbQ.scene ~= scene then st.pbQ = nil end
    local w, h = -1, -1
    if type(GetSceneSize) == "function" then
        pcall(function() w, h = GetSceneSize() end)
    end
    w, h = tonumber(w) or -1, tonumber(h) or -1
    if (w <= 0 or h <= 0) and st.pb and st.pb.scene == scene then
        w = tonumber(st.pb.mapW) or w
        h = tonumber(st.pb.mapH) or h
    end
    local chuId, qId, src = nil, nil, nil
    -- R5: Sổ có 600009 VÀ map 128x128 VÀ tên map là "Mục trường" xét TRƯỚC (a)
    if w == ModQBang.MUC_TRUONG.w and h == ModQBang.MUC_TRUONG.h then
        local scName = (U().SceneName and U().SceneName()) or ""
        local mtKey = U().GL(U().ToGame("Mục trường"))
        if scName ~= "" and mtKey ~= "" and string.find(U().GL(scName), mtKey, 1, true) then
            for _, m in ipairs(list) do
                if m.id == 600009 then
                    chuId = "PhatTrien"
                    qId = 600009
                    src = "muc_truong_600009"
                    break
                end
            end
        end
    end
    -- (a) vừa từ map không phải phó bản vào: lấy st.curChuId nếu chữ đó có Q trong sổ
    if not chuId and prevScene ~= nil and prevScene >= 0 and prevScene ~= scene and not InInstance(prevScene) then
        local c = st.curChuId and CHU_BY_ID[st.curChuId] or nil
        if c then
            local m = MissionOf(c, list)
            if m then
                chuId = c.id
                qId = m.id
                src = "vao_map"
            end
        end
    end
    -- (b) file nhớ nếu hợp lệ
    if not chuId then
        local fChu, fQ = ModQBang._LoadPbQFile(scene, w, h, list)
        if fChu then
            chuId = fChu
            qId = fQ
            src = "file"
        end
    end
    -- (c) sổ có Q 600009 và map 128x128: PhatTrien
    if not chuId and w == ModQBang.MUC_TRUONG.w and h == ModQBang.MUC_TRUONG.h then
        for _, m in ipairs(list) do
            if m.id == 600009 then
                chuId = "PhatTrien"
                qId = 600009
                src = "doan_600009"
                break
            end
        end
    end
    -- (d) không xác định được: để trống, bước sau thử lại
    if not chuId then return nil end
    st.pbQ = { scene = scene, w = w, h = h, chuId = chuId, qId = qId, at = nowMs }
    ModQBang._SavePbQFile(st.pbQ)
    Log(string.format("Q bang: giữ Q phó bản %s (qId=%s, map=%d %dx%d, nguồn=%s)",
        tostring(chuId), tostring(qId), tonumber(scene) or -1, w, h, tostring(src)))
    return st.pbQ
end

function ModQBang._IsPbQMucTruong(pbQ, scene)
    if not pbQ or pbQ.scene ~= scene then return false end
    local mt = ModQBang.MUC_TRUONG
    return tonumber(pbQ.w) == mt.w and tonumber(pbQ.h) == mt.h and tonumber(pbQ.qId) == mt.q
end

function ModQBang._EnsureHtState(scene, memo)
    local st = ModQBang.State
    local key = tostring(scene) .. "|" .. tostring(memo or "")
    if not st.ht or st.ht.key ~= key then
        st.ht = {
            key = key,
            scene = scene,
            memo = memo or "",
            lastPos = nil,
            lastSeenAt = nil,
            lostAt = nil,
            goLastSince = nil,
            goLastStuck = 0,
            goLastDone = false,
            turns = 0,
            thoat = nil,
            clickAt = nil,
            clicks = 0,
            logAt = nil,
            logX = nil,
            logY = nil,
            logHp = nil,
            sid = nil,
            pi = nil,
            dir = nil,
            ptAt = nil,
            curStuck = 0,
            fightAt = nil,
            fightX = nil,
            fightY = nil,
        }
    end
    return st.ht
end

function ModQBang._PushFromCong(x, y, dist)
    local mt = ModQBang.MUC_TRUONG
    local cong = mt.cong
    local r = tonumber(dist) or mt.tranh or 5
    local dx = (tonumber(x) or cong.x) - cong.x
    local dy = (tonumber(y) or cong.y) - cong.y
    local d = math.sqrt(dx * dx + dy * dy)
    if d >= r then return x, y, false end
    if d < 0.001 then
        dx = 69 - cong.x
        dy = 113 - cong.y
        d = math.sqrt(dx * dx + dy * dy)
    end
    local rOut = r + 0.01
    return cong.x + dx * (rOut / d), cong.y + dy * (rOut / d), true
end

function ModQBang._SegDistToPoint(ax, ay, bx, by, cx, cy)
    local abx = bx - ax
    local aby = by - ay
    local len2 = abx * abx + aby * aby
    if len2 < 0.000001 then
        return U().Dist(ax, ay, cx, cy)
    end
    local t = ((cx - ax) * abx + (cy - ay) * aby) / len2
    if t < 0 then t = 0 elseif t > 1 then t = 1 end
    return U().Dist(ax + t * abx, ay + t * aby, cx, cy)
end

function ModQBang._FightRadMT(fx, fy, baseRad)
    local r = tonumber(baseRad) or 8
    local cong = ModQBang.MUC_TRUONG.cong
    local d = U().Dist(fx, fy, cong.x, cong.y)
    local lim = d - 3
    if lim < r then r = lim end
    if r < 2 then r = 2 end
    return r
end

function ModQBang._MoveMT(P, x, y, scene, nowMs, tol)
    local mt = ModQBang.MUC_TRUONG
    local cong = mt.cong
    local tranh = mt.tranh or 5
    local tx, ty = ModQBang._PushFromCong(x, y, tranh)
    local px, py = U().GetPos()
    -- Đang đứng trong 5 ô quanh cổng thì đi ra xa cổng trước
    if U().Dist(px, py, cong.x, cong.y) < tranh then
        local ox, oy = ModQBang._PushFromCong(px, py, tranh + 1)
        return GAutoAdapter.MoveTo(ox, oy, scene, nowMs, 1)
    end
    -- R7: đoạn thẳng từ chỗ đứng tới đích đi cách cổng < 5 ô -> chọn điểm vòng an toàn trong mt.vongs
    local segD = ModQBang._SegDistToPoint(px, py, tx, ty, cong.x, cong.y)
    if segD < tranh then
        local vongs = mt.vongs or { mt.vong }
        local bestBoth, bestBothLen = nil, 1e9
        local bestFirst, bestFirstLen = nil, 1e9
        for _, w in ipairs(vongs) do
            local dw = U().Dist(px, py, w.x, w.y)
            if dw > 1.5 then
                local d1 = ModQBang._SegDistToPoint(px, py, w.x, w.y, cong.x, cong.y)
                if d1 >= tranh then
                    local d2 = ModQBang._SegDistToPoint(w.x, w.y, tx, ty, cong.x, cong.y)
                    local tot = dw + U().Dist(w.x, w.y, tx, ty)
                    if d2 >= tranh then
                        if tot < bestBothLen then
                            bestBothLen = tot
                            bestBoth = w
                        end
                    elseif dw > 3 then
                        if tot < bestFirstLen then
                            bestFirstLen = tot
                            bestFirst = w
                        end
                    end
                end
            end
        end
        local pick = bestBoth or bestFirst
        if pick then
            return GAutoAdapter.MoveTo(pick.x, pick.y, scene, nowMs, 1)
        end
    end
    return GAutoAdapter.MoveTo(tx, ty, scene, nowMs, tol)
end

function ModQBang._HasLostPetDialog()
    if not U().NpcDialogOpen() then return false end
    local opts = Options()
    if table.getn(opts) == 0 then return false end
    local parts = {}
    for _, o in ipairs(opts) do
        if o.text and o.text ~= "" then table.insert(parts, tostring(o.text)) end
    end
    if table.getn(parts) == 0 then return false end
    local low = U().GL(table.concat(parts, " "))
    return HasAny(low, { "không thấy nữa" }) and HasAny(low, { "tìm nó về" })
end

function ModQBang._StepThoatCongMT(P, m, scene, nowMs, reason)
    local st = ModQBang.State
    if not st.pb or st.pb.scene ~= scene then
        local w, h = ModQBang._DocMapPb(scene)
        local px0, py0 = U().GetPos()
        st.pb = { scene = scene, x = px0, y = py0, enterAt = nowMs, mapW = w, mapH = h, tried = {}, talked = {} }
    end
    local ht = (st.ht and st.ht.scene == scene) and st.ht or ModQBang._EnsureHtState(scene, m and m.memo or "")
    local px, py = U().GetPos()
    KL3DUI.SetAutoTrain(false)
    if U().NpcDialogOpen() then U().NpcClose() end
    if not ht.thoat then
        ht.thoat = {
            reason = tostring(reason or "MAT_THU"),
            phase = "DI_CONG",
            try = 0,
            tryAt = nowMs,
            nearAt = nil,
            stillX = nil,
            stillY = nil,
            stillAt = nil,
            luiAt = nil,
            huyCount = 0,
            huyLastAt = nil,
            huyFirstAt = nil,
            huyLogDone = {},
            huyLoiLogged = false,
        }
        Log(string.format("Q bang: hộ tống Mục trường - bắt đầu thoát qua cổng (80,117), lý do=%s, đang đứng=(%.0f,%.0f)",
            ht.thoat.reason, px, py))
    end
    local th = ht.thoat
    local cong = ModQBang.MUC_TRUONG.cong
    if th.phase == "SAU_HUY" then
        th.phase = "DI_CONG"
        th.try = 0
        th.tryAt = nowMs
        th.nearAt = nil
        th.stillAt = nil
    end
    if th.phase == "LUI" then
        local dx = 69 - cong.x
        local dy = 113 - cong.y
        local d = math.sqrt(dx * dx + dy * dy)
        local lx = cong.x + dx * (6 / d)
        local ly = cong.y + dy * (6 / d)
        if not th.luiAt or nowMs < th.luiAt then th.luiAt = nowMs end
        if U().Dist(px, py, lx, ly) <= 1.5 or (nowMs - th.luiAt) >= 10000 then
            th.phase = "DI_CONG"
            th.tryAt = nowMs
            th.nearAt = nil
            th.stillAt = nil
            GAutoAdapter.MoveTo(cong.x, cong.y, scene, nowMs, 1)
            return "PB_HT_THOAT_CONG"
        end
        GAutoAdapter.MoveTo(lx, ly, scene, nowMs, 1)
        return "PB_HT_THOAT_CONG"
    end
    if th.phase == "DI_CONG" then
        if not th.tryAt or nowMs < th.tryAt then th.tryAt = nowMs end
        local dCong = U().Dist(px, py, cong.x, cong.y)
        local failedTry = false
        local failWhy = nil
        if (nowMs - th.tryAt) >= 90000 then
            failedTry = true
            failWhy = "quá 90s tới cổng"
        elseif dCong <= 1 then
            th.stillAt = nil
            if not th.nearAt or nowMs < th.nearAt then th.nearAt = nowMs end
            if (nowMs - th.nearAt) >= 5000 then
                failedTry = true
                failWhy = "tới <=1 ô 5s chưa đổi map"
            end
        elseif dCong <= 3 then
            th.nearAt = nil
            if not th.stillAt or nowMs < th.stillAt or U().Dist(px, py, th.stillX or px, th.stillY or py) > 0.5 then
                th.stillX = px
                th.stillY = py
                th.stillAt = nowMs
            elseif (nowMs - th.stillAt) >= 5000 then
                failedTry = true
                failWhy = "đứng yên <=3 ô 5s chưa đổi map"
            end
        else
            th.nearAt = nil
            th.stillAt = nil
        end
        if failedTry then
            th.try = (th.try or 0) + 1
            th.nearAt = nil
            th.stillAt = nil
            Log(string.format("Q bang: thoát cổng Mục trường lần %d/3 (%s), đang đứng=(%.0f,%.0f)",
                th.try, tostring(failWhy), px, py))
            if th.try >= 3 then
                if th.huyLoiLogged then
                    th.phase = "SAU_HUY"
                    return ModQBang.ChoThuLai("KHONG_RA_DUOC_CONG_MUC_TRUONG scene " .. tostring(scene), nowMs)
                end
                th.phase = "HUY"
            else
                if failWhy == "quá 90s tới cổng" then
                    th.tryAt = nowMs
                else
                    th.phase = "LUI"
                    th.luiAt = nowMs
                    local dx = 69 - cong.x
                    local dy = 113 - cong.y
                    local d = math.sqrt(dx * dx + dy * dy)
                    GAutoAdapter.MoveTo(cong.x + dx * (6 / d), cong.y + dy * (6 / d), scene, nowMs, 1)
                    return "PB_HT_THOAT_CONG"
                end
            end
        else
            GAutoAdapter.MoveTo(cong.x, cong.y, scene, nowMs, 1)
            return "PB_HT_THOAT_CONG"
        end
    end
    if th.phase == "HUY" then
        if not th.huyLoiLogged then
            th.huyLoiLogged = true
            th.huyFirstAt = nowMs
            if GAutoAdapter and GAutoAdapter.LogLoi then
                GAutoAdapter.LogLoi("QB_HT_THOAT_CONG_THAT_BAI", string.format(
                    "Thu cong 3 lan khong ra, huy Q 600009, map=%d, pos=(%d,%d)",
                    tonumber(scene) or -1, math.floor(px), math.floor(py)))
            end
        end
        local m600 = (m and m.id == 600009) and m or nil
        if not m600 then
            for _, it in ipairs(ReadMissions()) do
                if it.id == 600009 then m600 = it break end
            end
        end
        if m600 and (th.huyCount or 0) < 3 then
            if not th.huyLastAt or nowMs < th.huyLastAt or (nowMs - th.huyLastAt) >= 5000 then
                th.huyLastAt = nowMs
                th.huyCount = (th.huyCount or 0) + 1
                Abandon({ m600 }, function(x) return x.id == 600009 end, "mất thú 3 lần cổng")
            end
        end
        if not th.huyFirstAt or nowMs < th.huyFirstAt then th.huyFirstAt = nowMs end
        local elS = (nowMs - th.huyFirstAt) / 1000
        for _, sec in ipairs({ 5, 15, 30, 60 }) do
            if elS >= sec and not th.huyLogDone[sec] then
                th.huyLogDone[sec] = true
                Log(string.format("Q bang: sau hủy Q 600009 mốc %ds - Q còn trong sổ=%s, còn trong map=%s (scene %d)",
                    sec, m600 and "co" or "khong", InInstance(scene) and "co" or "khong", tonumber(scene) or -1))
            end
        end
        if elS >= 60 then
            th.phase = "SAU_HUY"
            th.try = 0
            th.tryAt = nowMs
            return ModQBang.ChoThuLai("KHONG_RA_DUOC_CONG_MUC_TRUONG scene " .. tostring(scene), nowMs)
        end
        return "PB_HT_THOAT_CONG"
    end
    return "PB_HT_THOAT_CONG"
end

function ModQBang._StepThoatKhacMT(P, m, scene, nowMs)
    local st = ModQBang.State
    local ht = (st.ht and st.ht.scene == scene) and st.ht or ModQBang._EnsureHtState(scene, m and m.memo or "")
    KL3DUI.SetAutoTrain(false)
    if not ht.thoat then
        ht.thoat = {
            reason = "QUA_6_PHUT",
            phase = "LEAVE",
            huyCount = 0,
            huyLastAt = nil,
            huyFirstAt = nil,
            huyLogDone = {},
            huyLoiLogged = false,
        }
        Log("Q bang: hộ tống map khác 128x128 mất thú quá 6 phút - thử rời phó bản")
    end
    local th = ht.thoat
    if th.phase == "LEAVE" then
        local rL = LeaveInstance(nowMs, nil, true)
        if rL ~= "KHONG_RA_DUOC_PHO_BAN" then
            return rL
        end
        th.phase = "HUY"
        th.huyFirstAt = nowMs
    end
    if not th.huyLoiLogged then
        th.huyLoiLogged = true
        th.huyFirstAt = nowMs
        local px, py = U().GetPos()
        if GAutoAdapter and GAutoAdapter.LogLoi then
            GAutoAdapter.LogLoi("QB_HT_THOAT_THAT_BAI", string.format(
                "Roi PB ho tong khac 128x128 khong duoc, huy Q 600009, map=%d, pos=(%d,%d)",
                tonumber(scene) or -1, math.floor(px), math.floor(py)))
        end
    end
    local m600 = (m and m.id == 600009) and m or nil
    if not m600 then
        for _, it in ipairs(ReadMissions()) do
            if it.id == 600009 then m600 = it break end
        end
    end
    if m600 and (th.huyCount or 0) < 3 then
        if not th.huyLastAt or nowMs < th.huyLastAt or (nowMs - th.huyLastAt) >= 5000 then
            th.huyLastAt = nowMs
            th.huyCount = (th.huyCount or 0) + 1
            Abandon({ m600 }, function(x) return x.id == 600009 end, "mất thú 6 phút")
        end
    end
    if not th.huyFirstAt or nowMs < th.huyFirstAt then th.huyFirstAt = nowMs end
    local elS = (nowMs - th.huyFirstAt) / 1000
    for _, sec in ipairs({ 5, 15, 30, 60 }) do
        if elS >= sec and not th.huyLogDone[sec] then
            th.huyLogDone[sec] = true
            Log(string.format("Q bang: sau hủy Q 600009 mốc %ds - Q còn trong sổ=%s, còn trong map=%s (scene %d)",
                sec, m600 and "co" or "khong", InInstance(scene) and "co" or "khong", tonumber(scene) or -1))
        end
    end
    if elS >= 60 then
        return ModQBang.ChoThuLai("KHONG_RA_DUOC_PHO_BAN scene " .. tostring(scene), nowMs)
    end
    return "PB_CHO_GAME_DUA_RA"
end

function ModQBang._WatchPbStill(st, chu, scene, nowMs, statusStr)
    local px, py = U().GetPos()
    local s = tostring(statusStr or "")
    local mobList = GetMobList()
    if not st.pbStill or st.pbStill.scene ~= scene then
        local hps = {}
        for _, n in ipairs(mobList) do
            if n.sid and n.hp ~= nil and n.hp >= 0 then hps[n.sid] = n.hp end
        end
        st.pbStill = { scene = scene, x = px, y = py, since = nowMs, cnt = 0, mobHps = hps }
        return nil
    end
    local w = st.pbStill
    -- Trạng thái chờ có chủ ý, hộp thoại, niệm ngựa, hoặc thú đứng trong 5 ô quanh cổng -> tạm đặt lại đồng hồ 90s
    local waitIntentional = (string.find(s, "PB_CHO_GAME_DUA_RA", 1, true) ~= nil)
        or (string.find(s, "PB_HT_CHO_CHUYEN_CANH", 1, true) ~= nil)
        or (string.find(s, "PB_CHO_ROI", 1, true) ~= nil)
        or (string.find(s, "PB_HOTONG_CHO", 1, true) ~= nil)
        or (string.find(s, "PB_HT_CHO_DICH", 1, true) ~= nil)
        or (string.find(s, "CASTING", 1, true) ~= nil)
        or (string.find(s, "XUONG_NGUA", 1, true) ~= nil)
        or (U().NpcDialogOpen() == true)
        or (GAutoAdapter and GAutoAdapter._ride and GAutoAdapter._ride.castUntil
            and GAutoAdapter._ride.castUntil ~= 0 and nowMs < GAutoAdapter._ride.castUntil)
    if not waitIntentional and st.ht and st.ht.lastPos and not st.ht.lostAt and ModQBang._IsMucTruong(st.pb) then
        local cong = ModQBang.MUC_TRUONG.cong
        if U().Dist(st.ht.lastPos.x, st.ht.lastPos.y, cong.x, cong.y) < (ModQBang.MUC_TRUONG.tranh or 5) then
            waitIntentional = true
        end
    end
    -- Kiểm tra quái giảm máu
    local mobLostHp = false
    local newHps = {}
    for _, n in ipairs(mobList) do
        if n.sid and n.hp ~= nil and n.hp >= 0 then
            if w.mobHps and w.mobHps[n.sid] ~= nil and n.hp < w.mobHps[n.sid] then
                mobLostHp = true
            end
            newHps[n.sid] = n.hp
        end
    end
    w.mobHps = newHps
    if U().Dist(px, py, w.x, w.y) > 2 or mobLostHp then
        w.x = px
        w.y = py
        w.since = nowMs
        w.cnt = 0
        return nil
    end
    if waitIntentional or not w.since or nowMs < w.since then
        w.x = px
        w.y = py
        w.since = nowMs
        return nil
    end
    if (nowMs - w.since) >= 90000 then
        w.cnt = (w.cnt or 0) + 1
        w.since = nowMs
        w.x = px
        w.y = py
        if w.cnt < 3 then
            st.pb = nil
            ResetPbFightState()
            if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
            Log(string.format("Q bang: phó bản đứng yên 90s lần %d/3 tại (%.0f,%.0f) map %d - đặt lại phó bản để đọc lại hệ số",
                w.cnt, px, py, tonumber(scene) or -1))
            return nil
        end
        w.cnt = 0
        local mCnt, minHp = 0, nil
        for _, n in ipairs(mobList) do
            if not IsMobDead(n) then
                mCnt = mCnt + 1
                if n.hp ~= nil and n.hp >= 0 and (minHp == nil or n.hp < minHp) then
                    minHp = n.hp
                end
            end
        end
        local coreTxt = (GAutoAdapter and GAutoAdapter.CoreText and GAutoAdapter.CoreText()) or "khong_doc"
        local scF = (U().SceneScale and U().SceneScale(scene)) or 1
        if GAutoAdapter and GAutoAdapter.LogLoi then
            GAutoAdapter.LogLoi("QB_PB_DUNG_YEN", string.format(
                "Dung yen 90s x 3, map=%d, quai=%d, hp_min=%s, pos=(%d,%d), Core=%s, he_so=%.2f",
                tonumber(scene) or -1, mCnt, tostring(minHp or "?"),
                math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0),
                tostring(coreTxt), tonumber(scF) or 1))
        end
        Log(string.format("Q bang: phó bản đứng yên 90s lần 3/3 tại (%.0f,%.0f) map %d - rời phó bản",
            px, py, tonumber(scene) or -1))
        st.leaveStuck = chu.id
        st.leaveStuckStill = true
        return "PB_IM_ROI"
    end
    return nil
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
    local thieuSt = ModQBang.State.thieu or {}
    local nowScan = tonumber(ModQBang.State.stepAt) or 0
    local maxHuyMs = tonumber(C.ChoSauHuyMs) or 960000
    for _, c in ipairs(OrderedChu()) do
        local suf = ""
        local skState, skSec = ModQBang._StuckState(c.id, nowScan)
        local wRest, secRest = ModQBang._DangNghi(c, nowScan, MissionOf(c, list) ~= nil)
        if outSt[c.id] then
            suf = "(het)"
        elseif skState == "DONE" then
            suf = "(ket)"
        elseif skState == "WAIT" then
            suf = "(ket " .. tostring(skSec) .. "s)"
        elseif thieuSt[c.id] then
            suf = "(thieu)"
        elseif huyAtSt[c.id] and nowScan >= huyAtSt[c.id] and (nowScan - huyAtSt[c.id]) < maxHuyMs then
            local remSec = math.floor((maxHuyMs - (nowScan - huyAtSt[c.id]) + 999) / 1000)
            suf = "(cho_huy " .. tostring(remSec) .. "s)"
        elseif wRest then
            suf = "(nghi " .. tostring(secRest) .. "s)"
        end
        table.insert(ord, c.id .. suf)
    end
    return "scene=" .. tostring(U().GetScene()) .. " city=" .. tostring(InCity(U().GetScene())) .. " missions=" .. table.getn(list)
        .. " thu_tu=" .. table.concat(ord, ">") .. " " .. table.concat(out, " ; ")
end

function ModQBang.Reset()
    if ModQBang._StopHai then ModQBang._StopHai() end
    ModQBang.State = {}
    ModQBang._npcDich = nil
    Log("Q bang: đã xoá trạng thái.")
end

function ModQBang.ResetTam()
    if ModQBang._StopHai then ModQBang._StopHai() end
    local old = ModQBang.State or {}
    ModQBang.State = {
        out = old.out,
        outLyDo = old.outLyDo,
        huyAt = old.huyAt,
        rest = old.rest,
        stuck = old.stuck,
        thieu = old.thieu,
        cityScene = old.cityScene,
        citySpawn = old.citySpawn,
        ngayChay = old.ngayChay,
        pbQ = old.pbQ,
        ht = old.ht,
        htTen = old.htTen,
    }
end

-- QB-21: Tự gỡ khi GUI thấy đứng im; giữ nguyên memoAt, stuck, rest, pbQ, ht, pbStill, thuLai*.
function ModQBang.TuGoDungIm(nowMs)
    local st = ModQBang.State
    if not st then return "NO_STATE" end
    if st.thuLaiAt then return "CHO_THU_LAI" end
    st.q = nil
    st.exit = nil
    st.gateAlt = 1
    st.gateKetAt = nil
    local sc = (U() and U().GetScene) and U().GetScene() or -1
    local leaving = (st.leaveStuck ~= nil) or (type(st.ht) == "table" and st.ht.thoat ~= nil)
    if sc >= 0 and InInstance(sc) and not leaving then
        st.pb = nil
        ResetPbFightState()
        return "OK_PB"
    end
    return "OK"
end

function ModQBang._ClearChoThuLai(nowMs)
    local st = ModQBang.State
    st.thuLaiAt = nil
    st.thuLaiWaitMs = nil
    st.thuLaiWhy = nil
    st.ketCung = nil
    st.exitStop = nil
    st.ketGateTried = nil
    st.ketGateMode = nil
    st.gateFail = 0
    st.exit = nil
    st.memoAt = nowMs
    if st.pb then
        st.pb.tried = {}
        st.pb.triedName = {}
        st.pb.leaveBackDoor = nil
        st.pb.leaveBackAt = nil
        st.pb.cur = nil
        st.pb.curName = nil
        st.pb.talkSid = nil
        st.pb.talkAt = nil
    end
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
end

-- KEEP-01 mục 1: chờ thử lại 60s / 120s / 300s mãi, không tự tắt Q bang
function ModQBang.ChoThuLai(why, nowMs)
    local st = ModQBang.State
    local now = tonumber(nowMs) or tonumber(st.stepAt) or 0
    if st.thuLaiAt and now >= st.thuLaiAt then
        local rem = (st.thuLaiWaitMs or 60000) - (now - st.thuLaiAt)
        if rem > 0 then
            local sec = math.floor((rem + 999) / 1000)
            if sec < 1 then sec = 1 end
            return "QB_CHO_THU_LAI_" .. tostring(st.thuLaiN or 1) .. "_" .. tostring(sec) .. "s"
        end
    end
    local n = (st.thuLaiN or 0) + 1
    local waitMs = (n == 1 and 60000) or (n == 2 and 120000) or 300000
    local waitSec = math.floor(waitMs / 1000)
    st.thuLaiN = n
    st.thuLaiAt = now
    st.thuLaiWaitMs = waitMs
    st.thuLaiWhy = tostring(why or "")
    local chuId = st.curChuId or st.lastChuId
    if not chuId then
        local chus0 = OrderedChu()
        if chus0[1] then chuId = chus0[1].id end
    end
    local mc = nil
    if chuId and CHU_BY_ID[chuId] then
        mc = MissionOf(CHU_BY_ID[chuId], ReadMissions())
    end
    if n == 1 or st.thuLaiChu ~= chuId or mc ~= nil then
        st.thuLaiChu = chuId
        st.thuLaiMemo = mc and mc.memo or nil
    end
    if ModQBang._StopHai then ModQBang._StopHai() end
    if KL3DUI and KL3DUI.SetAutoTrain then KL3DUI.SetAutoTrain(false) end
    st.q = nil
    st.qi = nil
    st.qMove = 0
    st.qWait = 0
    if U().NpcClose then pcall(U().NpcClose) end
    local sc = U().GetScene()
    local px, py = U().GetPos()
    if type(AutoRunToTarget) == "function" and px and py and px > 0 and py > 0 then
        pcall(AutoRunToTarget, px, py)
    end
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
    Log("Q bang: chờ thử lại lần " .. tostring(n) .. " (" .. tostring(waitSec) .. "s) - ", tostring(why or ""))
    if GAutoAdapter and GAutoAdapter.LogLoi then
        GAutoAdapter.LogLoi("QB_THU_LAI", string.format(
            "lan=%d cho=%ds ly_do=%s map=%d pos=(%d,%d)",
            n, waitSec, tostring(why or ""), tonumber(sc) or -1,
            math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0)))
    end
    return "QB_CHO_THU_LAI_" .. tostring(n) .. "_" .. tostring(waitSec) .. "s"
end

function ModQBang._CheckChoThuLai(nowMs)
    local st = ModQBang.State
    if not st.thuLaiAt then return nil end
    local waitMs = st.thuLaiWaitMs or 60000
    if nowMs < st.thuLaiAt or (nowMs - st.thuLaiAt) >= waitMs then
        ModQBang._ClearChoThuLai(nowMs)
        return nil
    end
    local rem = waitMs - (nowMs - st.thuLaiAt)
    local sec = math.floor((rem + 999) / 1000)
    if sec < 1 then sec = 1 end
    local sc = U().GetScene()
    if InInstance(sc) then
        local px, py = U().GetPos()
        if PbMobsNear(px, py, 15, nowMs) > 0 then
            local gc = GAutoAdapter and GAutoAdapter.Config
            local oldRide = gc and gc.RideDist or nil
            if gc then gc.RideDist = 0 end
            pcall(Fight, { x = px, y = py, scene = sc, rad = 15, pb = true }, nowMs)
            if gc then gc.RideDist = oldRide end
        elseif KL3DUI and KL3DUI.SetAutoTrain then
            KL3DUI.SetAutoTrain(false)
        end
    end
    return "QB_CHO_THU_LAI_" .. tostring(st.thuLaiN or 1) .. "_" .. tostring(sec) .. "s"
end

local StepInner
-- Ghi log mỗi khi trạng thái đổi (bỏ qua QB_THAO_TAC) + nội dung Q mới, để đọc LoiDuLieu.txt biết Q bang kẹt ở bước nào.
function ModQBang.Step(nowMs)
    local s = tostring(StepInner(nowMs))
    local st = ModQBang.State
    -- M4 / KEEP-01 mục 2: Lộ trình liên map kẹt -> thử về thành bang (VE_GATE / phù) 1 lần rồi ChoThuLai
    if string.find(s, "KET_LO_TRINH", 1, true) then
        local curSc = U().GetScene()
        if not InCity(curSc) and st.ketGateTried ~= curSc then
            st.ketGateTried = curSc
            st.ketGateMode = true
            st.q = nil
            GAutoAdapter.QuenKet()
            Log("Q bang: KET_LO_TRINH tại map " .. tostring(curSc) .. " - thử về thành bang (VE_GATE / phù) trước khi chờ thử lại.")
            local rGate = GoCity(nowMs)
            s = "QB_VE_GATE_" .. tostring(rGate)
        else
            st.ketGateMode = nil
            local px, py = U().GetPos()
            s = ModQBang.ChoThuLai("KET_LO_TRINH tai map " .. tostring(curSc) .. " (" .. math.floor(px) .. "," .. math.floor(py) .. ")", nowMs)
        end
    elseif string.find(s, "KET_CUNG", 1, true) then
        local px, py = U().GetPos()
        s = ModQBang.ChoThuLai("KET_CUNG tai (" .. math.floor(px) .. "," .. math.floor(py) .. ") map " .. tostring(U().GetScene()), nowMs)
    elseif string.find(s, "KHONG_RA_DUOC_THANH_BANG", 1, true) then
        s = ModQBang.ChoThuLai("KHONG_RA_DUOC_THANH_BANG tai map " .. tostring(U().GetScene()), nowMs)
    elseif string.find(s, "KHONG_VAO_DUOC_THANH_BANG", 1, true) then
        s = ModQBang.ChoThuLai("KHONG_VAO_DUOC_THANH_BANG tai map " .. tostring(U().GetScene()), nowMs)
    end
    -- Chuẩn hoá mã đầu: cắt bỏ tiền tố "QB_<chữ>_" nếu có
    local posCho = string.find(s, "QB_CHO_THU_LAI_", 1, true)
    if posCho and posCho > 1 then
        s = string.sub(s, posCho)
    end
    local posNghi = string.find(s, "QB_NGHI_CHU_", 1, true)
    if posNghi and posNghi > 1 then
        s = string.sub(s, posNghi)
    end
    -- QB-15a (A+): chuẩn hoá mã dừng - nếu chứa "QB_DUNG_" không ở đầu thì cắt lấy từ "QB_DUNG_" trở đi
    local posDung = string.find(s, "QB_DUNG_", 1, true)
    if posDung and posDung > 1 then
        s = string.sub(s, posDung)
    end
    local n = tonumber(nowMs) or 0
    -- tối đa 1 dòng / 3 s để trạng thái đánh quái/di chuyển đổi liên tục không làm đầy log (QB_DUNG_* luôn ghi)
    local isWaitAll = (string.sub(s, 1, 16) == "QB_CHO_NHAN_LAI_") or (string.sub(s, 1, 15) == "QB_CHO_THU_LAI_")
    if s ~= "QB_THAO_TAC" and s ~= st.lastLogStatus and not isWaitAll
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
    local prevStepAt = st.stepAt
    -- Auto vừa bật lại / mở lại (hơn 30 s không chạy bước nào, hoặc đồng hồ GUI quay lại): đếm lại 15 phút và các mốc giờ hộ tống (R4)
    if not prevStepAt or nowMs < prevStepAt or nowMs - prevStepAt > 30000 then
        st.memoAt = nowMs st.aimTalk = 0 st.q = nil
        st.pbStill = nil
        if st.ht then
            if st.ht.lostAt then st.ht.lostAt = nowMs end
            if st.ht.goLastSince then st.ht.goLastSince = nowMs end
            if st.ht.ptAt then st.ht.ptAt = nowMs end
            if st.ht.fightAt then st.ht.fightAt = nowMs end
            if st.ht.thoat then
                if st.ht.thoat.tryAt then st.ht.thoat.tryAt = nowMs end
                if st.ht.thoat.nearAt then st.ht.thoat.nearAt = nowMs end
                if st.ht.thoat.stillAt then st.ht.thoat.stillAt = nowMs end
                if st.ht.thoat.luiAt then st.ht.thoat.luiAt = nowMs end
            end
        end
    end
    st.stepAt = nowMs
    if not C.Enabled then
        ModQBang._StopHai()
        if st.thuLaiAt then ModQBang._ClearChoThuLai(nowMs) end
        st.stepAt = nil
        return "QB_TAT"
    end
    if st.thuLaiAt and prevStepAt and (nowMs < prevStepAt or (nowMs - prevStepAt) > 10000) then
        ModQBang._ClearChoThuLai(nowMs)
    end
    -- KEEP-01 mục 4: sang ngày máy mới thì xoá out, outLyDo, stuck, rest (không xoá lần đầu chạy)
    local today = ModQBang._TodayKey()
    if today then
        if st.ngayChay == nil then
            st.ngayChay = today
        elseif st.ngayChay ~= today then
            st.ngayChay = today
            st.out = nil
            st.outLyDo = nil
            st.stuck = nil
            st.rest = nil
            st.tries = nil
            st.stoppedAt = nil
            st.stoppedWhy = nil
            Log("Q bang: sang ngày mới (" .. tostring(today) .. ") - xoá hết lượt, kẹt, nghỉ cũ.")
        end
    end
    if st.stoppedWhy then
        local dtStop = (st.stoppedAt ~= nil and nowMs >= st.stoppedAt) and (nowMs - st.stoppedAt) or nil
        if dtStop ~= nil and dtStop <= 1000 then
            return "QB_DUNG_" .. tostring(st.stoppedWhy)
        end
        st.out = nil
        st.outLyDo = nil
        st.tries = nil
        st.rest = nil
        st.stuck = nil
        st.thieu = nil
        st.thuLaiAt = nil
        st.thuLaiWaitMs = nil
        st.thuLaiWhy = nil
        st.thuLaiN = 0
        st.thuLaiChu = nil
        st.thuLaiMemo = nil
        st.stoppedAt = nil
        st.stoppedWhy = nil
        Log("Q bang: tích lại - xoá hết lượt cũ")
    end
    HideGuildInfoIfOpen(nowMs)
    -- KEEP-01 mục 6: chỉ Stop("CHET") khi chết liên tục >= 3 s
    if U().IsDead() then
        if not st.deadSince or nowMs < st.deadSince then
            st.deadSince = nowMs
        end
        if (nowMs - st.deadSince) < 3000 then
            return "QB_DEAD_CHO_XAC_NHAN"
        end
        st.deadSince = nil
        return Stop("CHET")
    else
        st.deadSince = nil
    end

    -- KEEP-01 mục 1: đang chờ thử lại -> trả ngay đầu bước, không thao tác gì (trừ tự vệ trong phó bản)
    local rCho = ModQBang._CheckChoThuLai(nowMs)
    if rCho then return rCho end

    -- vừa bấm "Vào thành": ghi nhớ scene thành bang
    local scene = U().GetScene()
    local prevScene = st.lastScene
    if st.lastScene ~= scene or not st.sceneSince or nowMs < st.sceneSince then
        st.lastScene = scene
        st.sceneSince = nowMs
        st.poorSince = nil
    end
    -- QB-22 (2.1): ra khỏi phó bản (scene >= 0 và không còn InInstance) thì xoá st.pbQ, st.ht, st.pbStill và file nhớ
    if scene >= 0 and not InInstance(scene) then
        if st.pbQ ~= nil then
            ModQBang._ClearPbQFile()
            st.pbQ = nil
        end
        st.ht = nil
        st.pbStill = nil
        st.leaveStuckStill = nil
    end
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
        return ModQBang.ChoThuLai("KHONG_RA_DUOC_THANH_BANG tai map " .. tostring(scene), nowMs)
    end
    -- Nếu đang chạy hàng đợi ở map ngoài mà server vừa dịch chuyển vào phó bản (VD: nói với Vương Thẩm Chi ở Tô Châu
    -- rồi bị đưa vào Thị tập scene 65), hủy ngay hàng đợi cũ để vào nhánh InstanceFight xuống ngựa & đánh quái.
    if st.q and InInstance(scene) and not InInstance(st.qScene) then
        Log("Q bang: đã vào phó bản (scene " .. tostring(scene) .. "), hủy hàng đợi cũ để xử lý phó bản.")
        st.q = nil
    end
    if RunQueue(nowMs) then return "QB_THAO_TAC" end
    if st.buyThieu then
        local bt = st.buyThieu
        st.buyThieu = nil
        return "QB_" .. ModQBang._MarkThieu(bt.chu, bt.m, bt.want, bt.need, bt.why, bt.retryMs, bt.skill, bt.rec, nowMs, bt)
    end
    if st.buyStop then
        local bs = st.buyStop
        st.buyStop = nil
        local bChu = (type(bs) == "table" and bs.chu) or st.lastChuId or "XayDung"
        local bWhy = (type(bs) == "table" and bs.why) or tostring(bs)
        st.buyAttempts = 0
        st.buyShopFails = 0
        return ModQBang._NghiChu(bChu, bWhy, nowMs, ModQBang._IsUserReason(bWhy))
    end
    if st.ketCung then
        st.ketCung = nil
        local px, py = U().GetPos()
        return ModQBang.ChoThuLai("KET_CUNG tai (" .. math.floor(px) .. "," .. math.floor(py) .. ") map " .. tostring(scene), nowMs)
    end
    -- M4 / KEEP-01 mục 2: đang thử về thành bang sau khi bị KET_LO_TRINH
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
                return ModQBang.ChoThuLai("KET_LO_TRINH tai map " .. tostring(scene) .. " (" .. math.floor(px) .. "," .. math.floor(py) .. ")", nowMs)
            end
            return "QB_VE_" .. tostring(rGate)
        end
    end
    if st.noGiver then
        local id = st.noGiver
        st.noGiver = nil
        st.noGiverCnt = st.noGiverCnt or {}
        st.noGiverAt = st.noGiverAt or {}
        local lastAt = st.noGiverAt[id]
        local cnt = st.noGiverCnt[id] or 0
        if not lastAt or nowMs < lastAt or (nowMs - lastAt) >= 2000 then
            cnt = cnt + 1
            st.noGiverCnt[id] = cnt
            st.noGiverAt[id] = nowMs
        end
        if cnt >= 3 then
            st.noGiverCnt[id] = 0
            st.noGiverAt[id] = nil
            return ModQBang._NghiChu(id, "KHONG_THAY_NPC_GIAO_Q_" .. tostring(id) .. " (scene " .. tostring(scene) .. ")", nowMs, false)
        end
        if st.tries and (st.tries[id] or 0) > 0 then
            st.tries[id] = st.tries[id] - 1
        end
        Log("Q bang: chưa thấy NPC giao Q " .. tostring(id) .. " (lần " .. tostring(cnt) .. "/3), thử lại.")
        return "QB_THU_LAI_NPC_GIAO_Q_" .. tostring(id) .. "_" .. tostring(cnt)
    end
    if st.leaveStuck then
        if InInstance(scene) then
            if ModQBang._IsPbQMucTruong(st.pbQ, scene) then
                local listLs = ReadMissions()
                local cLs = st.pbQ and CHU_BY_ID[st.pbQ.chuId] or nil
                local mLs = cLs and MissionOf(cLs, listLs) or nil
                if mLs and mLs.done then
                    if st.stuck then
                        if type(st.leaveStuck) == "string" then st.stuck[st.leaveStuck] = nil end
                        if st.pbQ and st.pbQ.chuId then st.stuck[st.pbQ.chuId] = nil end
                    end
                    st.leaveStuck = nil
                    st.leaveStuckStill = nil
                    st.memoAt = nowMs
                    Log("Q bang: Mục trường Q đã xong - huỷ rời cổng, đi tiếp tìm NPC đích.")
                else
                    local rMt = ModQBang._StepThoatCongMT(st.pb, mLs, scene, nowMs, st.leaveStuckStill and "DUNG_YEN" or "KET_15P")
                    return "QB_" .. tostring(st.pbQ and st.pbQ.chuId or "PhatTrien") .. "_" .. tostring(rMt)
                end
            else
                local rLeave = LeaveInstance(nowMs, nil, true)
                if rLeave == "KHONG_RA_DUOC_PHO_BAN" then
                    if st.leaveStuckStill then
                        st.leaveStuck = nil
                        st.leaveStuckStill = nil
                        st.pb = nil
                        st.memoAt = nowMs
                        return ModQBang.ChoThuLai("QB_PB_DUNG_YEN_KHONG_RA_DUOC scene " .. tostring(scene), nowMs)
                    end
                    Log("Q bang: không ra được phó bản - đánh tiếp")
                    if st.stuck and type(st.leaveStuck) == "string" then
                        st.stuck[st.leaveStuck] = nil
                    end
                    if st.stuck and st.pbQ and st.pbQ.chuId then
                        st.stuck[st.pbQ.chuId] = nil
                    end
                    st.leaveStuck = nil
                    st.pb = nil
                    st.memoAt = nowMs
                    return "QB_KET_KHONG_RA_DUOC_PB_DANH_TIEP"
                end
                return "QB_KET_ROI_PB_" .. tostring(rLeave)
            end
        else
            st.leaveStuck = nil
            st.leaveStuckStill = nil
            st.pb = nil
            Log("Q bang: đã ra khỏi phó bản sau khi kẹt 15 phút, tiếp tục chuyển chữ khác.")
        end
    end

    local chus = OrderedChu()
    if table.getn(chus) == 0 then return "QB_CHUA_CHON_CHU" end
    st.out = st.out or {}
    st.tries = st.tries or {}
    st.rest = st.rest or {}
    st.stuck = st.stuck or {}
    local list = ReadMissions()
    local chu = nil
    local inInstNow = InInstance(scene)
    if inInstNow then
        ModQBang._EnsurePbQ(scene, prevScene, list, nowMs)
        if st.pbQ and st.pbQ.scene == scene then
            local pbChu = CHU_BY_ID[st.pbQ.chuId]
            local pbM = pbChu and MissionOf(pbChu, list) or nil
            local isMtPbQ = ModQBang._IsPbQMucTruong(st.pbQ, scene)
            local hasPbQ = (pbM ~= nil) and ((not isMtPbQ) or (not st.pbQ.qId or st.pbQ.qId <= 0 or pbM.id == st.pbQ.qId))
            if not hasPbQ then
                -- QB-22 (2.1/2.2/2.5): Q phó bản không còn trong sổ -> KHÔNG làm chữ khác trong phó bản, chỉ rời
                if st.ht and st.ht.scene == scene and st.ht.thoat and (st.ht.thoat.phase == "HUY" or st.ht.thoat.phase == "SAU_HUY" or st.ht.thoat.huyLoiLogged) then
                    if ModQBang._IsPbQMucTruong(st.pbQ, scene) then
                        return "QB_" .. tostring(st.pbQ.chuId) .. "_" .. tostring(ModQBang._StepThoatCongMT(st.pb, nil, scene, nowMs, "SAU_HUY"))
                    end
                    return "QB_" .. tostring(st.pbQ.chuId) .. "_" .. tostring(ModQBang._StepThoatKhacMT(st.pb, nil, scene, nowMs))
                end
                if not st.pbQ.lostAt or nowMs < st.pbQ.lostAt then st.pbQ.lostAt = nowMs end
                if (nowMs - st.pbQ.lostAt) < 60000 then
                    KL3DUI.SetAutoTrain(false)
                    return "QB_" .. tostring(st.pbQ.chuId) .. "_PB_CHO_GAME_DUA_RA"
                end
                if ModQBang._IsPbQMucTruong(st.pbQ, scene) then
                    return "QB_" .. tostring(st.pbQ.chuId) .. "_" .. tostring(ModQBang._StepThoatCongMT(st.pb, nil, scene, nowMs, "Q_KHONG_CON"))
                end
                if st.pb and st.pb.scene == scene and not st.pb.doneAt then st.pb.doneAt = nowMs - 31000 end
                return "QB_" .. tostring(st.pbQ.chuId) .. "_" .. tostring(LeaveInstance(nowMs, nil))
            else
                st.pbQ.lostAt = nil
                if pbChu and C.Chu[pbChu.id] then
                    chu = pbChu
                end
            end
        end
    end
    for _, c in ipairs(chus) do
        local se = st.stuck[c.id]
        if se then
            local sMemo = (type(se) == "table") and se.memo or se
            local mc = MissionOf(c, list)
            if not mc or mc.done or mc.fail or mc.memo ~= sMemo then
                st.stuck[c.id] = nil
            end
        end
    end
    local chuSan = nil
    local chuChoRetry = nil
    local firstThieuChu = nil
    local minWaitSec = nil
    local hasWaiting = false
    local minStuckSec = nil
    local minStuckN = nil
    local userRestWhy = {}
    local retryMs = tonumber(C.ChoSauHuyThuLaiMs) or 60000
    if not chu then
        for _, c in ipairs(chus) do
            if not st.out[c.id] then
                local skState, skSec, skN = ModQBang._StuckState(c.id, nowMs)
                if skState == "WAIT" then
                    if not minStuckSec or skSec < minStuckSec then
                        minStuckSec = skSec
                        minStuckN = skN
                    end
                elseif skState == "NONE" then
                    local hasM = (MissionOf(c, list) ~= nil)
                    local wRest, secRest, restWhy, restIsUser = ModQBang._DangNghi(c, nowMs, hasM)
                    if wRest then
                        if restIsUser then
                            userRestWhy[c.id] = restWhy or "CAN_NGUOI_LAM"
                        else
                            hasWaiting = true
                            if not minWaitSec or secRest < minWaitSec then minWaitSec = secRest end
                        end
                    elseif ModQBang._DangThieu(c, list, nowMs) then
                        if not firstThieuChu then firstThieuChu = c end
                    elseif hasM then
                        chu = c
                        break
                    else
                        local wHuy, secHuy = DangChoHuy(c, nowMs)
                        if not wHuy then
                            if not chuSan then chuSan = c end
                        else
                            hasWaiting = true
                            if not minWaitSec or secHuy < minWaitSec then minWaitSec = secHuy end
                            if not chuChoRetry then
                                local lastTry = (st.huyTry and st.huyTry[c.id]) or 0
                                if nowMs < lastTry or (nowMs - lastTry) >= retryMs then
                                    chuChoRetry = c
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    if not chu then chu = chuSan or chuChoRetry end
    if not chu then
        ModQBang._StopHai()
        if st.hetLuot50 then
            local msg50 = st.hetLuot50Text or "Xin lỗi, nhiệm vụ hôm nay của các hạ đã hoàn thành 50 lần, chắc chắn rất mệt rồi, hay là đi nghỉ một lúc rồi mai quay lại tìm tại hạ."
            st.hetLuot50 = nil
            st.hetLuot50Text = nil
            Log("Q bang: XONG 50/50 lượt Q bang hôm nay (không tính Nghiên cứu / Xây dựng chữ Nha). Tự bỏ tích Q Bang hội. (" .. msg50 .. ")")
            return Stop("HET_LUOT_50")
        end
        if hasWaiting then
            KL3DUI.SetAutoTrain(false)
            if not InCity(scene) then return "QB_VE_" .. GoCity(nowMs) end
            local waitSec = minWaitSec or 60
            if not st.waitAllLogAt or nowMs < st.waitAllLogAt or (nowMs - st.waitAllLogAt) >= 300000 then
                st.waitAllLogAt = nowMs
                Log("Q bang: mọi chữ còn lại đang chờ/nghỉ, đứng chờ trong thành bang (" .. tostring(waitSec) .. "s)")
            end
            return "QB_CHO_NHAN_LAI_" .. tostring(waitSec) .. "s"
        end
        if minStuckSec then
            KL3DUI.SetAutoTrain(false)
            return "QB_CHO_THU_LAI_" .. tostring(minStuckN or 1) .. "_" .. tostring(minStuckSec) .. "s"
        end
        if firstThieuChu then
            KL3DUI.SetAutoTrain(false)
            if not InCity(scene) then return "QB_VE_" .. GoCity(nowMs) end
            if not st.choMonLogAt or nowMs < st.choMonLogAt or (nowMs - st.choMonLogAt) >= 300000 then
                st.choMonLogAt = nowMs
                local parts = {}
                for _, c in ipairs(chus) do
                    local th = st.thieu and st.thieu[c.id]
                    if th then
                        local have = (th.want and th.want ~= "") and ModQBang._CountBagItemExact(th.want) or 0
                        local extraTag = (th.why == "THIEU_TIEN") and " - thiếu ngân lượng" or ""
                        table.insert(parts, U().ToGame(c.ten .. ": ") .. tostring(th.want or "?") .. U().ToGame(" (" .. tostring(have) .. "/" .. tostring(th.need or 1) .. extraTag .. ")"))
                    end
                end
                Log("Q bang: đang chờ món nguyên liệu trong thành bang - ", table.concat(parts, "; "))
            end
            return "QB_CHO_MON_" .. firstThieuChu.id
        end
        local hasStuck = false
        local firstUserWhy = nil
        local sameReason = nil
        local allSame = true
        local lyDo = st.outLyDo or {}
        local parts = {}
        for _, c in ipairs(chus) do
            local r = nil
            if ModQBang._StuckState(c.id, nowMs) == "DONE" then
                hasStuck = true
                r = "KET_4_LAN"
            elseif userRestWhy[c.id] then
                r = userRestWhy[c.id]
                if not firstUserWhy then firstUserWhy = r end
            else
                r = lyDo[c.id] or "HET_LUOT"
            end
            table.insert(parts, c.id .. "=" .. tostring(r))
            if not r or r == "" then
                allSame = false
            elseif not sameReason then
                sameReason = r
            elseif sameReason ~= r then
                allSame = false
            end
        end
        Log("Q bang: dừng - lý do từng chữ: " .. table.concat(parts, ", "))
        if hasStuck then
            return Stop("TAT_CA_CHU_KET_HOAC_HET_LUOT")
        end
        if allSame and sameReason then return Stop(sameReason) end
        if firstUserWhy then return Stop(firstUserWhy) end
        return Stop("HET_LUOT")
    end
    st.waitAllLogAt = nil
    st.choMonLogAt = nil
    st.curChuId = chu.id
    if st.hai and st.hai.chuId ~= chu.id then ModQBang._StopHai() end

    -- Q bang thất bại: luôn hủy rồi làm Q bang tiếp (Sandy yêu cầu 11/12: "Q hỏng thì hủy và về làm Q bang tiếp"; chỉ hủy Q thuộc Q bang).
    -- QB-22 (2.5.4): khi còn trong phó bản Mục trường mà Q đang giữ báo hỏng (m.fail) thì ra bằng cổng trước, không hủy trong phó bản.
    if not st.failAt or nowMs < st.failAt or nowMs - st.failAt > 5000 then
        for _, m in ipairs(list) do
            if m.fail then
                if inInstNow and st.pbQ and st.pbQ.scene == scene and m.id == st.pbQ.qId and ModQBang._IsPbQMucTruong(st.pbQ, scene) then
                    return "QB_" .. tostring(chu.id) .. "_" .. tostring(ModQBang._StepThoatCongMT(st.pb, m, scene, nowMs, "Q_HONG"))
                end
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

    -- Phó bản riêng của Q (QB-22 2.7a: chỉ QuocPhong giữ đường SPECIAL cũ, gọi _DocMapPb 1 lần khi vào phó bản; mọi chữ khác vào InstanceFight)
    local sp = ModQBang.SPECIAL[scene]
    if chu.id == "QuocPhong" and sp and sp[chu.id] and inInstNow then
        if not st.pb or st.pb.scene ~= scene then
            local w, h = ModQBang._DocMapPb(scene)
            local px, py = U().GetPos()
            st.pb = { scene = scene, x = px, y = py, enterAt = nowMs, mapW = w, mapH = h, tried = {}, talked = {} }
        end
        return "QB_" .. chu.id .. "_" .. Special(chu, sp[chu.id], nowMs)
    end

    local m = MissionOf(chu, list)
    if st.hai and (not m or m.done or m.fail or m.memo ~= st.hai.memo) then
        ModQBang._StopHai()
    end
    if m then
        st.tries[chu.id] = 0
        if st.rest then st.rest[chu.id] = nil end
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
        if (st.thuLaiN or 0) > 0 and st.thuLaiChu == chu.id and m.memo ~= st.thuLaiMemo then
            st.thuLaiN = 0
            st.thuLaiChu = nil
            st.thuLaiMemo = nil
        end
        -- FIX-22.2: Q mới = memo đổi HOẶC lần trước thấy Q đã xong (lastDone) mà nay chưa xong
        if m.memo ~= st.lastMemo or (st.lastDone and not m.done) then
            st.lastMemo = m.memo st.memoAt = nowMs st.toolAt = nil st.aimTalk = 0 st.badMob = nil st.lastMob = nil
            ModQBang._ResetQpState(st)
            st.nameMissSince = nil st.nameMissLogged = nil st.nameUnlockUntil = nil st.retaliateStart = nil st.hpDropAt = nil st.lastSelfHp = nil st.lockCheckAt = nil
            st.buyAttempts = nil st.buyTurnInTries = nil st.buyShopFails = nil st.buyStop = nil st.buyThieu = nil st.poorSince = nil st.thoRound = nil st.thoNoAns = nil
            ResetPbFightState()
            Log("Q bang: Q " .. chu.ten .. " (id " .. tostring(m.id) .. (m.done and ", XONG" or "") .. "): ", Clean(m.memo))
        elseif m.done and st.lastDone == false then
            -- QB-22 (2.6): cùng memo mà Q chuyển từ chưa xong sang xong thì tính lại đồng hồ 15 phút
            st.memoAt = nowMs
        end
        st.lastChuId = chu.id
        st.lastDone = m.done and true or false
        if not st.memoAt or nowMs < st.memoAt then st.memoAt = nowMs end
        -- FIX-22.2 / KEEP-01 mục 4 / QB-22 R3: quái mất máu trong 30 s gần nhất hoặc đang hộ tống thấy thú trong 60 s gần nhất -> trần 30 phút
        local activeFight = st.lastHpAt and nowMs >= st.lastHpAt and (nowMs - st.lastHpAt) < 30000
        local activeHoTong = st.ht and st.ht.lostAt == nil and st.ht.lastSeenAt
            and nowMs >= st.ht.lastSeenAt and (nowMs - st.ht.lastSeenAt) <= 60000
        local extendedLimit = activeFight or activeHoTong
        local cutLimit = extendedLimit and 1800000 or 900000
        if (nowMs - st.memoAt) > cutLimit then
            -- QB-16 / KEEP-01 mục 4: không dừng cả Q bang và không hủy Q; đánh dấu chữ này kẹt (thử lại sau 10 phút, tối đa 3 lần thử lại = dừng ở lần kẹt thứ 4)
            local stN = ModQBang._MarkStuck(chu.id, m.memo, nowMs)
            Log("Q bang: kẹt quá " .. (extendedLimit and "30" or "15") .. " phút ở " .. chu.ten .. " lần " .. tostring(stN) .. "/4 (id=" .. tostring(m.id) .. ", trạng thái cuối=" .. tostring(st.lastLogStatus or "?") .. ") - chuyển chữ khác, memo: ", Clean(m.memo))
            if GAutoAdapter and GAutoAdapter.LogLoi then
                local px, py = U().GetPos()
                GAutoAdapter.LogLoi("QB_KET_CHU", string.format(
                    "Ket qua %s phut lan %d/4, chuyen chu khac, id=%s, trang_thai=%s, map=%d, dung=(%d,%d)",
                    extendedLimit and "30" or "15", stN, tostring(m.id),
                    tostring(st.lastLogStatus or "?"), tonumber(scene) or -1,
                    math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0)))
            end
            ModQBang._StopHai()
            KL3DUI.SetAutoTrain(false)
            st.q = nil
            st.lastMemo = nil
            st.lastDone = nil
            st.memoAt = nowMs
            st.toolAt = nil
            st.aimTalk = 0
            st.badMob = nil
            st.lastMob = nil
            ModQBang._ResetQpState(st)
            st.nameMissSince = nil st.nameMissLogged = nil st.nameUnlockUntil = nil st.retaliateStart = nil st.hpDropAt = nil st.lastSelfHp = nil st.lockCheckAt = nil
            st.buyAttempts = nil st.buyTurnInTries = nil st.buyShopFails = nil st.buyStop = nil st.buyThieu = nil st.poorSince = nil st.thoRound = nil st.thoNoAns = nil
            ResetPbFightState()
            if InInstance(scene) then
                st.leaveStuck = chu.id
                return "QB_KET_15P_ROI_PB_" .. chu.id
            end
            return "QB_KET_15P_CHUYEN_" .. chu.id
        end
    else
        -- FIX-22.2: không có Q của chữ này -> xoá lastMemo/lastDone để Q nhận sau đếm lại từ đầu
        st.lastMemo = nil
        st.lastDone = nil
    end

    -- phó bản (map ngoài sơ đồ, không phải thành bang): luôn đánh hoặc rời phó bản,
    -- KHÔNG bỏ qua dù Q chính vẫn mang INFOAIM ở thành ngoài (VD Q 600036 Cầu Hưng sinh Q con 600037 vào Thị tập).
    if chu.id ~= "QuocPhong" and inInstNow then
        local subDone = false
        for _, it in ipairs(list) do
            if it.id == 600037 and it.done then subDone = true break end
        end
        if m and not m.done and not subDone then
            local rInst = InstanceFight(chu, nowMs, m)
            local rStill = ModQBang._WatchPbStill(st, chu, scene, nowMs, rInst)
            if rStill then return "QB_" .. chu.id .. "_" .. rStill end
            return "QB_" .. chu.id .. "_PB_" .. rInst
        end
        if m and m.done and st.ht then st.ht.thoat = nil end
        return "QB_" .. chu.id .. "_" .. LeaveInstance(nowMs, m)
    end
    st.pb = nil   -- đã ra khỏi phó bản: lần vào sau làm lại từ đầu
    if chu.id == "QuocPhong" then return "QB_QuocPhong_" .. QuocPhong(chu, m, list, nowMs) end
    if not m or m.done then return "QB_" .. chu.id .. "_" .. Cycle(chu, m, nowMs) end

    local memo = Clean(m.memo)
    local low = U().GL(memo)
    local aim = ParseAim(m.memo)
    if aim then
        local nm = Between(m.memo, "#R", "#W")
        if nm and nm ~= "" and string.len(nm) <= 40 and aim.target == "-1" then aim.name = nm end
    end
    st.curLow = low
    return "QB_" .. chu.id .. "_" .. tostring(H[chu.id](chu, m, memo, low, aim, list, nowMs))
end

-- Xuất hàm nội bộ phục vụ kiểm thử (mock test QB-14)
ModQBang._T = {
    IsBlockedByQ1 = IsBlockedByQ1,
    IsQuestLine = IsQuestLine,
    MissionOf = MissionOf,
    ReadMissions = ReadMissions,
}
