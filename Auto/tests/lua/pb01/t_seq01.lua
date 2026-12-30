-- SEQ-01: kiểm thử chế độ chạy tuần tự nhiều nhiệm vụ (phần Lua)
CLOCK.h = 3 CLOCK.m = 40

local ran = nil
local runCount = {}
local resetCount = {}
local cleanCount = { train = 0, close = 0, stopMove = 0, quenKet = 0 }

-- Lưu hàm gốc cần dùng lại / theo dõi
local origSetAutoTrain = KL3DUI.SetAutoTrain
local origNpcClose = KL3DUI.NpcClose
local origStopMove = GAutoAdapter.StopMove
local origQuenKet = GAutoAdapter.QuenKet

KL3DUI.SetAutoTrain = function(v)
    if v == false then cleanCount.train = cleanCount.train + 1 end
    return origSetAutoTrain(v)
end
KL3DUI.NpcClose = function()
    cleanCount.close = cleanCount.close + 1
    return origNpcClose()
end
GAutoAdapter.StopMove = function()
    cleanCount.stopMove = cleanCount.stopMove + 1
    if origStopMove then return origStopMove() end
end
GAutoAdapter.QuenKet = function()
    cleanCount.quenKet = cleanCount.quenKet + 1
    if origQuenKet then return origQuenKet() end
end

local function StubMod(id, mod)
    mod.Step = function()
        ran = id
        runCount[id] = (runCount[id] or 0) + 1
        return "STUB_" .. id
    end
    local origR = mod.Reset
    mod.Reset = function()
        resetCount[id] = (resetCount[id] or 0) + 1
        if origR then return origR() end
    end
end

StubMod("ATAB", ModAcTacAcBa)
StubMod("KC", ModKyCuoc)
StubMod("TC", ModTucCau)
StubMod("QB", ModQBang)
StubMod("TN", ModThuongNhan)
StubMod("KNS", ModKyNangSong)
StubMod("CD", ModCheDuoc)
StubMod("TA", ModTrungAc)
StubMod("SM", ModSuMon)
StubMod("CT", ModChinhTuyen)
StubMod("Q12", ModQ12)
StubMod("CP", ModCauPhuc)
StubMod("LT", ModLinhThu)
StubMod("BTD", ModTangBaoDo)

local function ResetCleanCount()
    cleanCount.train = 0
    cleanCount.close = 0
    cleanCount.stopMove = 0
    cleanCount.quenKet = 0
end

local function ResetCounts()
    ran = nil
    runCount = {}
    resetCount = {}
    ResetCleanCount()
end

local function AllOff()
    ModAcTacAcBa.Config.EnabledAcTac = false
    ModAcTacAcBa.Config.EnabledAcBa = false
    ModKyCuoc.Config.Enabled = false
    ModTucCau.Config.Enabled = false
    ModQBang.Config.Enabled = false
    ModThuongNhan.Config.Enabled = false
    ModKyNangSong.Config.Enabled = false
    ModKyNangSong.Config.KhaiKhoang = false
    ModKyNangSong.Config.HaiDuoc = false
    ModKyNangSong.Config.TrongTrot = false
    ModCheDuoc.Config.Enabled = false
    ModTrungAc.Config.Enabled = false
    ModSuMon.Config.Enabled = false
    ModChinhTuyen.Config.Enabled = false
    ModQ12.Config.Q1 = false
    ModQ12.Config.Q2 = false
    ModQ12.Config.Q3 = false
    ModCauPhuc.Config.Enabled = false
    ModLinhThu.Config.Enabled = false
    ModTangBaoDo.Config.Enabled = false

    ModAcTacAcBa.State = {}
    ModKyCuoc.State = {}
    ModTucCau.State = {}
    ModQBang.State = {}
    ModSuMon.State = {}
    ModThuongNhan.DangCamPhieu = function() return false end

    KL3DAuto.Seq = { on = false, order = nil, cur = nil }
    KL3DAuto._seqWasOn = false
    KL3DAuto._pbStartAt = nil
    KL3DAuto._pbLogState = nil
    KL3DAuto._pbPrevSet = nil
    KL3DAuto._pbPrevPick = nil
    KL3DAuto._pbPrevReason = nil
    KL3DAuto._ketDuong = nil
    KL3DAuto._deadSince = nil
    W.log = {}
    W.open = false
    W.opts = {}
    ResetCounts()
