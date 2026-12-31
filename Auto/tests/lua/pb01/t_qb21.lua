-- QB-21: ViecDangChay, TuGo, ModQBang.TuGoDungIm va ghep che do tuan tu
local origQBStep = ModQBang.Step
local origSMStep = ModSuMon.Step
local origSMReset = ModSuMon.Reset
local origQ12Step = ModQ12.Step
local origQ12Reset = ModQ12.Reset
local origATABStep = ModAcTacAcBa.Step
local origCDStep = ModCheDuoc.Step
local origTNResetTam = ModThuongNhan.ResetTam
local origSetAutoTrain = KL3DUI.SetAutoTrain
local origNpcClose = KL3DUI.NpcClose
local origStopMove = GAutoAdapter.StopMove
local origQuenKet = GAutoAdapter.QuenKet
local origIsDead = KL3DUI.IsDead
local origNmGate = KL3DUI.NmGate
local origSMMemByChar = ModSuMon.Mem and ModSuMon.Mem.byChar or nil

local cnt = {
    trainOff = 0,
    npcClose = 0,
    stopMove = 0,
    quenKet = 0,
    tnResetTam = 0,
    smReset = 0,
    q12Reset = 0,
}

KL3DUI.SetAutoTrain = function(v)
    if v == false then cnt.trainOff = cnt.trainOff + 1 end
    return origSetAutoTrain(v)
end
KL3DUI.NpcClose = function()
    cnt.npcClose = cnt.npcClose + 1
    return origNpcClose()
end
GAutoAdapter.StopMove = function()
    cnt.stopMove = cnt.stopMove + 1
    if origStopMove then return origStopMove() end
end
GAutoAdapter.QuenKet = function()
    cnt.quenKet = cnt.quenKet + 1
    if origQuenKet then return origQuenKet() end
end
ModThuongNhan.ResetTam = function()
    cnt.tnResetTam = cnt.tnResetTam + 1
    if origTNResetTam then return origTNResetTam() end
end
ModSuMon.Reset = function()
    cnt.smReset = cnt.smReset + 1
    if origSMReset then return origSMReset() end
end
ModQ12.Reset = function()
    cnt.q12Reset = cnt.q12Reset + 1
    if origQ12Reset then return origQ12Reset() end
end

local function ResetAll()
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

    KL3DAuto.Seq = { on = false, order = nil, cur = nil }
    KL3DAuto._seqWasOn = false
    KL3DAuto._viec = nil
    KL3DAuto._ketDuong = nil
    KL3DAuto._deadSince = nil
    if KL3DAuto.Ghost then KL3DAuto.Ghost.on = false end
    KL3DUI.IsDead = origIsDead
    KL3DUI.NmGate = origNmGate

    ModQBang.State = {}
    ModSuMon.State = {}
    ModQ12.State = {}
    ModAcTacAcBa.State = {}
    ModQ12.Config.Dem1 = 0
    ModQ12.Config.Dem2 = 0
    ModQ12.Config.Dem3 = 0
    ModQBang.Step = function() return "QB_STUB" end
    ModSuMon.Step = function() return "SM_STUB" end
    ModQ12.Step = function() return "Q12_STUB" end
    ModAcTacAcBa.Step = function() return "ATAB_STUB" end
    ModCheDuoc.Step = function() return "CD_STUB" end

    W.open = false
    W.opts = {}
    W.log = {}
    cnt.trainOff = 0
    cnt.npcClose = 0
    cnt.stopMove = 0
    cnt.quenKet = 0
    cnt.tnResetTam = 0
    cnt.smReset = 0
    cnt.q12Reset = 0
    Goto(0, "Lạc Dương", 100, 100, 320)
end

