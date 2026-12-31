-- QB-22: Q bang giu dung Q trong pho ban, ho tong khong bo thu, tranh cong, loi thoat, dong ho ket, QB-21
local QB = ModQBang
local C = QB.Config
local function G(s) return KL3DUI.ToGame(s) end

local S = {
    missions = {},
    moveTargets = {},
    moveForce = nil,
    talkedSids = {},
    abandoned = {},
    keepMissionOnAbandon = false,
    logLoi = {},
    savedFiles = {},
    fileWrites = {},
    quenKetN = 0,
    noTravel = false,
}

local origMoveTo = GAutoAdapter.MoveTo
local origQuenKet = GAutoAdapter.QuenKet
local origLogLoi = GAutoAdapter.LogLoi
local origListNpcs = KL3D_ListNpcs
local origListMobs = KL3D_ListMobs
local origTalkToNpc = Player.TalkToNpc
local origMemo = DataPool.GetPlayerMission_Memo
local origDisp = DataPool.GetPlayerMission_Display
local origVar = DataPool.GetPlayerMission_Variable
local origAbandon = KL3DUI.MissionAbandon
local origIo = io
local origDumpDir = KL3DUI.DumpDir

KL3DUI.DumpDir = "mem_qb22"

io = {
    open = function(path, mode)
        if mode == "w" then
            local buf = {}
            return {
                write = function(_, s) table.insert(buf, tostring(s)) end,
                close = function()
                    local txt = table.concat(buf)
                    S.savedFiles[path] = txt
                    table.insert(S.fileWrites, { path = path, text = txt })
                end,
            }
        elseif mode == "r" then
            local txt = S.savedFiles[path]
            if not txt then return nil end
            local lines = {}
            local pos, n = 1, string.len(txt)
            while pos <= n do
                local nl = string.find(txt, string.char(10), pos, true)
                local ln = nl and string.sub(txt, pos, nl - 1) or string.sub(txt, pos)
                table.insert(lines, ln)
                if not nl then break end
                pos = nl + 1
            end
            local idx = 0
            return {
                lines = function()
                    return function()
                        idx = idx + 1
                        return lines[idx]
                    end
                end,
                close = function() end,
            }
        end
        return nil
    end,
}

GAutoAdapter.MoveTo = function(x, y, sc, now, tol, npc)
    table.insert(S.moveTargets, { x = x, y = y, sc = sc, tol = tol })
    if S.moveForce then
        return false, S.moveForce
    end
    return origMoveTo(x, y, sc, now, tol, npc)
end

GAutoAdapter.QuenKet = function()
    S.quenKetN = S.quenKetN + 1
    if origQuenKet then return origQuenKet() end
end

GAutoAdapter.LogLoi = function(tag, msg)
    table.insert(S.logLoi, { tag = tostring(tag), msg = tostring(msg) })
    if origLogLoi then pcall(origLogLoi, tag, msg) end
end

KL3D_ListNpcs = function()
    local t = {}
    for _, n in ipairs(W.npcs) do
        table.insert(t, string.format("%d,%.1f,%.1f,%s;", n.sid, n.x, n.y, G(n.name)))
    end
    return table.concat(t)
end

KL3D_ListMobs = function()
    local t = {}
    for _, m in ipairs(W.mobs) do
        table.insert(t, string.format("%d,%.1f,%.1f,%d,%d,%s;", m.sid, m.x, m.y, m.hp, (m.hp == 0) and 1 or 0, G(m.name)))
    end
    return table.concat(t), "OK"
end

function Player:TalkToNpc(sid)
    table.insert(S.talkedSids, sid)
    return origTalkToNpc(self, sid)
end

function DataPool:GetPlayerMission_Memo(i)
    local m = S.missions[i + 1]
    if not m then return nil end
    return m.name, m.memo
end

function DataPool:GetPlayerMission_Display(i, col)
    local m = S.missions[i + 1]
    if not m then return -1 end
    if col == 7 then return m.id or -1 end
    return 0
end

function DataPool:GetPlayerMission_Variable(i, col)
    local m = S.missions[i + 1]
    if not m then return 0 end
    if col == 0 then return m.v0 or 0 end
    return 0
end

KL3DUI.MissionAbandon = function(id)
    table.insert(S.abandoned, id)
    if not S.keepMissionOnAbandon then
        local out = {}
        for _, m in ipairs(S.missions) do
            if m.id ~= id then table.insert(out, m) end
        end
        S.missions = out
    end
    return true
end

local function Fresh(order, keepFiles)
    QB.Reset()
    C.Enabled = true
    C.Chu = {}
    C.Order = {}
    for _, id in ipairs(order or { "PhatTrien" }) do
        C.Chu[id] = true
        table.insert(C.Order, id)
    end
    S.missions = {}
    S.moveTargets = {}
    S.moveForce = nil
    S.talkedSids = {}
    S.abandoned = {}
    S.keepMissionOnAbandon = false
    S.logLoi = {}
    S.quenKetN = 0
    if not keepFiles then
        S.savedFiles = {}
        S.fileWrites = {}
    end
    W.log = {}
    W.clicks = {}
    W.opts = {}
    W.open = false
    W.mobs = {}
    W.npcs = {}
    W.moves = {}
    W.speed = 4
    W.fights = 0
    W.lastFight = nil
    W.onTalk = nil
    W.onClick = nil
    KL3DUI._last = {}
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
    W.now = W.now + 2000000
end

local function Step(ms)
    Tick(ms or 1000)
    return QB.Step(W.now)
end

local function LastMove()
    local n = table.getn(S.moveTargets)
    return n > 0 and S.moveTargets[n] or nil
end

local function HasLogLoi(tag)
    for _, e in ipairs(S.logLoi) do
        if e.tag == tag then return true end
    end
    return false
end

local function Dist(x1, y1, x2, y2)
    local dx, dy = x1 - x2, y1 - y2
    return math.sqrt(dx * dx + dy * dy)
end

local MEMO_HT = G("Hộ tống #RKê Mê Thất#W đến gần KimCầm")
local MEMO_TN = G("Tìm #YTrầm Hương#W")
local ORDER_4 = { "CongTrinh", "KhuyechTruong", "ThuongNghiep", "PhatTrien" }

