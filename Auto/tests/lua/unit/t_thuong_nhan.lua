-- Test Thương nhân (TN-27): chạy ModThuongNhan.Step với game giả, không gọi hàm nội bộ.
local TN = ModThuongNhan
local HOME, FRIEND = 297, 295
local W, logs, T0 = nil, {}, 10000000
GAutoAdapter.Log = function(s) table.insert(logs, tostring(s)) end
GAutoAdapter.MoveTo = function() return true, "ARRIVED" end
GAutoAdapter.GoToMap = function(m) W.goto = m return true, "MOVING" end
local function Act(slot) local it = W.bag[slot] if not it then return nil end
  return { slot = slot, GetID = function() return it.id end, GetName = function() return it.name end, GetNum = function() return 1 end, GetDefineID = function() return it.def end } end
local cuData = Player.GetData
function Player:GetData(k) if k == "LEVEL" then return 60 end return cuData(self, k) end   -- cấp 60: phiếu đầy 350000
KL3DUI.BagMax = function() return 90 end
KL3DUI.BagAction = function(i) return Act(i) end
KL3DUI.ActionId = function(a) return a and a:GetID() or 0 end
KL3DUI.BagItemDefId = function(a, i) return W.bag[i] and W.bag[i].def or 0 end
KL3DUI.BagItemName = function(a, i) return W.bag[i] and W.bag[i].name or "" end
KL3DUI.ItemNum = function(a) return a and 1 or -1 end
KL3DUI.Dist = function() return 0 end
KL3DUI.NpcFind = function() return { sid = 1, x = 149, y = 56, name = "NPC" } end
KL3DUI.HasRecentSysMsg = function() return false end
KL3DUI.NpcClose = function() W.npcClose = W.npcClose + 1 end
KL3DUI.ShopClose = function() if W.shop then W.dong = W.dong + 1 end W.shop = false end
KL3DUI.RightClickBagItem = function(a, slot)
  local it = W.bag[slot] W.sold = W.sold + 1 W.bag[slot] = nil W.cash = W.cash + W.thucNhan(it) return true, "gia" end
KL3DUI.ClickAction = function(a) W.click = W.click + 1 if W.muaDuoc then W.muaDuoc() end return true end
KL3D_ShopSell = nil TN.Config.SellPacket = false
KL3D_BagItemParam = function(s) local it = W.bag[tonumber(s)] if not it then return "ERR" end
  if it.phieu then return "OK|" .. it.def .. "|" .. W.cash .. "|" .. W.min end
  return "OK|" .. it.def .. "|" .. it.mua .. "|" .. it.ban end
CityShop_Env = { this = { IsVisible = function() return W.shop end, Hide = function() W.shop = false end } }
City = nil
local cuEnum = EnumAction
EnumAction = function(i, t)
  if t == "boothitem" and i == 0 and W.shop then
    return { GetID = function() return 900 end, GetDefineID = function() return 20400010 end, GetName = function() return "Hang" end, GetNum = function() return 5 end, GetPrice = function() return W.gia end } end
  if t == "boothitem" or t == "cityshop" then return nil end
  return cuEnum(i, t) end
local function Moi(o)
  T0 = T0 + 1000000 logs = {}
  W = { bag = {}, cash = 250000, min = 200000, shop = true, dong = 0, npcClose = 0, sold = 0, click = 0, gia = 7650, thucNhan = function(it) return it.ban end }
  for k, v in pairs(o or {}) do W[k] = v end
  W.bag[60] = { id = 100, def = 20400000, name = VN("Ngân Phiếu"), phieu = true }
  G.sc = o.sc or HOME
  TN.State = nil
  local st = { last = {}, loaded = true, inferred = true, todayDate = "2026-12-27", todayTurns = 0, sessionTurns = 0, doneTurns = 0,
    mode = o.mode or "GO", origin = {}, extra = {}, prices = {}, cityGoods = {}, msg = "", mainBought = {}, sellRounds = 0 }
  TN.State = st
  TN.Config.Enabled = true TN.Config.HomeCityMapId = HOME TN.Config.FriendCityMapId = FRIEND TN.Config.RunOnly = false TN.Config.BuyMode = 0
  return st end
local function Hang(slot, mua, ban) W.bag[slot] = { id = 200 + slot, def = 20400020, name = "H" .. slot, mua = mua, ban = ban } end
local function Co(s) s = VN(s) for _, l in ipairs(logs) do if string.find(l, s, 1, true) then return true end end return false end
-- Chạy tới khi gặp kết quả cần tìm hoặc hết n nhịp 700 ms. Mở lại cửa hàng giả ngay sau khi Auto đóng.
local function Chay(n, dung, giuDong)
  local r = "" for k = 1, n do T0 = T0 + 700 if not W.shop and not giuDong then W.shop = true end
    r = TN.Step(T0) if dung and string.find(r, dung, 1, true) then return r, k end end return r, n end

