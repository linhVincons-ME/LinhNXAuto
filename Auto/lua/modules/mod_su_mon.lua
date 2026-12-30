-- ============================================================================
-- Quest Sư Môn - SM-02 bản chính thức (19/12/2026, Sandy).
-- Đặc tả: SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md
--   * Nhận diện Q theo mã script phái (SECT[mp].script), dự phòng 229000..229008 / tên "Nhiệm vụ Sư Môn".
--   * Phân loại theo Variable(i, 1):
--       1 Tìm vật | 2 Đưa thư | 3 Dùng vật phẩm tại vùng | 4 Phó bản phái | 5 Bắt thú (thử nghiệm)
--       6 Thu thập 5 món | 7 Khai quang | 8 Phó bản phái khác | 9 Diệt quái
--     (v1 <= 0 thì đoán theo từ khoá memo như iAuto.)
--   * Hủy Q: ưu tiên Core KL3DUI.MissionAbandon(script), dự phòng Mission_Abnegate_Popup + MessageBox_Self_OK_Clicked.
--   * Bấm dòng NPC: thử Core KL3DUI.EventClick(npc.sid, script, opt) (đọc số ẩn + KL3D_EventSend, ghi ModSuMon.Mem.coreEvt2),
--     hỏng hoặc không đổi hộp thoại / sổ Q sau 1,5 s thì dùng QuestFrameOptionClicked.
--   * Mua đồ: dùng chung ModQBang._BuyBooth / ModQBang._BoothOpen (Core KL3D_ShopBuy).
--   * Nhận / Tiếp / Trả: giữ QuestFrameAcceptClicked / QuestFrameMissionContinue / QuestFrameMissionComplete.
--   * Chờ 15 phút (khi game báo "15 phút" hoặc sau khi hủy Q): thử lại mỗi 60 s, tối đa 16 phút.
-- Lua 5.0.1: không dùng #, toán tử %, gmatch/match, ..., s:method(), biến L[, backslash trong chuỗi.
-- ============================================================================
ModSuMon = ModSuMon or {}
ModSuMon.Config = ModSuMon.Config or {}
local C = ModSuMon.Config
if C.Enabled == nil then C.Enabled = false end
C.BanKinh = C.BanKinh or 15
if C.SoVong == nil then C.SoVong = 60 end
if C.TuMua == nil then C.TuMua = true end
if C.BatThu == nil then C.BatThu = false end
if C.Huy == nil then C.Huy = true end
if C.TienToiThieu == nil then C.TienToiThieu = 10000 end
C.SKIP_AIM_NPC = C.SKIP_AIM_NPC or {
    "Dương Tứ Nương", "Lục Song Song", "Cẩn Hành", "Đặng Vân Nhân", "Đường Dư Thành",
    "U Thảo", "Tôn Tam Bá", "Đào Ân", "Cửu Nhất Thông", "Nhắc nhở",
}

ModSuMon.VER = "SM-13 (25/12)"
ModSuMon.GIVER = {
    [9]  = { npc = "Tuệ Phương",        x = 96,  y = 82 },
    [10] = { npc = "Hồng Thông",        x = 92,  y = 77 },
    [11] = { npc = "Lâm Nham",          x = 98,  y = 105 },
    [12] = { npc = "Trương Trung Hành", x = 78,  y = 95 },
    [13] = { npc = "Bản Phàm",          x = 95,  y = 88 },
    [14] = { npc = "Tần Quán",          x = 119, y = 152 },
    [15] = { npc = "Mãnh Long",         x = 95,  y = 86 },
    [16] = { npc = "Vương Ngạn",        x = 96,  y = 92 },
    [17] = { npc = "Phù Mẫn Nghi",      x = 95,  y = 60 },
    -- Phái mới Kiếm Long 3D (nguồn: Config.axp event/shimen/event_shimen_*.lua)
    [435] = { npc = "Mộ Dung Thắng",    x = 69,  y = 125 }, -- Mộ Dung
    [495] = { npc = "Đường Thanh Thu",  x = 99,  y = 64 },  -- Đường Môn
    -- Mạn Đà Sơn Trang (Vương An Ca 129,106): chưa rõ scene (184 là Lôi đài), chờ Sandy xác minh
    [720] = { npc = "Tiêu Thanh Yết",   x = 159, y = 78 },  -- Đào Hoa Đảo
    [318] = { npc = "Thất Thúc",        x = 60,  y = 33 },  -- Vạn Kiếm Cốc (map 128x128, scale 2.5)
    [437] = { npc = "Nhạc Lão Tam",     x = 182, y = 181 }, -- Ác Nhân Cốc
    [197] = { npc = "Vương Huyền Phong", x = 96, y = 98 },  -- Quỷ Cốc
    [438] = { npc = "Mục Tâm",          x = 36,  y = 43 },  -- Côn Luân
}

-- [mã MEMPAI] = { sc = map phái, script, mission, fb = {x,z,script}, item = món loại 3, sj = {3 món loại 6}, area = {{x1,z1,x2,z2},...} }
ModSuMon.SECT = {
  [0] = { sc = 9,  script = 229000, mission = 1060, fb = { 61, 61, 220901 }, item = 40002124, sj = { 40002125, 40002126, 40002127 },
          area = { {84,64,108,86}, {122,132,146,159}, {89,110,102,137}, {54,52,83,71} } },
  [1] = { sc = 11, script = 229001, mission = 1070, fb = { 89, 56, 222901 }, item = 40003011, sj = { 40003016, 40003017, 40003018 },
          area = { {32,32,66,64}, {129,130,147,148}, {32,130,66,160}, {128,32,160,64} } },
  [2] = { sc = 10, script = 229008, mission = 1065, fb = { 41, 144, 221901 }, item = 40003003, sj = { 40003008, 40003009, 40003010 },
          area = { {33,141,48,156}, {124,106,137,115}, {41,32,53,42}, {48,83,62,93} } },
  [3] = { sc = 12, script = 229002, mission = 1075, fb = { 58, 73, 223901 }, item = 40003019, sj = { 40003021, 40003022, 40003023 },
          area = { {72,39,100,65}, {36,170,52,190}, {70,127,86,149}, {42,64,50,89} } },
  [4] = { sc = 15, script = 229003, mission = 1090, fb = { 96, 73, 226901 }, item = 40003030, sj = { 40003031, 40003032, 40003033 },
          area = { {39,32,57,46}, {134,33,157,54}, {32,139,46,160}, {132,148,160,160} } },
  [5] = { sc = 16, script = 229007, mission = 1095, fb = { 128, 78, 227901 }, item = 40003034, sj = { 40003035, 40003036, 40003037 },
          area = { {88,50,103,60}, {82,94,94,102}, {98,94,110,102}, {119,69,132,79} } },
  [6] = { sc = 13, script = 229004, mission = 1080, fb = { 35, 86, 224901 }, item = 40003024, sj = { 40003000, 40003001, 40003002 },
          area = { {54,87,75,99}, {81,82,90,88}, {101,81,110,88}, {120,85,140,100} } },
  [7] = { sc = 17, script = 229006, mission = 1100, fb = { 99, 45, 228901 }, item = 40003038, items = { 40003038, 40003039, 40003040, 40003041 },
          sj = { 40003042, 40003043, 40003044 },
          area = { {54,31,67,45}, {70,57,77,69}, {117,85,130,96}, {123,46,135,57} } },
  [8] = { sc = 14, script = 229005, mission = 1085, fb = { 62, 68, 225901 }, item = 40003026, sj = { 40003027, 40003028, 40003029 },
          area = { {39,140,60,160}, {135,142,162,157}, {37,46,59,66}, {135,52,150,64} } },
  -- Phái mới Kiếm Long 3D (nguồn: Config.axp event/shimen/event_shimen_*.lua)
  [10] = { sc = 435, script = 229013, mission = 1060, fb = { 69, 109, 0 }, item = 0, sj = { 40004508, 40004509, 40004510 }, area = {} }, -- Mộ Dung
  [11] = { sc = 495, script = 229014, mission = 1060, fb = { 99, 64, 0 },  item = 0, sj = { 40004680, 40004681, 40004682 }, area = {} }, -- Đường Môn
  [12] = { sc = 184, script = 229015, mission = 1060, fb = { 129, 106, 0 }, item = 0, sj = {}, area = {} }, -- Mạn Đà
  [13] = { sc = 720, script = 229016, mission = 1060, fb = { 159, 78, 0 },  item = 0, sj = {}, area = {} }, -- Đào Hoa Đảo
  [14] = { sc = 318, script = 229017, mission = 1060, fb = { 102, 57, 0 }, item = 0, sj = {}, area = {} }, -- Vạn Kiếm Cốc (map 128x128, scale 2.5)
  [15] = { sc = 437, script = 229018, mission = 1060, fb = { 84, 27, 0 },   item = 0, sj = {}, area = {} }, -- Ác Nhân Cốc
  [16] = { sc = 197, script = 229019, mission = 1060, fb = { 96, 98, 0 },   item = 0, sj = {}, area = {} }, -- Quỷ Cốc
  [17] = { sc = 438, script = 229030, mission = 1060, fb = { 36, 43, 0 },   item = 0, sj = {}, area = {} }, -- Côn Luân
}

-- id scene server trong _INFOAIM -> id scene client (nguồn: GAuto Map.MapIDforLUA, 74 dòng; 284 ghi đè = 435 theo chạy thật)
ModSuMon.SERVER_SCENE = ModSuMon.SERVER_SCENE or {}
local SRV = {
    [112] = 39, -- Huyền Vũ Đảo
    [166] = 123, -- Bảo Tàng Động Tầng 1
    [169] = 126, -- Bảo Tàng Động Tầng 2
    [191] = 148, -- Bảo Tàng Động Tầng 3
    [192] = 149, -- Bảo Tàng Động Tầng 4
    [193] = 150, -- Bảo Tàng Động Tầng 5
    [199] = 156, -- Thảo Liệu Trường
    [200] = 157, -- Miêu Nhân Động
    [201] = 158, -- Thánh Thú Sơn
    [202] = 159, -- Yến Vương Cổ Mộ Tầng 1
    [203] = 160, -- Yến Vương Cổ Mộ Tầng 2
    [204] = 161, -- Yến Vương Cổ Mộ Tầng 3
    [205] = 162, -- Yến Vương Cổ Mộ Tầng 4
    [206] = 163, -- Yến Vương Cổ Mộ Tầng 5
    [207] = 164, -- Yến Vương Cổ Mộ Tầng 6
    [208] = 165, -- Yến Vương Cổ Mộ Tầng 7
    [209] = 166, -- Yến Vương Cổ Mộ Tầng 8
    [210] = 167, -- Yến Vương Cổ Mộ Tầng 9
    [211] = 168, -- Bến Tàu Sơn Động
    [212] = 169, -- Kiếm Gia
    [213] = 170, -- Ma Nhai Động
    [214] = 171, -- Dã Nhân Câu
    [215] = 172, -- Ôn Tuyền Động
    [216] = 173, -- Hoàng Long Động
    [217] = 174, -- Thủy Kính Hồ
    [218] = 175, -- Tiên Vương Phần
    [219] = 176, -- Thiên Khanh Thụ Động
    [220] = 177, -- Đào Hoa Nguyên
    [221] = 178, -- Hải Tặc Động
    [222] = 179, -- Tuyết Lang Hồ
    [229] = 188, -- Ngân Ngai Tuyết Nguyên
    [235] = 415, -- Diêm Hồ
    [237] = 517, -- Bạch sa diêm khanh
    [244] = 423, -- Hỏa Diệm Sơn
    [245] = 424, -- Cao Xương
    [246] = 186, -- Lâu Lan
    [247] = 425, -- Tháp Lý Mộc
    [248] = 433, -- Côn Lôn Sơn
    [249] = 431, -- Đại Uyển
    [250] = 201, -- Tát Mã Nhĩ Hãn
    [251] = 519, -- Hỏa Diệm Cốc
    [252] = 520, -- Cao Xương Mê Cung
    [253] = 427, -- Tháp Khắc Lạp Mã Can
    [254] = 434, -- Côn Lôn Phúc Địa
    [255] = 432, -- Hãn Huyết Lĩnh
    [256] = 202, -- Thánh hỏa cung
    [260] = 420, -- Thúc Hà Cổ Trấn
    [262] = 400, -- Tần Hoàng Địa Cung T1
    [263] = 401, -- Tần Hoàng Địa Cung T2
    [264] = 402, -- Tần Hoàng Địa Cung T3
    [283] = 445, -- Thanh Nguyên Sơn Động
    [284] = 435, -- Mộ Dung Sơn Trang
    [292] = 203, -- Tần Hoàng Địa Cung T4
    [295] = 475, -- Thông Thiên Tháp Địa Cung
    [296] = 476, -- Thông Thiên Tháp Tầng 1
    [297] = 477, -- Thông Thiên Tháp Tầng 2
    [298] = 478, -- Thông Thiên Tháp Tầng 3
    [299] = 479, -- Thông Thiên Tháp Đỉnh Tháp
    [569] = 465, -- Lâm Hải Khê Cốc
    [573] = 466, -- Mạc Nam Thanh Nguyên
    [574] = 467, -- Vong Xuyên Hoa Hải
    [575] = 468, -- Thiên Kỳ Nam Hoài
    [580] = 480, -- Phụng Minh Trấn
    [581] = 472, -- Quân Thiên Thành
    [582] = 473, -- La Phù Thành
    [583] = 474, -- Triều Kinh Thành
    [611] = 496, -- Huyền Hải
    [612] = 497, -- Đại Côn Di Hài
    [613] = 498, -- Thủy Nguyệt Động Thiên
    [495] = 495, -- Đường Gia Bảo (g_SceneID trong event_shimen_tangmen)
    -- [592]: Mạn Đà Sơn Trang: chưa rõ scene (184 là Lôi đài), chờ Sandy xác minh
    [615] = 495, -- Đường Gia Bảo
    [678] = 197, -- Quỷ Cốc
    [731] = 720, -- Đào Hoa Đảo
    [755] = 4511, -- Biện Kinh
    [762] = 5006, -- Kim Lăng
    [824] = 318, -- Vạn Kiếm Cốc (Tuyệt Tình)
    [987] = 437, -- Ác Nhân Cốc
}
for k, v in pairs(SRV) do ModSuMon.SERVER_SCENE[k] = v end
ModSuMon.SERVER_SCENE[592] = nil
-- Tên phái (bỏ dấu, chữ thường) -> scene client, dùng khi memo ghi "ở phái #G…#W" / "tại #Y…#W"
ModSuMon.SECT_NAME_SCENE = ModSuMon.SECT_NAME_SCENE or {}
ModSuMon.SECT_NAME_SCENE["thieu lam"] = 9
ModSuMon.SECT_NAME_SCENE["cai bang"] = 10
ModSuMon.SECT_NAME_SCENE["minh giao"] = 11
ModSuMon.SECT_NAME_SCENE["vo duong"] = 12
ModSuMon.SECT_NAME_SCENE["vo dang"] = 12
ModSuMon.SECT_NAME_SCENE["thien long"] = 13
ModSuMon.SECT_NAME_SCENE["tieu dieu"] = 14
ModSuMon.SECT_NAME_SCENE["nga my"] = 15
ModSuMon.SECT_NAME_SCENE["nga mi"] = 15
ModSuMon.SECT_NAME_SCENE["tinh tuc"] = 16
ModSuMon.SECT_NAME_SCENE["thien son"] = 17
ModSuMon.SECT_NAME_SCENE["mo dung"] = 435
ModSuMon.SECT_NAME_SCENE["mo dung son trang"] = 435
ModSuMon.SECT_NAME_SCENE["duong mon"] = 495
ModSuMon.SECT_NAME_SCENE["duong gia bao"] = 495
ModSuMon.SECT_NAME_SCENE["man da"] = 184
ModSuMon.SECT_NAME_SCENE["man da son trang"] = 184
ModSuMon.SECT_NAME_SCENE["dao hoa"] = 720
ModSuMon.SECT_NAME_SCENE["dao hoa dao"] = 720
ModSuMon.SECT_NAME_SCENE["van kiem"] = 318
ModSuMon.SECT_NAME_SCENE["van kiem coc"] = 318
ModSuMon.SECT_NAME_SCENE["tuyet tinh"] = 318
ModSuMon.SECT_NAME_SCENE["tuyet tinh coc"] = 318
ModSuMon.SECT_NAME_SCENE["ac nhan"] = 437
ModSuMon.SECT_NAME_SCENE["ac nhan coc"] = 437
ModSuMon.SECT_NAME_SCENE["quy coc"] = 197
ModSuMon.SECT_NAME_SCENE["con luan"] = 438
ModSuMon.SECT_NAME_SCENE["con luan han xuyen"] = 438

ModSuMon.ACCEPT_KEYS = { { "sư môn" }, { "nhiệm vụ môn phái", "nhiệm vụ phái", "nhiệm vụ sư" }, { "nhiệm vụ" } }
ModSuMon.FIGHT_KEYS = { "cướp", "đoạt lại", "tiêu diệt", "đánh bại", "trừng trị", "giết", "dạy dỗ", "thu phục", "đánh" }
ModSuMon.SHOP_OPEN_KEYS = { "mua", "cửa hàng", "buôn bán", "giao dịch", "tạp hóa", "thương điếm", "bán" }
-- Bảng nhớ mã loại điểm thu thập (d0) cho Q loại 6 (sống qua các Q)
ModSuMon.GatherType = ModSuMon.GatherType or {}
ModSuMon.GatherBad = ModSuMon.GatherBad or {}

-- Bảng mã điểm thu thập cố định (d0 của KL3D_ListTrippers) cho cả 9 phái
-- Nguồn: GrowPoint.txt của server TLBB (Public/Config), cột 4 = 26 là điểm Q sư môn
ModSuMon.GATHER_GP = {
    -- Thiếu Lâm (sc 9)
    [40002125] = { gp = 93,  sc = 9 },
    [40002126] = { gp = 94,  sc = 9 },
    [40002127] = { gp = 95,  sc = 9 },
    -- Cái Bang (sc 10)
    [40003008] = { gp = 574, sc = 10 },
    [40003009] = { gp = 575, sc = 10 },
    [40003010] = { gp = 576, sc = 10 },
    -- Minh Giáo (sc 11)
    [40003016] = { gp = 577, sc = 11 },
    [40003017] = { gp = 578, sc = 11 },
    [40003018] = { gp = 579, sc = 11 },
    -- Võ Đương (sc 12)
    [40003021] = { gp = 580, sc = 12 },
    [40003022] = { gp = 581, sc = 12 },
    [40003023] = { gp = 582, sc = 12 },
    -- Thiên Long (sc 13)
    [40003000] = { gp = 96,  sc = 13 },
    [40003001] = { gp = 97,  sc = 13 },
    [40003002] = { gp = 98,  sc = 13 },
    -- Tiêu Dao (sc 14)
    [40003027] = { gp = 583, sc = 14 },
    [40003028] = { gp = 584, sc = 14 },
    [40003029] = { gp = 585, sc = 14 },
    -- Nga My (sc 15): điểm "Tiểu hoàng hầu" / "Tiểu hắc hầu" / "Tiểu bạch hầu"
    [40003031] = { gp = 586, sc = 15 }, -- Trang sức bị mất ("Tiểu hoàng hầu")
    [40003032] = { gp = 587, sc = 15 }, -- Tế phẩm bị mất ("Tiểu hắc hầu")
    [40003033] = { gp = 588, sc = 15 }, -- Châu báu bị mất ("Tiểu bạch hầu")
    -- Tinh Túc (sc 16)
    [40003035] = { gp = 589, sc = 16 },
    [40003036] = { gp = 590, sc = 16 },
    [40003037] = { gp = 591, sc = 16 },
    -- Thiên Sơn (sc 17)
    [40003042] = { gp = 592, sc = 17 },
    [40003043] = { gp = 593, sc = 17 },
    [40003044] = { gp = 594, sc = 17 },
    -- Mộ Dung (sc 435) - GAuto ItemNV
    [40004508] = { gp = 803, sc = 435 }, -- Khôi Giáp Thất Lạc
    [40004509] = { gp = 804, sc = 435 }, -- Thuẫn Bài Thất Lạc
    [40004510] = { gp = 805, sc = 435 }, -- Binh Khí Thất Lạc
    -- Đường Môn (sc 495) - GAuto ItemNV
    [40004680] = { gp = 833, sc = 495 }, -- Vân Trấm Linh
    [40004681] = { gp = 834, sc = 495 }, -- Thanh Đồng
    [40004682] = { gp = 835, sc = 495 }, -- Hàn Tuyết Đoàn Thạch
}

-- Bộ nhớ bền qua lần nạp lại module (coreEvt2, byChar)
ModSuMon.Mem = ModSuMon.Mem or {}
ModSuMon.State = { tries = 0, rounds = 0 }

local SECT_BY_SC = {}
local SECT_SCRIPTS = {}
for _, info in pairs(ModSuMon.SECT) do
    if info.sc and info.sc >= 0 then
        SECT_BY_SC[info.sc] = info
    end
    if info.script and info.script > 0 then
        SECT_SCRIPTS[info.script] = true
    end
end

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw) Q.Log("Sư Môn: " .. tostring(msg or ""), raw) end
local _logOnce = {}
local function LogOnce(key, msg, raw)
    if _logOnce[key] then return end
    _logOnce[key] = true
    Log(msg, raw)
end

local function Trim(s)
    s = string.gsub(tostring(s or ""), "^%s+", "")
    return (string.gsub(s, "%s+$", ""))
end

local function Today()
    if os and type(os.date) == "function" then
        local ok, d = pcall(os.date, "%Y%m%d")
        if ok and type(d) == "string" and d ~= "" then return d end
    end
    return nil
end

local function CharKey()
    local ok, nm = pcall(function() return Player:GetName() end)
    if ok and type(nm) == "string" then
        nm = Trim(nm)
        if nm ~= "" then return nm end
    end
    return "?"
end