-- ===== 2.1: Giu Q cua pho ban =====
-- 1a. Dung lai chuoi 09:36-10:01: ThuongNghiep dang nghi 10p -> vao Muc truong 117 128x128 -> het nghi van QB_PhatTrien_*
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 },
}
QB.State.rest = { ThuongNghiep = { at = W.now, ms = 600000, why = "TAM_NGHI", user = false } }
local r1a_city = Step(1000) -- curChuId = PhatTrien
Goto(117, "Mục trường", 69, 113, 128)
W.npcs = { { sid = 3001, x = 70, y = 110, name = "Kê Mê Thất" } }
local r1a_in = Step(1000) -- dat st.pbQ = PhatTrien, ghi file
local pbFile = S.savedFiles["mem_qb22/kl3d_qb_pb_Test.txt"] or ""
-- Cho qua 11 phut (ThuongNghiep het nghi 10 phut)
W.now = W.now + 660000
QB.State.stepAt = W.now - 1000
QB.State.memoAt = W.now
local r1a_after = Step(1000)
T("1a Chuoi 09:36-10:01: ThuongNghiep het nghi trong Muc truong 117 van giu QB_PhatTrien_*",
    string.sub(r1a_city, 1, 13) == "QB_PhatTrien_"
    and string.sub(r1a_in, 1, 13) == "QB_PhatTrien_"
    and string.sub(r1a_after, 1, 13) == "QB_PhatTrien_"
    and QB.State.pbQ and QB.State.pbQ.chuId == "PhatTrien"
    and string.find(pbFile, "chu=PhatTrien", 1, true) ~= nil,
    "city=" .. tostring(r1a_city) .. " in=" .. tostring(r1a_in) .. " after=" .. tostring(r1a_after))

-- 1b. Nap lai Lua (QB.Reset()) giua pho ban: khoi phuc tu file nho
QB.Reset()
local r1b = Step(1000)
T("1b Nap lai Lua (QB.Reset) giua pho ban: khoi phuc tu file nho -> van QB_PhatTrien_*",
    string.sub(r1b, 1, 13) == "QB_PhatTrien_"
    and QB.State.pbQ and QB.State.pbQ.chuId == "PhatTrien" and QB.State.pbQ.qId == 600009,
    "r1b=" .. tostring(r1b))

-- 1c. Nap lai Lua KHONG co file nho: doan 600009 + 128x128 -> PhatTrien
S.savedFiles = {}
QB.Reset()
local r1c = Step(1000)
T("1c Nap lai Lua khong co file nho: map 128x128 + Q 600009 -> doan PhatTrien",
    string.sub(r1c, 1, 13) == "QB_PhatTrien_"
    and QB.State.pbQ and QB.State.pbQ.chuId == "PhatTrien" and QB.State.pbQ.qId == 600009,
    "r1c=" .. tostring(r1c))

-- 1d. ResetTam giu pbQ & ht trong pho ban; ra khoi pho ban thi xoa pbQ, ht va ghi scene=-1
QB.ResetTam()
local keptAfterTam = (QB.State.pbQ ~= nil and QB.State.ht ~= nil)
Goto(295, "Nhạn môn 4", 100, 55, 160)
Step(1000)
local clearedFile = S.savedFiles["mem_qb22/kl3d_qb_pb_Test.txt"] or ""
T("1d ResetTam giu pbQ/ht; ra khoi pho ban xoa pbQ/ht va file ghi scene=-1",
    keptAfterTam and QB.State.pbQ == nil and QB.State.ht == nil
    and string.find(clearedFile, "scene=-1", 1, true) ~= nil,
    "kept=" .. tostring(keptAfterTam) .. " file=" .. tostring(clearedFile))

-- 1e. Co st.pbQ nhung Q do khong con trong so -> KHONG lam ThuongNghiep trong PB, cho 60s roi roi
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 },
}
QB.State.rest = { ThuongNghiep = { at = W.now, ms = 600000, why = "TAM_NGHI", user = false } }
Step(1000)
Goto(117, "Mục trường", 69, 113, 128)
Step(1000) -- pbQ = PhatTrien
QB.State.rest = nil -- ThuongNghiep san sang
-- Xoa Q 600009 khoi so (chi con 600018)
S.missions = { { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 } }
local r1e_wait = Step(1000)
W.now = W.now + 61000
QB.State.stepAt = W.now - 1000
local r1e_exit = Step(1000)
T("1e Q pho ban khong con trong so: khong lam ThuongNghiep, cho 60s (PB_CHO_GAME_DUA_RA) roi ra cong",
    r1e_wait == "QB_PhatTrien_PB_CHO_GAME_DUA_RA"
    and r1e_exit == "QB_PhatTrien_PB_HT_THOAT_CONG",
    "wait=" .. tostring(r1e_wait) .. " exit=" .. tostring(r1e_exit))

-- ===== 2.2: Khong ra duoc pho ban =====
-- 2a. Pho ban thuong (64x64) khong co NPC roi -> leaveStuck -> KHONG_RA_DUOC_PHO_BAN -> quay lai dung PhatTrien
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600011, name = G("Phát Triển"), memo = G("Diệt quái trong phó bản"), v0 = 0 },
}
QB.State.rest = { ThuongNghiep = { at = W.now, ms = 600000, why = "TAM_NGHI", user = false } }
Step(1000)
Goto(850, "Thị tập", 30, 30, 64)
Step(1000) -- pbQ = PhatTrien (qId=600011, 64x64)
QB.State.rest = nil
QB.State.leaveStuck = "PhatTrien"
local r2a_fail = ""
for _ = 1, 35 do
    r2a_fail = Step(1500)
    if r2a_fail == "QB_KET_KHONG_RA_DUOC_PB_DANH_TIEP" then break end
end
local r2a_next = Step(1000)
T("2a Khong ra duoc pho ban -> quay lai PhatTrien (khong nhay sang ThuongNghiep)",
    r2a_fail == "QB_KET_KHONG_RA_DUOC_PB_DANH_TIEP"
    and string.sub(r2a_next, 1, 13) == "QB_PhatTrien_",
    "fail=" .. tostring(r2a_fail) .. " next=" .. tostring(r2a_next))

