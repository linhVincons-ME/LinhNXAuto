-- KEEP-01 (Phần C): kiểm thử lõi (mục 6, 8), bộ đi đường (mục 9), Thương nhân (mục 14).
local function Tat()
    for _, m in ipairs({ ModQBang, ModThuongNhan, ModKyNangSong, ModCheDuoc, ModTrungAc, ModSuMon, ModChinhTuyen, ModCauPhuc, ModLinhThu, ModTangBaoDo, ModKyCuoc, ModTucCau }) do
        if m and m.Config then m.Config.Enabled = false end
    end
    ModAcTacAcBa.Config.EnabledAcTac = false
    ModAcTacAcBa.Config.EnabledAcBa = false
    ModQ12.Config.Q1 = false
    ModQ12.Config.Q2 = false
    ModQ12.Config.Q3 = false
    ModKyNangSong.Config.KhaiKhoang = false
    ModKyNangSong.Config.HaiDuoc = false
    ModKyNangSong.Config.TrongTrot = false
    KL3DAuto._ketDuong = nil
    KL3DAuto._deadSince = nil
    GAutoAdapter._luiCong = nil
    GAutoAdapter._gr.cur = nil
    GAutoAdapter._gr.failed = {}
    W.log = {}
end

local quen, gocQuen = 0, GAutoAdapter.QuenKet
GAutoAdapter.QuenKet = function() quen = quen + 1 gocQuen() end
local loi, gocLoi = 0, GAutoAdapter.LogLoi
GAutoAdapter.LogLoi = function(loai, msg) loi = loi + 1 if gocLoi then gocLoi(loai, msg) end end

-- ===== Mục 6: HP<=0 liên tục >= 3000 ms mới xác nhận chết =====
local hpMock = 1000
local gocGetData = Player.GetData
function Player:GetData(k)
    if k == "HP" then return hpMock end
    if k == "MAXHP" then return 1000 end
    return gocGetData(self, k)
end

local qbCalls = 0
local gocQbStep = ModQBang.Step
ModQBang.Step = function() qbCalls = qbCalls + 1 return "QB_OK" end

Tat()
ModQBang.Config.Enabled = true
hpMock = 0
qbCalls = 0
KL3DAuto.Step(W.now)
local r0 = __KL3D_OUT
Tick(1000)
KL3DAuto.Step(W.now)
local r1 = __KL3D_OUT
Tick(1900)
KL3DAuto.Step(W.now)
local r29 = __KL3D_OUT
T("K6 HP=0 1s-2.9s khong dung, tra DEAD_CHO_XAC_NHAN va khong thao tac",
    r0 == "DEAD_CHO_XAC_NHAN" and r1 == "DEAD_CHO_XAC_NHAN" and r29 == "DEAD_CHO_XAC_NHAN" and qbCalls == 0,
    tostring(r0) .. "/" .. tostring(r1) .. "/" .. tostring(r29) .. " calls=" .. qbCalls)

Tick(100)
KL3DAuto.Step(W.now)
T("K6 HP=0 du 3s (Q bang bat) -> QB_DUNG_CHET", __KL3D_OUT == "QB_DUNG_CHET", tostring(__KL3D_OUT))

Tat()
hpMock = 0
KL3DAuto.Step(W.now)
Tick(1000)
KL3DAuto.Step(W.now)
local rDead1 = __KL3D_OUT
Tick(2000)
KL3DAuto.Step(W.now)
T("K6 HP=0 du 3s (khong bat Q bang) -> DEAD", rDead1 == "DEAD_CHO_XAC_NHAN" and __KL3D_OUT == "DEAD",
    tostring(rDead1) .. "/" .. tostring(__KL3D_OUT))

