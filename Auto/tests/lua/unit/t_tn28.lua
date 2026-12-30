-- Test TN-28: chon nut cong thanh bang theo ten, xu ly thanh bang sap.
-- Nap theo nhom `nen` + mod_thuong_nhan.lua; dung hoi thoai gia, gia lap di qua cong that cua AutoPaths.

local TN = ModThuongNhan
local HOME, FRIEND = 297, 295
local W, logs, T0 = nil, {}, 10000000

function Player:GetName() return "TestTN28" end
local cuData = Player.GetData
function Player:GetData(k) if k == "LEVEL" then return 60 end return cuData(self, k) end

GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
AutoRunToTarget = function(x, y, sc)
  if x and y then G.x = x G.y = y end
end

local function Act(slot)
  local it = W and W.bag[slot]
  if not it then return nil end
  return {
    slot = slot,
    GetID = function() return it.id end,
    GetName = function() return it.name end,
    GetNum = function() return it.num or 1 end,
    GetDefineID = function() return it.def end,
  }
end

KL3DUI.GetScene = function() return G.sc end
KL3DUI.GetPos = function() return G.x, G.y end
KL3DUI.BagMax = function() return 90 end
KL3DUI.BagAction = function(i) return Act(i) end
KL3DUI.ActionId = function(a) return a and a:GetID() or 0 end
KL3DUI.BagItemDefId = function(a, i) return (W and W.bag[i]) and W.bag[i].def or 0 end
KL3DUI.BagItemName = function(a, i) return (W and W.bag[i]) and W.bag[i].name or "" end
KL3DUI.ItemNum = function(a) return a and (a:GetNum() or 1) or -1 end
KL3DUI.Dist = function(x1, y1, x2, y2) return GAutoAdapter.Distance(x1, y1, x2, y2) end
KL3DUI.HasRecentSysMsg = function() return false end
KL3DUI.ShopClose = function() end
KL3DUI.NpcApiReady = function() return true end
KL3DUI.NpcDialogOpen = function() return W and W.dlgOpen or false end
KL3DUI.NpcOptions = function() return (W and W.opts) or {} end
KL3DUI.NpcClose = function() if W then W.dlgOpen = false end end
KL3DUI.NpcFind = function(nm, x, y, r)
  return { sid = 99, x = x or G.x, y = y or G.y, name = "CongNPC" }
end
KL3DUI.NpcTalk = function(npc, nowMs, key)
  if W.dlgOpen then return true end
  local ck = "npc_talk_" .. tostring(key or "")
  if not KL3DUI.Ready(ck, nowMs, 2500) then return false, "CHO" end
  KL3DUI.Mark(ck, nowMs)
  W.openCount = W.openCount + 1
  if W.canOpen then
    W.dlgOpen = true
    if W.onOpen then W.onOpen(W.openCount) end
    return false, "OK"
  end
  return false, "OK"
end
KL3DUI.NpcClick = function(i, script, opt)
  local txt = ""
  for _, o in ipairs(W.opts or {}) do
    if o.i == i then txt = o.text break end
  end
  table.insert(W.clicks, { i = i, script = script, opt = opt, text = txt })
  if W.onClick then W.onClick(i, script, opt, txt) end
  return true
end
KL3D_BagItemParam = function(s)
  local it = W and W.bag[tonumber(s)]
  if not it then return "ERR" end
  if it.phieu then return "OK|" .. it.def .. "|" .. W.cash .. "|" .. W.min end
  return "OK|" .. it.def .. "|" .. (it.mua or 7000) .. "|" .. (it.ban or 21000)
end

local function Btn(i, text, script, opt)
  return { i = i, kind = "id", script = script or 805001, opt = opt or i, text = VN(text) }
end
local function Txt(i, text)
  return { i = i, kind = "text", script = 0, opt = 0, text = VN(text) }
end

local function CoLog(sub)
  local needle = VN(sub)
  for _, s in ipairs(logs) do
    if string.find(s, needle, 1, true) then return true end
  end
  return false
