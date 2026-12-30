-- Test TT-02 Su Mon (EventClick / KL3D_EventSend / CheckEvtProbe): chay qua ModSuMon.Step, gia ham game.
local SM = ModSuMon
local C = SM.Config
local logs, T0 = {}, 20000000
local S
local evReqCalls = 0

GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
GAutoAdapter.MoveTo = function() return true, "ARRIVED" end
GAutoAdapter.GoToMap = function() return true, "ARRIVED" end
GAutoAdapter.Ride = function() return "OK" end

KL3D_EventRequest = function()
  evReqCalls = evReqCalls + 1
  return "OK", "OK"
end

local function MockDlgInfo(cid, script, opt)
  S.dlgInfoCalls = S.dlgInfoCalls + 1
  if S.dlgInfoRes ~= nil then return S.dlgInfoRes, "OK" end
  return "OK|8801|" .. tostring(S.hidden), "OK"
end

local function MockEventSend(cid, script, opt, hidden)
  table.insert(S.evtSends, { cid = tostring(cid), script = tostring(script), opt = tostring(opt), hidden = tostring(hidden) })
  if S.evtSendRes ~= nil then return S.evtSendRes, "OK" end
  if S.onEventSend then S.onEventSend(cid, script, opt, hidden) end
  return "OK|8801|" .. tostring(script) .. "|" .. tostring(opt) .. "|" .. tostring(hidden), "OK"
end

local origGetData = Player.GetData
function Player:GetData(k)
  if k == "MEMPAI" then return 0 end
  if k == "LEVEL" then return 90 end
  return origGetData(self, k)
end
function Player:GetName() return "TestSM" end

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
end
function QuestFrameAcceptClicked() end
function GetCurrentSceneName() return VN("Thiếu Lâm Tự") end
function GetCurrentSceneNameById(sc)
  if sc == 9 then return VN("Thiếu Lâm Tự") end
  return ""
end

function DataPool:GetPlayerMission_Memo(i)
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
  if col == 1 then return m.v1 or 1 end
  return 0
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
  logs = {}
  G.sc, G.x, G.y = 9, 96, 82
  KL3DUI._last = {}
  KL3D_DlgOptionInfo = MockDlgInfo
  KL3D_EventSend = MockEventSend
  S = {
    hidden = 42,
    dlgInfoRes = nil,
    evtSendRes = nil,
    onEventSend = nil,
    openItems = DefaultOpenItems,
    dlgOpen = false,
    dlgItems = {},
    missions = {},
    clicks = {},
    evtSends = {},
    dlgInfoCalls = 0,
    talks = 0,
    npcs = { { sid = 801, x = 96, y = 82, name = VN("Tuệ Phương") } },
  }
  for k, v in pairs(o or {}) do S[k] = v end
  SM.Mem = {}
  SM.Reset()
  C.Enabled = true
  C.SoVong = 60
end

local function Buoc(dt)
  T0 = T0 + (dt or 1000)
  return SM.Step(T0)
end

local function Kq(b) return b and 1 or 0 end

-- SM-EVT-01: gui dung npcCid, script, opt, hidden qua EventSend; khong bam NpcClick
Moi()
Buoc() -- TalkToNpc mo hop
Buoc() -- Accept -> ClickOption -> EventClick -> EventSend
EQ("SM-EVT-01 gui dung 1 EventSend", table.getn(S.evtSends), 1)
EQ("SM-EVT-01 dung cid/script/opt/hidden", Kq(
  S.evtSends[1].cid == "801"
  and S.evtSends[1].script == "229000"
  and S.evtSends[1].opt == "10"
  and S.evtSends[1].hidden == "42"
), 1)
EQ("SM-EVT-01 khong goi QuestFrameOptionClicked", table.getn(S.clicks), 0)

-- SM-EVT-02: DlgOptionInfo doc loi (NO_OPT) -> khong gui EventSend, bam cach cu dung 1 lan
Moi({ dlgInfoRes = "NO_OPT" })
Buoc()
Buoc()
EQ("SM-EVT-02 doc loi khong gui EventSend", table.getn(S.evtSends), 0)
EQ("SM-EVT-02 doc loi bam cach cu dung 1 lan", table.getn(S.clicks), 1)
EQ("SM-EVT-02 dung script va opt khi bam cach cu", Kq(S.clicks[1].script == 229000 and S.clicks[1].opt == 10), 1)

