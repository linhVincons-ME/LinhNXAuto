-- KEEP-01 Phần A: kiểm thử Q bang (chỉ gọi hàm công khai ModQBang.Step / ChoThuLai / Reset, giả hàm game)
local QB = ModQBang
local C = QB.Config
local function G(s) return KL3DUI.ToGame(s) end

local S = {
    hp = 1000,
    day = 26,
    missions = {},
    bagFull = false,
    mt = "",
    logLoi = {},
    moveForce = nil,
    useLeaveScene = false,
    moveTargets = {},
    onTalk = nil,
    onClick = nil,
    stopRunArgs = nil,
}

local origMoveTo = GAutoAdapter.MoveTo
local origLogLoi = GAutoAdapter.LogLoi
local origListNpcs = KL3D_ListNpcs
local origListMobs = KL3D_ListMobs
local origMainTarget = KL3D_MainTargetNpc
local origGetData = Player.GetData
local origTalkToNpc = Player.TalkToNpc
local origMemo = DataPool.GetPlayerMission_Memo
local origDisp = DataPool.GetPlayerMission_Display
local origVar = DataPool.GetPlayerMission_Variable
local origOsDate = os.date
local origBagUsage = KL3DUI.BagUsage
local origAutoRun = AutoRunToTarget

AutoRunToTarget = function(x, y, sc)
    S.stopRunArgs = { x = x, y = y, sc = sc }
    if origAutoRun then return origAutoRun(x, y, sc) end
end

GAutoAdapter.MoveTo = function(x, y, sc, now, tol, npc)
    table.insert(S.moveTargets, { x = x, y = y, sc = sc })
    if S.moveForce then
        return false, S.moveForce
    end
    if S.useLeaveScene and GAutoAdapter.LeaveScene and sc and sc ~= W.scene then
        local rLeave = GAutoAdapter.LeaveScene({ SceneID = W.scene, X = W.x, Y = W.y }, sc, now)
        if rLeave then return true, rLeave end
    end
    return origMoveTo(x, y, sc, now, tol, npc)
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

KL3D_MainTargetNpc = function()
    return S.mt or ""
end

function Player:GetData(k)
    if k == "HP" then return S.hp end
    if k == "MAXHP" then return 1000 end
    if k == "MONEY" then return 100000 end
    if k == "MONEY_JZ" then return 0 end
    return origGetData(self, k)
end

function Player:TalkToNpc(sid)
    if S.onTalk then S.onTalk(sid) end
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

os.date = function(f)
    if f == "*t" then
        return { hour = CLOCK.h, min = CLOCK.m, day = S.day, month = 12, year = 2026, sec = 0 }
    end
    return string.format("2026-12-%02d", S.day)
end

KL3DUI.BagUsage = function()
    if S.bagFull then return 60, 60 end
    return 10, 60
end

local function Fresh(order)
    QB.Reset()
    C.Enabled = true
    C.TuMua = true
    C.HuyNguyenLieu = false
    C.Chu = {}
    C.Order = {}
    for _, id in ipairs(order or { "XayDung" }) do
        C.Chu[id] = true
        table.insert(C.Order, id)
    end
    S.hp = 1000
    S.day = 26
    S.missions = {}
    S.bagFull = false
    S.mt = ""
    S.logLoi = {}
    S.moveForce = nil
    S.useLeaveScene = false
    S.moveTargets = {}
    S.onTalk = nil
    S.stopRunArgs = nil
    W.onClick = nil
    W.onTalk = nil
    W.log = {}
    W.clicks = {}
    W.opts = {}
    W.open = false
    W.mobs = {}
    W.npcs = {}
    W.moves = {}
    W.fights = 0
    KL3DUI._last = {}
    if GAutoAdapter and GAutoAdapter.QuenKet then GAutoAdapter.QuenKet() end
    W.now = W.now + 2000000
    Goto(295, "Nhạn môn 4", 100, 55, 160)
end

local function Step(ms)
    Tick(ms or 1000)
    return QB.Step(W.now)
end