end

local function ResetAll(o)
  o = o or {}
  T0 = T0 + 1000000
  logs = {}
  KL3DUI._last = {}
  G.sc = o.sc or 18
  G.x = o.x or 282
  G.y = o.y or 112
  W = {
    bag = {},
    cash = 200000,
    min = 200000,
    dlgOpen = false,
    canOpen = (o.canOpen ~= false),
    opts = o.opts or {},
    openCount = 0,
    clicks = {},
    onClick = o.onClick,
    onOpen = o.onOpen,
  }
  W.bag[60] = { id = 100, def = 40002000, name = VN("Ngân Phiếu"), phieu = true }
  for k = 1, 6 do
    W.bag[60 + k] = { id = 200 + k, def = 20400010, name = VN("Lương Thực"), mua = 7140, ban = 21420 }
  end
  GAutoAdapter._cityNames = {}
  GAutoAdapter.QuenCong()
  GAutoAdapter.QuenKet()
  GAutoAdapter._gateLastScene = G.sc
  GAutoAdapter._mv.lastScene = G.sc
  GAutoAdapter._mv.hopKey = nil
  GAutoAdapter._mv.routeKey = nil
  GAutoAdapter._mv.destKey = ""
  GAutoAdapter.Config.UseKLGraph = false
  GAutoAdapter.Config.UseDichTram = false
  GAutoAdapter.Config.UsePhu = false
  GAutoAdapter.Config.RideDist = 0
  GAutoAdapter.Config.GameRouteFallback = false

  TN.State = {
    last = {}, loaded = true, inferred = true,
    todayDate = os.date("%Y-%m-%d"), todayTurns = 2, sessionTurns = 1, doneTurns = 1,
    mode = o.mode or "GO", origin = { [20400010] = HOME }, extra = {}, prices = {},
    cityGoods = {}, msg = "", mainBought = {}, sellRounds = 0,
  }
  TN.Config.Enabled = true
  TN.Config.HomeCityMapId = o.home or HOME
  TN.Config.FriendCityMapId = o.friend or FRIEND
  TN.Config.RunOnly = false
  TN.Config.BuyMode = 0
  TN.Config.Turns = 8
end

local function StepTN(n, dt, stopSub)
  dt = dt or 700
  local r = ""
  for k = 1, n do
    T0 = T0 + dt
    r = TN.Step(T0)
    if stopSub and string.find(r, stopSub, 1, true) then return r, k end
  end
  return r, n
end

local function CountGoods()
  local c = 0
  for i = 61, 89 do if W.bag[i] then c = c + 1 end end
  return c
end

-- 1. Hai thanh binh thuong [X, TrungNguyen] -> bam nut 2, toi 295, khong dung.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  X", 805001, 1), Btn(1, "Thành phố 2  TrungNguyên", 805001, 2) },
  onClick = function(i) if i == 1 then G.sc = 295 G.x = 149 G.y = 56 W.dlgOpen = false end end,
})
local r1 = StepTN(20, 700)
EQ("TN28-01a hai thanh binh thuong bam dung nut 2", W.clicks[1] and W.clicks[1].i, 1)
EQ("TN28-01b da vao duoc map 295", G.sc, 295)
EQ("TN28-01c khong bi dung", TN.State.cityStop == nil and string.sub(r1, 1, 7) ~= "TN_DUNG", true)

-- 2. Thanh kia sap, con [Thanh pho 1  TrungNguyen] -> bam nut 1, toi 295.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  TrungNguyên", 805001, 1) },
  onClick = function(i) if i == 0 then G.sc = 295 G.x = 149 G.y = 56 W.dlgOpen = false end end,
})
local r2 = StepTN(20, 700)
EQ("TN28-02a thanh kia sap chon nut 1 theo ten", W.clicks[1] and W.clicks[1].i, 0)
EQ("TN28-02b vao duoc map 295 du doi thu tu", G.sc, 295)
EQ("TN28-02c khong bi dung", TN.State.cityStop == nil and string.sub(r2, 1, 7) ~= "TN_DUNG", true)

