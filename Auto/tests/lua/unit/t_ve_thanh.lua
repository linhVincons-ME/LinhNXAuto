-- ITEM-02: vòng về thành (ModVeThanh). Thế giới giả: MoveTo tới ngay, NPC nói chuyện là mở cửa hàng.
local U, VT = KL3DUI, ModVeThanh
local C, S = VT.Config, VT.State
local nhat, mo, dur, ban, sua, mua, cua = "", false, -1, true, true, true, nil
GAutoAdapter.Log = function(m) nhat = nhat .. m .. "\n" end
local function Co(t) return string.find(nhat, U.ToGame(t), 1, true) ~= nil end
GAutoAdapter.MoveTo = function(x, y, m) G.ride = GAutoAdapter.Config.RideDist G.di = m .. ":" .. x .. "," .. y if G.treo then return true, "MOVING" end mo = false G.sc, G.x, G.y = m, x, y return true, "ARRIVED" end
GAutoAdapter.GoToMap = function(m) G.sc = m G.x, G.y = 50, 50 return true, "MOVING" end
U.GetPos = function() return G.x, G.y end
U.NpcFind = function(n) return { sid = 1, name = n } end
U.NpcTalk = function(n) if G.npcCam then return end mo = true cua = n.name end
U.NpcDialogOpen = function() return false end U.NpcClose = function() end U.ShopClose = function() mo = false end
U.NpcShopOpen = function() return mo end U.IsMounted = function() return false end U.InDungeon = function() return G.pb == true end
U.MinEquipDur = function() return dur end U.RepairAllNow = function() Inc("sua") if sua then dur = 100 end return true end
U.SellItems = function(l, p, n) Inc("ban") if not ban then return 0 end local r, k = U.ItemRules(l), 0
  for i = 0, 59 do local it = G.bag[i] if it and k < n and U.RuleHit(U.GL(it.name), r) and not U.RuleHit(U.GL(it.name), U.ItemRules(p)) then G.bag[i] = nil k = k + 1 end end return k end
U.HealAndRepairAtCity = function(hp, mp, now, ng) G.ng = ng if hp >= ng and mp >= ng then return "FULL" end G.hp, G.mp = 1000, 500 return "HEALED" end
ModQBang = { _BoothOpen = function() return mo end, _BuyBooth = function(f, n) G.sl = n if not mua then return nil end local nm = VN("Hồi Thành Phù") if not f(nm) then return nil end Item(50, 99, 9, "Hồi Thành Phù", n) return nm end }
local function Dat(t) Fresh() nhat, mo, dur, ban, sua, mua = "", false, -1, true, true, true G.sc, G.pb, G.treo, G.npcCam, G.di, G.ride = 30, nil, nil, nil, nil, nil
  for k, v in pairs({ DayTui = false, MuaThieu = false, SuaDo = false, TriLieu = false, Ban = false, City = 0, SuaPct = 20, TriLieuPct = 30, SellList = "", BuyList = "", Protect = "", NpcBan = "", NpcSua = "", NpcMua = "", RideDist = 25 }) do C[k] = v end
  for k, v in pairs(t) do C[k] = v end VT.Reset() end
local buoc
local function Chay(n, dq, md, bk) if dq == nil then dq = true end buoc = "" local r = "" for i = 1, n do NOW = NOW + 1000 r = VT.Step(NOW, dq, md, bk) if not string.find(buoc, r .. ">", 1, true) then buoc = buoc .. r .. ">" end if r == "" and string.find(buoc, "VT_", 1, true) then return i end end return n end
local function Day(ten) for i = 0, 59 do Item(i, i + 1, 9, ten) end end

