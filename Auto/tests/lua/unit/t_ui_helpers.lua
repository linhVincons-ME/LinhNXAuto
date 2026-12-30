-- Test đơn vị kl3d_ui_helpers.lua. Mã testcase trùng bảng trong SPEC KT-01.
local U = KL3DUI
-- ===== Chữ và danh sách =====
EQ("LUA-TXT-01 rong", U.ToGame(""), "")
EQ("LUA-TXT-02 ASCII giu nguyen", U.ToGame("abc 123"), "abc 123")
EQ("LUA-TXT-03 moi chu Viet = 1 byte", string.len(VN("Đại Lý")), 6)
EQ("LUA-TXT-04 hoa = thuong", U.GL(VN("ĐẠI LÝ")), U.GL(VN("đại lý")))
EQ("LUA-TXT-05 nil an toan", U.GL(nil), "")
local tk = U.CsvTokens(" a ,,b;c") EQ("LUA-TXT-06 tach danh sach, bo trong", table.getn(tk) .. tk[1] .. tk[2] .. tk[3], "3abc")
EQ("LUA-TXT-07 danh sach rong khong khop", U.MatchAny("abc", {}), false)
EQ("LUA-TXT-08 ky tu dac biet la chu thuong", U.MatchAny("a.c", { "a.c" }) and not U.MatchAny("abc", { "a.c" }), true)
EQ("LUA-TXT-09 hoa = thuong Q3", U.GL(U.ToGame("Dã ngoại trại phỉ")), U.GL(U.ToGame("DÃ NGOẠI TRẠI PHỈ")))
local vnLow = {
  "à", "á", "ả", "ã", "ạ", "ă", "ằ", "ắ", "ẳ", "ẵ", "ặ", "â", "ầ", "ấ", "ẩ", "ẫ", "ậ",
  "đ",
  "è", "é", "ẻ", "ẽ", "ẹ", "ê", "ề", "ế", "ể", "ễ", "ệ",
  "ì", "í", "ỉ", "ĩ", "ị",
  "ò", "ó", "ỏ", "õ", "ọ", "ô", "ồ", "ố", "ổ", "ỗ", "ộ", "ơ", "ờ", "ớ", "ở", "ỡ", "ợ",
  "ù", "ú", "ủ", "ũ", "ụ", "ư", "ừ", "ứ", "ử", "ữ", "ự",
  "ỳ", "ý", "ỷ", "ỹ", "ỵ",
}
local vnSeen, vnBadSelf, vnDup = {}, 0, 0
for _, ch in ipairs(vnLow) do
  local v = U.ToGame(ch)
  local g = U.GL(v)
  if g ~= v then vnBadSelf = vnBadSelf + 1 end
  if vnSeen[g] then vnDup = vnDup + 1 else vnSeen[g] = ch end