Tat()
ModQBang.Config.Enabled = true
hpMock = 0
KL3DAuto.Step(W.now)
Tick(2000)
KL3DAuto.Step(W.now)
hpMock = 500
Tick(500)
KL3DAuto.Step(W.now)
local rAlive = __KL3D_OUT
hpMock = 0
Tick(500)
KL3DAuto.Step(W.now)
Tick(2000)
KL3DAuto.Step(W.now)
local rRe2 = __KL3D_OUT
Tick(1000)
KL3DAuto.Step(W.now)
T("K6 chop HP=0 roi hoi thi dem lai tu dau",
    rAlive == "QB_OK" and rRe2 == "DEAD_CHO_XAC_NHAN" and __KL3D_OUT == "QB_DUNG_CHET",
    tostring(rAlive) .. "/" .. tostring(rRe2) .. "/" .. tostring(__KL3D_OUT))

hpMock = 1000
ModQBang.Step = gocQbStep
Player.GetData = gocGetData

-- ===== Mục 8: CanhKetDuong (SM_ thử lại, TA_ dừng, kẹt mỗi 19 s không lặp mãi) =====
local gocSmStep = ModSuMon.Step
local gocTaStep = ModTrungAc.Step

Tat()
Goto(9, "Thiếu Lâm Tự", 50, 50)
ModSuMon.Config.Enabled = true
ModSuMon.Step = function() return "SM_DI_KET_LO_TRINH" end
quen = 0
local rSm, iSm = "", 0
for i = 1, 400 do
    Tick(1000)
    KL3DAuto.Step(W.now)
    rSm = __KL3D_OUT
    if string.find(rSm, "SM_CHO_THU_LAI_", 1, true) or string.find(rSm, "SM_DUNG_", 1, true) then
        iSm = i
        break
    end
end
T("K8 SM_ ket khong dung, goi ChoThuLai",
    string.find(rSm, "SM_CHO_THU_LAI_", 1, true) == 1 and not string.find(rSm, "SM_DUNG_", 1, true) and iSm == 181,
    rSm .. " i=" .. iSm)

Tat()
Goto(0, "Lạc Dương", 100, 100)
ModSuMon.Config.Enabled = true
local smOut = "SM_KET_LO_TRINH"
ModSuMon.Step = function() return smOut end
Tick(1000) KL3DAuto.Step(W.now)
local coMoc = (KL3DAuto._ketDuong ~= nil)
smOut = "SM_CHO_THU_LAI_1_60s"
Tick(1000) KL3DAuto.Step(W.now)
T("K8 trang thai _CHO_THU_LAI_ xoa moc ket", coMoc and KL3DAuto._ketDuong == nil, tostring(coMoc) .. "/" .. tostring(KL3DAuto._ketDuong))

Tat()
Goto(0, "Lạc Dương", 100, 100)
ModTrungAc.Config.Enabled = true
ModTrungAc.Step = function() return "TA_DI_KET_LO_TRINH" end
quen = 0 loi = 0
local rTa, iTa = "", 0
for i = 1, 400 do
    Tick(1000)
    KL3DAuto.Step(W.now)
    rTa = __KL3D_OUT
    if string.find(rTa, "_DUNG_", 1, true) then iTa = i break end
end
T("K8 TA_ ket lien tuc van TA_DUNG_KET_DUONG dung 181s",
    rTa == "TA_DUNG_KET_DUONG" and iTa == 181 and quen == 1 and loi == 1,
    rTa .. " i=" .. iTa .. " q=" .. quen .. " l=" .. loi)

-- Kẹt 61 s (đạt QuenKet), sau đó cứ 19 s không kẹt rồi 1 s kẹt -> vẫn tới lúc dừng chứ không lặp mãi
Tat()
Goto(0, "Lạc Dương", 100, 100)
ModTrungAc.Config.Enabled = true
local tk19 = 0
ModTrungAc.Step = function()
    tk19 = tk19 + 1
    if tk19 <= 61 then return "TA_KET_LO_TRINH" end
    if math.mod(tk19 - 61, 20) == 0 then return "TA_KET_LO_TRINH" end
    return "TA_DI"
end
quen = 0 loi = 0
local r19, i19 = "", 0
for i = 1, 400 do
    Tick(1000)
    KL3DAuto.Step(W.now)
    r19 = __KL3D_OUT
    if string.find(r19, "_DUNG_", 1, true) then i19 = i break end