-- 2b. Ket 15 phut trong Muc truong 128x128 (khi dang mat dau thu): ra bang cong (80,117), khong tim NPC
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
Step(1000)
Goto(117, "Mục trường", 69, 113, 128)
Step(1000)
-- Gia lap ket qua 15 phut
QB.State.memoAt = W.now - 905000
local r2b_1 = Step(1000)
S.moveTargets = {}
local r2b_2 = Step(1000)
local m2b = LastMove()
T("2b Ket 15 phut trong Muc truong: ra bang cong (80,117)",
    r2b_1 == "QB_KET_15P_ROI_PB_PhatTrien"
    and r2b_2 == "QB_PhatTrien_PB_HT_THOAT_CONG"
    and m2b and m2b.x == 80 and m2b.y == 117,
    "r1=" .. tostring(r2b_1) .. " r2=" .. tostring(r2b_2) .. " m=" .. tostring(m2b and m2b.x) .. "," .. tostring(m2b and m2b.y))

-- ===== 2.3: Bam thu kieu iAuto =====
-- 3a. Thu chay xa trong khi co quai: duoi theo thu, khong dung danh, van bam thu
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 50, 50, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.npcs = { { sid = 3101, x = 60, y = 50, name = "Kê Mê Thất" } }
W.mobs = { { sid = 4101, x = 51, y = 50, hp = 100, name = "Hùng Sư" } }
local r3a = Step(1000)
local m3a = LastMove()
T("3a Thu cach > 2 o trong khi co quai: duoi theo thu, khong dung danh, bam thu",
    r3a == "QB_PhatTrien_PB_PB_HT_THEO_THU"
    and W.fights == 0
    and m3a and m3a.x == 60 and m3a.y == 50
    and S.talkedSids[1] == 3101,
    "r3a=" .. tostring(r3a) .. " fights=" .. tostring(W.fights) .. " talk=" .. tostring(S.talkedSids[1]))

-- 3b. Thu <= 2 o: co quai -> Fight quanh thu rad=8; het quai -> bam thu moi 2s (PB_HT_BAM_THU / PB_HT_CHO_THU)
W.x, W.y = 59, 50
W.mobs = { { sid = 4102, x = 64, y = 50, hp = 100, name = "Hùng Sư" } }
local r3b_fight = Step(1000)
W.mobs = {}
S.talkedSids = {}
local r3b_wait = Step(500) -- chua du 2s tu lan bam truoc
local r3b_click = Step(2000) -- du 2s -> bam thu
T("3b Thu <= 2 o: co quai danh rad=8; het quai bam moi 2s (CHO_THU -> BAM_THU)",
    string.find(r3b_fight, "DANH_", 1, true) ~= nil
    and W.lastFight and W.lastFight.r == 8
    and r3b_wait == "QB_PhatTrien_PB_PB_HT_CHO_THU"
    and r3b_click == "QB_PhatTrien_PB_PB_HT_BAM_THU"
    and S.talkedSids[1] == 3101,
    "fight=" .. tostring(r3b_fight) .. " wait=" .. tostring(r3b_wait) .. " click=" .. tostring(r3b_click))

-- 3c. Mat dau thu -> toi cho thay cuoi truoc roi moi 17 diem
W.x, W.y = 40, 40
W.npcs = {} -- mat dau thu (cho thay cuoi la (60,50))
S.moveTargets = {}
local r3c = Step(1000)
local m3c = LastMove()
T("3c Mat dau thu: toi cho thay cuoi (60,50) truoc",
    r3c == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and m3c and m3c.x == 60 and m3c.y == 50,
    "r3c=" .. tostring(r3c) .. " m=" .. tostring(m3c and m3c.x) .. "," .. tostring(m3c and m3c.y))

-- ===== 2.3b: Tranh cong ra (80,117) =====
-- 4a. Ho tong tu (69,113) di het 17 diem, di thang toi (21,103) tu (100,114), va cat ngang cong (95,118)->(65,116): moi vi tri >= 5 o
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 69, 113, 128)
W.speed = 5
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
local minDistGate = 999
local function CheckSafePos()
    local d = Dist(W.x, W.y, 80, 117)
    if d < minDistGate then minDistGate = d end
end
CheckSafePos()
for _ = 1, 80 do
    Step(1000)
    CheckSafePos()
    if QB.State.ht and (QB.State.ht.turns or 0) >= 1 then break end
end
-- Di thang toi (21,103) tu (100,114) khi Q xong
W.x, W.y, W.tx, W.ty = 100, 114, nil, nil
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
for _ = 1, 25 do
    Step(1000)
    CheckSafePos()
    if Dist(W.x, W.y, 21, 103) <= 3 then break end
end
-- Test doan thang cat ngang cong: dung o (95,118) goi _MoveMT toi (65,116) -> phai di vong (74,101)
W.x, W.y, W.tx, W.ty = 95, 118, nil, nil
S.moveTargets = {}
for _ = 1, 25 do
    Tick(1000)
    QB._MoveMT(QB.State.pb, 65, 116, 117, W.now, 2)
    CheckSafePos()
    if Dist(W.x, W.y, 65, 116) <= 3 then break end
end
T("4a Moi vi tri di qua (69,113->17 diem, 100,114->21,103, 95,118->65,116) deu cach cong (80,117) >= 5 o",
    minDistGate >= 5.0,
    "minDistGate=" .. string.format("%.2f", minDistGate))

-- 4b. Bam thu dung sat cong (80,117): dung cho o mep >= 5 o, van bam thu, khong mat dau, khong bao ket
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 69, 113, 128)
W.speed = 3
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.npcs = { { sid = 3201, x = 80, y = 117, name = "Kê Mê Thất" } }
local minDist4b = 999
local clicked4b = false
local noBad4b = true
for _ = 1, 15 do
    local r = Step(1000)
    local d = Dist(W.x, W.y, 80, 117)
    if d < minDist4b then minDist4b = d end
    if string.find(r, "KET_", 1, true) or string.find(r, "DUNG", 1, true) then noBad4b = false end
