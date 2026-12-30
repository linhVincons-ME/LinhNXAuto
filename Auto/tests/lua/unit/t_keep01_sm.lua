-- Test KEEP-01 Su Mon: ChoThuLai, HET_LUOT_NGAY 2 lan, dem vong, Huy tat, KHONG_RO_MAP 5 lan, cong pho ban 60s/180s.
-- Nap cung cach voi t_su_mon_evt.lua; chi goi ham cong khai (ModSuMon.Step, ModSuMon.ChoThuLai), gia o muc ham game.
local SM = ModSuMon
local C = SM.Config
local T0 = 20000000
local S
local logs = {}
local logLois = {}
local fileWrites = {}
local savedFiles = {}
local nowSec = 1000
local curDate = "20261230"

GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
GAutoAdapter.LogLoi = function(tag, msg) table.insert(logLois, { tag = tostring(tag), msg = tostring(msg) }) end
GAutoAdapter.Ride = function() return "OK" end

local origMoveTo = GAutoAdapter.MoveTo
GAutoAdapter.MoveTo = function(x, y, sc, nowMs, tol, npc)
  if S and S.moveRes ~= nil then
    return false, S.moveRes
  end
  return true, "ARRIVED"
end
GAutoAdapter.GoToMap = function() return true, "ARRIVED" end

