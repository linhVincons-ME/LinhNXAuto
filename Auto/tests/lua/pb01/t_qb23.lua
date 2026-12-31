-- QB-23: Q bang khong ket o toa do cong thanh bang du phong (GoCity)
local QB = ModQBang
local C = QB.Config
local function G(s) return KL3DUI.ToGame(s) end

local S = {
    missions = {},
    moveTargets = {},
    moveHandler = nil,
    quenKetN = 0,
}

local origMoveTo = GAutoAdapter.MoveTo
local origQuenKet = GAutoAdapter.QuenKet
local origListNpcs = KL3D_ListNpcs
local origMemo = DataPool.GetPlayerMission_Memo
local origDisp = DataPool.GetPlayerMission_Display
local origVar = DataPool.GetPlayerMission_Variable

GAutoAdapter.MoveTo = function(x, y, sc, now, tol, npc)
    table.insert(S.moveTargets, { x = x, y = y, sc = sc, tol = tol })
    if S.moveHandler then
        return S.moveHandler(x, y, sc, now, tol, npc)
    end
    return origMoveTo(x, y, sc, now, tol, npc)
end

GAutoAdapter.QuenKet = function()
    S.quenKetN = S.quenKetN + 1
    if origQuenKet then return origQuenKet() end
end

KL3D_ListNpcs = function()
    local t = {}
    for _, n in ipairs(W.npcs) do
        table.insert(t, string.format("%d,%.1f,%.1f,%s;", n.sid, n.x, n.y, G(n.name)))
    end
    return table.concat(t)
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

local function Fresh()
    QB.Reset()
    C.Enabled = true
    C.DungPhu = false
    C.Chu = { XayDung = true }
    C.Order = { "XayDung" }
    S.missions = {}
    S.moveTargets = {}
    S.moveHandler = nil
    S.quenKetN = 0
    W.log = {}
    W.clicks = {}
    W.opts = {}
    W.open = false
    W.mobs = {}
    W.npcs = {}
    W.moves = {}
    W.speed = 4
    W.onTalk = nil
    W.onClick = nil
    KL3DUI._last = {}
    if origQuenKet then origQuenKet() end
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

-- ===== 1. VAO_THANH thanh cong -> st.gateAlt = 1, xoa st.gateKetAt =====
Fresh()
Goto(0, "Lạc Dương", 237, 236, 320)
QB.State.gateAlt = 2
QB.State.gateKetAt = W.now - 5000
QB.State.gateFail = 2
QB.State.gateScene = 0
QB.State.gateHome = 0
QB.State.gateCallAt = W.now
W.open = true
W.opts = { { t = 1, script = 805009, opt = 1, text = "Vào thành bang" } }
local r1 = Step(1000)
T("1 VAO_THANH thanh cong dat st.gateAlt = 1, xoa st.gateKetAt, gateFail = 0",
    string.find(r1, "VAO_THANH", 1, true) ~= nil
    and QB.State.gateAlt == 1
    and QB.State.gateKetAt == nil
    and QB.State.gateFail == 0,
    "r1=" .. tostring(r1) .. " alt=" .. tostring(QB.State.gateAlt) .. " ketAt=" .. tostring(QB.State.gateKetAt))

-- ===== 2a. Ca Ha Nhi: st.gateAlt = 2 san, map 0, (237,236) KET_HAN -> doi ve (140,95) va vao duoc thanh =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
W.speed = 30
QB.State.gateAlt = 2
W.npcs = { { sid = 2002, x = 140, y = 95, name = "Phạm Thuần Nhân" } }
W.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 805009, opt = 1, text = "Vào thành bang" } }
end
S.moveHandler = function(x, y, sc, now, tol, npc)
    if x == 237 and y == 236 then return false, "KET_HAN" end
    return origMoveTo(x, y, sc, now, tol, npc)
end
local r2a_1 = Step(1000)
local qk2a = S.quenKetN
local altAfterKet = QB.State.gateAlt
local failAfterKet = QB.State.gateFail
local r2a_end = ""
local sawKetHanOut = string.find(r2a_1, "GATE_DI_KET_HAN", 1, true) ~= nil
local went140 = false
for _ = 1, 20 do
    r2a_end = Step(1000)
    if string.find(r2a_end, "GATE_DI_KET_HAN", 1, true) then sawKetHanOut = true end
    local lm = LastMove()
    if lm and lm.x == 140 and lm.y == 95 then went140 = true end
    if string.find(r2a_end, "VAO_THANH", 1, true) then break end