local function Cho(ms)
    local rem = ms
    local last = ""
    while rem > 0 do
        local dt = (rem > 5000) and 5000 or rem
        rem = rem - dt
        last = Step(dt)
    end
    return last
end

local function HasLogLoi(tag)
    for _, e in ipairs(S.logLoi) do
        if e.tag == tag then return true end
    end
    return false
end

local function NoBadWords(s)
    return not string.find(s, "DUNG", 1, true)
       and not string.find(s, "KET_", 1, true)
end

-- ===== 1. ChoThuLai 60/120/300/300 s, n, khong tang n khi dang cho, khong chua DUNG/KET_ =====
Fresh({ "XayDung" })
Goto(0, "Lạc Dương", 100, 100, 320)
S.moveForce = "KET_CUNG"
local r1 = Step(1000)
T("1a ChoThuLai lan 1 = 60s, AutoRunToTarget 2 tham so, khong chua DUNG/KET_",
    r1 == "QB_CHO_THU_LAI_1_60s" and NoBadWords(r1) and HasLogLoi("QB_THU_LAI")
    and S.stopRunArgs ~= nil and S.stopRunArgs.sc == nil, r1)
Cho(10000)
local r1Again = QB.ChoThuLai("goi_lai_khi_dang_cho", W.now)
local r1Wait = Step(1000)
T("1b Goi lai ChoThuLai khi dang cho khong tang n",
    r1Again == "QB_CHO_THU_LAI_1_50s" and r1Wait == "QB_CHO_THU_LAI_1_49s", tostring(r1Again) .. " / " .. tostring(r1Wait))
local r2 = Cho(49000)
T("1c ChoThuLai lan 2 = 120s", r2 == "QB_CHO_THU_LAI_2_120s" and NoBadWords(r2), r2)
local r3 = Cho(120000)
T("1d ChoThuLai lan 3 = 300s", r3 == "QB_CHO_THU_LAI_3_300s" and NoBadWords(r3), r3)
local r4 = Cho(300000)
T("1e ChoThuLai lan 4 van 300s", r4 == "QB_CHO_THU_LAI_4_300s" and NoBadWords(r4), r4)

-- ===== 2. Lan 2 thanh cong (nhan Q) thi n ve 0 =====
Fresh({ "XayDung" })
Goto(0, "Lạc Dương", 100, 100, 320)
S.moveForce = "KET_CUNG"
local rN1 = Step(1000)
S.moveForce = nil
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = G("Đi đến #RTrương Tam#W"), v0 = 0 } }
Cho(60000)
S.moveForce = "KET_CUNG"
Goto(0, "Lạc Dương", 100, 100, 320)
S.missions = {}
local rAfterOk = Step(1000)
T("2 Lan 2 nhan Q thanh cong thi n ve 0 (lan sau lai 1_60s)",
    rN1 == "QB_CHO_THU_LAI_1_60s" and rAfterOk == "QB_CHO_THU_LAI_1_60s", tostring(rN1) .. " -> " .. tostring(rAfterOk))

-- 2b Ket, so Q rong 1 nhip roi tro lai cung memo, ket tiep -> n=2
Fresh({ "XayDung" })
Goto(0, "Lạc Dương", 100, 100, 320)
local memoSame = G("Đi đến #RTrương Tam#W #{_INFOAIM50,50,1,Trương Tam}")
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = memoSame, v0 = 0 } }
S.moveForce = "KET_CUNG"
Step(1000)
local r2b1 = Step(1000)
S.moveForce = nil
Cho(55000)
S.missions = {}
Step(5000)
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = memoSame, v0 = 0 } }
S.moveForce = "KET_CUNG"
Step(1000)
local r2b2 = Step(1000)
T("2b Ket, so Q rong 1 nhip roi tro lai cung memo, ket tiep -> n=2",
    r2b1 == "QB_CHO_THU_LAI_1_60s" and r2b2 == "QB_CHO_THU_LAI_2_120s",
    tostring(r2b1) .. " -> " .. tostring(r2b2))