Dat({ DayTui = true, Ban = true, SellList = VN("rác") }) Item(0, 1, 9, "Rác") Chay(3) EQ("LUA-VT-01 tui chua day thi khong ve", buoc, ">")
Dat({ DayTui = true, Ban = true, SellList = VN("rác") }) Day("Rác") Chay(120) EQ("LUA-VT-02 day tui: ve thanh, ban het", U.BagUsage() .. Cnt("ban"), "012") EQ("LUA-VT-03 quay lai bai cu", G.sc .. ":" .. G.x .. "," .. G.y, "30:100,100")
EQ("LUA-VT-04 cac buoc", buoc, "VT_DI_THANH>VT_BAN>VT_VE_BAI>") EQ("LUA-VT-05 ban dung NPC mac dinh", cua, VN("Hà Sinh Tài")) EQ("LUA-VT-06 tra lai cau hinh di duong", G.ride .. "/" .. tostring(GAutoAdapter.Config.RideDist == 25), "25/false")
Dat({ DayTui = true, Ban = true, SellList = VN("rác"), Protect = VN("rác") }) Day("Rác") Chay(30) EQ("LUA-VT-07 chi co mon bao ve: khong ban, dung cho o thanh", Cnt("ban") .. VT.State.step, "0TUI_VAN_DAY") G.bag[3] = nil Chay(20) EQ("LUA-VT-08 tui het day thi ve bai", G.sc, 30)
Dat({ DayTui = true, Ban = true, SellList = VN("rác") }) Day("Rác") ban = false Chay(30) EQ("LUA-VT-09 ban khong duoc: bo buoc, co log", Cnt("ban") .. tostring(Co("không giảm sau 3 lần")), "3true")
Dat({ DayTui = true, Ban = true, SellList = VN("rác"), NpcBan = VN("Ông Bán") .. "|10|20|1" }) Day("Rác") Chay(3) EQ("LUA-VT-10 NPC da nho", tostring(G.di), "1:10,20")
Dat({ DayTui = true }) Day("Rác") Chay(3, true, true) EQ("LUA-VT-11 day tui thi cat ca module", S.reason, "DAY_TUI")
Dat({ DayTui = true }) Day("Rác") G.pb = true Chay(3) EQ("LUA-VT-12 trong pho ban thi khong ve", buoc, ">")
Dat({ DayTui = true }) Day("Rác") ModThuongNhan = { Config = { Enabled = true } } Chay(3) EQ("LUA-VT-13 Thuong nhan dang chay thi khong ve", buoc, ">") ModThuongNhan = nil
-- sửa đồ
Dat({ SuaDo = true }) dur = 19 Chay(60) EQ("LUA-VT-14 do hong: sua roi ve", dur .. ":" .. Cnt("sua") .. ":" .. G.sc, "100:1:30")
Dat({ SuaDo = true }) dur = 20 Chay(5) EQ("LUA-VT-15 bang nguong thi chua ve", buoc, ">")
Dat({ SuaDo = true }) dur = 5 sua = false Chay(60) EQ("LUA-VT-16 sua khong duoc: thoi, nghi 10 phut", tostring(Co("không sửa được")) .. tostring(S.nghi.DO_HONG ~= nil) .. G.sc, "truetrue30") buoc = "" Chay(20) EQ("LUA-VT-17 dang nghi thi khong ve lai", buoc, ">") NOW = NOW + 600000 Chay(3) EQ("LUA-VT-18 het nghi thi xet lai", S.reason, "DO_HONG")
Dat({ SuaDo = true }) dur = 5 Chay(5, true, true) EQ("LUA-VT-19 dang lam nhiem vu thi khong cat ngang de sua", buoc, ">")
-- mua
Dat({ MuaThieu = true, BuyList = VN("Hồi Thành Phù:150") }) Item(0, 1, 9, "Rác") Chay(60) EQ("LUA-VT-20 thieu do: mua, moi lan toi da 99", G.sl .. ":" .. tostring(G.bag[50] ~= nil), "51:true")
Dat({ MuaThieu = true, BuyList = VN("Hồi Thành Phù:5") }) Item(0, 1, 9, "Rác") Item(1, 2, 9, "Hồi Thành Phù", 1) Chay(5) EQ("LUA-VT-21 con 1 mon thi chua ve", buoc, ">")
Dat({ MuaThieu = true, BuyList = VN("Hồi Thành Phù") }) Item(0, 1, 9, "Rác") mua = false Chay(60) EQ("LUA-VT-22 NPC khong ban: log, nghi", tostring(Co("NPC không bán món")) .. tostring(S.nghi.THIEU_DO ~= nil), "truetrue")
Dat({ MuaThieu = true, BuyList = VN("Hồi Thành Phù") }) Chay(5) EQ("LUA-VT-23 tui chua doc duoc thi khong ve", buoc, ">")
-- trị liệu
Dat({ TriLieu = true }) G.hp = 200 Chay(5) EQ("LUA-VT-24 mau thap chua du 5 giay", S.active, false) Chay(30) EQ("LUA-VT-25 mau thap 5 giay: tri lieu roi ve", G.hp .. ":" .. tostring(G.ng) .. ":" .. G.sc, "1000:95:30")
-- chết, Địa Phủ, NPC câm, quá giờ
Dat({ SuaDo = true }) dur = 5 Chay(2) G.hp = 0 Chay(1) EQ("LUA-VT-26 chet thi huy vong", S.active, false)
Dat({ SuaDo = true }) G.sc = 77 dur = 50 Chay(60) EQ("LUA-VT-27 Dia Phu: ra thanh, khong quay lai", tostring(G.sc ~= 77) .. tostring(S.active), "truefalse")
Dat({ SuaDo = true }) dur = 5 G.npcCam = true Chay(90) EQ("LUA-VT-28 NPC khong mo cua hang 40 giay thi bo buoc", tostring(Co("quá 40 giây")) .. tostring(S.active), "truefalse")
Dat({ SuaDo = true }) dur = 5 G.treo = true Chay(1210) EQ("LUA-VT-29 qua 20 phut thi huy vong", tostring(Co("quá 20 phút")) .. tostring(S.nghi.DO_HONG ~= nil), "truetrue")
Dat({ SuaDo = true }) dur = 5 Chay(60, true, false, true) EQ("LUA-VT-30 co ban kinh bai: de FightStep tu len bai", string.find(buoc, "VE_BAI", 1, true), nil)
print("TONG dat " .. OKN .. " hong " .. BADN)