end
for _, sid in ipairs(S.talkedSids) do
    if sid == 3201 then clicked4b = true break end
end
T("4b Bam thu dung ngay cong (80,117): dung o mep >= 5 o, van bam thu, khong mat dau / khong ket",
    minDist4b >= 5.0 and clicked4b and noBad4b and QB.State.ht and QB.State.ht.lostAt == nil,
    "minD=" .. string.format("%.2f", minDist4b) .. " clicked=" .. tostring(clicked4b) .. " lostAt=" .. tostring(QB.State.ht and QB.State.ht.lostAt))

-- ===== 2.4: Khong danh thu va NPC dich =====
-- 5a. st.pb tao lai van khong bam thu / NPC dich (ten dinh chu KimCam / Kim Cam) nhu quai
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 50, 50, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
Step(1000) -- doc so -> st.htTen = { thu="Kê Mê Thất", dich="KimCầm" }
QB.State.pb = nil -- xoa st.pb
W.x, W.y = 50, 50
W.tx, W.ty = nil, nil
-- Danh quai khi thu va NPC dich dung gan hon quai that
W.npcs = {
    { sid = 5001, x = 50, y = 50, name = "Kê Mê Thất" },
    { sid = 5002, x = 50.5, y = 50, name = "Kim Cầm" },
}
W.mobs = {
    { sid = 5001, x = 50, y = 50, hp = 100, name = "Kê Mê Thất" },
    { sid = 5002, x = 50.5, y = 50, hp = 100, name = "Kim Cầm" },
    { sid = 5003, x = 54, y = 50, hp = 100, name = "Hùng Sư" },
}
S.talkedSids = {}
local r5a = Step(1000)
local hitOnlyMob = (table.getn(S.talkedSids) > 0)
for _, sid in ipairs(S.talkedSids) do
    if sid == 5001 or sid == 5002 then hitOnlyMob = false end
end
T("5a st.pb = nil van bo qua thu (Ke Me That) va NPC dich (Kim Cam / KimCam), chi danh quai that",
    string.find(r5a, "DANH_", 1, true) ~= nil and hitOnlyMob and S.talkedSids[1] == 5003,
    "r5a=" .. tostring(r5a) .. " sid=" .. tostring(S.talkedSids[1]))

-- 5b. Khong co Q 600009 -> st.htTen = nil; ten thu va dich rong (memo = "Ho tong") -> BuildMobSkipSet khong khop moi quai
S.missions = { { id = 600039, name = G("Xây Dựng"), memo = G("Diệt ác đồ"), v0 = 0 } }
Step(1000)
local htNil5b = (QB.State.htTen == nil)
Fresh({ "XayDung", "PhatTrien" })
Goto(870, "Công địa", 13, 29, 64)
S.missions = {
    { id = 600039, name = G("Xây Dựng"), memo = G("Diệt ác đồ"), v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = G("Hộ tống"), v0 = 0 },
}
W.mobs = { { sid = 5101, x = 14, y = 29, hp = 100, name = "Ác Đồ" } }
local r5b = Step(1000)
T("5b Khong co Q 600009 -> st.htTen = nil; ten thu/dich rong khong bo qua quai thuong",
    htNil5b and QB.State.htTen and QB.State.htTen.thu == "" and QB.State.htTen.dich == ""
    and string.find(r5b, "DANH_", 1, true) ~= nil and S.talkedSids[1] == 5101,
    "htNil=" .. tostring(htNil5b) .. " r5b=" .. tostring(r5b) .. " sid=" .. tostring(S.talkedSids[1]))

-- ===== 2.5: Loi thoat khi mat thu =====
-- 6a. Mat thu 2 luot duong -> PB_HT_THOAT_CONG toi (80,117) -> doi map + 600009 hong -> huy dung 600009 (600018 con) -> lam ThuongNghiep
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 },
}
QB.State.rest = { ThuongNghiep = { at = W.now, ms = 600000, why = "TAM_NGHI", user = false } }
Step(1000)
Goto(117, "Mục trường", 90, 90, 128)
W.speed = 30
local r6a_exit = ""
local sawDung6a = false
for _ = 1, 120 do
    r6a_exit = Step(1000)
    if string.find(r6a_exit, "QB_DUNG", 1, true) then sawDung6a = true end
    if r6a_exit == "QB_PhatTrien_PB_PB_HT_THOAT_CONG" or r6a_exit == "QB_PhatTrien_PB_HT_THOAT_CONG" then break end
end
local m6a = LastMove()
-- Gia lap doi map ve 295 + Q 600009 hong, ThuongNghiep het nghi
QB.State.rest = nil
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 2 }, -- HONG
}
local r6a_huy = Step(1000)
local r6a_next = Step(1000)
local has600018 = false
for _, it in ipairs(S.missions) do if it.id == 600018 then has600018 = true end end
T("6a Mat thu 2 luot -> thoat cong (80,117) -> ra map + 600009 hong -> huy dung 600009 (600018 con), lam ThuongNghiep",
    not sawDung6a
    and string.find(r6a_exit, "PB_HT_THOAT_CONG", 1, true) ~= nil
    and m6a and m6a.x == 80 and m6a.y == 117
    and r6a_huy == "QB_HUY_Q_THAT_BAI"
    and S.abandoned[1] == 600009
    and has600018
    and string.sub(r6a_next, 1, 16) == "QB_ThuongNghiep_",
    "exit=" .. tostring(r6a_exit) .. " huy=" .. tostring(r6a_huy) .. " next=" .. tostring(r6a_next))

-- 6b. Hop thoai KimCam ("khong thay nua" + "tim no ve") -> dong hop va chay toi cong (80,117)
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 50, 50, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.open = true
W.opts = { { t = 0, script = 0, opt = 0, text = "Kê Mê Thất của ta không thấy nữa, hu hu hu, các hạ có thể giúp ta tìm nó về không?" } }
local r6b = Step(1000)
local m6b = LastMove()
T("6b Hop thoai KimCam mat thu -> dong hop va thoat cong (80,117)",
    string.find(r6b, "PB_HT_THOAT_CONG", 1, true) ~= nil
    and W.open == false
    and m6b and m6b.x == 80 and m6b.y == 117,
    "r6b=" .. tostring(r6b) .. " open=" .. tostring(W.open))