-- ===== 3. Tung ma o muc 2 khong ra QB_DUNG_ =====
-- 3a KET_LO_TRINH (giu buoc VE_GATE 1 lan roi ChoThuLai)
Fresh({ "XayDung" })
Goto(10, "Cái Bang Tổng Đà", 50, 50, 320)
S.moveForce = "KET_LO_TRINH"
local rKlt1 = Step(1000)
local rKlt2 = Step(1000)
T("3a KET_LO_TRINH thu VE_GATE 1 lan roi ChoThuLai, khong QB_DUNG_",
    string.find(rKlt1, "QB_VE_GATE_", 1, true) ~= nil and rKlt2 == "QB_CHO_THU_LAI_1_60s",
    tostring(rKlt1) .. " -> " .. tostring(rKlt2))

-- 3b KHONG_VAO_DUOC_THANH_BANG
Fresh({ "XayDung" })
Goto(0, "Lạc Dương", 140, 95, 320)
local rVao = ""
local sawDungVao = false
for _ = 1, 250 do
    rVao = Step(1000)
    if string.find(rVao, "QB_DUNG_", 1, true) then sawDungVao = true end
    if string.sub(rVao, 1, 15) == "QB_CHO_THU_LAI_" then break end
end
T("3b KHONG_VAO_DUOC_THANH_BANG vao ChoThuLai, khong QB_DUNG_",
    not sawDungVao and rVao == "QB_CHO_THU_LAI_1_60s", rVao)

-- 3c KHONG_RA_DUOC_THANH_BANG
Fresh({ "XayDung" })
S.useLeaveScene = true
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = G("Đi đến #RNgười A#W #{_INFOAIM50,50,0,Người A}"), v0 = 0 } }
local rRa = ""
local sawDungRa = false
for _ = 1, 80 do
    rRa = Step(2000)
    if string.find(rRa, "QB_DUNG_", 1, true) then sawDungRa = true end
    if string.sub(rRa, 1, 15) == "QB_CHO_THU_LAI_" then break end
end
T("3c KHONG_RA_DUOC_THANH_BANG vao ChoThuLai, khong QB_DUNG_",
    not sawDungRa and rRa == "QB_CHO_THU_LAI_1_60s", rRa)

-- 3d KHONG_RA_DUOC_PHO_BAN + tu ve khi con quai + xoa pb.tried sau khi het cho
Fresh({ "XayDung" })
Goto(800, "Công địa", 30, 30, 64)
S.missions = { { id = 600039, name = G("Xây Dựng"), memo = G("Diệt ác đồ"), v0 = 1 } }
local rPb = ""
local sawDungPb = false
for _ = 1, 40 do
    rPb = Step(1500)
    if string.find(rPb, "QB_DUNG_", 1, true) then sawDungPb = true end
    if string.sub(rPb, 1, 15) == "QB_CHO_THU_LAI_" then break end
end
T("3d KHONG_RA_DUOC_PHO_BAN cat tien to ve QB_CHO_THU_LAI_, khong QB_DUNG_",
    not sawDungPb and rPb == "QB_CHO_THU_LAI_1_60s", rPb)
W.mobs = { { sid = 901, x = 32, y = 30, hp = 100, name = "Ác Đồ" } }
local fightsBefore = W.fights
local rPbDef = Step(1000)
T("3e Trong luc cho o pho ban con quai gan minh thi danh tiep",
    W.fights > fightsBefore and rPbDef == "QB_CHO_THU_LAI_1_59s",
    "fights=" .. tostring(W.fights) .. " r=" .. tostring(rPbDef))
W.train = true
W.mobs = {}
local rPbOff = Step(1000)
T("3e2 Trong luc cho o pho ban het quai thi tat tu danh",
    W.train == false and rPbOff == "QB_CHO_THU_LAI_1_58s",
    "train=" .. tostring(W.train) .. " r=" .. tostring(rPbOff))
