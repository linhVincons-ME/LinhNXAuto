-- Test TT-01 (4.1..4.6) + TT-02 (so an, EventSend): chi chay qua ModKyNangSong.Step, gia ham game.
local KN = ModKyNangSong
local C = KN.Config
local logs, T0 = {}, 10000000
local S
local evReqCalls = 0

GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
GAutoAdapter.MoveTo = function() S.moves = S.moves + 1 return true, "MOVING" end
GAutoAdapter.GoToMap = function() S.goMaps = S.goMaps + 1 return true, "MOVING" end
GAutoAdapter.Ride = function() return "OK" end

KL3D_EventRequest = function()
  evReqCalls = evReqCalls + 1
  return "OK", "OK"
end
KL3D_ListTrippers = function() return S.trippers or "", S.tripperSt or "OK" end
KL3D_ActionState = function() return "0" end

local function MockDlgInfo(cid, script, opt)
  S.dlgInfoCalls = S.dlgInfoCalls + 1
  if S.dlgInfoRes ~= nil then return S.dlgInfoRes, "OK" end
  local h = S.hidden
  if type(S.hiddenByNpc) == "table" and S.hiddenByNpc[tonumber(cid)] ~= nil then
    h = S.hiddenByNpc[tonumber(cid)]
  end
  return "OK|9001|" .. tostring(h), "OK"
end

local function MockEventSend(cid, script, opt, hidden)
  table.insert(S.evtSends, { cid = tostring(cid), script = tostring(script), opt = tostring(opt), hidden = tostring(hidden) })
  if S.evtSendRes ~= nil then return S.evtSendRes, "OK" end
  if S.directReplyItems then
    S.dlgItems = S.directReplyItems
    S.dlgOpen = true
  elseif S.directReply ~= nil then
    S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN(S.directReply) } }
    S.dlgOpen = true
    if S.directReply == "Các hạ bắt đầu trồng trọt" then
      S.energy = S.energy - 5
    end
  end
  return "OK|9001|" .. tostring(script) .. "|" .. tostring(opt) .. "|" .. tostring(hidden), "OK"
end

local origGetData = Player.GetData
function Player:GetData(k)
  if k == "ENERGY" then return S.energy end
  if k == "VIGOR" then return S.vigor end
  return origGetData(self, k)
end

KL3D_FindNpc = function(nm, x, y, r)
  local qx, qy, qr = tonumber(x) or 0, tonumber(y) or 0, tonumber(r) or 4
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

local function MenuSomMuon(scriptId)
  return {
    { kind = "text", t = 0, script = -1, opt = -1, text = VN("Ngươi muốn trồng loại nào?") },
    { kind = "id", t = 6, script = scriptId, opt = 254, text = VN("Trồng sớm (5 phút)") },
    { kind = "id", t = 6, script = scriptId, opt = 255, text = VN("Trồng muộn (70 phút)") },
  }
end

local function Ds714093()
  return {
    { kind = "text", t = 0, script = -1, opt = -1, text = VN("Xin chọn loại vật trồng") },
    { kind = "id", t = 6, script = 714093, opt = 1, text = VN("Sản xuất sớm Tiểu Mạch") },
    { kind = "id", t = 6, script = 714093, opt = 2, text = VN("Sản xuất sớm Đại Mễ") },
    { kind = "id", t = 6, script = 714093, opt = 5, text = VN("Sản xuất sớm Hồng Thự") },
    { kind = "id", t = 6, script = 714093, opt = 13, text = VN("Sản xuất sớm Trữ Ma") },
    { kind = "id", t = 6, script = 714093, opt = 15, text = VN("Sản xuất sớm Á Ma") },
    { kind = "id", t = 6, script = 714093, opt = 18, text = VN("Sản xuất sớm Vân Miên") },
  }
end