-- 6c. Cong thu 3 lan khong ra moi huy trong pho ban; sau huy van trong map -> khong lam ThuongNghiep, khong tuan tra
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 },
}
QB.State.rest = { ThuongNghiep = { at = W.now, ms = 600000, why = "TAM_NGHI", user = false } }
Step(1000)
Goto(117, "Mục trường", 79.5, 117, 128) -- sat cong <= 1 o
W.speed = 10
Step(1000) -- pbQ = PhatTrien
QB.State.rest = nil
-- Kich hoat mat thu qua 6 phut
QB.State.ht.lostAt = W.now - 370000
local abBefore3 = 0
local sawThoat = false
local sawChoSauHuy = false
local sawTNInMap = false
local sawTimThuAfterHuy = false
local firstAbChecked = false
for i = 1, 150 do
    local prevAb = table.getn(S.abandoned)
    local r = Step(1000)
    if string.find(r, "PB_HT_THOAT_CONG", 1, true) then sawThoat = true end
    if (not firstAbChecked) and prevAb == 0 and table.getn(S.abandoned) > 0 then
        firstAbChecked = true
        if QB.State.ht and QB.State.ht.thoat and (QB.State.ht.thoat.try or 0) < 3 then
            abBefore3 = abBefore3 + 1
        end
    end
    if table.getn(S.abandoned) > 0 then
        if string.sub(r, 1, 16) == "QB_ThuongNghiep_" then sawTNInMap = true end
        if string.find(r, "PB_HT_TIM_THU", 1, true) then sawTimThuAfterHuy = true end
    end
    if string.sub(r, 1, 15) == "QB_CHO_THU_LAI_" then
        sawChoSauHuy = true
        break
    end
end
T("6c Cong thu 3 lan khong ra moi huy 600009 trong PB; sau huy khong lam TN, khong tuan tra, vao ChoThuLai",
    sawThoat and abBefore3 == 0
    and S.abandoned[1] == 600009
    and HasLogLoi("QB_HT_THOAT_CONG_THAT_BAI")
    and not sawTNInMap and not sawTimThuAfterHuy
    and sawChoSauHuy,
    "abBefore3=" .. tostring(abBefore3) .. " ab1=" .. tostring(S.abandoned[1]) .. " cho=" .. tostring(sawChoSauHuy))

-- 6d. Con trong Muc truong ma Q 600009 bao hong (v0=2): ra bang cong, khong huy truoc trong PB
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 60, 60, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 2 } }
local r6d = Step(1000)
T("6d Q 600009 bao hong khi con trong Muc truong: ra bang cong, chua huy trong PB",
    r6d == "QB_PhatTrien_PB_HT_THOAT_CONG" and table.getn(S.abandoned) == 0,
    "r6d=" .. tostring(r6d) .. " ab=" .. tostring(table.getn(S.abandoned)))

-- ===== 2.6: Dong ho ket =====
-- 7a. Cung memo Q chuyen tu chua xong sang xong -> st.memoAt tinh lai, khong ket oan
Fresh({ "XayDung" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
local memo7 = G("Nội dung lạ không rõ dạng")
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = memo7, v0 = 0 } }
Step(1000)
local memoAt0 = QB.State.memoAt
-- Gia lap da chay 14 phut (840s)
W.now = W.now + 840000
QB.State.stepAt = W.now - 1000
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = memo7, v0 = 1 } } -- xong!
Step(1000)
local memoAtDone = QB.State.memoAt
-- Chay them 10 phut (600s) -> tong 24 phut tu luc nhan nhung moi 10 phut tu luc xong -> khong bao ket 15p
W.now = W.now + 600000
QB.State.stepAt = W.now - 1000
QB.State.q = nil
local r7a = Step(1000)
T("7a Q chuyen chua xong -> xong cung memo: memoAt tinh lai, 10p sau khong ket oan",
    memoAtDone > memoAt0 and not string.find(r7a, "KET_15P", 1, true),
    "at0=" .. tostring(memoAt0) .. " atDone=" .. tostring(memoAtDone) .. " r7a=" .. tostring(r7a))

-- 7b. Da xong nhung van ket them > 15 phut -> van bao ket 15p (khong reset memoAt lien tuc)
W.now = W.now + 360000 -- tong 16 phut tu luc xong
QB.State.stepAt = W.now - 1000
QB.State.q = nil
local r7b = Step(1000)
T("7b Q da xong ma ket qua 15 phut van bao ket 15p",
    string.find(r7b, "KET_15P", 1, true) ~= nil,
    "r7b=" .. tostring(r7b))

-- ===== 2.7: QB-21 =====
-- 8a. KhuyechTruong o map 154 (64x64) vao InstanceFight, he so dung 5
Fresh({ "KhuyechTruong" })
if KL3DUI.ClearSceneScaleLearned then KL3DUI.ClearSceneScaleLearned(154) end
if KL3DUI.SCENE_SCALE then KL3DUI.SCENE_SCALE[154] = nil end
if KL3DUI._scaleLocked then KL3DUI._scaleLocked[154] = nil end
Goto(154, "Phó bản lạ", 32, 32, 64)
S.missions = { { id = 600025, name = G("Khuếch Trương"), memo = G("Chỉ điểm đệ tử"), v0 = 0 } }
local r8a = Step(1000)
local sc154 = KL3DUI.SceneScale(154)
T("8a KhuyechTruong o map 154 vao InstanceFight (khong Special), he so dung 5",
    string.sub(r8a, 1, 20) == "QB_KhuyechTruong_PB_"
    and QB.State.pb ~= nil and QB.State.pb.scene == 154
    and sc154 == 5,
    "r8a=" .. tostring(r8a) .. " sc154=" .. tostring(sc154))