-- 3. 295 sap, con [Thanh pho 1  X] -> khong bam nut nao, dung TN_DUNG_THANH_KHONG_CON;
--    phieu/hang/tien/mode/luot khong doi; log co X; sau do 200 nhip khong mo them hop thoai, khong ghi them log.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  X", 805001, 1) },
})
local r3 = StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-03a dung voi TN_DUNG_THANH_KHONG_CON", r3, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-03b khong bam nut nao", table.getn(W.clicks), 0)
EQ("TN28-03c giu nguyen phieu hang tien mode luot",
  (W.bag[60] ~= nil) and (CountGoods() == 6) and (W.cash == 200000) and (TN.State.mode == "GO") and (TN.State.todayTurns == 2),
  true)
EQ("TN28-03d log co ten thanh X va giu nguyen", CoLog("X") and CoLog("giữ nguyên phiếu, hàng, tiền"), true)
local openAfter3, logAfter3 = W.openCount, table.getn(logs)
local r3b = StepTN(200, 700)
EQ("TN28-03e 200 nhip sau van dung, khong mo hop, khong ghi them log",
  tostring(r3b) .. "|" .. tostring(W.openCount - openAfter3) .. "|" .. tostring(table.getn(logs) - logAfter3),
  "TN_DUNG_THANH_KHONG_CON|0|0")

-- 4. Chi loi 1-3 lan roi hien du -> khong dung, vao duoc 295.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  onOpen = function(cnt)
    if cnt <= 3 then
      W.opts = { Btn(0, "Thành phố 1  X", 805001, 1) }
    else
      W.opts = { Btn(0, "Thành phố 1  X", 805001, 1), Btn(1, "Thành phố 2  TrungNguyên", 805001, 2) }
    end
  end,
  onClick = function(i) if i == 1 then G.sc = 295 G.x = 149 G.y = 56 W.dlgOpen = false end end,
})
StepTN(60, 700)
EQ("TN28-04a loi 3 lan roi hien du thi khong dung", TN.State.cityStop, nil)
EQ("TN28-04b vao duoc 295", G.sc, 295)

-- 5. Hop thoai chi co chu -> khong dung truoc 30 giay; qua han dung TN_DUNG_KHONG_VAO_DUOC_THANH.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Txt(0, "Hiện không có thành bang nào mở cửa."), Txt(1, "Vui lòng quay lại sau.") },
})
local tStart5 = T0
local r5Early = StepTN(35, 700, "TN_DUNG")  -- 35 * 0.7s = 24.5s < 30s
EQ("TN28-05a khong dung truoc 30 giay", string.sub(r5Early, 1, 7) ~= "TN_DUNG" and (T0 - tStart5) < 30000, true)
EQ("TN28-05b khong bam dong chu nao", table.getn(W.clicks), 0)
local r5Late = StepTN(60, 700, "TN_DUNG_KHONG_VAO_DUOC_THANH")
EQ("TN28-05c qua han dung TN_DUNG_KHONG_VAO_DUOC_THANH", r5Late, "TN_DUNG_KHONG_VAO_DUOC_THANH")
EQ("TN28-05d log ghi ro chua ket luan thanh sap", CoLog("chưa kết luận thành sập"), true)

-- 6. Khong mo duoc hop thoai (mang) 5 phut -> khong dung.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  canOpen = false,
})
local r6 = StepTN(450, 700, "TN_DUNG")  -- 450 * 0.7s = 315s > 5 phut
EQ("TN28-06 khong mo duoc hop thoai 5 phut khong dung", TN.State.cityStop == nil and string.sub(r6, 1, 7) ~= "TN_DUNG", true)

