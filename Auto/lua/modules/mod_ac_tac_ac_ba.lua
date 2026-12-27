-- ============================================================================
-- Ác Tặc & Ác Bá (PB-01c, 26/12, theo iAuto + SPEC PB-01 Phần A-C).
--   * Không xét giờ: tích là chạy. Dừng riêng từng việc (AT/AB) không đụng trạng thái việc kia.
--   * Ác Tặc: C.AtMap > 0 đi đúng map đó; 0 chọn ngẫu nhiên 3/4/6/7/8; tới (100,100); tìm "Ác Tặc Tạo Phản"
--             (bỏ sid đã bấm không vào; không thấy thì đi ngẫu nhiên PTS_PB/PTS[map]); bấm 50013/-1 (hoặc mọi dòng).
--             Gặp từ chối FZXX_170414_2 => ATAB_DUNG_AT_HET_LUOT; 5 NPC liền không vào => ATAB_DUNG_AT_CHUA_VAO_DUOC.
--             Trong phó bản: xuống ngựa trước khi đánh trong 18 ô; boss chết = quái có danh hiệu + hp==0, chờ 12 s
--             (vẫn nhặt đồ/đánh quái gần) rồi lên ngựa đứng yên ATAB_AT_CHO_RA; 40 s không quái sống thì đi điểm tiếp.
--   * Ác Bá: chọn phái GUI (C.AbPhai > 0) thắng; không thì đọc hàng KL3DUI._sysMsgs (hạn 40 phút, mới nhất trước,
--            xong lượt bỏ tin đó; nguồn khung chat chưa làm), hết tin về phái mình MySect(). Tìm "Giang hồ tà đạo".
--            Gặp từ chối FBJR_091019_12 => ATAB_DUNG_AB_HET_LUOT; 5 NPC liền không vào => ATAB_DUNG_AB_CHUA_VAO_DUOC.
--            Trong phó bản: xuống ngựa trước khi đánh trong 18 ô; boss chết = tên chứa "Ác Bá" + hp==0, chờ 15 s rồi
--            lên ngựa đứng yên ATAB_AB_CHO_RA; 40 s không quái sống thì đi điểm tiếp.
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, ..., s:method(), biến L theo sau [, dấu backslash.
-- ============================================================================
ModAcTacAcBa = ModAcTacAcBa or {}
ModAcTacAcBa.Config = ModAcTacAcBa.Config or {}
local C = ModAcTacAcBa.Config
if C.EnabledAcTac == nil then C.EnabledAcTac = false end
if C.EnabledAcBa == nil then C.EnabledAcBa = false end
if C.AbPhai == nil then C.AbPhai = 0 end
if C.AtMap == nil then C.AtMap = 0 end

ModAcTacAcBa.VER = "PB-01c (26/12)"
ModAcTacAcBa.State = {}

ModAcTacAcBa.AC_TAC_MAPS = { 3, 4, 6, 7, 8 }
ModAcTacAcBa.AB_SECT_TTL_MS = 40 * 60 * 1000
ModAcTacAcBa.AC_TAC_INST = 48 -- khoá hằng số tra điểm tuần tra Ác Tặc trong PTS[48], KHÔNG so với số map thật
ModAcTacAcBa.REFUSE_AT = { "FZXX_170414_2" }
ModAcTacAcBa.REFUSE_AB = { "FBJR_091019_12" }
-- Player:GetData("MEMPAI") -> map phái
-- TLBB gốc: 0 TL(9), 1 MG(11), 2 CB(10), 3 VĐ(12), 4 NM(15), 5 TT(16), 6 TLong(13), 7 TS(17), 8 TD(14)
-- Phái mới KL3D: 10 Mộ Dung(435), 11 Đường Môn(521), 12 Mạn Đà(-1: chưa rõ scene, chờ Sandy xác minh), 13 Đào Hoa Đảo(720), 14 Vạn Kiếm Cốc(318), 15 Ác Nhân Cốc(437), 16 Quỷ Cốc(197), 17 Côn Luân(438)
ModAcTacAcBa.MENPAI_MAP = {
    [0] = 9, [1] = 11, [2] = 10, [3] = 12, [4] = 15, [5] = 16, [6] = 13, [7] = 17, [8] = 14,
    [10] = 435, [11] = 521, [12] = -1, [13] = 720, [14] = 318, [15] = 437, [16] = 197, [17] = 438,
}

-- Bảng điểm [MAP] iAuto đổi sang số Kiếm Long (chép nguyên mục 6)
ModAcTacAcBa.PTS = {
    [3] = { {65,54}, {104,90}, {64,125}, {115,155}, {54,180}, {50,264}, {112,255}, {92,222}, {154,174}, {204,202}, {122,42}, {217,176}, {231,242}, {204,275}, {268,273}, {269,224}, {272,134}, {283,77} }, -- iAuto [MAP] 3
    [4] = { {122,60}, {125,117}, {114,162}, {95,210}, {45,227}, {95,275}, {130,213}, {185,190}, {226,234}, {245,180}, {215,129}, {175,85}, {175,47}, {249,67}, {277,122}, {265,196} }, -- iAuto [MAP] 4
    [6] = { {43,172}, {49,268}, {81,266}, {97,220}, {82,183}, {124,160}, {129,207}, {159,269}, {152,178}, {146,154}, {187,142}, {176,84}, {180,48}, {146,50}, {136,82}, {88,49}, {56,52}, {91,80}, {139,130}, {93,129}, {41,82}, {54,160}, {197,232}, {265,263}, {230,248}, {234,224}, {232,254}, {272,94}, {269,64}, {253,40}, {228,91}, {181,64} }, -- iAuto [MAP] 6
    [7] = { {106,47}, {151,44}, {141,79}, {186,95}, {216,45}, {245,74}, {237,54}, {256,105}, {218,149}, {171,160}, {257,238}, {260,264}, {275,278}, {230,271}, {178,277}, {217,239}, {128,238}, {85,269}, {49,251}, {110,214}, {68,180}, {48,139}, {45,89}, {65,50} }, -- iAuto [MAP] 7
    [8] = { {276,145}, {220,158}, {255,56}, {171,103}, {144,54}, {188,67}, {105,50}, {97,69}, {133,108}, {75,170}, {43,240}, {122,176}, {66,267}, {129,236}, {111,278}, {151,269}, {179,212}, {219,249}, {255,261} }, -- iAuto [MAP] 8
    [9] = { {118,107}, {137,136}, {135,79}, {90,74}, {69,64}, {66,108}, {67,146}, {94,108} }, -- iAuto [MAP] 9
    [10] = { {93,100}, {127,111}, {130,149}, {146,108}, {153,55}, {102,60}, {41,58}, {43,143} }, -- iAuto [MAP] 10
    [11] = { {115,139}, {156,143}, {153,113}, {93,50}, {56,41}, {41,87}, {41,153}, {80,148}, {45,114} }, -- iAuto [MAP] 11
    [12] = { {45,138}, {46,168}, {53,183}, {70,174}, {109,165}, {54,184}, {40,147}, {60,185}, {72,142}, {78,96} }, -- iAuto [MAP] 12
    [13] = { {105,108}, {130,117}, {145,151}, {159,157}, {159,140}, {121,70}, {78,60}, {44,41} }, -- iAuto [MAP] 13
    [14] = { {147,116}, {146,146}, {97,125}, {68,56}, {53,88}, {49,159}, {97,125}, {145,58} }, -- iAuto [MAP] 14
    [15] = { {96,83}, {57,142}, {36,108}, {45,41}, {94,37}, {142,106}, {146,153}, {146,46} }, -- iAuto [MAP] 15
    [16] = { {83,132}, {50,134}, {69,107}, {48,86}, {65,99}, {94,95}, {109,117}, {145,93} }, -- iAuto [MAP] 16
    [17] = { {94,118}, {68,93}, {47,138}, {47,74}, {130,52}, {118,98}, {133,76}, {143,136} }, -- iAuto [MAP] 17
    [48] = { {90,80}, {96,84}, {110,44}, {103,16}, {59,23}, {32,25}, {20,31}, {19,21}, {45,76}, {23,95} }, -- iAuto [MAP] 170 (khoá hằng AC_TAC_INST)
}

-- Bảng điểm ngoài phó bản bổ sung cho PB-01 (Kính Hồ + 6 phái mới), tách riêng khỏi PTS để không đổi hành vi mod_su_mon.lua
ModAcTacAcBa.PTS_PB = {
    [5] = { {241,47}, {198,51}, {85,39}, {68,105}, {157,93}, {79,128}, {124,180}, {120,207}, {51,205}, {63,273}, {119,272}, {210,239}, {257,255}, {274,221}, {231,203}, {226,144}, {189,168}, {283,152}, {264,95}, {228,71}, {281,73} }, -- Kính Hồ
    [435] = { {70,157}, {68,117}, {92,107}, {54,58}, {115,44}, {157,90}, {142,146} }, -- Mộ Dung, iAuto 284
    [521] = { {169,138}, {126,68}, {91,84}, {75,41}, {102,27}, {34,76}, {51,141}, {89,162} }, -- Đường Môn, iAuto 615
    [197] = { {100,65}, {96,61}, {110,78}, {37,69}, {42,38} }, -- Quỷ Cốc, iAuto 678
    [720] = { {137,65}, {192,72}, {188,55}, {231,140}, {274,164}, {236,234}, {195,197}, {170,199}, {155,169}, {125,174}, {125,258}, {111,246}, {85,177}, {43,110}, {110,128}, {143,139}, {118,105}, {103,77}, {147,68} }, -- Đào Hoa Đảo, iAuto 731
    [318] = { {181,337}, {192,312}, {218,319}, {250,310}, {256,263}, {255,239}, {256,189}, {256,166}, {284,354} }, -- Tuyệt Tình / Vạn Kiếm Cốc, iAuto 824
    [437] = { {133,113}, {144,72}, {178,123}, {59,83}, {40,157} }, -- Ác Nhân Cốc, iAuto 987
}

-- Điểm đi trong phó bản Ác Bá, tra theo số map phái bên ngoài (st.instSect)
ModAcTacAcBa.PTS_INST_AB = {
    [9] = { {92,113}, {107,95}, {91,110}, {71,84}, {109,84}, {95,76}, {96,79}, {95,130} }, -- Thiếu Lâm, iAuto [MAP] 173
    [10] = { {83,98}, {69,107}, {69,90}, {43,110}, {45,76}, {56,58}, {84,65}, {67,68} }, -- Cái Bang, iAuto [MAP] 174
    [11] = { {98,145}, {97,104}, {96,79}, {97,69}, {106,68}, {97,54} }, -- Minh Giáo, iAuto [MAP] 175
    [12] = { {102,167}, {80,135}, {81,104}, {59,101}, {77,86}, {46,58}, {87,57}, {94,58}, {87,55}, {74,139} }, -- Võ Đang, iAuto [MAP] 176
    [13] = { {95,115}, {75,108}, {114,106}, {96,90}, {70,54}, {42,48}, {86,36}, {109,36}, {153,46}, {146,57}, {122,65}, {96,38} }, -- Thiên Long, iAuto [MAP] 177
    [14] = { {46,149}, {67,145}, {123,136}, {142,126}, {146,57}, {64,61}, {52,67}, {120,90}, {127,75}, {110,92} }, -- Tiêu Dao, iAuto [MAP] 178
    [15] = { {89,144}, {86,88}, {66,112}, {52,90}, {46,47}, {113,110}, {112,101}, {95,61}, {95,41}, {51,61}, {44,51}, {57,56}, {38,109}, {53,89}, {95,41} }, -- Nga My, iAuto [MAP] 179
    [16] = { {96,134}, {95,101}, {96,74}, {74,53}, {95,50} }, -- Tinh Túc, iAuto [MAP] 180
    [17] = { {78,115}, {110,118}, {80,97}, {73,98}, {113,96}, {94,63}, {61,49}, {61,62}, {119,50}, {94,47}, {105,38}, {38,34} }, -- Thiên Sơn, iAuto [MAP] 181
    [435] = { {142,136}, {152,69}, {165,50}, {131,37}, {115,45}, {58,28}, {53,61}, {75,111}, {79,135}, {64,138}, {34,163} }, -- Mộ Dung, iAuto 288
    [521] = { {167,117}, {127,64}, {96,67}, {99,68}, {31,74}, {73,35}, {73,32}, {74,40}, {75,49}, {71,41} }, -- Đường Môn, iAuto 618
    [197] = { {136,147}, {79,142}, {86,100}, {108,120}, {38,135}, {39,89}, {42,74}, {108,68}, {113,80}, {153,81}, {147,115}, {144,143}, {96,61} }, -- Quỷ Cốc, iAuto 681
    [720] = { {215,180}, {204,179}, {175,165}, {162,164}, {160,149}, {127,112}, {123,112}, {118,96}, {162,75}, {160,56} }, -- Đào Hoa Đảo, iAuto 742
    [318] = { {181,340}, {192,312}, {218,319}, {239,317}, {253,313}, {255,269}, {265,258}, {256,239}, {255,180}, {256,166} }, -- Tuyệt Tình / Vạn Kiếm Cốc, iAuto 829
    [437] = { {44,199}, {30,192}, {42,152}, {47,109}, {47,64}, {77,92}, {113,111}, {128,113}, {109,55}, {84,48}, {84,38} }, -- Ác Nhân Cốc, iAuto 1001
}

local Q = KLQuest
local function U() return KL3DUI end
local function Log(msg, raw)
    if Q and Q.Log then
        Q.Log(msg, raw)
    elseif GAutoAdapter and GAutoAdapter.Log then
        local s = tostring(msg or "")
        if KL3DUI and KL3DUI.ToGame then s = KL3DUI.ToGame(s) end
        GAutoAdapter.Log(s .. tostring(raw or ""))
    end
end

-- PB-01b: không xét giờ; có tích Ác Tặc hoặc Ác Bá là chạy.
function ModAcTacAcBa.ShouldRunNow()
    Q = KLQuest
    local cfg = ModAcTacAcBa.Config
    if not cfg then return false end
    return (cfg.EnabledAcTac == true) or (cfg.EnabledAcBa == true)
end

local function PruneAbNews(st, nowMs)
    local list = st.abNews
    if type(list) ~= "table" then return end
    local i = 1
    while i <= table.getn(list) do
        local e = list[i]
        if not e or not e.map or e.map < 0 then
            table.remove(list, i)
        elseif e.at and nowMs < e.at then
            e.at = nowMs
            i = i + 1
        elseif e.at and (nowMs - e.at) > ModAcTacAcBa.AB_SECT_TTL_MS then
            table.remove(list, i)
        else
            i = i + 1
        end
    end
end

local function AddAbNews(st, map, name, nowMs)
    st.abNews = st.abNews or {}
    local list = st.abNews
    local i = 1
    while i <= table.getn(list) do
        if list[i] and list[i].map == map then
            table.remove(list, i)
        else
            i = i + 1
        end
    end
    table.insert(list, 1, { map = map, name = name, at = nowMs })
end

local function RemoveAbNews(st, map)
    local list = st.abNews
    if type(list) ~= "table" or not map then return false end
    local removed = false
    local i = 1
    while i <= table.getn(list) do
        if list[i] and list[i].map == map then
            table.remove(list, i)
            removed = true
        else
            i = i + 1
        end
    end
    return removed
end

local function ProcessAbSysText(st, txt, nowMs)
    if type(txt) ~= "string" or txt == "" then return end
    if not Q.HasKey(txt, { "tà đạo", "giang hồ" }) then return end
    for _, s in ipairs(Q.SECT_KEYS or {}) do
        if Q.HasKey(txt, s.keys) then
            if not s.map or s.map < 0 then
                Log("Ác Bá: hệ thống báo Giang hồ tà đạo ở " .. s.name .. " nhưng chưa rõ scene (chờ Sandy xác minh), bỏ qua.")
                return
            end
            AddAbNews(st, s.map, s.name, nowMs)
            Log("Ác Bá: hệ thống báo Giang hồ tà đạo ở " .. s.name .. " (map " .. tostring(s.map) .. ")")
            return
        end
    end
end

local function CheckSysMsg(st, ui, nowMs)
    if not (Q and Q.HasKey) then return end
    local msgs = ui and ui._sysMsgs
    if type(msgs) == "table" and table.getn(msgs) > 0 then
        local lastSeq = st.lastSysSeq or 0
        for _, m in ipairs(msgs) do
            if type(m) == "table" then
                local seq = tonumber(m.seq) or 0
                if seq > lastSeq then
                    lastSeq = seq
                    ProcessAbSysText(st, m.text, nowMs)
                end
            end
        end
        st.lastSysSeq = lastSeq
    else
        local msg = ui and ui._lastSysMsg
        if type(msg) == "table" then
            local txt = msg.text
            local at = tonumber(msg.at) or 0
            if type(txt) == "string" and txt ~= "" and (txt ~= st.lastSysText or (at ~= 0 and at ~= st.lastSysAt)) then
                st.lastSysText = txt
                st.lastSysAt = at
                ProcessAbSysText(st, txt, nowMs)
            end
        end
    end
    PruneAbNews(st, nowMs)
end

local function ClearInstFields(st, ui)
    st.instScene = nil
    st.instName = nil
    st.instSect = nil
    st.instKind = nil
    st.instClickAt = nil
    st.instMarkKind = nil
    st.outScene = nil
    st.outName = nil
    st.instLogged = nil
    st.instMobsLogged = nil
    st.bossDeadAt = nil
    st.deadBossSids = nil
    st.noMobSince = nil
    st.titleWarned = nil
    if ui and ui.ClearInstScene then ui.ClearInstScene() end
end

local function StopAt(why)
    local st = ModAcTacAcBa.State
    local ui = U()
    if ui and ui.SetAutoTrain then ui.SetAutoTrain(false) end
    if ui and ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
    if st.instKind == "AT" then ClearInstFields(st, ui) end
    st.atMap = nil
    st.atMapCfg = nil
    st.atSid = nil
    st.atFirstAt = nil
    st.atBad = nil
    st.atFails = nil
    st.atLastReply = nil
    st.clickQ = nil
    st.clickQi = nil
    st.clickQAt = nil
    st.npcWaitUntil = nil
    st.npcWaitLog = nil
    st.rndX = nil
    st.rndY = nil
    st.rndAt = nil
    ModAcTacAcBa.Config.EnabledAcTac = false
    Log("Ác Tặc: DỪNG - ", why)
    return "ATAB_DUNG_AT_" .. why
end

local function StopAb(why)
    local st = ModAcTacAcBa.State
    local ui = U()
    if ui and ui.SetAutoTrain then ui.SetAutoTrain(false) end
    if ui and ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
    if st.instKind == "AB" then ClearInstFields(st, ui) end
    st.abNews = nil
    st.abCurSect = nil
    st.abPickLog = nil
    st.abSid = nil
    st.abFirstAt = nil
    st.abBad = nil
    st.abFails = nil
    st.abLastReply = nil
    st.abInInst = nil
    st.abDoneSect = nil
    st.clickQ = nil
    st.clickQi = nil
    st.clickQAt = nil
    st.npcWaitUntil = nil
    st.npcWaitLog = nil
    st.rndX = nil
    st.rndY = nil
    st.rndAt = nil
    ModAcTacAcBa.Config.EnabledAcBa = false
    Log("Ác Bá: DỪNG - ", why)
    return "ATAB_DUNG_AB_" .. why
end

local function CaptureReply(st, ui, field)
    local dlg = (ui.NpcDialogOpen and ui.NpcDialogOpen()) and Q.OptionsText() or ""
    if dlg ~= "" then st[field] = dlg end
    local sm = ui._lastSysMsg
    if st.markSysMsg ~= nil and type(sm) == "table" and sm ~= st.markSysMsg and sm.text and sm.text ~= "" then
        st[field] = tostring(sm.text)
    end
end

local function SceneName(id)
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneNameById(id) or "") end)
    s = string.gsub(s, "^%s+", "")
    return (string.gsub(s, "%s+$", ""))
