# Danh sách testcase KT-01 và kết quả lần chạy gần nhất

File này do `tests/run_tests.py --ra` sinh ra, không sửa tay. Kết quả: DAT = đúng như mong đợi, DA_BIET = lỗi thật của Auto đã ghi trong REVIEW KT-01, HONG = sai.

## BUILD host: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD gui: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD bridge: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD core: DAT (đạt 1, hỏng 0, đã biết 0)


## CSHARP don vi: DAT (đạt 57, hỏng 0, đã biết 1)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | GUI-ENC-01 256 byte di ve khong mat | DAT |
| 2 | GUI-ENC-02 du 134 chu Viet | DAT |
| 3 | GUI-ENC-03 mot chu mot byte | DAT |
| 4 | GUI-ENC-04 ky tu la thanh ? | DAT |
| 5 | GUI-LUA-01 thoat nhay kep | DAT |
| 6 | GUI-LUA-02 thoat gach cheo | DAT |
| 7 | GUI-LUA-03 xuong dong thanh dau phay | DAT |
| 8 | GUI-LUA-04 null | DAT |
| 9 | GUI-INI-01 ghi roi doc lai | DAT |
| 10 | GUI-INI-02 ghi roi doc lai | DAT |
| 11 | GUI-INI-03 ghi roi doc lai | DAT |
| 12 | GUI-INI-04 ghi roi doc lai | DAT |
| 13 | R12 duong dan co \n ghi roi doc lai: co [D:\ | DA_BIET |
| 14 | GUI-MOB-01 gop dong, bo dau / | DAT |
| 15 | GUI-MOB-02 dem | DAT |
| 16 | GUI-MAP-01 ma map | DAT |
| 17 | GUI-MAP-02 chu la | DAT |
| 18 | GUI-MAP-03 rong | DAT |
| 19 | GUI-CROP-01 bo cap | DAT |
| 20 | GUI-CROP-02 ten cu | DAT |
| 21 | GUI-ARG-01 tham so co nhay | DAT |
| 22 | GUI-ARG-02 khong tham so | DAT |
| 23 | GUI-NUM-01 rut gon | DAT |
| 24 | GUI-SKILL-01 ky nang ghi roi doc | DAT |
| 25 | GUI-SKILL-02 dong hong bi bo | DAT |
| 26 | GUI-QB-01 thu tu Q bang du, khong trung | DAT |
| 27 | GUI-IDLE-01 cho hop le | DAT |
| 28 | GUI-IDLE-02 trong cho kem viec khac | DAT |
| 29 | GUI-IDLE-03 dang danh | DAT |
| 30 | GUI-STOP-01 xong viec khong bao loi | DAT |
| 31 | GUI-STOP-02 dung vi loi thi bao | DAT |
| 32 | GUI-Q12-01 dem hom nay, so am ve 0 | DAT |
| 33 | GUI-Q12-02 sang ngay moi ve 0 | DAT |
| 34 | GUI-TAB-01 AcBaPhaiItems khop so dong | DAT |
| 35 | GUI-TAB-01 AcTacMapItems khop so dong | DAT |
| 36 | GUI-ERR-01 gop loi giong nhau (khac so) | DAT |
| 37 | GUI-ERR-02 che ten Windows | DAT |
| 38 | GUI-ERR-03 truoc 5 phut van gop | DAT |
| 39 | GUI-ERR-04 qua 5 phut ghi lai | DAT |
| 40 | GUI-ERR-05 ghi so lan lap | DAT |
| 41 | GUI-ERR-06 nhan may giu nguyen | DAT |
| 42 | GUI-ERR-07 xoa log cu hon 7 ngay | DAT |
| 43 | GUI-ERR-08 khong dong toi file khac | DAT |
| 44 | GUI-PACK-01 ten file bo dau | DAT |
| 45 | GUI-PACK-02 chi lay log trong han | DAT |
| 46 | GUI-PACK-03 che tai khoan (hoa/thuong) | DAT |
| 47 | GUI-PACK-04 che ten Windows | DAT |
| 48 | GUI-ACC-01 ma hoa DPAPI | DAT |
| 49 | GUI-ACC-02 giai lai | DAT |
| 50 | GUI-ACC-03 du lieu hong tra null | DAT |
| 51 | GUI-ACC-04 luu roi doc, khong bi chen dong | DAT |
| 52 | GUI-ACC-05 file khong co mat khau tho | DAT |
| 53 | GUI-DIR-01 bo BinRelease | DAT |
| 54 | GUI-ACC-06 sai mat khau thi dung han | DAT |
| 55 | GUI-ACC-07 may chu day thi thu lai | DAT |
| 56 | GUI-SRV-01 doc cum va may chu | DAT |
| 57 | GUI-SRV-02 file that cua game co may chu | DAT |
| 58 | GUI-CFG-01 lenh cau hinh vua vung nho chung (32760 byte) | DAT |

## LUA bien dich bang LuaPlus cua game: DAT (đạt 21, hỏng 0, đã biết 0)


## STATIC hop dong GUI-Lua: DAT (đạt 6, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | HD-01 ham/bang Lua ma GUI goi deu ton tai (257 cho) | DAT |
| 2 | HD-02 khoa cau hinh GUI ghi deu co module doc (94 khoa) | DAT |
| 3 | HD-03 ma dung *_DUNG* tu Lua deu duoc GUI xu ly (36 ma) | DAT |
| 4 | HD-04 trang thai cho phep dung im con ton tai trong Lua (13) | DAT |
| 5 | HD-05 moi file Lua deu duoc nap | DAT |
| 6 | HD-06 ham KL3D_* Lua goi deu co trong Core (34 ham) | DAT |

## STATIC du lieu = GAuto: DAT (đạt 10, hỏng 0, đã biết 1)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | DL-01 GAutoSpecs.AutoPaths = GAuto (506 dong) | DAT |
| 2 | DL-02 GAutoSpecs.RunFastTN = GAuto (10 dong) | DAT |
| 3 | DL-03 GAutoSpecs.TrongTrot = GAuto (20 dong) | DAT |
| 4 | DL-04 GAutoSpecs.KhoangDuoc = GAuto (855 dong) | DAT |
| 5 | DL-05 ATAB du so dong (242) | DAT |
| 6 | DL-06 dai ma thuoc HP phu het 30 mon cua GAuto | DAT |
| 7 | DL-07 dai ma thuoc MP phu het 30 mon cua GAuto | DAT |
| 8 | R11 bang thuoc HPItems/MPItems/Maps cua GAuto da duoc xuat sang Lua: file du lieu thieu 3 bang nen AutoEat phai do theo chu | DA_BIET |
| 9 | LUA-MAP-01 khong con map 521 | DAT |
| 10 | LUA-MAP-02 bang phai: Duong Mon 495, Man Da 184 | DAT |
| 11 | DL-08 toa do cong khong am | DAT |

## STATIC tu kiem lint: DAT (đạt 9, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | lint bat: dung # cua Lua 5.1 | DAT |
| 2 | lint bat: dung % cua Lua 5.1 | DAT |
| 3 | lint bat: thieu end | DAT |
| 4 | lint bat: goi ham khong ton tai | DAT |
| 5 | lint bat: goi local truoc khi khai bao | DAT |
| 6 | lint bat: khai bao trung ham | DAT |
| 7 | lint bat: bien cuc bo thua | DAT |
| 8 | lint bat: ham khong ai goi | DAT |
| 9 | lint bat: goi ham Core khong dang ky | DAT |

## LUA don vi ui_helpers: DAT (đạt 182, hỏng 0, đã biết 5)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | LUA-TXT-01 rong | DAT |
| 2 | LUA-TXT-02 ASCII giu nguyen | DAT |
| 3 | LUA-TXT-03 moi chu Viet = 1 byte | DAT |
| 4 | LUA-TXT-04 hoa = thuong | DAT |
| 5 | LUA-TXT-05 nil an toan | DAT |
| 6 | LUA-TXT-06 tach danh sach, bo trong | DAT |
| 7 | LUA-TXT-07 danh sach rong khong khop | DAT |
| 8 | LUA-TXT-08 ky tu dac biet la chu thuong | DAT |
| 9 | LUA-CD-01 lan dau san sang | DAT |
| 10 | LUA-CD-02 bien duoi | DAT |
| 11 | LUA-CD-03 dung bien | DAT |
| 12 | LUA-CD-04 dong ho quay vong | DAT |
| 13 | LUA-HP-01 duoi nguong thi an | DAT |
| 14 | LUA-HP-02 dung nguong khong an | DAT |
| 15 | LUA-HP-03 cho 2,5 giay | DAT |
| 16 | LUA-HP-04 het cho an tiep | DAT |
| 17 | LUA-HP-05 chet khong an | DAT |
| 18 | LUA-HP-09 chet khong an mana | DAT |
| 19 | LUA-HP-06 nguong 0 = tat | DAT |
| 20 | LUA-MP-01 thieu mana chi an mana | DAT |
| 21 | LUA-HP-07 bien dai ma 30001001 | DAT |
| 22 | LUA-HP-07 bien dai ma 30001999 | DAT |
| 23 | LUA-HP-07 bien dai ma 30003000 | DAT |
| 24 | LUA-HP-07 bien dai ma 30003999 | DAT |
| 25 | LUA-HP-07 bien dai ma 31000000 | DAT |
| 26 | LUA-HP-07 bien dai ma 31000001 | DAT |
| 27 | LUA-HP-07 bien dai ma 31000004 | DAT |
| 28 | LUA-HP-07 bien dai ma 31000005 | DAT |
| 29 | LUA-HP-07 bien dai ma 31000006 | DAT |
| 30 | LUA-HP-08 ngoai dai ma 30000999 | DAT |
| 31 | LUA-HP-08 ngoai dai ma 30001000 | DAT |
| 32 | LUA-HP-08 ngoai dai ma 30002001 | DAT |
| 33 | LUA-HP-08 ngoai dai ma 30004000 | DAT |
| 34 | LUA-HP-08 ngoai dai ma 31000002 | DAT |
| 35 | LUA-HP-08 ngoai dai ma 31000003 | DAT |
| 36 | LUA-HP-08 ngoai dai ma 31000007 | DAT |
| 37 | LUA-HP-10 (A5) nguyen lieu ten co chu huyet khong phai thuoc | DAT |
| 38 | LUA-HP-11 (A4) dang mo cua hang khong tu an | DAT |
| 39 | LUA-LOOT-01 boc canh nguoi: mo | DAT |
| 40 | LUA-LOOT-02 dang nhat thi tam dung danh | DAT |
| 41 | LUA-LOOT-03 boc xa: chay toi | DAT |
| 42 | LUA-LOOT-04 trang thai | DAT |
| 43 | LUA-LOOT-05 ngoai pham vi | DAT |
| 44 | LUA-LOOT-06 khoang san khong phai do roi | DAT |
| 45 | LUA-LOOT-07 toi da 2 lan moi boc | DAT |
| 46 | LUA-LOOT-08 chet khong nhat | DAT |
| 47 | LUA-LOOT-09 chi nhat theo DS: vut do la | DAT |
| 48 | LUA-LOOT-10 nhat het tru DS | DAT |
| 49 | LUA-LOOT-11 khong dung do co san | DAT |
| 50 | LUA-ITEM-08 (R8) nhat theo DS, chua doc duoc ten thi khong vut | DAT |
| 51 | LUA-DEL-01 theo ten + do dom, giu vu khi | DAT |
| 52 | LUA-DEL-02 vu khi con | DAT |
| 53 | LUA-DEL-03 khong giu vu khi | DAT |
| 54 | LUA-DEL-04 danh sach rong khong huy | DAT |
| 55 | LUA-DEL-05 (A2) pham chat 0 khong phai trang bi thi khong huy | DAT |
| 56 | LUA-SELL-01 shop dong khong ban | DAT |
| 57 | LUA-SELL-02 shop mo: chi ban do trong DS | DAT |
| 58 | N3 tu sua do khi shop mo (ham nam trong DataPool): co [0] can [1] | DA_BIET |
| 59 | LUA-DIE-01 song | DAT |
| 60 | LUA-DIE-02 moi chet | DAT |
| 61 | LUA-DIE-03 chua du giay | DAT |
| 62 | LUA-DIE-04 du giay thi thoat xac | DAT |
| 63 | LUA-DIE-05 khong goi don dap | DAT |
| 64 | LUA-DIE-06 bao da song lai | DAT |
| 65 | LUA-DIE-07 bo tich thi nam yen | DAT |
| 66 | LUA-PT-01 chi nhan nguoi trong DS | DAT |
| 67 | LUA-PT-02 nguoi la: bo qua | DAT |
| 68 | LUA-PT-03 phai khop ca ten | DAT |
| 69 | LUA-PT-04 da co doi | DAT |
| 70 | LUA-PT-05 khong co loi moi | DAT |
| 71 | N6 doi truong duyet don xin vao (Player:IsLeader): co [0] can [1] | DA_BIET |
| 72 | LUA-FIGHT-01 tu do: bat danh | DAT |
| 73 | LUA-FIGHT-02 chet | DAT |
| 74 | LUA-FIGHT-03 ngoai ban kinh: ve bai | DAT |
| 75 | LUA-FIGHT-04 dung bien ban kinh: danh | DAT |
| 76 | LUA-FIGHT-05 khac map: ve bai | DAT |
| 77 | LUA-FIGHT-06 chi pet danh | DAT |
| 78 | LUA-FIGHT-07 uu tien | DAT |
| 79 | LUA-FIGHT-08 thu tu uu tien | DAT |
| 80 | LUA-FIGHT-09 bo xac chet | DAT |
| 81 | LUA-FIGHT-10 ngoai tam danh | DAT |
| 82 | LUA-FIGHT-11 dang danh con Bo qua: doi con | DAT |
| 83 | LUA-FIGHT-12 chi con Bo qua: ngung | DAT |
| 84 | LUA-FIGHT-13 theo ten, khong thay: ngung | DAT |
| 85 | LUA-FIGHT-14 theo ten: nham dung con | DAT |
| 86 | R7 theo ten, thay quai thi bat danh: co [0] can [1] | DA_BIET |
| 87 | R7b gom quai van phai theo ten: co [7] can [nil] | DA_BIET |
| 88 | LUA-FIGHT-15 gom 2 con gan nhat, xoay vong | DAT |
| 89 | LUA-FIGHT-16 dang nhat do | DAT |
| 90 | LUA-STAT-01 cong het vao cuong luc | DAT |
| 91 | LUA-STAT-02 than phap | DAT |
| 92 | LUA-STAT-03 khong con diem | DAT |
| 93 | LUA-ITEM-01 dung theo ten | DAT |
| 94 | LUA-ITEM-02 khong co | DAT |
| 95 | LUA-ITEM-03 ten rong | DAT |
| 96 | LUA-BAG-01 xep tui | DAT |
| 97 | LUA-BAG-02 cach 60 giay | DAT |
| 98 | LUA-BAG-03 du 60 giay | DAT |
| 99 | LUA-BAG-04 bam tay khong cho | DAT |
| 100 | LUA-BAG-05 dem o | DAT |
| 101 | LUA-CITY-01 du mau | DAT |
| 102 | LUA-CITY-02 ngoai thanh | DAT |
| 103 | LUA-CITY-03 thieu mau: di tri lieu | DAT |
| 104 | N11 mau 80% van tri lieu khi ve thanh: co [FULL] can [DI_HEAL] | DA_BIET |
| 105 | LUA-ITEM-01 khong an ma 20109999 | DAT |
| 106 | LUA-ITEM-01 khong an ma 30504141 | DAT |
| 107 | LUA-ITEM-01 khong an ma 30001000 | DAT |
| 108 | LUA-ITEM-01 khong an ma 30402045 | DAT |
| 109 | LUA-ITEM-02 thieu hp thi an 31000005 | DAT |
| 110 | LUA-ITEM-03 khong thieu hp thi khong an 31000005 | DAT |
| 111 | LUA-ITEM-02 thieu hp thi an 31000006 | DAT |
| 112 | LUA-ITEM-03 khong thieu hp thi khong an 31000006 | DAT |
| 113 | LUA-ITEM-02 thieu mp thi an 31000007 | DAT |
| 114 | LUA-ITEM-03 khong thieu mp thi khong an 31000007 | DAT |
| 115 | LUA-ITEM-02 thieu mp thi an 31000002 | DAT |
| 116 | LUA-ITEM-03 khong thieu mp thi khong an 31000002 | DAT |
| 117 | LUA-ITEM-04a khong doc duoc ma: dung ten day du thi an | DAT |
| 118 | LUA-ITEM-04b khong doc duoc ma: ten gan giong thi khong an | DAT |
| 119 | LUA-ITEM-04c khong xet mo ta | DAT |
| 120 | LUA-ITEM-05a NpcShop_Env mo (true): khong an | DAT |
| 121 | LUA-ITEM-05b NpcShop_Env mo: khong dung do theo gio | DAT |
| 122 | LUA-ITEM-05a NpcShop_Env mo (1): khong an | DAT |
| 123 | LUA-ITEM-05b NpcShop_Env mo: khong dung do theo gio | DAT |
| 124 | LUA-ITEM-05c NpcShop_Env dong (false): an binh thuong | DAT |
| 125 | LUA-ITEM-05c NpcShop_Env dong (0): an binh thuong | DAT |
| 126 | LUA-ITEM-05a Shop_Env mo (true): khong an | DAT |
| 127 | LUA-ITEM-05b Shop_Env mo: khong dung do theo gio | DAT |
| 128 | LUA-ITEM-05a Shop_Env mo (1): khong an | DAT |
| 129 | LUA-ITEM-05b Shop_Env mo: khong dung do theo gio | DAT |
| 130 | LUA-ITEM-05c Shop_Env dong (false): an binh thuong | DAT |
| 131 | LUA-ITEM-05c Shop_Env dong (0): an binh thuong | DAT |
| 132 | LUA-ITEM-05a CityShop_Env mo (true): khong an | DAT |
| 133 | LUA-ITEM-05b CityShop_Env mo: khong dung do theo gio | DAT |
| 134 | LUA-ITEM-05a CityShop_Env mo (1): khong an | DAT |
| 135 | LUA-ITEM-05b CityShop_Env mo: khong dung do theo gio | DAT |
| 136 | LUA-ITEM-05c CityShop_Env dong (false): an binh thuong | DAT |
| 137 | LUA-ITEM-05c CityShop_Env dong (0): an binh thuong | DAT |
| 138 | LUA-ITEM-05a Bank_Env mo (true): khong an | DAT |
| 139 | LUA-ITEM-05b Bank_Env mo: khong dung do theo gio | DAT |
| 140 | LUA-ITEM-05a Bank_Env mo (1): khong an | DAT |
| 141 | LUA-ITEM-05b Bank_Env mo: khong dung do theo gio | DAT |
| 142 | LUA-ITEM-05c Bank_Env dong (false): an binh thuong | DAT |
| 143 | LUA-ITEM-05c Bank_Env dong (0): an binh thuong | DAT |
| 144 | LUA-ITEM-05d khong mo gi: do theo gio dung duoc | DAT |
| 145 | LUA-ITEM-06 pham chat 0 khong huy: ma 31000005 | DAT |
| 146 | LUA-ITEM-06 pham chat 0 khong huy: ma 10102012 | DAT |
| 147 | LUA-ITEM-06 pham chat 0 khong huy: ma 10102013 | DAT |
| 148 | LUA-ITEM-06 pham chat 0 khong huy: ma 10100031 | DAT |
| 149 | LUA-ITEM-06 pham chat 0 khong huy: ma 10100032 | DAT |
| 150 | LUA-ITEM-06 pham chat 0 khong huy: ma 10124001 | DAT |
| 151 | LUA-ITEM-06 pham chat 0 khong huy: ma 10141001 | DAT |
| 152 | LUA-ITEM-06 pham chat 0 khong huy: ma 10155001 | DAT |
| 153 | LUA-ITEM-06 pham chat 0 khong huy: ma 0 | DAT |
| 154 | LUA-ITEM-06 pham chat 0 khong huy: ma 10113000 (chua co ten) | DAT |
| 155 | LUA-ITEM-06 pham chat 0 khong huy: ma 70500001 | DAT |
| 156 | LUA-ITEM-07a trang bi dom thi huy: ma 10110000 | DAT |
| 157 | LUA-ITEM-07a trang bi dom thi huy: ma 10115000 | DAT |
| 158 | LUA-ITEM-07a trang bi dom thi huy: ma 10120000 | DAT |
| 159 | LUA-ITEM-07a trang bi dom thi huy: ma 10123000 | DAT |
| 160 | LUA-ITEM-07a trang bi dom thi huy: ma 10440000 | DAT |
| 161 | LUA-ITEM-07a trang bi dom thi huy: ma 10445000 | DAT |
| 162 | LUA-ITEM-07a trang bi dom thi huy: ma 10450000 | DAT |
| 163 | LUA-ITEM-07a trang bi dom thi huy: ma 10453000 | DAT |
| 164 | LUA-ITEM-07a trang bi dom thi huy: ma 10570000 | DAT |
| 165 | LUA-ITEM-07a trang bi dom thi huy: ma 10573000 | DAT |
| 166 | LUA-ITEM-07b giu vu khi theo ma 10100000 | DAT |
| 167 | LUA-ITEM-07c khong tich giu thi huy 10100000 | DAT |
| 168 | LUA-ITEM-07b giu vu khi theo ma 10108000 | DAT |
| 169 | LUA-ITEM-07c khong tich giu thi huy 10108000 | DAT |
| 170 | LUA-ITEM-07b giu vu khi theo ma 10404001 | DAT |
| 171 | LUA-ITEM-07c khong tich giu thi huy 10404001 | DAT |
| 172 | LUA-ITEM-07b giu vu khi theo ma 10430000 | DAT |
| 173 | LUA-ITEM-07c khong tich giu thi huy 10430000 | DAT |
| 174 | LUA-ITEM-07b giu vu khi theo ma 10436000 | DAT |
| 175 | LUA-ITEM-07c khong tich giu thi huy 10436000 | DAT |
| 176 | LUA-ITEM-07d pham chat khac 0 khong huy | DAT |
| 177 | LUA-ITEM-08b nhat het tru DS, chua co ten: khong vut | DAT |
| 178 | LUA-HEAL-01 cuoi ngua khong uong | DAT |
| 179 | LUA-HEAL-02 xuong ngua uong ngay | DAT |
| 180 | LUA-HEAL-03 nut Hoi phuc khi cuoi ngua | DAT |
| 181 | LUA-HEAL-03b mau day thi khong bao cuoi ngua | DAT |
| 182 | LUA-HEAL-04 dang cuoi ngua khong doi cach bam | DAT |
| 183 | LUA-HEAL-05 do an thu khong lam doi cach bam | DAT |
| 184 | LUA-HEAL-06a hong 2 lan van giu | DAT |
| 185 | LUA-HEAL-06b hong 3 lan thi do cach khac | DAT |
| 186 | LUA-HEAL-07a ma ngua 0 la dang cuoi | DAT |
| 187 | LUA-HEAL-07b khong co ham GetMountID thi uong binh thuong | DAT |

## LUA Thuong nhan: DAT (đạt 21, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | LUA-TN-01a thanh nha, du toi thieu, mua hut 2 lan thi tra phieu | DAT |
| 2 | LUA-TN-01b van ghi log mua hut (FIX-27) | DAT |
| 3 | LUA-TN-01c khong cho 5 giay | DAT |
| 4 | LUA-TN-01d nhip sau bam tra phieu | DAT |
| 5 | LUA-TN-02a chua du toi thieu, hut 3 lan thi cho | DAT |
| 6 | LUA-TN-02b cho dung 5 giay | DAT |
| 7 | LUA-TN-02c cua hang da dong | DAT |
| 8 | LUA-TN-03 thanh ban hut 3 lan thi cho, khong tra phieu | DAT |
| 9 | LUA-TN-04a ban tham do dung 1 mon | DAT |
| 10 | LUA-TN-04b tien nhan du thi ban het | DAT |
| 11 | LUA-TN-04c khong mo lai cua hang | DAT |
| 12 | LUA-TN-07a ban het, du toi thieu thi tra phieu | DAT |
| 13 | LUA-TN-05a tien nhan thap thi mo lai cua hang | DAT |
| 14 | LUA-TN-05b giu nguyen hang con lai | DAT |
| 15 | LUA-TN-05c da dong cua hang | DAT |
| 16 | LUA-TN-06a dong ho lui khi cho kiem chung: khong treo | DAT |
| 17 | LUA-TN-06b chua thay tien thi cho | DAT |
| 18 | LUA-TN-06c qua 1,8 giay thi ban tiep | DAT |
| 19 | LUA-TN-07b chieu ve, tui rong, du toi thieu thi tra phieu | DAT |
| 20 | LUA-TN-07c chua du toi thieu thi khong tra | DAT |
| 21 | LUA-TN-08 dung module thi don trang thai cua hang | DAT |

## LUA danh theo Key: DAT (đạt 72, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | H4 cho | DAT |
| 2 | AutoHit tat | DAT |
| 3 | khong bat AH | DAT |
| 4 | H4 ko chon | DAT |
| 5 | mt cu khong danh | DAT |
| 6 | mt cu ko chon | DAT |
| 7 | seq doi danh | DAT |
| 8 | chon dung | DAT |
| 9 | ra don | DAT |
| 10 | H3 4.8s | DAT |
| 11 | het 5s | DAT |
| 12 | danh lai | DAT |
| 13 | ra don lai | DAT |
| 14 | khong spam khi act7 | DAT |
| 15 | lap 1.5s (4) | DAT |
| 16 | doi 20 | DAT |
| 17 | mine 20 | DAT |
| 18 | doi 21 | DAT |
| 19 | mine 21 | DAT |
| 20 | doi 22 | DAT |
| 21 | mine 22 | DAT |
| 22 | doi 23 | DAT |
| 23 | mine 23 | DAT |
| 24 | doi 24 | DAT |
| 25 | mine 24 | DAT |
| 26 | doi 25 | DAT |
| 27 | mine 25 | DAT |
| 28 | doi 26 | DAT |
| 29 | mine 26 | DAT |
| 30 | doi 27 | DAT |
| 31 | mine 27 | DAT |
| 32 | doi 28 | DAT |
| 33 | mine 28 | DAT |
| 34 | doi 29 | DAT |
| 35 | mine 29 | DAT |
| 36 | chet | DAT |
| 37 | nguoi choi | DAT |
| 38 | ko chon nguoi | DAT |
| 39 | H5 xa | DAT |
| 40 | H5 ko danh | DAT |
| 41 | H5 chay | DAT |
| 42 | H6b | DAT |
| 43 | H6b dung yen | DAT |
| 44 | H6a | DAT |
| 45 | H6a toi | DAT |
| 46 | H6 ko AH1 | DAT |
| 47 | lai danh | DAT |
| 48 | TAM | DAT |
| 49 | TAM ko AH1 | DAT |
| 50 | sau TAM | DAT |
| 51 | TAT ->1:1 | DAT |
| 52 | LA_KEY 1:1 | DAT |
| 53 | KHONG_KEY 1:1 | DAT |
| 54 | log 1 lan | DAT |
| 55 | vao lai tat AH | DAT |
| 56 | Core cu | DAT |
| 57 | doi key | DAT |
| 58 | dong ho lui | DAT |
| 59 | pet | DAT |
| 60 | pet ko ra don | DAT |
| 61 | pet chon | DAT |
| 62 | OFF du phong | DAT |
| 63 | HUT | DAT |
| 64 | HUT | DAT |
| 65 | HUT | DAT |
| 66 | HUT | DAT |
| 67 | HUT | DAT |
| 68 | HUT ko ra don | DAT |
| 69 | chan nhat | DAT |
| 70 | dang nhat | DAT |
| 71 | module cu ko dung Key | DAT |
| 72 | module cu ra | DAT |

## LUA pho ban t_bugio: DAT (đạt 14, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | Pho ban chen roi tra luot | DAT |
| 2 | SM thu thap: da dem 60 s, khong thanh 26 phut | DAT |
| 3 | SM kho/vung/cho ra/nhan/tra | DAT |
| 4 | SM diem dang nhat | DAT |
| 5 | SM khung 15 phut cua server: khong bu | DAT |
| 6 | SM bi chen luc cho vao pho ban phai: bam lai, khong tinh lan | DAT |
| 7 | BTD tim quai / huy / nhan / dao | DAT |
| 8 | BTD cho 960 s cua server: khong bu | DAT |
| 9 | Q12 cho tra | DAT |
| 10 | Q12 cho 30 phut cua server: khong bu | DAT |
| 11 | CP thoi gian vong | DAT |
| 12 | CP vong bi chen khong tinh hut | DAT |
| 13 | CP vong binh thuong van tinh hut | DAT |
| 14 | Khong tich pho ban: khong dung dong ho | DAT |

## LUA pho ban t_chinhtuyen: DAT (đạt 7, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | KC tu choi: Lv28-40 dung, khong noi chuyen lien tuc | DAT |
| 2 | KC khong vao duoc: Lv28-40 dung | DAT |
| 3 | AB tu choi: Lv28-40 dung, khong noi chuyen lien tuc | DAT |
| 4 | AB khong vao duoc: Lv28-40 dung | DAT |
| 5 | AT tu choi: Lv28-40 dung, khong noi chuyen lien tuc | DAT |
| 6 | AT khong vao duoc: Lv28-40 dung | DAT |
| 7 | KC xong, Q done: khong vao luot nua | DAT |

## LUA pho ban t_nhan: DAT (đạt 16, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | 48 ten 'Thu phong': InstPeek AT = false | DAT |
| 2 | 48 ten khac: khong danh/khong o trong | DAT |
| 3 | 139 ten khac: AB khong nhan | DAT |
| 4 | 44 ten khac: KC khong nhan | DAT |
| 5 | KC dung san o map 90: danh | DAT |
| 6 | KC instScene = 90 | DAT |
| 7 | AT dung san o map 105: danh | DAT |
| 8 | AB dung san o map 83 ten phai: nhan, phai 9 | DAT |
| 9 | Map phai that (9): AB khong nhan | DAT |
| 10 | Bam vao, map 67 ten la: nhan va danh | DAT |
| 11 | Ve Lac Duong ngay sau khi bam: khong nhan nham | DAT |
| 12 | Toa do trong KC lay tu Core | DAT |
| 13 | Core rong: he so 320/be rong | DAT |
| 14 | UsingCorePos trong pho ban | DAT |
| 15 | Cung so 90 doi ten: het dang ky | DAT |
| 16 | Log chan doan co so map | DAT |

## LUA pho ban t_nhan13: DAT (đạt 16, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | 48 ten 'Thu phong': InstPeek AT = false | DAT |
| 2 | 48 ten khac: khong danh/khong o trong | DAT |
| 3 | 139 ten khac: AB khong nhan | DAT |
| 4 | 44 ten khac: KC khong nhan | DAT |
| 5 | KC dung san o map 90: danh | DAT |
| 6 | KC instScene = 90 | DAT |
| 7 | AT dung san o map 105: danh | DAT |
| 8 | AB dung san o map 83 ten phai: nhan, phai 9 | DAT |
| 9 | Map phai that (9): AB khong nhan | DAT |
| 10 | Bam vao, map 67 ten la: nhan va danh | DAT |
| 11 | Ve Lac Duong ngay sau khi bam: khong nhan nham | DAT |
| 12 | Toa do trong KC lay tu Core | DAT |
| 13 | Core rong: he so 320/be rong | DAT |
| 14 | UsingCorePos trong pho ban | DAT |
| 15 | Cung so 90 doi ten: het dang ky | DAT |
| 16 | Log chan doan co so map | DAT |

## LUA pho ban t_tin: DAT (đạt 8, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | Giu 2 tin du co cau khac chen sau | DAT |
| 2 | Tin moi nhat di truoc (435) | DAT |
| 3 | dang di phai 435 | DAT |
| 4 | O chon phai tren GUI thang | DAT |
| 5 | Trong pho ban 435 | DAT |
| 6 | Xong luot: bo tin 435, sang 9 | DAT |
| 7 | Tin qua 40 phut thi het | DAT |
| 8 | Hang toi da 30 cau | DAT |

## LUA pho ban t_trong: DAT (đạt 16, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | KC vao va danh | DAT |
| 2 | 'Thu linh' chet khong tinh la boss | DAT |
| 3 | Boss khuat khong tinh la chet | DAT |
| 4 | Boss chet mau 0: nhan | DAT |
| 5 | Ra sau 20 s bang 44000/0 | DAT |
| 6 | Khong gui 44000/0 khi bang chua mo | DAT |
| 7 | Quay lai NPC di luot hai | DAT |
| 8 | Xuong ngua truoc khi danh | DAT |
| 9 | Lau la chet khong tinh la boss | DAT |
| 10 | van tiep tuc danh boss | DAT |
| 11 | Boss Ac Tac chet: ~12 s roi len ngua | DAT |
| 12 | dung yen cho dua ra | DAT |
| 13 | 40 s khong thay quai: di diem tiep | DAT |
| 14 | Core cu: van di tuan | DAT |
| 15 | Ac Ba het quai thuong: di diem | DAT |
| 16 | Boss Ac Ba chet: ~15 s roi len ngua | DAT |

## LUA pho ban t_tuccau: DAT (đạt 7, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | Vao luot 1 | DAT |
| 2 | ra: xong luot, khong dung | DAT |
| 3 | Vao luot 2 | DAT |
| 4 | ra: xong luot, khong dung | DAT |
| 5 | Vao luot 3 | DAT |
| 6 | ra: xong luot, khong dung | DAT |
| 7 | Luot 4 bi tu choi: dung | DAT |

## LUA pho ban t_tuchoi: DAT (đạt 15, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | Ac Tac tu choi (ma tho) | DAT |
| 2 | chi tat Ac Tac | DAT |
| 3 | Ac Ba chay tiep | DAT |
| 4 | Ac Tac tu choi (ban dich) | DAT |
| 5 | chi tat Ac Tac | DAT |
| 6 | Ac Ba chay tiep | DAT |
| 7 | Ac Ba tu choi | DAT |
| 8 | Ky Cuoc tu choi | DAT |
| 9 | Tuc Cau tu choi | DAT |
| 10 | Cau he thong CU truoc khi bam khong lam dung | DAT |
| 11 | Cau he thong MOI: dung | DAT |
| 12 | Ky Cuoc 5 lan khong vao: dung | DAT |
| 13 | dung 5 lan | DAT |
| 14 | Ac Tac 5 NPC khac nhau: dung | DAT |
| 15 | Ghi nguyen van tra loi | DAT |

## LUA pho ban t_uutien: DAT (đạt 52, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | 3h40, Ac Tac map 6: di ngay | DAT |
| 2 | 3h40, Ac Tac map 5: di ngay | DAT |
| 3 | 3h40, Ac Tac map 7: di ngay | DAT |
| 4 | 3h40, Ac Tac map 4: di ngay | DAT |
| 5 | 3h40, Ac Tac map 3: di ngay | DAT |
| 6 | 3h40, Ac Tac map 8: di ngay | DAT |
| 7 | Ngau nhien khong boc Kinh Ho | DAT |
| 8 | Doi map giua chung | DAT |
| 9 | 3h40, Ac Ba phai 435 | DAT |
| 10 | 3h40, Ac Ba phai 495 | DAT |
| 11 | 3h40, Ac Ba phai 197 | DAT |
| 12 | 3h40, Ac Ba phai 720 | DAT |
| 13 | 3h40, Ac Ba phai 318 | DAT |
| 14 | 3h40, Ac Ba phai 437 | DAT |
| 15 | 3h40, Ac Ba phai 9 | DAT |
| 16 | Co diem ngoai map 5 | DAT |
| 17 | PTS cu khong co 5 | DAT |
| 18 | Co diem ngoai map 435 | DAT |
| 19 | PTS cu khong co 435 | DAT |
| 20 | Co diem ngoai map 495 | DAT |
| 21 | PTS cu khong co 495 | DAT |
| 22 | Co diem ngoai map 197 | DAT |
| 23 | PTS cu khong co 197 | DAT |
| 24 | Co diem ngoai map 720 | DAT |
| 25 | PTS cu khong co 720 | DAT |
| 26 | Co diem ngoai map 318 | DAT |
| 27 | PTS cu khong co 318 | DAT |
| 28 | Co diem ngoai map 437 | DAT |
| 29 | PTS cu khong co 437 | DAT |
| 30 | Co diem trong pho ban phai 435 | DAT |
| 31 | Co diem trong pho ban phai 495 | DAT |
| 32 | Co diem trong pho ban phai 197 | DAT |
| 33 | Co diem trong pho ban phai 720 | DAT |
| 34 | Co diem trong pho ban phai 318 | DAT |
| 35 | Co diem trong pho ban phai 437 | DAT |
| 36 | Co diem trong pho ban phai 9 | DAT |
| 37 | Co diem trong pho ban phai 17 | DAT |
| 38 | Ac Tac truoc Q bang va Thuong nhan | DAT |
| 39 | Dang cam phieu: doi Thuong nhan | DAT |
| 40 | Tra phieu xong: Ac Tac nhan luot | DAT |
| 41 | Dang o pho ban cua Q bang (so 48): doi | DAT |
| 42 | Ra khoi pho ban Q bang: Ac Tac nhan luot | DAT |
| 43 | Dang o pho ban cua Su Mon (so 48): doi | DAT |
| 44 | Ra khoi pho ban Su Mon: Ac Tac nhan luot | DAT |
| 45 | Dang o pho ban cua Q3 (so 48): doi | DAT |
| 46 | Ra khoi pho ban Q3: Ac Tac nhan luot | DAT |
| 47 | Ky Cuoc truoc Tuc Cau | DAT |
| 48 | Ac Tac truoc Ky Cuoc | DAT |
| 49 | Dang trong Ky Cuoc, tich them Ac Tac: Ky Cuoc chay xong da | DAT |
| 50 | Vao pho ban ten la, Q bang dang bat: Ac Tac van giu luot | DAT |
| 51 | Ten map rong (dang nap): khong mat luot | DAT |
| 52 | Q bang: 15 phut khong tinh thoi gian di pho ban | DAT |

## LUA Q3 To Chau (huy=false): DAT (đạt 25, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | 1 luot qua cong luc moi vao -> huy | DAT |
| 2 | 2 boss 0,3% mau, qua cong -> huy | DAT |
| 3 | 3a chua kip xac nhan | DAT |
| 4 | 3b boss chet dang nhat, bang -> huy | DAT |
| 5 | 3c ra xong 1 lan OK, tra tu danh | DAT |
| 6 | 4 boss khuat tam nhin khong ra | DAT |
| 7 | 5 chet ngoai tam nhin, so xong -> ra | DAT |
| 8 | 6 vao khi Q3 da xong: khong ra | DAT |
| 9 | 6b chi (a) -> ra | DAT |
| 10 | 7 mau 0 tam luc hien -> khong ra | DAT |
| 11 | 8 dang dung trong vung cong -> buoc ra vao lai | DAT |
| 12 | 9 nap lai sau khi chet -> ra | DAT |
| 13 | 10a nap lai giua tran -> khong ra | DAT |
| 14 | 10b so xong -> ra | DAT |
| 15 | 11a chet: khong ra | DAT |
| 16 | 11b hoi sinh -> ra | DAT |
| 17 | 12 theo doi ket -> StopFollow 1 lan, ra | DAT |
| 18 | 13 ket -> dung rieng Q3 | DAT |
| 19 | 14 bo tich giua luc ra -> het co, tra danh | DAT |
| 20 | 15 tui day -> ra | DAT |
| 21 | 16 khong doc chu -> khong OK | DAT |
| 22 | 17 bang khac trong Q3 -> khong bam | DAT |
| 23 | 18 ngoai Q3 -> khong bam | DAT |
| 24 | 18b gate cho phep | DAT |
| 25 | 19 server=48 van la Q3 -> ra | DAT |

## LUA Q3 To Chau (huy=true): DAT (đạt 25, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | 1 luot qua cong luc moi vao -> huy | DAT |
| 2 | 2 boss 0,3% mau, qua cong -> huy | DAT |
| 3 | 3a chua kip xac nhan | DAT |
| 4 | 3b boss chet dang nhat, bang -> huy | DAT |
| 5 | 3c ra xong 1 lan OK, tra tu danh | DAT |
| 6 | 4 boss khuat tam nhin khong ra | DAT |
| 7 | 5 chet ngoai tam nhin, so xong -> ra | DAT |
| 8 | 6 vao khi Q3 da xong: khong ra | DAT |
| 9 | 6b chi (a) -> ra | DAT |
| 10 | 7 mau 0 tam luc hien -> khong ra | DAT |
| 11 | 8 dang dung trong vung cong -> buoc ra vao lai | DAT |
| 12 | 9 nap lai sau khi chet -> ra | DAT |
| 13 | 10a nap lai giua tran -> khong ra | DAT |
| 14 | 10b so xong -> ra | DAT |
| 15 | 11a chet: khong ra | DAT |
| 16 | 11b hoi sinh -> ra | DAT |
| 17 | 12 theo doi ket -> StopFollow 1 lan, ra | DAT |
| 18 | 13 ket -> dung rieng Q3 | DAT |
| 19 | 14 bo tich giua luc ra -> het co, tra danh | DAT |
| 20 | 15 tui day -> ra | DAT |
| 21 | 16 khong doc chu -> khong OK | DAT |
| 22 | 17 bang khac trong Q3 -> khong bam | DAT |
| 23 | 18 ngoai Q3 -> khong bam | DAT |
| 24 | 18b gate cho phep | DAT |
| 25 | 19 server=48 van la Q3 -> ra | DAT |

## LUA khoi 20 module, binh thuong: DAT (đạt 20, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | SMOKE-01 binh thuong ThuongNhan | DAT |
| 2 | SMOKE-01 binh thuong KhoangDuoc | DAT |
| 3 | SMOKE-01 binh thuong KhaiKhoang | DAT |
| 4 | SMOKE-01 binh thuong HaiDuoc | DAT |
| 5 | SMOKE-01 binh thuong TrongTrot | DAT |
| 6 | SMOKE-01 binh thuong CheDuoc | DAT |
| 7 | SMOKE-01 binh thuong QBang | DAT |
| 8 | SMOKE-01 binh thuong SuMon | DAT |
| 9 | SMOKE-01 binh thuong TrungAc | DAT |
| 10 | SMOKE-01 binh thuong ChinhTuyen | DAT |
| 11 | SMOKE-01 binh thuong Q1 | DAT |
| 12 | SMOKE-01 binh thuong Q2 | DAT |
| 13 | SMOKE-01 binh thuong Q3 | DAT |
| 14 | SMOKE-01 binh thuong CauPhuc | DAT |
| 15 | SMOKE-01 binh thuong LinhThu | DAT |
| 16 | SMOKE-01 binh thuong TangBaoDo | DAT |
| 17 | SMOKE-01 binh thuong KyCuoc | DAT |
| 18 | SMOKE-01 binh thuong TucCau | DAT |
| 19 | SMOKE-01 binh thuong AcTac | DAT |
| 20 | SMOKE-01 binh thuong AcBa | DAT |

## LUA khoi 20 module, Core cu: DAT (đạt 20, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | SMOKE-02 Core cu, khong co ham KL3D_* ThuongNhan | DAT |
| 2 | SMOKE-02 Core cu, khong co ham KL3D_* KhoangDuoc | DAT |
| 3 | SMOKE-02 Core cu, khong co ham KL3D_* KhaiKhoang | DAT |
| 4 | SMOKE-02 Core cu, khong co ham KL3D_* HaiDuoc | DAT |
| 5 | SMOKE-02 Core cu, khong co ham KL3D_* TrongTrot | DAT |
| 6 | SMOKE-02 Core cu, khong co ham KL3D_* CheDuoc | DAT |
| 7 | SMOKE-02 Core cu, khong co ham KL3D_* QBang | DAT |
| 8 | SMOKE-02 Core cu, khong co ham KL3D_* SuMon | DAT |
| 9 | SMOKE-02 Core cu, khong co ham KL3D_* TrungAc | DAT |
| 10 | SMOKE-02 Core cu, khong co ham KL3D_* ChinhTuyen | DAT |
| 11 | SMOKE-02 Core cu, khong co ham KL3D_* Q1 | DAT |
| 12 | SMOKE-02 Core cu, khong co ham KL3D_* Q2 | DAT |
| 13 | SMOKE-02 Core cu, khong co ham KL3D_* Q3 | DAT |
| 14 | SMOKE-02 Core cu, khong co ham KL3D_* CauPhuc | DAT |
| 15 | SMOKE-02 Core cu, khong co ham KL3D_* LinhThu | DAT |
| 16 | SMOKE-02 Core cu, khong co ham KL3D_* TangBaoDo | DAT |
| 17 | SMOKE-02 Core cu, khong co ham KL3D_* KyCuoc | DAT |
| 18 | SMOKE-02 Core cu, khong co ham KL3D_* TucCau | DAT |
| 19 | SMOKE-02 Core cu, khong co ham KL3D_* AcTac | DAT |
| 20 | SMOKE-02 Core cu, khong co ham KL3D_* AcBa | DAT |

## LUA khoi 20 module, API loi: DAT (đạt 20, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | SMOKE-03 Core va Player nem loi ThuongNhan | DAT |
| 2 | SMOKE-03 Core va Player nem loi KhoangDuoc | DAT |
| 3 | SMOKE-03 Core va Player nem loi KhaiKhoang | DAT |
| 4 | SMOKE-03 Core va Player nem loi HaiDuoc | DAT |
| 5 | SMOKE-03 Core va Player nem loi TrongTrot | DAT |
| 6 | SMOKE-03 Core va Player nem loi CheDuoc | DAT |
| 7 | SMOKE-03 Core va Player nem loi QBang | DAT |
| 8 | SMOKE-03 Core va Player nem loi SuMon | DAT |
| 9 | SMOKE-03 Core va Player nem loi TrungAc | DAT |
| 10 | SMOKE-03 Core va Player nem loi ChinhTuyen | DAT |
| 11 | SMOKE-03 Core va Player nem loi Q1 | DAT |
| 12 | SMOKE-03 Core va Player nem loi Q2 | DAT |
| 13 | SMOKE-03 Core va Player nem loi Q3 | DAT |
| 14 | SMOKE-03 Core va Player nem loi CauPhuc | DAT |
| 15 | SMOKE-03 Core va Player nem loi LinhThu | DAT |
| 16 | SMOKE-03 Core va Player nem loi TangBaoDo | DAT |
| 17 | SMOKE-03 Core va Player nem loi KyCuoc | DAT |
| 18 | SMOKE-03 Core va Player nem loi TucCau | DAT |
| 19 | SMOKE-03 Core va Player nem loi AcTac | DAT |
| 20 | SMOKE-03 Core va Player nem loi AcBa | DAT |

## GUI->LUA cau hinh bat: DAT (đạt 3, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | GUI-CFG-02 bat het: 21 o toi dung module | DAT |
| 2 | GUI-CFG-03 ten cay co dau, nhay, gach cheo con nguyen | DAT |
| 3 | GUI-CFG-04 Trung Ac, Chinh tuyen luon tat | DAT |

## GUI->LUA cau hinh tat: DAT (đạt 3, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | GUI-CFG-02 tat het: 21 o toi dung module | DAT |
| 2 | GUI-CFG-03 ten cay co dau, nhay, gach cheo con nguyen | DAT |
| 3 | GUI-CFG-04 Trung Ac, Chinh tuyen luon tat | DAT |

## LUA vet hanh vi (so voi file mau): DAT (đạt 1, hỏng 0, đã biết 0)


## CORE mau do tren KL3DClient.exe: DAT (đạt 17, hỏng 0, đã biết 1)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | CORE-SIG-01 boc khoang/duoc  [OK vtR=00601B68 vtI=00601980] | DAT |
| 2 | CORE-SIG-02 NPC  [OK vtN=005FF8A4 talk=0043F970] | DAT |
| 3 | CORE-SIG-03 nguoi choi khac  [OK vtP=005FFA90] | DAT |
| 4 | CORE-SIG-04 ban do  [OK fn=004ADD5D vt=0060C928] | DAT |
| 5 | CORE-SIG-05 pool goi tin  [PoolInit] | DAT |
| 6 | CORE-SIG-06 xep tui  [OK vt=0060B0B0] | DAT |
| 7 | CORE-SIG-07 mua do  [OK vt=0060B0F8] | DAT |
| 8 | CORE-SIG-08 chon muc NPC  [OK vt=005FDE58] | DAT |
| 9 | CORE-SIG-09 cong dich chuyen  [OK vtPl=00601A6C off=+0x100] | DAT |
| 10 | CORE-SIG-10 mau quai  [OK hp=+0x11C/+0x08/+0x3C] | DAT |
| 11 | CORE-SIG-11 map client  [OK mgr=0x006756D8] | DAT |
| 12 | CORE-SIG-12 danh hieu quai  [OK title=+0x11C/+0x08/+0x20(k=+0x38)] | DAT |
| 13 | CORE-SIG-13 danh theo Key  [OK team=+0x2DC mt=+0x1DC seq=+0x1F4 m2=3] | DAT |
| 14 | CORE-SIG-14 goi nhiem vu 0  [OK vt=00602A10] | DAT |
| 15 | CORE-SIG-15 goi nhiem vu 1  [OK vt=00602980] | DAT |
| 16 | CORE-SIG-16 goi nhiem vu 2  [OK vt=006029A4] | DAT |
| 17 | CORE-SIG-17 goi nhiem vu 3  [OK vt=006029C8] | DAT |
| 18 | R3 xem truoc thoi trang: dia chi ghi cung khong khop ban game hien tai [SIG_SAI:072F30] | DA_BIET |

## STATIC lint + ma thua Lua: DAT (đạt 1, hỏng 0, đã biết 0)


## DOT BIEN ui_helpers: DAT (đạt 20, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | test bat duoc: nguong mau < thanh <= | DAT |
| 2 | test bat duoc: hoi chieu >= thanh > | DAT |
| 3 | test bat duoc: bo kiem tra chet khi an | DAT |
| 4 | test bat duoc: dai ma thuoc sai | DAT |
| 5 | test bat duoc: nhat do: mo boc qua 2 lan | DAT |
| 6 | test bat duoc: loc do: vut ca do co san | DAT |
| 7 | test bat duoc: loc do: dao dieu kien tru DS | DAT |
| 8 | test bat duoc: huy: khong giu vu khi | DAT |
| 9 | test bat duoc: mo cua hang van an thuoc | DAT |
| 10 | test bat duoc: coi 0 la dang mo | DAT |
| 11 | test bat duoc: cong cu bi coi la vu khi | DAT |
| 12 | test bat duoc: cuoi ngua van doi cach bam | DAT |
| 13 | test bat duoc: ban khi shop dong | DAT |
| 14 | test bat duoc: hoi sinh som | DAT |
| 15 | test bat duoc: nhan loi moi nguoi la | DAT |
| 16 | test bat duoc: ban kinh > thanh >= | DAT |
| 17 | test bat duoc: uu tien nguoc thu tu | DAT |
| 18 | test bat duoc: danh xac chet | DAT |
| 19 | test bat duoc: cong nham diem | DAT |
| 20 | test bat duoc: xep tui khong cho 60 giay | DAT |