os.time = function() return nowSec end
os.date = function() return curDate end
KL3DUI.DumpDir = "mem_sm"
io = {
  open = function(path, mode)
    if mode == "w" then
      local buf = {}
      return {
        write = function(_, s) table.insert(buf, tostring(s)) end,
        close = function()
          local txt = table.concat(buf)
          savedFiles[path] = txt
          table.insert(fileWrites, { path = path, text = txt })
        end,
      }
    elseif mode == "r" then
      local txt = savedFiles[path]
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

local origGetData = Player.GetData
function Player:GetData(k)
  if k == "MEMPAI" then return S.mempai end
  if k == "LEVEL" then return 90 end
  if k == "MONEY" then return S.money end
  if k == "MONEY_JZ" then return 0 end
  return origGetData(self, k)
end
function Player:GetName() return S.charName or "TestKeep01" end

KL3D_FindNpc = function(nm, x, y, r)
  local qx, qy, qr = tonumber(x) or 0, tonumber(y) or 0, tonumber(r) or 10
  local qn = KL3DUI.GL(nm or "")
  local best, bd = nil, qr + 0.001
  for _, n in ipairs(S.npcs) do
    if qn == "" or string.find(KL3DUI.GL(n.name), qn, 1, true) then
      local d = KL3DUI.Dist(qx, qy, n.x, n.y)
      if d < bd then best, bd = n, d end
    end
  end
  if not best then return "" end
  return tostring(best.sid) .. "|" .. tostring(best.x) .. "|" .. tostring(best.y) .. "|" .. best.name
end

function GetNPCEventList_Num() return table.getn(S.dlgItems) end
function GetNPCEventList_Item(i)
  local it = S.dlgItems[(tonumber(i) or 0) + 1]
  if not it then return nil end
  return it.kind, it.t, it.script, it.opt, it.text
end
Quest_Env = {
  this = {
    IsVisible = function() return S.dlgOpen end,
    Hide = function() S.dlgOpen = false end,
  },
}
function Player:TalkToNpc(sid)
  S.talks = S.talks + 1
  S.dlgOpen = true
  S.dlgItems = S.openItems()
  return true
end
function QuestFrameOptionClicked(i, scriptId, optVal)
  table.insert(S.clicks, { i = i, script = scriptId, opt = optVal })
  if S.onClick then S.onClick(i, scriptId, optVal) end
end
function QuestFrameAcceptClicked()
  if S.onAccept then S.onAccept() end
end
function QuestFrameMissionContinue() end
function QuestFrameMissionComplete()
  if S.onComplete then S.onComplete() end
end
function GetCurrentSceneName() return VN(S.sceneName or "Thiếu Lâm Tự") end
function GetCurrentSceneNameById(sc)
  if sc == 9 then return VN("Thiếu Lâm Tự") end
  return ""
end
function KL3D_ActionState() return S.actState or 0 end
function GetMountID() return S.mountId or -1 end

function DataPool:GetPlayerMission_Memo(i)
  if S.missionErr then error("sim_mission_read_error") end
  local m = S.missions[i + 1]
  if not m then return nil end
  return m.name, m.memo
end
function DataPool:GetPlayerMission_Display(i, col)
  local m = S.missions[i + 1]
  if not m then return -1 end
  if col == 7 then return m.id end
  return 0
end
function DataPool:GetPlayerMission_Variable(i, col)
  local m = S.missions[i + 1]
  if not m then return 0 end
  if col == 0 then return m.v0 or 0 end
  if col == 1 then return m.v1 or 0 end
  if col == 2 then return m.v2 or 0 end
  if col == 5 then return m.v5 or 0 end
  if col == 6 then return m.v6 or 0 end
  if col == 7 then return m.v7 or 0 end
  return 0
end

local origFightStep = KL3DUI.FightStep
KL3DUI.FightStep = function(useR, r, map, x, y, nowMs)
  S.fightCalls = (S.fightCalls or 0) + 1
  __KL3D_OUT = "TRAIN"
end

KL3DUI._fnCache = {}
KL3DUI._fnMiss = {}

local function DefaultOpenItems()
  return {
    { kind = "text", t = 0, script = -1, opt = -1, text = VN("Ngươi tìm ta có việc gì?") },
    { kind = "id", t = 6, script = 229000, opt = 10, text = VN("Nhiệm vụ Sư Môn") },
  }
end

local function Moi(o)
  T0 = T0 + 10000000
  nowSec = nowSec + 100
  curDate = "20261230"
  logs = {}
  logLois = {}
  fileWrites = {}
  savedFiles = {}
  G.sc, G.x, G.y = 9, 96, 82
  G.bag = {}
  G.mobs = ""
  G.calls = {}
  KL3DUI._last = {}
  KL3DUI._lastSysMsg = { text = "", at = 0, seq = 0 }
  KL3DUI._sysMsgSeq = 0
  KL3D_DlgOptionInfo = nil
  KL3D_EventSend = nil
  GAutoAdapter.LuiCong = nil
  S = {
    charName = "Keep01_" .. tostring(T0),
    mempai = 0,
    money = 50000,
    moveRes = nil,
    sceneName = "Thiếu Lâm Tự",
    actState = 0,
    mountId = -1,
    missionErr = false,
    openItems = DefaultOpenItems,
    dlgOpen = false,
    dlgItems = {},
    missions = {},
    clicks = {},
    talks = 0,
    fightCalls = 0,
    onClick = nil,
    onAccept = nil,
    onComplete = nil,
    npcs = { { sid = 801, x = 96, y = 82, name = VN("Tuệ Phương") } },
  }
  for k, v in pairs(o or {}) do S[k] = v end
  SM.Mem = {}
  SM.Reset()
  C.Enabled = true
  C.SoVong = 60
  C.Huy = true
  C.TuMua = true
  C.TienToiThieu = 10000
end

local function Buoc(dt)
  T0 = T0 + (dt or 1000)
  return SM.Step(T0)
end

local function Chay(totalMs, stepMs)
  local rem = tonumber(totalMs) or 0
  local stp = tonumber(stepMs) or 5000
  local last = nil
  while rem > 0 do
    local d = rem > stp and stp or rem
    last = Buoc(d)
    rem = rem - d
  end
  return last
end

local function HasSub(s, sub)
  return string.find(tostring(s or ""), sub, 1, true) ~= nil
end

local function Kq(b) return b and 1 or 0 end

local function LogHas(sub)
  local g = VN(sub)
  for _, l in ipairs(logs) do
    if HasSub(l, g) or HasSub(l, sub) then return true end
  end
  return false
end

local function LoiHas(tag, sub)
  for _, e in ipairs(logLois) do
    if e.tag == tag and (sub == nil or HasSub(e.msg, sub)) then return true end
  end
  return false
end

-- ============================================================================
-- 1. KET_CUNG + bac thoi gian 60 / 120 / 300 + goi lai ChoThuLai khong tang n
-- ============================================================================
Moi({ moveRes = "KET_CUNG" })
G.x, G.y = 50, 50 -- xa NPC de phai di
local r1 = Buoc()
EQ("K01-01 KET_CUNG khong ra SM_DUNG_", Kq(not HasSub(r1, "SM_DUNG_")), 1)
EQ("K01-01 KET_CUNG ra SM_CHO_THU_LAI_1_60s", r1, "SM_CHO_THU_LAI_1_60s")
EQ("K01-01 ghi LogLoi SM_THU_LAI", Kq(LoiHas("SM_THU_LAI", "KET_CUNG")), 1)

-- Goi lai ChoThuLai khi dang cho khong tang n
local r1b = SM.ChoThuLai("KET_CUNG", T0 + 5000)
EQ("K01-02 goi lai ChoThuLai khi dang cho giu n=1", r1b, "SM_CHO_THU_LAI_1_55s")
-- Trong luc cho Step tra chuoi cho va khong thao tac
local r1c = Chay(10000, 5000)
EQ("K01-02 trong luc cho Step tra SM_CHO_THU_LAI_1_50s", r1c, "SM_CHO_THU_LAI_1_50s")

-- Het 60s -> lan 2 -> 120s
local r2 = Chay(50000, 5000)
EQ("K01-03 lan 2 cho 120s", r2, "SM_CHO_THU_LAI_2_120s")
-- Het 120s -> lan 3 -> 300s
local r3 = Chay(120000, 5000)
EQ("K01-04 lan 3 cho 300s", r3, "SM_CHO_THU_LAI_3_300s")
-- Het 300s -> lan 4 -> van 300s
local r4 = Chay(300000, 5000)
EQ("K01-05 lan 4 van 300s", r4, "SM_CHO_THU_LAI_4_300s")

-- Thanh cong nhan Q -> n ve 0 (lan ket ke tiep lai bat dau tu 1_60s)
S.moveRes = nil
G.x, G.y = 96, 82
S.onAccept = function()
  S.missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Đánh #{_INFOAIM10,10,9,Quái}"), v0 = 0, v1 = 9 } }
end
Chay(300000, 5000) -- het cho -> mo hop thoai
Buoc(1000)   -- bam dong Q + queue
for _ = 1, 5 do Buoc(1200) end -- chay het queue -> accepting -> thay Q -> retryN = 0
S.missions = {}
S.moveRes = "KET_CUNG"
G.x, G.y = 50, 50
local rAfterOk = Buoc(1000)
EQ("K01-06 nhan duoc Q thi n ve 0", rAfterOk, "SM_CHO_THU_LAI_1_60s")

-- ============================================================================
-- 2. KHONG_THAY_DONG_Q / KHONG_NHAN_DUOC / KHONG_THAY_DONG_TRA / TRA_Q_KHONG_XONG
-- ============================================================================
-- KHONG_THAY_DONG_Q
Moi({
  openItems = function()
    return { { kind = "text", t = 0, script = -1, opt = -1, text = VN("Chào ngươi") } }
  end,
})
local rNoOpt = ""
for _ = 1, 20 do
  rNoOpt = Buoc(3000)
  if HasSub(rNoOpt, "SM_CHO_THU_LAI_") or HasSub(rNoOpt, "SM_DUNG_") then break end
end
EQ("K01-07 KHONG_THAY_DONG_Q -> ChoThuLai", rNoOpt, "SM_CHO_THU_LAI_1_60s")
EQ("K01-07 LogLoi KHONG_THAY_DONG_Q", Kq(LoiHas("SM_THU_LAI", "KHONG_THAY_DONG_Q")), 1)

-- KHONG_NHAN_DUOC (bam nhan 5 lan nhung so Q khong co Q)
Moi()
local rNoAcc = ""
for _ = 1, 80 do
  rNoAcc = Buoc(1500)
  if HasSub(rNoAcc, "SM_CHO_THU_LAI_") or HasSub(rNoAcc, "SM_DUNG_") then break end
end
EQ("K01-08 KHONG_NHAN_DUOC -> ChoThuLai", rNoAcc, "SM_CHO_THU_LAI_1_60s")
EQ("K01-08 LogLoi KHONG_NHAN_DUOC", Kq(LoiHas("SM_THU_LAI", "KHONG_NHAN_DUOC")), 1)

-- KHONG_THAY_DONG_TRA
Moi({
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Xong"), v0 = 1, v1 = 2 } },
  openItems = function()
    return { { kind = "text", t = 0, script = -1, opt = -1, text = VN("Chào ngươi") } }
  end,
})
local rNoRet = ""
for _ = 1, 20 do
  rNoRet = Buoc(3000)
  if HasSub(rNoRet, "SM_CHO_THU_LAI_") or HasSub(rNoRet, "SM_DUNG_") then break end
end
EQ("K01-09 KHONG_THAY_DONG_TRA -> ChoThuLai", rNoRet, "SM_CHO_THU_LAI_1_60s")
EQ("K01-09 LogLoi KHONG_THAY_DONG_TRA", Kq(LoiHas("SM_THU_LAI", "KHONG_THAY_DONG_TRA")), 1)

-- TRA_Q_KHONG_XONG (tra 5 lan nhung Q van con trong so)
Moi({
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Xong"), v0 = 1, v1 = 2 } },
})
local rRetFail = ""
for _ = 1, 100 do
  rRetFail = Buoc(1500)
  if HasSub(rRetFail, "SM_CHO_THU_LAI_") or HasSub(rRetFail, "SM_DUNG_") then break end
end
EQ("K01-10 TRA_Q_KHONG_XONG -> ChoThuLai", rRetFail, "SM_CHO_THU_LAI_1_60s")
EQ("K01-10 LogLoi TRA_Q_KHONG_XONG", Kq(LoiHas("SM_THU_LAI", "TRA_Q_KHONG_XONG")), 1)

-- ============================================================================
-- 3. KET_PHO_BAN / FB_KHONG_RA / FB_KHONG_VE_MAP_PHAI + danh quai khi dang cho
-- ============================================================================
-- KET_PHO_BAN
Moi({ sceneName = "Pho Ban La" })
G.sc = 999
SM.State.lastFbScene = 999
SM.State.lastFbScript = 220901
Buoc(1000) -- dat fbOutWaitAt
local rKetFb = Buoc(21000)
EQ("K01-11 KET_PHO_BAN -> ChoThuLai", rKetFb, "SM_CHO_THU_LAI_1_60s")
EQ("K01-11 LogLoi KET_PHO_BAN", Kq(LoiHas("SM_THU_LAI", "KET_PHO_BAN")), 1)
-- Trong luc cho KET_PHO_BAN co quai con song gan minh -> goi FightStep (qua Q.WanderFight) nhung van tra SM_CHO_THU_LAI_
G.mobs = "501,96.0,82.0,100,0," .. VN("Hộ Pháp") .. ";"
local rKetFbFight = Buoc(2000)
EQ("K01-12 KET_PHO_BAN dang cho co quai thi danh", Kq(S.fightCalls >= 1 and HasSub(rKetFbFight, "SM_CHO_THU_LAI_1_")), 1)

-- FB_KHONG_RA (trong WorkFuBen: fbAbandonWait >= 20s, khong co Q pho ban phu)
Moi({
  sceneName = "Pho Ban La",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 1, v1 = 4 } },
})
G.sc = 999
SM.State.curKey = "229000|" .. VN("Phó bản")
SM.State.qState = { fbIn = 999, fbScript = 220901 }
Buoc(1000) -- TryExitFbPortal nil -> fbAbandonNoQuest = true, fbAbandonWait = T0
local rFbRa = Buoc(21000)
EQ("K01-13 FB_KHONG_RA -> ChoThuLai", rFbRa, "SM_CHO_THU_LAI_1_60s")
EQ("K01-13 LogLoi FB_KHONG_RA", Kq(LoiHas("SM_THU_LAI", "FB_KHONG_RA")), 1)