end

function ModAcTacAcBa.InstSect()
    return ModAcTacAcBa.State and ModAcTacAcBa.State.instSect
end

function ModAcTacAcBa.MySect()
    local mp = -1
    pcall(function() mp = tonumber(Player:GetData("MEMPAI")) or -1 end)
    return ModAcTacAcBa.MENPAI_MAP[mp]
end

function ModAcTacAcBa.Reset()
    ModAcTacAcBa.State = {}
end

local function ScanInstMobs(mobs, px, py, radius, ui, st, nowMs, isAcBa)
    if not mobs then return false, false end
    local petSkip = {}
    if ui.MyPetNames then
        local okp, res = pcall(ui.MyPetNames)
        if okp and type(res) == "table" then petSkip = res end
    end
    local hasNear = false
    local anyAlive = false
    for _, mb in ipairs(mobs) do
        local isPet = petSkip[mb.name]
        if not isPet then
            if mb.flag == 0 and mb.hp ~= 0 then
                anyAlive = true
                if ui.Dist(px, py, mb.x, mb.y) <= radius then
                    hasNear = true
                end
            elseif st.bossDeadAt == nil and mb.hp == 0 and mb.sid ~= nil then
                st.deadBossSids = st.deadBossSids or {}
                if not st.deadBossSids[mb.sid] then
                    if isAcBa then
                        if mb.name and mb.name ~= "" and Q.HasKey(mb.name, { "ác bá" }) then
                            st.bossDeadAt = nowMs
                            st.deadBossSids[mb.sid] = true
                            st.noMobSince = nil
                            Log("Ác Bá: boss chết (chờ 15 s rồi lên ngựa chờ ra): ", mb.name)
                        end
                    else
                        if mb.title and mb.title ~= "" then
                            st.bossDeadAt = nowMs
                            st.deadBossSids[mb.sid] = true
                            st.noMobSince = nil
                            Log("Ác Tặc: boss chết (chờ 12 s rồi lên ngựa chờ ra): ", tostring(mb.name or "") .. " [" .. tostring(mb.title) .. "]")
                        end
                    end
                end
            end
        end
    end
    return hasNear, anyAlive