W.npcs = { { sid = 999, x = 31, y = 30, name = "NPC Ra" } }
QB.State.pb.tried[999] = true
QB.State.pb.triedName[G("NPC Ra")] = true
QB.State.pb.leaveBackDoor = true
local rPbRetry = Cho(58000)
T("3f Het cho KHONG_RA_DUOC_PHO_BAN xoa pb.tried / triedName / leaveBackDoor va quet lai NPC",
    QB.State.pb and next(QB.State.pb.tried) == nil and next(QB.State.pb.triedName) == nil
    and QB.State.pb.leaveBackDoor == nil and string.find(rPbRetry, "PB_NOI_", 1, true) ~= nil,
    "r=" .. tostring(rPbRetry))

-- ===== 4. noGiver: 1-2 lan khong nghi, 3 lan nghi 10 phut va sang chu khac =====
Fresh({ "XayDung", "CongTrinh" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
W.npcs = {
    { sid = 701, x = 10, y = 10, name = "Người Lạ" },
    { sid = 702, x = 66, y = 55, name = "NPC Công Trình" },
}
local function RunUntilNoGiver(maxSteps, dt)
    local out = ""
    for _ = 1, maxSteps do
        out = Step(dt)
        if string.find(out, "QB_THU_LAI_NPC_GIAO_Q_", 1, true) or string.find(out, "QB_NGHI_CHU_", 1, true) then
            return out
        end
    end
    return out
end
local ng1 = RunUntilNoGiver(10, 1000)
local rest1 = QB.State.rest and QB.State.rest["XayDung"]
Tick(2500)
local ng2 = RunUntilNoGiver(10, 1000)
local rest2 = QB.State.rest and QB.State.rest["XayDung"]
Tick(2500)
local ng3 = RunUntilNoGiver(10, 1000)
local rest3 = QB.State.rest and QB.State.rest["XayDung"]
local ngNext = Step(1000)
T("4 noGiver 1-2 lan khong nghi, lan 3 nghi 10 phut va sang chu khac",
    ng1 == "QB_THU_LAI_NPC_GIAO_Q_XayDung_1" and rest1 == nil
    and ng2 == "QB_THU_LAI_NPC_GIAO_Q_XayDung_2" and rest2 == nil
    and ng3 == "QB_NGHI_CHU_XayDung" and rest3 ~= nil
    and string.sub(ngNext, 1, 13) == "QB_CongTrinh_",
    tostring(ng1) .. " | " .. tostring(ng2) .. " | " .. tostring(ng3) .. " | " .. tostring(ngNext))

-- ===== 5. TUI_DAY mot chu lam chu khac, moi chu TUI_DAY thi QB_DUNG_ =====
Fresh({ "XayDung", "CongTrinh" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.bagFull = true
W.npcs = { { sid = 702, x = 66, y = 55, name = "NPC Công Trình" } }
S.missions = {
    { id = 600038, name = G("Xây Dựng"), memo = G("Đến chỗ #RHà Sinh Tài#W mua #YĐỗ Trọng#W giao cho #RTrịnh Vô Danh#W"), v0 = 0 },
}
local rTui1 = Step(1000)
local rTui2 = Step(1000)
T("5a TUI_DAY mot chu nghi chu do va lam chu khac",
    rTui1 == "QB_NGHI_CHU_XayDung" and string.sub(rTui2, 1, 13) == "QB_CongTrinh_",
    tostring(rTui1) .. " -> " .. tostring(rTui2))
S.missions = {
    { id = 600038, name = G("Xây Dựng"), memo = G("Đến chỗ #RHà Sinh Tài#W mua #YĐỗ Trọng#W giao cho #RTrịnh Vô Danh#W"), v0 = 0 },
    { id = 600006, name = G("Công Trình"), memo = G("Tìm #YCam Thảo#W"), v0 = 0 },
}
QB.State.q = nil
local rTui3 = Step(1000)
local rTui4 = Step(1000)
T("5b Moi chu TUI_DAY thi QB_DUNG_",
    rTui3 == "QB_NGHI_CHU_CongTrinh" and rTui4 == "QB_DUNG_TUI_DAY",
    tostring(rTui3) .. " -> " .. tostring(rTui4))

-- ===== 6. Het luot moi chu van QB_DUNG_ =====
Fresh({ "XayDung" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
W.npcs = { { sid = 801, x = 100, y = 55, name = "Trịnh Vô Danh" } }
S.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 600035, opt = -1, text = "Xây dựng nhiệm vụ" } }
end
W.onClick = function()
    W.opts = { { t = 0, script = 0, opt = 0, text = "Nhiệm vụ hôm nay đã hoàn thành 20 lần" } }
end
local rHet = ""
for _ = 1, 20 do
    rHet = Step(1000)
    if string.sub(rHet, 1, 8) == "QB_DUNG_" then break end
end
T("6 Het luot moi chu van QB_DUNG_DU_LUOT_HOM_NAY", rHet == "QB_DUNG_DU_LUOT_HOM_NAY", rHet)

-- ===== 7. NGHIEN_CUU_BANG_KHONG_CO =====
Fresh({ "NghienCuu" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
W.npcs = { { sid = 801, x = 100, y = 55, name = "Trịnh Vô Danh" } }
S.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 600040, opt = -1, text = "Nghiên cứu nhiệm vụ" } }
end
W.onClick = function()
    W.opts = { { t = 0, script = 0, opt = 0, text = "Bang hiện tại không có nghiên cứu đang làm" } }
end
local rNc = ""
for _ = 1, 20 do
    rNc = Step(1000)
    if string.sub(rNc, 1, 8) == "QB_DUNG_" then break end
end
T("7 NGHIEN_CUU_BANG_KHONG_CO", rNc == "QB_DUNG_NGHIEN_CUU_BANG_KHONG_CO", rNc)

-- ===== 8. stuck thu lai sau 10 phut du 3 lan va dung o lan ket thu 4 =====
Fresh({ "XayDung" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = G("Nội dung lạ không rõ dạng"), v0 = 0 } }
local function Run15Min()
    local out = ""
    for _ = 1, 905 do
        out = Step(1000)
        if string.find(out, "QB_KET_15P_", 1, true) then return out end
    end
    return out
end
local sk1 = Run15Min()
local sk1Wait = Step(1000)
local sk1Retry = Step(601000)
local sk2 = Run15Min()
local sk2Wait = Step(1000)
local sk2Retry = Step(601000)
local sk3 = Run15Min()
local sk3Wait = Step(1000)
local sk3Retry = Step(601000)
local sk4 = Run15Min()
local sk4Stop = Step(1000)
T("8 stuck thu lai sau 10 phut du 3 lan (QB_CHO_THU_LAI_) va dung o lan ket thu 4",
    sk1 == "QB_KET_15P_CHUYEN_XayDung"
    and string.sub(sk1Wait, 1, 17) == "QB_CHO_THU_LAI_1_"
    and sk1Retry == "QB_XayDung_KHONG_RO_DANG"
    and sk2 == "QB_KET_15P_CHUYEN_XayDung"
    and string.sub(sk2Wait, 1, 17) == "QB_CHO_THU_LAI_2_"
    and sk2Retry == "QB_XayDung_KHONG_RO_DANG"
    and sk3 == "QB_KET_15P_CHUYEN_XayDung"
    and string.sub(sk3Wait, 1, 17) == "QB_CHO_THU_LAI_3_"
    and sk3Retry == "QB_XayDung_KHONG_RO_DANG"
    and sk4 == "QB_KET_15P_CHUYEN_XayDung"
    and sk4Stop == "QB_DUNG_TAT_CA_CHU_KET_HOAC_HET_LUOT",
    tostring(sk1Wait) .. " | " .. tostring(sk2Wait) .. " | " .. tostring(sk3Wait) .. " | " .. tostring(sk4Stop))

-- ===== 9. Qua ngay chay lai =====
local rSameDay = Step(500)
S.day = 27
local rNextDay = Step(500)
T("9 Qua ngay xoa stuck/out/stoppedWhy va chay lai",
    rSameDay == "QB_DUNG_TAT_CA_CHU_KET_HOAC_HET_LUOT" and rNextDay == "QB_XayDung_KHONG_RO_DANG",
    tostring(rSameDay) .. " -> " .. tostring(rNextDay))

-- ===== 10. PbSwitchReason: d truoc c2 (chay qua Step) =====
Fresh({ "XayDung" })
Goto(800, "Công địa", 13, 29, 64)
S.missions = { { id = 600039, name = G("Xây Dựng"), memo = G("Tiêu diệt ác đồ"), v0 = 0 } }
W.mobs = {
    { sid = 101, x = 14, y = 29, hp = 100, name = "Ác Đồ A" },
    { sid = 102, x = 16, y = 29, hp = 100, name = "Ác Đồ B" },
}
S.mt = "101|14|29|" .. G("Ác Đồ A")
Step(500) -- chon sid 101
-- Game chon muc tieu khong nhan duoc (999) -> c2 khong nhan, bam lai cach >= 1500ms, log 1 lan
S.mt = "999|14|29|" .. G("Pet Lạ")
local talks0 = 0
S.onTalk = function() talks0 = talks0 + 1 end
Step(500)  -- elapsed 500 < 1500 -> khong bam lai
local talks500 = talks0
Step(1100) -- elapsed 1600 >= 1500 -> bam lai 1 lan
local talks1600 = talks0
-- Qua 4s mau 101 khong giam va game dang chon con khac (102): d phai chay TRUOC c2
S.mt = "102|16|29|" .. G("Ác Đồ B")
Step(2600) -- tong > 4s tu luc chon 101, mau van 100
T("10 PbSwitchReason d truoc c2 va c2 bam lai >= 1500ms",
    talks500 == 0 and talks1600 == 1
    and LogHas("ly do=d") and QB.State.badSid and QB.State.badSid[101] ~= nil,
    "talks500=" .. tostring(talks500) .. " talks1600=" .. tostring(talks1600) .. " bad101=" .. tostring(QB.State.badSid and QB.State.badSid[101]))

-- ===== 11. Ho tong 600009 diem ket 2 lan thi sang diem ke, khong Stop =====
Fresh({ "PhatTrien" })
Goto(800, "Thị tập", 20, 20, 128)
S.missions = { { id = 600009, name = G("Phát Triển"), memo = G("Hộ tống #RTiểu Mã#W đến gần Dương Lâm"), v0 = 0 } }
local rHt1 = Step(1000)
local pt1 = S.moveTargets[table.getn(S.moveTargets)]
S.moveForce = "KET_CUNG"
local rHt2 = Step(1000)
local rHt3 = Step(1000)
S.moveForce = nil
local rHt4 = Step(1000)
local pt2 = S.moveTargets[table.getn(S.moveTargets)]
T("11a Ho tong 600009 diem ket 2 lan sang diem ke, khong Stop",
    rHt1 == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and rHt2 == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and rHt3 == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and rHt4 == "QB_PhatTrien_PB_PB_HT_TIM_THU"
    and pt1 and pt2 and (pt1.x ~= pt2.x or pt1.y ~= pt2.y),
    tostring(rHt3) .. " pt1=" .. tostring(pt1 and pt1.x) .. "," .. tostring(pt1 and pt1.y)
    .. " pt2=" .. tostring(pt2 and pt2.x) .. "," .. tostring(pt2 and pt2.y))

-- 11b PB_HT qua 90s van tim NPC dich, khong dung / khong ChoThuLai
S.missions = { { id = 600009, name = G("Phát Triển"), memo = G("Hộ tống #RTiểu Mã#W đến gần Dương Lâm"), v0 = 1 } }
local rDich = ""
local ok11b = true
for _ = 1, 12 do
    rDich = Step(10000) -- tong 120s > 90s
    if string.sub(rDich, 1, 19) ~= "QB_PhatTrien_PB_HT_"
       or string.find(rDich, "DUNG", 1, true)
       or string.find(rDich, "CHO_THU_LAI", 1, true) then
        ok11b = false
    end
end
T("11b PB_HT qua 90s van tim NPC dich, khong dung",
    ok11b, rDich)

-- ===== 12. Chet 1 s khong dung, 3 s dung =====
Fresh({ "XayDung" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
S.hp = 0
local rD0 = Step(1000)
local rD1 = Step(1000)
S.hp = 1000
local rAlive = Step(500)
S.hp = 0
local rD2a = Step(500)
local rD2b = Step(1500)
local rD2c = Step(1500)
T("12 Chet 1 s tra QB_DEAD_CHO_XAC_NHAN, chet lien tuc 3 s moi QB_DUNG_CHET",
    rD0 == "QB_DEAD_CHO_XAC_NHAN" and rD1 == "QB_DEAD_CHO_XAC_NHAN"
    and rAlive ~= "QB_DEAD_CHO_XAC_NHAN" and rAlive ~= "QB_DUNG_CHET"
    and rD2a == "QB_DEAD_CHO_XAC_NHAN" and rD2b == "QB_DEAD_CHO_XAC_NHAN"
    and rD2c == "QB_DUNG_CHET",
    tostring(rD0) .. "|" .. tostring(rD1) .. "|" .. tostring(rAlive) .. "|" .. tostring(rD2b) .. "|" .. tostring(rD2c))

-- ===== 13. Nghi dang so (nhan hut 5 phut) khong chan chu da co Q trong so =====
Fresh({ "XayDung", "CongTrinh" })
Goto(295, "Nhạn môn 4", 100, 55, 160)
W.npcs = {
    { sid = 801, x = 100, y = 55, name = "Trịnh Vô Danh" },
    { sid = 802, x = 66, y = 55, name = "NPC Công Trình" },
}
S.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 600035, opt = -1, text = "Xây dựng nhiệm vụ" } }
end
for _ = 1, 50 do
    Step(1000)
    if type(QB.State.rest and QB.State.rest["XayDung"]) == "number" then break end
end
local hasNumRest = (type(QB.State.rest and QB.State.rest["XayDung"]) == "number")
S.missions = { { id = 600035, name = G("Xây Dựng"), memo = G("Nội dung lạ"), v0 = 0 } }
local rNumRest = Step(1000)
T("13 Nghi dang so (nhan hut 5p) khong chan chu da co Q trong so",
    hasNumRest and rNumRest == "QB_XayDung_KHONG_RO_DANG",
    "hasNumRest=" .. tostring(hasNumRest) .. " r=" .. tostring(rNumRest))

-- ===== 14. Step khong duoc goi > 10s hoac dong ho lui bo phan cho con lai, giu n =====
Fresh({ "XayDung" })
Goto(0, "Lạc Dương", 100, 100, 320)
S.moveForce = "KET_CUNG"
local r14a1 = Step(1000)
local r14a2 = Step(15000)
W.now = W.now - 5000
local r14b = QB.Step(W.now)
T("14 Step nghi >10s hoac dong ho lui bo phan cho con lai, giu n",
    r14a1 == "QB_CHO_THU_LAI_1_60s"
    and r14a2 == "QB_CHO_THU_LAI_2_120s"
    and r14b == "QB_CHO_THU_LAI_3_300s",
    tostring(r14a1) .. " | " .. tostring(r14a2) .. " | " .. tostring(r14b))

-- Khoi phuc ham goc
GAutoAdapter.MoveTo = origMoveTo
GAutoAdapter.LogLoi = origLogLoi
KL3D_ListNpcs = origListNpcs
KL3D_ListMobs = origListMobs
KL3D_MainTargetNpc = origMainTarget
Player.GetData = origGetData
Player.TalkToNpc = origTalkToNpc
DataPool.GetPlayerMission_Memo = origMemo
DataPool.GetPlayerMission_Display = origDisp
DataPool.GetPlayerMission_Variable = origVar
os.date = origOsDate
KL3DUI.BagUsage = origBagUsage
AutoRunToTarget = origAutoRun

print("TONG dat " .. OKN .. " hong " .. BADN)