local function StateFilePath()
    if not (io and io.open) then return nil end
    local dir = (KL3DUI and KL3DUI.DumpDir) or nil
    if not dir and os and os.getenv then dir = os.getenv("TEMP") or os.getenv("TMP") end
    if not dir or dir == "" then return nil end
    local nm = "char"
    pcall(function() if Player and Player.GetName then nm = tostring(Player:GetName() or "char") end end)
    local safe = string.gsub(nm, "[^A-Za-z0-9_%-]", "_")
    if safe == "" then safe = "char" end
    return string.gsub(dir, string.char(92), "/") .. "/kl3d_sm_" .. safe .. ".txt"
end

local function SaveRoundState(day, rounds)
    local path = StateFilePath()
    if not path then return end
    local d = day or Today()
    if not d then return end
    local n = tonumber(rounds) or 0
    local nl = string.char(10)
    pcall(function()
        local f = io.open(path, "w")
        if not f then return end
        f:write("date=" .. tostring(d) .. nl)
        f:write("rounds=" .. tostring(n) .. nl)
        f:close()
    end)
end

local function LoadRoundState(rec)
    rec.loaded = true
    local path = StateFilePath()
    if not path then return end
    local curDate = Today()
    if not curDate then return end
    local savedDate, savedRounds = nil, nil
    pcall(function()
        local f = io.open(path, "r")
        if not f then return end
        for line in f:lines() do
            local _, _, k, v = string.find(line, "^([^=]+)=(.*)$")
            if k == "date" and v ~= "" then
                savedDate = Trim(v)
            elseif k == "rounds" and tonumber(v) then
                savedRounds = tonumber(v)
            end
        end
        f:close()
    end)
    if savedDate == curDate and savedRounds ~= nil then
        rec.day = curDate
        rec.rounds = savedRounds
        LogOnce("load_rounds:" .. CharKey() .. ":" .. curDate, "hôm nay đã làm " .. tostring(savedRounds) .. " vòng (đọc từ file)")
    end
end

local function CharRec()
    local mem = ModSuMon.Mem
    mem.byChar = mem.byChar or {}
    local k = CharKey()
    local rec = mem.byChar[k]
    if not rec then
        rec = { day = nil, rounds = 0, loaded = false }
        mem.byChar[k] = rec
    end
    if not rec.loaded then
        LoadRoundState(rec)
    end
    return rec
end

local function SyncDay()
    local d = Today()
    if not d then return nil end
    local rec = CharRec()
    if rec.day ~= d then
        rec.day = d
        rec.rounds = 0
        SaveRoundState(d, 0)
    end
    return rec
end

local function CurrentRounds()
    local rec = SyncDay()
    if rec then
        return tonumber(rec.rounds) or 0
    end
    return tonumber(ModSuMon.State.rounds) or 0
end

local function AddRound()
    local st = ModSuMon.State
    st.rounds = (st.rounds or 0) + 1
    local rec = SyncDay()
    if rec then
        rec.rounds = (tonumber(rec.rounds) or 0) + 1
        SaveRoundState(rec.day, rec.rounds)
    end
end

local function Stop(why)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    st.q = nil
    st.stopReason = nil
    if why == "HET_LUOT_NGAY" then
        local rec = SyncDay()
        if rec then
            rec.rounds = 60
            SaveRoundState(rec.day, 60)
        else
            SaveRoundState(Today(), 60)
        end
    end
    Log("DỪNG - ", why)
    return "SM_DUNG_" .. tostring(why or "")
end

function ModSuMon.Reset()
    ModSuMon.State = { tries = 0, rounds = 0, retryN = 0 }
end

ModSuMon._STOP_ALLOWED = {
    TIM_VAT_TAT_TU_MUA = true,
    TIM_VAT_THIEU_TIEN = true,
    NHIEM_VU_KHO = true,
    TRA_CAN_DAT_DO = true,
    TRA_KHONG_THAY_PET = true,
}

ModSuMon._FB_RETRY_WHY = {
    FB_KHONG_RA = true,
    FB_KHONG_VE_MAP_PHAI = true,
    KET_PHO_BAN = true,
    KET_CONG_RA_PHO_BAN = true,
}

function ModSuMon._ClearAfterRetry(st, nowMs)
    local prevWhy = st.retryWhy
    local prevSc = st.retryScene
    st.retryUntil = nil
    st.retryAt = nil
    st.retryDur = nil
    st.retryWhy = nil
    st.retryScene = nil
    st.retryWf = nil
    st.tries = 0
    st.retMiss = 0
    st.retTries = 0
    st.wait15Until = nil
    st.wait15TryAt = nil
    st.fbOutWaitAt = nil
    st.fbPortalSc = nil
    st.fbPortalAt = nil
    st.fbPortalLast = nil
    st.fbPortalBack = nil
    st.fbPortalBackDone = nil
    st.fbExitRunAt = nil
    st.fbExitLog = nil
    st.fbNoTpLog = nil
    if prevWhy == "DOC_SO_Q_LOI" then
        st.retGoneAt = nil
        if nowMs ~= nil then st.returnAt = tonumber(nowMs) or st.returnAt end
    else
        st.returning = nil
        st.retGoneAt = nil
        st.returnIdx = nil
    end
    st.accepting = nil
    st.stopReason = nil
    st.retryReason = nil
    if st.retryResetQState then
        st.retryResetQState = nil
        st.qState = nil
        st.curKey = nil
    elseif type(st.qState) == "table" then
        local qs = st.qState
        qs.fbAbandonWait = nil
        qs.fbWaitDone = nil
        qs.fbAbandonNoQuest = nil
        qs.fbPortalSc = nil
        qs.fbPortalAt = nil
        qs.fbPortalLast = nil
        qs.fbPortalBack = nil
        qs.fbPortalBackDone = nil
        qs.fbExitRunAt = nil
        qs.fbExitLog = nil
        qs.fbNoTpLog = nil
        qs.buyTries = 0
        qs.talkTries = 0
        qs.useTries = 0
        qs.fbTries = 0
        qs.vpNgoaiAt = nil
        qs.khoFail = nil
        qs.khoAsked = nil
        qs.khoAt = nil
        if (prevWhy == "FB_KHONG_RA" or prevWhy == "FB_KHONG_VE_MAP_PHAI")
            and prevSc ~= nil and prevSc >= 0 then
            local ui = U()
            local scNow = (ui and ui.GetScene) and ui.GetScene() or -1
            if scNow == prevSc then
                local list = Q.ReadMissions()
                local fbScript = qs.fbScript or st.lastFbScript
                local hadSub = false
                if ModSuMon._AbandonAnyFbSubQuest then
                    hadSub = ModSuMon._AbandonAnyFbSubQuest(list, fbScript)
                end
                qs.fbAbandonWait = tonumber(nowMs) or 0
                if hadSub then
                    qs.fbAbandonNoQuest = nil
                else
                    qs.fbAbandonNoQuest = true
                end
            end
        end
    end
end

function ModSuMon._HasAliveMobNear(px, py, radius)
    local mobs = Q.ListMobs and Q.ListMobs() or nil
    if not mobs then return false end
    local ui = U()
    local petSkip = {}
    if ui and ui.MyPetNames then
        local okp, res = pcall(ui.MyPetNames)
        if okp and type(res) == "table" then petSkip = res end
    end
    local r = tonumber(radius) or 15
    for _, mb in ipairs(mobs) do
        if mb.flag == 0 and mb.hp ~= 0 and not petSkip[mb.name] then
            if ui.Dist(px, py, mb.x, mb.y) <= r then
                return true
            end
        end
    end
    return false
end

function ModSuMon.ChoThuLai(why, nowMs, forceSec)
    local st = ModSuMon.State
    local tNow = tonumber(nowMs) or 0
    if st.retryUntil and st.retryAt then
        if tNow < st.retryAt then
            local span = st.retryDur or 60000
            st.retryAt = tNow
            st.retryUntil = tNow + span
        end
        if tNow < st.retryUntil then
            local rem = math.floor((st.retryUntil - tNow + 999) / 1000)
            if rem < 1 then rem = 1 end
            return "SM_CHO_THU_LAI_" .. tostring(st.retryN or 1) .. "_" .. tostring(rem) .. "s"
        end
    end

    local ui = U()
    KL3DUI.SetAutoTrain(false)
    local sc = (ui and ui.GetScene) and ui.GetScene() or -1
    local px, py = 0, 0
    if ui and ui.GetPos then px, py = ui.GetPos() end
    if type(AutoRunToTarget) == "function" and px and py and (px > 0 or py > 0) then
        pcall(AutoRunToTarget, px, py)
    end
    st.q = nil
    st.qi = nil
    st.qAt = nil
    st.qWait = nil
    st.qTag = nil
    if ui and ui.NpcClose then ui.NpcClose() end
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end

    st.retryN = (st.retryN or 0) + 1
    local waitSec = tonumber(forceSec)
    if not waitSec or waitSec <= 0 then
        if st.retryN == 1 then waitSec = 60
        elseif st.retryN == 2 then waitSec = 120
        else waitSec = 300 end
    end
    local waitMs = waitSec * 1000
    st.retryAt = tNow
    st.retryDur = waitMs
    st.retryUntil = tNow + waitMs
    st.retryWhy = tostring(why or "")
    st.retryScene = tonumber(sc) or -1
    st.retryWf = nil
    Log(string.format("Chờ thử lại lần %d (%d s) - lý do=%s, map=%d, pos=(%.0f,%.0f)",
        st.retryN, waitSec, st.retryWhy, tonumber(sc) or -1, tonumber(px) or 0, tonumber(py) or 0))
    if GAutoAdapter and GAutoAdapter.LogLoi then
        GAutoAdapter.LogLoi("SM_THU_LAI", string.format(
            "SM thu lai lan %d (%ds): %s, map=%d, pos=(%d,%d)",
            st.retryN, waitSec, st.retryWhy, tonumber(sc) or -1,
            math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0)))
    end
    return "SM_CHO_THU_LAI_" .. tostring(st.retryN) .. "_" .. tostring(waitSec) .. "s"
end

function ModSuMon._FailKhongRoMonPhai(nowMs)
    local st = ModSuMon.State
    st.khongRoPhaiTries = (st.khongRoPhaiTries or 0) + 1
    if st.khongRoPhaiTries >= 5 then
        st.khongRoPhaiTries = 0
        return Stop("KHONG_RO_MON_PHAI")
    end
    return ModSuMon.ChoThuLai("KHONG_RO_MON_PHAI", nowMs)
end

function ModSuMon._MissionsReadOk(extraIdx)
    if not DataPool or type(DataPool.GetPlayerMission_Memo) ~= "function" then return false end
    local ui = U()
    if ui and ui.GetScene and ui.GetScene() < 0 then return false end
    local ok0 = pcall(function() return DataPool:GetPlayerMission_Memo(0) end)
    if not ok0 then return false end
    if extraIdx ~= nil and extraIdx ~= 0 then
        local ok1 = pcall(function() return DataPool:GetPlayerMission_Memo(extraIdx) end)
        if not ok1 then return false end
    end
    return true
end

function ModSuMon._HandleHetLuot(nowMs, rawText, src)
    local st = ModSuMon.State
    local tNow = tonumber(nowMs) or 0
    local ui = U()
    KL3DUI.SetAutoTrain(false)
    if ui and ui.NpcClose then ui.NpcClose() end
    st.q = nil
    st.accepting = nil
    local today = Today()
    local isSecond = false
    if st.hetLuot1At ~= nil then
        local dt = tNow - st.hetLuot1At
        if st.hetLuot1Day == today and dt >= 0 and dt <= 600000 then
            isSecond = true
        end
    end
    if not isSecond then
        st.hetLuot1At = tNow
        st.hetLuot1Day = today
        st.hetLuotWaitAt = tNow
        st.hetLuotWaitUntil = tNow + 60000
        Log("nghi hết lượt ngày (lần 1, nguồn=" .. tostring(src or "?") .. "), chờ 60 s hỏi lại NPC. Nguyên văn: ", tostring(rawText or ""))
        return "SM_CHO_XAC_NHAN_HET_LUOT_60s"
    end
    Log("xác nhận hết lượt ngày (lần 2, nguồn=" .. tostring(src or "?") .. "). Nguyên văn: ", tostring(rawText or ""))
    st.hetLuot1At = nil
    st.hetLuot1Day = nil
    st.hetLuotWaitAt = nil
    st.hetLuotWaitUntil = nil
    return Stop("HET_LUOT_NGAY")
end

-- PB-01d: Bù giờ khi bị phó bản chen lượt.
-- KHÔNG bù: wait15Until, wait15TryAt (khung chờ 15 phút là hạn thật của server).
-- Lưu ý: phó bản phái Sư Môn có thể tự đóng/hết giờ phía server; Auto chỉ bù giới hạn của chính mình.
function ModSuMon.BuGio(dt, nowMs)
    local st = ModSuMon.State
    if not st or not Q or not Q.ShiftTimers then return end
    Q.ShiftTimers(st, { "fbOutWaitAt", "returnAt", "acceptAt", "fbPortalAt", "fbPortalLast", "fbExitRunAt", "retGoneAt", "khongRoTu" }, dt, nowMs)
    local qs = st.qState
    if type(qs) == "table" then
        if qs.fbWaitDone ~= nil and Q.IsRealMap then
            local ui = U()
            local scNow = (ui and ui.GetScene) and ui.GetScene() or -1
            if Q.IsRealMap(scNow) == true then
                qs.fbWaitDone = nil
                qs.fbFromSc = nil
            end
        end
        Q.ShiftTimers(qs, { "gatherLastIncAt", "fbInAt", "fbAbandonWait", "fbWaitDone", "vpNgoaiAt", "khoAt", "foundItemAt", "fbPortalAt", "fbPortalLast", "fbExitRunAt" }, dt, nowMs)
        if type(qs.gTarget) == "table" then
            Q.ShiftTimers(qs.gTarget, { "progAt", "moveAt", "startAt", "lostAt", "lastAt" }, dt, nowMs)
        end
        if type(qs.gPatrol) == "table" then
            Q.ShiftTimers(qs.gPatrol, { "at" }, dt, nowMs)
        end
    end
end

-- ---------------------------------------------------------------------------
-- Tiện ích chung: sổ Q, hộp thoại, Core EventSend, túi đồ, tiền, pet
-- ---------------------------------------------------------------------------
local function BookSig(list)
    local parts = {}
    for _, m in ipairs(list or {}) do
        table.insert(parts, tostring(m.idx) .. ":" .. tostring(m.id) .. ":" .. (m.done and "1" or (m.fail and "2" or "0")))
    end
    return table.concat(parts, "|")
end

local function FindSM(list, sect)
    local info = sect and SECT_BY_SC[sect] or nil
    local wantScript = info and info.script or -1
    if wantScript > 0 then
        for _, m in ipairs(list) do
            if m.id == wantScript then return m end
        end
    end
    for _, m in ipairs(list) do
        if m.id and SECT_SCRIPTS[m.id] then return m end
    end
    local wantName = U().GL(U().ToGame("Nhiệm vụ Sư Môn"))
    for _, m in ipairs(list) do
        if Trim(U().GL(m.name)) == wantName then return m end
    end
    return nil
end

local function LogNewQuest(m, qType)
    Log("[SM] Q mới loại=" .. tostring(qType) ..
        " script=" .. tostring(m.id) ..
        " v2=" .. tostring(m.v2) ..
        " v5=" .. tostring(m.v5) ..
        " v6=" .. tostring(m.v6) ..
        " v7=" .. tostring(m.v7) ..
        " memo=", tostring(m.memo or ""))
end

local function ReadDialogText()
    -- Không gọi ModQBang._ReadQuestWindowText / GetMissionInfo_*: gây C++ SEH 0xE06D7363 (19/12).
    return Q.OptionsText()
end

function ModSuMon._IsGiverDialogOpen(sect)
    local ui = U()
    if not ui or not ui.NpcDialogOpen or not ui.NpcDialogOpen() then return false end
    if sect ~= nil and ui.GetScene and ui.GetScene() ~= sect then return false end
    local g = sect and ModSuMon.GIVER[sect] or nil
    if g then
        local sameByName = false
        if ui.Fn then
            local fnDlg = ui.Fn("GetDialogNpcName")
            if fnDlg then
                local okD, dName = pcall(fnDlg)
                if okD and type(dName) == "string" and dName ~= "" then
                    local wantG = ui.ToGame(g.npc)
                    if ui.GL(dName) == ui.GL(wantG) or string.find(ui.GL(dName), ui.GL(wantG), 1, true) then
                        sameByName = true
                    else
                        return false
                    end
                end
            end
        end
        local info = SECT_BY_SC[sect]
        local sectScript = info and info.script or -1
        local hasSect, hasDichTram = false, false
        for _, o in ipairs(ui.NpcOptions()) do
            if sectScript > 0 and o.script == sectScript then hasSect = true end
            if o.script == 990010 then hasDichTram = true end
        end
        if hasDichTram and not hasSect then return false end
        if not sameByName and ui.GetPos then
            local px, py = ui.GetPos()
            if (px ~= 0 or py ~= 0) and ui.Dist(px, py, g.x, g.y) > 12 then
                return false
            end
        end
    end
    return true
end

function ModSuMon._MarkAcceptClick(nowMs)
    local st = ModSuMon.State
    local ui = U()
    local sm = ui and ui._lastSysMsg or nil
    st.acceptClickAt = tonumber(nowMs) or 0
    local osNow = 0
    if os and type(os.time) == "function" then pcall(function() osNow = tonumber(os.time()) or 0 end) end
    st.acceptClickOs = osNow
    st.acceptClickSysRef = sm or false
    st.acceptClickSysSeq = (type(sm) == "table" and tonumber(sm.seq)) or (ui and tonumber(ui._sysMsgSeq)) or 0
    st.acceptClickSysAt = (type(sm) == "table" and tonumber(sm.at)) or 0
    st.acceptClickSysText = (type(sm) == "table" and tostring(sm.text or "")) or ""
end

local function ConsumeSysMsg(keyUtf8, maxSec)
    local st = ModSuMon.State
    local ui = U()
    if not ui then return false, nil end
    if st.acceptClickAt == nil then return false, nil end
    local cur = ui._lastSysMsg
    if type(cur) ~= "table" or type(cur.text) ~= "string" or cur.text == "" then return false, nil end
    if cur == st.acceptClickSysRef then
        local cSeq = tonumber(cur.seq) or 0
        local cAt = tonumber(cur.at) or 0
        if cSeq <= (st.acceptClickSysSeq or 0) and cAt <= (st.acceptClickSysAt or 0) and cur.text == (st.acceptClickSysText or "") then
            return false, nil
        end
    end
    if cur.seq ~= nil and st.acceptClickSysSeq ~= nil and tonumber(cur.seq) <= st.acceptClickSysSeq then
        return false, nil
    end
    local cAt = tonumber(cur.at) or 0
    if cAt > 0 then
        if (st.acceptClickOs or 0) > 0 and cAt < st.acceptClickOs then return false, nil end
        if (st.acceptClickSysAt or 0) > 0 and cAt < st.acceptClickSysAt then return false, nil end
        local osNow = 0
        if os and type(os.time) == "function" then pcall(function() osNow = tonumber(os.time()) or 0 end) end
        if osNow > 0 and (osNow - cAt) > (tonumber(maxSec) or 10) then return false, nil end
    end
    if Q.HasKey(cur.text, { keyUtf8 }) then
        local raw = cur.text
        cur.text = ""
        return true, raw
    end
    return false, nil
end

local function CheckRefusal(nowMs, sect)
    if ModSuMon._IsGiverDialogOpen(sect) then
        local txt = ReadDialogText()
        if Q.HasKey(txt, { "60 lần" }) then
            return "HET_LUOT_NGAY", txt, "hop_thoai"
        end
        if Q.HasKey(txt, { "15 phút" }) then
            return "CHO_15_PHUT", txt, "hop_thoai"
        end
    end
    local ok60, raw60 = ConsumeSysMsg("60 lần", 10)
    if ok60 then
        return "HET_LUOT_NGAY", raw60, "he_thong"
    end
    local ok15, raw15 = ConsumeSysMsg("15 phút", 10)
    if ok15 then
        return "CHO_15_PHUT", raw15, "he_thong"
    end
    return nil, nil, nil
end

local function EnterWait15(nowMs, why)
    local st = ModSuMon.State
    if not st.wait15Until or nowMs >= st.wait15Until then
        st.wait15Until = nowMs + 960000
        Log("chờ 15 phút (" .. tostring(why or "game") .. "), thử lại mỗi 60 s (tối đa 16 phút).")
    end
    st.wait15TryAt = nowMs
    st.accepting = nil
end

local function ClickOption(npc, o, nowMs)
    if not o then return false end
    local ui = U()
    local mem = ModSuMon.Mem
    local st = ModSuMon.State
    if mem.coreEvt2 ~= false and o.kind == "id" and npc and npc.sid and npc.sid >= 0 and ui.EventClick then
        local isProbe = (mem.coreEvt2 == nil)
        local beforeOpts = isProbe and Q.OptionsText() or nil
        local beforeBook = isProbe and BookSig(Q.ReadMissions()) or nil
        local okEvt, resEvt = ui.EventClick(npc.sid, o.script, o.opt)
        if okEvt then
            if isProbe and not st.evtProbe then
                st.evtProbe = { at = nowMs, opts = beforeOpts, book = beforeBook }
            end
            return true
        elseif isProbe and (resEvt == "NO_CORE" or resEvt == "OFF" or string.sub(tostring(resEvt or ""), 1, 3) == "TAT") then
            mem.coreEvt2 = false
            mem.coreEvt2Close = 0
            Log("Core EventSend không chạy (" .. tostring(resEvt) .. "), chuyển sang QuestFrameOptionClicked.")
        end
    end
    return ui.NpcClick(o.i, o.script, o.opt)
end