-- ===== 1. ViecDangChay che do thuong: QB, rong khi khong viec nao, giu cu khi chet/ghost/niem =====
ResetAll()
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local v1_qb = KL3DAuto.ViecDangChay()
KL3DUI.NmGate = function() return true end
Tick(500)
KL3DAuto.Step(W.now)
local v1_niem = KL3DAuto.ViecDangChay()
KL3DUI.NmGate = origNmGate
KL3DUI.IsDead = function() return true end
Tick(500)
KL3DAuto.Step(W.now)
local v1_dead = KL3DAuto.ViecDangChay()
KL3DUI.IsDead = origIsDead
KL3DAuto.Ghost.on = true
Tick(500)
KL3DAuto.Step(W.now)
local v1_ghost = KL3DAuto.ViecDangChay()
KL3DAuto.Ghost.on = false
ModQBang.Config.Enabled = false
Tick(500)
KL3DAuto.Step(W.now)
local v1_none = KL3DAuto.ViecDangChay()
T("1 ViecDangChay che do thuong: QB, giu cu khi niem/chet/ghost, rong khi tat het",
    v1_qb == "QB" and v1_niem == "QB" and v1_dead == "QB" and v1_ghost == "QB" and v1_none == "",
    "qb=" .. tostring(v1_qb) .. " niem=" .. tostring(v1_niem) .. " dead=" .. tostring(v1_dead) .. " ghost=" .. tostring(v1_ghost) .. " none=" .. tostring(v1_none))

-- ===== 2. ViecDangChay che do tuan tu =====
ResetAll()
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "SM", "QB" }
ModSuMon.Config.Enabled = true
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local v2_sm = KL3DAuto.ViecDangChay()
ModSuMon.Config.Enabled = false
ModQBang.Config.Enabled = false
Tick(500)
KL3DAuto.Step(W.now)
local v2_none = KL3DAuto.ViecDangChay()
T("2 ViecDangChay che do tuan tu tra dung viec dang chay, het viec tra rong",
    v2_sm == "SM" and v2_none == "",
    "sm=" .. tostring(v2_sm) .. " none=" .. tostring(v2_none))

-- ===== 3. TuGo buoc chung: dong hop thoai, dung chay, QuenKet, tat danh, xoa _ketDuong, khong doi Seq.cur hay bat/tat viec =====
ResetAll()
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
W.open = true
W.opts = { { i = 0, t = 1, script = 1, opt = 1, text = "abc" } }
KL3DAuto._ketDuong = { mod = "QB_", sc = 0, x = 100, y = 100, tu = W.now, cuoi = W.now }
cnt.trainOff = 0 cnt.npcClose = 0 cnt.stopMove = 0 cnt.quenKet = 0
local r3 = KL3DAuto.TuGo(W.now)
T("3 TuGo don chung (dong NPC, StopMove, QuenKet, tat danh, xoa _ketDuong), giu Seq.cur va viec bat",
    r3 == "QB|OK"
    and cnt.trainOff >= 1 and cnt.npcClose >= 1 and cnt.stopMove >= 1 and cnt.quenKet >= 1
    and KL3DAuto._ketDuong == nil
    and KL3DAuto.Seq.cur == "QB"
    and ModQBang.Config.Enabled == true and ModSuMon.Config.Enabled == true,
    "r3=" .. tostring(r3) .. " cur=" .. tostring(KL3DAuto.Seq.cur))

-- ===== 4. TuGo chi dung viec dang chay (khong dung TN hay SM khi dang chay QB) =====
ResetAll()
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
ModSuMon.State = { q = { function() end }, qi = 1, qWait = 2, qMove = 3, rounds = 12 }
cnt.tnResetTam = 0
cnt.smReset = 0
KL3DAuto.TuGo(W.now)
T("4 TuGo chi dung viec dang chay (dang QB khong dung TN hay SM)",
    cnt.tnResetTam == 0 and cnt.smReset == 0
    and ModSuMon.State.q ~= nil and ModSuMon.State.rounds == 12,
    "tn=" .. tostring(cnt.tnResetTam) .. " smQ=" .. tostring(ModSuMon.State.q ~= nil))