end

local function CountLog(sub)
    local k = KL3DUI.ToGame(sub)
    local n = 0
    for i = 1, table.getn(W.log) do
        local l = W.log[i]
        if string.find(l, k, 1, true) or string.find(l, sub, 1, true) then
            n = n + 1
        end
    end
    return n
end

local function MoveCfgSig()
    local c = GAutoAdapter.Config
    return table.concat({
        tostring(c.RideDist),
        tostring(c.UseKLGraph),
        tostring(c.UseDichTram),
        tostring(c.UsePhu),
        tostring(c.UseXaPhu),
        tostring(c.GameRouteFallback),
        tostring(c.UseRunFast),
    }, ",")
end

-- ============================================================================
-- 1. Ô tắt: mọi tổ hợp 2 việc chọn giống bản trước; cấu hình di chuyển giống bản trước
-- ============================================================================
local OLD_PRIO = {
    { id = "ATAB", set = function(v) ModAcTacAcBa.Config.EnabledAcTac = v end },
    { id = "KC",   set = function(v) ModKyCuoc.Config.Enabled = v end },
    { id = "TC",   set = function(v) ModTucCau.Config.Enabled = v end },
    { id = "QB",   set = function(v) ModQBang.Config.Enabled = v end },
    { id = "TN",   set = function(v) ModThuongNhan.Config.Enabled = v end },
    { id = "KNS",  set = function(v) ModKyNangSong.Config.Enabled = v end },
    { id = "CD",   set = function(v) ModCheDuoc.Config.Enabled = v end },
    { id = "TA",   set = function(v) ModTrungAc.Config.Enabled = v end },
    { id = "SM",   set = function(v) ModSuMon.Config.Enabled = v end },
    { id = "CT",   set = function(v) ModChinhTuyen.Config.Enabled = v end },
    { id = "Q12",  set = function(v) ModQ12.Config.Q1 = v end },
    { id = "CP",   set = function(v) ModCauPhuc.Config.Enabled = v end },
    { id = "LT",   set = function(v) ModLinhThu.Config.Enabled = v end },
    { id = "BTD",  set = function(v) ModTangBaoDo.Config.Enabled = v end },
}

Goto(0, "Lạc Dương", 100, 100)
local pairOk, pairBad = true, ""
local nOld = table.getn(OLD_PRIO)
for i = 1, nOld - 1 do
    for j = i + 1, nOld do
        AllOff()
        OLD_PRIO[i].set(true)
        OLD_PRIO[j].set(true)
        Main(1)
        if ran ~= OLD_PRIO[i].id then
            pairOk = false
            pairBad = OLD_PRIO[i].id .. "+" .. OLD_PRIO[j].id .. "->" .. tostring(ran)
            break
        end
    end
    if not pairOk then break end
end
T("SEQ01-1a O tat: moi to hop 2 viec chon dung uu tien cu", pairOk, pairBad)

-- Cấu hình di chuyển từng việc khi ô tắt
ModKyNangSong.Config.UseMount = true
ModKyNangSong.Config.MountDist = 25
KL3DAuto.RunFast = true
ModQBang.Config.LuonCuoi = true
ModQBang.Config.DichTram = true
ModQBang.Config.DungPhu = true
ModQBang.Config.XaPhu = true
ModQBang.Config.DuongGame = true