local function Ds714021()
  return {
    { kind = "text", t = 0, script = -1, opt = -1, text = VN("Xin chọn loại vật trồng") },
    { kind = "id", t = 6, script = 714021, opt = 1, text = VN("Sản xuất sớm Tiểu Mạch") },
    { kind = "id", t = 6, script = 714021, opt = 3, text = VN("Sản xuất sớm Ngọc Mễ") },
    { kind = "id", t = 6, script = 714021, opt = 4, text = VN("Sản xuất sớm Hoa Sinh") },
    { kind = "id", t = 6, script = 714021, opt = 6, text = VN("Sản xuất sớm Cao Lương") },
    { kind = "id", t = 6, script = 714021, opt = 13, text = VN("Sản xuất sớm Trữ Ma") },
    { kind = "id", t = 6, script = 714021, opt = 14, text = VN("Sản xuất sớm Thảo Miên") },
    { kind = "id", t = 6, script = 714021, opt = 17, text = VN("Sản xuất sớm Hoàng Ma") },
  }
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
  S.lastTalkSid = sid
  S.dlgOpen = true
  if S.openText then
    S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN(S.openText) } }
  else
    local sc = (S.scriptByNpc and S.scriptByNpc[sid]) or S.scriptId
    S.dlgItems = MenuSomMuon(sc)
  end
  return true
end
function QuestFrameOptionClicked(i, scriptId, optVal)
  table.insert(S.clicks, { i = i, script = scriptId, opt = optVal })
  if optVal == 254 or optVal == 255 then
    local fn = (S.cropListByNpc and S.cropListByNpc[S.lastTalkSid]) or S.cropList
    S.dlgItems = fn()
    S.dlgOpen = true
  elseif optVal >= 1 and optVal <= 48 then
    S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN(S.plantReply) } }
    S.dlgOpen = true
  end
end

KL3DUI._fnCache = {}
KL3DUI._fnMiss = {}

local function Moi(o)
  T0 = T0 + 10000000
  logs = {}
  G.sc, G.x, G.y = 1, 100, 100
  G.loot = false
  KL3DUI._last = {}
  KL3D_DlgOptionInfo = MockDlgInfo
  KL3D_EventSend = MockEventSend
  S = {
    energy = 100, vigor = 100,
    scriptId = 714093,
    cropList = Ds714093,
    plantReply = "Các hạ bắt đầu trồng trọt",
    directReply = "Các hạ bắt đầu trồng trọt",
    directReplyItems = nil,
    openText = nil,
    hidden = -1,
    dlgInfoRes = nil,
    evtSendRes = nil,
    trippers = "",
    tripperSt = "OK",
    dlgOpen = false,
    dlgItems = {},
    clicks = {},
    evtSends = {},
    dlgInfoCalls = 0,
    talks = 0,
    moves = 0,
    goMaps = 0,
    npcs = { { sid = 501, x = 100, y = 100, name = VN("Đạo Thảo Nhân") } },
  }
  for k, v in pairs(o or {}) do S[k] = v end
  KN.ResetKhoangDuoc()
  KN.ResetTrongTrot()
  KN.TTState.count = 0
  KN.TTState.lastStepAt = nil
  C.Enabled = false
  C.KhaiKhoang = false
  C.HaiDuoc = false
  C.TrongTrot = true
  C.MapId = 1
  C.TTMapId = 1
  C.TTEarly = true
  C.TTHarvest = true
  C.TTPlantName = VN("Vân Miên")
  C.TTNpc1Name = VN("Đạo Thảo Nhân")
  C.TTNpc1X = 100
  C.TTNpc1Y = 100
  C.TTNpc2Name = ""
  C.TTNpc2X = 0
  C.TTNpc2Y = 0
end

local function Buoc(dt)
  T0 = T0 + (dt or 1000)
  return KN.Step(T0)
end

local function CoLog(s)
  for _, l in ipairs(logs) do
    if string.find(l, s, 1, true) then return 1 end
  end
  return 0
end