end

-- Hàm đi tuần trong phó bản (method_424): chọn điểm gần nhất lần đầu, cách <= 5 ô sang điểm sau, hết quay lại 1
local function PatrolInst(st, pts, scene, nowMs)
    if not pts or table.getn(pts) == 0 then return nil, "KHONG_CO_DIEM" end
    local ui = U()
    local px, py = ui.GetPos()
    local n = table.getn(pts)
    if not st.idx or st.idx < 1 or st.idx > n then
        local bestI, bestD = 1, 999999
        for i = 1, n do
            local d = ui.Dist(px, py, pts[i][1], pts[i][2])
            if d < bestD then
                bestD = d
                bestI = i
            end
        end
        st.idx = bestI
    end
    local pt = pts[st.idx]
    if ui.Dist(px, py, pt[1], pt[2]) <= 5 then
        st.idx = st.idx + 1
        if st.idx > n then st.idx = 1 end
        pt = pts[st.idx]
    end
    local _, m = GAutoAdapter.MoveTo(pt[1], pt[2], scene, nowMs, 3)
    return st.idx, m
end

local function FightNearInInst(st, ui, px, py, nowMs, tag)
    st.off8x, st.off8y, st.off8At = nil, nil, nil
    if ui.IsMounted and ui.IsMounted() and GAutoAdapter and GAutoAdapter.Ride then
        ui.SetAutoTrain(false)
        if GAutoAdapter.Ride(false, nowMs) == "CASTING" then
            return "ATAB_" .. tag .. "_XUONG_NGUA"
        end
    end
    pcall(ui.FightStep, false, 18, -1, px, py, nowMs)
    if not st.pickAt or nowMs - st.pickAt >= 3000 then
        st.pickAt = nowMs
        if ui.PickAll then pcall(ui.PickAll) end
    end
    return "ATAB_" .. tag .. "_DANH_TRAIN"