local function CheckEvtProbe(nowMs)
    local st = ModSuMon.State
    local p = st.evtProbe
    if not p then return end
    if nowMs >= p.at and (nowMs - p.at) < 1500 then return end
    st.evtProbe = nil
    local ui = U()
    local dlgOpen = ui.NpcDialogOpen()
    local curOpts = dlgOpen and Q.OptionsText() or ""
    local hasErr = dlgOpen and (string.find(ui.GL(curOpts), "got error", 1, true) ~= nil)
    local bookChanged = (BookSig(Q.ReadMissions()) ~= p.book)
    if hasErr then
        ModSuMon.Mem.coreEvt2 = false
        ModSuMon.Mem.coreEvt2Close = 0
        Log("Core EventSend bị Got Error sau 1,5 s, chuyển sang QuestFrameOptionClicked.")
    elseif bookChanged or (dlgOpen and curOpts ~= p.opts) then
        ModSuMon.Mem.coreEvt2 = true
        ModSuMon.Mem.coreEvt2Close = 0
        Log("Core EventSend hoạt động.")
    elseif not dlgOpen then
        local n = (ModSuMon.Mem.coreEvt2Close or 0) + 1
        ModSuMon.Mem.coreEvt2Close = n
        if n >= 3 then
            ModSuMon.Mem.coreEvt2 = false
            Log("Core EventSend: hộp đóng 3 lần liền mà sổ Q không đổi, chuyển sang QuestFrameOptionClicked.")
        end
    else
        ModSuMon.Mem.coreEvt2 = false
        ModSuMon.Mem.coreEvt2Close = 0
        Log("Core EventSend không đổi hộp thoại/sổ Q sau 1,5 s, chuyển sang QuestFrameOptionClicked.")
    end
end

local function ClickWhereOpt(npc, pred, nowMs)
    for _, o in ipairs(U().NpcOptions()) do
        if pred(o) then
            ClickOption(npc, o, nowMs)
            return o
        end
    end
    return nil
end

local function ClickWhereOptDirect(pred, idxMinus1)
    for _, o in ipairs(U().NpcOptions()) do
        if pred(o) then
            -- iAuto: QuestFrameOptionClicked(-1, script, opt); lần đầu dùng chỉ số dòng, lần sau dùng -1
            U().NpcClick(idxMinus1 and -1 or o.i, o.script, o.opt)
            return o
        end
    end
    return nil
end

local function ClickScriptOrKeys(npc, scriptId, rawName, keyGroups, nowMs)
    if scriptId and scriptId > 0 then
        local o = ClickWhereOpt(npc, function(x) return x.script == scriptId end, nowMs)
        if o then return o end
    end
    if rawName and rawName ~= "" then
        local o = ClickWhereOpt(npc, function(x) return string.find(x.text or "", rawName, 1, true) ~= nil end, nowMs)
        if o then return o end
    end
    for _, g in ipairs(keyGroups or {}) do
        local o = ClickWhereOpt(npc, function(x) return Q.HasKey(x.text or "", g) end, nowMs)
        if o then return o end
    end
    return nil
end

local function ExtractTag(memo, openTag, closeTag)
    local v = Q.Between(memo, openTag, closeTag)
    if not v or v == "" then
        v = Q.Between(memo, openTag, "#")
    end
    return v and Trim(v) or ""
end

local function FindBagByDefId(defId)
    if not defId or defId <= 0 then return nil, nil end
    if ModQBang and type(ModQBang._FindItemAllBags) == "function" then
        local ok, slot, act = pcall(ModQBang._FindItemAllBags, defId, nil, nil)
        if ok and slot ~= nil then return slot, act end
    end
    local ui = U()
    local mx = (ui.BagMax and ui.BagMax()) or 60
    for i = 0, mx - 1 do
        local act = ui.BagAction(i)
        if act and ui.ActionId(act) > 0 and ui.BagItemDefId and ui.BagItemDefId(act, i) == defId then
            return i, act
        end
    end
    return nil, nil
end

local function CountBagByDefId(defId)
    if not defId or defId <= 0 then return 0 end
    local ui = U()
    local bagMax = (ui.BagMax and ui.BagMax()) or 60
    local hasCore = (type(KL3D_BagItemParam) == "function")
    local lim = hasCore and 254 or math.max(bagMax - 1, 149)
    local total = 0
    for i = 0, lim do
        local def = 0
        local act = nil
        local skip = false
        if hasCore then
            local ok, raw = pcall(KL3D_BagItemParam, tostring(i))
            if ok and type(raw) == "string" then
                if string.sub(raw, 1, 3) == "OK|" then
                    local _, _, idStr = string.find(raw, "^OK|(%-?%d+)|")
                    if idStr then def = tonumber(idStr) or 0 end
                elseif raw == "EMPTY" or string.sub(raw, 1, 5) == "EMPTY" then
                    skip = true
                elseif i >= bagMax then
                    skip = true
                end
            elseif i >= bagMax then
                skip = true
            end
        end
        if not skip then
            if def == defId then
                act = ui.BagAction(i)
                local k = (act and ui.ItemNum and ui.ItemNum(act)) or 1
                if k < 1 then k = 1 end
                total = total + k
            elseif def == 0 and i < bagMax then
                act = ui.BagAction(i)
                if act and ui.ActionId(act) > 0 and ui.BagItemDefId and ui.BagItemDefId(act, i) == defId then
                    local k = (ui.ItemNum and ui.ItemNum(act)) or 1
                    if k < 1 then k = 1 end
                    total = total + k
                end
            end
        end
    end
    return total
end

local function MyMoney()
    if ModQBang and type(ModQBang._TienCo) == "function" then
        local ok, total = pcall(ModQBang._TienCo)
        if ok and total ~= nil then return total end
    end
    if not (Player and type(Player.GetData) == "function") then return nil end
    local ok1, m1 = pcall(function() return tonumber(Player:GetData("MONEY")) end)
    local ok2, m2 = pcall(function() return tonumber(Player:GetData("MONEY_JZ")) end)
    local v1 = (ok1 and m1 and m1 >= 0) and m1 or nil
    local v2 = (ok2 and m2 and m2 >= 0) and m2 or nil
    if v1 == nil and v2 == nil then return nil end
    return (v1 or 0) + (v2 or 0)
end

local function BoothOpen()
    if ModQBang and type(ModQBang._BoothOpen) == "function" then
        local ok, v = pcall(ModQBang._BoothOpen)
        if ok then return v and true or false end
    end
    if type(EnumAction) == "function" then
        local ok, act = pcall(EnumAction, 0, "boothitem")
        if ok and act ~= nil and U().ActionId(act) > 0 then return true end
    end
    return false
end

local function BuyBoothItem(matchFn, qty)
    if ModQBang and type(ModQBang._BuyBooth) == "function" then
        return ModQBang._BuyBooth(matchFn, qty)
    end
    local ui = U()
    local buyQty = math.max(1, tonumber(qty) or 1)
    local itemsRead = 0
    for i = 0, 59 do
        local ok, act = pcall(EnumAction, i, "boothitem")
        if not ok or act == nil then break end
        if ui.ActionId(act) > 0 then
            itemsRead = itemsRead + 1
            local nm = ""
            pcall(function() nm = tostring(act:GetName() or "") end)
            if nm ~= "" and matchFn(nm) then
                if type(KL3D_ShopBuy) == "function" then
                    local okb, rb = pcall(KL3D_ShopBuy, tostring(i), tostring(buyQty))
                    if okb and type(rb) == "string" and string.sub(rb, 1, 2) == "OK" then return nm, itemsRead, nil end
                end
                local clicked = false
                for _ = 1, buyQty do
                    if ui.ClickAction and ui.ClickAction(act, "Sub") then clicked = true end
                end
                if clicked then return nm, itemsRead, nil end
            end
        end
    end
    return nil, itemsRead, nil
end

local function PetCountSafe()
    if not (Pet and type(Pet.GetPet_Count) == "function") then return 0 end
    local n = 0
    pcall(function() n = tonumber(Pet:GetPet_Count()) or 0 end)
    if n < 0 then n = 0 end
    if n > 10 then n = 10 end
    return n
end

local function FindPetIndexByName(rawName)
    local want = Trim(rawName or "")
    if want == "" then return -1 end
    local wantLow = U().GL(want)
    local cnt = PetCountSafe()
    for i = 0, cnt - 1 do
        local nm = ""
        pcall(function()
            if Pet and type(Pet.GetPetList_Appoint) == "function" then
                nm = tostring(Pet:GetPetList_Appoint(i) or "")
            end
        end)
        if nm == "" then
            pcall(function()
                if Pet and type(Pet.GetName) == "function" then
                    nm = tostring(Pet:GetName(i) or "")
                end
            end)
        end
        local nmTrim = Trim(nm)
        if nmTrim ~= "" then
            if nmTrim == want or U().GL(nmTrim) == wantLow or string.find(U().GL(nmTrim), wantLow, 1, true) then
                return i
            end
        end
    end
    return -1
end

local function HasPetNamed(rawName)
    if not rawName or Trim(rawName) == "" then return false end
    local wantLow = U().GL(Trim(rawName))
    if U().MyPetNames then
        local names = U().MyPetNames()
        for nm, _ in pairs(names) do
            if string.find(U().GL(nm), wantLow, 1, true) then return true end
        end
    end
    return FindPetIndexByName(rawName) >= 0
end

local function SafeTalk(x, y, scene, nameUtf8OrRaw, raw, nowMs, key, near)
    local ui = U()
    if ui.NpcDialogOpen() then
        local curSc = ui.GetScene()
        local px, py = ui.GetPos()
        local isOther = false
        if curSc ~= scene then
            isOther = true
        elseif px == 0 and py == 0 then
            local info = SECT_BY_SC[scene]
            local sectScript = info and info.script or -1
            local hasSect, hasDichTram = false, false
            for _, o in ipairs(ui.NpcOptions()) do
                if sectScript > 0 and o.script == sectScript then hasSect = true end
                if o.script == 990010 then hasDichTram = true end
            end
            if hasDichTram and not hasSect then
                isOther = true
            end
        elseif ui.Dist(px, py, x, y) > ((near or 6) + 2) then
            -- Nếu hộp thoại đang mở ĐÚNG tên NPC cần nói chuyện (VD map Mộ Dung 435 toạ độ đọc lệch) -> không coi là hộp khác!
            local sameDlg = false
            if nameUtf8OrRaw and nameUtf8OrRaw ~= "" and ui.Fn then
                local fnDlg = ui.Fn("GetDialogNpcName")
                if fnDlg then
                    local okD, dName = pcall(fnDlg)
                    if okD and type(dName) == "string" and dName ~= "" then
                        local wantG = raw and nameUtf8OrRaw or ui.ToGame(nameUtf8OrRaw)
                        if ui.GL(dName) == ui.GL(wantG) or string.find(ui.GL(dName), ui.GL(wantG), 1, true) then
                            sameDlg = true
                        end
                    end
                end
            end
            if not sameDlg then
                isOther = true
            end
        end
        if isOther then
            local npcG = nil
            if nameUtf8OrRaw and nameUtf8OrRaw ~= "" then
                npcG = raw and nameUtf8OrRaw or ui.ToGame(nameUtf8OrRaw)
            end
            local _, m = GAutoAdapter.MoveTo(x, y, scene, nowMs, 3, npcG)
            if m == "KET_CUNG" then return "KET_CUNG" end
            if m ~= "ARRIVED" then return "DI_" .. tostring(m) end
            -- Nếu MoveTo báo ARRIVED vì đã tự nói chuyện mở đúng NPC (toạ độ đọc lệch) -> trả OPEN luôn!
            if ui.NpcDialogOpen() then return "OPEN" end
            return "HOP_KHAC"
        end
    end
    if raw then
        return Q.TalkAtRaw(x, y, scene, nameUtf8OrRaw, nowMs, key, near)
    end
    return Q.TalkAt(x, y, scene, nameUtf8OrRaw, nowMs, key, near)
end

local function TalkGiver(sect, nowMs)
    local g = ModSuMon.GIVER[sect]
    local ui = U()
    -- Nếu đang đứng ở map phái mà thấy NPC giao Q trong tầm nhìn ở toạ độ khác (VD phái mới lệch vài ô),
    -- tự cập nhật toạ độ thật từ Core để chạy thẳng tới đúng NPC thay vì kẹt.
    if g and ui and ui.GetScene and ui.GetScene() == sect and ui.NpcFind and ui.GetPos then
        local px, py = ui.GetPos()
        local fn = ui.NpcFind(ui.ToGame(g.npc), px or g.x, py or g.y, 200)
        if fn and fn.x and fn.y and (fn.x > 0 or fn.y > 0) then
            local fx, fy = math.floor(fn.x + 0.5), math.floor(fn.y + 0.5)
            if ui.Dist(fx, fy, g.x, g.y) > 3 then
                Log(string.format("Cap nhat toa do NPC giao Q map %d: (%d,%d) -> (%d,%d)", sect, g.x, g.y, fx, fy))
                g.x, g.y = fx, fy
            end
        end
    end
    local r = SafeTalk(g.x, g.y, sect, g.npc, false, nowMs, "su_mon")
    if r == "KHONG_THAY_NPC" then
        local st = ModSuMon.State
        if not st.noGiverLogAt or nowMs < st.noGiverLogAt or (nowMs - st.noGiverLogAt) >= 15000 then
            st.noGiverLogAt = nowMs
            local px, py = 0, 0
            if ui and ui.GetPos then px, py = ui.GetPos() end
            local rx, ry = -1, -1
            pcall(function() if Player and Player.GetPos then rx, ry = Player:GetPos() end end)
            local sw, sh = -1, -1
            pcall(function() if type(GetSceneSize) == "function" then sw, sh = GetSceneSize() end end)
            Log(string.format("KHONG_THAY_NPC giao Q '%s' tai (%d,%d) map %d | pos=(%.1f,%.1f) raw=(%.1f,%.1f) size=(%s,%s)",
                tostring(g.npc), g.x, g.y, sect, tonumber(px) or 0, tonumber(py) or 0,
                tonumber(rx) or -1, tonumber(ry) or -1, tostring(sw), tostring(sh)))
            if ui and ui.ListNpcs then
                local near = {}
                for _, n in ipairs(ui.ListNpcs()) do
                    if n.name and n.name ~= "" then
                        table.insert(near, string.format("%s(%.0f,%.0f)", tostring(n.name), tonumber(n.x) or 0, tonumber(n.y) or 0))
                        if table.getn(near) >= 20 then break end
                    end
                end
                if table.getn(near) > 0 then
                    Log("NPC quanh nhan vat map " .. tostring(sect) .. ": ", table.concat(near, "; "))
                else
                    Log("NPC quanh nhan vat map " .. tostring(sect) .. ": (trong)")
                end
            end
        end
    end
    local npc = nil
    if r == "OPEN" then
        local info = SECT_BY_SC[sect]
        local sectScript = info and info.script or -1
        local hasSect, hasDichTram = false, false
        for _, o in ipairs(U().NpcOptions()) do
            if sectScript > 0 and o.script == sectScript then hasSect = true end
            if o.script == 990010 then hasDichTram = true end
        end
        if not hasSect and hasDichTram then
            return "HOP_KHAC", nil
        end
        npc = U().NpcFind(U().ToGame(g.npc), g.x, g.y, 10) or U().NpcFind("", g.x, g.y, 6)
    end
    return r, npc
end

local function AbandonSM(m, why, nowMs)
    local st = ModSuMon.State
    KL3DUI.SetAutoTrain(false)
    local okCore = false
    if m and m.id and m.id > 0 and U().MissionAbandon then
        okCore = U().MissionAbandon(m.id)
    end
    if not okCore and m and DataPool and type(DataPool.Mission_Abnegate_Popup) == "function" then
        pcall(function() DataPool:Mission_Abnegate_Popup(m.idx, m.name) end)
        Q.Call("MessageBox_Self_OK_Clicked")
    end
    Log("hủy Q (" .. tostring(why) .. (okCore and ", Core" or ", UI") .. "): ", m and m.name or "")
    st.curKey = nil
    st.seenKey = nil
    st.qState = nil
    st.returning = nil
    st.retTries = 0
    -- Không ép chờ 15 phút / 60 giây trước khi thử nhận: chờ 1,5 s cho game xóa Q xong rồi nhận lại ngay
    -- (nếu server có khóa 15 phút thì Accept -> CheckRefusal sẽ tự vào EnterWait15).
    st.afterAbandonUntil = nowMs + 1500
    return "SM_HUY_" .. tostring(why)
end

local SM_LOI_WHY = {
    TIM_VAT_MUA_HUT = true,
    KHAI_QUANG_HUT = true,
    DUA_THU_HUT = true,
    KHONG_VAO_DUOC_VUNG = true,
    DUNG_VP_HUT = true,
    FB_QUA_10_PHUT = true,
    FB_KHONG_XONG = true,
    THU_THAP_QUA_20_PHUT = true,
}

local function AbandonOrStop(m, why, detail, nowMs)
    if C.Huy then
        if why and SM_LOI_WHY[why] and GAutoAdapter and GAutoAdapter.LogLoi then
            local sc = U().GetScene()
            local px, py = U().GetPos()
            GAutoAdapter.LogLoi("SM_HUY_Q", string.format(
                "Huy Q: %s, id=%s, map=%d, dung=(%d,%d), Q=",
                tostring(why), tostring(m and m.id), tonumber(sc) or -1,
                math.floor(tonumber(px) or 0), math.floor(tonumber(py) or 0)) .. tostring((m and m.name) or ""))
        end
        return AbandonSM(m, why, nowMs)
    end
    if detail and detail ~= "" then Log(detail, "") end
    if ModSuMon._STOP_ALLOWED[why] then
        return Stop(why)
    end
    ModSuMon.State.retryResetQState = true
    return ModSuMon.ChoThuLai(why, nowMs, 300)
end

local function IsSkipAim(aim, sect)
    if not aim or not aim.name or aim.name == "" then return false end
    local lowName = U().GL(aim.name)
    for _, sk in ipairs(C.SKIP_AIM_NPC or {}) do
        local skG = U().GL(U().ToGame(sk))
        if skG ~= "" and string.find(lowName, skG, 1, true) then return true end
    end
    if GAutoAdapter and GAutoAdapter.MON_PHAI then
        for _, mp in pairs(GAutoAdapter.MON_PHAI) do
            if mp and mp.name then
                local mpG = U().GL(U().ToGame(mp.name))
                if mpG ~= "" and string.find(lowName, mpG, 1, true) then return true end
            end
        end
    end
    local g = sect and ModSuMon.GIVER[sect] or nil
    if g and g.npc then
        local gLow = U().GL(U().ToGame(g.npc))
        if gLow ~= "" and string.find(lowName, gLow, 1, true) then return true end
    end
    return false
end

-- Chuyển byte VISCII chữ thường có dấu sang ASCII không dấu (phục vụ so tên map)
local VASCII = {
    [161]="a",[162]="a",[163]="a",[164]="a",[165]="a",[166]="a",[167]="a",[198]="a",[199]="a",[213]="a",[224]="a",[225]="a",[226]="a",[227]="a",[228]="a",[229]="a",[231]="a",
    [168]="e",[169]="e",[170]="e",[171]="e",[172]="e",[173]="e",[174]="e",[232]="e",[233]="e",[234]="e",[235]="e",
    [184]="i",[236]="i",[237]="i",[238]="i",[239]="i",
    [175]="o",[176]="o",[177]="o",[178]="o",[181]="o",[182]="o",[183]="o",[189]="o",[190]="o",[222]="o",[242]="o",[243]="o",[244]="o",[245]="o",[246]="o",[247]="o",[254]="o",
    [209]="u",[215]="u",[216]="u",[223]="u",[230]="u",[241]="u",[248]="u",[249]="u",[250]="u",[251]="u",[252]="u",
    [207]="y",[214]="y",[219]="y",[220]="y",[253]="y",
    [240]="d",
}

local function FoldMapName(s)
    local low = U().GL(tostring(s or ""))
    if low == "" then return "" end
    local out = {}
    local n = string.len(low)
    for i = 1, n do
        local b = string.byte(low, i)
        table.insert(out, VASCII[b] or string.sub(low, i, i))
    end
    local r = table.concat(out)
    r = string.gsub(r, "^%s+", "")
    r = string.gsub(r, "%s+$", "")
    r = string.gsub(r, "%d+$", "")
    r = string.gsub(r, "%s+$", "")
    r = string.gsub(r, "%s+", " ")
    return r
end

local function ExtractAfterKey(memo, keyUtf8, tag, strictNear)
    local s = tostring(memo or "")
    local low = U().GL(s)
    local keyG = U().GL(U().ToGame(keyUtf8))
    if keyG == "" then return nil end
    local pKey = string.find(low, keyG, 1, true)
    if not pKey then return nil end
    local pTag = nil
    local searchPos = pKey
    while searchPos do
        local tryTag = string.find(s, tag, searchPos, true)
        if not tryTag then break end
        if (tryTag - searchPos) <= 20 then
            pTag = tryTag
            break
        end
        local nextKey = string.find(low, keyG, searchPos + string.len(keyG), true)
        if nextKey and nextKey < tryTag then
            searchPos = nextKey
        elseif strictNear then
            break
        else
            pTag = tryTag
            break
        end
    end
    if not pTag then return nil end
    local pW = string.find(s, "#W", pTag + 2, true)
    local raw = pW and string.sub(s, pTag + 2, pW - 1) or string.sub(s, pTag + 2)
    raw = Trim(raw)
    if raw == "" then return nil end
    return raw
end

local function MemoSectName(memo)
    return ExtractAfterKey(memo, "phái", "#G", true) or ExtractAfterKey(memo, "tại", "#Y", false)
end

local function SceneByName(rawName)
    local want = FoldMapName(rawName)
    if want == "" then return nil end
    if ModSuMon.SECT_NAME_SCENE and ModSuMon.SECT_NAME_SCENE[want] ~= nil then
        return ModSuMon.SECT_NAME_SCENE[want]
    end
    for sc = 9, 17 do
        local nm = FoldMapName(Q.SceneName(sc))
        if nm ~= "" and nm == want then return sc end
    end
    local scenes = (KLMapGraph and KLMapGraph.Scenes) or nil
    if scenes then
        for sc, name in pairs(scenes) do
            local g = (U().ToGame and U().ToGame(name)) or name
            local nm = FoldMapName(g)
            if nm ~= "" and nm == want then return sc end
        end
    end
    for sc = 9, 17 do
        local nm = FoldMapName(Q.SceneName(sc))
        if nm ~= "" and (string.find(want, nm, 1, true) or string.find(nm, want, 1, true)) then
            return sc
        end
    end
    if scenes then
        for sc, name in pairs(scenes) do
            local g = (U().ToGame and U().ToGame(name)) or name
            local nm = FoldMapName(g)
            if nm ~= "" and (string.find(want, nm, 1, true) or string.find(nm, want, 1, true)) then
                return sc
            end
        end
    end
    return nil