local EXP_CFG = {
    ATAB = "25,true,true,false,false,false,true",
    KC   = "25,true,true,false,false,false,true",
    TC   = "25,true,true,false,false,false,true",
    QB   = "8,true,true,true,true,true,true",
    TN   = "0,false,false,false,false,false,false",
    KNS  = "25,true,true,false,false,false,true",
    CD   = "25,true,true,false,false,false,true",
    TA   = "25,true,true,false,false,false,true",
    SM   = "25,true,true,false,false,false,true",
    CT   = "25,true,true,false,false,false,true",
    Q12  = "25,true,true,false,false,false,true",
    CP   = "25,true,true,false,false,false,true",
    LT   = "25,true,true,false,false,false,true",
    BTD  = "25,true,true,true,false,false,true",
}
local cfgOldOk, cfgOldBad = true, ""
for i = 1, nOld do
    AllOff()
    GAutoAdapter.Config.UseRunFast = false
    OLD_PRIO[i].set(true)
    Main(1)
    local got = MoveCfgSig()
    if got ~= EXP_CFG[OLD_PRIO[i].id] then
        cfgOldOk = false
        cfgOldBad = OLD_PRIO[i].id .. " got=" .. got .. " exp=" .. EXP_CFG[OLD_PRIO[i].id]
        break
    end
end
T("SEQ01-1b O tat: cau hinh di chuyen tung viec giong ban truoc", cfgOldOk, cfgOldBad)

-- Cấu hình di chuyển khi ô bật cũng dùng chung đúng như bản cũ (cho 12 việc của Seq)
local cfgSeqOk, cfgSeqBad = true, ""
for i = 1, nOld do
    local id = OLD_PRIO[i].id
    if id ~= "TA" and id ~= "CT" then
        AllOff()
        KL3DAuto.Seq.on = true
        GAutoAdapter.Config.UseRunFast = false
        OLD_PRIO[i].set(true)
        Main(1)
        local got = MoveCfgSig()
        if got ~= EXP_CFG[id] then
            cfgSeqOk = false
            cfgSeqBad = id .. " got=" .. got .. " exp=" .. EXP_CFG[id]
            break
        end
    end
end
T("SEQ01-1c O bat: cau hinh di chuyen dung chung giong ban cu", cfgSeqOk, cfgSeqBad)

-- ============================================================================
-- 2. SM xếp trước QB thì SM chạy trước
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "SM", "QB" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
T("SEQ01-2 SM xep truoc QB thi SM chay truoc", ran == "SM" and KL3DAuto.Seq.cur == "SM", tostring(ran) .. "/" .. tostring(KL3DAuto.Seq.cur))

-- ============================================================================
-- 3. QB đang chạy, tích ATAB xếp trên: QB vẫn chạy tới khi tắt
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "ATAB", "QB" }
ModQBang.Config.Enabled = true
Main(1)
local firstQb = (ran == "QB" and KL3DAuto.Seq.cur == "QB")
ModAcTacAcBa.Config.EnabledAcTac = true
ran = nil
Main(2)
T("SEQ01-3a QB dang chay, tich ATAB xep tren van giu QB", firstQb and ran == "QB" and KL3DAuto.Seq.cur == "QB", tostring(ran) .. "/" .. tostring(KL3DAuto.Seq.cur))
ModQBang.Config.Enabled = false
ran = nil
Main(1)
T("SEQ01-3b QB tat co thi chuyen sang ATAB", ran == "ATAB" and KL3DAuto.Seq.cur == "ATAB", tostring(ran) .. "/" .. tostring(KL3DAuto.Seq.cur))

-- ============================================================================
-- 4. Tắt cờ thì nhịp sau chạy việc kế, dọn dẹp A5 đúng 1 lần, không gọi Reset
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
local noCleanFirst = (cleanCount.train == 0 and cleanCount.close == 0 and cleanCount.stopMove == 0 and cleanCount.quenKet == 0)
local logFirst = (CountLog("[SEQ] Chạy QB") == 1)
T("SEQ01-4a Lan chon dau tien khong don dep va log Chay QB", noCleanFirst and logFirst, tostring(cleanCount.stopMove) .. "/" .. tostring(logFirst))