end
T("2a Ca Ha Nhi: gateAlt=2, (237,236) KET_HAN -> QuenKet, doi (140,95), khong GATE_DI_KET_HAN, vao thanh",
    string.find(r2a_1, "GATE_DOI_TOA_DO", 1, true) ~= nil
    and not sawKetHanOut
    and qk2a >= 1
    and altAfterKet == 1
    and failAfterKet == 1
    and LogHas("(237,236)") and LogHas("(140,95)")
    and went140
    and string.find(r2a_end, "VAO_THANH", 1, true) ~= nil
    and QB.State.gateAlt == 1,
    "r1=" .. tostring(r2a_1) .. " end=" .. tostring(r2a_end) .. " qk=" .. tostring(qk2a))

-- ===== 2b. MoveTo tra KET_HAN (va KET_CUNG o toa do 2) 4 lan: lan 1-3 doi toa do 1<->2, lan 4 KHONG_VAO_DUOC_THANH_BANG -> ChoThuLai, gateAlt=1 =====
Fresh()
Goto(0, "Lạc Dương", 100, 100, 320)
local n2b = 0
S.moveHandler = function()
    n2b = n2b + 1
    if n2b == 2 then return false, "KET_CUNG" end
    return false, "KET_HAN"
end
local r2b_1 = Step(1000)
local a2b_1 = QB.State.gateAlt
local r2b_2 = Step(1000)
local a2b_2 = QB.State.gateAlt
local r2b_3 = Step(1000)
local a2b_3 = QB.State.gateAlt
local r2b_4 = Step(1000)
T("2b MoveTo KET_HAN / KET_CUNG(alt 2) 4 lan: 1-3 GATE_DOI_TOA_DO (1<->2), lan 4 ChoThuLai + gateFail=0 + gateAlt=1",
    string.find(r2b_1, "GATE_DOI_TOA_DO", 1, true) ~= nil and a2b_1 == 2
    and string.find(r2b_2, "GATE_DOI_TOA_DO", 1, true) ~= nil and a2b_2 == 1
    and string.find(r2b_3, "GATE_DOI_TOA_DO", 1, true) ~= nil and a2b_3 == 2
    and r2b_4 == "QB_CHO_THU_LAI_1_60s"
    and QB.State.gateFail == 0
    and QB.State.gateAlt == 1
    and S.quenKetN >= 4,
    "r4=" .. tostring(r2b_4) .. " alt=" .. tostring(QB.State.gateAlt) .. " fail=" .. tostring(QB.State.gateFail))

-- ===== 2c. MoveTo KET_CUNG o toa do 1 -> giu GATE_DI_KET_CUNG, Step goi ChoThuLai ngay =====
Fresh()
Goto(0, "Lạc Dương", 100, 100, 320)
S.moveHandler = function() return false, "KET_CUNG" end
local r2c = Step(1000)
T("2c MoveTo KET_CUNG o toa do 1 giu ChoThuLai ngay, khong doi sang toa do 2",
    r2c == "QB_CHO_THU_LAI_1_60s"
    and QB.State.gateAlt == 1
    and (QB.State.gateFail or 0) == 0,
    "r2c=" .. tostring(r2c) .. " alt=" .. tostring(QB.State.gateAlt) .. " fail=" .. tostring(QB.State.gateFail))

-- ===== 3a. Dang dung toa do 2 di qua 60s chua toi -> ve toa do 1 =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
QB.State.gateAlt = 2
S.moveHandler = function(x, y, sc, now, tol, npc)
    if x == 237 and y == 236 then return true, "MOVING" end
    return origMoveTo(x, y, sc, now, tol, npc)
end
for _ = 1, 59 do Step(1000) end
local alt58 = QB.State.gateAlt
local r3a_60 = Step(2000)
local alt60 = QB.State.gateAlt
local ketAt60 = QB.State.gateKetAt
S.moveTargets = {}
Step(1000)
local lm3a = LastMove()
T("3a Toa do 2 di qua 60s chua toi -> ve toa do 1 (140,95)",
    alt58 == 2
    and string.find(r3a_60, "GATE_DOI_TOA_DO", 1, true) ~= nil
    and alt60 == 1
    and ketAt60 == nil
    and S.quenKetN >= 1
    and lm3a and lm3a.x == 140 and lm3a.y == 95,
    "alt58=" .. tostring(alt58) .. " r60=" .. tostring(r3a_60) .. " alt60=" .. tostring(alt60))