-- 8b. PhatTrien khong phai ho tong: 5s khong quai trong 15 o -> noi NPC gan nhat trong 20 o, bam het, cach 30s
Fresh({ "PhatTrien" })
Goto(860, "Nông trường", 30, 30, 64)
S.missions = { { id = 600011, name = G("Phát Triển"), memo = G("Thu thập trong phó bản"), v0 = 0 } }
W.npcs = { { sid = 7701, x = 35, y = 30, name = "Lão Nông" } }
W.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 600011, opt = 1, text = "Thu thập" } }
end
local r8b_0 = Step(1000) -- t=0 chua du 5s
W.now = W.now + 5500
QB.State.stepAt = W.now - 1000
local r8b_talk = Step(1000) -- du 5s -> noi NPC
local r8b_click = Step(1000) -- hop mo -> bam het va dong
local r8b_cd = Step(1000) -- trong 30s khong noi lai sid 7701
T("8b PhatTrien khong phai ho tong: 5s khong quai -> PB_NOI_NPC -> PB_BAM_HET, cd 30s",
    r8b_talk == "QB_PhatTrien_PB_PB_NOI_NPC"
    and r8b_click == "QB_PhatTrien_PB_PB_BAM_HET"
    and table.getn(W.clicks) >= 1 and W.open == false
    and r8b_cd ~= "QB_PhatTrien_PB_PB_NOI_NPC",
    "t0=" .. tostring(r8b_0) .. " talk=" .. tostring(r8b_talk) .. " click=" .. tostring(r8b_click) .. " cd=" .. tostring(r8b_cd))