end
T("K8 ket lai sau moi 19s van dung, khong lap QuenKet mai",
    r19 == "TA_DUNG_KET_DUONG" and quen == 1 and i19 <= 220,
    r19 .. " i=" .. i19 .. " q=" .. quen)

-- Sau QuenKet, hết >45 s không kẹt nhưng vẫn quanh chỗ cũ (<=30 ô) thì giữ daThu -> kẹt lại vẫn dừng, không QuenKet lần 2
Tat()
Goto(0, "Lạc Dương", 100, 100)
ModTrungAc.Config.Enabled = true
local tk50 = 0
ModTrungAc.Step = function()
    tk50 = tk50 + 1
    if tk50 <= 61 then return "TA_KET_LO_TRINH" end
    if tk50 <= 115 then return "TA_DI" end
    return "TA_KET_LO_TRINH"
end
quen = 0 loi = 0
local r50, i50 = "", 0
for i = 1, 400 do
    Tick(1000)
    KL3DAuto.Step(W.now)
    r50 = __KL3D_OUT
    if string.find(r50, "_DUNG_", 1, true) then i50 = i break end
end
T("K8 qua 45s van quanh cho cu giu daThu, khong QuenKet lai",
    r50 == "TA_DUNG_KET_DUONG" and quen == 1,
    r50 .. " i=" .. i50 .. " q=" .. quen)

ModSuMon.Step = gocSmStep
ModTrungAc.Step = gocTaStep

-- ===== Mục 9: LuiCong & GoToMap/duong game dich (0,0) =====
local arCalls = {}
local gocAR = AutoRunToTarget
AutoRunToTarget = function(x, y, sc)
    table.insert(arCalls, { x = x, y = y, sc = sc })
    gocAR(x, y, sc)
end

Tat()
Goto(30, "Map30", 34, 50, 320)
arCalls = {}
local ls1 = GAutoAdapter.LuiCong(W.now, 34, 50, 30)
local c1 = arCalls[1]
local dist1 = c1 and GAutoAdapter.Distance(34, 50, c1.x, c1.y) or 0
T("K9 LuiCong tra LUI_DANG_DI va goi lui 5-8 o",
    ls1 == "LUI_DANG_DI" and c1 ~= nil and dist1 >= 5.0 and dist1 <= 8.5,
    tostring(ls1) .. " dist=" .. string.format("%.1f", dist1))

if c1 then W.x, W.y = c1.x, c1.y end
Tick(1000)
local ls2 = GAutoAdapter.LuiCong(W.now, 34, 50, 30)
T("K9 LuiCong toi noi -> LUI_XONG", ls2 == "LUI_XONG", tostring(ls2))

-- Không đi được thì sau tối đa 6 s vẫn LUI_XONG
Goto(30, "Map30", 34, 50, 320)
W.tx, W.ty = nil, nil
local lsT0 = GAutoAdapter.LuiCong(W.now, 34, 50, 30)
W.now = W.now + 5000
local lsT5 = GAutoAdapter.LuiCong(W.now, 34, 50, 30)
W.now = W.now + 1000
local lsT6 = GAutoAdapter.LuiCong(W.now, 34, 50, 30)
T("K9 LuiCong toi da 6s -> LUI_XONG",
    lsT0 == "LUI_DANG_DI" and lsT5 == "LUI_DANG_DI" and lsT6 == "LUI_XONG",
    tostring(lsT0) .. "/" .. tostring(lsT5) .. "/" .. tostring(lsT6))

-- GoToMap đích (0,0)/nil không gọi AutoRunToTarget(0,0); bộ tìm đường Auto vẫn hoạt động
Tat()
Goto(0, "Lạc Dương", 100, 100, 320)
GAutoAdapter.Config.UseKLGraph = true
GAutoAdapter.Config.GameRouteFallback = true
arCalls = {}
local okGt, stGt = GAutoAdapter.GoToMap(1, W.now)
local calledZero = false
for _, c in ipairs(arCalls) do
    if (tonumber(c.x) or 0) <= 0 and (tonumber(c.y) or 0) <= 0 then calledZero = true end