end

local function StepInInst(st, scene, nowMs, tag, isAcBa)
    local ui = U()
    local px, py = ui.GetPos()
    if ui.NpcDialogOpen() then ui.NpcClose() end

    local mobs = isAcBa and Q.ListMobs() or Q.ListMobs(true)
    if (not isAcBa) and (not st.titleWarned) then
        local ts = Q._mobTitleStatus
        if type(KL3D_MobTitles) ~= "function" or (type(ts) == "string" and string.sub(ts, 1, 9) == "TITLE_TAT") then
            st.titleWarned = true
            Log("Ác Tặc: không đọc được danh hiệu quái (" .. tostring(ts or "CORE_CU") .. "), đi tuần như cũ.")
        end
    end

    local hasNear, anyAlive = ScanInstMobs(mobs, px, py, 18, ui, st, nowMs, isAcBa)
    if hasNear then
        st.mobAt = nowMs
    end

    if anyAlive then
        st.noMobSince = nil
    elseif mobs ~= nil then
        if st.noMobSince == nil or nowMs < st.noMobSince then
            st.noMobSince = nowMs
        end
        if st.bossDeadAt ~= nil and (nowMs - st.noMobSince) >= 40000 then
            Log((isAcBa and "Ác Bá" or "Ác Tặc") .. ": 40 s không thấy quái sống mà vẫn ở trong phó bản -> xoá cờ boss, đi điểm tiếp.")
            st.bossDeadAt = nil
            st.noMobSince = nil
        end
    end

    if st.bossDeadAt ~= nil then
        if nowMs < st.bossDeadAt then st.bossDeadAt = nowMs end
        local waitMs = isAcBa and 15000 or 12000
        if (nowMs - st.bossDeadAt) < waitMs then
            if st.mobAt and (nowMs - st.mobAt) <= 2000 then
                return FightNearInInst(st, ui, px, py, nowMs, tag)
            end
            ui.SetAutoTrain(false)
            if not st.pickAt or nowMs - st.pickAt >= 2000 then
                st.pickAt = nowMs
                if ui.PickAll then pcall(ui.PickAll) end
            end
            return "ATAB_" .. tag .. "_CHO_NHAT"
        end
        ui.SetAutoTrain(false)
        if GAutoAdapter and GAutoAdapter.Ride and (not ui.IsMounted or not ui.IsMounted()) then
            GAutoAdapter.Ride(true, nowMs)
        end
        return "ATAB_" .. tag .. "_CHO_RA"
    end

    if st.mobAt and (nowMs - st.mobAt) <= 2000 then
        return FightNearInInst(st, ui, px, py, nowMs, tag)
    end

    ui.SetAutoTrain(false)
    if isAcBa and not st.did8 then
        if not st.off8x then
            local ix = math.floor((tonumber(px) or 0) + 0.5)
            local iy = math.floor((tonumber(py) or 0) + 0.5)
            st.off8x = ix + math.random(-8, 8)
            st.off8y = iy + math.random(-8, 8)
            st.off8At = nowMs
        end
        local _, m8 = GAutoAdapter.MoveTo(st.off8x, st.off8y, scene, nowMs, 3)
        if m8 == "ARRIVED" or m8 == "KET_CUNG" or (nowMs - (st.off8At or nowMs)) >= 8000 then
            st.off8x, st.off8y, st.off8At = nil, nil, nil
            st.did8 = true
        else
            return "ATAB_AB_DI_LECH8"
        end
    end

    local pts
    if isAcBa then
        pts = st.instSect and ModAcTacAcBa.PTS_INST_AB[st.instSect] or nil
    else
        pts = ModAcTacAcBa.PTS[ModAcTacAcBa.AC_TAC_INST]
    end
    local idx = PatrolInst(st, pts, scene, nowMs)
    if not idx then return "ATAB_" .. tag .. "_KHONG_CO_DIEM" end
    return "ATAB_" .. tag .. "_DI_DIEM_" .. tostring(idx)