local function Kq(b) return b and 1 or 0 end

local function Key1(plant, x, y)
  return "1|" .. tostring(x or 100) .. "|" .. tostring(y or 100) .. "|" .. tostring(plant or C.TTPlantName) .. "|som"
end

-- TT01-01: lan dau, GieoMem trong -> di cach cu, khong gui EventSend; sau "bat dau trong" thi co muc nho
Moi()
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT01-01 bam dung 2 dong", table.getn(S.clicks), 2)
EQ("TT01-01 bam 254 truoc", S.clicks[1] and S.clicks[1].opt or -1, 254)
EQ("TT01-01 bam 18 sau", S.clicks[2] and S.clicks[2].opt or -1, 18)
EQ("TT01-01 o GROWING", KN.TTState.slots[1].status, "GROWING")
EQ("TT01-01 count 1", KN.TTState.count, 1)
EQ("TT01-01 hop da dong", Kq(S.dlgOpen == false), 1)
EQ("TT01-01 khong gui EventSend", table.getn(S.evtSends), 0)
local m01 = KN.GieoMem[Key1()]
EQ("TT01-01 da nho script/opt/hidden", Kq(m01 ~= nil and m01.script == 714093 and m01.opt == 18 and m01.hidden == -1 and m01.n == 1), 1)
EQ("TT01-01 log co so an -1", CoLog("dong 714093/18 so an -1"), 1)

-- TT01-02 + TT01-03: lan hai cung Nguoi Rom -> dung 1 EventSend, 0 TalkToNpc; tra loi "bat dau trong" -> GROWING, count+1, hop dong, khong verify
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
S.clicks = {}
S.evtSends = {}
local st02 = Buoc()
EQ("TT01-02 trang thai TT_GIEO_THANG_1", st02, "TT_GIEO_THANG_1")
EQ("TT01-02 dung 1 EventSend", table.getn(S.evtSends), 1)
EQ("TT01-02 dung tham so EventSend", Kq(S.evtSends[1].cid == "501" and S.evtSends[1].script == "714093" and S.evtSends[1].opt == "18" and S.evtSends[1].hidden == "-1"), 1)
EQ("TT01-02 khong TalkToNpc", S.talks, 0)
EQ("TT01-02 chua tang count truoc khi doc tra loi", KN.TTState.count, 1)
local st03 = Buoc()
EQ("TT01-03 o GROWING", KN.TTState.slots[1].status, "GROWING")
EQ("TT01-03 count tang 1 thanh 2", KN.TTState.count, 2)
EQ("TT01-03 hop da dong", Kq(S.dlgOpen == false), 1)
EQ("TT01-03 khong dat tt.verify", Kq(KN.TTState.verify == nil), 1)
EQ("TT01-03 log co gieo thang", CoLog("gieo thang"), 1)

-- TT01-04 + TT01-05: khong co hop trong 3s -> khong gui lai, ve cach cu; sau do cach cu nhan "lien tuc" -> GROWING, plantedAt = luc gui thang, count +1 khong cong hai
Moi()
S.directReply = nil
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
S.evtSends = {}
Buoc()
local directAt = T0
Buoc(1000)
local st04 = Buoc(2500)
EQ("TT01-04 khong gui lai goi", table.getn(S.evtSends), 1)
EQ("TT01-04 qua 3s tra TT_GIEO_THANG_QUA_GIO", st04, "TT_GIEO_THANG_QUA_GIO")
EQ("TT01-04 dat directLo", Kq(KN.TTState.directLo ~= nil and KN.TTState.directLo.at == directAt), 1)
S.openText = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng"
Buoc()
Buoc()
EQ("TT01-05 o GROWING", KN.TTState.slots[1].status, "GROWING")
EQ("TT01-05 plantedAt la luc gui thang", KN.TTState.slots[1].plantedAt, directAt)
EQ("TT01-05 khong dung", Kq(KN.TTState.stopped == nil), 1)
EQ("TT01-05 xoa directLo", Kq(KN.TTState.directLo == nil), 1)
EQ("TT01-05 count tang dung 1 lan thanh 2", KN.TTState.count, 2)