-- SM-EVT-03: Core cu (chi co KL3D_EventRequest, thieu ham moi) -> bam cach cu, coreEvt2 = false
Moi()
KL3D_DlgOptionInfo = nil
KL3D_EventSend = nil
Buoc()
Buoc()
EQ("SM-EVT-03 Core cu bam cach cu", table.getn(S.clicks), 1)
EQ("SM-EVT-03 Core cu dat coreEvt2 = false", Kq(SM.Mem.coreEvt2 == false), 1)

-- SM-EVT-04: Probe ket qua 1: so Q doi sau 1.5s (du hop dong) -> coreEvt2 = true
Moi({
  onEventSend = function()
    S.dlgOpen = false
    S.missions = { { id = 229000, name = VN("Nhiệm vụ Sư Môn"), memo = VN("Đánh bại quái"), v0 = 0, v1 = 9 } }
  end,
})
Buoc()
Buoc()
Buoc(1600)
EQ("SM-EVT-04 so Q doi -> coreEvt2 = true", Kq(SM.Mem.coreEvt2 == true), 1)

-- SM-EVT-05: Probe ket qua 2: hop dang mo voi noi dung khac truoc, khong Got Error -> coreEvt2 = true
Moi({
  onEventSend = function()
    S.dlgOpen = true
    S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN("Hãy đi tiêu diệt ác tặc.") } }
  end,
})
Buoc()
Buoc()
Buoc(1600)
EQ("SM-EVT-05 hop doi noi dung -> coreEvt2 = true", Kq(SM.Mem.coreEvt2 == true), 1)

-- SM-EVT-06: Probe ket qua 3: hop dong ma so Q khong doi -> chua ket luan; 3 lan lien tiep -> false
Moi({
  onEventSend = function()
    S.dlgOpen = false
  end,
})
-- Lan 1
Buoc() Buoc() Buoc(1600)
EQ("SM-EVT-06 lan 1 chua ket luan (nil)", Kq(SM.Mem.coreEvt2 == nil), 1)
-- Lan 2 (don queue de thu lai Accept)
SM.Reset()
Buoc(3000) Buoc() Buoc(1600)
EQ("SM-EVT-06 lan 2 van chua ket luan (nil)", Kq(SM.Mem.coreEvt2 == nil), 1)
-- Lan 3
SM.Reset()
Buoc(3000) Buoc() Buoc(1600)
EQ("SM-EVT-06 lan 3 lien tiep -> coreEvt2 = false", Kq(SM.Mem.coreEvt2 == false), 1)

-- SM-EVT-07: Probe ket qua 4a: hop con nguyen sau 1.5s -> coreEvt2 = false
Moi()
Buoc()
Buoc()
Buoc(1600)
EQ("SM-EVT-07 hop con nguyen -> coreEvt2 = false", Kq(SM.Mem.coreEvt2 == false), 1)

-- SM-EVT-08: Probe ket qua 4b: hop co "Got Error" sau 1.5s -> coreEvt2 = false
Moi({
  onEventSend = function()
    S.dlgOpen = true
    S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN("x229000_OnDefaultEvent Got Error") } }
  end,
})
Buoc()
Buoc()
Buoc(1600)
EQ("SM-EVT-08 Got Error -> coreEvt2 = false", Kq(SM.Mem.coreEvt2 == false), 1)

-- SM-EVT-09: gia tri coreEvt = true cu bi bo qua (van probe coreEvt2)
Moi()
SM.Mem.coreEvt = true
Buoc()
Buoc()
EQ("SM-EVT-09 coreEvt cu bi bo qua, van dat evtProbe", Kq(SM.State.evtProbe ~= nil), 1)
Buoc(1600)
EQ("SM-EVT-09 probe that bai -> coreEvt2 = false du coreEvt = true", Kq(SM.Mem.coreEvt2 == false), 1)

-- SM-EVT-10: khi coreEvt2 == false, khong goi EventSend, bam thang cach cu
Moi()
SM.Mem.coreEvt2 = false
Buoc()
Buoc()
EQ("SM-EVT-10 coreEvt2=false khong goi EventSend", table.getn(S.evtSends), 0)
EQ("SM-EVT-10 coreEvt2=false bam cach cu", table.getn(S.clicks), 1)

-- Kiem dem KL3D_EventRequest == 0
EQ("SM-EVT khong bao gio goi KL3D_EventRequest", evReqCalls, 0)
print("TONG dat " .. OKN .. " hong " .. BADN)