end

local function RunClickQueue(st, ui, nowMs, kind, label)
    if not st.clickQ then return false end
    if nowMs < (st.clickQAt or 0) then return true end
    local item = st.clickQ[st.clickQi]
    if not item then
        st.clickQ = nil
        return false
    end
    if ui.NpcDialogOpen() then
        Q.InstMark(st, nowMs, kind)
        ui.NpcClick(item.i, item.script, item.opt)
        Q.LogNpcReply(st, label)
    end
    st.clickQi = st.clickQi + 1
    st.clickQAt = nowMs + 300
    return true
end

local function StartNpcClick(st, ui, nowMs, label, kind)
    local opts = ui.NpcOptions()
    Log(label .. ": dòng NPC: ", Q.OptionsText())
    local found50013 = nil
    for _, o in ipairs(opts) do
        if o.script == 50013 and o.opt == -1 then
            found50013 = o
            break
        end
    end
    st.npcWaitLog = true
    if found50013 then
        Q.InstMark(st, nowMs, kind)
        ui.NpcClick(found50013.i, found50013.script, found50013.opt)
        Q.LogNpcReply(st, label)
        st.npcWaitUntil = nowMs + 5000
    elseif table.getn(opts) > 0 then
        st.clickQ = opts
        st.clickQi = 1
        st.clickQAt = nowMs
        st.npcWaitUntil = nowMs + 5000 + table.getn(opts) * 300
    else
        st.npcWaitUntil = nowMs + 5000
    end