-- ===== 3b. Hon 30s khong goi GoCity -> dat lai moc gio gateKetAt =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
QB.State.gateAlt = 2
S.moveHandler = function() return true, "MOVING" end
Step(1000)
Step(10000)
Step(10000)
Step(45000) -- nghi 45s (> 30s) -> dat lai moc gio
local altAfterPause = QB.State.gateAlt
Step(15000)
Step(15000) -- moi 30s sau khi goi lai -> van alt 2
local alt30After = QB.State.gateAlt
Step(15000)
Step(15000) -- du 60s sau khi goi lai -> ve alt 1
T("3b Hon 30s khong goi GoCity dat lai moc gio, du 60s moi ve toa do 1",
    altAfterPause == 2 and alt30After == 2 and QB.State.gateAlt == 1,
    "pause=" .. tostring(altAfterPause) .. " after30=" .. tostring(alt30After) .. " end=" .. tostring(QB.State.gateAlt))

-- ===== 3c. Doi scene (cung thanh) -> dat lai moc gio gateKetAt =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
QB.State.gateAlt = 2
S.moveHandler = function() return true, "MOVING" end
Step(1000)
for _ = 1, 4 do Step(10000) end -- 40s
Goto(3, "Tung Sơn", 50, 50, 320)
Step(1000) -- doi scene -> xoa gateKetAt
Goto(0, "Lạc Dương", 233, 218, 320)
Step(1000) -- moc gio bat dau lai tu day
for _ = 1, 3 do Step(10000) end -- 30s sau khi quay lai map 0
local alt3c_mid = QB.State.gateAlt
for _ = 1, 3 do Step(10000) end -- du 60s -> ve alt 1
T("3c Doi scene dat lai moc gio gateKetAt",
    alt3c_mid == 2 and QB.State.gateAlt == 1,
    "mid=" .. tostring(alt3c_mid) .. " end=" .. tostring(QB.State.gateAlt))

-- ===== 4. Doi sang thanh khac (scene thanh doi) -> bat dau lai tu toa do 1 =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
QB.State.gateAlt = 2
S.moveHandler = function() return true, "MOVING" end
Step(1000) -- st.gateHome = 0, st.gateAlt = 2
Goto(1, "Tô Châu", 100, 100, 320)
S.moveTargets = {}
Step(1000)
local lm4 = LastMove()
T("4 Doi sang thanh khac (0 -> 1) bat dau lai tu toa do 1 (224,184)",
    QB.State.gateAlt == 1
    and QB.State.gateKetAt == nil
    and lm4 and lm4.x == 224 and lm4.y == 184,
    "alt=" .. tostring(QB.State.gateAlt) .. " lm=" .. tostring(lm4 and lm4.x) .. "," .. tostring(lm4 and lm4.y))

-- ===== 5. Nap lai Lua khi dang ket san o toa do 2 (state cu khong co moc gio) -> muc 3 dua ve 1 trong 60s =====
Fresh()
Goto(0, "Lạc Dương", 233, 218, 320)
W.speed = 30
QB.State.gateAlt = 2
QB.State.gateKetAt = nil
QB.State.gateCallAt = nil
QB.State.gateHome = nil
QB.State.gateScene = nil
W.npcs = { { sid = 2005, x = 140, y = 95, name = "Phạm Thuần Nhân" } }
W.onTalk = function()
    W.open = true
    W.opts = { { t = 1, script = 805009, opt = 1, text = "Vào thành bang" } }
end
S.moveHandler = function(x, y, sc, now, tol, npc)
    if x == 237 and y == 236 then return true, "MOVING" end
    return origMoveTo(x, y, sc, now, tol, npc)
end
Step(1000)
local altReloadFirst = QB.State.gateAlt
local ketAtInit = QB.State.gateKetAt
local switchedAt = nil
for i = 1, 60 do
    Step(1000)
    if QB.State.gateAlt == 1 then switchedAt = i break end
end
local r5_end = ""
for _ = 1, 20 do
    r5_end = Step(1000)
    if string.find(r5_end, "VAO_THANH", 1, true) then break end
end
T("5 Nap lai Lua dang ket o gateAlt=2 (khong moc gio) -> trong 60s ve (140,95) va vao duoc thanh",
    altReloadFirst == 2
    and ketAtInit ~= nil
    and switchedAt ~= nil and switchedAt <= 60
    and string.find(r5_end, "VAO_THANH", 1, true) ~= nil
    and QB.State.gateAlt == 1,
    "first=" .. tostring(altReloadFirst) .. " sw=" .. tostring(switchedAt) .. " end=" .. tostring(r5_end))

-- Khoi phuc ham goc
GAutoAdapter.MoveTo = origMoveTo
GAutoAdapter.QuenKet = origQuenKet
KL3D_ListNpcs = origListNpcs
DataPool.GetPlayerMission_Memo = origMemo
DataPool.GetPlayerMission_Display = origDisp
DataPool.GetPlayerMission_Variable = origVar

print("TONG dat " .. OKN .. " hong " .. BADN)