-- FB_KHONG_VE_MAP_PHAI (co fbAbandonWait nhung khong phai fbAbandonNoQuest, Q chua done)
Moi({
  sceneName = "Pho Ban La",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 0, v1 = 4 } },
})
G.sc = 999
SM.State.curKey = "229000|" .. VN("Phó bản")
SM.State.qState = { fbAbandonWait = T0, fbScript = 220901 }
local rFbVe = Buoc(21000)
EQ("K01-14 FB_KHONG_VE_MAP_PHAI -> ChoThuLai", rFbVe, "SM_CHO_THU_LAI_1_60s")
EQ("K01-14 LogLoi FB_KHONG_VE_MAP_PHAI", Kq(LoiHas("SM_THU_LAI", "FB_KHONG_VE_MAP_PHAI")), 1)

-- ============================================================================
-- 4. "60 lan": lan 1 khong dung & khong ghi file; lan 2 dung & ghi 60
-- ============================================================================
Moi({
  openItems = function()
    return {
      { kind = "text", t = 0, script = -1, opt = -1, text = VN("Hôm nay ngươi đã hoàn thành 60 lần nhiệm vụ Sư Môn.") },
    }
  end,
})
Buoc(1000) -- TalkToNpc mo hop thoai
local writesBefore = table.getn(fileWrites)
local r60_1 = Buoc(1000) -- CheckRefusal lan 1
EQ("K01-15 60 lan lan 1 khong dung, tra SM_CHO_", Kq(string.sub(r60_1, 1, 7) == "SM_CHO_" and not HasSub(r60_1, "SM_DUNG_")), 1)
EQ("K01-15 60 lan lan 1 khong ghi file", table.getn(fileWrites), writesBefore)
EQ("K01-15 60 lan lan 1 khong doi rounds", SM.State.rounds, 0)
-- Trong 60s van dang cho
local r60_mid = Chay(30000, 5000)
EQ("K01-16 trong 60s van SM_CHO_", Kq(string.sub(r60_mid, 1, 7) == "SM_CHO_"), 1)
-- Sau 60s: noi NPC lai -> thay 60 lan lan 2 -> dung va ghi 60
Chay(30000, 5000) -- het 60s -> TalkToNpc mo hop thoai lai
local r60_2 = Buoc(1000) -- CheckRefusal lan 2
EQ("K01-17 60 lan lan 2 dung HET_LUOT_NGAY", r60_2, "SM_DUNG_HET_LUOT_NGAY")
local lastWrite = fileWrites[table.getn(fileWrites)]
EQ("K01-17 60 lan lan 2 ghi rounds=60 ra file", Kq(lastWrite ~= nil and HasSub(lastWrite.text, "rounds=60")), 1)