-- 7. Bam ma khong doi map -> co nghi 60 giay, toi da 24 lan bam, roi dung.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  TrungNguyên", 805001, 1) },
  onClick = function() W.dlgOpen = false end,  -- bam xong dong hop nhung KHONG doi map
})
local sawRest7 = false
local r7 = ""
for _ = 1, 600 do
  T0 = T0 + 700
  r7 = TN.Step(T0)
  if string.find(r7, "GATE_CHO_THU_LAI", 1, true) then sawRest7 = true end
  if r7 == "TN_DUNG_KHONG_VAO_DUOC_THANH" then break end
end
EQ("TN28-07a co nghi 60 giay (GATE_CHO_THU_LAI)", sawRest7, true)
EQ("TN28-07b toi da 24 lan bam", table.getn(W.clicks) <= 24 and table.getn(W.clicks) == 24, true)
EQ("TN28-07c sau 3 vong thi dung TN_DUNG_KHONG_VAO_DUOC_THANH", r7, "TN_DUNG_KHONG_VAO_DUOC_THANH")

-- 8. Sau khi dung: doi FriendCityMapId -> chay tiep, hang con nguyen.
--    Tich lai khong doi ID -> kiem tra lai tu dau, dung lai lan nua.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  X", 805001, 1) },
})
local r8a = StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-08a dung lan dau", r8a, "TN_DUNG_THANH_KHONG_CON")
-- Tich lai (nhay > 3000 ms) khong doi ID -> kiem tra lai tu dau, mo them hop, dung lai lan nua
local opensBeforeRetick = W.openCount
T0 = T0 + 5000
local r8Retick1 = TN.Step(T0)
EQ("TN28-08b tich lai khong doi ID thi xoa co dung va kiem tra lai", r8Retick1 ~= "TN_DUNG_THANH_KHONG_CON", true)
local r8Retick2 = StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-08c kiem tra lai tu dau roi dung lai lan nua", r8Retick2 == "TN_DUNG_THANH_KHONG_CON" and W.openCount > opensBeforeRetick, true)
-- Doi FriendCityMapId sang 277 (cung cong 18(282,112), nut 0 = X) -> chay tiep, hang con nguyen
TN.Config.FriendCityMapId = 277
W.onClick = function(i) if i == 0 then G.sc = 277 G.x = 149 G.y = 56 W.dlgOpen = false end end
StepTN(30, 700)
EQ("TN28-08d doi FriendCityMapId thi chay tiep vao 277, hang con nguyen",
  (G.sc == 277) and (TN.State.cityStop == nil) and (CountGoods() == 6), true)

-- 9. Thanh chua biet ten: lay theo so; vao nham thi hoc ten, lan sau khong bam nham nua.
--    Cong 19(234,24): 278 (idx 0), 296 (idx 1), 670 (idx 2). Muon vao 296 (chua biet ten).
--    Lan 1: nut 2 la "Thanh pho 2  BangB", bam vao -> game dua sang 670 -> hoc _cityNames[670] = "BangB".
--    Lan 2: quay lai 19 muon vao 296, nut 2 van la "BangB" -> ChonNutThanh thay ten cua 670 -> KHONG bam nham!
ResetAll({
  sc = 19, x = 234, y = 24, mode = "GO", home = HOME, friend = 296,
  opts = { Btn(0, "Thành phố 1  BangA", 805001, 1), Btn(1, "Thành phố 2  BangB", 805001, 2) },
  onClick = function(i) if i == 1 then G.sc = 670 G.x = 99 G.y = 152 W.dlgOpen = false end end,
})
StepTN(20, 700)
EQ("TN28-09a chua biet ten thi lay theo so va vao nham 670", G.sc, 670)
-- Goi them 1 nhip o 670 de GoToMap/MoveTo ghi nhan ten hoc duoc (StepTN da goi o 670)
EQ("TN28-09b da hoc ten thanh 670 = BangB", GAutoAdapter._cityNames[670], VN("BangB"))
-- Quay lai cong 19, muon vao 296 lan 2 -> khong bam nut BangB nua
G.sc = 19 G.x = 234 G.y = 24
W.clicks = {}
W.dlgOpen = false
local r9b = StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-09c lan sau khong bam nham BangB nua va dung", table.getn(W.clicks) == 0 and r9b == "TN_DUNG_THANH_KHONG_CON", true)