Moi({ mode = "GO" }) local r = Chay(40, "TN_TRA_PHIEU")
EQ("LUA-TN-01a thanh nha, du toi thieu, mua hut 2 lan thi tra phieu", r, "TN_TRA_PHIEU_MIN")
EQ("LUA-TN-01b van ghi log mua hut (FIX-27)", Co("Thương nhân: mua hụt "), true)
EQ("LUA-TN-01c khong cho 5 giay", TN.State.buyWaitUntil, nil)
r = Chay(3, "TN_TRA_PHIEU") EQ("LUA-TN-01d nhip sau bam tra phieu", string.sub(r, 1, 12), "TN_TRA_PHIEU")
Moi({ mode = "GO", cash = 100000 }) r = Chay(60, "TN_CHO_MUA_LAI") EQ("LUA-TN-02a chua du toi thieu, hut 3 lan thi cho", r, "TN_CHO_MUA_LAI")
EQ("LUA-TN-02b cho dung 5 giay", (TN.State.buyWaitUntil or 0) - T0, 5000) EQ("LUA-TN-02c cua hang da dong", W.shop, false)
Moi({ mode = "GO", sc = FRIEND, gia = 10710 }) r = Chay(60, "TN_CHO_MUA_LAI") EQ("LUA-TN-03 thanh ban hut 3 lan thi cho, khong tra phieu", r, "TN_CHO_MUA_LAI")
Moi({ mode = "BACK" }) Hang(61, 7000, 21848) Hang(62, 7000, 21848) Hang(63, 7000, 21848)
r = Chay(1) EQ("LUA-TN-04a ban tham do dung 1 mon", W.sold, 1) r = Chay(1) EQ("LUA-TN-04b tien nhan du thi ban het", W.sold, 3) EQ("LUA-TN-04c khong mo lai cua hang", W.dong, 0)
r = Chay(3, "TN_TRA_PHIEU") EQ("LUA-TN-07a ban het, du toi thieu thi tra phieu", string.sub(r, 1, 12), "TN_TRA_PHIEU")
Moi({ mode = "BACK", thucNhan = function() return 9000 end }) Hang(61, 7000, 21848) Hang(62, 7000, 21848) Hang(63, 7000, 21848)
Chay(1) r = Chay(1) EQ("LUA-TN-05a tien nhan thap thi mo lai cua hang", r, "TN_MO_LAI_SHOP") EQ("LUA-TN-05b giu nguyen hang con lai", W.sold, 1) EQ("LUA-TN-05c da dong cua hang", W.dong, 1)
Moi({ mode = "BACK", thucNhan = function() return 0 end }) Hang(61, 7000, 21848) Hang(62, 7000, 21848)
Chay(1) T0 = T0 - 500000 TN.State.last = {} r = TN.Step(T0) EQ("LUA-TN-06a dong ho lui khi cho kiem chung: khong treo", r ~= "TN_BAN_KIEM_CHUNG", true)
Moi({ mode = "BACK", thucNhan = function() return 0 end }) Hang(61, 7000, 21848) Hang(62, 7000, 21848)
Chay(1) r = Chay(1) EQ("LUA-TN-06b chua thay tien thi cho", r, "TN_BAN_KIEM_CHUNG") r = Chay(3) EQ("LUA-TN-06c qua 1,8 giay thi ban tiep", W.sold >= 2, true)
Moi({ mode = "BACK" }) r = Chay(1) EQ("LUA-TN-07b chieu ve, tui rong, du toi thieu thi tra phieu", string.sub(r, 1, 12), "TN_TRA_PHIEU")
Moi({ mode = "BACK", cash = 100000 }) r = Chay(1) EQ("LUA-TN-07c chua du toi thieu thi khong tra", string.find(r, "TRA_PHIEU", 1, true), nil)
local st = Moi({}) st.shopOpenedAt = 1 st.sellProbe = {} st.sellVerifiedAt = 1 st.sellFreshChecked = true TN.ResetTam()
EQ("LUA-TN-08 dung module thi don trang thai cua hang", tostring(st.shopOpenedAt) .. tostring(st.sellProbe) .. tostring(st.sellVerifiedAt) .. tostring(st.sellFreshChecked), "nilnilnilnil")
print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)