-- ============================================================================
-- 5. Tin he thong cu truoc lan bam khong tinh; tin moi sau lan bam tinh
-- ============================================================================
Moi()
-- Tin cu truoc khi bam nhan
KL3DUI._lastSysMsg = { seq = 1, text = VN("Hôm nay đã hoàn thành 60 lần"), at = nowSec - 2 }
KL3DUI._sysMsgSeq = 1
Buoc(1000) -- mo hop
Buoc(1000) -- bam dong Q (ghi moc) + queue
local rOldSys = ""
for _ = 1, 8 do
  rOldSys = Buoc(1200)
  if HasSub(rOldSys, "HET_LUOT") or HasSub(rOldSys, "SM_DUNG_") then break end
end
EQ("K01-18 tin he thong cu truoc lan bam khong tinh HET_LUOT", Kq(not HasSub(rOldSys, "HET_LUOT") and not HasSub(rOldSys, "SM_DUNG_")), 1)

-- Tin he thong MOI sau lan bam nhan -> tinh la lan 1 (cho 60s, khong dung ngay)
Moi()
S.onClick = function()
  KL3DUI._sysMsgSeq = (KL3DUI._sysMsgSeq or 0) + 1
  KL3DUI._lastSysMsg = { seq = KL3DUI._sysMsgSeq, text = VN("Hôm nay đã hoàn thành 60 lần"), at = nowSec }