end
T("K9 GoToMap co duong Auto van chay va khong goi AutoRunToTarget(0,0)",
    okGt == true and not calledZero, tostring(okGt) .. "/" .. tostring(stGt) .. " zero=" .. tostring(calledZero))

arCalls = {}
local p0 = GAutoAdapter.GetPlayerInfo()
local grZero = GAutoAdapter.GameRouteStart(p0, "1:0:0", 0, 0, 1, W.now, "ket o cong")
local grNil = GAutoAdapter.GameRouteStart(p0, "1:0:0", nil, nil, 1, W.now, "ket o cong")
T("K9 duong game dich (0,0)/nil bi chan, khong goi AutoRunToTarget",
    grZero == nil and grNil == nil and table.getn(arCalls) == 0,
    tostring(grZero) .. "/" .. tostring(grNil) .. " calls=" .. table.getn(arCalls))

arCalls = {}
local grOk = GAutoAdapter.GameRouteStart(p0, "1:50:60", 50, 60, 1, W.now, "ket o cong")
T("K9 duong game dich hop le (50,60) van chay binh thuong",
    grOk == "DUONG_GAME" and table.getn(arCalls) == 1 and arCalls[1].x == 50 and arCalls[1].y == 60,
    tostring(grOk) .. " calls=" .. table.getn(arCalls))

GAutoAdapter._gr.cur = nil
GAutoAdapter._gr.failed = {}
AutoRunToTarget = gocAR

-- ===== Mục 14: Thương nhân nhận phiếu 5 lần mới dừng, thành công về 0 =====
local gocBagMax, gocBagAct, gocActId, gocBagDef, gocBagName, gocItemNum =
    KL3DUI.BagMax, KL3DUI.BagAction, KL3DUI.ActionId, KL3DUI.BagItemDefId, KL3DUI.BagItemName, KL3DUI.ItemNum

local tnBag = {}
KL3DUI.BagMax = function() return 90 end
KL3DUI.BagAction = function(i)
    local it = tnBag[i]
    if not it then return nil end
    return { i = i, GetID = function() return it.id end, GetName = function() return it.name end, GetNum = function() return 1 end, GetDefineID = function() return it.def end }
end
KL3DUI.ActionId = function(a) return a and a.GetID and a:GetID() or 0 end
KL3DUI.BagItemDefId = function(a, i) return tnBag[i] and tnBag[i].def or 0 end
KL3DUI.BagItemName = function(a, i) return tnBag[i] and tnBag[i].name or "" end
KL3DUI.ItemNum = function(a) return a and 1 or -1 end

local function SetupTN(turns)
    Tat()
    tnBag = {}
    Goto(205, "Thành bang mình", 149, 56, 192)
    W.npcs = { { sid = 10, x = 149, y = 56, name = "Tiền Vi Nhất" } }
    W.opts = {
        { script = 805012, opt = 2, text = "Nhận ngân phiếu" },
        { script = 805012, opt = 0, text = "Hôm nay bang hội chưa mở thương lộ" },
    }
    W.onTalk = function() W.open = true end
    W.onClick = nil
    local TN = ModThuongNhan
    TN.Config.Enabled = true
    TN.Config.HomeCityMapId = 205
    TN.Config.FriendCityMapId = 206
    TN.Config.TuNhanPhieu = true
    TN.Config.RunOnly = false
    TN.Config.Turns = 8
    TN.State = {
        mode = "GO", doneTurns = turns, todayTurns = turns, sessionTurns = 0,
        todayDate = os.date("%Y-%m-%d"), loaded = true, inferred = true,
        phase = "", last = {}, prices = {}, origin = {}, extra = {}, mainBought = {},
        cityGoods = {}, buyFloor = nil, msg = "",
    }
end

local function FailOneRound()
    local r = ""
    for k = 1, 20 do
        W.now = W.now + 3100
        r = ModThuongNhan.Step(W.now)
        if string.find(r, "TN_CHO_NHAN_LAI_", 1, true) == 1 or string.find(r, "TN_DUNG_", 1, true) == 1 then
            return r
        end
    end
    return r
end