-- ===== 5. Q bang ngoai pho ban: xoa q, exit, gateAlt=1, gateKetAt=nil; giu memoAt, stuck, rest, pbQ, ht, pbStill =====
ResetAll()
Goto(0, "Lạc Dương", 233, 218, 320)
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local memoAtKeep = W.now - 12345
local stuckKeep = { XayDung = { memo = "m", at = W.now, n = 1 } }
local restKeep = { NghienCuu = { at = W.now, ms = 600000, why = "x" } }
local pbQKeep = { scene = 65, chuId = "XayDung", qId = 600037 }
local htKeep = { scene = 65, lastSeenAt = W.now }
local pbStillKeep = { x = 10, y = 10, since = W.now, cnt = 1 }
ModQBang.State = {
    q = { function() end },
    exit = { scene = 295, ci = 2 },
    gateAlt = 2,
    gateKetAt = W.now - 5000,
    memoAt = memoAtKeep,
    stuck = stuckKeep,
    rest = restKeep,
    pbQ = pbQKeep,
    ht = htKeep,
    pbStill = pbStillKeep,
}
local r5 = KL3DAuto.TuGo(W.now)
local st5 = ModQBang.State
T("5 QB ngoai PB: xoa q/exit/gateKetAt, gateAlt=1; giu memoAt/stuck/rest/pbQ/ht/pbStill",
    r5 == "QB|OK"
    and st5.q == nil and st5.exit == nil and st5.gateAlt == 1 and st5.gateKetAt == nil
    and st5.memoAt == memoAtKeep and st5.stuck == stuckKeep and st5.rest == restKeep
    and st5.pbQ == pbQKeep and st5.ht == htKeep and st5.pbStill == pbStillKeep,
    "alt=" .. tostring(st5.gateAlt) .. " q=" .. tostring(st5.q))

-- ===== 6. Q bang trong pho ban (khong dang roi): xoa pb va goi ResetPbFightState, giu pbQ/ht/pbStill/memoAt =====
ResetAll()
Goto(65, "Thị tập", 30, 30, 128)
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local pbQ6 = { scene = 65, chuId = "XayDung", qId = 600037 }
local ht6 = { scene = 65, lastSeenAt = W.now }
local still6 = { x = 30, y = 30, since = W.now, cnt = 2 }
ModQBang.State = {
    pb = { scene = 65, cur = 2 },
    lastSid = 999,
    pbQ = pbQ6,
    ht = ht6,
    pbStill = still6,
    memoAt = W.now - 50000,
}
KL3DAuto.TuGo(W.now)
local st6 = ModQBang.State
T("6 QB trong PB (khong dang roi): xoa pb va lastSid, giu pbQ/ht/pbStill/memoAt",
    st6.pb == nil and st6.lastSid == nil
    and st6.pbQ == pbQ6 and st6.ht == ht6 and st6.pbStill == still6 and st6.memoAt ~= nil,
    "pb=" .. tostring(st6.pb) .. " sid=" .. tostring(st6.lastSid))

-- ===== 7. Q bang trong pho ban VA dang roi (leaveStuck hoac ht.thoat): KHONG xoa pb =====
ResetAll()
Goto(65, "Thị tập", 30, 30, 128)
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local pb7a = { scene = 65, cur = 1 }
ModQBang.State = { pb = pb7a, leaveStuck = "XayDung", lastSid = 777 }
KL3DAuto.TuGo(W.now)
local keepA = (ModQBang.State.pb == pb7a and ModQBang.State.lastSid == 777)

local pb7b = { scene = 65, cur = 2 }
ModQBang.State = { pb = pb7b, ht = { thoat = { phase = "CONG" } }, lastSid = 888 }
KL3DAuto.TuGo(W.now)
local keepB = (ModQBang.State.pb == pb7b and ModQBang.State.lastSid == 888)
T("7 QB trong PB dang roi (leaveStuck / ht.thoat) khong xoa pb",
    keepA and keepB,
    "keepA=" .. tostring(keepA) .. " keepB=" .. tostring(keepB))

-- ===== 8. Q bang dang cho thu lai (thuLaiAt): khong lam gi =====
ResetAll()
Goto(0, "Lạc Dương", 233, 218, 320)
ModQBang.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local q8 = { function() end }
local exit8 = { scene = 295 }
ModQBang.State = {
    thuLaiAt = W.now,
    thuLaiN = 2,
    thuLaiWaitMs = 120000,
    q = q8,
    exit = exit8,
    gateAlt = 2,
    gateKetAt = W.now - 1000,
}
KL3DAuto.TuGo(W.now)
local st8 = ModQBang.State
T("8 QB dang cho thu lai (thuLaiAt) khong dung State",
    st8.q == q8 and st8.exit == exit8 and st8.gateAlt == 2 and st8.gateKetAt ~= nil
    and st8.thuLaiAt ~= nil and st8.thuLaiN == 2,
    "alt=" .. tostring(st8.gateAlt) .. " n=" .. tostring(st8.thuLaiN))