-- 10. Thanh minh (297) mat khi dang ve -> dung, giu hang.
ResetAll({
  sc = 30, x = 261, y = 231, mode = "BACK", home = HOME, friend = FRIEND,
  opts = { Btn(0, "Thành phố 1  BangKhac", 805001, 1) },
})
local r10 = StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-10a thanh minh 297 mat khi dang ve -> dung", r10, "TN_DUNG_THANH_KHONG_CON")
EQ("TN28-10b giu hang va log ghi thanh minh", (CountGoods() == 6) and CoLog("thành mình") and CoLog("BangKhac"), true)

-- 11. Cong NPC khong dang ten thanh: van bam theo so nhu cu (8 -> 423 Hoa Diem Son, idx 0).
ResetAll({
  sc = 8, x = 71, y = 107,
  opts = { Btn(0, "Đi Hỏa Diệm Sơn", 801001, 1), Btn(1, "Rời khỏi", 801001, 2) },
  onClick = function(i) if i == 0 then G.sc = 423 G.x = 95 G.y = 150 W.dlgOpen = false end end,
})
TN.Config.Enabled = false
GAutoAdapter._edgeCache = nil
for _ = 1, 20 do
  T0 = T0 + 700
  local ok11, st11 = GAutoAdapter.GoToMap(423, T0)
  if ok11 and st11 == "ARRIVED" then break end
end
EQ("TN28-11a cong NPC khong phai thanh bam theo so (nut 0)", W.clicks[1] and W.clicks[1].i, 0)
EQ("TN28-11b da sang duoc map 423", G.sc, 423)

-- 12. Dong ho lui giua chung: khong dung sai, khong treo.
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  X", 805001, 1) },
})
-- Gay 3 lan doc loi (chua du 4 lan)
for _ = 1, 16 do
  T0 = T0 + 700
  TN.Step(T0)
end
local cntBeforeBack = GAutoAdapter._gateState["18>295"] and GAutoAdapter._gateState["18>295"].failCount or 0
-- Lui dong ho manh -> bo dem phai reset, khong dung sai ngay o lan doc tiep theo
T0 = T0 - 500000
local r12AfterBack = StepTN(6, 700)
EQ("TN28-12a dong ho lui giua chung: khong dung sai",
  (cntBeforeBack >= 1) and (TN.State.cityStop == nil) and (string.sub(r12AfterBack, 1, 7) ~= "TN_DUNG"), true)
-- Sau do hien lai TrungNguyen -> khong treo, vao duoc 295 binh thuong
W.opts = { Btn(0, "Thành phố 1  TrungNguyên", 805001, 1) }
W.onClick = function(i) if i == 0 then G.sc = 295 G.x = 149 G.y = 56 W.dlgOpen = false end end
StepTN(20, 700)
EQ("TN28-12b sau dong ho lui khong treo, vao duoc 295", G.sc, 295)

-- Kiem them QuenKet khong xoa trang thai cong, nhung QuenCong thi co (muc 3.4)
ResetAll({
  sc = 18, x = 282, y = 112, mode = "GO",
  opts = { Btn(0, "Thành phố 1  X", 805001, 1) },
})
GAutoAdapter._cityNames[296] = VN("BangTest")
StepTN(60, 700, "TN_DUNG_THANH_KHONG_CON")
GAutoAdapter.QuenKet()
EQ("TN28-13a QuenKet khong xoa ket luan cong",
  GAutoAdapter._gateState["18>295"] ~= nil and GAutoAdapter._gateState["18>295"].conclude == "GATE_KHONG_CON_THANH", true)
GAutoAdapter.QuenCong()
EQ("TN28-13b QuenCong xoa ket luan cong nhung giu ten da hoc",
  GAutoAdapter._gateState["18>295"] == nil and GAutoAdapter._cityNames[296] == VN("BangTest"), true)

print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)