SetupTN(3)
local rTn1 = FailOneRound()
local w1 = (ModThuongNhan.State.nhanWaitUntil or 0) - W.now
local hasDlgLog = LogHas("Hôm nay bang hội chưa mở thương lộ")
T("K14 TN lan 1 that bai -> TN_CHO_ 60s, khong DUNG, log nguyen van NPC",
    string.find(rTn1, "TN_CHO_NHAN_LAI_1_", 1, true) == 1 and not string.find(rTn1, "DUNG", 1, true) and w1 == 60000 and hasDlgLog,
    rTn1 .. " w=" .. w1 .. " log=" .. tostring(hasDlgLog))

W.now = W.now + 61000
local rTn2 = FailOneRound()
local w2 = (ModThuongNhan.State.nhanWaitUntil or 0) - W.now
T("K14 TN lan 2 -> cho 120s", string.find(rTn2, "TN_CHO_NHAN_LAI_2_", 1, true) == 1 and w2 == 120000, rTn2 .. " w=" .. w2)

W.now = W.now + 121000
local rTn3 = FailOneRound()
local w3 = (ModThuongNhan.State.nhanWaitUntil or 0) - W.now
T("K14 TN lan 3 -> cho 300s", string.find(rTn3, "TN_CHO_NHAN_LAI_3_", 1, true) == 1 and w3 == 300000, rTn3 .. " w=" .. w3)

W.now = W.now + 301000
local rTn4 = FailOneRound()
local w4 = (ModThuongNhan.State.nhanWaitUntil or 0) - W.now
T("K14 TN lan 4 -> cho 300s", string.find(rTn4, "TN_CHO_NHAN_LAI_4_", 1, true) == 1 and w4 == 300000, rTn4 .. " w=" .. w4)

W.now = W.now + 301000
local rTn5 = FailOneRound()
T("K14 TN lan 5 moi dung TN_DUNG_NHAN_PHIEU_THAT_BAI", rTn5 == "TN_DUNG_NHAN_PHIEU_THAT_BAI", rTn5)

-- 7/8 lượt: vẫn thử 5 lần mới dừng TN_DUNG_CO_THE_HET_LUOT
SetupTN(7)
local ok7 = true
for rd = 1, 4 do
    local rr = FailOneRound()
    if string.find(rr, "TN_CHO_NHAN_LAI_", 1, true) ~= 1 then ok7 = false end
    W.now = W.now + 301000
end
local r7Stop = FailOneRound()
T("K14 TN 7/8 luot: thu 5 lan moi dung TN_DUNG_CO_THE_HET_LUOT",
    ok7 and r7Stop == "TN_DUNG_CO_THE_HET_LUOT", tostring(ok7) .. "/" .. r7Stop)

-- Thành công nhận được phiếu thì đếm về 0
SetupTN(2)
local rRec1 = FailOneRound()
local hadR = (ModThuongNhan.State.nhanRound == 1)
W.now = W.now + 61000
tnBag[60] = { id = 100, def = 40002000, name = KL3DUI.ToGame("Ngân Phiếu") }
ModThuongNhan.Step(W.now)
T("K14 TN nhan duoc phieu thi dem ve 0",
    string.find(rRec1, "TN_CHO_NHAN_LAI_1_", 1, true) == 1 and hadR and ModThuongNhan.State.nhanRound == nil,
    rRec1 .. " r=" .. tostring(ModThuongNhan.State.nhanRound))

-- Đủ 8/8 vẫn TN_XONG_NGAY như cũ
SetupTN(8)
local r8 = ModThuongNhan.Step(W.now)
T("K14 TN du 8/8 van TN_XONG_NGAY", string.find(r8, "TN_XONG_NGAY", 1, true) == 1, r8)

KL3DUI.BagMax, KL3DUI.BagAction, KL3DUI.ActionId, KL3DUI.BagItemDefId, KL3DUI.BagItemName, KL3DUI.ItemNum =
    gocBagMax, gocBagAct, gocActId, gocBagDef, gocBagName, gocItemNum
W.onTalk = nil

print("TONG dat " .. OKN .. " hong " .. BADN)