end
Buoc(1000) -- mo hop
Buoc(1000) -- bam dong Q -> onClick tao tin he thong moi
local rNewSys = ""
for _ = 1, 6 do
  rNewSys = Buoc(1200)
  if HasSub(rNewSys, "HET_LUOT") then break end
end
EQ("K01-19 tin he thong moi sau lan bam -> cho xac nhan lan 1", Kq(string.sub(rNewSys, 1, 7) == "SM_CHO_" and HasSub(rNewSys, "HET_LUOT")), 1)

-- ============================================================================
-- 6. DU_VONG van dung
-- ============================================================================
Moi()
C.SoVong = 2
-- Mo phong da lam 2 vong bang file ngay hom nay
local pDu = "mem_sm/kl3d_sm_" .. S.charName .. ".txt"
savedFiles[pDu] = "date=20261230" .. string.char(10) .. "rounds=2" .. string.char(10)
local rDu = Buoc(1000)
EQ("K01-20 DU_VONG van dung", rDu, "SM_DUNG_DU_VONG")

-- ============================================================================
-- 7. Dem vong: doc loi 1 nhip khong cong vong, vang that (>= 2 lan cach >= 1s) cong dung 1
-- ============================================================================
Moi({
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Xong"), v0 = 1, v1 = 2 } },
})
-- Cho di qua ReturnQuest den khi st.returning = true
Buoc(1000) -- mo hop
Buoc(1000) -- bam dong tra + queue
for _ = 1, 6 do Buoc(1200) end -- het queue -> st.returning = true
EQ("K01-21 da vao trang thai returning", Kq(SM.State.returning == true), 1)
-- Nhip doc loi -> KHONG cong vong
S.missionErr = true
local rErrRead = Buoc(500)
EQ("K01-22 doc loi 1 nhip khong cong vong", SM.State.rounds, 0)
EQ("K01-22 doc loi tra SM_TRA_CHO", rErrRead, "SM_TRA_CHO")
-- Phuc hoi doc, Q van con -> khong cong vong
S.missionErr = false
Buoc(500)
EQ("K01-23 Q van con khong cong vong", SM.State.rounds, 0)
-- Q vang that: lan doc sach 1 -> chua cong
S.missions = {}
Buoc(500)
EQ("K01-24 vang lan 1 chua cong vong", SM.State.rounds, 0)
-- Chua du 1s -> chua cong
Buoc(600)
EQ("K01-25 vang chua du 1s chua cong vong", SM.State.rounds, 0)
-- Du >= 1s (lan doc sach 2) -> cong dung 1
Buoc(500)
EQ("K01-26 vang that >= 1s cong dung 1 vong", SM.State.rounds, 1)

-- ============================================================================
-- 8. Huy tat (C.Huy = false): TIM_VAT_THIEU_TIEN dung; DUNG_VP_HUT cho 300s + log
-- ============================================================================
Moi({
  money = 500,
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Tìm #YThuốc#W có thể mua tại #{_INFOAIM10,10,9,Shop}"), v0 = 0, v1 = 1, v5 = 30001001 } },
})
C.Huy = false
C.TienToiThieu = 10000
local rThieuTien = Buoc(1000)
EQ("K01-27 Huy tat + TIM_VAT_THIEU_TIEN van dung", rThieuTien, "SM_DUNG_TIM_VAT_THIEU_TIEN")