-- ===== 9. Su Mon: xoa hang doi va truong di kem trong State, KHONG goi Reset(), giu so vong trong ngay =====
ResetAll()
ModSuMon.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
if ModSuMon.Mem then
    ModSuMon.Mem.byChar = { NV1 = { day = "2026-12-31", rounds = 27, loaded = true } }
end
ModSuMon.State = {
    rounds = 27,
    curKey = "Q_DANG_GIU",
    q = { function() end },
    qi = 2,
    qAt = W.now + 1000,
    qWait = 4,
    qTag = "NHAN_Q",
    accepting = true,
    returning = true,
    retGoneAt = W.now,
    returnIdx = 1,
    stopReason = "tam",
}
cnt.smReset = 0
local r9 = KL3DAuto.TuGo(W.now)
local smDaily = (ModSuMon.Mem and ModSuMon.Mem.byChar and ModSuMon.Mem.byChar.NV1 and ModSuMon.Mem.byChar.NV1.rounds) or 0
T("9 TuGo Su Mon: xoa hang doi va truong di kem, khong goi Reset(), giu so vong trong ngay",
    r9 == "SM|OK"
    and cnt.smReset == 0
    and ModSuMon.State.rounds == 27 and smDaily == 27
    and ModSuMon.State.curKey == "Q_DANG_GIU"
    and ModSuMon.State.q == nil and ModSuMon.State.qi == nil and ModSuMon.State.qAt == nil
    and ModSuMon.State.qWait == nil and ModSuMon.State.qTag == nil
    and ModSuMon.State.accepting == nil and ModSuMon.State.returning == nil
    and ModSuMon.State.retGoneAt == nil and ModSuMon.State.returnIdx == nil and ModSuMon.State.stopReason == nil,
    "r9=" .. tostring(r9) .. " reset=" .. tostring(cnt.smReset) .. " rounds=" .. tostring(ModSuMon.State.rounds) .. " daily=" .. tostring(smDaily))

-- ===== 10. Ghep tuan tu: tat viec ket (QB) thi nhip sau chay viec ke (SM) =====
ResetAll()
KL3DAuto.Seq.on = true
KL3DAuto.Seq.order = { "QB", "SM" }
ModQBang.Config.Enabled = true
ModSuMon.Config.Enabled = true
Tick(500)
local st10a = KL3DAuto.Step(W.now)
local v10a = KL3DAuto.ViecDangChay()
-- Gia lap GUI bo tich viec dang ket (QB)
ModQBang.Config.Enabled = false
Tick(500)
local st10b = KL3DAuto.Step(W.now)
local v10b = KL3DAuto.ViecDangChay()
T("10 Ghep tuan tu: bo tich viec ket QB thi nhip sau chay SM",
    st10a == "QB_STUB" and v10a == "QB" and st10b == "SM_STUB" and v10b == "SM",
    "a=" .. tostring(st10a) .. "/" .. tostring(v10a) .. " b=" .. tostring(st10b) .. "/" .. tostring(v10b))