W.open = true
W.opts = { { script = 1, opt = 1, text = "Dong thu" } }
KL3DAuto._ketDuong = { mod = "QB_", sc = 0, x = 100, y = 100, tu = W.now, cuoi = W.now }
ModQBang.Config.Enabled = false
ran = nil
Main(1)
local cleanOnce = (cleanCount.train == 1 and cleanCount.close == 1 and cleanCount.stopMove == 1 and cleanCount.quenKet == 1)
local ketCleared = (KL3DAuto._ketDuong == nil and W.open == false)
local noReset = ((resetCount.QB or 0) == 0 and (resetCount.SM or 0) == 0)
local logSwitch = (CountLog("[SEQ] Xong/dừng QB -> chạy SM") == 1)
T("SEQ01-4b Doi viec don dep A5 dung 1 lan, khong Reset module", ran == "SM" and cleanOnce and ketCleared and noReset and logSwitch,
    string.format("ran=%s tr=%d cl=%d sm=%d qk=%d rst=%d/%d log=%s", tostring(ran), cleanCount.train, cleanCount.close, cleanCount.stopMove, cleanCount.quenKet, resetCount.QB or 0, resetCount.SM or 0, tostring(logSwitch)))

Main(2)
T("SEQ01-4c Nhip tiep theo cua SM khong don dep lai", cleanCount.stopMove == 1 and cleanCount.quenKet == 1, tostring(cleanCount.stopMove))

-- ============================================================================
-- 5. KNS + SM: SM chạy trước dù order đặt KNS đầu; đang KNS tích SM -> chuyển SM
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "KNS", "CP", "SM" }
ModKyNangSong.Config.KhaiKhoang = true
ModSuMon.Config.Enabled = true
Main(1)
T("SEQ01-5a KNS + SM: SM chay truoc du KNS o dau order", ran == "SM" and KL3DAuto.Seq.cur == "SM", tostring(ran))

AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "KNS", "SM" }
ModKyNangSong.Config.HaiDuoc = true
Main(1)
local wasKns = (ran == "KNS" and KL3DAuto.Seq.cur == "KNS")
ModSuMon.Config.Enabled = true
ran = nil
Main(1)
T("SEQ01-5b Dang KNS ma tich SM -> chuyen sang SM", wasKns and ran == "SM" and KL3DAuto.Seq.cur == "SM" and cleanCount.stopMove == 1, tostring(ran) .. "/" .. tostring(cleanCount.stopMove))

-- Đang KNS và đang nạp map -> chưa qua A4 nên KNS chạy tiếp
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
ModKyNangSong.Config.TrongTrot = true
Main(1)
W.name = ""
ModSuMon.Config.Enabled = true
ran = nil
Main(1)
local keepKnsLoad = (ran == "KNS" and KL3DAuto.Seq.cur == "KNS")
W.name = "Lạc Dương"
ran = nil
Main(1)
T("SEQ01-5c Dang KNS + nap map: KNS chay tiep, nap xong moi sang SM", keepKnsLoad and ran == "SM" and KL3DAuto.Seq.cur == "SM", tostring(keepKnsLoad) .. "/" .. tostring(ran))

-- ============================================================================
-- 6. Cầm phiếu + TN bật: TN trước QB. Cầm phiếu + TN tắt: việc khác chạy, log 1 lần
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "TN" }
ModQBang.Config.Enabled = true
ModThuongNhan.Config.Enabled = true
ModThuongNhan.DangCamPhieu = function() return true end
Main(1)
T("SEQ01-6a Cam phieu va TN bat: chon TN truoc QB", ran == "TN" and KL3DAuto.Seq.cur == "TN", tostring(ran))

AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
ModThuongNhan.DangCamPhieu = function() return true end
Main(1)
local ranQb = (ran == "QB")
local warn1 = CountLog("đang cầm ngân phiếu nhưng Thương nhân đang tắt")
ModQBang.Config.Enabled = false
ran = nil
Main(1)
local ranSm = (ran == "SM")
local warn2 = CountLog("đang cầm ngân phiếu nhưng Thương nhân đang tắt")
T("SEQ01-6b Cam phieu ma TN tat: viec khac van chay, log canh bao 1 lan", ranQb and ranSm and warn1 == 1 and warn2 == 1,
    string.format("qb=%s sm=%s w1=%d w2=%d", tostring(ranQb), tostring(ranSm), warn1, warn2))

-- ============================================================================
-- 7. Phó bản Q3, QB, SM, KC và phó bản không ai nhận
-- ============================================================================
AllOff()
Goto(999, "Dã Ngoại Trại Phỉ", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "Q12" }
ModQBang.Config.Enabled = true
ModQ12.Config.Q3 = true
Main(1)
T("SEQ01-7a Pho ban Q3: Q12 duoc chon du QB xep tren", ran == "Q12" and KL3DAuto.Seq.cur == "Q12", tostring(ran))