end

local function NormalizeScene(sc, memo, sect)
    if sc == nil or sc < 0 then return sect end
    if ModSuMon.SERVER_SCENE and ModSuMon.SERVER_SCENE[sc] ~= nil then
        return ModSuMon.SERVER_SCENE[sc]
    end
    -- 47e (review tổng mục 4): số 0..17 (thành + 9 phái gốc, server = client) và map đã biết thì giữ nguyên, không đoán theo memo
    if sc <= 17 then return sc end
    if KLMapGraph and KLMapGraph.Known and KLMapGraph.Known[sc] then return sc end
    if KLMapGraph and KLMapGraph.Scenes and KLMapGraph.Scenes[sc] then return sc end
    if GAutoAdapter and GAutoAdapter.KL_SECT and GAutoAdapter.KL_SECT[sc] then return sc end
    local kq = SceneByName(MemoSectName(memo))
    if kq ~= nil then
        ModSuMon.SERVER_SCENE[sc] = kq
        LogOnce("srv_learn:" .. tostring(sc), "[SM] map server " .. tostring(sc) .. " = map " .. tostring(kq) .. " (theo tên phái trong memo)")
        return kq
    end
    LogOnce("srv_unk:" .. tostring(sc), "[SM] không rõ map server " .. tostring(sc) .. ", memo: ", tostring(memo or ""))
    return sc
end

-- 47e (review tổng mục 5): đổi số map server -> client đúng 1 lần cho mỗi điểm
-- (VD server 250 -> 201 Tát Mã Nhĩ Hãn; đổi lần 2 sẽ thành 158 Thánh Thú Sơn)
local function NormAim(a, memo, sect)
    if not a then return nil end
    if not a.norm then
        a.scene = NormalizeScene(a.scene, memo, sect)
        a.norm = true
    end
    return a.scene
end

local function FilterAims(memo, sect)
    local all = Q.AllAims(memo)
    local kept = {}
    for _, a in ipairs(all) do
        if not IsSkipAim(a, sect) then
            NormAim(a, memo, sect)
            table.insert(kept, a)
        end
    end
    return kept, all
end

local function SpecialAimOverride(memo, aim, sect)
    if string.find(memo or "", "#{GGSM_160624_10}", 1, true) then
        return { x = 96, y = 52, scene = (aim and aim.scene >= 0) and aim.scene or sect, name = aim and aim.name or "" }
    end
    if string.find(memo or "", "#{THSM_190727_1}", 1, true) then
        return { x = 160, y = 51, scene = (aim and aim.scene >= 0) and aim.scene or sect, name = aim and aim.name or "" }
    end
    return aim
end

-- ---------------------------------------------------------------------------
-- Phân loại Q theo Variable(i, 1), dự phòng từ khoá memo như iAuto
-- ---------------------------------------------------------------------------
local function ClassifyQuest(m)
    local v1 = tonumber(m.v1) or -1
    if v1 >= 1 and v1 <= 9 then return v1 end
    local memo = m.memo or ""
    if Q.HasKey(memo, { "tìm và thu thập", "điểm nhắc nhở màu vàng", "tìm điểm chỉ dẫn màu vàng", "tìm được điểm nhắc nhở màu vàng", "tìm điểm chỉ thị màu vàng" }) then return 6 end
    if Q.HasKey(memo, { "có thể dùng kỹ năng" }) then return 0 end
    if Q.HasKey(memo, { "tưới nước", "công cụ vẽ vật thực" }) then return 3 end
    if Q.HasKey(memo, { "phó bản", "phuban" }) then return 4 end
    if Q.HasKey(memo, { "huyền vũ đảo" }) then return 5 end
    if Q.HasKey(memo, { "có thể mua tại", "mua tại" }) then return 1 end
    if Q.HasKey(memo, { "đã lâu không gặp", "đưa thư", "giao thư", "gửi thư" }) then return 2 end
    if Q.HasKey(memo, ModSuMon.FIGHT_KEYS) or Q.HasKey(m.name or "", ModSuMon.FIGHT_KEYS) then return 9 end
    if Q.ParseAim(memo) then return 2 end
    return -1
end

-- ---------------------------------------------------------------------------
-- Nhận Q
-- ---------------------------------------------------------------------------
local function Accept(sect, list, nowMs)
    local st = ModSuMon.State
    local info = SECT_BY_SC[sect]
    KL3DUI.SetAutoTrain(false)

    -- Kiểm tra giới hạn số vòng đặt trên GUI
    local limit = tonumber(C.SoVong) or 0
    if limit > 0 and CurrentRounds() >= limit then
        return Stop("DU_VONG")
    end

    if st.afterAbandonUntil then
        if nowMs < st.afterAbandonUntil then
            return "SM_CHO_SAU_HUY"
        end
        st.afterAbandonUntil = nil
    end

    -- Đang chờ khung 15 phút
    if st.wait15Until then
        if nowMs < st.wait15Until then
            if st.wait15TryAt and nowMs >= st.wait15TryAt and (nowMs - st.wait15TryAt) < 60000 then
                local g = ModSuMon.GIVER[sect]
                if g then
                    local ui = U()
                    local px, py = ui.GetPos()
                    if ui.GetScene() ~= sect or ui.Dist(px, py, g.x, g.y) > 8 then
                        local _, mv = GAutoAdapter.MoveTo(g.x, g.y, sect, nowMs, 3)
                        if mv == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
                        return "SM_CHO_15_PHUT_VE_" .. tostring(mv)
                    end
                end
                return "SM_CHO_15_PHUT"
            end
            st.wait15TryAt = nowMs
        else
            st.wait15Until = nil
            st.wait15TryAt = nil
            st.tries = (st.tries or 0) + 1
            Log("hết 16 phút chờ nhận lại Q (lần hụt " .. tostring(st.tries) .. "/5).")
            if st.tries >= 5 then return ModSuMon.ChoThuLai("KHONG_NHAN_DUOC", nowMs) end
        end
    end

    local r, npc = TalkGiver(sect, nowMs)
    if r == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
    if r ~= "OPEN" then return "SM_NHAN_" .. r end

    local ref, refRaw, refSrc = CheckRefusal(nowMs, sect)
    if ref == "HET_LUOT_NGAY" then
        return ModSuMon._HandleHetLuot(nowMs, refRaw, refSrc)
    elseif ref == "CHO_15_PHUT" then
        U().NpcClose()
        EnterWait15(nowMs, "NPC báo 15 phút")
        return "SM_CHO_15_PHUT"
    end

    st.before = Q.Snapshot(list)
    st.lastOpts = Q.OptionsText()
    st.lastOpts2 = nil
    ModSuMon._MarkAcceptClick(nowMs)
    local clicked = ClickScriptOrKeys(npc, info and info.script or -1, nil, ModSuMon.ACCEPT_KEYS, nowMs)
    if not clicked then
        U().NpcClose()
        if st.wait15Until and nowMs < st.wait15Until then
            st.wait15TryAt = nowMs
            return "SM_CHO_15_PHUT"
        end
        st.tries = (st.tries or 0) + 1
        Log("NPC không có dòng nhận Q (lần " .. tostring(st.tries) .. "/5). Các dòng: ", st.lastOpts)
        if st.tries >= 5 then return ModSuMon.ChoThuLai("KHONG_THAY_DONG_Q", nowMs) end
        return "SM_NHAN_THU_LAI"
    end

    Q.Queue(st, {
        function(t)
            if U().NpcDialogOpen() then
                st.lastOpts2 = Q.OptionsText()
                local ref2, refRaw2, refSrc2 = CheckRefusal(t, sect)
                if ref2 == "HET_LUOT_NGAY" then
                    U().NpcClose()
                    st.pendingHetLuot = { raw = refRaw2, src = refSrc2 }
                    return "STOP"
                elseif ref2 == "CHO_15_PHUT" then
                    U().NpcClose()
                    EnterWait15(t, "sau bấm dòng Q")
                    return "STOP"
                end
                local npc2 = U().NpcFind(U().ToGame(ModSuMon.GIVER[sect].npc), ModSuMon.GIVER[sect].x, ModSuMon.GIVER[sect].y, 10)
                    or npc
                ClickScriptOrKeys(npc2, info and info.script or -1, nil, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] }, t)
            end
        end,
        function() Q.Call("QuestFrameAcceptClicked") end,
        function() U().NpcClose() end,
        function(t)
            st.accepting = true
            st.acceptAt = t
        end,
    }, nowMs, "NHAN_Q")
    return "SM_NHAN_Q"
end

-- ---------------------------------------------------------------------------
-- Trả Q (4.5)
-- ---------------------------------------------------------------------------
local function ReturnQuest(sect, m, qType, nowMs)
    local st = ModSuMon.State
    local info = SECT_BY_SC[sect]
    KL3DUI.SetAutoTrain(false)
    local r, npc = TalkGiver(sect, nowMs)
    if r == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
    if r ~= "OPEN" then return "SM_TRA_" .. r end
    local clicked = ClickScriptOrKeys(npc, info and info.script or -1, m.name, { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2] }, nowMs)
    if not clicked then
        st.retMiss = (st.retMiss or 0) + 1
        Log("không thấy dòng trả Q (lần " .. tostring(st.retMiss) .. "/5). Các dòng: ", Q.OptionsText())
        U().NpcClose()
        if st.retMiss >= 5 then
            st.retMiss = 0
            return ModSuMon.ChoThuLai("KHONG_THAY_DONG_TRA", nowMs)
        end
        return "SM_TRA_THU_LAI"
    end
    st.retMiss = 0
    local addedPet = false
    local isPetQ = (qType == 5) or (m.v1 == 5) or Q.HasKey(m.memo or "", { "huyền vũ đảo" })
    Q.Queue(st, {
        function() Q.Call("QuestFrameMissionContinue", 1) end,
        function() Q.Call("QuestFrameMissionComplete", 0) end,
        function()
            if U().EnvVisible and U().EnvVisible("MissionReply_Env") == true then
                if isPetQ then
                    local petName = ExtractTag(m.memo, "#R", "#W")
                    local idx = FindPetIndexByName(petName)
                    if idx >= 0 and Exchange and type(Exchange.AddPet) == "function" then
                        pcall(function() Exchange:AddPet(idx) end)
                        addedPet = true
                        Log("khung trả Q pet: đặt pet chỉ số " .. tostring(idx) .. " ", petName)
                        return nil
                    end
                    Log("khung trả Q pet nhưng không tìm thấy pet trùng tên: ", petName)
                    st.stopReason = "TRA_KHONG_THAY_PET"
                    return "STOP"
                else
                    Log("cần đặt trang bị bằng tay")
                    st.stopReason = "TRA_CAN_DAT_DO"
                    return "STOP"
                end
            end
        end,
        function()
            if addedPet then
                Q.Call("MissionReply_Accept_Clicked")
            end
        end,
        function(t)
            U().NpcClose()
            st.returning = true
            st.returnAt = t
            st.returnType = qType
            st.returnIdx = m.idx
            st.retGoneAt = nil
        end,
    }, nowMs, "TRA_Q")
    return "SM_TRA_Q"
end

