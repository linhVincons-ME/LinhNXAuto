-- ============================================================================
-- Ác Tặc & Ác Bá (ATAB-3b, 20/12, theo iAuto + SPEC 47a mục 7).
--   * Ác Tặc: giờ {13,15,17,19,21,2}; chọn ngẫu nhiên 1 map trong 3 Tung Sơn, 4 Thái Hồ, 6 Vô Lượng Sơn,
--             7 Kiếm Các, 8 Đôn Hoàng; đi tới (100,100); tìm NPC "Ác Tặc Tạo Phản" (không có thì đi ngẫu nhiên
--             PTS[map]); bấm 50013/-1 (không có thì lần lượt mọi dòng cách 300 ms), chờ 5 s.
--             Trong phó bản 48: đánh quái trong 18 ô, hết quái thì tuần tra lần lượt PTS[48] (bất kể giờ).
--   * Ác Bá: giờ {0,4,10,12,16,20,22} phút <= 30 hoặc từ phút 55 của giờ trước; nghe KL3DUI._lastSysMsg
--            tìm phái báo "tà đạo"/"giang hồ" (hết hạn 40 phút, chưa có thì về phái mình MySect()) ở (100,100);
--            tìm NPC "Giang hồ tà đạo" (bỏ sid quá 10 s chưa vào; không có thì đi ngẫu nhiên PTS[sect]); bấm như Ác Tặc.
--            Trong phó bản 139..147: đánh quái trong 18 ô, hết quái lần đầu lệch ±8 ô, sau đó tuần tra PTS[scene] (bất kể giờ).
-- Lua 5.0.1: không dùng toán tử độ dài / %, gmatch/match, ..., s:method(), biến L theo sau [, dấu backslash.
-- ============================================================================
ModAcTacAcBa = ModAcTacAcBa or {}
ModAcTacAcBa.Config = ModAcTacAcBa.Config or {}
local C = ModAcTacAcBa.Config
if C.EnabledAcTac == nil then C.EnabledAcTac = false end
if C.EnabledAcBa == nil then C.EnabledAcBa = false end
if C.AbPhai == nil then C.AbPhai = 0 end

ModAcTacAcBa.VER = "ATAB-3b (20/12, theo iAuto + 47a-2)"
ModAcTacAcBa.State = {}

ModAcTacAcBa.AC_TAC_MAPS = { 3, 4, 6, 7, 8 }
ModAcTacAcBa.AC_TAC_HOURS = { [13] = true, [15] = true, [17] = true, [19] = true, [21] = true, [2] = true }
ModAcTacAcBa.AC_BA_HOURS  = { [0] = true, [4] = true, [10] = true, [12] = true, [16] = true, [20] = true, [22] = true }
ModAcTacAcBa.AB_SECT_TTL_MS = 40 * 60 * 1000
ModAcTacAcBa.AC_TAC_INST = 48
ModAcTacAcBa.AB_INST = {
    [139] = 9, [140] = 10, [141] = 11, [142] = 12, [143] = 13,
    [144] = 14, [145] = 15, [146] = 16, [147] = 17,
}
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
    [48] = { {90,80}, {96,84}, {110,44}, {103,16}, {59,23}, {32,25}, {20,31}, {19,21}, {45,76}, {23,95} }, -- iAuto [MAP] 170
    [139] = { {92,113}, {107,95}, {91,110}, {71,84}, {109,84}, {95,76}, {96,79}, {95,130} }, -- iAuto [MAP] 173
    [140] = { {83,98}, {69,107}, {69,90}, {43,110}, {45,76}, {56,58}, {84,65}, {67,68} }, -- iAuto [MAP] 174
    [141] = { {98,145}, {97,104}, {96,79}, {97,69}, {106,68}, {97,54} }, -- iAuto [MAP] 175
    [142] = { {102,167}, {80,135}, {81,104}, {59,101}, {77,86}, {46,58}, {87,57}, {94,58}, {87,55}, {74,139} }, -- iAuto [MAP] 176
    [143] = { {95,115}, {75,108}, {114,106}, {96,90}, {70,54}, {42,48}, {86,36}, {109,36}, {153,46}, {146,57}, {122,65}, {96,38} }, -- iAuto [MAP] 177
    [144] = { {46,149}, {67,145}, {123,136}, {142,126}, {146,57}, {64,61}, {52,67}, {120,90}, {127,75}, {110,92} }, -- iAuto [MAP] 178
    [145] = { {89,144}, {86,88}, {66,112}, {52,90}, {46,47}, {113,110}, {112,101}, {95,61}, {95,41}, {51,61}, {44,51}, {57,56}, {38,109}, {53,89}, {95,41} }, -- iAuto [MAP] 179
    [146] = { {96,134}, {95,101}, {96,74}, {74,53}, {95,50} }, -- iAuto [MAP] 180
    [147] = { {78,115}, {110,118}, {80,97}, {73,98}, {113,96}, {94,63}, {61,49}, {61,62}, {119,50}, {94,47}, {105,38}, {38,34} }, -- iAuto [MAP] 181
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

local SECT_KEYS = {
    { map = 9,  name = "Thiếu Lâm",  keys = { "thiếu lâm" } },
    { map = 10, name = "Cái Bang",   keys = { "cái bang" } },
    { map = 11, name = "Minh Giáo",  keys = { "minh giáo" } },
    { map = 12, name = "Võ Đang",    keys = { "võ đang", "võ đương" } },
    { map = 13, name = "Thiên Long", keys = { "thiên long" } },
    { map = 14, name = "Tiêu Dao",   keys = { "tiêu dao", "tiêu diêu" } },
    { map = 15, name = "Nga My",     keys = { "nga my", "nga mi" } },
    { map = 16, name = "Tinh Túc",   keys = { "tinh túc" } },
    { map = 17, name = "Thiên Sơn",  keys = { "thiên sơn" } },
    { map = 435, name = "Mộ Dung",       keys = { "mộ dung" } },
    { map = 521, name = "Đường Môn",     keys = { "đường môn", "đường gia bảo" } },
    { map = -1,  name = "Mạn Đà",        keys = { "mạn đà" } }, -- chưa rõ scene, chờ Sandy xác minh
    { map = 720, name = "Đào Hoa Đảo",   keys = { "đào hoa đảo" } },
    { map = 318, name = "Vạn Kiếm Cốc",  keys = { "vạn kiếm", "tuyệt tình" } },
    { map = 437, name = "Ác Nhân Cốc",   keys = { "ác nhân" } },
    { map = 197, name = "Quỷ Cốc",       keys = { "quỷ cốc" } },
    { map = 438, name = "Côn Luân",      keys = { "côn luân" } },
}

local function GetNowHM()
    if not (os and type(os.date) == "function") then return nil, nil end
    local ok, d = pcall(os.date, "*t")
    if ok and type(d) == "table" then
        local h = tonumber(d.hour)
        local m = tonumber(d.min)
        if h ~= nil and m ~= nil then return h, m end
    end
    return nil, nil
end

local function IsAcTacTime(h)
    if h == nil then return true end
    return ModAcTacAcBa.AC_TAC_HOURS[h] == true
end

local function IsAcBaTime(h, m)
    if h == nil or m == nil then return true end
    if ModAcTacAcBa.AC_BA_HOURS[h] and m <= 30 then return true end
    local nextH = h + 1
    if nextH >= 24 then nextH = 0 end
    if ModAcTacAcBa.AC_BA_HOURS[nextH] and m >= 55 then return true end
    return false
end

-- 47e (review tổng lỗi 2a): cho kl3d_auto_main chen Ác Tặc / Ác Bá trước Sư Môn khi đúng giờ
-- hoặc đang trong phó bản Ác Tặc / Ác Bá; ngoài giờ nhường lại.
function ModAcTacAcBa.ShouldRunNow()
    local cfg = ModAcTacAcBa.Config
    if not cfg or not (cfg.EnabledAcTac or cfg.EnabledAcBa) then return false end
    local sc = -1
    pcall(function() sc = U().GetScene() end)
    if cfg.EnabledAcTac and sc == ModAcTacAcBa.AC_TAC_INST then return true end
    if cfg.EnabledAcBa and ModAcTacAcBa.AB_INST[sc] then return true end
    local h, m = GetNowHM()
    if h == nil then return false end
    if cfg.EnabledAcTac and IsAcTacTime(h) then return true end
    if cfg.EnabledAcBa and IsAcBaTime(h, m) then return true end
    return false
end

local function LogWaitOnce(st, key, h, m, label)
    local hk = (h ~= nil) and h or -1
    if st[key] == hk then return end
    st[key] = hk
    if h ~= nil and m ~= nil then
        Log(label .. ": ngoài giờ (" .. string.format("%02d:%02d", h, m) .. "), đứng chờ.")
    else
        Log(label .. ": ngoài giờ, đứng chờ.")
    end
end

local function CheckSysMsg(st, ui, nowMs)
    if not (Q and Q.HasKey) then return end
    local msg = ui and ui._lastSysMsg
    if type(msg) ~= "table" then return end
    local txt = msg.text
    if type(txt) ~= "string" or txt == "" then return end
    local at = tonumber(msg.at) or 0
    if txt == st.lastSysText and (at == 0 or at == st.lastSysAt) then return end
    st.lastSysText = txt
    st.lastSysAt = at
    if not Q.HasKey(txt, { "tà đạo", "giang hồ" }) then return end
    for _, s in ipairs(SECT_KEYS) do
        if Q.HasKey(txt, s.keys) then
            if not s.map or s.map < 0 then
                Log("Ác Bá: hệ thống báo Giang hồ tà đạo ở " .. s.name .. " nhưng chưa rõ scene (chờ Sandy xác minh), bỏ qua.")
                return
            end
            local prev = st.abSect
            st.abSect = s.map
            st.abSectAt = nowMs
            if prev ~= s.map and (tonumber(C.AbPhai) or 0) <= 0 then
                st.rndX, st.rndY, st.rndAt = nil, nil, nil
                st.abSid, st.abFirstAt, st.abBad = nil, nil, nil
            end
            Log("Ác Bá: hệ thống báo Giang hồ tà đạo ở " .. s.name .. " (map " .. tostring(s.map) .. ")")
            return
        end
    end
end

local function SceneName(id)
    local s = ""
    pcall(function() s = tostring(GetCurrentSceneNameById(id) or "") end)
    s = string.gsub(s, "^%s+", "")
    return (string.gsub(s, "%s+$", ""))
end

function ModAcTacAcBa.InstSect(scene)
    return ModAcTacAcBa.AB_INST[scene]
end

function ModAcTacAcBa.MySect()
    local mp = -1
    pcall(function() mp = tonumber(Player:GetData("MEMPAI")) or -1 end)
    return ModAcTacAcBa.MENPAI_MAP[mp]
end

function ModAcTacAcBa.Reset()
    ModAcTacAcBa.State = {}
end

local function HasAliveMobNear(px, py, radius, ui)
    local mobs = Q.ListMobs()
    if not mobs then return false end
    local petSkip = {}
    if ui.MyPetNames then
        local okp, res = pcall(ui.MyPetNames)
        if okp and type(res) == "table" then petSkip = res end
    end
    for _, mb in ipairs(mobs) do
        if mb.flag == 0 and mb.hp ~= 0 and not petSkip[mb.name] then
            if ui.Dist(px, py, mb.x, mb.y) <= radius then
                return true
            end
        end
    end
    return false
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

local function StepInInst(st, scene, nowMs, tag, isAcBa)
    local ui = U()
    local px, py = ui.GetPos()
    if ui.NpcDialogOpen() then ui.NpcClose() end
    if HasAliveMobNear(px, py, 18, ui) then
        st.mobAt = nowMs
    end
    if st.mobAt and (nowMs - st.mobAt) <= 2000 then
        st.off8x, st.off8y, st.off8At = nil, nil, nil
        pcall(ui.FightStep, false, 18, -1, px, py, nowMs)
        if not st.pickAt or nowMs - st.pickAt >= 3000 then
            st.pickAt = nowMs
            if ui.PickAll then pcall(ui.PickAll) end
        end
        return "ATAB_" .. tag .. "_DANH_TRAIN"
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

    local idx = PatrolInst(st, ModAcTacAcBa.PTS[scene], scene, nowMs)
    if not idx then return "ATAB_" .. tag .. "_KHONG_CO_DIEM" end
    return "ATAB_" .. tag .. "_DI_DIEM_" .. tostring(idx)
end

local function RunClickQueue(st, ui, nowMs)
    if not st.clickQ then return false end
    if nowMs < (st.clickQAt or 0) then return true end
    local item = st.clickQ[st.clickQi]
    if not item then
        st.clickQ = nil
        return false
    end
    if ui.NpcDialogOpen() then
        ui.NpcClick(item.i, item.script, item.opt)
    end
    st.clickQi = st.clickQi + 1
    st.clickQAt = nowMs + 300
    return true
end

local function StartNpcClick(st, ui, nowMs, label)
    local opts = ui.NpcOptions()
    Log(label .. ": dòng NPC: ", Q.OptionsText())
    local found50013 = nil
    for _, o in ipairs(opts) do
        if o.script == 50013 and o.opt == -1 then
            found50013 = o
            break
        end
    end
    if found50013 then
        ui.NpcClick(found50013.i, found50013.script, found50013.opt)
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

-- Đi tới 1 điểm ngẫu nhiên trong PTS[map] (method_422)
local function StepRandomPoint(st, map, nowMs, tag, label)
    local pts = ModAcTacAcBa.PTS[map]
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
    if RunClickQueue(st, ui, nowMs) then return "ATAB_AT_BAM_DONG" end
    if st.npcWaitUntil and nowMs < st.npcWaitUntil then return "ATAB_AT_CHO_VAO" end

    if not st.atMap then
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
    local npc = ui.NpcFind(ui.ToGame("Ác Tặc Tạo Phản"), px, py, 100)
    if npc then
        st.rndX, st.rndY, st.rndAt = nil, nil, nil
        local r = Q.TalkAt(npc.x, npc.y, map, "Ác Tặc Tạo Phản", nowMs, "actac", 3)
        if r == "OPEN" then
            StartNpcClick(st, ui, nowMs, "Ác Tặc")
            return "ATAB_AT_BAM_DONG"
        end
        return "ATAB_AT_NPC_" .. tostring(r)
    end

    return StepRandomPoint(st, map, nowMs, "AT", "Ác Tặc")
end

local function StepAcBaOutside(st, scene, nowMs)
    local ui = U()
    ui.SetAutoTrain(false)
    if st.abSect and st.abSectAt and (nowMs - st.abSectAt) > ModAcTacAcBa.AB_SECT_TTL_MS then
        st.abSect = nil
        st.abSectAt = nil
    end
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
    local sect = pick > 0 and pick or (st.abSect or ModAcTacAcBa.MySect())
    if not sect or sect < 0 then return "ATAB_AB_KHONG_RO_MAP" end

    if RunClickQueue(st, ui, nowMs) then return "ATAB_AB_BAM_DONG" end
    if st.abSid and st.abFirstAt and (nowMs - st.abFirstAt) >= 10000 then
        st.abBad = st.abBad or {}
        st.abBad[st.abSid] = true
        Log("Ác Bá: bỏ NPC sid=" .. tostring(st.abSid) .. " (quá 10 s chưa vào)")
        st.abSid = nil
        st.abFirstAt = nil
        st.npcWaitUntil = nil
    end
    if st.npcWaitUntil and nowMs < st.npcWaitUntil then return "ATAB_AB_CHO_VAO" end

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
            if st.abSid ~= npc.sid then
                st.abSid = npc.sid
                st.abFirstAt = nowMs
            end
            StartNpcClick(st, ui, nowMs, "Ác Bá")
            return "ATAB_AB_BAM_DONG"
        end
        return "ATAB_AB_NPC_" .. tostring(r)
    end

    return StepRandomPoint(st, sect, nowMs, "AB", "Ác Bá")
end

function ModAcTacAcBa.Step(nowMs, force)
    -- force = "AT" / "AB": gọi từ Lv28-40 (mod_chinh_tuyen) khi Q chính tuyến là Ác Tặc / Ác Bá
    local cfg = ModAcTacAcBa.Config
    local enAT = cfg.EnabledAcTac or force == "AT"
    local enAB = cfg.EnabledAcBa or force == "AB"
    if not enAT and not enAB then return "ATAB_OFF" end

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
        st.abSid = nil
        st.abFirstAt = nil
        st.rndX = nil
        st.rndY = nil
        st.rndAt = nil
    end

    if enAT and scene == ModAcTacAcBa.AC_TAC_INST then
        return StepInInst(st, scene, nowMs, "AT", false)
    end
    if enAB and ModAcTacAcBa.AB_INST[scene] then
        return StepInInst(st, scene, nowMs, "AB", true)
    end

    local h, m = GetNowHM()
    -- force (Q chính tuyến Lv28-40) không theo khung giờ
    local atOk = enAT and (force == "AT" or IsAcTacTime(h))
    local abOk = enAB and (force == "AB" or IsAcBaTime(h, m))
    if atOk then
        return StepAcTacOutside(st, scene, nowMs)
    end
    if abOk then
        return StepAcBaOutside(st, scene, nowMs)
    end

    ui.SetAutoTrain(false)
    st.clickQ = nil
    if enAT then
        LogWaitOnce(st, "atWaitLogHour", h, m, "Ác Tặc")
        return "ATAB_AT_CHO_GIO"
    end
    if enAB then
        LogWaitOnce(st, "abWaitLogHour", h, m, "Ác Bá")
        return "ATAB_AB_CHO_GIO"
    end
    return "ATAB_OFF"
end
