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
for _, d in ipairs({ 30001000, 30001999, 30003000, 30003999, 31000001, 31000005 }) do
  Fresh() G.hp = 100 Item(0, 11, d, "Z", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-07 bien dai ma " .. d, Used(), "Z") end
for _, d in ipairs({ 30000999, 30004000, 31000006 }) do
  Fresh() G.hp = 100 Item(0, 11, d, "Z", 5) U.AutoEat(50, 0, 0, NOW) EQ("LUA-HP-08 ngoai dai ma " .. d, Used(), "") end
Fresh() G.hp = 100 Item(0, 11, 20109999, "Huyết Ngọc", 1) Item(1, 12, 30001001, "Z", 5) U.AutoEat(50, 0, 0, NOW) KD("A5 nguyen lieu ten co chu huyet khong phai thuoc", Used(), "Z")
Fresh() G.hp = 100 Item(0, 11, 30001001, "Z", 5) IsNpcShopOpen = function() return true end U._fnMiss = {} U.AutoEat(50, 0, 0, NOW) KD("A4 dang mo cua hang khong tu an (tranh ban nham)", Used(), "") IsNpcShopOpen = nil
-- ===== Nhặt đồ (GAuto: LOOT) =====
Fresh() G.box = "5,I,101,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-01 boc canh nguoi: mo", G.opened, "5") EQ("LUA-LOOT-02 dang nhat thi tam dung danh", U._lootBusyUntil, NOW + 4000)
Fresh() G.box = "5,I,110,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-03 boc xa: chay toi", G.run, "110,100,0") EQ("LUA-LOOT-04 trang thai", __KL3D_OUT, "NHAT_DI")
Fresh() G.box = "5,I,140,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-05 ngoai pham vi", Cnt("run") + Cnt("open"), 0)
Fresh() G.box = "5,R,101,100,0;" U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-06 khoang san khong phai do roi", Cnt("open"), 0)
Fresh() G.box = "5,I,101,100,0;" for i = 0, 4 do U.AutoLoot(0, "", "", 30, NOW + i * 1300) end EQ("LUA-LOOT-07 toi da 2 lan moi boc", Cnt("open"), 2)
Fresh() G.hp = 0 U.AutoLoot(0, "", "", 30, NOW) EQ("LUA-LOOT-08 chet khong nhat", Cnt("pickall"), 0)
Fresh() Item(0, 1, 9, "Cu", 1) U.AutoLoot(1, VN("ngọc"), "", 0, NOW) Item(1, 2, 9, "Ngọc Đỏ") Item(2, 3, 9, "Rác") U.ApplyLootFilter() EQ("LUA-LOOT-09 chi nhat theo DS: vut do la", table.concat(G.dropped, ","), "2")
Fresh() U.AutoLoot(2, "", VN("rác"), 0, NOW) Item(1, 2, 9, "Ngọc Đỏ") Item(2, 3, 9, "Rác") U.ApplyLootFilter() EQ("LUA-LOOT-10 nhat het tru DS", table.concat(G.dropped, ","), "2")
Fresh() Item(0, 1, 9, "Rác") U.AutoLoot(2, "", VN("rác"), 0, NOW) U.ApplyLootFilter() EQ("LUA-LOOT-11 khong dung do co san", table.concat(G.dropped, ","), "")
Fresh() U.AutoLoot(1, VN("ngọc"), "", 0, NOW) Item(1, 2, 9, "") U.ApplyLootFilter() KD("R8 chua doc duoc ten thi khong vut", table.concat(G.dropped, ","), "")
-- ===== Hủy, bán =====
Fresh() Item(0, 1, 9, "Cỏ Khô") Item(1, 2, 9, "Kiếm Sắt", 1, 0) Item(2, 3, 9, "Áo Vải", 1, 0) EQ("LUA-DEL-01 theo ten + do dom, giu vu khi", U.DiscardItems(VN("cỏ khô"), true, true), 2) EQ("LUA-DEL-02 vu khi con", G.bag[1] ~= nil, true)
Fresh() Item(1, 2, 9, "Kiếm Sắt", 1, 0) EQ("LUA-DEL-03 khong giu vu khi", U.DiscardItems("", true, false), 1)
Fresh() Item(1, 2, 9, "Áo", 1, 0) EQ("LUA-DEL-04 danh sach rong khong huy", U.DiscardItems("", false, false), 0)
Fresh() Item(1, 2, 9, "Nguyên Liệu Quý", 1, 0) KD("A2 do pham chat 0 khong phai trang bi thi khong huy", U.DiscardItems("", true, false), 0)
Fresh() Item(1, 2, 9, "Cỏ Khô") U.SellItems(VN("cỏ khô")) EQ("LUA-SELL-01 shop dong khong ban", __KL3D_OUT .. Used(), "NOSHOP")
DataPool.IsNpcShopOpen = function() return true end U._fnMiss = {}
Fresh() Item(1, 2, 9, "Cỏ Khô") Item(2, 3, 9, "Ngọc") U.SellItems(VN("cỏ khô")) EQ("LUA-SELL-02 shop mo: chi ban do trong DS", __KL3D_OUT .. Used(), "1" .. VN("Cỏ Khô"))
NpcShop = { RepairAll = function() Inc("repair") end } Fresh() U.AutoRepairAll(NOW) KD("N3 tu sua do khi shop mo (ham nam trong DataPool)", Cnt("repair"), 1)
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
U.RunTeamHelper(false, 0, false, "", true, "", "", false, "", NOW) KD("N6 doi truong duyet don xin vao (Player:IsLeader)", Cnt("allow"), 1)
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
Fresh() Fight({ ten = "Sói" }) Mob(7, 101, 100, 50, "Sói") Fight({ ten = "Sói" }) KD("R7 theo ten, thay quai thi bat danh", G.train, 1)
Fresh() Mob(7, 101, 100, 50, "Hổ") Fight({ ten = "Sói", gom = 3 }) KD("R7b gom quai van phai theo ten", tostring(G.talk), "nil")
Fresh() Mob(1, 101, 100, 50, "A") Mob(2, 102, 100, 50, "B") Mob(3, 103, 100, 50, "C") U._gomIdx = 0 local s = "" for i = 1, 4 do Fight({ gom = 2 }) s = s .. G.talk end EQ("LUA-FIGHT-15 gom 2 con gan nhat, xoay vong", s, "1212")
Fresh() U._lootBusyUntil = NOW + 5000 EQ("LUA-FIGHT-16 dang nhat do", Fight(), "NHAT")
-- ===== Khác =====
Fresh() G.point = 5 U.AutoAddStats(1, NOW) EQ("LUA-STAT-01 cong het vao cuong luc", G.attr, "5,0,0,0,0") U.AutoAddStats(5, NOW + 10000) EQ("LUA-STAT-02 than phap", G.attr, "0,0,0,0,5")
Fresh() G.attr = nil U.AutoAddStats(1, NOW) EQ("LUA-STAT-03 khong con diem", G.attr, nil)
Fresh() Item(4, 5, 9, "Đại Hoàn Đan", 2) EQ("LUA-ITEM-01 dung theo ten", U.UseItemByName(VN("hoàn đan")) .. Used(), "OK" .. VN("Đại Hoàn Đan")) EQ("LUA-ITEM-02 khong co", U.UseItemByName("zzz"), "NO_ITEM") EQ("LUA-ITEM-03 ten rong", U.UseItemByName(""), "EMPTY")
Fresh() U._lastPackUpAt = 0 EQ("LUA-BAG-01 xep tui", U.PackUpBag(false, NOW), "OK") EQ("LUA-BAG-02 cach 60 giay", U.PackUpBag(false, NOW + 59999), "CHO") EQ("LUA-BAG-03 du 60 giay", U.PackUpBag(false, NOW + 60000), "OK") EQ("LUA-BAG-04 bam tay khong cho", U.PackUpBag(true, NOW + 60001), "OK")
Fresh() Item(0, 1, 9, "A") Item(59, 2, 9, "B") local u, m = U.BagUsage() EQ("LUA-BAG-05 dem o", u .. "/" .. m, "2/60")
Fresh() EQ("LUA-CITY-01 du mau", U.HealAndRepairAtCity(100, 100, NOW), "FULL") EQ("LUA-CITY-02 ngoai thanh", (function() G.sc = 30 return U.HealAndRepairAtCity(10, 10, NOW) end)(), "NOT_CITY") G.sc = 0 EQ("LUA-CITY-03 thieu mau: di tri lieu", U.HealAndRepairAtCity(64, 100, NOW), "DI_HEAL")
Fresh() KD("N11 mau 80% van tri lieu khi ve thanh", U.HealAndRepairAtCity(80, 100, NOW), "DI_HEAL")
print("TONG dat " .. OKN .. " hong " .. BADN .. " da_biet " .. KDN)