end

local function FindNpcSkipBad(nameUtf8, px, py, radius, badMap, ui)
    local nameG = ui.ToGame(nameUtf8)
    local npc = ui.NpcFind(nameG, px, py, radius)
    if npc and (not badMap or not badMap[npc.sid]) then
        return npc
    end
    if not badMap then return nil end
    local keyLow = ui.GL(nameG)
    local list = Q.ListMobs()
    if not list and type(KL3D_ListNpcs) == "function" then
        local ok, s = pcall(KL3D_ListNpcs)
        if ok and type(s) == "string" then
            list = {}
            for sid, x2, y2, nm in string.gfind(s, "(%-?%d+),([%d%.%-]+),([%d%.%-]+),([^;]*)") do
                if nm ~= "" then
                    table.insert(list, { sid = tonumber(sid), x = tonumber(x2) or 0, y = tonumber(y2) or 0, name = nm })
                end
            end
        end
    end
    if not list then return nil end
    local best, bestD = nil, radius + 0.001
    for _, o in ipairs(list) do
        if o.sid and not badMap[o.sid] and o.name and o.name ~= "" then
            if string.find(ui.GL(o.name), keyLow, 1, true) then
                local d = ui.Dist(px, py, o.x, o.y)
                if d <= radius and d < bestD then
                    bestD = d
                    best = o
                end
            end
        end
    end
    return best
end

-- Đi tới 1 điểm ngẫu nhiên trong PTS_PB[map] hoặc PTS[map] (method_422)
local function StepRandomPoint(st, map, nowMs, tag, label)
    local pts = (ModAcTacAcBa.PTS_PB and ModAcTacAcBa.PTS_PB[map]) or ModAcTacAcBa.PTS[map]
    if not pts or table.getn(pts) == 0 then
        return "ATAB_" .. tag .. "_KHONG_CO_DIEM"
    end
    if st.rndX and st.rndY then
        local _, m = GAutoAdapter.MoveTo(st.rndX, st.rndY, map, nowMs, 3)
        if m == "ARRIVED" or m == "KET_CUNG" or (nowMs - (st.rndAt or nowMs)) >= 25000 then
            st.rndX, st.rndY, st.rndAt = nil, nil, nil
            return "ATAB_" .. tag .. "_DOI_DIEM"
        end
        return "ATAB_" .. tag .. "_DI_DIEM"
    end
    local idx = math.random(1, table.getn(pts))
    local pt = pts[idx]
    st.rndX = pt[1]
    st.rndY = pt[2]
    st.rndAt = nowMs
    Log(label .. ": không thấy NPC, đi tới điểm ngẫu nhiên số " .. tostring(idx) .. " (" .. tostring(pt[1]) .. "," .. tostring(pt[2]) .. ")")
    GAutoAdapter.MoveTo(st.rndX, st.rndY, map, nowMs, 3)
    return "ATAB_" .. tag .. "_DI_DIEM"
end

