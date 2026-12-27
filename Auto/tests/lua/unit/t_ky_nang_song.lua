-- Test KD-4 (kẹt khi hái dược): chạy ModKyNangSong.StepGather / DiemTuan với bọc giả, không gọi hàm nội bộ.
local KN = ModKyNangSong
local logs, T0 = {}, 10000000
local W
GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
GAutoAdapter.Ride = function() return "OK" end
KL3DUI.GetPos = function() return W.x, W.y end
KL3DUI.GetScene = function() return 18 end
KL3DUI.IsMounted = function() return false end
KL3DUI.BagUsage = function() return 1, 90 end
KL3D_ActionState = function() return tostring(W.act) end
KL3D_ListTrippers = function()
  local s = ""
  for _, b in ipairs(W.boc) do s = s .. b.sid .. ",R," .. b.x .. "," .. b.y .. ",8,101,1,8,0,0,0,0,0;" end
  return s, "OK" end
KL3D_TripperActive = function(s) W.cham = W.cham + 1 if W.onCham then W.onCham(tonumber(s)) end return "OK" end
GAutoAdapter.MoveTo = function(x, y) W.dich = x .. "," .. y W.lenh = W.lenh + 1 return true, W.mv or "MOVING" end
GAutoAdapter.ResetStuck = function() W.reset = (W.reset or 0) + 1 end
local function Moi(o)
  T0 = T0 + 100000000 logs = {}
  W = { x = 100, y = 100, act = 0, boc = {}, cham = 0, lenh = 0 }
  for k, v in pairs(o or {}) do W[k] = v end
  KN.ResetKhoangDuoc() KN.Learned = {} KN.Bad = nil KN._bad = nil G.loot = false
end
local function MotNhip(dt) T0 = T0 + (dt or 540)
  return KN.StepGather(T0, function() return true end, W.x, W.y, 50, { claim = true, touch = 6, ride = true }) end
local function Chay(giay, moiNhip) local t = 0
  while t < giay do local st = MotNhip() t = t + 0.54
    if st and string.find(st, "BO_BOC_KET", 1, true) then return t, st end
    if moiNhip then moiNhip(t) end end
  return nil end
local function CoLog(s) for _, l in ipairs(logs) do if string.find(l, s, 1, true) then return 1 end end return 0 end
local function Kq(b) return b and 1 or 0 end

-- KD4-01: chạy qua lại không tới bọc, mã bọc đổi liên tục
Moi({ boc = { { sid = 1, x = 130, y = 100 } } })
local i = 0
local t = Chay(240, function() i = i + 1 W.x = 100 + math.mod(i, 9) W.boc[1].sid = i + 1 end)
EQ("KD4-01 khong ket qua 50 giay", Kq(t ~= nil and t <= 50), 1)
EQ("KD4-01 co log bo boc", CoLog("bo boc (130,100) 10 phut"), 1)
EQ("KD4-01 nhip sau bo qua boc do", tostring(MotNhip()), "nil")

-- KD4-02: đứng yên gần bọc: phải cho đi vòng (quá 9 giây) rồi mới bỏ
Moi({ boc = { { sid = 5, x = 110, y = 100 } } })
t = Chay(60)
EQ("KD4-02 cho du thoi gian di vong", Kq(t ~= nil and t >= 12 and t <= 20), 1)
EQ("KD4-02 khong ghi ly do vuc", CoLog("vuc?"), 0)

-- KD4-02b: bị khóa lần 2 thì bỏ 30 phút
Moi({ boc = { { sid = 5, x = 110, y = 100 } } }) Chay(60)
T0 = T0 + 700000 local cuT = os.time os.time = function() return 1000 + 700 end
Chay(60) os.time = cuT
EQ("KD4-02b lan hai bo 30 phut", CoLog("30 phut"), 1)

-- KD4-03: hai bọc gần bằng nhau, nhân vật xê dịch: giữ mục tiêu
Moi({ boc = { { sid = 1, x = 120, y = 100 }, { sid = 2, x = 81, y = 100 } } })
MotNhip() local d1, doi = W.dich, 0
for k = 1, 10 do W.x = 98 + math.mod(k, 2) * 4 MotNhip() if W.dich ~= d1 then doi = doi + 1 d1 = W.dich end end
EQ("KD4-03 khong doi qua doi lai", doi, 0)
Moi({ boc = { { sid = 1, x = 140, y = 100 } } }) MotNhip()
table.insert(W.boc, { sid = 3, x = 100, y = 112 }) MotNhip()
EQ("KD4-03b boc gan hon nhieu thi doi", W.dich, "100,112")

-- KD4-04: thu xong mà bọc còn nguyên: thu lại tối đa 2 lần
Moi({ boc = { { sid = 9, x = 102, y = 100 } } })
W.onCham = function() W.act = 8 end
local thuLai, k = 0, 0
while k < 200 do k = k + 1 local st = MotNhip()
  if W.act == 8 and math.mod(k, 4) == 0 then W.act = 0 end
  if st and string.find(st, "THU_LAI_", 1, true) then thuLai = thuLai + 1 end end
EQ("KD4-04 thu lai toi da 2 lan", thuLai, 2)
EQ("KD4-04 co log ket qua", CoLog("Khai khoang: boc 9 (102,100)"), 1)
EQ("KD4-04 khong ghi diem hoc khi hut", table.getn(KN.Learned[18] or {}), 0)

-- KD4-06: thu được đồ thì mới ghi điểm học
Moi({ boc = { { sid = 9, x = 102, y = 100 } } })
W.onCham = function() W.act = 8 end
k = 0
while k < 40 do k = k + 1 MotNhip()
  if W.act == 8 and math.mod(k, 4) == 0 then W.act = 0 G.loot = true G.onPick = function() G.loot = false W.boc = {} end end end
G.onPick = nil
EQ("KD4-06 ghi diem hoc sau khi thu", table.getn(KN.Learned[18] or {}), 1)
EQ("KD4-06 log OK", CoLog("=> OK"), 1)

-- KD4-05: đi tuần Nhạn Nam
Moi({ x = 175, y = 252 })
KN.Learned = { [18] = { { map = 18, x = 0, y = 0 } } }
local goc = {}
for _, p in ipairs(GAutoSpecs.KhoangDuoc) do if p.map == 18 then table.insert(goc, p) end end
KN.Learned[18][1] = { map = 18, x = goc[1].x + 3, y = goc[1].y }
local ds = KN.DiemTuan(18)
local function Vong(a) local s, n = 0, table.getn(a) for q = 1, n do local b = a[math.mod(q, n) + 1] s = s + KL3DUI.Dist(a[q].x, a[q].y, b.x, b.y) end return s end
EQ("KD4-05 bo diem hoc trung", table.getn(ds), table.getn(goc))
EQ("KD4-05 vong tuan ngan hon", Kq(Vong(ds) < Vong(goc) and Vong(ds) < 2000), 1)
print("TONG dat " .. OKN .. " hong " .. BADN)