-- DUNG_VP_HUT voi Huy tat -> cho 300s ngay, log co id/pos/ngua/act, het cho lam lai Q
Moi({
  actState = 3,
  mountId = 1,
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Dùng vật phẩm tại vùng"), v0 = 0, v1 = 3, v2 = 1 } },
})
C.Huy = false
G.sc, G.x, G.y = 9, 96, 75 -- trong vung 1 Thieu Lam {84,64,108,86}
Item(0, 501, 40002124, "Linh Đan", 99)
local rVpHut = ""
for _ = 1, 20 do
  rVpHut = Buoc(4500)
  if HasSub(rVpHut, "SM_CHO_THU_LAI_") or HasSub(rVpHut, "SM_DUNG_") then break end
end
EQ("K01-28 Huy tat + DUNG_VP_HUT cho 300s ngay", rVpHut, "SM_CHO_THU_LAI_1_300s")
EQ("K01-28 DUNG_VP_HUT log co id/pos/ngua/act", Kq(LogHas("DUNG_VP_HUT") and LogHas("id=40002124") and LogHas("act=3")), 1)
-- Het 300s lam lai tu dau (khong dung, useTries ve 0 -> SM_SU_DUNG_VP)
local rVpAgain = Chay(300000, 5000)
EQ("K01-29 het 300s lam lai Q loai 3", rVpAgain, "SM_SU_DUNG_VP")

-- ============================================================================
-- 9. KHONG_RO_MAP: 5 lan moi dung; doc duoc phai thi xoa dem
-- ============================================================================
Moi({ mempai = -1 })
local rWaitPhai = Buoc(8000)
EQ("K01-30 KHONG_RO_MAP < 10s cho doc phai", rWaitPhai, "SM_CHO_DOC_PHAI")
-- Lan 1 (>= 10s) -> ChoThuLai 60s
local rKm1 = Chay(10000, 5000)
EQ("K01-31 KHONG_RO_MAP lan 1 cho 60s", rKm1, "SM_CHO_THU_LAI_1_60s")
-- Lan 2
Chay(60000, 5000) -- het cho -> SM_CHO_DOC_PHAI
local rKm2 = Chay(10000, 5000)
EQ("K01-32 KHONG_RO_MAP lan 2 cho 120s", rKm2, "SM_CHO_THU_LAI_2_120s")
-- Lan 3
Chay(120000, 5000)
local rKm3 = Chay(10000, 5000)
EQ("K01-33 KHONG_RO_MAP lan 3 cho 300s", rKm3, "SM_CHO_THU_LAI_3_300s")
-- Lan 4
Chay(300000, 5000)
local rKm4 = Chay(10000, 5000)
EQ("K01-34 KHONG_RO_MAP lan 4 cho 300s", rKm4, "SM_CHO_THU_LAI_4_300s")
-- Lan 5 -> DUNG
Chay(300000, 5000)
local rKm5 = Chay(10000, 5000)
EQ("K01-35 KHONG_RO_MAP lan 5 moi dung", rKm5, "SM_DUNG_KHONG_RO_MAP")

-- Doc duoc phai giua chung thi xoa dem (khong dung o lan loi thu 5 cong don)
Moi({ mempai = -1 })
Buoc(1000) Chay(10000, 5000) -- lan 1 -> cho 60s
Chay(60000, 5000) Chay(10000, 5000) -- lan 2 -> cho 120s
S.mempai = 0
Chay(120000, 5000) -- het cho, doc duoc phai -> xoa khongRoMapTries
S.mempai = -1
Buoc(1000)
local rKmReset = Chay(10000, 5000) -- bat dau lai tu lan 1, khong dung
EQ("K01-35b doc duoc phai thi xoa dem KHONG_RO_MAP", Kq(not HasSub(rKmReset, "SM_DUNG_") and HasSub(rKmReset, "SM_CHO_THU_LAI_")), 1)

-- ============================================================================
-- 10. Cong pho ban: 60s lui (LuiCong), 180s ChoThuLai("KET_CONG_RA_PHO_BAN")
-- ============================================================================
Moi({
  sceneName = "Tháp Lâm",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 1, v1 = 4 } },
})
G.sc, G.x, G.y = 139, 34, 54
local luiCalls = 0
local luiRes = "LUI_DANG_DI"
GAutoAdapter.LuiCong = function(nowMs, x, y, sc)
  luiCalls = luiCalls + 1
  return luiRes