local function StepAcTacOutside(st, scene, nowMs)
    local ui = U()
    ui.SetAutoTrain(false)
    local pickMap = tonumber(C.AtMap) or 0
    if st.atMapCfg ~= pickMap then
        st.atMapCfg = pickMap
        st.atMap = nil
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        st.atSid, st.atFirstAt, st.atBad = nil, nil, nil
        st.clickQ = nil
        st.npcWaitUntil = nil
        st.npcWaitLog = nil
    end

    if st.clickQ or st.npcWaitUntil or st.npcWaitLog then
        CaptureReply(st, ui, "atLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AT)
        if ref then
            Log("Ác Tặc: NPC từ chối (hết lượt): ", raw)
            return StopAt("HET_LUOT")
        end
    end
    if RunClickQueue(st, ui, nowMs, "AT", "Ác Tặc") then
        CaptureReply(st, ui, "atLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AT)
        if ref then
            Log("Ác Tặc: NPC từ chối (hết lượt): ", raw)
            return StopAt("HET_LUOT")
        end
        return "ATAB_AT_BAM_DONG"
    end
    if st.npcWaitUntil and nowMs < st.npcWaitUntil then
        Q.LogNpcReply(st, "Ác Tặc")
        return "ATAB_AT_CHO_VAO"
    end
    if st.npcWaitLog or (st.atSid and st.atFirstAt and (nowMs - st.atFirstAt) >= 10000) then
        st.npcWaitLog = nil
        st.npcWaitUntil = nil
        Q.LogNpcReply(st, "Ác Tặc")
        CaptureReply(st, ui, "atLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AT)
        if ref then
            Log("Ác Tặc: NPC từ chối (hết lượt): ", raw)
            return StopAt("HET_LUOT")
        end
        if ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
        if st.atSid then
            st.atBad = st.atBad or {}
            if not st.atBad[st.atSid] then
                st.atBad[st.atSid] = true
                st.atFails = (st.atFails or 0) + 1
                Log("Ác Tặc: bỏ NPC sid=" .. tostring(st.atSid) .. " (không vào được, lần " .. tostring(st.atFails) .. "/5)")
            end
            st.atSid = nil
            st.atFirstAt = nil
            if (st.atFails or 0) >= 5 then
                Log("Ác Tặc: 5 NPC liền không vào được. Trả lời lần cuối: ", tostring(st.atLastReply or ""))
                return StopAt("CHUA_VAO_DUOC")
            end
        end
    end

    if pickMap > 0 then
        if st.atMap ~= pickMap then
            st.atMap = pickMap
            Log("Ác Tặc: đi map chọn trên GUI " .. tostring(st.atMap) .. " (", SceneName(st.atMap) .. ")")
        end
    elseif not st.atMap then
        local idx = math.random(1, table.getn(ModAcTacAcBa.AC_TAC_MAPS))
        st.atMap = ModAcTacAcBa.AC_TAC_MAPS[idx]
        Log("Ác Tặc: chọn map " .. tostring(st.atMap) .. " (", SceneName(st.atMap) .. ")")
    end
    local map = st.atMap
    if scene ~= map then
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        local _, m = GAutoAdapter.MoveTo(100, 100, map, nowMs, 3)
        return "ATAB_AT_DI_MAP_" .. tostring(map) .. "_" .. tostring(m)
    end

    local px, py = ui.GetPos()
    st.atBad = st.atBad or {}
    local npc = FindNpcSkipBad("Ác Tặc Tạo Phản", px, py, 100, st.atBad, ui)
    if npc then
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        local r = Q.TalkAt(npc.x, npc.y, map, "Ác Tặc Tạo Phản", nowMs, "actac", 3)
        if r == "OPEN" then
            CaptureReply(st, ui, "atLastReply")
            local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AT)
            if ref then
                Log("Ác Tặc: NPC từ chối (hết lượt): ", raw)
                return StopAt("HET_LUOT")
            end
            if st.atSid ~= npc.sid then
                st.atSid = npc.sid
                st.atFirstAt = nowMs
            end
            StartNpcClick(st, ui, nowMs, "Ác Tặc", "AT")
            return "ATAB_AT_BAM_DONG"
        end
        return "ATAB_AT_NPC_" .. tostring(r)
    end

    return StepRandomPoint(st, map, nowMs, "AT", "Ác Tặc")
end

local function StepAcBaOutside(st, scene, nowMs)
    local ui = U()
    ui.SetAutoTrain(false)
    PruneAbNews(st, nowMs)
    local pick = tonumber(C.AbPhai) or 0
    if pick > 0 then
        if st.abPickLog ~= pick then
            st.abPickLog = pick
            st.rndX, st.rndY, st.rndAt = nil, nil, nil
            st.abSid, st.abFirstAt, st.abBad = nil, nil, nil
            Log("Ác Bá: đi phái chọn trên GUI (map " .. tostring(pick) .. ")")
        end
    else
        st.abPickLog = nil
    end
    local newsSect = (st.abNews and st.abNews[1] and st.abNews[1].map) or nil
    local sect = pick > 0 and pick or (newsSect or ModAcTacAcBa.MySect())
    if not sect or sect < 0 then return "ATAB_AB_KHONG_RO_MAP" end
    if st.abCurSect ~= sect then
        st.abCurSect = sect
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        st.abSid, st.abFirstAt, st.abBad = nil, nil, nil
    end

    if st.clickQ or st.npcWaitUntil or st.npcWaitLog then
        CaptureReply(st, ui, "abLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AB)
        if ref then
            Log("Ác Bá: NPC từ chối (hết lượt): ", raw)
            return StopAb("HET_LUOT")
        end
    end
    if RunClickQueue(st, ui, nowMs, "AB", "Ác Bá") then
        CaptureReply(st, ui, "abLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AB)
        if ref then
            Log("Ác Bá: NPC từ chối (hết lượt): ", raw)
            return StopAb("HET_LUOT")
        end
        return "ATAB_AB_BAM_DONG"
    end
    if st.npcWaitUntil and nowMs < st.npcWaitUntil then
        Q.LogNpcReply(st, "Ác Bá")
        return "ATAB_AB_CHO_VAO"
    end
    if st.npcWaitLog or (st.abSid and st.abFirstAt and (nowMs - st.abFirstAt) >= 10000) then
        st.npcWaitLog = nil
        st.npcWaitUntil = nil
        Q.LogNpcReply(st, "Ác Bá")
        CaptureReply(st, ui, "abLastReply")
        local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AB)
        if ref then
            Log("Ác Bá: NPC từ chối (hết lượt): ", raw)
            return StopAb("HET_LUOT")
        end
        if ui.NpcDialogOpen and ui.NpcDialogOpen() then ui.NpcClose() end
        if st.abSid then
            st.abBad = st.abBad or {}
            if not st.abBad[st.abSid] then
                st.abBad[st.abSid] = true
                st.abFails = (st.abFails or 0) + 1
                Log("Ác Bá: bỏ NPC sid=" .. tostring(st.abSid) .. " (không vào được, lần " .. tostring(st.abFails) .. "/5)")
            end
            st.abSid = nil
            st.abFirstAt = nil
            if (st.abFails or 0) >= 5 then
                Log("Ác Bá: 5 NPC liền không vào được. Trả lời lần cuối: ", tostring(st.abLastReply or ""))
                return StopAb("CHUA_VAO_DUOC")
            end
        end
    end

    if scene ~= sect then
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        local _, m = GAutoAdapter.MoveTo(100, 100, sect, nowMs, 3)
        return "ATAB_AB_DI_MAP_" .. tostring(sect) .. "_" .. tostring(m)
    end

    local px, py = ui.GetPos()
    st.abBad = st.abBad or {}
    local npc = FindNpcSkipBad("Giang hồ tà đạo", px, py, 100, st.abBad, ui)
    if npc then
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        local r = Q.TalkAt(npc.x, npc.y, sect, "Giang hồ tà đạo", nowMs, "acba", 3)
        if r == "OPEN" then
            CaptureReply(st, ui, "abLastReply")
            local ref, raw = Q.InstRefused(st, ModAcTacAcBa.REFUSE_AB)
            if ref then
                Log("Ác Bá: NPC từ chối (hết lượt): ", raw)
                return StopAb("HET_LUOT")
            end
            if st.abSid ~= npc.sid then
                st.abSid = npc.sid
                st.abFirstAt = nowMs
            end
            StartNpcClick(st, ui, nowMs, "Ác Bá", "AB")
            return "ATAB_AB_BAM_DONG"
        end
        return "ATAB_AB_NPC_" .. tostring(r)
    end

    return StepRandomPoint(st, sect, nowMs, "AB", "Ác Bá")
end

function ModAcTacAcBa.Step(nowMs, force)
    -- force = "AT" / "AB": gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là Ác Tặc / Ác Bá
    Q = KLQuest
    local cfg = ModAcTacAcBa.Config
    local enAT = cfg.EnabledAcTac or force == "AT"
    local enAB = cfg.EnabledAcBa or force == "AB"
    if not enAT and not enAB then return "ATAB_OFF" end
    if not Q then return "ATAB_CHUA_NAP_KLQUEST" end

    local st = ModAcTacAcBa.State
    local ui = U()
    if enAB then CheckSysMsg(st, ui, nowMs) end
    local scene = ui.GetScene()
    if scene ~= st.lastScene then
        st.lastScene = scene
        st.idx = nil
        st.did8 = nil
        st.off8x = nil
        st.off8y = nil
        st.off8At = nil
        st.mobAt = nil
        st.clickQ = nil
        st.npcWaitUntil = nil
        st.npcWaitLog = nil
        st.atSid = nil
        st.atFirstAt = nil
        st.abSid = nil
        st.abFirstAt = nil
        st.rndX = nil
        st.rndY = nil
        st.rndAt = nil
        st.bossDeadAt = nil
        st.deadBossSids = nil
        st.noMobSince = nil
        st.titleWarned = nil
    end

    if enAT and Q.InstCheck(st, "AT", nowMs) then
        st.atFails = 0
        Q.InstLog(st, "AT", nowMs)
        return StepInInst(st, st.instScene, nowMs, "AT", false)
    end
    if enAB and Q.InstCheck(st, "AB", nowMs) then
        st.abFails = 0
        st.abInInst = true
        st.abDoneSect = st.instSect
        Q.InstLog(st, "AB", nowMs)
        return StepInInst(st, st.instScene, nowMs, "AB", true)
    end

    if st.abInInst then
        local doneSect = st.abDoneSect
        st.abInInst = nil
        st.abDoneSect = nil
        if doneSect and RemoveAbNews(st, doneSect) then
            Log("Ác Bá: xong lượt ở phái (map " .. tostring(doneSect) .. "), bỏ tin phái này.")
        end
    end

    if enAT then
        return StepAcTacOutside(st, scene, nowMs)
    end
    if enAB then
        return StepAcBaOutside(st, scene, nowMs)
    end
    return "ATAB_OFF"
end