AllOff()
Goto(998, "Công địa", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "SM", "QB" }
ModSuMon.Config.Enabled = true
ModQBang.Config.Enabled = true
Main(1)
T("SEQ01-7b Pho ban cua QB (ten Cong dia): chon QB", ran == "QB" and KL3DAuto.Seq.cur == "QB", tostring(ran))

AllOff()
Goto(996, "Thủy Các", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
T("SEQ01-7c Pho ban cua SM (ten Thuy Cac): chon SM du QB xep tren", ran == "SM" and KL3DAuto.Seq.cur == "SM", tostring(ran))

AllOff()
Goto(995, "Phó bản bí mật", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
ModSuMon.State.lastFbScene = 995
Main(1)
T("SEQ01-7d Pho ban cua SM (lastFbScene): chon SM", ran == "SM" and KL3DAuto.Seq.cur == "SM", tostring(ran))

AllOff()
Goto(994, "Trân Long Kỳ Cuộc", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "KC" }
ModQBang.Config.Enabled = true
ModKyCuoc.Config.Enabled = true
Main(1)
T("SEQ01-7e Pho ban cua KC (theo ten): chon KC truoc QB", ran == "KC" and KL3DAuto.Seq.cur == "KC", tostring(ran))

AllOff()
Goto(993, "Phó bản tên lạ", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "KC" }
ModQBang.Config.Enabled = true
ModKyCuoc.Config.Enabled = true
ModKyCuoc.State.instScene = 993
ModKyCuoc.State.instName = KL3DUI.ToGame("Phó bản tên lạ")
ModKyCuoc.State.instKind = "KC"
Main(1)
T("SEQ01-7f Pho ban cua KC (instScene): chon KC", ran == "KC" and KL3DAuto.Seq.cur == "KC", tostring(ran))

AllOff()
Goto(992, "Phó bản không chủ", 30, 30, 64)
KL3DAuto.Seq.on = true
ModSuMon.Config.Enabled = true
Main(3)
local pbWaitLogs = CountLog("Chờ ra khỏi phó bản")
T("SEQ01-7g Pho ban khong ai nhan: SEQ_CHO_RA_PHO_BAN, khong goi Step, log 1 lan",
    __KL3D_OUT == "SEQ_CHO_RA_PHO_BAN" and ran == nil and pbWaitLogs == 1,
    string.format("out=%s ran=%s logs=%d", tostring(__KL3D_OUT), tostring(ran), pbWaitLogs))

-- ============================================================================
-- 8. Thành bang (279, 295, 297) đổi QB -> TN; Tiền Trang 181 đổi QB -> SM
-- ============================================================================
local cityOk, cityBad = true, ""
for _, sc in ipairs({ 279, 295, 297 }) do
    AllOff()
    Goto(sc, "Thành bang", 100, 100)
    KL3DAuto.Seq.on = true
    KL3DAuto.Seq.order = { "QB", "TN" }
    ModQBang.Config.Enabled = true
    ModThuongNhan.Config.Enabled = true
    Main(1)
    if ran ~= "QB" then cityOk = false cityBad = "sc=" .. sc .. " first=" .. tostring(ran) break end
    ModQBang.Config.Enabled = false
    ran = nil
    Main(1)
    if ran ~= "TN" then cityOk = false cityBad = "sc=" .. sc .. " next=" .. tostring(ran) break end
end
T("SEQ01-8a Thanh bang 279/295/297 doi QB sang TN duoc", cityOk, cityBad)

AllOff()
Goto(181, "Tiền Trang", 50, 50)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
local bankQb = (ran == "QB")
ModQBang.Config.Enabled = false
ran = nil
Main(1)
T("SEQ01-8b Tien Trang 181 doi QB sang SM duoc", bankQb and ran == "SM", tostring(bankQb) .. "/" .. tostring(ran))

-- ============================================================================
-- 9. Đang nạp map: cur còn bật thì giữ; cur đã tắt -> SEQ_CHO_NAP_MAP, nạp xong mới chọn
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
W.name = ""
ran = nil
Main(1)
local keptOnLoad = (ran == "QB" and KL3DAuto.Seq.cur == "QB")
ModQBang.Config.Enabled = false
ran = nil
Main(1)
local waitLoad1 = (__KL3D_OUT == "SEQ_CHO_NAP_MAP" and ran == nil and cleanCount.stopMove == 1)
Main(1)
local waitLoad2 = (__KL3D_OUT == "SEQ_CHO_NAP_MAP" and ran == nil and cleanCount.stopMove == 1)
W.name = "Lạc Dương"
ran = nil
Main(1)
local afterLoad = (ran == "SM" and KL3DAuto.Seq.cur == "SM" and cleanCount.stopMove == 1 and CountLog("[SEQ] Xong/dừng QB -> chạy SM") == 1)
T("SEQ01-9a Dang nap map: cur con bat thi giu", keptOnLoad, tostring(keptOnLoad))
T("SEQ01-9b Dang nap map: cur tat -> SEQ_CHO_NAP_MAP, don 1 lan, nap xong chon SM", waitLoad1 and waitLoad2 and afterLoad,
    string.format("w1=%s w2=%s af=%s cl=%d", tostring(waitLoad1), tostring(waitLoad2), tostring(afterLoad), cleanCount.stopMove))

-- ============================================================================
-- 10. Order nil, rỗng, sai kiểu, mã lạ, mã trùng không lỗi
-- ============================================================================
local badOrders = { { v = nil }, { v = {} }, { v = 123 }, { v = true }, { v = "" }, { v = { "MA_LA", "SM", "SM", 999, "QB", "KNS" } } }
local ordOk, ordBad = true, ""
for i = 1, table.getn(badOrders) do
    AllOff()
    Goto(0, "Lạc Dương", 100, 100)
    KL3DAuto.Seq.on = true
    KL3DAuto.Seq.order = badOrders[i].v
    ModQBang.Config.Enabled = true
    ModSuMon.Config.Enabled = true
    ModKyNangSong.Config.Enabled = true
    local ok, err = pcall(KL3DAuto.Step, W.now)
    if not ok then
        ordOk = false
        ordBad = "case " .. i .. ": " .. tostring(err)
        break
    end
    if i == 6 and ran ~= "SM" then
        ordOk = false
        ordBad = "case 6 expected SM got " .. tostring(ran)
        break
    end
end
T("SEQ01-10 Order nil, rong, sai kieu, ma la, ma trung khong loi", ordOk, ordBad)

-- ============================================================================
-- 11. Hết việc: SEQ_HET_VIEC; SeqHetViec() dọn 1 lần, tích lại chọn theo order; ResetTamThoi
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
Main(2)
T("SEQ01-11a Khong viec nao bat: SEQ_HET_VIEC, log 1 lan", __KL3D_OUT == "SEQ_HET_VIEC" and CountLog("[SEQ] Hết việc") == 1,
    tostring(__KL3D_OUT) .. "/" .. tostring(CountLog("[SEQ] Hết việc")))

AllOff()
Goto(0, "Lạc Dương", 100, 100)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "SM", "QB" }
ModQBang.Config.Enabled = true
Main(1)
ModQBang.Config.Enabled = false
KL3DAuto.SeqHetViec()
local cleanAfter1 = (cleanCount.stopMove == 1 and KL3DAuto.Seq.cur == nil)
KL3DAuto.SeqHetViec()
local cleanAfter2 = (cleanCount.stopMove == 1)
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
ran = nil
Main(1)
T("SEQ01-11b SeqHetViec don 1 lan, goi lai khong lam gi, tich lai chon theo order",
    cleanAfter1 and cleanAfter2 and ran == "SM" and KL3DAuto.Seq.cur == "SM",
    string.format("c1=%s c2=%s ran=%s", tostring(cleanAfter1), tostring(cleanAfter2), tostring(ran)))

-- ResetTamThoi xoá cur + cờ log, giữ on và order
KL3DAuto.Seq._pbWaitLogged = true
KL3DAuto.Seq._hetLogged = true
KL3DAuto.Seq._tnWarned = true
KL3DUI.ResetTamThoi("test_seq")
T("SEQ01-11c ResetTamThoi xoa cur va co log, giu on va order",
    KL3DAuto.Seq.cur == nil and KL3DAuto.Seq._pbWaitLogged == nil and KL3DAuto.Seq._hetLogged == nil and KL3DAuto.Seq._tnWarned == nil
    and KL3DAuto.Seq.on == true and type(KL3DAuto.Seq.order) == "table" and KL3DAuto.Seq.order[1] == "SM",
    tostring(KL3DAuto.Seq.cur) .. "/" .. tostring(KL3DAuto.Seq.on))

-- SeqHetViec khi cur == nil van phai xoa _prevEnded va _pbWaitLogged de lan sau log dung "[SEQ] Chạy <mới>"
AllOff()
Goto(992, "Phó bản không chủ", 30, 30, 64)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Main(1)
ModQBang.Config.Enabled = false
Main(1) -- QB tat trong pho ban khong chu -> cur=nil, _prevEnded="QB", _pbWaitLogged=true
local hadPrevAndWait = (KL3DAuto.Seq.cur == nil and KL3DAuto.Seq._prevEnded == "QB" and KL3DAuto.Seq._pbWaitLogged == true)
ModSuMon.Config.Enabled = false
ResetCleanCount()
KL3DAuto.SeqHetViec()
local clearedOnNilCur = (KL3DAuto.Seq._prevEnded == nil and KL3DAuto.Seq._pbWaitLogged == nil and cleanCount.stopMove == 0)
Goto(0, "Lạc Dương", 100, 100)
ModSuMon.Config.Enabled = true
W.log = {}
ran = nil
Main(1)
local logNewFresh = (ran == "SM" and CountLog("[SEQ] Chạy SM") == 1 and CountLog("[SEQ] Xong/dừng QB -> chạy SM") == 0)
T("SEQ01-11d SeqHetViec khi cur nil van xoa _prevEnded/_pbWaitLogged, tich lai log Chay moi",
    hadPrevAndWait and clearedOnNilCur and logNewFresh,
    string.format("had=%s clr=%s fresh=%s", tostring(hadPrevAndWait), tostring(clearedOnNilCur), tostring(logNewFresh)))

-- ============================================================================
-- 12. Bật/tắt chế độ giữa chừng: _pb* sạch, không bù giờ sai
-- ============================================================================
AllOff()
Goto(0, "Lạc Dương", 100, 100)
ModAcTacAcBa.Config.EnabledAcTac = true
ModQBang.Config.Enabled = true
ModQBang.State.memoAt = W.now
local origMemo = ModQBang.State.memoAt
Main(1)
local hadPbStart = (KL3DAuto._pbStartAt ~= nil)
Tick(60000)
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "ATAB" }
ModAcTacAcBa.Config.EnabledAcTac = false
ran = nil
Main(1)
local pbClean = (KL3DAuto._pbStartAt == nil and KL3DAuto._pbLogState == nil and KL3DAuto._pbPrevSet == nil and KL3DAuto._pbPrevPick == nil and KL3DAuto._pbPrevReason == nil)
local noBugio = (ModQBang.State.memoAt == origMemo)
T("SEQ01-12a Bat che do giua chung: xoa _pb*, khong bu gio sai", hadPbStart and pbClean and noBugio and ran == "QB",
    string.format("had=%s cln=%s noBg=%s ran=%s", tostring(hadPbStart), tostring(pbClean), tostring(noBugio), tostring(ran)))

KL3DAuto.Seq.on = false
ran = nil
Main(1)
T("SEQ01-12b Tat che do giua chung: xoa cur va co log Seq, khong bu gio sai",
    KL3DAuto.Seq.cur == nil and KL3DAuto.Seq._pbWaitLogged == nil and KL3DAuto.Seq._hetLogged == nil and KL3DAuto.Seq._tnWarned == nil and ModQBang.State.memoAt == origMemo,
    tostring(KL3DAuto.Seq.cur) .. "/" .. tostring(ModQBang.State.memoAt == origMemo))

print("TONG dat " .. OKN .. " hong " .. BADN)