-- ---------------------------------------------------------------------------
-- Xử lý từng loại Q (4.4)
-- ---------------------------------------------------------------------------
local function WorkType1(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local defId = tonumber(m.v5) or -1
    local itemName = ExtractTag(m.memo, "#Y", "#W")

    if defId > 0 and FindBagByDefId(defId) ~= nil then
        if not qs.foundItemAt then
            qs.foundItemAt = nowMs
            Log("đã có vật phẩm Q (defId=" .. tostring(defId) .. ") trong túi, chờ server cập nhật xong.")
        end
        if nowMs - qs.foundItemAt >= 4000 then
            return ReturnQuest(sect, m, 1, nowMs)
        end
        return "SM_TIM_VAT_CHO_XONG"
    end
    qs.foundItemAt = nil

    if not C.TuMua then
        return AbandonOrStop(m, "TIM_VAT_TAT_TU_MUA", "ô Tự mua tắt, cần mua: " .. tostring(itemName), nowMs)
    end
    local money = MyMoney()
    local minMoney = tonumber(C.TienToiThieu) or 10000
    if money ~= nil and money < minMoney then
        return AbandonOrStop(m, "TIM_VAT_THIEU_TIEN", "không đủ tiền (" .. tostring(money) .. " < " .. tostring(minMoney) .. ") mua " .. tostring(itemName), nowMs)
    end
    if not Q.HasKey(m.memo, { "có thể mua tại", "mua tại" }) then
        Log("loại 1 không có nơi mua, món: ", itemName .. " | memo=" .. tostring(m.memo))
        return AbandonOrStop(m, "TIM_VAT_KHONG_CO_CHO_MUA", nil, nowMs)
    end

    local aims, all = FilterAims(m.memo, sect)
    local aim = aims[1]
    if not aim and all[1] then
        NormAim(all[1], m.memo, sect)
        aim = all[1]
    end
    if not aim then
        Log("loại 1 không đọc được toạ độ mua, món: ", itemName .. " | memo=" .. tostring(m.memo))
        return AbandonOrStop(m, "TIM_VAT_KHONG_CO_DIEM", nil, nowMs)
    end
    aim = SpecialAimOverride(m.memo, aim, sect)
    if (qs.buyTries or 0) >= 3 then
        Log("loại 1 mua hụt 3 lần, món: ", itemName)
        return AbandonOrStop(m, "TIM_VAT_MUA_HUT", nil, nowMs)
    end

    if qs.boughtAt and nowMs >= qs.boughtAt and (nowMs - qs.boughtAt) < 4000 then
        return "SM_TIM_VAT_CHO_MUA"
    end
    local npcName = (aim.name and aim.name ~= "") and aim.name or ExtractTag(m.memo, "#R", "#W")
    local wantTrim = Trim(itemName)
    local wantLow = U().GL(wantTrim)
    local gotItem = nil
    local itemsRead = 0
    KL3DUI.SetAutoTrain(false)
    Q.Queue(st, {
        function(t)
            if BoothOpen() then return nil end
            local r = SafeTalk(aim.x, aim.y, aim.scene, npcName, true, t, "sm_buy", 4)
            if r == "OPEN" or BoothOpen() then return nil end
            if r == "KET_CUNG" then st.retryReason = "KET_CUNG" return "STOP" end
            if r == "KHONG_THAY_NPC" then qs.buyTries = (qs.buyTries or 0) + 1 return "STOP" end
            return "WAIT"
        end,
        function(t)
            if BoothOpen() then return nil end
            local seller = U().NpcFind(npcName, aim.x, aim.y, 10) or U().NpcFind("", aim.x, aim.y, 6)
            local hit = ClickScriptOrKeys(seller, -1, nil, { ModSuMon.SHOP_OPEN_KEYS }, t)
            if not hit then
                Log("NPC bán đồ không có dòng mở shop: ", Q.OptionsText())
                qs.buyTries = (qs.buyTries or 0) + 1
                U().NpcClose()
                return "STOP"
            end
        end,
        function(t)
            if not BoothOpen() then
                qs.buyTries = (qs.buyTries or 0) + 1
                Log("chưa mở được cửa hàng NPC để mua: ", wantTrim)
                U().NpcClose()
                return "STOP"
            end
            gotItem, itemsRead = BuyBoothItem(function(nm)
                local tn = Trim(nm)
                if wantTrim == "" then return false end
                return tn == wantTrim or U().GL(tn) == wantLow or string.find(U().GL(tn), wantLow, 1, true) ~= nil
            end, 1)
            if gotItem then
                Log("đã gửi mua vật phẩm Q (slot shop đọc=" .. tostring(itemsRead) .. "): ", gotItem)
                qs.boughtAt = t
            else
                Log("shop NPC không có món (đã đọc " .. tostring(itemsRead) .. " ô): ", wantTrim)
                qs.buyTries = (qs.buyTries or 0) + 1
            end
        end,
        function()
            if U().ShopClose then U().ShopClose() end
            U().NpcClose()
        end,
    }, nowMs, "TIM_VAT_MUA")
    return "SM_TIM_VAT_MUA"
end

local GatherItems
local ExtractGatherItemName

local function WorkType2(sect, m, qType, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local info = SECT_BY_SC[sect]
    if qType == 2 then
        local defId = tonumber(m.v7) or 0
        if defId > 0 and CountBagByDefId(defId) < 1 then
            if not qs.t2NeedGatherLogged then
                qs.t2NeedGatherLogged = true
                local itemName = Trim(ExtractTag(m.memo, "#G", "#W"))
                if itemName == "" then itemName = ExtractGatherItemName(m.memo) end
                if itemName ~= "" and GAutoAdapter and GAutoAdapter.Log then
                    GAutoAdapter.Log(U().ToGame("Sư Môn: loại 2: chưa có ") .. itemName .. U().ToGame(" (" .. tostring(defId) .. ") trong túi, đi nhặt trước"))
                else
                    Log("loại 2: chưa có id=" .. tostring(defId) .. " trong túi, đi nhặt trước")
                end
            end
            local gr = GatherItems(sect, m, defId, 1, nowMs)
            if gr ~= "DONE" then return gr end
        end
    end
    local aims = FilterAims(m.memo, sect)
    local aim = aims[1]
    if not aim then
        Log("loại " .. tostring(qType) .. " không có điểm hợp lệ. Memo: ", m.memo)
        return AbandonOrStop(m, qType == 7 and "KHAI_QUANG_KHONG_CO_DIEM" or "DUA_THU_KHONG_CO_DIEM", nil, nowMs)
    end
    aim = SpecialAimOverride(m.memo, aim, sect)
    if (qs.talkTries or 0) >= 3 then
        Log("loại " .. tostring(qType) .. " nói NPC 3 lần chưa xong. Memo: ", m.memo)
        return AbandonOrStop(m, qType == 7 and "KHAI_QUANG_HUT" or "DUA_THU_HUT", nil, nowMs)
    end
    local npcName = (aim.name and aim.name ~= "") and aim.name or ExtractTag(m.memo, "#R", "#W")
    local r = SafeTalk(aim.x, aim.y, aim.scene, npcName, true, nowMs, "sm_t2", 6)
    if r == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
    if r == "KHONG_THAY_NPC" then
        qs.talkTries = (qs.talkTries or 0) + 1
        return "SM_NOI_KHONG_THAY_NPC"
    end
    if r ~= "OPEN" then return "SM_DUA_THU_" .. r end
    KL3DUI.SetAutoTrain(false)
    local npc = (npcName and npcName ~= "") and U().NpcFind(npcName, aim.x, aim.y, 10) or nil
    if not npc then
        local memoNpc = ExtractTag(m.memo, "#R", "#W")
        if memoNpc and memoNpc ~= "" then
            npc = U().NpcFind(U().ToGame(memoNpc), aim.x, aim.y, 10)
        end
    end
    if not qs.t2NpcLogged then
        qs.t2NpcLogged = true
        if npc then
            Log("loại " .. tostring(qType) .. ": NPC đích sid=" .. tostring(npc.sid) .. " tên=", tostring(npc.name or ""))
        else
            Log("loại " .. tostring(qType) .. ": không tìm thấy NPC theo tên, bấm qua hộp thoại")
        end
    end
    Log("nói NPC loại " .. tostring(qType) .. ". Các dòng: ", Q.OptionsText())
    local useDirect = ((qs.talkTries or 0) >= 1) or (npc == nil)
    local function PickOpt(pred)
        if useDirect then
            return ClickWhereOptDirect(pred, (qs.talkTries or 0) >= 2)
        end
        return ClickWhereOpt(npc, pred, nowMs)
    end
    local wantScript = info and info.script or -1
    local hit = (wantScript > 0) and PickOpt(function(x) return x.script == wantScript end) or nil
    if not hit then
        hit = PickOpt(function(x) return string.find(tostring(x.script or ""), "8898", 1, true) ~= nil end)
    end
    if not hit and m.name and m.name ~= "" then
        hit = PickOpt(function(x) return string.find(x.text or "", m.name, 1, true) ~= nil end)
    end
    if not hit then
        local keyGroups = { ModSuMon.ACCEPT_KEYS[1], ModSuMon.ACCEPT_KEYS[2], ModSuMon.ACCEPT_KEYS[3] }
        for _, g in ipairs(keyGroups) do
            hit = PickOpt(function(x) return Q.HasKey(x.text or "", g) end)
            if hit then break end
        end
    end
    if not hit then
        U().NpcClose()
        qs.talkTries = (qs.talkTries or 0) + 1
        return "SM_DUA_THU_KHONG_THAY_DONG"
    end
    Q.Queue(st, {
        function() end,
        function()
            local qVis, rVis = nil, nil
            if U().EnvVisible then
                qVis = U().EnvVisible("Quest_Env")
                rVis = U().EnvVisible("MissionReply_Env")
            end
            Log("sau bấm dòng Q (Quest_Env=" .. tostring(qVis) .. ", MissionReply_Env=" .. tostring(rVis) .. "): ", Q.OptionsText())
        end,
        function() Q.Call("QuestFrameMissionContinue", 1) end,
        function() Q.Call("QuestFrameMissionComplete", 0) end,
        function()
            if U().EnvVisible and U().EnvVisible("MissionReply_Env") == true then
                Log("khung đặt vật phẩm hiện: cần đặt đồ bằng tay")
                st.stopReason = "TRA_CAN_DAT_DO"
                return "STOP"
            end
        end,
        function()
            U().NpcClose()
            qs.talkTries = (qs.talkTries or 0) + 1
        end,
    }, nowMs, "DUA_THU")
    return "SM_DUA_THU"
end

local function FindBagByNameLoose(nameGame)
    if not nameGame or nameGame == "" then return nil, nil end
    local ui = U()
    local wantLow = ui.GL(Trim(nameGame))
    if wantLow == "" then return nil, nil end
    local bagMax = (ui.BagMax and ui.BagMax()) or 60
    local hasCore = (type(KL3D_BagItemParam) == "function")
    local lim = hasCore and 254 or math.max(bagMax - 1, 149)
    local subSlot, subAct = nil, nil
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
            if act and ui.ActionId(act) > 0 and ui.BagItemName then
                local nmLow = ui.GL(Trim(ui.BagItemName(act, i) or ""))
                if nmLow == wantLow then
                    return i, act
                elseif not subSlot and nmLow ~= "" and (string.find(nmLow, wantLow, 1, true) or string.find(wantLow, nmLow, 1, true)) then
                    subSlot, subAct = i, act
                end
            end
        end
    end
    return subSlot, subAct
end

local function WorkType3(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local ui = U()
    local aim = Q.ParseAim(m.memo)
    local targetSc = sect
    local tInfo = SECT_BY_SC[sect]
    if aim then
        NormAim(aim, m.memo, sect)
        if aim.scene and aim.scene >= 0 then
            targetSc = aim.scene
            tInfo = SECT_BY_SC[aim.scene]
        else
            aim = nil
        end
    end
    if not tInfo and not aim then return ModSuMon._FailKhongRoMonPhai(nowMs) end
    st.khongRoPhaiTries = 0

    -- Chọn vùng theo điểm (aim.x, aim.y) nếu có; không có vùng chứa thì lấy vùng có tâm gần điểm nhất
    local rect = nil
    local rectDoan = false
    local areaIdx = tonumber(m.v2) or -1
    if tInfo and tInfo.area and table.getn(tInfo.area) > 0 then
        local nA = table.getn(tInfo.area)
        if aim then
            for i = 1, nA do
                local r = tInfo.area[i]
                if aim.x >= r[1] and aim.x <= r[3] and aim.y >= r[2] and aim.y <= r[4] then
                    rect = r
                    areaIdx = i
                    break
                end
            end
            if not rect then
                local bestD = 1e9
                for i = 1, nA do
                    local r = tInfo.area[i]
                    local rcx = (r[1] + r[3]) / 2
                    local rcy = (r[2] + r[4]) / 2
                    local d = ui.Dist(aim.x, aim.y, rcx, rcy)
                    if d < bestD then
                        bestD = d
                        rect = r
                        areaIdx = i
                    end
                end
                rectDoan = true
            end
        else
            if areaIdx < 1 or areaIdx > nA then
                areaIdx = 1
                Log("loại 3: v2=" .. tostring(m.v2) .. " ngoài 1.." .. tostring(nA) .. ", tạm dùng vùng 1.")
            end
            rect = tInfo.area[areaIdx]
        end
    end

    -- Chọn vật phẩm: tInfo.items (Thiên Sơn) theo vùng, không thì tInfo.item, dự phòng theo tên trong memo (không phân biệt hoa/thường, quét cả ngăn Nhiệm vụ)
    local itemId = (tInfo and tInfo.item) or 0
    local slot, act = nil, nil
    if tInfo and tInfo.items then
        if areaIdx >= 1 and areaIdx <= table.getn(tInfo.items) then
            local candId = tInfo.items[areaIdx]
            local s, a = FindBagByDefId(candId)
            if s ~= nil then
                slot, act, itemId = s, a, candId
            end
        end
        if slot == nil then
            for idx, candId in ipairs(tInfo.items) do
                local s, a = FindBagByDefId(candId)
                if s ~= nil then
                    slot, act, itemId = s, a, candId
                    if not aim then areaIdx = idx rect = tInfo.area and tInfo.area[areaIdx] or rect end
                    break
                end
            end
        end
    elseif itemId > 0 then
        slot, act = FindBagByDefId(itemId)
    end
    local memoItem = ExtractAfterKey(m.memo, "dùng", "#Y", true)
    if slot == nil and memoItem and memoItem ~= "" and ModQBang and type(ModQBang._FindItemAllBags) == "function" then
        local okF, s, a = pcall(ModQBang._FindItemAllBags, nil, memoItem, nil)
        if okF and s ~= nil then
            slot, act = s, a
            if ui.BagItemDefId then
                local foundDef = ui.BagItemDefId(act, slot)
                if foundDef and foundDef > 0 then itemId = foundDef end
            end
        end
    end
    if slot == nil and memoItem and memoItem ~= "" then
        local s, a = FindBagByNameLoose(memoItem)
        if s ~= nil then
            slot, act = s, a
            if ui.BagItemDefId then
                local foundDef = ui.BagItemDefId(act, slot)
                if foundDef and foundDef > 0 then itemId = foundDef end
            end
        end
    end
    if slot == nil then
        local sectRaw = Q.SceneName(targetSc)
        if sectRaw == "" then sectRaw = tostring(targetSc) end
        local showItemRaw = (memoItem and memoItem ~= "") and memoItem or tostring(itemId)
        if GAutoAdapter and GAutoAdapter.Log then
            GAutoAdapter.Log(
                ui.ToGame("Sư Môn: loại 3: không có ") .. showItemRaw ..
                ui.ToGame(" (id=" .. tostring(itemId) .. ") trong túi; Q do phái ") .. sectRaw ..
                ui.ToGame(" giao, món phát khi nhận")
            )
            if ui.BagAction and ui.ActionId and ui.BagItemName then
                local mx = (ui.BagMax and ui.BagMax()) or 60
                local parts = {}
                local found = 0
                for i = 0, mx - 1 do
                    local a = ui.BagAction(i)
                    if a and ui.ActionId(a) > 0 then
                        local nm = ui.BagItemName(a, i)
                        local did = ui.BagItemDefId and ui.BagItemDefId(a, i) or 0
                        table.insert(parts, tostring(i) .. ":" .. tostring(did) .. ":" .. tostring(nm))
                        found = found + 1
                        if found >= 10 then break end
                    end
                end
                GAutoAdapter.Log(ui.ToGame("Sư Môn: túi (10 món đầu): ") .. table.concat(parts, "; "))
            end
        end
        return AbandonOrStop(m, "MAT_VAT_PHAM_LOAI_3", nil, nowMs)
    end

    -- Nếu đang vận công dùng vật phẩm (actState == 8) thì đứng yên chờ xong, không gọi MoveTo ngắt vận công
    if type(KL3D_ActionState) == "function" then
        local okA, av = pcall(KL3D_ActionState)
        if okA and tonumber(av) == 8 then
            return "SM_VP_CHO"
        end
    end

    if qs.usedAt and nowMs >= qs.usedAt and (nowMs - qs.usedAt) < 4000 then
        return "SM_VP_CHO"
    end

    local px, py = ui.GetPos()
    local curSc = ui.GetScene()
    local cx, cz
    if aim then
        cx = aim.x
        cz = aim.y
    elseif rect then
        cx = math.floor((rect[1] + rect[3]) / 2 + 0.5)
        cz = math.floor((rect[2] + rect[4]) / 2 + 0.5)
    else
        return AbandonOrStop(m, "LOAI_3_KHONG_CO_VUNG", "không tìm thấy vùng dùng vật phẩm.", nowMs)
    end

    local vung = rect
    if rectDoan then
        vung = nil
    end

    local dist = ui.Dist(px, py, cx, cz)
    local inRect = (vung ~= nil) and (curSc == targetSc)
        and (px >= vung[1] and px < vung[3] and py >= vung[2] and py < vung[4])
    local inArea
    if vung then
        inArea = inRect
    else
        inArea = (curSc == targetSc) and (dist <= 5)
    end

    if inRect then
        qs.vpNgoaiAt = nil
        if qs.vpAt == nil or qs.vpX == nil or qs.vpY == nil
            or nowMs < qs.vpAt or ui.Dist(px, py, qs.vpX, qs.vpY) >= 0.8 then
            qs.vpX = px
            qs.vpY = py
            qs.vpAt = nowMs
        end
    else
        qs.vpX = nil
        qs.vpY = nil
        qs.vpAt = nil
        if (not vung) or (curSc ~= targetSc) then
            qs.vpNgoaiAt = nil
        end
    end

    if qs.vpStandUsed and (qs.useTries or 0) >= 2 then
        qs.vpGan = true
    end
    local standOk = inRect and (not qs.vpGan) and (qs.vpAt ~= nil) and ((nowMs - qs.vpAt) >= 2500)

    if not standOk then
        local tol
        if inArea then
            tol = 5
        elseif vung then
            tol = (curSc == targetSc and dist <= 3) and 1 or 3
        else
            tol = 3
        end
        local needMove = (curSc ~= targetSc) or (dist > tol) or (vung ~= nil and not inRect)
        if needMove then
            KL3DUI.SetAutoTrain(false)
            local _, mv = GAutoAdapter.MoveTo(cx, cz, targetSc, nowMs, tol)
            if mv == "KET_CUNG" or mv == "KET_HAN" then
                if not inArea then
                    if mv == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
                    return "SM_VP_DI_" .. tostring(mv)
                end
            elseif mv ~= "ARRIVED" then
                return "SM_VP_DI_" .. tostring(mv)
            elseif vung and not inRect then
                if qs.vpNgoaiAt == nil or nowMs < qs.vpNgoaiAt then
                    qs.vpNgoaiAt = nowMs
                end
                if (nowMs - qs.vpNgoaiAt) >= 20000 then
                    return AbandonOrStop(m, "KHONG_VAO_DUOC_VUNG",
                        string.format("không vào được vùng dùng vật phẩm (map %d, vùng %d, đứng %.1f,%.1f, đích %.0f,%.0f).",
                            targetSc, areaIdx, px, py, cx, cz), nowMs)
                end
                return "SM_VP_CHUA_VAO_VUNG"
            end
        end
    end

    if (qs.useTries or 0) >= 4 then
        local actFail = -1
        if type(KL3D_ActionState) == "function" then
            local okA, av = pcall(KL3D_ActionState)
            if okA and tonumber(av) ~= nil then actFail = tonumber(av) end
        end
        local cuoiFail = (ui.IsMounted and ui.IsMounted()) and 1 or 0
        local msgFail = string.format(
            "dùng vật phẩm tại vùng 4 lần chưa xong (id=%s, map=%d, vùng=%d, pos=(%.1f,%.1f), đích=(%.0f,%.0f), ngựa=%d, act=%d).",
            tostring(itemId), tonumber(targetSc) or -1, tonumber(areaIdx) or -1,
            tonumber(px) or 0, tonumber(py) or 0, tonumber(cx) or 0, tonumber(cz) or 0, cuoiFail, actFail)
        Log("DUNG_VP_HUT: " .. msgFail)
        return AbandonOrStop(m, "DUNG_VP_HUT", msgFail, nowMs)
    end
    if standOk and dist > 5 and not qs.vpStandLogged then
        qs.vpStandLogged = true
        Log(string.format("loại 3: đứng yên trong vùng dùng tại chỗ (map %d, vùng %d [%d,%d-%d,%d], đứng %.1f,%.1f, điểm %.0f,%.0f, cách %.1f)",
            targetSc, areaIdx, vung[1], vung[2], vung[3], vung[4], px, py, cx, cz, dist))
    end
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then return "SM_VP_XUONG_NGUA" end
    end
    local actState = -1
    if type(KL3D_ActionState) == "function" then
        local okA, av = pcall(KL3D_ActionState)
        if okA and tonumber(av) ~= nil then
            actState = tonumber(av)
        end
    end
    local cuoi = (ui.IsMounted and ui.IsMounted()) and 1 or 0
    KL3DUI.SetAutoTrain(false)
    local okUse = ui.ActivateBagItem(act, slot)
    qs.usedAt = nowMs
    qs.useTries = (qs.useTries or 0) + 1
    if standOk then
        qs.vpStandUsed = true
    end
    Log("dùng vật phẩm loại 3 (id=" .. tostring(itemId) .. ", map " .. tostring(targetSc) .. ", vùng " .. tostring(areaIdx) .. ", lần " .. tostring(qs.useTries) .. ") => " .. tostring(okUse)
        .. string.format(" pos=(%.1f,%.1f) d=%.1f act=%d cuoi=%d", px, py, dist, actState, cuoi))
    return "SM_SU_DUNG_VP"
end

local function AbandonFbQuest(fbM, fbScript)
    if not fbM then return false end
    local sid = (fbScript and fbScript > 0) and fbScript or fbM.id
    local okCore = false
    if sid and sid > 0 and U().MissionAbandon then
        okCore = U().MissionAbandon(sid)
    end
    if not okCore and DataPool and type(DataPool.Mission_Abnegate_Popup) == "function" then
        pcall(function() DataPool:Mission_Abnegate_Popup(fbM.idx, fbM.name) end)
        Q.Call("MessageBox_Self_OK_Clicked")
    end
    Log("hủy Q phó bản " .. tostring(sid) .. (okCore and " (Core)" or " (UI)"))
    return true
end

-- Tọa độ cổng Lối Ra (chuansongdian) của từng phó bản môn phái, trích chính xác từ Scene.axp + <centre> của KL3DClient
ModSuMon.FB_EXIT_BY_NAME = {
    { keys = { "thủy các", "thuy cac", "tàng thư" },                 x = 14, y = 48 }, -- Mộ Dung (gusufb.scene 64x64)
    { keys = { "đào hoa trận", "dao hoa tran" },                     x = 18, y = 52 }, -- Nga My (taohuazhen.scene 64x64)
    { keys = { "tửu diếu", "hầm tửu", "tuu dieu", "ham tuu" },       x = 45, y = 53 }, -- Cái Bang (jiujiao.scene 64x64)
    { keys = { "đáy cốc", "cốc địa", "day coc", "coc dia" },         x = 43, y = 57 }, -- Tiêu Dao (gudi.scene 64x64)
    { keys = { "chiết mai", "linh tính", "chiet mai", "linh tinh" }, x = 24, y = 55 }, -- Thiên Sơn (zhemeifeng.scene 64x64)
    { keys = { "ngũ thần", "ngu than" },                             x = 9,  y = 40 }, -- Tinh Túc (wushendong.scene 64x64)
    { keys = { "quang minh động", "quang minh dong" },               x = 12, y = 42 }, -- Minh Giáo (guangmingdong.scene 64x64; tránh trùng Quang Minh Điện)
    { keys = { "đồng nhân", "tháp lâm", "chân tháp", "dong nhan", "thap lam", "chan thap" }, x = 34, y = 54 }, -- Thiếu Lâm / Thiên Long (tongrenxiang/talin.scene)
    { keys = { "đường môn", "duong mon", "đường gia" },              x = 35, y = 16 }, -- Đường Môn (tangmenfb.scene 64x64)
    { keys = { "ác nhân", "ac nhan" },                               x = 94, y = 96 }, -- Ác Nhân Cốc (erengufb.scene 128x128)
    { keys = { "đào hoa đảo", "dao hoa dao" },                       x = 61, y = 87 }, -- Đào Hoa Đảo (taohuadaofb.scene 128x128)
}

-- Tập mã script Q phó bản phụ các phái để tự hủy sạch (tránh đầy sổ 20/20 hoặc dính lỗi "Nhiệm vụ thất bại, xin vứt bỏ")
local FB_SUB_SCRIPTS = {
    [220901] = true, [221901] = true, [222901] = true, [223901] = true,
    [224901] = true, [225901] = true, [226901] = true, [227901] = true,
    [228901] = true, [228906] = true,
}

local function AbandonAnyFbSubQuest(list, fbScript)
    if fbScript and fbScript > 0 then
        local fbM = Q.ById(list, fbScript)
        if fbM then
            AbandonFbQuest(fbM, fbScript)
            return true
        end
    end
    for _, q in ipairs(list or {}) do
        if q.id and FB_SUB_SCRIPTS[q.id] then
            AbandonFbQuest(q, q.id)
            return true
        end
    end
    return false
end
ModSuMon._AbandonAnyFbSubQuest = AbandonAnyFbSubQuest

local function FindFbExitByName()
    local ui = U()
    local sname = ui.SceneName and ui.SceneName() or ""
    if sname ~= "" then
        local low = ui.GL(sname)
        for _, e in ipairs(ModSuMon.FB_EXIT_BY_NAME) do
            for _, k in ipairs(e.keys) do
                if string.find(low, ui.GL(ui.ToGame(k)), 1, true) then
                    return e.x, e.y, sname
                end
            end
        end
    end
    return nil, nil, sname
end

local function FindFbExitPoint(scNow, nowMs)
    local ui = U()
    -- Ưu tiên 1: đối chiếu tên map phó bản (GetCurrentSceneName) với bảng cổng Lối Ra trích từ Scene.axp
    local nx, ny, sname = FindFbExitByName()
    if nx and ny then return nx, ny, sname end
    -- Ưu tiên 2: cổng dịch chuyển thực đọc từ bộ nhớ game (nếu map có CTripperObject_Transport)
    local px, py = ui.GetPos()
    if GAutoAdapter and GAutoAdapter.ListTransports then
        local tps = GAutoAdapter.ListTransports(scNow, nowMs)
        local best, bd = nil, 1e9
        if tps then
            for _, t in ipairs(tps) do
                local d = ui.Dist(px, py, t.x, t.y)
                if d < bd then bd = d best = t end
            end
        end
        if best then return best.x, best.y, "tp" end
    end
    return nil, nil, sname
end

local function TryExitFbPortal(qs, scNow, nowMs)
    qs = qs or ModSuMon.State
    local ex, ey, src = FindFbExitPoint(scNow, nowMs)
    if not ex or not ey then
        if qs.fbNoTpLog ~= scNow then
            qs.fbNoTpLog = scNow
            Log("không thấy toạ độ Lối Ra cho phó bản map " .. tostring(scNow) .. " tên='", tostring(src or "") .. "'")
        end
        return nil
    end
    KL3DUI.SetAutoTrain(false)
    if qs.fbPortalSc ~= scNow or qs.fbPortalAt == nil or nowMs < qs.fbPortalAt
        or (qs.fbPortalLast ~= nil and (nowMs < qs.fbPortalLast or (nowMs - qs.fbPortalLast) > 10000)) then
        qs.fbPortalSc = scNow
        qs.fbPortalAt = nowMs
        qs.fbPortalBack = nil
        qs.fbPortalBackDone = nil
        qs.fbExitRunAt = nil
    end
    qs.fbPortalLast = nowMs
    local elapsed = nowMs - qs.fbPortalAt
    if elapsed >= 180000 then
        qs.fbPortalSc = nil
        qs.fbPortalAt = nil
        qs.fbPortalLast = nil
        qs.fbPortalBack = nil
        qs.fbPortalBackDone = nil
        qs.fbExitRunAt = nil
        return ModSuMon.ChoThuLai("KET_CONG_RA_PHO_BAN", nowMs)
    end
    if elapsed >= 60000 and not qs.fbPortalBackDone then
        local fnLui = GAutoAdapter and GAutoAdapter.LuiCong
        if type(fnLui) == "function" then
            if not qs.fbPortalBack then
                qs.fbPortalBack = true
                Log(string.format("kẹt cổng ra phó bản map %d quá 60 s, lùi khỏi (%.0f,%.0f) rồi vào lại", scNow, ex, ey))
            end
            local lr = fnLui(nowMs, ex, ey, scNow)
            if lr ~= "LUI_XONG" then
                return "SM_FB_LUI_CONG"
            end
            qs.fbPortalBack = nil
            qs.fbPortalBackDone = true
            qs.fbExitRunAt = nil
        else
            qs.fbPortalBackDone = true
        end
    end
    if qs.fbExitLog ~= scNow then
        qs.fbExitLog = scNow
        Log(string.format("Q đã hoàn thành trong phó bản (map %d), chạy thẳng ra Lối Ra (%.0f,%.0f)", scNow, ex, ey))
    end
    -- Dùng AutoRunToTarget(ex, ey) 2 tham số theo toạ độ lưới minimap để không bị lệch bởi SceneScale trong phó bản
    local lastAt = qs.fbExitRunAt
    if (not lastAt) or nowMs < lastAt or (nowMs - lastAt) >= 2500 then
        qs.fbExitRunAt = nowMs
        if type(AutoRunToTarget) == "function" then
            pcall(AutoRunToTarget, ex, ey)
        elseif GAutoAdapter and GAutoAdapter.MoveTo then
            GAutoAdapter.MoveTo(ex, ey, scNow, nowMs, 1)
        end
    end
    return "SM_FB_RA_CONG"
end

local function WorkFuBen(sect, m, list, targetSc, fbX, fbZ, fbScript, qType, nowMs, npcName)
    local st = ModSuMon.State
    local qs = st.qState
    local ui = U()
    npcName = npcName or ""
    if (not fbScript or fbScript <= 0) and qs.fbScript and qs.fbScript > 0 then
        fbScript = qs.fbScript
    end

    if qs.fbIn then
        local scNow = ui.GetScene()
        if scNow < 0 then
            return "SM_FB_CHO_SCENE"
        end
        if scNow == qs.fbIn then
            if m.done then
                KL3DUI.SetAutoTrain(false)
                -- Hủy Q phó bản phụ (nếu có trong sổ, VD Quang Minh động 222901) để khỏi đầy sổ Q và thoát nhanh, đồng thời chạy ra Lối Ra
                if not qs.fbSubAbandAt or nowMs < qs.fbSubAbandAt or (nowMs - qs.fbSubAbandAt) >= 4000 then
                    if AbandonAnyFbSubQuest(list, fbScript) then
                        qs.fbSubAbandAt = nowMs
                    end
                end
                local ex = TryExitFbPortal(qs, scNow, nowMs)
                if ex then return ex end
                local fbM = Q.ById(list, fbScript)
                if fbM then
                    AbandonFbQuest(fbM, fbScript)
                    qs.fbAbandonNoQuest = nil
                else
                    qs.fbAbandonNoQuest = true
                end
                qs.fbAbandonWait = nowMs
                qs.fbIn = nil
                qs.fbInAt = nil
                return "SM_FB_HUY"
            end
            if not qs.fbInAt or nowMs < qs.fbInAt then qs.fbInAt = nowMs end
            if (nowMs - qs.fbInAt) >= 600000 then
                Log("trong phó bản scene " .. tostring(qs.fbIn) .. " quá 10 phút chưa xong Q.")
                local fbM = Q.ById(list, fbScript)
                if fbM then AbandonFbQuest(fbM, fbScript) end
                qs.fbIn = nil
                qs.fbInAt = nil
                return AbandonOrStop(m, "FB_QUA_10_PHUT", "trong phó bản quá 10 phút chưa xong Q.", nowMs)
            end
            return Q.WanderFight(qs, qs.fbIn, tonumber(C.BanKinh) or 15, nowMs, "SM_FB")
        end
        qs.fbIn = nil
        qs.fbInAt = nil
        qs.enterAt = nil
        qs.wx, qs.wy, qs.wAt = nil, nil, nil
        qs.mobsLogged = nil
        st.lastFbScene = nil
        st.lastFbScript = nil
        st.fbOutWaitAt = nil
        if m.done then return ReturnQuest(sect, m, qType, nowMs) end
        qs.fbTries = (qs.fbTries or 0) + 1
        if qs.fbTries >= 2 then
            return AbandonOrStop(m, "FB_KHONG_XONG", "vào phó bản 2 lần nhưng Q sư môn chưa xong.", nowMs)
        end
        return "SM_FB_THU_LAI"
    end

    if qs.fbAbandonWait then
        local scNow = ui.GetScene()
        if scNow == sect or scNow == targetSc then
            qs.fbAbandonWait = nil
            qs.fbWaitDone = nil
            qs.fbAbandonNoQuest = nil
            st.lastFbScene = nil
            st.lastFbScript = nil
            st.fbOutWaitAt = nil
            if m.done then return ReturnQuest(sect, m, qType, nowMs) end
            return "SM_FB_DA_VE"
        end
        if nowMs < qs.fbAbandonWait then qs.fbAbandonWait = nowMs end
        if scNow >= 0 then
            local ex = TryExitFbPortal(qs, scNow, nowMs)
            if ex then return ex end
        end
        if nowMs - qs.fbAbandonWait >= 20000 then
            if qs.fbAbandonNoQuest then
                Log("hết 20 s vẫn trong phó bản scene " .. tostring(scNow) .. ", chờ thử lại ra phó bản")
                qs.fbAbandonWait = nil
                qs.fbAbandonNoQuest = nil
                return ModSuMon.ChoThuLai("FB_KHONG_RA", nowMs)
            end
            Log("hủy Q phó bản " .. tostring(fbScript) .. " sau 20 s vẫn ở scene " .. tostring(scNow))
            qs.fbAbandonWait = nil
            if m.done and Q.IsRealMap and Q.IsRealMap(scNow) == true then return ReturnQuest(sect, m, qType, nowMs) end
            return ModSuMon.ChoThuLai("FB_KHONG_VE_MAP_PHAI", nowMs)
        end
        return "SM_FB_CHO_VE"
    end

    if qs.fbWaitDone then
        local fbM = Q.ById(list, fbScript)
        local scNow = ui.GetScene()
        if m.done then
            if qs.fbFromSc ~= nil and qs.fbFromSc >= 0 and scNow >= 0 and scNow ~= qs.fbFromSc then
                if not qs.fbSubAbandAt or nowMs < qs.fbSubAbandAt or (nowMs - qs.fbSubAbandAt) >= 4000 then
                    if AbandonAnyFbSubQuest(list, fbScript) then
                        qs.fbSubAbandAt = nowMs
                    end
                end
                local ex = TryExitFbPortal(qs, scNow, nowMs)
                if ex then return ex end
            end
            if fbM then
                AbandonFbQuest(fbM, fbScript)
                qs.fbAbandonNoQuest = nil
                qs.fbAbandonWait = nowMs
                qs.fbWaitDone = nil
                return "SM_FB_HUY"
            end
            qs.fbWaitDone = nil
            if qs.fbFromSc ~= nil and qs.fbFromSc >= 0 and scNow >= 0 and scNow ~= qs.fbFromSc then
                qs.fbAbandonNoQuest = true
                qs.fbAbandonWait = nowMs
                st.lastFbScene = scNow
                st.lastFbScript = fbScript
                return "SM_FB_CHO_VE"
            end
            return ReturnQuest(sect, m, qType, nowMs)
        end
        if qs.fbFromSc ~= nil and qs.fbFromSc >= 0 and scNow >= 0 and scNow ~= qs.fbFromSc then
            qs.fbIn = scNow
            qs.fbInAt = nowMs
            qs.fbWaitDone = nil
            st.lastFbScene = qs.fbIn
            st.lastFbScript = fbScript
            Log("đã vào phó bản scene " .. tostring(qs.fbIn))
            if fbM then
                Log("memo Q phó bản (" .. tostring(fbScript) .. "): ", tostring(fbM.memo or ""))
            end
            return "SM_FB_VAO_XONG"
        end
        if nowMs < qs.fbWaitDone then qs.fbWaitDone = nowMs end
        if nowMs - qs.fbWaitDone < 30000 then
            return "SM_FB_CHO_XONG"
        end
        qs.fbWaitDone = nil
        qs.fbTries = (qs.fbTries or 0) + 1
        if qs.fbTries >= 2 then
            return AbandonOrStop(m, "FB_KHONG_XONG", "vào phó bản 2 lần nhưng Q sư môn chưa xong.", nowMs)
        end
    end

    -- Trước khi nói chuyện NPC vào phó bản: nếu còn sót Q phó bản phụ cũ/thất bại trong sổ (VD 222901 Quang Minh động) thì hủy sạch trước
    if (not qs.fbIn) and (not qs.fbWaitDone) and (not qs.fbAbandonWait) then
        if not qs.fbPreCleanAt or nowMs < qs.fbPreCleanAt or (nowMs - qs.fbPreCleanAt) >= 3000 then
            if AbandonAnyFbSubQuest(list, fbScript) then
                qs.fbPreCleanAt = nowMs
                return "SM_FB_DON_Q_CU"
            end
        end
    end

    local r = SafeTalk(fbX, fbZ, targetSc, npcName, true, nowMs, "sm_fb", 6)
    if r == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
    if r ~= "OPEN" then return "SM_FB_" .. r end
    KL3DUI.SetAutoTrain(false)
    local rawOpts = ui.NpcOptions()
    local optParts = {}
    for _, o in ipairs(rawOpts) do
        table.insert(optParts, tostring(o.i) .. ":t=" .. tostring(o.t) .. "," .. tostring(o.script) .. "," .. tostring(o.opt) .. " " .. tostring(o.text or ""))
    end
    Log("nói NPC phó bản (" .. tostring(fbScript) .. "). Các dòng: ", table.concat(optParts, " / "))
    -- SM-09: theo iAuto (Class106.method_428 / method_443):
    --   1) Dùng QuestFrameOptionClicked (-1 ở lần đầu như iAuto, o.i ở lần thử lại) thay vì đường Core
    --      (bản Core cũ ghi nhầm lựa chọn +0x0C thành 1 làm Hầm tửu 221901 / Cốc địa 225901 ra thoại lỗi "Đoan vương...").
    --   2) Ưu tiên script chứa 8898/888, rồi dòng icon kiếm chéo (o.t == 10), rồi fbScript, rồi từ khoá tên phó bản các phái.
    local fbKeys = {
        "khiêu chiến", "phó bản", "phó bổn", "tiến vào", "đồng ý",
        "hầm tửu", "cốc địa", "chiết mai phong", "ngũ thần động",
        "thủy các", "mộc nhân", "kiếm trận", "tẩy tượng", "quang minh",
    }
    local useMinus1 = ((qs.fbTries or 0) == 0)
    local function MatchFbOpt(o)
        local scStr = tostring(o.script or "")
        if string.find(scStr, "8898", 1, true) or string.find(scStr, "888", 1, true) then return true end
        if o.t == 10 or (fbScript > 0 and o.script == fbScript) then return true end
        if o.kind ~= "text" and (o.script or -1) ~= -1 and Q.HasKey(o.text or "", fbKeys) then
            return true
        end
        return false
    end
    local hit = ClickWhereOptDirect(MatchFbOpt, useMinus1)
    if not hit then
        ui.NpcClose()
        qs.fbTries = (qs.fbTries or 0) + 1
        if qs.fbTries >= 2 then
            return AbandonOrStop(m, "FB_KHONG_THAY_DONG", "NPC phó bản không có dòng loại 10 / script " .. tostring(fbScript), nowMs)
        end
        return "SM_FB_KHONG_THAY_DONG"
    end
    if (not fbScript or fbScript <= 0) and hit.script and hit.script > 0 then
        fbScript = hit.script
        qs.fbScript = fbScript
    end
    local fromSc = ui.GetScene()
    local fbKeys2 = { "khiêu chiến", "tiến vào", "đồng ý", "xác nhận", "vào" }
    local function EnterFbIfChanged(t)
        local scNow = ui.GetScene()
        if scNow >= 0 and fromSc >= 0 and scNow ~= fromSc then
            qs.fbIn = scNow
            qs.fbInAt = t
            qs.fbWaitDone = nil
            qs.fbFromSc = fromSc
            qs.fbScript = fbScript
            st.lastFbScene = qs.fbIn
            st.lastFbScript = fbScript
            Log("đã vào phó bản scene " .. tostring(qs.fbIn))
            return true
        end
        return false
    end
    local function ClickFbStep(t, label)
        if EnterFbIfChanged(t) then return "STOP" end
        Q.Call("QuestFrameAcceptClicked")
        if not ui.NpcDialogOpen() then return end
        Log(label, Q.OptionsText())
        local hit2 = ClickWhereOptDirect(function(o)
            local scStr = tostring(o.script or "")
            if string.find(scStr, "8898", 1, true) or string.find(scStr, "888", 1, true) then return true end
            if o.t == 10 then return true end
            if o.kind ~= "text" and (o.script or -1) ~= -1 and Q.HasKey(o.text or "", fbKeys2) then return true end
            return false
        end, useMinus1)
        if hit2 then
            Q.Call("QuestFrameAcceptClicked")
        end
    end
    -- Chờ ~1 s sau cú bấm cấp 1 (như iAuto method_204(1000)) rồi mới Accept / bấm cấp 2, cấp 3
    Q.Queue(st, {
        function() end,
        function(t) return ClickFbStep(t, "phó bản cấp 2: ") end,
        function(t) return ClickFbStep(t, "phó bản cấp 3: ") end,
        function(t)
            if EnterFbIfChanged(t) then return "STOP" end
            Q.Call("QuestFrameAcceptClicked")
            if ui.NpcDialogOpen() then ui.NpcClose() end
            qs.fbWaitDone = t
            qs.fbFromSc = fromSc
            qs.fbScript = fbScript
        end,
    }, nowMs, "VAO_FB")
    return "SM_FB_VAO"
end

local function WorkType5(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local petName = ExtractTag(m.memo, "#R", "#W")
    if HasPetNamed(petName) then
        return ReturnQuest(sect, m, 5, nowMs)
    end
    -- C.BatThu = ô "Hủy Q bắt pet": tích = tự hủy Q bắt pet (chờ 15 phút); không tích = đứng yên chờ người chơi tự làm
    if C.BatThu then
        return AbandonSM(m, "HUY_Q_BAT_PET", nowMs)
    end
    KL3DUI.SetAutoTrain(false)
    if not qs.waitPetLogged then
        qs.waitPetLogged = true
        Log("gặp Q bắt pet (" .. tostring(petName) .. "), ô 'Hủy Q bắt pet' đang tắt => đứng yên chờ.")
    end
    return "SM_CHO_BAT_PET"
end

ExtractGatherItemName = function(memo)
    local s = tostring(memo or "")
    local pG = string.find(s, "#G", 1, true)
    if not pG then return "" end
    local pEnd = string.find(s, "#G", pG + 2, true)
    if not pEnd then pEnd = string.find(s, "#W", pG + 2, true) end
    local chunk = pEnd and string.sub(s, pG + 2, pEnd - 1) or string.sub(s, pG + 2)
    local u = Q.Between(chunk, "#u", "#u")
    if u and u ~= "" then return Trim(u) end
    chunk = string.gsub(chunk, "{[^}]*}", "")
    chunk = string.gsub(chunk, "#a[a-zA-Z]", "")
    chunk = string.gsub(chunk, "#[a-zA-Z]", "")
    return Trim(chunk)
end

local function ResolveGatherMap(memo, sect, fallbackSc)
    local rawMap = ExtractAfterKey(memo, "tại", "#Y", false)
    if rawMap and rawMap ~= "" then
        local sc = SceneByName(rawMap)
        if sc ~= nil then return sc end
        LogOnce("gmap_unk:" .. rawMap, "[SM] thu thap: khong ro map '", rawMap .. "', tam dung map phai minh")
    end
    if fallbackSc ~= nil then return fallbackSc end
    return sect
end

local function ListGatherTrippers()
    if type(KL3D_ListTrippers) ~= "function" then return nil end
    local ok, raw = pcall(KL3D_ListTrippers)
    if not ok or type(raw) ~= "string" then return nil end
    if raw == "" then return {} end
    local out = {}
    local pos, n = 1, string.len(raw)
    while pos <= n do
        local sep = string.find(raw, ";", pos, true)
        local seg = sep and string.sub(raw, pos, sep - 1) or string.sub(raw, pos)
        pos = sep and (sep + 1) or (n + 1)
        if seg ~= "" then
            local f = {}
            local fp, fn = 1, string.len(seg)
            while fp <= fn do
                local c = string.find(seg, ",", fp, true)
                local tok = c and string.sub(seg, fp, c - 1) or string.sub(seg, fp)
                table.insert(f, tok)
                if not c then break end
                fp = c + 1
            end
            if table.getn(f) >= 5 and f[2] == "R" then
                table.insert(out, {
                    sid = tonumber(f[1]) or -1,
                    kind = f[2],
                    x = tonumber(f[3]) or 0,
                    y = tonumber(f[4]) or 0,
                    abil = tonumber(f[5]) or -1,
                    d0 = tonumber(f[6]) or -1,
                    d1 = tonumber(f[7]) or -1,
                })
            end
        end
    end
    return out
end

local function ReadActionState()
    if type(KL3D_ActionState) ~= "function" then return -1 end
    local ok, v = pcall(KL3D_ActionState)
    if not ok then return -1 end
    return tonumber(v) or -1
end

local function AutoMountEnabled()
    return (ModKyNangSong and ModKyNangSong.Config and ModKyNangSong.Config.UseMount == true)
        or (GAutoAdapter and GAutoAdapter.Config and (tonumber(GAutoAdapter.Config.RideDist) or 0) > 0)
end

local function BumpGatherSidMiss(qs, sid)
    qs.gSidMiss = qs.gSidMiss or {}
    local n = (qs.gSidMiss[sid] or 0) + 1
    qs.gSidMiss[sid] = n
    if n >= 3 then
        qs.gBadSid = qs.gBadSid or {}
        qs.gBadSid[sid] = true
        if qs.gTarget and qs.gTarget.sid == sid then
            qs.gTarget = nil
        end
        Log("[SM] bo diem sid=" .. tostring(sid) .. " (hut 3 lan)")
        return true
    end
    return false
end

local function RecordGatherMiss(qs, defId, pk)
    if defId > 0 and ModSuMon.GATHER_GP[defId] == nil and ModSuMon.GatherType[defId] == nil then
        qs.gMiss = qs.gMiss or {}
        local rec = qs.gMiss[pk.d0]
        if not rec then
            qs.gMiss[pk.d0] = { count = 1, lastSid = pk.sid }
        elseif rec.lastSid ~= pk.sid then
            rec.count = rec.count + 1
            rec.lastSid = pk.sid
            if rec.count >= 2 then
                ModSuMon.GatherBad[defId] = ModSuMon.GatherBad[defId] or {}
                if not ModSuMon.GatherBad[defId][pk.d0] then
                    ModSuMon.GatherBad[defId][pk.d0] = true
                    Log("[SM] bo ma diem thu thap sai " .. tostring(defId) .. " d0=" .. tostring(pk.d0))
                end
            end
        end
    end
    if BumpGatherSidMiss(qs, pk.sid) then
        return
    end
    if qs.gTarget and qs.gTarget.sid == pk.sid then
        qs.gTarget.lastAt = nil
        if (qs.gTarget.nearMs or 0) >= 15000 then
            qs.gBadSid = qs.gBadSid or {}
            qs.gBadSid[pk.sid] = true
            qs.gTarget = nil
            Log("[SM] bo diem sid=" .. tostring(pk.sid) .. " d0=" .. tostring(pk.d0) .. " (qua 15 s chua nhat duoc)")
        end
    end
end

local function EntryDestForMap(targetMap)
    local gates = KLMapGraph and KLMapGraph.Gates
    if gates then
        local fromSc = nil
        for _, g in ipairs(gates) do
            if g[4] == targetMap then
                fromSc = g[1]
                break
            end
        end
        if fromSc ~= nil then
            for _, g in ipairs(gates) do
                if g[1] == targetMap and g[4] == fromSc then
                    local gx, gy = g[2], g[3]
                    local dx = (gx < 100) and 6 or ((gx > 100) and -6 or 0)
                    local dy = (gy < 100) and 6 or ((gy > 100) and -6 or 0)
                    return gx + dx, gy + dy
                end
            end
        end
        for _, g in ipairs(gates) do
            if g[1] == targetMap then
                local gx, gy = g[2], g[3]
                local dx = (gx < 100) and 6 or ((gx > 100) and -6 or 0)
                local dy = (gy < 100) and 6 or ((gy > 100) and -6 or 0)
                return gx + dx, gy + dy
            end
        end
    end
    return 100, 100
end

GatherItems = function(sect, m, defId, need, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    local ui = U()
    defId = tonumber(defId) or -1
    need = tonumber(need) or 5
    local gp = (defId > 0) and ModSuMon.GATHER_GP[defId] or nil
    local cnt = (defId > 0) and CountBagByDefId(defId) or 0
    if cnt >= need or m.done then
        return "DONE"
    end
    if qs.gatherLastCnt == nil or cnt > qs.gatherLastCnt then
        qs.gatherLastCnt = cnt
        qs.gatherLastIncAt = nowMs
    elseif nowMs >= (qs.gatherLastIncAt or nowMs) and (nowMs - (qs.gatherLastIncAt or nowMs)) >= 1200000 then
        return AbandonOrStop(m, "THU_THAP_QUA_20_PHUT", "20 phút không tăng món thu thập (id=" .. tostring(defId) .. ", đang có " .. tostring(cnt) .. "/" .. tostring(need) .. ").", nowMs)
    end

    if not qs.gGpLogged then
        qs.gGpLogged = true
        if gp then
            Log("[SM] thu thap " .. tostring(defId) .. " dung bang GrowPoint: ma diem " .. tostring(gp.gp) .. " map " .. tostring(gp.sc))
        else
            Log("[SM] thu thap " .. tostring(defId) .. " khong co trong bang, tu hoc ma")
        end
    end

    if not qs.gTargetMap then
        qs.gTargetMap = ResolveGatherMap(m.memo, sect, gp and gp.sc or nil)
        qs.gItemName = ExtractGatherItemName(m.memo)
        if not qs.gInitLogged then
            qs.gInitLogged = true
            local showName = (qs.gItemName and qs.gItemName ~= "") and qs.gItemName or tostring(defId)
            Log("[SM] thu thap ", showName .. " x" .. tostring(need) .. " tai map " .. tostring(qs.gTargetMap))
        end
    end
    local targetMap = qs.gTargetMap
    local curSc = ui.GetScene()

    -- Chưa ở map cần nhặt => đi tới NPC giao Q (nếu là map mình) hoặc tâm vùng đầu tiên của map đó
    if curSc ~= targetMap then
        KL3DUI.SetAutoTrain(false)
        qs.gTarget = nil
        qs.gPick = nil
        local destX, destY = 95, 95
        if targetMap == sect and ModSuMon.GIVER[sect] then
            destX = ModSuMon.GIVER[sect].x
            destY = ModSuMon.GIVER[sect].y
        else
            local tInfo = SECT_BY_SC[targetMap]
            if tInfo and tInfo.area and tInfo.area[1] then
                local r = tInfo.area[1]
                destX = math.floor((r[1] + r[3]) / 2 + 0.5)
                destY = math.floor((r[2] + r[4]) / 2 + 0.5)
            else
                destX, destY = EntryDestForMap(targetMap)
            end
        end
        local _, mv = GAutoAdapter.MoveTo(destX, destY, targetMap, nowMs, 3)
        if mv == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
        return "SM_TT_DI_MAP"
    end

    local pInfo = SECT_BY_SC[targetMap]
    if (not pInfo or not pInfo.area or table.getn(pInfo.area) == 0) and not qs.gEntryX then
        local ex, ey = ui.GetPos()
        if ex and ey and (ex > 0 or ey > 0) then
            qs.gEntryX = math.max(5, math.floor(ex + 0.5))
            qs.gEntryY = math.max(5, math.floor(ey + 0.5))
            Log("[SM] map " .. tostring(targetMap) .. " khong co bang vung, tuan tra quanh diem vao (" .. tostring(qs.gEntryX) .. "," .. tostring(qs.gEntryY) .. ")")
        end
    end

    local actState = ReadActionState()

    -- Máy trạng thái sau khi bấm KL3D_TripperActive: THAO_TAC -> BANG -> DEM
    -- Trong cả 3 phase: không chạy, không lên ngựa, không bật auto train.
    if qs.gPick then
        local pk = qs.gPick
        if nowMs < pk.at then pk.at = nowMs end
        if qs.gTarget and qs.gTarget.sid == pk.sid then
            qs.gTarget.lastAt = nil
        end
        local lootOpen = (ui.LootOpen and ui.LootOpen() == true) or false

        if pk.phase == "THAO_TAC" then
            if lootOpen then
                pk.phase = "BANG"
                pk.pickCount = 0
                pk.lastPickAt = nil
            elseif actState == 8 then
                pk.saw8 = true
                if (nowMs - pk.at) >= 15000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                end
                return "SM_TT_CHO"
            elseif pk.saw8 then
                if pk.end8At == nil or nowMs < pk.end8At then
                    pk.end8At = nowMs
                end
                if (nowMs - pk.end8At) >= 3000 or (nowMs - pk.at) >= 15000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                end
                return "SM_TT_CHO"
            else
                if (nowMs - pk.at) >= 3000 then
                    Log("[SM] nhat sid=" .. tostring(pk.sid) .. " => tui " .. tostring(pk.cnt0) .. " -> " .. tostring(cnt))
                    qs.gPick = nil
                    RecordGatherMiss(qs, defId, pk)
                    return "SM_TT_NHAT"
                end
                return "SM_TT_CHO"
            end
        end

        if pk.phase == "BANG" then
            if not lootOpen then
                pk.phase = "DEM"
                pk.demAt = nowMs
                return "SM_TT_CHO"
            end
            if (pk.pickCount or 0) >= 3 then
                if pk.lastPickAt == nil or nowMs < pk.lastPickAt or (nowMs - pk.lastPickAt) >= 1000 then
                    pk.phase = "DEM"
                    pk.demAt = nowMs
                    return "SM_TT_CHO"
                end
                return "SM_TT_NHAT"
            end
            if pk.lastPickAt == nil or nowMs < pk.lastPickAt or (nowMs - pk.lastPickAt) >= 1000 then
                if ui.PickAll then pcall(ui.PickAll) end
                pk.pickCount = (pk.pickCount or 0) + 1
                pk.lastPickAt = nowMs
            end
            return "SM_TT_NHAT"
        end

        if pk.phase == "DEM" then
            if pk.demAt == nil or nowMs < pk.demAt then pk.demAt = nowMs end
            if (nowMs - pk.demAt) < 1500 then
                return "SM_TT_CHO"
            end
            Log("[SM] nhat sid=" .. tostring(pk.sid) .. " => tui " .. tostring(pk.cnt0) .. " -> " .. tostring(cnt))
            qs.gPick = nil
            if cnt > pk.cnt0 then
                if not gp and defId > 0 and ModSuMon.GatherType[defId] ~= pk.d0 then
                    ModSuMon.GatherType[defId] = pk.d0
                    Log("[SM] hoc ma diem thu thap " .. tostring(defId) .. " = " .. tostring(pk.d0))
                end
                if qs.gMiss then qs.gMiss[pk.d0] = nil end
                if qs.gSidMiss then qs.gSidMiss[pk.sid] = nil end
                qs.gTarget = nil
            else
                RecordGatherMiss(qs, defId, pk)
                if lootOpen and ui.LootClose then
                    pcall(ui.LootClose)
                end
            end
            return "SM_TT_CHO"
        end

        qs.gPick = nil
        return "SM_TT_CHO"
    end

    if actState == 8 then
        return "SM_TT_CHO"
    end

    local trippers = ListGatherTrippers()
    if trippers == nil then
        if not qs.gNoListLogged then
            qs.gNoListLogged = true
            Log("[SM] Core chua co KL3D_ListTrippers, khong nhat duoc.")
        end
        return "SM_TT_TIM"
    end

    -- Log danh sách R lần đầu vào map, và log lại mỗi 60 s nếu danh sách sid đổi (tối đa 10 lần mỗi Q)
    qs.gMapLog = qs.gMapLog or { count = 0, lastAt = nil, lastSig = nil, lastMap = nil }
    local nR = table.getn(trippers)
    if nR > 0 and qs.gMapLog.count < 10 then
        local sids = {}
        for i = 1, nR do
            table.insert(sids, trippers[i].sid)
        end
        table.sort(sids)
        local sigParts = {}
        for i = 1, table.getn(sids) do
            table.insert(sigParts, tostring(sids[i]))
        end
        local sig = tostring(targetMap) .. ":" .. table.concat(sigParts, ",")
        local firstMap = (qs.gMapLog.lastMap ~= targetMap)
        if qs.gMapLog.lastAt and nowMs < qs.gMapLog.lastAt then
            qs.gMapLog.lastAt = nowMs
        end
        local needLog = firstMap or (qs.gMapLog.lastAt and (nowMs - qs.gMapLog.lastAt) >= 60000 and sig ~= qs.gMapLog.lastSig)
        if needLog then
            qs.gMapLog.count = qs.gMapLog.count + 1
            qs.gMapLog.lastAt = nowMs
            qs.gMapLog.lastSig = sig
            qs.gMapLog.lastMap = targetMap
            local parts = {}
            local chunkIdx = 0
            for i = 1, nR do
                local t = trippers[i]
                table.insert(parts, string.format("sid=%d(%.1f,%.1f,a=%d,d0=%d,d1=%d)", t.sid, t.x, t.y, t.abil, t.d0, t.d1))
                if table.getn(parts) >= 8 or i == nR then
                    chunkIdx = chunkIdx + 1
                    Log("[SM] R map=" .. tostring(targetMap) .. " lan=" .. tostring(qs.gMapLog.count) .. " #" .. tostring(chunkIdx) .. " (" .. tostring(nR) .. "): " .. table.concat(parts, "; "))
                    parts = {}
                end
            end
        end
    end

    -- Chọn ứng viên R hợp lệ (có gp thì chỉ chọn d0 == gp.gp; không có gp giữ cách học 46t/46u)
    -- Dùng thêm gBadPos (cấm theo toạ độ 90s) vì sid client đổi mỗi lần điểm ra/vào AOI
    qs.gBadSid = qs.gBadSid or {}
    qs.gBadPos = qs.gBadPos or {}
    local function IsBadGatherPos(x, y)
        local n = table.getn(qs.gBadPos)
        for i = 1, n do
            local bp = qs.gBadPos[i]
            if bp and bp.untilMs and nowMs < bp.untilMs and ui.Dist(x, y, bp.x, bp.y) <= 3.5 then
                return true
            end
        end
        return false
    end
    local function MarkBadGatherPos(sid, x, y)
        if sid and sid >= 0 then qs.gBadSid[sid] = true end
        if x and y then
            table.insert(qs.gBadPos, { x = x, y = y, untilMs = nowMs + 90000 })
        end
    end
    local knownD0 = (gp and gp.gp) or ((defId > 0) and ModSuMon.GatherType[defId] or nil)
    local badMap = (not gp and defId > 0) and ModSuMon.GatherBad[defId] or nil
    local px, py = ui.GetPos()
    local best, bestPrio, bestD = nil, 99, 1e9
    for i = 1, nR do
        local t = trippers[i]
        if t.sid >= 0 and not qs.gBadSid[t.sid] and not IsBadGatherPos(t.x, t.y) then
            local okCand = false
            if knownD0 ~= nil then
                okCand = (t.d0 == knownD0)
            else
                okCand = not (badMap and badMap[t.d0])
            end
            if okCand then
                local prio = (knownD0 == nil) and ((t.abil <= 0) and 0 or 1) or 0
                local d = ui.Dist(px, py, t.x, t.y)
                if prio < bestPrio or (prio == bestPrio and d < bestD) then
                    bestPrio = prio
                    bestD = d
                    best = t
                end
            end
        end
    end

    if best then
        local sameTarget = qs.gTarget and (
            qs.gTarget.sid == best.sid or
            (qs.gTarget.x and qs.gTarget.y and ui.Dist(qs.gTarget.x, qs.gTarget.y, best.x, best.y) <= 3.5)
        )
        if not sameTarget then
            qs.gTarget = {
                sid = best.sid, x = best.x, y = best.y, d0 = best.d0,
                nearMs = 0, lastAt = nil, bestD0 = bestD,
                progAt = nowMs, startAt = nowMs,
                lastPx = px, lastPy = py, moveAt = nowMs,
            }
            Log("[SM] toi diem sid=" .. tostring(best.sid) .. " (" .. math.floor(best.x) .. "," .. math.floor(best.y) .. ") tu (" .. math.floor(px) .. "," .. math.floor(py) .. ") d=" .. math.floor(bestD))
        else
            qs.gTarget.sid = best.sid
            qs.gTarget.x = best.x
            qs.gTarget.y = best.y
            qs.gTarget.d0 = best.d0
            qs.gTarget.lostAt = nil
        end

        if bestD > 2.5 then
            qs.gTarget.lastAt = nil
            local gt = qs.gTarget
            if gt.bestD0 == nil or bestD <= gt.bestD0 - 1 then
                gt.bestD0 = bestD
                gt.progAt = nowMs
            elseif gt.progAt == nil or nowMs < gt.progAt then
                gt.progAt = nowMs
            end
            if gt.lastPx == nil or ui.Dist(px, py, gt.lastPx, gt.lastPy) >= 1.5 then
                gt.lastPx = px
                gt.lastPy = py
                gt.moveAt = nowMs
            elseif gt.moveAt == nil or nowMs < gt.moveAt then
                gt.moveAt = nowMs
            end
            if gt.startAt == nil or nowMs < gt.startAt then
                gt.startAt = nowMs
            end
            local noProgMs = nowMs - gt.progAt
            local noMoveMs = nowMs - gt.moveAt
            local totalMs = nowMs - gt.startAt
            if noMoveMs >= 15000 or noProgMs >= 30000 or totalMs >= 45000 then
                MarkBadGatherPos(best.sid, best.x, best.y)
                qs.gTarget = nil
                Log("[SM] bo diem sid=" .. tostring(best.sid) .. " (khong toi duoc, dang o (" .. math.floor(px) .. "," .. math.floor(py) .. "), diem (" .. math.floor(best.x) .. "," .. math.floor(best.y) .. "))")
                return "SM_TT_TIM"
            end
            if not gt.useMove and (noMoveMs >= 6000 or noProgMs >= 10000) then
                gt.useMove = true
                Log("[SM] AutoRunToTarget khong toi duoc, doi sang MoveTo")
            end
            KL3DUI.SetAutoTrain(false)
            if gt.useMove then
                if GAutoAdapter and GAutoAdapter.MoveTo then
                    local _, mv = GAutoAdapter.MoveTo(best.x, best.y, targetMap, nowMs, 2)
                    if mv == "KET_CUNG" then
                        MarkBadGatherPos(best.sid, best.x, best.y)
                        qs.gTarget = nil
                        Log("[SM] bo diem sid=" .. tostring(best.sid) .. " (KET_CUNG, dang o (" .. math.floor(px) .. "," .. math.floor(py) .. "), diem (" .. math.floor(best.x) .. "," .. math.floor(best.y) .. "))")
                        return "SM_TT_TIM"
                    end
                end
            elseif not qs.gMoveAt or nowMs < qs.gMoveAt or (nowMs - qs.gMoveAt) >= 1500 then
                qs.gMoveAt = nowMs
                if type(AutoRunToTarget) == "function" then
                    pcall(AutoRunToTarget, best.x, best.y, targetMap)
                elseif GAutoAdapter and GAutoAdapter.MoveTo then
                    local _, mv = GAutoAdapter.MoveTo(best.x, best.y, targetMap, nowMs, 2)
                    if mv == "KET_CUNG" then
                        MarkBadGatherPos(best.sid, best.x, best.y)
                        qs.gTarget = nil
                        Log("[SM] bo diem sid=" .. tostring(best.sid) .. " (KET_CUNG, dang o (" .. math.floor(px) .. "," .. math.floor(py) .. "), diem (" .. math.floor(best.x) .. "," .. math.floor(best.y) .. "))")
                        return "SM_TT_TIM"
                    end
                end
            end
            return "SM_TT_TOI"
        end

        -- Đồng hồ 15 s bỏ điểm: chỉ tính khi đã đứng gần điểm (<= 2.5) và không có gPick
        if qs.gTarget.lastAt ~= nil then
            if nowMs < qs.gTarget.lastAt then
                qs.gTarget.lastAt = nowMs
            else
                qs.gTarget.nearMs = (qs.gTarget.nearMs or 0) + (nowMs - qs.gTarget.lastAt)
                qs.gTarget.lastAt = nowMs
            end
        else
            qs.gTarget.lastAt = nowMs
        end
        if (qs.gTarget.nearMs or 0) >= 15000 then
            MarkBadGatherPos(best.sid, best.x, best.y)
            qs.gTarget = nil
            Log("[SM] bo diem sid=" .. tostring(best.sid) .. " d0=" .. tostring(best.d0) .. " (qua 15 s chua nhat duoc)")
            return "SM_TT_TIM"
        end

        KL3DUI.SetAutoTrain(false)
        if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
            if GAutoAdapter.Ride(false, nowMs) == "CASTING" then
                return "SM_TT_NHAT"
            end
        end
        if type(KL3D_TripperActive) ~= "function" then
            if not qs.gNoActLogged then
                qs.gNoActLogged = true
                Log("[SM] Core chua co KL3D_TripperActive, khong nhat duoc.")
            end
            return "SM_TT_TIM"
        end
        local okAct, resAct = pcall(KL3D_TripperActive, tostring(best.sid))
        local resStr = okAct and tostring(resAct or "") or "ERR"
        local isKnown = (resStr == "OK" or resStr == "BUSY" or resStr == "NOTFOUND" or resStr == "BADTYPE")
        local shouldLogClick = true
        if resStr == "BUSY" then
            if qs.gLastBusyLogAt and nowMs >= qs.gLastBusyLogAt and (nowMs - qs.gLastBusyLogAt) < 2000 then
                shouldLogClick = false
            else
                qs.gLastBusyLogAt = nowMs
            end
        else
            qs.gLastBusyLogAt = nil
            if not isKnown then
                if qs.gLastUnkLogAt and nowMs >= qs.gLastUnkLogAt and (nowMs - qs.gLastUnkLogAt) < 5000 then
                    shouldLogClick = false
                else
                    qs.gLastUnkLogAt = nowMs
                end
            end
        end
        if shouldLogClick then
            Log(string.format("[SM] bam diem sid=%d d0=%d a=%d (%.1f,%.1f) => %s",
                best.sid, best.d0, best.abil, best.x, best.y, resStr))
        end
        if resStr == "BUSY" then
            return "SM_TT_CHO"
        end
        if resStr == "NOTFOUND" or resStr == "BADTYPE" then
            qs.gBadSid[best.sid] = true
            qs.gTarget = nil
            return "SM_TT_TIM"
        end
        if resStr == "OK" then
            qs.gPick = {
                sid = best.sid,
                d0 = best.d0,
                cnt0 = cnt,
                at = nowMs,
                phase = "THAO_TAC",
                saw8 = false,
                end8At = nil,
                pickCount = 0,
                lastPickAt = nil,
                demAt = nil,
            }
            if qs.gTarget and qs.gTarget.sid == best.sid then
                qs.gTarget.lastAt = nil
            end
            return "SM_TT_NHAT"
        end
        qs.gSidUnkAt = qs.gSidUnkAt or {}
        local lastUnk = qs.gSidUnkAt[best.sid]
        if lastUnk == nil or nowMs < lastUnk or (nowMs - lastUnk) >= 5000 then
            qs.gSidUnkAt[best.sid] = nowMs
            if BumpGatherSidMiss(qs, best.sid) then
                return "SM_TT_TIM"
            end
        end
        return "SM_TT_CHO"
    end

    -- Nếu đang chạy vòng tường tới điểm cũ mà điểm tạm rơi khỏi AOI: tiếp tục chạy tới toạ độ đã nhớ
    -- thay vì quay đầu tuần tra (tránh kẹt bật qua bật lại ở rìa AOI)
    if qs.gTarget and qs.gTarget.x and qs.gTarget.y then
        local gt = qs.gTarget
        local td = ui.Dist(px, py, gt.x, gt.y)
        if td <= 4.5 then
            qs.gTarget = nil
        else
            if gt.startAt == nil or nowMs < gt.startAt then gt.startAt = nowMs end
            if gt.lostAt == nil or nowMs < gt.lostAt then gt.lostAt = nowMs end
            if gt.lastPx == nil or ui.Dist(px, py, gt.lastPx, gt.lastPy) >= 1.5 then
                gt.lastPx = px
                gt.lastPy = py
                gt.moveAt = nowMs
            elseif gt.moveAt == nil or nowMs < gt.moveAt then
                gt.moveAt = nowMs
            end
            local noMoveMs = nowMs - gt.moveAt
            local totalMs = nowMs - gt.startAt
            local lostMs = nowMs - gt.lostAt
            if noMoveMs >= 10000 or lostMs >= 20000 or totalMs >= 35000 then
                MarkBadGatherPos(gt.sid, gt.x, gt.y)
                qs.gTarget = nil
                Log("[SM] bo diem (" .. math.floor(gt.x) .. "," .. math.floor(gt.y) .. ") (khuat AOI / khong toi duoc, dang o (" .. math.floor(px) .. "," .. math.floor(py) .. "))")
            else
                KL3DUI.SetAutoTrain(false)
                if not gt.useMove and noMoveMs >= 5000 then
                    gt.useMove = true
                end
                if gt.useMove and GAutoAdapter and GAutoAdapter.MoveTo then
                    local _, mv = GAutoAdapter.MoveTo(gt.x, gt.y, targetMap, nowMs, 2)
                    if mv == "KET_CUNG" then
                        MarkBadGatherPos(gt.sid, gt.x, gt.y)
                        qs.gTarget = nil
                        Log("[SM] bo diem (" .. math.floor(gt.x) .. "," .. math.floor(gt.y) .. ") (KET_CUNG)")
                        return "SM_TT_TIM"
                    end
                elseif not qs.gMoveAt or nowMs < qs.gMoveAt or (nowMs - qs.gMoveAt) >= 1500 then
                    qs.gMoveAt = nowMs
                    if type(AutoRunToTarget) == "function" then
                        pcall(AutoRunToTarget, gt.x, gt.y, targetMap)
                    elseif GAutoAdapter and GAutoAdapter.MoveTo then
                        GAutoAdapter.MoveTo(gt.x, gt.y, targetMap, nowMs, 2)
                    end
                end
                return "SM_TT_TOI"
            end
        end
    end

    -- Không có ứng viên: lên ngựa và tuần tra theo vòng đường bộ phủ toàn map (GAutoSpecs.KhoangDuoc + bổ sung góc còn thiếu)
    -- thay vì chỉ nhảy qua lại 4 góc Type 3 dễ kẹt chéo vách núi.
    qs.gTarget = nil
    KL3DUI.SetAutoTrain(false)
    ModSuMon._patrolPtsCache = ModSuMon._patrolPtsCache or {}
    local pts = ModSuMon._patrolPtsCache[targetMap]
    if not pts then
        pts = {}
        local function AddPt(x, y)
            local n = table.getn(pts)
            if n > 0 and ui.Dist(pts[n][1], pts[n][2], x, y) <= 3 then return end
            table.insert(pts, { x, y })
        end
        if targetMap == 17 then
            -- Thiên Sơn: vòng đường bộ an toàn né vách đá tây (x<62) & tảng đá (68,40)
            local tsPts = {
                { 84, 113 }, { 101, 115 }, { 121, 95 }, { 140, 120 },
                { 132, 76 }, { 142, 56 }, { 123, 52 }, { 108, 45 },
                { 76, 54 }, { 76, 68 }, { 82, 84 },
            }
            for _, p in ipairs(tsPts) do AddPt(p[1], p[2]) end
        else
            local srcMap = (targetMap == 435) and 195 or targetMap
            if GAutoSpecs and GAutoSpecs.KhoangDuoc then
                for _, kp in ipairs(GAutoSpecs.KhoangDuoc) do
                    if kp.map == srcMap then
                        AddPt(kp.x, kp.y)
                    end
                end
            end
            -- Bổ sung góc Đông/Đông Nam còn thiếu ở 3 phái hay có điểm Q Sư Môn
            if targetMap == 11 then
                AddPt(142, 115) AddPt(130, 134) AddPt(110, 136)
            elseif targetMap == 13 then
                AddPt(96, 115) AddPt(128, 116) AddPt(145, 92) AddPt(128, 76)
            elseif targetMap == 15 then
                AddPt(140, 48) AddPt(142, 100) AddPt(144, 148) AddPt(100, 125)
            end
            if table.getn(pts) == 0 and ModAcTacAcBa and ModAcTacAcBa.PTS and ModAcTacAcBa.PTS[targetMap] then
                for _, ap in ipairs(ModAcTacAcBa.PTS[targetMap]) do AddPt(ap[1], ap[2]) end
            end
            if table.getn(pts) == 0 and pInfo and pInfo.area then
                for _, r in ipairs(pInfo.area) do
                    AddPt(math.floor((r[1] + r[3]) / 2), math.floor((r[2] + r[4]) / 2))
                end
            end
        end
        if table.getn(pts) > 0 then
            ModSuMon._patrolPtsCache[targetMap] = pts
        end
    end
    if table.getn(pts) == 0 then
        local ex, ey = qs.gEntryX, qs.gEntryY
        if not ex or not ey then
            local cx, cy = ui.GetPos()
            ex = math.max(5, math.floor(cx + 0.5))
            ey = math.max(5, math.floor(cy + 0.5))
            qs.gEntryX = ex
            qs.gEntryY = ey
        end
        local function Clamp5(v) if v < 5 then return 5 end return v end
        pts = {
            { Clamp5(ex - 25), Clamp5(ey - 25) },
            { Clamp5(ex + 25), Clamp5(ey - 25) },
            { Clamp5(ex + 25), Clamp5(ey + 25) },
            { Clamp5(ex - 25), Clamp5(ey + 25) },
        }
    end
    local nPts = table.getn(pts)
    local stuckNow = (GAutoAdapter and GAutoAdapter._mv and (GAutoAdapter._mv.stuckCount or 0) >= 3)
    local needNew = false
    if not qs.gPatrol or stuckNow then
        needNew = true
        if stuckNow and GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
    else
        if nowMs < qs.gPatrol.at then qs.gPatrol.at = nowMs end
        if ui.Dist(px, py, qs.gPatrol.x, qs.gPatrol.y) <= 5 then
            needNew = true
            qs.gPatrolSkips = 0
        elseif (nowMs - qs.gPatrol.at) >= 25000 then
            needNew = true
        end
    end
    if needNew then
        if stuckNow then
            qs.gPatrolSkips = (qs.gPatrolSkips or 0) + 1
        end
        if stuckNow and (qs.gPatrolSkips or 0) >= 2 and not (qs.gPatrol and qs.gPatrol.isHub) then
            -- Kẹt 2 điểm liên tiếp trong góc hẹp: kéo ra trục trung tâm map trước rồi đi tiếp vòng
            local hub = ModSuMon.GIVER[targetMap]
            local hx = (hub and hub.x) or pts[1][1]
            local hy = (hub and hub.y) or pts[1][2]
            qs.gPatrol = { x = hx, y = hy, at = nowMs, isHub = true }
            qs.gPatrolSkips = 0
        else
            if not qs.gPatrolIdx then
                -- Lần đầu: bắt đầu từ điểm gần nhân vật nhất trên vòng để đi từng đoạn ngắn mượt
                local bestI, bestDist = 1, 1e9
                for i = 1, nPts do
                    local d = ui.Dist(px, py, pts[i][1], pts[i][2])
                    if d < bestDist then bestDist = d bestI = i end
                end
                if bestDist <= 6 then
                    bestI = bestI + 1
                    if bestI > nPts then bestI = 1 end
                end
                qs.gPatrolIdx = bestI
            else
                qs.gPatrolIdx = qs.gPatrolIdx + 1
                if qs.gPatrolIdx > nPts then qs.gPatrolIdx = 1 end
            end
            local pt = pts[qs.gPatrolIdx]
            qs.gPatrol = { x = pt[1], y = pt[2], at = nowMs }
        end
    end
    if AutoMountEnabled() and GAutoAdapter and GAutoAdapter.Ride then
        if GAutoAdapter.Ride(true, nowMs) == "CASTING" then
            return "SM_TT_TUAN_TRA"
        end
    end
    local _, mv = GAutoAdapter.MoveTo(qs.gPatrol.x, qs.gPatrol.y, targetMap, nowMs, 3)
    if mv == "KET_CUNG" then
        -- Không bao giờ dừng Q chỉ vì 1 điểm tuần tra kẹt: bỏ điểm đó, chuyển điểm kế tiếp trên vòng
        if GAutoAdapter and GAutoAdapter.ResetStuck then GAutoAdapter.ResetStuck() end
        qs.gPatrolSkips = (qs.gPatrolSkips or 0) + 1
        qs.gPatrol = nil
        return "SM_TT_TUAN_TRA"
    end
    return "SM_TT_TUAN_TRA"
end

local function WorkType6(sect, m, nowMs)
    local r = GatherItems(sect, m, tonumber(m.v6), 5, nowMs)
    if r == "DONE" then
        return ReturnQuest(sect, m, 6, nowMs)
    end
    return r
end

local function WorkType8(sect, m, list, nowMs)
    local all = Q.AllAims(m.memo)
    local aim = all[1]
    if not aim then
        Log("loại 8 không có toạ độ phó bản. Memo: ", m.memo)
        return AbandonOrStop(m, "FB_KHAC_KHONG_CO_DIEM", nil, nowMs)
    end
    NormAim(aim, m.memo, sect)
    local targetSc = aim.scene
    local fbInfo = SECT_BY_SC[targetSc]
    local fbScript = fbInfo and fbInfo.fb[3] or -1
    return WorkFuBen(sect, m, list, targetSc, aim.x, aim.y, fbScript, 8, nowMs, aim.name or "")
end

local function WorkType9(sect, m, nowMs)
    local st = ModSuMon.State
    local aim = Q.ParseAim(m.memo)
    if not aim then
        KL3DUI.SetAutoTrain(false)
        if st.memoLogged ~= m.memo then
            st.memoLogged = m.memo
            Log("sổ Q không có toạ độ diệt quái. Nội dung: ", m.memo)
        end
        return "SM_KHONG_DOC_DUOC_DIEM"
    end
    NormAim(aim, m.memo, sect)
    aim = SpecialAimOverride(m.memo, aim, sect)
    return "SM_" .. Q.Fight(st, m.memo, aim, C.BanKinh, nowMs)
end

local function WorkType0(sect, m, nowMs)
    local st = ModSuMon.State
    local qs = st.qState
    if qs.khoFail then
        return AbandonOrStop(m, "NHIEM_VU_KHO", "Q khó: không hoàn tất nhờ trợ giúp.", nowMs)
    end
    if qs.khoAsked then
        if qs.khoAt == nil or nowMs < qs.khoAt then qs.khoAt = nowMs end
        if (nowMs - qs.khoAt) < 30000 then
            return "SM_KHO_NHO_TRO_GIUP"
        end
        return AbandonOrStop(m, "NHIEM_VU_KHO", "Q khó: sau 30 s nhờ trợ giúp vẫn chưa xong.", nowMs)
    end

    local r, npc = TalkGiver(sect, nowMs)
    if r == "KET_CUNG" then return ModSuMon.ChoThuLai("KET_CUNG", nowMs) end
    if r ~= "OPEN" then return "SM_KHO_" .. r end

    local g = ModSuMon.GIVER[sect]
    local function FindGiver()
        return U().NpcFind(U().ToGame(g.npc), g.x, g.y, 10) or U().NpcFind("", g.x, g.y, 6) or npc
    end

    local hasTjqq = false
    for _, o in ipairs(U().NpcOptions()) do
        if string.find(o.text or "", "#{TJQQ_90428_1}", 1, true) then
            hasTjqq = true
            break
        end
    end
    if hasTjqq then
        KL3DUI.SetAutoTrain(false)
        Q.Queue(st, {
            function(t)
                local npc1 = FindGiver()
                local hit = ClickWhereOpt(npc1, function(o)
                    return string.find(o.text or "", "#{TJQQ_90428_1}", 1, true) ~= nil
                end, t)
                if not hit then
                    Log("Q khó: không bấm được dòng #{TJQQ_90428_1}. Các dòng: ", Q.OptionsText())
                    U().NpcClose()
                    qs.khoFail = true
                    return "STOP"
                end
            end,
            function(t)
                if not U().NpcDialogOpen() then
                    Log("Q khó: hộp thoại đóng trước bước #{INTERFACE_XML_557}.")
                    qs.khoFail = true
                    return "STOP"
                end
                local npc2 = FindGiver()
                local hit = ClickWhereOpt(npc2, function(o)
                    return string.find(o.text or "", "#{INTERFACE_XML_557}", 1, true) ~= nil
                end, t)
                if not hit then
                    Log("Q khó: không thấy dòng #{INTERFACE_XML_557}. Các dòng: ", Q.OptionsText())
                    U().NpcClose()
                    qs.khoFail = true
                    return "STOP"
                end
            end,
            function(t)
                U().NpcClose()
                qs.khoAsked = true
                qs.khoAt = t
                Log("Q khó: đã nhờ trợ giúp (TJQQ/INTERFACE_XML_557)")
            end,
        }, nowMs, "KHO_NHO_TRO_GIUP")
        return "SM_KHO_NHO_TRO_GIUP"
    end

    local lv = 0
    if Player and type(Player.GetData) == "function" then
        pcall(function() lv = tonumber(Player:GetData("LEVEL")) or 0 end)
    end
    if lv >= 150 then
        local hasDmtt = false
        for _, o in ipairs(U().NpcOptions()) do
            if Q.HasKey(o.text or "", { "đồng môn tương trợ" }) then
                hasDmtt = true
                break
            end
        end
        if hasDmtt then
            KL3DUI.SetAutoTrain(false)
            Q.Queue(st, {
                function(t)
                    local npc1 = FindGiver()
                    local hit = ClickScriptOrKeys(npc1, -1, nil, { { "đồng môn tương trợ" } }, t)
                    if not hit then
                        Log("Q khó (cấp >= 150): không bấm được dòng đồng môn tương trợ. Các dòng: ", Q.OptionsText())
                        U().NpcClose()
                        qs.khoFail = true
                        return "STOP"
                    end
                end,
                function(t)
                    if not U().NpcDialogOpen() then
                        Log("Q khó (cấp >= 150): hộp thoại đóng trước bước đồng ý.")
                        qs.khoFail = true
                        return "STOP"
                    end
                    local npc2 = FindGiver()
                    local hit = ClickScriptOrKeys(npc2, -1, nil, { { "đồng ý" } }, t)
                    if not hit then
                        Log("Q khó (cấp >= 150): không thấy dòng đồng ý. Các dòng: ", Q.OptionsText())
                        U().NpcClose()
                        qs.khoFail = true
                        return "STOP"
                    end
                end,
                function(t)
                    U().NpcClose()
                    qs.khoAsked = true
                    qs.khoAt = t
                    Log("Q khó: đã nhờ đồng môn tương trợ (cấp " .. tostring(lv) .. ")")
                end,
            }, nowMs, "KHO_TUONG_TRO")
            return "SM_KHO_TUONG_TRO"
        end
    end

    U().NpcClose()
    return AbandonOrStop(m, "NHIEM_VU_KHO", "Q yêu cầu kỹ năng sống.", nowMs)
end

local function Work(sect, m, list, qType, nowMs)
    local st = ModSuMon.State
    local aimCheck = Q.ParseAim(m.memo)
    if aimCheck and aimCheck.x == 183 and aimCheck.y == 231 and aimCheck.scene == 0 then
        return AbandonSM(m, "DIEM_183_231_0", nowMs)
    end
    local key = tostring(m.id) .. "|" .. tostring(m.memo or "")
    if st.curKey ~= key then
        st.curKey = key
        st.qState = {}
    end

    if qType == 1 then return WorkType1(sect, m, nowMs) end
    if qType == 2 then return WorkType2(sect, m, 2, nowMs) end
    if qType == 3 then return WorkType3(sect, m, nowMs) end
    if qType == 4 then
        local aim = Q.ParseAim(m.memo)
        if aim then
            local aimSc = NormalizeScene(aim.scene, m.memo, sect)
            if aimSc ~= sect then
                if not st.qState.t4OtherLogged then
                    st.qState.t4OtherLogged = true
                    Log("[SM] loại 4 ở phái khác: map " .. tostring(aimSc) .. " (" .. tostring(aim.x) .. "," .. tostring(aim.y) .. ")")
                end
                return WorkType8(sect, m, list, nowMs)
            end
        end
        local info = SECT_BY_SC[sect]
        if not info then return ModSuMon._FailKhongRoMonPhai(nowMs) end
        st.khongRoPhaiTries = 0
        return WorkFuBen(sect, m, list, sect, info.fb[1], info.fb[2], info.fb[3], 4, nowMs, "")
    end
    if qType == 5 then return WorkType5(sect, m, nowMs) end
    if qType == 6 then return WorkType6(sect, m, nowMs) end
    if qType == 7 then return WorkType2(sect, m, 7, nowMs) end
    if qType == 8 then return WorkType8(sect, m, list, nowMs) end
    if qType == 9 then return WorkType9(sect, m, nowMs) end
    if qType == 0 then return WorkType0(sect, m, nowMs) end

    -- Không rõ loại: thử nói NPC ở điểm nếu có, không thì đánh như cũ
    KL3DUI.SetAutoTrain(false)
    if st.memoLogged ~= m.memo then
        st.memoLogged = m.memo
        Log("không rõ loại Q, nội dung: ", m.memo)
    end
    if aimCheck then return WorkType9(sect, m, nowMs) end
    return "SM_KHONG_DOC_DUOC_DIEM"
end

-- ---------------------------------------------------------------------------
-- Vòng chính
-- ---------------------------------------------------------------------------
function ModSuMon.Step(nowMs)
    if not C.Enabled then return "SM_OFF" end
    local st = ModSuMon.State
    local tNow = tonumber(nowMs) or 0
    CheckEvtProbe(tNow)

    local pausedGap = false
    if st.stepAt ~= nil and (tNow < st.stepAt or (tNow - st.stepAt) > 10000) then
        pausedGap = true
    end
    st.stepAt = tNow

    if st.retryUntil then
        if pausedGap then
            ModSuMon._ClearAfterRetry(st, tNow)
        else
            if st.retryAt and tNow < st.retryAt then
                local span = st.retryDur or 60000
                st.retryAt = tNow
                st.retryUntil = tNow + span
            end
            if tNow < st.retryUntil then
                if ModSuMon._FB_RETRY_WHY[st.retryWhy] then
                    local ui = U()
                    local scNow = ui and ui.GetScene and ui.GetScene() or -1
                    local px, py = 0, 0
                    if ui and ui.GetPos then px, py = ui.GetPos() end
                    local rad = tonumber(C.BanKinh) or 15
                    if scNow >= 0 and ModSuMon._HasAliveMobNear(px, py, rad) then
                        st.retryWf = st.retryWf or {}
                        Q.WanderFight(st.retryWf, scNow, rad, tNow, "SM_FB", true)
                    else
                        KL3DUI.SetAutoTrain(false)
                    end
                end
                local rem = math.floor((st.retryUntil - tNow + 999) / 1000)
                if rem < 1 then rem = 1 end
                return "SM_CHO_THU_LAI_" .. tostring(st.retryN or 1) .. "_" .. tostring(rem) .. "s"
            end
            ModSuMon._ClearAfterRetry(st, tNow)
        end
    end

    if st.hetLuotWaitUntil then
        if pausedGap then
            st.hetLuotWaitUntil = nil
            st.hetLuotWaitAt = nil
        else
            if st.hetLuotWaitAt and tNow < st.hetLuotWaitAt then
                st.hetLuotWaitAt = tNow
                st.hetLuotWaitUntil = tNow + 60000
            end
            if tNow < st.hetLuotWaitUntil then
                local rem = math.floor((st.hetLuotWaitUntil - tNow + 999) / 1000)
                if rem < 1 then rem = 1 end
                return "SM_CHO_XAC_NHAN_HET_LUOT_" .. tostring(rem) .. "s"
            end
            st.hetLuotWaitUntil = nil
            st.hetLuotWaitAt = nil
        end
    end

    if Q.RunQueue(st, tNow, "Sư Môn") then return "SM_" .. tostring(st.qTag or "THAO_TAC") end
    if st.pendingHetLuot then
        local ph = st.pendingHetLuot
        st.pendingHetLuot = nil
        return ModSuMon._HandleHetLuot(tNow, ph.raw, ph.src)
    end
    if st.retryReason then
        local why = st.retryReason
        st.retryReason = nil
        return ModSuMon.ChoThuLai(why, tNow)
    end
    if st.stopReason then
        local why = st.stopReason
        st.stopReason = nil
        return Stop(why)
    end

    local sect = Q.MySectMap()
    if not sect or sect < 0 or not ModSuMon.GIVER[sect] or not SECT_BY_SC[sect] then
        if st.khongRoTu == nil or tNow < st.khongRoTu then
            st.khongRoTu = tNow
        end
        if (tNow - st.khongRoTu) < 10000 then
            return "SM_CHO_DOC_PHAI"
        end
        st.khongRoTu = nil
        local ui = U()
        local mpRaw = -1
        pcall(function() mpRaw = tonumber(Player:GetData("MEMPAI")) or -1 end)
        local scNow = ui.GetScene and ui.GetScene() or -1
        local scName = ui.SceneName and ui.SceneName() or ""
        local px, py = 0, 0
        if ui.GetPos then px, py = ui.GetPos() end
        local rx, ry = -1, -1
        pcall(function() if Player and Player.GetPos then rx, ry = Player:GetPos() end end)
        st.khongRoMapTries = (st.khongRoMapTries or 0) + 1
        Log(string.format("KHONG_RO_MAP (lần %d/5): MEMPAI=%s sect=%s scene=%d pos=(%.1f,%.1f) raw=(%.1f,%.1f) ten_map=",
            st.khongRoMapTries, tostring(mpRaw), tostring(sect), scNow, px or 0, py or 0, tonumber(rx) or -1, tonumber(ry) or -1), scName)
        if ui.ListNpcs then
            local near = {}
            for _, n in ipairs(ui.ListNpcs()) do
                table.insert(near, string.format("%s(%.0f,%.0f)", tostring(n.name or ""), n.x, n.y))
                if table.getn(near) >= 20 then break end
            end
            if table.getn(near) > 0 then
                Log("NPC quanh nhan vat: ", table.concat(near, "; "))
            end
        end
        local qList = Q.ReadMissions()
        for _, q in ipairs(qList or {}) do
            Log(string.format("Q[%d]: id=%s v1=%s v2=%s v5=%s v6=%s v7=%s ten=",
                q.idx or -1, tostring(q.id), tostring(q.v1), tostring(q.v2), tostring(q.v5), tostring(q.v6), tostring(q.v7)), tostring(q.name or ""))
        end
        if st.khongRoMapTries >= 5 then
            st.khongRoMapTries = 0
            return Stop("KHONG_RO_MAP")
        end
        return ModSuMon.ChoThuLai("KHONG_RO_MAP", tNow)
    end
    st.khongRoTu = nil
    st.khongRoMapTries = 0
    if GAutoAdapter then GAutoAdapter.MySect = sect end

    local list = Q.ReadMissions()
    local m = FindSM(list, sect)

    if st.returning then
        if not m then
            if not ModSuMon._MissionsReadOk(st.returnIdx) then
                st.retGoneAt = nil
                if not st.returnAt or tNow < st.returnAt then st.returnAt = tNow end
                if (tNow - st.returnAt) >= 30000 then
                    return ModSuMon.ChoThuLai("DOC_SO_Q_LOI", tNow)
                end
                return "SM_TRA_CHO"
            end
            if not st.retGoneAt or tNow < st.retGoneAt then
                st.retGoneAt = tNow
                return "SM_TRA_CHO"
            end
            if (tNow - st.retGoneAt) < 1000 then
                return "SM_TRA_CHO"
            end
            st.returning = nil
            st.retGoneAt = nil
            st.returnIdx = nil
            st.retTries = 0
            st.retryN = 0
            st.curKey = nil
            st.seenKey = nil
            st.qState = nil
            AddRound()
            Log("trả Q xong, vòng " .. tostring(CurrentRounds()) .. " (loại " .. tostring(st.returnType or "?") .. ")")
        else
            st.retGoneAt = nil
            if st.returnAt and tNow < st.returnAt then st.returnAt = tNow end
            if tNow - (st.returnAt or 0) >= 3000 then
                st.returning = nil
                st.returnIdx = nil
                st.retTries = (st.retTries or 0) + 1
                if st.retTries >= 5 then
                    Log("trả Q 5 lần chưa xong. Các dòng: ", Q.OptionsText())
                    return ModSuMon.ChoThuLai("TRA_Q_KHONG_XONG", tNow)
                end
            else
                return "SM_TRA_CHO"
            end
        end
    end

    if st.accepting then
        if m then
            st.accepting = nil
            st.wait15Until = nil
            st.wait15TryAt = nil
            st.hetLuot1At = nil
            st.hetLuot1Day = nil
            st.hetLuotWaitAt = nil
            st.hetLuotWaitUntil = nil
            st.tries = 0
            st.retryN = 0
            st.curKey = nil
            st.qState = nil
            st.seenKey = tostring(m.id) .. "|" .. tostring(m.memo or "")
            LogNewQuest(m, ClassifyQuest(m))
        elseif tNow >= (st.acceptAt or 0) and (tNow - (st.acceptAt or 0)) < 3000 then
            return "SM_CHO_NHAN"
        else
            st.accepting = nil
            local ref, refRaw, refSrc = CheckRefusal(tNow, sect)
            if ref == "HET_LUOT_NGAY" then
                return ModSuMon._HandleHetLuot(tNow, refRaw, refSrc)
            elseif ref == "CHO_15_PHUT" then
                EnterWait15(tNow, "hệ thống báo 15 phút")
                return "SM_CHO_15_PHUT"
            end
            if st.wait15Until and tNow < st.wait15Until then
                st.wait15TryAt = tNow
                return "SM_CHO_15_PHUT"
            end
            st.tries = (st.tries or 0) + 1
            Log("nhận hụt lần " .. tostring(st.tries) .. ". Dòng hội thoại: ", tostring(st.lastOpts) .. " || cấp 2: " .. tostring(st.lastOpts2 or ""))
            if st.tries >= 5 then return ModSuMon.ChoThuLai("KHONG_NHAN_DUOC", tNow) end
        end
    end

    if not m then
        if st.lastFbScene then
            local scNow = U().GetScene()
            if scNow == st.lastFbScene then
                local ex = TryExitFbPortal(st, scNow, tNow)
                if ex then return ex end
                if not st.fbOutWaitAt then
                    st.fbOutWaitAt = tNow
                    local fbM = st.lastFbScript and Q.ById(list, st.lastFbScript) or nil
                    if fbM then
                        AbandonFbQuest(fbM, st.lastFbScript)
                        Log("còn trong phó bản, hủy Q phó bản để ra")
                    else
                        Log("còn trong phó bản scene " .. tostring(scNow) .. ", không thấy Q phó bản " .. tostring(st.lastFbScript) .. " trong sổ")
                    end
                    return "SM_FB_RA"
                end
                if tNow < st.fbOutWaitAt then st.fbOutWaitAt = tNow end
                if (tNow - st.fbOutWaitAt) >= 20000 then
                    st.fbOutWaitAt = nil
                    return ModSuMon.ChoThuLai("KET_PHO_BAN", tNow)
                end
                return "SM_FB_RA"
            elseif scNow >= 0 then
                st.lastFbScene = nil
                st.lastFbScript = nil
                st.fbOutWaitAt = nil
            else
                return "SM_FB_RA"
            end
        end
        return Accept(sect, list, tNow)
    end

    if st.hetLuot1At then
        st.hetLuot1At = nil
        st.hetLuot1Day = nil
        st.hetLuotWaitAt = nil
        st.hetLuotWaitUntil = nil
    end

    if m.fail then
        return AbandonSM(m, "Q_THAT_BAI", tNow)
    end

    local qType = ClassifyQuest(m)
    local seenKey = tostring(m.id) .. "|" .. tostring(m.memo or "")
    if st.seenKey ~= seenKey then
        st.seenKey = seenKey
        LogNewQuest(m, qType)
    end

    if m.done then
        -- Riêng loại 4 / 8: nếu đang ở trong phó bản (kể cả sau khi nạp lại Lua) thì chạy thẳng ra cổng thoát trước khi về trả Q
        if qType == 4 or qType == 8 then
            local scNow = U().GetScene()
            local isSectMap = (SECT_BY_SC[scNow] ~= nil) or (GAutoAdapter and GAutoAdapter.KL_SECT and GAutoAdapter.KL_SECT[scNow] ~= nil)
            local exByName = (not isSectMap) and (FindFbExitByName() ~= nil)
            local isUnknown = (not isSectMap) and scNow >= 0 and KLMapGraph and KLMapGraph.Known and (not KLMapGraph.Known[scNow])
            if exByName or isUnknown then
                local qst = st.qState or st
                if not qst.fbSubAbandAt or tNow < qst.fbSubAbandAt or (tNow - qst.fbSubAbandAt) >= 4000 then
                    if AbandonAnyFbSubQuest(list, qst.fbScript or st.lastFbScript) then
                        qst.fbSubAbandAt = tNow
                    end
                end
                local ex = TryExitFbPortal(qst, scNow, tNow)
                if ex then return ex end
            end
            if st.qState and (st.qState.fbIn or st.qState.fbAbandonWait or st.qState.fbWaitDone) then
                return Work(sect, m, list, qType, tNow)
            end
        end
        return ReturnQuest(sect, m, qType, tNow)
    end

    return Work(sect, m, list, qType, tNow)
end