end
EQ("LUA-TXT-10 GL chu thuong co dau giu nguyen", vnBadSelf, 0)
EQ("LUA-TXT-11 GL 67 chu thuong co dau khac nhau tung doi", vnDup, 0)
-- ===== Hồi chiêu =====
Fresh() EQ("LUA-CD-01 lan dau san sang", U.Ready("k", 1000, 500), true)
U.Mark("k", 1000) EQ("LUA-CD-02 bien duoi", U.Ready("k", 1499, 500), false) EQ("LUA-CD-03 dung bien", U.Ready("k", 1500, 500), true)
EQ("LUA-CD-04 dong ho quay vong", U.Ready("k", 5, 500), true)
-- ===== Máu / mana (GAuto: SELF_HEALING) =====
Fresh() G.hp = 499 Item(3, 11, 30001001, "Kim Sang Dược", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-01 duoi nguong thi an", Used(), VN("Kim Sang Dược"))
Fresh() G.hp = 500 Item(3, 11, 30001001, "Kim Sang Dược", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-02 dung nguong khong an", Used(), "")
Fresh() G.hp = 100 Item(3, 11, 30001001, "X", 5) U.AutoEat(50, 0, 0, NOW) U.AutoEat(50, 0, 0, NOW + 2499) EQ("LUA-HP-03 cho 2,5 giay", Used(), "X")
U.AutoEat(50, 0, 0, NOW + 2500) EQ("LUA-HP-04 het cho an tiep", Used(), "X;X")
Fresh() G.hp = 0 Item(3, 11, 30001001, "X", 5) U.AutoEat(50, 50, 0, NOW) EQ("LUA-HP-05 chet khong an", Used(), "")
Fresh() G.hp = 0 G.mp = 1 Item(4, 12, 30002001, "M", 5) U.AutoEat(50, 50, 0, NOW) EQ("LUA-HP-09 chet khong an mana", Used(), "")
Fresh() G.hp = 100 Item(3, 11, 30001001, "X", 5) U.AutoEat(0, 0, 0, NOW) EQ("LUA-HP-06 nguong 0 = tat", Used(), "")
Fresh() G.mp = 100 Item(3, 11, 30001001, "Mau", 5) Item(4, 12, 30002001, "Mana2", 5) U.AutoEat(0, 50, 0, NOW) EQ("LUA-MP-01 thieu mana chi an mana", Used(), "Mana2")
for _, d in ipairs({ 30001001, 30001999, 30003000, 30003999, 31000000, 31000001, 31000004, 31000005, 31000006 }) do
  Fresh() G.hp = 100 Item(0, 11, d, "Z", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-07 bien dai ma " .. d, Used(), "Z") end
for _, d in ipairs({ 30000999, 30001000, 30002001, 30004000, 31000002, 31000003, 31000007 }) do
  Fresh() G.hp = 100 Item(0, 11, d, "Z", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-08 ngoai dai ma " .. d, Used(), "") end
Fresh() G.hp = 100 Item(0, 11, 20109999, "Huyết Ngọc", 1) Item(1, 12, 30001001, "Z", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-10 (A5) nguyen lieu ten co chu huyet khong phai thuoc", Used(), "Z")
Fresh() G.hp = 100 Item(0, 11, 30001001, "Z", 5) IsNpcShopOpen = function() return true end U._fnMiss = {} U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-11 (A4) dang mo cua hang khong tu an", Used(), "") IsNpcShopOpen = nil
-- ===== Nhặt đồ (GAuto: LOOT) =====
Fresh() G.box = "5,I,101,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-01 boc canh nguoi: mo", G.opened, "5") EQ("LUA-LOOT-02 dang nhat thi tam dung danh", U._lootBusyUntil, NOW + 4000)
Fresh() G.box = "5,I,110,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-03 boc xa: chay toi", G.run, "110,100,0") EQ("LUA-LOOT-04 trang thai", __KL3D_OUT, "NHAT_DI")
Fresh() G.box = "5,I,140,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-05 ngoai pham vi", Cnt("run") + Cnt("open"), 0)
Fresh() G.box = "5,R,101,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-06 khoang san khong phai do roi", Cnt("open"), 0)
Fresh() G.box = "5,I,101,100,0;" for i = 0, 4 do U.AutoLoot(0, "", "", 30, NOW + i * 1300) end EQ("LUA-LOOT-07 toi da 2 lan moi boc", Cnt("open"), 2)
Fresh() G.hp = 0 U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-08 chet khong nhat", Cnt("pickall"), 0)
-- ITEM-02: bọc đang mở, trong bọc có món muốn và không muốn (Bao = tên các món trong bọc)
local cuEA, bao, bam = EnumAction, {}, ""
EnumAction = function(i, t) if t ~= "lootitem" then return cuEA(i, t) end local n = bao[i + 1] if not n then return nil end return { GetID = function() return n.id or (900 + i) end, GetName = function() return VN(n[1]) end, i = i } end
local cuCA = U.ClickAction U.ClickAction = function(a, h) if a.i ~= nil and bao[a.i + 1] then bam = bam .. h .. ":" .. bao[a.i + 1][1] .. ";" if G.nhatRieng then table.remove(bao, a.i + 1) end return true end return cuCA(a, h) end
local function Boc(t) Fresh() bam = "" bao = {} for _, n in ipairs(t) do table.insert(bao, { n }) end G.loot = true U._lootStall = nil U._lootSingleOff = nil G.nhatRieng = true
  LootPacket_Env.this.Hide = function() G.loot = false end end
Boc({ "Ngọc Đỏ" }) U.AutoLoot(1, VN("ngọc"), "", 0, NOW) EQ("LUA-LOOT-09a chi nhat theo DS, bao toan mon muon: nhat het", Cnt("pickall") .. bam, "1")
Boc({ "Ngọc Đỏ", "Rác" }) U.AutoLoot(1, VN("ngọc"), "", 0, NOW) EQ("LUA-LOOT-09b nhat rieng mon muon", Cnt("pickall") .. bam, "0Do:Ngọc Đỏ;") U.AutoLoot(1, VN("ngọc"), "", 0, NOW + 500) EQ("LUA-LOOT-09c con lai toan rac: dong bang", Cnt("pickall") .. tostring(G.loot), "0false")
Boc({ "Ngọc Đỏ", "Rác" }) U.AutoLoot(2, "", VN("rác"), 0, NOW) EQ("LUA-LOOT-10a nhat het tru DS", bam, "Do:Ngọc Đỏ;")
Boc({ "Rác Thải" }) U.AutoLoot(2, "", VN("rác"), 0, NOW) EQ("LUA-LOOT-10b tru DS phai dung ten", Cnt("pickall"), 1) Boc({ "Rác Thải" }) U.AutoLoot(2, "", VN("rác*"), 0, NOW) EQ("LUA-LOOT-10c dau * khop mot phan", Cnt("pickall") .. tostring(G.loot), "0false")
Boc({ "Rác", "Quý" }) U.AutoLoot(1, VN("không có"), "", 0, NOW, VN("quý")) EQ("LUA-LOOT-10d mon bao ve luon duoc nhat", bam, "Do:Quý;")
Boc({ "", "Rác" }) U.AutoLoot(2, "", VN("rác"), 0, NOW) EQ("LUA-LOOT-10e mon chua doc duoc ten thi nhat", bam, "Do:;")
Boc({}) U.AutoLoot(2, "", VN("rác"), 0, NOW) EQ("LUA-LOOT-10f khong doc duoc bao: nhat het, khong huy", Cnt("pickall") .. tostring(U._pendingLootFilter), "1nil")
Fresh() U.AutoLoot(2, "", VN("rác"), 0, NOW) EQ("LUA-LOOT-10g bao chua mo thi khong nhat bua", Cnt("pickall"), 0)
-- nhặt riêng không được 3 lần -> nhặt hết rồi hủy đúng món, đúng số, chỉ ô vừa có đồ
local function Hut() Boc({ "Ngọc", "Rác" }) Item(0, 1, 9, "Rác") G.nhatRieng = false for i = 0, 3 do U.AutoLoot(2, "", VN("rác"), 0, NOW + i * 500) end end
Hut() EQ("LUA-LOOT-11a chuyen sang nhat het", Cnt("pickall") .. tostring(U._lootSingleOff), "1true") Item(1, 2, 9, "Ngọc") Item(2, 3, 9, "Rác") Item(3, 4, 9, "Rác") U.ApplyLootFilter(NOW + 2500)
EQ("LUA-LOOT-11b huy dung 1 mon, khong dung do co san", table.getn(G.dropped) .. tostring(G.bag[0] ~= nil) .. tostring(G.bag[1] ~= nil), "1truetrue")
Hut() Item(2, 3, 9, "Rác") U.ApplyLootFilter(NOW + 9000) EQ("LUA-LOOT-11c qua 4 giay thi khong huy", table.getn(G.dropped), 0)
Hut() Item(2, 3, 9, "") U.ApplyLootFilter(NOW + 2500) EQ("LUA-LOOT-11d chua co ten thi khong huy", table.getn(G.dropped), 0)
Hut() Item(2, 3, 9, "Rác") U._lastPackUpAt = 0 U.PackUpBag(true, NOW + 2000) U.ApplyLootFilter(NOW + 2500) EQ("LUA-LOOT-11e vua sap xep tui thi khong huy", table.getn(G.dropped), 0)
EnumAction = cuEA U.ClickAction = cuCA U._lootSingleOff = nil
-- ===== Hủy, bán =====
Fresh() Item(0, 1, 9, "Cỏ Khô") Item(1, 2, 10102000, "Kiếm Sắt", 1, 0) Item(2, 3, 10113000, "Áo Vải", 1, 0) EQ("LUA-DEL-01 theo ten + do dom, giu vu khi", U.DiscardItems(VN("cỏ khô"), true, true), 2) EQ("LUA-DEL-02 vu khi con", G.bag[1] ~= nil, true)
Fresh() Item(1, 2, 10102000, "Kiếm Sắt", 1, 0) EQ("LUA-DEL-03 khong giu vu khi", U.DiscardItems("", true, false), 1)
Fresh() Item(1, 2, 10113000, "Áo", 1, 0) EQ("LUA-DEL-04 danh sach rong khong huy", U.DiscardItems("", false, false), 0)
Fresh() Item(1, 2, 20109999, "Nguyên Liệu Quý", 1, 0) EQ("LUA-DEL-05 (A2) pham chat 0 khong phai trang bi thi khong huy", U.DiscardItems("", true, false), 0)
Fresh() Item(1, 2, 9, "Cỏ Khô") U.SellItems(VN("cỏ khô")) EQ("LUA-SELL-01 shop dong khong ban", __KL3D_OUT .. Used(), "NOSHOP")
DataPool.IsNpcShopOpen = function() return true end U._fnMiss = {}
Fresh() Item(1, 2, 9, "Cỏ Khô") Item(2, 3, 9, "Ngọc") U.SellItems(VN("cỏ khô")) EQ("LUA-SELL-02 shop mo: chi ban do trong DS", __KL3D_OUT .. ";" .. Used(), "1|" .. VN("Cỏ Khô") .. " x 1;" .. VN("Cỏ Khô"))
Fresh() Item(1, 2, 9, "Cỏ Khô Quý") U.SellItems(VN("cỏ khô")) EQ("LUA-SELL-03 phai dung ten", __KL3D_OUT .. Used(), "0")
Fresh() Item(1, 2, 9, "Cỏ Khô") U.SellItems(VN("cỏ*"), VN("cỏ khô")) EQ("LUA-SELL-04 mon bao ve khong ban", __KL3D_OUT .. Used(), "0")
Fresh() for i = 0, 6 do Item(i, i + 1, 9, "Cỏ Khô") end EQ("LUA-SELL-05 toi da N mon moi lan", U.SellItems(VN("cỏ khô"), "", 5), 5)
Fresh() Item(1, 2, 9, "Cỏ Khô") Item(2, 3, 9, "Cỏ Khô") KL3D_ShopSell = function(i) table.insert(G.used, "o" .. i) return "ERR" end EQ("LUA-SELL-06 Core bao loi thi khong tinh la ban", U.SellItems(VN("cỏ khô")) .. Used(), "0o1;o2") KL3D_ShopSell = nil
Fresh() Item(1, 2, 10102000, "Kiếm Sắt", 1, 0) EQ("LUA-DEL-06 mon bao ve khong huy du la do dom", U.DiscardItems("", true, false, VN("kiếm*")), 0)
Fresh() Item(1, 2, 9, "Cỏ Khô Quý") EQ("LUA-DEL-07 huy phai dung ten", U.DiscardItems(VN("cỏ khô"), false, false), 0)
NpcShop = { RepairAll = function() Inc("repair") end } Fresh() U.AutoRepairAll(NOW) EQ("LUA-REPAIR-01 (N3) tu sua do khi shop mo (ham nam trong DataPool)", Cnt("repair"), 1)
DataPool.IsNpcShopOpen = nil U._fnCache = {}
-- ===== Chết / hồi sinh (GAuto: DEATH) =====
Fresh() U.HandleDeath(0, true, 20, NOW) EQ("LUA-DIE-01 song", __KL3D_OUT, "ALIVE")
Fresh() G.hp = 0 U.HandleDeath(0, true, 20, NOW) EQ("LUA-DIE-02 moi chet", __KL3D_OUT, "DEAD") U.HandleDeath(0, true, 20, NOW + 19999) EQ("LUA-DIE-03 chua du giay", __KL3D_OUT, "DEAD")
U.HandleDeath(0, true, 20, NOW + 20000) EQ("LUA-DIE-04 du giay thi thoat xac", __KL3D_OUT .. Cnt("relive"), "RELEASE1") U.HandleDeath(0, true, 20, NOW + 21000) EQ("LUA-DIE-05 khong goi don dap", Cnt("relive"), 1)
G.hp = 10 U.HandleDeath(0, true, 20, NOW + 30000) EQ("LUA-DIE-06 bao da song lai", __KL3D_OUT, "REVIVED")
Fresh() G.hp = 0 for i = 0, 100 do U.HandleDeath(0, false, 20, NOW + i * 1000) end EQ("LUA-DIE-07 bo tich thi nam yen", Cnt("relive"), 0)
-- ===== Tổ đội =====
Fresh() G.inv = { "La", "Ban" } EQ("LUA-PT-01 chi nhan nguoi trong DS", U.AutoAcceptTeam("Ban, Khac", NOW) .. G.agree, "OK|Ban1")
Fresh() G.inv = { "La" } EQ("LUA-PT-02 nguoi la: bo qua", U.AutoAcceptTeam("Ban", NOW) .. Cnt("agree"), "BO_QUA|nguoi la:La0")
Fresh() G.inv = { "Bancu" } EQ("LUA-PT-03 phai khop ca ten", U.AutoAcceptTeam("Ban", NOW) .. Cnt("agree"), "BO_QUA|nguoi la:Bancu0")
Fresh() G.inv = { "Ban" } G.team = 2 EQ("LUA-PT-04 da co doi", U.AutoAcceptTeam("Ban", NOW), "BO_QUA|da co doi")
Fresh() EQ("LUA-PT-05 khong co loi moi", U.AutoAcceptTeam("Ban", NOW), "KHONG_CO")
Fresh() Player.IsLeader = function() return 1 end DataPool.GetApplyMemberCount = function() return 1 end DataPool.GetApplyMemberInfo = function() return "Ban", 0, 80 end Player.SendAgreeJoinTeam_Apply = function() Inc("allow") end
U.RunTeamHelper(false, 0, false, "", true, "", "", false, "", NOW) EQ("LUA-PT-06 (L5) doi truong duyet don xin vao (Player:IsLeader)", Cnt("allow"), 1)
-- ===== Đánh quái (GAuto: AIModes) =====
Fresh() EQ("LUA-FIGHT-01 tu do: bat danh", Fight() .. G.train, "TRAIN1")
Fresh() G.hp = 0 EQ("LUA-FIGHT-02 chet", Fight(), "DEAD")
Fresh() G.x = 130 EQ("LUA-FIGHT-03 ngoai ban kinh: ve bai", string.sub(Fight({ r = 20, map = 0, x = 100, y = 100 }), 1, 6) .. G.train, "LENBAI0")
Fresh() G.x = 120 EQ("LUA-FIGHT-04 dung bien ban kinh: danh", Fight({ r = 20, map = 0, x = 100, y = 100 }), "TRAIN")
Fresh() G.sc = 5 EQ("LUA-FIGHT-05 khac map: ve bai", string.sub(Fight({ r = 20, map = 0, x = 100, y = 100 }), 1, 6), "LENBAI")
Fresh() EQ("LUA-FIGHT-06 chi pet danh", Fight({ pet = true }) .. G.train, "TRAIN0")
Fresh() Mob(7, 105, 100, 50, "Sói") Mob(8, 101, 100, 50, "Hổ") EQ("LUA-FIGHT-07 uu tien", Fight({ uu = "sói" }) .. G.talk .. G.train, "TRAIN71")
Fresh() Mob(7, 105, 100, 50, "Sói") Mob(8, 101, 100, 50, "Hổ") EQ("LUA-FIGHT-08 thu tu uu tien", Fight({ uu = "hổ|sói" }) .. G.talk, "TRAIN8")
Fresh() Mob(7, 101, 100, 0, "Sói") EQ("LUA-FIGHT-09 bo xac chet", Fight({ uu = "sói" }) .. tostring(G.talk), "TRAINnil")
Fresh() Mob(7, 125, 100, 50, "Sói") EQ("LUA-FIGHT-10 ngoai tam danh", Fight({ uu = "sói" }) .. tostring(G.talk), "TRAINnil")
Fresh() Mob(7, 101, 100, 50, "Sói") Mob(8, 105, 100, 50, "Hổ") G.target = "7|101|100|" .. VN("Sói") EQ("LUA-FIGHT-11 dang danh con Bo qua: doi con", Fight({ bo = "sói" }) .. G.talk, "TRAIN8")
Fresh() Mob(7, 101, 100, 50, "Sói") G.target = "7|101|100|" .. VN("Sói") EQ("LUA-FIGHT-12 chi con Bo qua: ngung", Fight({ bo = "sói" }) .. G.train, "TIM_QUAI0")
Fresh() EQ("LUA-FIGHT-13 theo ten, khong thay: ngung", Fight({ ten = "Sói" }) .. G.train, "TIM_QUAI0")
Fresh() Mob(7, 101, 100, 50, "Sói") EQ("LUA-FIGHT-14 theo ten: nham dung con", Fight({ ten = "Sói" }) .. G.talk, "TRAIN7")
Fresh() Fight({ ten = "Sói" }) Mob(7, 101, 100, 50, "Sói") Fight({ ten = "Sói" }) EQ("LUA-FIGHT-17 (L7) theo ten, thay quai thi bat danh", G.train, 1)
Fresh() Mob(7, 101, 100, 50, "Hổ") Fight({ ten = "Sói", gom = 3 }) EQ("LUA-FIGHT-18 (L8) gom quai van phai theo ten", tostring(G.talk), "nil")
Fresh() Mob(1, 101, 100, 50, "A") Mob(2, 102, 100, 50, "B") Mob(3, 103, 100, 50, "C") U._gomIdx = 0 local s = "" for i = 1, 4 do Fight({ gom = 2 }) s = s .. G.talk end EQ("LUA-FIGHT-15 gom 2 con gan nhat, xoay vong", s, "1212")
Fresh() U._lootBusyUntil = NOW + 5000 EQ("LUA-FIGHT-16 dang nhat do", Fight(), "NHAT")
-- ===== Khác =====
Fresh() G.point = 5 U.AutoAddStats(1, NOW) EQ("LUA-STAT-01 cong het vao cuong luc", G.attr, "5,0,0,0,0") U.AutoAddStats(5, NOW + 10000) EQ("LUA-STAT-02 than phap", G.attr, "0,0,0,0,5")
Fresh() G.attr = nil U.AutoAddStats(1, NOW) EQ("LUA-STAT-03 khong con diem", G.attr, nil)
Fresh() Item(4, 5, 9, "Đại Hoàn Đan", 2) EQ("LUA-ITEM-01 dung theo ten", U.UseItemByName(VN("hoàn đan")) .. Used(), "OK" .. VN("Đại Hoàn Đan")) EQ("LUA-ITEM-02 khong co", U.UseItemByName("zzz"), "NO_ITEM") EQ("LUA-ITEM-03 ten rong", U.UseItemByName(""), "EMPTY")
Fresh() U._lastPackUpAt = 0 EQ("LUA-BAG-01 xep tui", U.PackUpBag(false, NOW), "OK") EQ("LUA-BAG-02 cach 60 giay", U.PackUpBag(false, NOW + 59999), "CHO") EQ("LUA-BAG-03 du 60 giay", U.PackUpBag(false, NOW + 60000), "OK") EQ("LUA-BAG-04 bam tay khong cho", U.PackUpBag(true, NOW + 60001), "OK")
Fresh() Item(0, 1, 9, "A") Item(59, 2, 9, "B") local u, m = U.BagUsage() EQ("LUA-BAG-05 dem o", u .. "/" .. m, "2/60")
Fresh() EQ("LUA-CITY-01 du mau", U.HealAndRepairAtCity(100, 100, NOW), "FULL") EQ("LUA-CITY-02 ngoai thanh", (function() G.sc = 30 return U.HealAndRepairAtCity(10, 10, NOW) end)(), "NOT_CITY") G.sc = 0 EQ("LUA-CITY-03 thieu mau: di tri lieu", U.HealAndRepairAtCity(64, 100, NOW), "DI_HEAL")
Fresh() EQ("LUA-CITY-04 (N11) mau 80% van tri lieu khi ve thanh", U.HealAndRepairAtCity(80, 100, NOW, 95), "DI_HEAL")
-- ===== ITEM-01: chặn mất đồ =====
for _, v in ipairs({ { 20109999, "Huyết Ngọc" }, { 30504141, "Bát Quái Kim Đan - Thiên" }, { 30001000, "Ngân Phiếu" }, { 30402045, "Bí Kíp Huyết Tế" } }) do
  Fresh() G.hp = 100 G.mp = 10 Item(0, 11, v[1], v[2]) U.AutoEat(50, 50, 0, NOW) EQ("LUA-ITEM-01 khong an ma " .. v[1], Used(), "") end
for _, v in ipairs({ { 31000005, "hp" }, { 31000006, "hp" }, { 31000007, "mp" }, { 31000002, "mp" } }) do
  Fresh() G[v[2]] = 10 Item(0, 11, v[1], "Z") U.AutoEat(50, 50, 0, NOW) EQ("LUA-ITEM-02 thieu " .. v[2] .. " thi an " .. v[1], Used(), "Z")
  Fresh() G[v[2] == "hp" and "mp" or "hp"] = 10 Item(0, 11, v[1], "Z") U.AutoEat(50, 50, 0, NOW) EQ("LUA-ITEM-03 khong thieu " .. v[2] .. " thi khong an " .. v[1], Used(), "") end
Fresh() G.hp = 100 Item(0, 11, 0, "Kim Đan Hồ Lô") U.AutoEat(50, 0, 0, NOW) EQ("LUA-ITEM-04a khong doc duoc ma: dung ten day du thi an", Used(), VN("Kim Đan Hồ Lô"))
Fresh() G.hp = 100 Item(0, 11, 0, "Bát Quái Kim Đan") U.AutoEat(50, 0, 0, NOW) EQ("LUA-ITEM-04b khong doc duoc ma: ten gan giong thi khong an", Used(), "")
GetItemDesc = function() return VN("Kim Đan Hồ Lô, hồi huyết") end
Fresh() G.hp = 100 Item(0, 11, 0, "Đá") U.AutoEat(50, 0, 0, NOW) EQ("LUA-ITEM-04c khong xet mo ta", Used(), "") GetItemDesc = nil
for _, w in ipairs({ "NpcShop_Env", "Shop_Env", "CityShop_Env", "Bank_Env" }) do
  for _, v in ipairs({ true, 1 }) do
    Fresh() G.hp = 100 G.mp = 10 Item(0, 11, 31000005, "K", 5) Item(1, 12, 31000007, "N", 5) _G[w] = { this = { IsVisible = function() return v end } }
    U.AutoEat(50, 50, 0, NOW) U.AutoEat(50, 50, 0, NOW, true) EQ("LUA-ITEM-05a " .. w .. " mo (" .. tostring(v) .. "): khong an", Used(), "")
    EQ("LUA-ITEM-05b " .. w .. " mo: khong dung do theo gio", U.UseItemByName("K") .. Used(), "SHOP_OPEN") end
  for _, v in ipairs({ false, 0 }) do
    Fresh() G.hp = 100 Item(0, 11, 31000005, "K", 5) _G[w] = { this = { IsVisible = function() return v end } }
    U.AutoEat(50, 0, 0, NOW) EQ("LUA-ITEM-05c " .. w .. " dong (" .. tostring(v) .. "): an binh thuong", Used(), "K") end
  _G[w] = nil end
Fresh() Item(0, 11, 9, "K", 5) EQ("LUA-ITEM-05d khong mo gi: do theo gio dung duoc", U.UseItemByName("K"), "OK")
for _, v in ipairs({ { 31000005, "Kim Đan Hồ Lô" }, { 10102012, "Cuốc Khai Khoáng" }, { 10102013, "Liềm Hái Thuốc" }, { 10100031, "Cần Câu Cá" }, { 10100032, "Thái Công Điếu" }, { 10124001, "Thời Trang" }, { 10141001, "Ngựa" }, { 10155001, "Ám Khí" }, { 0, "Chưa Biết" }, { 10113000, "" }, { 70500001, "Bạch Trang Trảo" } }) do
  Fresh() Item(0, 2, v[1], v[2], 1, 0) EQ("LUA-ITEM-06 pham chat 0 khong huy: ma " .. v[1] .. (v[2] == "" and " (chua co ten)" or ""), U.DiscardItems("", true, false), 0) end
for _, d in ipairs({ 10110000, 10115000, 10120000, 10123000, 10440000, 10445000, 10450000, 10453000, 10570000, 10573000 }) do
  Fresh() Item(0, 2, d, "Z", 1, 0) EQ("LUA-ITEM-07a trang bi dom thi huy: ma " .. d, U.DiscardItems("", true, true), 1) end
for _, d in ipairs({ 10100000, 10108000, 10404001, 10430000, 10436000 }) do
  Fresh() Item(0, 2, d, "Bạch Vũ", 1, 0) EQ("LUA-ITEM-07b giu vu khi theo ma " .. d, U.DiscardItems("", true, true), 0) EQ("LUA-ITEM-07c khong tich giu thi huy " .. d, U.DiscardItems("", true, false), 1) end
Fresh() Item(0, 2, 10113000, "Áo", 1, 1) EQ("LUA-ITEM-07d pham chat khac 0 khong huy", U.DiscardItems("", true, false), 0)
-- ===== HEAL-01: không uống thuốc khi cưỡi ngựa =====
local mount = -1
GetMountID = function() return mount end
local function Hai() Fresh() G.hp = 100 G.mp = 10 Item(0, 11, 31000005, "K", 5) Item(1, 12, 31000007, "N", 5) end
Hai() mount = 7 U.AutoEat(50, 50, 0, NOW) EQ("LUA-HEAL-01 cuoi ngua khong uong", Used(), "")
mount = -1 U.AutoEat(50, 50, 0, NOW + 100) EQ("LUA-HEAL-02 xuong ngua uong ngay", Used(), "K;N")
Hai() mount = 7 U.AutoEat(50, 50, 0, NOW, true) EQ("LUA-HEAL-03 nut Hoi phuc khi cuoi ngua", Used() .. "|" .. tostring(__KL3D_OUT), "|MOUNTED")
Hai() G.hp = 1000 G.mp = 500 mount = 7 U.AutoEat(50, 50, 0, NOW, true) EQ("LUA-HEAL-03b mau day thi khong bao cuoi ngua", __KL3D_OUT, "")
local stT = U._useState.THUOC
local m0 = stT.method
local function Hong(kind, n)
  local uk = (kind == "pet") and "PET" or "THUOC"
  local st = U._useState[uk]
  for k = 1, n do U._pendingUse = { [kind] = { useKind = uk, slot = 0, itemId = 11, num = 5, hp = 10, mp = 2, t = NOW, m = st.method, name = "K" } } NOW = NOW + 1600 U.VerifyUse(NOW) end end
Hai() mount = 7 stT.confirmed = true stT.fails = 0 Hong("hp", 5) EQ("LUA-HEAL-04 dang cuoi ngua khong doi cach bam", stT.method .. tostring(stT.confirmed), m0 .. "true")
Hai() mount = -1 stT.confirmed = true stT.fails = 0 Hong("pet", 5) EQ("LUA-HEAL-05 do an thu khong lam doi cach bam", stT.method .. tostring(stT.confirmed), m0 .. "true")
Hai() stT.confirmed = true stT.fails = 0 Hong("hp", 2) EQ("LUA-HEAL-06a hong 2 lan van giu", stT.method, m0) Hong("hp", 1) EQ("LUA-HEAL-06b hong 3 lan thi do cach khac", stT.method, math.mod(m0, 5) + 1)
stT.method = m0 stT.confirmed = true stT.fails = 0
Hai() mount = 0 U.AutoEat(50, 0, 0, NOW) EQ("LUA-HEAL-07a ma ngua 0 la dang cuoi", Used(), "")
Hai() GetMountID = nil U.AutoEat(50, 0, 0, NOW) EQ("LUA-HEAL-07b khong co ham GetMountID thi uong binh thuong", Used(), "K")
-- ===== FIT-08: FitVisInfo =====
local cuFitDb = KL3D_FitVisInfo
KL3D_FitVisInfo = nil
EQ("LUA-FIT-01 Core cu", U.FitVisInfo("221,250"), "CORE_CU")
KL3D_FitVisInfo = function(csv) return csv == "221,250" and "07" or "", "OK" end
EQ("LUA-FIT-02 OK", U.FitVisInfo("221,250"), "OK:07")
KL3D_FitVisInfo = function() return "", "CHUA_SAN_SANG" end
EQ("LUA-FIT-03 loi", U.FitVisInfo("221"), "TAT:CHUA_SAN_SANG")
KL3D_FitVisInfo = cuFitDb
print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)