end
local rP0 = Buoc(1000) -- bat dau ra cong
EQ("K01-36 cong pho ban luc dau -> SM_FB_RA_CONG", rP0, "SM_FB_RA_CONG")
local rP61 = Chay(60000, 5000) -- >= 60s -> lui cong
EQ("K01-37 cong pho ban > 60s goi LuiCong", Kq(rP61 == "SM_FB_LUI_CONG" and luiCalls == 1), 1)
luiRes = "LUI_XONG"
local rP63 = Buoc(2000) -- lui xong -> chay lai vao cong
EQ("K01-38 lui xong chay lai vao cong", rP63, "SM_FB_RA_CONG")
local rP181 = Chay(118000, 5000) -- tong >= 180s -> ChoThuLai KET_CONG_RA_PHO_BAN
EQ("K01-39 cong pho ban > 180s -> ChoThuLai", rP181, "SM_CHO_THU_LAI_1_60s")
EQ("K01-39 LogLoi KET_CONG_RA_PHO_BAN", Kq(LoiHas("SM_THU_LAI", "KET_CONG_RA_PHO_BAN")), 1)

-- ============================================================================
-- 11. B2-1: TryExitFbPortal qua 10s khong goi -> dot moi (khong ChoThuLai)
-- ============================================================================
Moi({
  sceneName = "Tháp Lâm",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 1, v1 = 4 } },
})
G.sc, G.x, G.y = 139, 34, 54
local rB1a = Buoc(1000)
EQ("K01-40a ra cong dot 1 -> SM_FB_RA_CONG", rB1a, "SM_FB_RA_CONG")
local rB1b = Chay(20000, 5000)
EQ("K01-40b ra cong 20s van SM_FB_RA_CONG", rB1b, "SM_FB_RA_CONG")
-- Roi pho ban, 5 phut sau vao lai cung map
G.sc, G.x, G.y = 9, 96, 82
S.sceneName = "Thiếu Lâm Tự"
T0 = T0 + 300000
G.sc, G.x, G.y = 139, 34, 54
S.sceneName = "Tháp Lâm"
local rB1c = Buoc(1000)
EQ("K01-40c 5 phut sau vao lai cung map -> SM_FB_RA_CONG, khong ChoThuLai", rB1c, "SM_FB_RA_CONG")

-- ============================================================================
-- 12. B2-2: Sau cho FB_KHONG_RA: van ket -> n=2; da ve map phai -> khong cho nua
-- ============================================================================
Moi({
  sceneName = "Pho Ban La",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 1, v1 = 4 } },
})
G.sc = 999
SM.State.curKey = "229000|" .. VN("Phó bản")
SM.State.qState = { fbIn = 999, fbScript = 220901 }
Buoc(1000)
local rB2_1 = Chay(20000, 5000)
EQ("K01-41a FB_KHONG_RA lan 1 -> 1_60s", rB2_1, "SM_CHO_THU_LAI_1_60s")
local rB2_after = Chay(60000, 5000)
EQ("K01-41b het cho van o pho ban -> SM_FB_CHO_VE", rB2_after, "SM_FB_CHO_VE")
local rB2_2 = Chay(20000, 5000)
EQ("K01-41c 20s sau van ket -> n=2 (120s)", rB2_2, "SM_CHO_THU_LAI_2_120s")

Moi({
  sceneName = "Pho Ban La",
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Phó bản"), v0 = 1, v1 = 4 } },
})
G.sc = 999
SM.State.curKey = "229000|" .. VN("Phó bản")
SM.State.qState = { fbIn = 999, fbScript = 220901 }
Buoc(1000)
local rB2b_1 = Chay(20000, 5000)
EQ("K01-42a FB_KHONG_RA lan 1 -> 1_60s", rB2b_1, "SM_CHO_THU_LAI_1_60s")
G.sc, G.x, G.y = 9, 96, 82
S.sceneName = "Thiếu Lâm Tự"
local rB2b_after = Chay(60000, 5000)
EQ("K01-42b da ve map phai -> khong cho nua, di tra Q", Kq(not HasSub(rB2b_after, "SM_FB_") and not HasSub(rB2b_after, "SM_CHO_THU_LAI_")), 1)