-- ===== 11 (R5). Q12: TuGo xoa q/pending/activeOp/clickAt, giu so vong va Q dang giu =====
ResetAll()
ModQ12.Config.Q1 = true
ModQ12.Config.Dem1 = 3
ModQ12.Config.Dem2 = 2
ModQ12.Config.Dem3 = 1
Tick(500)
KL3DAuto.Step(W.now)
local lastState11 = { Q1 = "DANG_LAM" }
local hetLuot11 = { Q2 = true }
ModQ12.State = {
    rounds = 3,
    q = { function() end },
    qi = 1,
    qAt = W.now + 500,
    qWait = 2,
    qTag = "NHAN_Q",
    pending = { qName = "Q1", op = "NHAN", at = W.now },
    activeOp = { qName = "Q1", op = "NHAN" },
    clickAt = W.now,
    lastState = lastState11,
    hetLuot = hetLuot11,
}
cnt.q12Reset = 0
local r11 = KL3DAuto.TuGo(W.now)
local st11 = ModQ12.State
T("11 TuGo Q12: xoa q/pending/activeOp/clickAt, giu so vong va Q dang giu",
    r11 == "Q12|OK"
    and cnt.q12Reset == 0
    and st11.q == nil and st11.qi == nil and st11.qAt == nil and st11.qWait == nil and st11.qTag == nil
    and st11.pending == nil and st11.activeOp == nil and st11.clickAt == nil
    and st11.rounds == 3 and st11.lastState == lastState11 and st11.hetLuot == hetLuot11
    and ModQ12.Config.Dem1 == 3 and ModQ12.Config.Dem2 == 2 and ModQ12.Config.Dem3 == 1,
    "r11=" .. tostring(r11) .. " q=" .. tostring(st11.q) .. " pend=" .. tostring(st11.pending) .. " op=" .. tostring(st11.activeOp))

-- ===== 12 (R3). ATAB xoa clickQ/npcWait*, giu abNews/instScene; CD khong hang doi chi lam buoc chung =====
ResetAll()
ModAcTacAcBa.Config.EnabledAcTac = true
Tick(500)
KL3DAuto.Step(W.now)
local abNews12 = { { sect = "Thiếu Lâm", at = W.now } }
ModAcTacAcBa.State = {
    clickQ = { { script = 1, opt = 1 } },
    clickQi = 1,
    clickQAt = W.now + 500,
    npcWaitUntil = W.now + 3000,
    npcWaitLog = true,
    abNews = abNews12,
    instScene = 77,
    instKind = "AT",
}
local r12a = KL3DAuto.TuGo(W.now)
local st12a = ModAcTacAcBa.State
local okAtab = (r12a == "ATAB|OK"
    and st12a.clickQ == nil and st12a.clickQi == nil and st12a.clickQAt == nil
    and st12a.npcWaitUntil == nil and st12a.npcWaitLog == nil
    and st12a.abNews == abNews12 and st12a.instScene == 77 and st12a.instKind == "AT")

ResetAll()
ModCheDuoc.Config.Enabled = true
Tick(500)
KL3DAuto.Step(W.now)
local prevDone = ModCheDuoc._st and ModCheDuoc._st.doneCount or 0
local prevWas = ModCheDuoc._st and ModCheDuoc._st.wasEnabled or false
if ModCheDuoc._st then
    ModCheDuoc._st.doneCount = 5
    ModCheDuoc._st.wasEnabled = true
end
cnt.stopMove = 0
local r12b = KL3DAuto.TuGo(W.now)
local okCd = (r12b == "CD|OK" and cnt.stopMove >= 1
    and (not ModCheDuoc._st or (ModCheDuoc._st.doneCount == 5 and ModCheDuoc._st.wasEnabled == true)))
if ModCheDuoc._st then
    ModCheDuoc._st.doneCount = prevDone
    ModCheDuoc._st.wasEnabled = prevWas
end
T("12 TuGo ATAB xoa clickQ/npcWait* giu abNews/instScene; CD chi lam buoc chung",
    okAtab and okCd,
    "atab=" .. tostring(okAtab) .. " cd=" .. tostring(okCd))

-- Khoi phuc ham goc
ModQBang.Step = origQBStep
ModSuMon.Step = origSMStep
ModSuMon.Reset = origSMReset
ModQ12.Step = origQ12Step
ModQ12.Reset = origQ12Reset
ModAcTacAcBa.Step = origATABStep
ModCheDuoc.Step = origCDStep
ModThuongNhan.ResetTam = origTNResetTam
KL3DUI.SetAutoTrain = origSetAutoTrain
KL3DUI.NpcClose = origNpcClose
GAutoAdapter.StopMove = origStopMove
GAutoAdapter.QuenKet = origQuenKet
KL3DUI.IsDead = origIsDead
KL3DUI.NmGate = origNmGate
if ModSuMon.Mem then ModSuMon.Mem.byChar = origSMMemByChar end

print("TONG dat " .. OKN .. " hong " .. BADN)