-- 8c. Dung yen trong pho ban 90s x 3: lan 1-2 xoa st.pb + QuenKet (giu pbQ); quai mat mau reset dem; lan 3 LogLoi + leaveStuck + ChoThuLai
Fresh({ "XayDung" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = { { id = 600039, name = G("Xây Dựng"), memo = G("Diệt ác đồ"), v0 = 0 } }
Step(1000)
Goto(870, "Công địa", 13, 29, 64)
W.speed = 0
W.mobs = { { sid = 8801, x = 14, y = 29, hp = 100, name = "Ác Đồ" } }
Step(1000) -- khoi tao pbStill
-- Dung yen 90s lan 1
W.now = W.now + 91000
QB.State.stepAt = W.now - 1000
Step(1000)
local after1_pb = QB.State.pb
local after1_cnt = QB.State.pbStill and QB.State.pbStill.cnt
local after1_pbQ = QB.State.pbQ
local after1_qk = S.quenKetN
-- Quai giam mau -> reset dem ve 0
W.mobs[1].hp = 80
Step(1000)
local afterDmg_cnt = QB.State.pbStill and QB.State.pbStill.cnt
-- Dung yen 90s x 3 lien tiep (khong giam mau nua)
local r8c_3 = ""
for k = 1, 3 do
    W.now = W.now + 91000
    QB.State.stepAt = W.now - 1000
    r8c_3 = Step(1000)
end
-- Khong co NPC roi -> ChoThuLai
local r8c_cho = ""
for _ = 1, 35 do
    r8c_cho = Step(1500)
    if string.sub(r8c_cho, 1, 15) == "QB_CHO_THU_LAI_" then break end
end
T("8c Dung yen 90s x 3: lan 1 xoa pb + QuenKet (giu pbQ); quai mat mau reset; lan 3 LogLoi + leaveStuck -> ChoThuLai",
    after1_pb == nil and after1_cnt == 1 and after1_pbQ ~= nil and after1_qk >= 1
    and afterDmg_cnt == 0
    and r8c_3 == "QB_XayDung_PB_IM_ROI"
    and HasLogLoi("QB_PB_DUNG_YEN")
    and string.sub(r8c_cho, 1, 15) == "QB_CHO_THU_LAI_",
    "cnt1=" .. tostring(after1_cnt) .. " dmgCnt=" .. tostring(afterDmg_cnt) .. " r3=" .. tostring(r8c_3) .. " cho=" .. tostring(r8c_cho))

-- ===== Review lan 1 (R1-R10) =====
-- 9a (R1). _HasLostPetDialog khi hop thoai da dong (W.open = false) nhung W.opts con luu dong cu -> khong chay ra cong
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 50, 50, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.open = false
W.opts = { { t = 0, script = 0, opt = 0, text = "Kê Mê Thất của ta không thấy nữa, hu hu hu, các hạ có thể giúp ta tìm nó về không?" } }
local r9a = Step(1000)
T("9a (R1) Hop thoai da dong nhung opts con luu cau KimCam -> khong thoat cong, van tim thu",
    r9a == "QB_PhatTrien_PB_PB_HT_TIM_THU" and not QB._HasLostPetDialog(),
    "r9a=" .. tostring(r9a))

-- 9b (R2). st.leaveStuck trong Muc truong khi Q 600009 da xong (v0=1) -> xoa leaveStuck/leaveStuckStill/stuck, dat lai memoAt, di tiep toi NPC dich
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 69, 113, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
Step(1000) -- dat st.pbQ = PhatTrien (128x128, 600009)
QB.State.leaveStuck = "PhatTrien"
QB.State.leaveStuckStill = true
QB.State.stuck = { PhatTrien = { memo = MEMO_HT, at = W.now - 1000, n = 1 } }
local oldMemo9b = W.now - 905000
QB.State.memoAt = oldMemo9b
local r9b = Step(1000)
T("9b (R2) leaveStuck trong Muc truong khi Q da xong -> huy roi cong, xoa ket, dat lai memoAt, di tim NPC dich",
    QB.State.leaveStuck == nil and QB.State.leaveStuckStill == nil
    and (QB.State.stuck == nil or QB.State.stuck.PhatTrien == nil)
    and QB.State.memoAt > oldMemo9b
    and not string.find(r9b, "PB_HT_THOAT_CONG", 1, true)
    and string.find(r9b, "PB_HT_TOI_DICH", 1, true) ~= nil,
    "r9b=" .. tostring(r9b) .. " ls=" .. tostring(QB.State.leaveStuck))

-- 9c (R3). Dang ho tong thay thu trong 60s gan nhat -> tran la 30 phut, khong ket o 15 phut
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 69, 113, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.npcs = { { sid = 3301, x = 69, y = 112, name = "Kê Mê Thất" } }
Step(1000)
QB.State.memoAt = W.now - 905000 -- 15p5s
local r9c_15 = Step(1000)
QB.State.memoAt = W.now - 1805000 -- 30p5s
local r9c_30 = Step(1000)
T("9c (R3) Dang ho tong thay thu trong 60s -> 15p khong ket, qua 30p moi ket",
    not string.find(r9c_15, "KET_15P", 1, true)
    and r9c_30 == "QB_KET_15P_ROI_PB_PhatTrien",
    "r15=" .. tostring(r9c_15) .. " r30=" .. tostring(r9c_30))

-- 9d (R4). Tam dung (ResetTam) 10 phut roi bat lai -> dat lai lostAt, goLastSince, ptAt, fightAt, pbStill va moc gio thoat
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 50, 50, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
Step(1000)
QB.State.ht.goLastSince = W.now
QB.State.ht.ptAt = W.now
QB.State.ht.fightAt = W.now
QB.ResetTam()
W.now = W.now + 600000 -- dung 10 phut
local r9d_1 = Step(1000)
local lostReset = (QB.State.ht and QB.State.ht.lostAt == W.now)
QB.State.ht.thoat = {
    reason = "MAT_THU", phase = "DI_CONG", try = 0,
    tryAt = W.now - 85000, nearAt = W.now - 4000, stillAt = W.now - 4000, luiAt = W.now - 9000,
    huyCount = 0, huyLogDone = {}, huyLoiLogged = false,
}
W.x, W.y = 80, 117
W.now = W.now + 60000 -- > 30s khong chay buoc nao
Step(1000)
local th9d = QB.State.ht and QB.State.ht.thoat
T("9d (R4) Tam dung > 30s / ResetTam -> dat lai lostAt, goLastSince, ptAt, fightAt, pbStill va moc thoat",
    r9d_1 == "QB_PhatTrien_PB_PB_HT_TIM_THU" and lostReset
    and th9d and th9d.try == 0 and th9d.tryAt == W.now,
    "r1=" .. tostring(r9d_1) .. " lostReset=" .. tostring(lostReset) .. " try=" .. tostring(th9d and th9d.try))

-- 9e (R5). _EnsurePbQ: nguoi choi tu vao Muc truong 128x128 khi Auto dang nho ThuongNghiep -> van chon PhatTrien (600009)
Fresh(ORDER_4)
Goto(295, "Nhạn môn 4", 129, 99, 160)
S.missions = {
    { id = 600018, name = G("Thương Nghiệp"), memo = MEMO_TN, v0 = 0 },
    { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 },
}
Step(1000)
local curBefore9e = QB.State.curChuId
Goto(117, "Mục trường", 69, 113, 128)
W.npcs = { { sid = 3401, x = 70, y = 110, name = "Kê Mê Thất" } }
local r9e = Step(1000)
T("9e (R5) Tu vao Muc truong khi Auto dang nho ThuongNghiep -> _EnsurePbQ van chon PhatTrien 600009",
    curBefore9e == "ThuongNghiep"
    and QB.State.pbQ and QB.State.pbQ.chuId == "PhatTrien" and QB.State.pbQ.qId == 600009
    and string.sub(r9e, 1, 13) == "QB_PhatTrien_",
    "before=" .. tostring(curBefore9e) .. " pbQ=" .. tostring(QB.State.pbQ and QB.State.pbQ.chuId) .. " r9e=" .. tostring(r9e))

-- 9f (R6). hasPbQ ngoai Muc truong: Q con doi id (600036 -> 600037 cung chu XayDung) van giu Q pho ban
Fresh({ "XayDung", "ThuongNghiep" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = { { id = 600036, name = G("Xây Dựng"), memo = G("Diệt quái trong Thị tập"), v0 = 0 } }
Step(1000)
Goto(850, "Thị tập", 30, 30, 64)
Step(1000)
S.missions = { { id = 600037, name = G("Xây Dựng"), memo = G("Đuổi quấy rối"), v0 = 0 } }
local r9f = Step(1000)
T("9f (R6) Ngoai Muc truong: Q con doi id (600036 -> 600037) van danh tiep, khong cho game dua ra",
    QB.State.pbQ and QB.State.pbQ.chuId == "XayDung"
    and string.sub(r9f, 1, 14) == "QB_XayDung_PB_"
    and not string.find(r9f, "PB_CHO_GAME_DUA_RA", 1, true),
    "r9f=" .. tostring(r9f))

-- 9g (R7). _MoveMT khong dao dong: (69,113) <-> (85,118) toi noi trong 40 nhip moi chieu, moi vi tri cach cong >= 5 o
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 69, 113, 128)
W.speed = 4
QB._DocMapPb(117)
local minD9g = Dist(W.x, W.y, 80, 117)
local okFwd9g, okBack9g = false, false
for _ = 1, 40 do
    QB._MoveMT(nil, 85, 118, 117, W.now, 2)
    Tick(1000)
    local d = Dist(W.x, W.y, 80, 117)
    if d < minD9g then minD9g = d end
    if Dist(W.x, W.y, 85, 118) <= 2.5 then okFwd9g = true break end
end
W.x, W.y, W.tx, W.ty = 85, 118, nil, nil
for _ = 1, 40 do
    QB._MoveMT(nil, 69, 113, 117, W.now, 2)
    Tick(1000)
    local d = Dist(W.x, W.y, 80, 117)
    if d < minD9g then minD9g = d end
    if Dist(W.x, W.y, 69, 113) <= 2.5 then okBack9g = true break end
end
T("9g (R7) _MoveMT (69,113) <-> (85,118): toi noi trong 40 nhip, moi vi tri cach cong >= 5 o",
    okFwd9g and okBack9g and minD9g >= 5.0,
    "fwd=" .. tostring(okFwd9g) .. " back=" .. tostring(okBack9g) .. " minD=" .. string.format("%.2f", minD9g))

-- 9h (R8). Mat dau thu lan 2: thay lai thu xoa ht.pi/dir/curStuck de lan mat sau bat dau tu diem gan nhat
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 21, 100, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
Step(1000)
local pi1 = QB.State.ht and QB.State.ht.pi
QB.State.ht.dir = -1
QB.State.ht.curStuck = 1
W.x, W.y, W.tx, W.ty = 90, 96, nil, nil
W.npcs = { { sid = 3501, x = 90, y = 96, name = "Kê Mê Thất" } }
Step(1000)
local cleared9h = (QB.State.ht.pi == nil and QB.State.ht.dir == nil and (QB.State.ht.curStuck or 0) == 0)
W.npcs = {}
Step(1000)
local pi2 = QB.State.ht and QB.State.ht.pi
T("9h (R8) Thay lai thu xoa ht.pi/dir/curStuck; mat dau lan 2 bat dau tu diem gan nhat (1)",
    pi1 == 17 and cleared9h and pi2 == 1,
    "pi1=" .. tostring(pi1) .. " cleared=" .. tostring(cleared9h) .. " pi2=" .. tostring(pi2))

-- 9i (R9). PhatTrien khong phai ho tong (2.7a): bo qua dong khop PB_EXIT_KEYS, chi bam dong khac
Fresh({ "PhatTrien" })
Goto(860, "Nông trường", 30, 30, 64)
S.missions = { { id = 600011, name = G("Phát Triển"), memo = G("Thu thập trong phó bản"), v0 = 0 } }
W.open = true
W.opts = {
    { t = 1, script = 600011, opt = 1, text = "Thu thập" },
    { t = 1, script = 600011, opt = 2, text = "Rời đi" },
    { t = 1, script = 600011, opt = 3, text = "Truyền tống" },
}
local r9i = Step(1000)
local clickedExit9i = false
local clickedOk9i = false
for _, ck in ipairs(W.clicks) do
    if ck.opt == 1 then clickedOk9i = true end
    if ck.opt == 2 or ck.opt == 3 then clickedExit9i = true end
end
T("9i (R9) PhatTrien khong ho tong bo qua dong PB_EXIT_KEYS, van bam dong thuong",
    r9i == "QB_PhatTrien_PB_PB_BAM_HET" and clickedOk9i and not clickedExit9i and W.open == false,
    "r9i=" .. tostring(r9i) .. " ok=" .. tostring(clickedOk9i) .. " exit=" .. tostring(clickedExit9i))

-- 9j (R10). Fight gan cong khi ho tong trong Muc truong: rad = min(8, dCong - 3), khong duoi 2
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 75, 115, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.npcs = { { sid = 3901, x = 80, y = 117, name = "Kê Mê Thất" } }
W.mobs = { { sid = 4901, x = 76, y = 114, hp = 100, name = "Hùng Sư" } }
Step(1000)
local rNear = W.lastFight and W.lastFight.r or -1
W.x, W.y, W.tx, W.ty = 72, 117, nil, nil
W.npcs = { { sid = 3901, x = 72, y = 117, name = "Kê Mê Thất" } }
W.mobs = { { sid = 4901, x = 71, y = 117, hp = 100, name = "Hùng Sư" } }
Step(1000)
local rMid = W.lastFight and W.lastFight.r or -1
T("9j (R10) Fight gan cong Muc truong: rad = min(8, dCong - 3), >= 2",
    rNear >= 2.0 and rNear <= 2.1 and rMid >= 4.9 and rMid <= 5.1,
    "rNear=" .. tostring(rNear) .. " rMid=" .. tostring(rMid))

-- 9k (R11). LeaveInstance: Q xong, quai cach NPC dich 10 o trong Muc truong -> Fight co r = 12
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 21, 103, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 1 } }
W.npcs = { { sid = 3911, x = 21, y = 103, name = "KimCầm" } }
W.mobs = { { sid = 4911, x = 31, y = 103, hp = 100, name = "Hùng Sư" } }
local r9k = Step(1000)
T("9k (R11) LeaveInstance: Q xong, quai cach NPC dich 10 o -> Fight co r = 12",
    string.find(r9k, "PB_HT_DON_QUAI_DICH_", 1, true) ~= nil
    and W.lastFight and W.lastFight.r == 12
    and S.talkedSids[1] == 4911,
    "r9k=" .. tostring(r9k) .. " r=" .. tostring(W.lastFight and W.lastFight.r) .. " sid=" .. tostring(S.talkedSids[1]))

-- 9l (R12). _StepHoTong600009 buoc 3: thu o (74,113), quai cach thu 7 o ve phia xa -> khong dung danh ma bam thu
Fresh({ "PhatTrien" })
Goto(117, "Mục trường", 74, 113, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = MEMO_HT, v0 = 0 } }
W.npcs = { { sid = 3921, x = 74, y = 113, name = "Kê Mê Thất" } }
W.mobs = { { sid = 4921, x = 67, y = 113, hp = 100, name = "Hùng Sư" } }
local r9l = Step(1000)
T("9l (R12) Thu o (74,113), quai cach thu 7 o ve phia xa: khong dung danh ma bam thu",
    r9l == "QB_PhatTrien_PB_PB_HT_BAM_THU"
    and W.fights == 0
    and S.talkedSids[1] == 3921,
    "r9l=" .. tostring(r9l) .. " fights=" .. tostring(W.fights) .. " talk=" .. tostring(S.talkedSids[1]))

-- Khoi phuc ham goc
GAutoAdapter.MoveTo = origMoveTo
GAutoAdapter.QuenKet = origQuenKet
GAutoAdapter.LogLoi = origLogLoi
KL3D_ListNpcs = origListNpcs
KL3D_ListMobs = origListMobs
Player.TalkToNpc = origTalkToNpc
DataPool.GetPlayerMission_Memo = origMemo
DataPool.GetPlayerMission_Display = origDisp
DataPool.GetPlayerMission_Variable = origVar
KL3DUI.MissionAbandon = origAbandon
io = origIo
KL3DUI.DumpDir = origDumpDir

print("TONG dat " .. OKN .. " hong " .. BADN)