-- ============================================================================
-- 13. B2-3: st.returning doc so Q loi qua 30s -> ChoThuLai DOC_SO_Q_LOI, giu returning
-- ============================================================================
Moi({
  missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Xong"), v0 = 1, v1 = 2 } },
})
Buoc(1000)
Buoc(1000)
for _ = 1, 6 do Buoc(1200) end
EQ("K01-43a da vao returning", Kq(SM.State.returning == true and SM.State.returnType == 2), 1)
S.missions = {}
S.missionErr = true
local rB3_25 = Chay(25000, 5000)
EQ("K01-43b doc loi < 30s van SM_TRA_CHO", rB3_25, "SM_TRA_CHO")
local rB3_30 = Buoc(5000)
EQ("K01-43c doc loi >= 30s -> ChoThuLai DOC_SO_Q_LOI", rB3_30, "SM_CHO_THU_LAI_1_60s")
EQ("K01-43c LogLoi DOC_SO_Q_LOI", Kq(LoiHas("SM_THU_LAI", "DOC_SO_Q_LOI")), 1)
Chay(55000, 5000)
S.missionErr = false
local rB3_r1 = Buoc(5000)
EQ("K01-43d het cho van giu returning", Kq(SM.State.returning == true and SM.State.returnType == 2 and rB3_r1 == "SM_TRA_CHO"), 1)
Buoc(1100)
EQ("K01-43e doc lai duoc cong dung 1 vong", SM.State.rounds, 1)
EQ("K01-43e xoa returning sau khi cong vong", Kq(SM.State.returning == nil), 1)

-- ============================================================================
-- 14. B2-4: hetLuot1At qua 10 phut hoac khac ngay -> coi la lan 1 moi
-- ============================================================================
Moi({
  openItems = function()
    return {
      { kind = "text", t = 0, script = -1, opt = -1, text = VN("Hôm nay ngươi đã hoàn thành 60 lần nhiệm vụ Sư Môn.") },
    }
  end,
})
Buoc(1000)
local rB4_1 = Buoc(1000)
EQ("K01-44a 60 lan lan 1 -> SM_CHO_", Kq(string.sub(rB4_1, 1, 7) == "SM_CHO_"), 1)
T0 = T0 + 610000
Buoc(1000)
local rB4_2 = Buoc(1000)
EQ("K01-44b qua 10 phut cung ngay -> lan 1 moi, khong dung", rB4_2, "SM_CHO_XAC_NHAN_HET_LUOT_60s")

Moi({
  openItems = function()
    return {
      { kind = "text", t = 0, script = -1, opt = -1, text = VN("Hôm nay ngươi đã hoàn thành 60 lần nhiệm vụ Sư Môn.") },
    }
  end,
})
Buoc(1000)
local rB4b_1 = Buoc(1000)
EQ("K01-45a 60 lan lan 1 ngay cu -> SM_CHO_", Kq(string.sub(rB4b_1, 1, 7) == "SM_CHO_"), 1)
Chay(55000, 5000)
curDate = "20261231"
Buoc(5000)
local rB4b_2 = Buoc(1000)
EQ("K01-45b khac ngay du < 10 phut -> lan 1 moi, khong dung", rB4b_2, "SM_CHO_XAC_NHAN_HET_LUOT_60s")

-- ============================================================================
-- 15. B2-5: Bo tick > 10s (hoac dong ho lui) -> bo cho lam ngay, giu n
-- ============================================================================
Moi({ moveRes = "KET_CUNG" })
G.x, G.y = 50, 50
local rB5_1 = Buoc(1000)
EQ("K01-46a lan 1 cho 60s", rB5_1, "SM_CHO_THU_LAI_1_60s")
C.Enabled = false
T0 = T0 + 15000
EQ("K01-46b dang tat tra SM_OFF", SM.Step(T0), "SM_OFF")
C.Enabled = true
local rB5_2 = Buoc(1000)
EQ("K01-46c tick lai bo cho lam ngay va giu n (1 -> 2_120s)", rB5_2, "SM_CHO_THU_LAI_2_120s")
S.moveRes = nil
G.x, G.y = 96, 82
T0 = T0 - 5000
local rB5_back = SM.Step(T0)
EQ("K01-46d dong ho lui bo cho lam ngay", Kq(not HasSub(rB5_back, "SM_CHO_THU_LAI_")), 1)

Moi({
  openItems = function()
    return {
      { kind = "text", t = 0, script = -1, opt = -1, text = VN("Hôm nay ngươi đã hoàn thành 60 lần nhiệm vụ Sư Môn.") },
    }
  end,
})
Buoc(1000)
local rB5_hl1 = Buoc(1000)
EQ("K01-47a dang cho xac nhan het luot", rB5_hl1, "SM_CHO_XAC_NHAN_HET_LUOT_60s")
C.Enabled = false
T0 = T0 + 15000
C.Enabled = true
local rB5_hl2 = Buoc(1000)
EQ("K01-47b tick lai bo cho het luot, hoi NPC ngay", Kq(not HasSub(rB5_hl2, "SM_CHO_XAC_NHAN_HET_LUOT_")), 1)

-- Khoi phuc
GAutoAdapter.MoveTo = origMoveTo
KL3DUI.FightStep = origFightStep
print("TONG dat " .. OKN .. " hong " .. BADN)