-- TT01-06: sau khi bam cay game tra "Khong the trong trot lien tuc, khoang 3 phut..."
Moi({ plantReply = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng" })
C.KhaiKhoang = true
Buoc() Buoc() Buoc()
local st06 = Buoc()
EQ("TT01-06 khong dung", Kq(KN.TTState.stopped == nil), 1)
EQ("TT01-06 count ve 0", KN.TTState.count, 0)
EQ("TT01-06 o ve EMPTY", KN.TTState.slots[1].status, "EMPTY")
EQ("TT01-06 plantedAt va ripeAt ve 0", Kq(KN.TTState.slots[1].plantedAt == 0 and KN.TTState.slots[1].ripeAt == 0), 1)
EQ("TT01-06 cho 4 phut (240000ms)", KN.TTState.choLuot and KN.TTState.choLuot.ms or 0, 240000)
EQ("TT01-06 hop da dong", Kq(S.dlgOpen == false), 1)
EQ("TT01-06 ket qua co TT_CHO_LUOT_240s va +", Kq(string.find(st06, "TT_CHO_LUOT_240s+", 1, true) ~= nil), 1)

-- Dang cho luot, dung xa NPC: khong TalkToNpc, khong MoveTo, Khai khoang van chay
G.x, G.y = 40, 40
S.talks, S.moves = 0, 0
local st06w = Buoc(10000)
Buoc(10000)
EQ("TT01-06 luc cho khong TalkToNpc", S.talks, 0)
EQ("TT01-06 luc cho khong MoveTo du dung xa", S.moves, 0)
EQ("TT01-06 luc cho Khai khoang duoc goi", Kq(string.find(st06w, "+", 1, true) ~= nil), 1)

-- Het han cho luot: gieo lai duoc
G.x, G.y = 100, 100
S.plantReply = "Các hạ bắt đầu trồng trọt"
Buoc(230000) Buoc() Buoc() Buoc()
EQ("TT01-06 het han xoa choLuot", Kq(KN.TTState.choLuot == nil), 1)
EQ("TT01-06 het han gieo lai duoc", KN.TTState.slots[1].status, "GROWING")
EQ("TT01-06 het han count 1", KN.TTState.count, 1)

-- TT01-06b: cung cau nhung hien ngay khi mo hop (nhanh info)
Moi({ openText = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng" })
KN.TTState.count = 2
Buoc()
local st06b = Buoc()
EQ("TT01-06b khong dung", Kq(KN.TTState.stopped == nil), 1)
EQ("TT01-06b count khong doi", KN.TTState.count, 2)
EQ("TT01-06b cho 4 phut", KN.TTState.choLuot and KN.TTState.choLuot.ms or 0, 240000)
EQ("TT01-06b trang thai TT_CHO_LUOT_240s", st06b, "TT_CHO_LUOT_240s")

-- TT01-06c: cau khong co so -> cho 60 giay
Moi({ openText = "Không thể trồng trọt liên tục, xin đợi sau" })
Buoc() Buoc()
EQ("TT01-06c khong co so cho 60s", KN.TTState.choLuot and KN.TTState.choLuot.ms or 0, 60000)

-- TT01-06d: N = 200 -> kep 75 phut (4500000 ms)
Moi({ openText = "Không thể trồng trọt liên tục, khoảng 200 phút nữa mới có thể trồng" })
Buoc() Buoc()
EQ("TT01-06d N=200 kep 75 phut", KN.TTState.choLuot and KN.TTState.choLuot.ms or 0, 4500000)

-- TT01-06e: dong ho lui khong ket
Moi({ openText = "Không thể trồng trọt liên tục, xin đợi sau" })
Buoc() Buoc()
T0 = T0 - 500000
local st06e1 = Buoc(0)
EQ("TT01-06e dong ho lui van cho", Kq(string.find(st06e1, "TT_CHO_LUOT_", 1, true) ~= nil), 1)
S.openText = nil
Buoc(61000)
EQ("TT01-06e sau han het choLuot khong ket", Kq(KN.TTState.choLuot == nil), 1)

-- TT01-06f: hai ham Reset xoa choLuot
Moi({ openText = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng" })
Buoc() Buoc()
KN.ResetTrongTrotTam()
EQ("TT01-06f ResetTrongTrotTam xoa choLuot", Kq(KN.TTState.choLuot == nil), 1)
Moi({ openText = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng" })
Buoc() Buoc()
KN.ResetTrongTrot()
EQ("TT01-06f ResetTrongTrot xoa choLuot", Kq(KN.TTState.choLuot == nil), 1)

-- TT01-07: "da duoc trong" (cach cu va gieo thang) -> nhanh ban, count khong tang
Moi({ openText = "Mảnh đất này đã được trồng rồi" })
Buoc()
local st07 = Buoc()
EQ("TT01-07 vao nhanh ban", st07, "TT_NPC1_DANG_CO_CAY")
EQ("TT01-07 count khong tang", KN.TTState.count, 0)
EQ("TT01-07 khong dung", Kq(KN.TTState.stopped == nil), 1)

Moi({ directReply = "Mảnh đất này đã được trồng rồi" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
Buoc()
local st07d = Buoc()
EQ("TT01-07b gieo thang da duoc trong vao nhanh ban", st07d, "TT_NPC1_DANG_CO_CAY")
EQ("TT01-07b gieo thang da duoc trong count khong tang", KN.TTState.count, 1)

-- TT01-08: "Got Error" -> khoa bi tat, lan sau di cach cu
Moi({ directReply = "x713550_OnDefaultEvent Got Error" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
S.evtSends = {}
Buoc()
local st08 = Buoc()
EQ("TT01-08 tra TT_GIEO_THANG_LOI", st08, "TT_GIEO_THANG_LOI")
EQ("TT01-08 khoa bi tat", Kq(KN.GieoMem[Key1()] and KN.GieoMem[Key1()].off == true), 1)
EQ("TT01-08 hop da dong", Kq(S.dlgOpen == false), 1)
Buoc()
EQ("TT01-08 lan sau di cach cu (TalkToNpc)", S.talks, 1)
EQ("TT01-08 khong gui them EventSend", table.getn(S.evtSends), 1)

-- TT01-09: Core tra OFF hoac thieu ham -> di cach cu ngay trong nhip do, khong loi Lua, log 1 lan
Moi({ evtSendRes = "OFF" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
logs = {}
Buoc()
EQ("TT01-09 OFF di cach cu ngay trong nhip do", S.talks, 1)
EQ("TT01-09 OFF khoa bi tat", Kq(KN.GieoMem[Key1()] and KN.GieoMem[Key1()].off == true), 1)
EQ("TT01-09 OFF log ly do", CoLog("gieo thang loi (OFF)"), 1)

Moi()
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
KL3D_EventSend = nil
Buoc()
EQ("TT01-09b thieu KL3D_EventSend di cach cu ngay", S.talks, 1)
EQ("TT01-09b thieu KL3D_EventSend khoa bi tat", Kq(KN.GieoMem[Key1()] and KN.GieoMem[Key1()].off == true), 1)

-- TT01-10: 2 loi lien tiep -> khoa bi tat; ResetTrongTrotTam giu GieoMem; ResetTrongTrot xoa GieoMem va hoc lai
Moi({ directReply = "Hội thoại lạ không xác định" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
Buoc() Buoc()
EQ("TT01-10 sau 1 loi chua tat", Kq(KN.GieoMem[Key1()].err == 1 and KN.GieoMem[Key1()].off == false), 1)
Buoc() Buoc()
EQ("TT01-10 sau 2 loi khoa bi tat", Kq(KN.GieoMem[Key1()].err == 2 and KN.GieoMem[Key1()].off == true), 1)
KN.ResetTrongTrotTam()
EQ("TT01-10 ResetTrongTrotTam giu GieoMem", Kq(KN.GieoMem[Key1()] ~= nil), 1)
KN.ResetTrongTrot()
EQ("TT01-10 ResetTrongTrot xoa GieoMem", Kq(next(KN.GieoMem) == nil), 1)

-- TT01-11: hai Nguoi Rom khac script (714093 va 714021) -> moi NPC gui dung script cua minh
Moi({
  npcs = {
    { sid = 501, x = 100, y = 100, name = VN("Đạo Thảo Nhân") },
    { sid = 502, x = 120, y = 100, name = VN("Đạo Thảo Nhân") },
  },
  scriptByNpc = { [501] = 714093, [502] = 714021 },
  cropListByNpc = { [501] = Ds714093, [502] = Ds714021 },
})
C.TTPlantName = VN("Lúa mì")
C.TTNpc2Name = VN("Đạo Thảo Nhân")
C.TTNpc2X = 120
C.TTNpc2Y = 100
-- Hoc NPC 1
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
-- Hoc NPC 2
G.x, G.y = 120, 100
KN.TTState.slots[1].status = "EMPTY"
KN.TTState.activeIdx = 2
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
-- Gieo thang NPC 1
G.x, G.y = 100, 100
KN.TTState.slots[1].status = "EMPTY"
KN.TTState.slots[2].status = "EMPTY"
KN.TTState.activeIdx = 1
S.evtSends = {}
Buoc() Buoc()
-- Gieo thang NPC 2
G.x, G.y = 120, 100
KN.TTState.slots[1].status = "EMPTY"
KN.TTState.slots[2].status = "EMPTY"
KN.TTState.activeIdx = 2
Buoc() Buoc()
EQ("TT01-11 gui du 2 lan", table.getn(S.evtSends), 2)
EQ("TT01-11 NPC 1 dung script 714093", Kq(S.evtSends[1].cid == "501" and S.evtSends[1].script == "714093" and S.evtSends[1].opt == "1"), 1)
EQ("TT01-11 NPC 2 dung script 714021", Kq(S.evtSends[2].cid == "502" and S.evtSends[2].script == "714021" and S.evtSends[2].opt == "1"), 1)

-- TT01-12: chon Cao luong voi danh sach 714093
Moi()
C.TTPlantName = VN("Cao lương")
Buoc() Buoc()
local st12a = Buoc()
EQ("TT01-12a chi bam 254, khong bam danh sach cay", table.getn(S.clicks), 1)
EQ("TT01-12a dong bam la 254", S.clicks[1] and S.clicks[1].opt or -1, 254)
EQ("TT01-12a count khong doi", KN.TTState.count, 0)
EQ("TT01-12a dung", Kq(KN.TTState.stopped ~= nil), 1)
EQ("TT01-12a trang thai TT_KHONG_CO_CAY", st12a, "TT_KHONG_CO_CAY")
EQ("TT01-12a log co ten cay dang co", CoLog(VN("Vân Miên")), 1)

-- TT01-12b: chon Van Mien voi danh sach 714021 (log 25/12: 1,3,4,6,13,14,17)
Moi({ scriptId = 714021, cropList = Ds714021 })
C.TTPlantName = VN("Vân Miên")
Buoc() Buoc()
local st12b = Buoc()
EQ("TT01-12b chi bam 254", table.getn(S.clicks), 1)
EQ("TT01-12b count khong doi", KN.TTState.count, 0)
EQ("TT01-12b dung", Kq(KN.TTState.stopped ~= nil), 1)
EQ("TT01-12b trang thai TT_KHONG_CO_CAY", st12b, "TT_KHONG_CO_CAY")
EQ("TT01-12b log co ten cay dang co", CoLog(VN("Hoàng Ma")), 1)

-- TT01-13: hop thoai khac dang mo, bang Vat pham dang mo (LootOpen), hoac cach xa hon 2,5 o -> khong gui thang
Moi()
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.evtSends = {}
S.dlgOpen = true
S.dlgItems = MenuSomMuon(714093)
Buoc()
EQ("TT01-13a hop dang mo khong gui thang", table.getn(S.evtSends), 0)
S.dlgOpen = false
S.dlgItems = {}
G.loot = true
Buoc()
EQ("TT01-13b bang Vat pham dang mo khong gui thang", table.getn(S.evtSends), 0)
G.loot = false
G.x, G.y = 105, 100
Buoc()
EQ("TT01-13c cach xa hon 2.5 o khong gui thang", table.getn(S.evtSends), 0)

-- TT01-14: cau "Khong du hoat luc" -> van dung, count tra lai
Moi({ plantReply = "Không đủ hoạt lực để trồng trọt" })
Buoc() Buoc() Buoc()
local st14 = Buoc()
EQ("TT01-14 van dung", Kq(KN.TTState.stopped ~= nil), 1)
EQ("TT01-14 count tra lai 0", KN.TTState.count, 0)
EQ("TT01-14 trang thai TT_HET_LENH", st14, "TT_HET_LENH")

-- TT02-01: so an doi (5 -> 9) -> off = true, log so an doi, lan sau khong gieo thang
Moi({ hidden = 5 })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.hidden = 9
S.evtSends = {}
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-01 so an doi khoa bi tat", Kq(KN.GieoMem[Key1()] and KN.GieoMem[Key1()].off == true), 1)
EQ("TT02-01 log so an doi", CoLog("so an doi 5 -> 9, khong gieo thang"), 1)
KN.TTState.slots[1].status = "EMPTY"
Buoc()
EQ("TT02-01 lan sau khong gieo thang", table.getn(S.evtSends), 0)

-- TT02-02: so an khac -1 (7) -> can thay 2 lan giong nhau moi gieo thang
Moi({ hidden = 7 })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-02 sau lan 1 n=1", KN.GieoMem[Key1()] and KN.GieoMem[Key1()].n or 0, 1)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
S.evtSends = {}
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-02 lan 2 chua gieo thang (EventSend=0)", table.getn(S.evtSends), 0)
EQ("TT02-02 lan 2 di cach cu (TalkToNpc=1)", S.talks, 1)
EQ("TT02-02 sau lan 2 n=2", KN.GieoMem[Key1()] and KN.GieoMem[Key1()].n or 0, 2)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
Buoc()
EQ("TT02-02 lan 3 gieo thang voi so an 7", Kq(table.getn(S.evtSends) == 1 and S.evtSends[1].hidden == "7"), 1)
EQ("TT02-02 lan 3 khong TalkToNpc", S.talks, 0)

-- TT02-03: Core cu (chi co KL3D_EventRequest) -> 0 lan goi ham cu, gieo cach cu binh thuong
Moi()
KL3D_DlgOptionInfo = nil
KL3D_EventSend = nil
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-03 gieo cach cu thanh cong", KN.TTState.slots[1].status, "GROWING")
EQ("TT02-03 count 1", KN.TTState.count, 1)
EQ("TT02-03 khong ghi GieoMem", Kq(next(KN.GieoMem) == nil), 1)

-- TT02-04: NO_OPT / NPC_KHAC -> khong nho, van bam cach cu
Moi({ dlgInfoRes = "NO_OPT" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-04 NO_OPT van gieo duoc", KN.TTState.slots[1].status, "GROWING")
EQ("TT02-04 NO_OPT khong nho GieoMem", Kq(next(KN.GieoMem) == nil), 1)

Moi({ dlgInfoRes = "NPC_KHAC" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
EQ("TT02-04 NPC_KHAC van gieo duoc", KN.TTState.slots[1].status, "GROWING")
EQ("TT02-04 NPC_KHAC khong nho GieoMem", Kq(next(KN.GieoMem) == nil), 1)

-- TT02-05: gieo thang qua 3s (directLo), roi hop "Cac ha bat dau trong trot" hien muon
Moi()
S.directReply = nil
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.talks = 0
S.evtSends = {}
Buoc()
local directAt05 = T0
Buoc(1000)
Buoc(2500)
S.dlgOpen = true
S.dlgItems = { { kind = "text", t = 0, script = -1, opt = -1, text = VN("Các hạ bắt đầu trồng trọt") } }
Buoc()
EQ("TT02-05 o GROWING", KN.TTState.slots[1].status, "GROWING")
EQ("TT02-05 plantedAt la luc gui thang", KN.TTState.slots[1].plantedAt, directAt05)
EQ("TT02-05 count chi tang 1 thanh 2", KN.TTState.count, 2)
EQ("TT02-05 khong TalkToNpc lai", S.talks, 0)
EQ("TT02-05 EventSend van la 1", table.getn(S.evtSends), 1)
EQ("TT02-05 xoa directLo", Kq(KN.TTState.directLo == nil), 1)

-- TT02-06: gieo thang nhan "Khong the trong trot lien tuc, khoang 3 phut nua moi co the trong"
Moi({ directReply = "Không thể trồng trọt liên tục, khoảng 3 phút nữa mới có thể trồng" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
Buoc()
local st0206 = Buoc()
EQ("TT02-06 khong dung", Kq(KN.TTState.stopped == nil), 1)
EQ("TT02-06 choLuot 240000", KN.TTState.choLuot and KN.TTState.choLuot.ms or 0, 240000)
EQ("TT02-06 count khong doi", KN.TTState.count, 1)
EQ("TT02-06 khoa khong bi tat", Kq(KN.GieoMem[Key1()] and KN.GieoMem[Key1()].off == false), 1)
EQ("TT02-06 trang thai TT_CHO_LUOT_240s", st0206, "TT_CHO_LUOT_240s")

-- TT02-07: gieo thang nhan "Khong du hoat luc de trong trot" -> dung, count khong doi
Moi({ directReply = "Không đủ hoạt lực để trồng trọt" })
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
Buoc()
local st0207 = Buoc()
EQ("TT02-07 dung", Kq(KN.TTState.stopped ~= nil), 1)
EQ("TT02-07 count khong doi", KN.TTState.count, 1)
EQ("TT02-07 trang thai TT_HET_LENH", st0207, "TT_HET_LENH")

-- TT02-08: con cay quanh Nguoi Rom trong 3 o hoac tripperSt khac OK -> khong gui EventSend
Moi()
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.trippers = "901,R,101,100,-1,0,0,0,0,0,0,0,0;"
S.tripperSt = "OK"
S.evtSends = {}
S.talks = 0
Buoc()
EQ("TT02-08a con cay quanh Nguoi Rom khong gui EventSend", table.getn(S.evtSends), 0)
EQ("TT02-08a con cay quanh Nguoi Rom di cach cu", S.talks, 1)

Moi()
Buoc() Buoc() Buoc() Buoc() Buoc(2000)
KN.TTState.slots[1].status = "EMPTY"
S.trippers = ""
S.tripperSt = "ERR"
S.evtSends = {}
S.talks = 0
Buoc()
EQ("TT02-08b tripperSt khac OK khong gui EventSend", table.getn(S.evtSends), 0)
EQ("TT02-08b tripperSt khac OK di cach cu", S.talks, 1)

-- Kiem dem KL3D_EventRequest == 0 tren toan bo test
EQ("TT02 khong bao gio goi KL3D_EventRequest", evReqCalls, 0)
print("TONG dat " .. OKN .. " hong " .. BADN)
