# Danh sách testcase KT-01 và kết quả lần chạy gần nhất

File này do `tests/run_tests.py --ra` sinh ra, không sửa tay. Kết quả: DAT = đúng như mong đợi, DA_BIET = lỗi thật của Auto đã ghi trong REVIEW KT-01, HONG = sai.

## BUILD host: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD gui: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD bridge: DAT (đạt 1, hỏng 0, đã biết 0)


## BUILD core: DAT (đạt 1, hỏng 0, đã biết 0)


## CSHARP don vi: DAT (đạt 60, hỏng 0, đã biết 0)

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
| 13 | GUI-LOG2-01 tach loai loi | DAT |
| 14 | GUI-LOG2-02 loai sai dang | DAT |
| 15 | GUI-INI-R12 (L14) duong dan co \n ghi roi doc lai | DAT |
| 16 | GUI-MOB-01 gop dong, bo dau / | DAT |
| 17 | GUI-MOB-02 dem | DAT |
| 18 | GUI-MAP-01 ma map | DAT |
| 19 | GUI-MAP-02 chu la | DAT |
| 20 | GUI-MAP-03 rong | DAT |
| 21 | GUI-CROP-01 bo cap | DAT |
| 22 | GUI-CROP-02 ten cu | DAT |
| 23 | GUI-ARG-01 tham so co nhay | DAT |
| 24 | GUI-ARG-02 khong tham so | DAT |
| 25 | GUI-NUM-01 rut gon | DAT |
| 26 | GUI-SKILL-01 ky nang ghi roi doc | DAT |
| 27 | GUI-SKILL-02 dong hong bi bo | DAT |
| 28 | GUI-QB-01 thu tu Q bang du, khong trung | DAT |
| 29 | GUI-IDLE-01 cho hop le | DAT |
| 30 | GUI-IDLE-02 trong cho kem viec khac | DAT |
| 31 | GUI-IDLE-03 dang danh | DAT |
| 32 | GUI-STOP-01 xong viec khong bao loi | DAT |
| 33 | GUI-STOP-02 dung vi loi thi bao | DAT |
| 34 | GUI-Q12-01 dem hom nay, so am ve 0 | DAT |
| 35 | GUI-Q12-02 sang ngay moi ve 0 | DAT |
| 36 | GUI-TAB-01 AcBaPhaiItems khop so dong | DAT |
| 37 | GUI-TAB-01 AcTacMapItems khop so dong | DAT |
| 38 | GUI-ERR-01 gop loi giong nhau (khac so) | DAT |
| 39 | GUI-ERR-02 che ten Windows | DAT |
| 40 | GUI-ERR-03 truoc 5 phut van gop | DAT |
| 41 | GUI-ERR-04 qua 5 phut ghi lai | DAT |
| 42 | GUI-ERR-05 ghi so lan lap | DAT |
| 43 | GUI-ERR-06 nhan may giu nguyen | DAT |
| 44 | GUI-ERR-07 xoa log cu hon 7 ngay | DAT |
| 45 | GUI-ERR-08 khong dong toi file khac | DAT |
| 46 | GUI-PACK-01 ten file bo dau | DAT |
| 47 | GUI-PACK-02 chi lay log trong han | DAT |
| 48 | GUI-PACK-03 che tai khoan (hoa/thuong) | DAT |
| 49 | GUI-PACK-04 che ten Windows | DAT |
| 50 | GUI-ACC-01 ma hoa DPAPI | DAT |
| 51 | GUI-ACC-02 giai lai | DAT |
| 52 | GUI-ACC-03 du lieu hong tra null | DAT |
| 53 | GUI-ACC-04 luu roi doc, khong bi chen dong | DAT |
| 54 | GUI-ACC-05 file khong co mat khau tho | DAT |
| 55 | GUI-DIR-01 bo BinRelease | DAT |
| 56 | GUI-ACC-06 sai mat khau thi dung han | DAT |
| 57 | GUI-ACC-07 may chu day thi thu lai | DAT |
| 58 | GUI-SRV-01 doc cum va may chu | DAT |
| 59 | GUI-SRV-02 file that cua game co may chu | DAT |
| 60 | GUI-CFG-01 lenh cau hinh vua vung nho chung (32760 byte) | DAT |

## LUA bien dich bang LuaPlus cua game: DAT (đạt 22, hỏng 0, đã biết 0)


## STATIC hop dong GUI-Lua: DAT (đạt 6, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | HD-01 ham/bang Lua ma GUI goi deu ton tai (259 cho) | DAT |
| 2 | HD-02 khoa cau hinh GUI ghi deu co module doc (109 khoa) | DAT |
| 3 | HD-03 ma dung *_DUNG* tu Lua deu duoc GUI xu ly (38 ma) | DAT |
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

## LUA don vi ui_helpers: DAT (đạt 203, hỏng 0, đã biết 0)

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
| 47 | LUA-LOOT-09a chi nhat theo DS, bao toan mon muon: nhat het | DAT |
| 48 | LUA-LOOT-09b nhat rieng mon muon | DAT |
| 49 | LUA-LOOT-09c con lai toan rac: dong bang | DAT |
| 50 | LUA-LOOT-10a nhat het tru DS | DAT |
| 51 | LUA-LOOT-10b tru DS phai dung ten | DAT |
| 52 | LUA-LOOT-10c dau * khop mot phan | DAT |
| 53 | LUA-LOOT-10d mon bao ve luon duoc nhat | DAT |
| 54 | LUA-LOOT-10e mon chua doc duoc ten thi nhat | DAT |
| 55 | LUA-LOOT-10f khong doc duoc bao: nhat het, khong huy | DAT |
| 56 | LUA-LOOT-10g bao chua mo thi khong nhat bua | DAT |
| 57 | LUA-LOOT-11a chuyen sang nhat het | DAT |
| 58 | LUA-LOOT-11b huy dung 1 mon, khong dung do co san | DAT |
| 59 | LUA-LOOT-11c qua 4 giay thi khong huy | DAT |
| 60 | LUA-LOOT-11d chua co ten thi khong huy | DAT |
| 61 | LUA-LOOT-11e vua sap xep tui thi khong huy | DAT |
| 62 | LUA-DEL-01 theo ten + do dom, giu vu khi | DAT |
| 63 | LUA-DEL-02 vu khi con | DAT |
| 64 | LUA-DEL-03 khong giu vu khi | DAT |
| 65 | LUA-DEL-04 danh sach rong khong huy | DAT |
| 66 | LUA-DEL-05 (A2) pham chat 0 khong phai trang bi thi khong huy | DAT |
| 67 | LUA-SELL-01 shop dong khong ban | DAT |
| 68 | LUA-SELL-02 shop mo: chi ban do trong DS | DAT |
| 69 | LUA-SELL-03 phai dung ten | DAT |
| 70 | LUA-SELL-04 mon bao ve khong ban | DAT |
| 71 | LUA-SELL-05 toi da N mon moi lan | DAT |
| 72 | LUA-SELL-06 Core bao loi thi khong tinh la ban | DAT |
| 73 | LUA-DEL-06 mon bao ve khong huy du la do dom | DAT |
| 74 | LUA-DEL-07 huy phai dung ten | DAT |
| 75 | LUA-REPAIR-01 (N3) tu sua do khi shop mo (ham nam trong DataPool) | DAT |
| 76 | LUA-DIE-01 song | DAT |
| 77 | LUA-DIE-02 moi chet | DAT |
| 78 | LUA-DIE-03 chua du giay | DAT |
| 79 | LUA-DIE-04 du giay thi thoat xac | DAT |
| 80 | LUA-DIE-05 khong goi don dap | DAT |
| 81 | LUA-DIE-06 bao da song lai | DAT |
| 82 | LUA-DIE-07 bo tich thi nam yen | DAT |
| 83 | LUA-PT-01 chi nhan nguoi trong DS | DAT |
| 84 | LUA-PT-02 nguoi la: bo qua | DAT |
| 85 | LUA-PT-03 phai khop ca ten | DAT |
| 86 | LUA-PT-04 da co doi | DAT |
| 87 | LUA-PT-05 khong co loi moi | DAT |
| 88 | LUA-PT-06 (L5) doi truong duyet don xin vao (Player:IsLeader) | DAT |
| 89 | LUA-FIGHT-01 tu do: bat danh | DAT |
| 90 | LUA-FIGHT-02 chet | DAT |
| 91 | LUA-FIGHT-03 ngoai ban kinh: ve bai | DAT |
| 92 | LUA-FIGHT-04 dung bien ban kinh: danh | DAT |
| 93 | LUA-FIGHT-05 khac map: ve bai | DAT |
| 94 | LUA-FIGHT-06 chi pet danh | DAT |
| 95 | LUA-FIGHT-07 uu tien | DAT |
| 96 | LUA-FIGHT-08 thu tu uu tien | DAT |
| 97 | LUA-FIGHT-09 bo xac chet | DAT |
| 98 | LUA-FIGHT-10 ngoai tam danh | DAT |
| 99 | LUA-FIGHT-11 dang danh con Bo qua: doi con | DAT |
| 100 | LUA-FIGHT-12 chi con Bo qua: ngung | DAT |
| 101 | LUA-FIGHT-13 theo ten, khong thay: ngung | DAT |
| 102 | LUA-FIGHT-14 theo ten: nham dung con | DAT |
| 103 | LUA-FIGHT-17 (L7) theo ten, thay quai thi bat danh | DAT |
| 104 | LUA-FIGHT-18 (L8) gom quai van phai theo ten | DAT |
| 105 | LUA-FIGHT-15 gom 2 con gan nhat, xoay vong | DAT |
| 106 | LUA-FIGHT-16 dang nhat do | DAT |
| 107 | LUA-STAT-01 cong het vao cuong luc | DAT |
| 108 | LUA-STAT-02 than phap | DAT |
| 109 | LUA-STAT-03 khong con diem | DAT |
| 110 | LUA-ITEM-01 dung theo ten | DAT |
| 111 | LUA-ITEM-02 khong co | DAT |
| 112 | LUA-ITEM-03 ten rong | DAT |
| 113 | LUA-BAG-01 xep tui | DAT |
| 114 | LUA-BAG-02 cach 60 giay | DAT |
| 115 | LUA-BAG-03 du 60 giay | DAT |
| 116 | LUA-BAG-04 bam tay khong cho | DAT |
| 117 | LUA-BAG-05 dem o | DAT |
| 118 | LUA-CITY-01 du mau | DAT |
| 119 | LUA-CITY-02 ngoai thanh | DAT |
| 120 | LUA-CITY-03 thieu mau: di tri lieu | DAT |
| 121 | LUA-CITY-04 (N11) mau 80% van tri lieu khi ve thanh | DAT |
| 122 | LUA-ITEM-01 khong an ma 20109999 | DAT |
| 123 | LUA-ITEM-01 khong an ma 30504141 | DAT |
| 124 | LUA-ITEM-01 khong an ma 30001000 | DAT |
| 125 | LUA-ITEM-01 khong an ma 30402045 | DAT |
| 126 | LUA-ITEM-02 thieu hp thi an 31000005 | DAT |
| 127 | LUA-ITEM-03 khong thieu hp thi khong an 31000005 | DAT |
| 128 | LUA-ITEM-02 thieu hp thi an 31000006 | DAT |
| 129 | LUA-ITEM-03 khong thieu hp thi khong an 31000006 | DAT |
| 130 | LUA-ITEM-02 thieu mp thi an 31000007 | DAT |
| 131 | LUA-ITEM-03 khong thieu mp thi khong an 31000007 | DAT |
| 132 | LUA-ITEM-02 thieu mp thi an 31000002 | DAT |
| 133 | LUA-ITEM-03 khong thieu mp thi khong an 31000002 | DAT |
| 134 | LUA-ITEM-04a khong doc duoc ma: dung ten day du thi an | DAT |
| 135 | LUA-ITEM-04b khong doc duoc ma: ten gan giong thi khong an | DAT |
| 136 | LUA-ITEM-04c khong xet mo ta | DAT |
| 137 | LUA-ITEM-05a NpcShop_Env mo (true): khong an | DAT |
| 138 | LUA-ITEM-05b NpcShop_Env mo: khong dung do theo gio | DAT |
| 139 | LUA-ITEM-05a NpcShop_Env mo (1): khong an | DAT |
| 140 | LUA-ITEM-05b NpcShop_Env mo: khong dung do theo gio | DAT |
| 141 | LUA-ITEM-05c NpcShop_Env dong (false): an binh thuong | DAT |
| 142 | LUA-ITEM-05c NpcShop_Env dong (0): an binh thuong | DAT |
| 143 | LUA-ITEM-05a Shop_Env mo (true): khong an | DAT |
| 144 | LUA-ITEM-05b Shop_Env mo: khong dung do theo gio | DAT |
| 145 | LUA-ITEM-05a Shop_Env mo (1): khong an | DAT |
| 146 | LUA-ITEM-05b Shop_Env mo: khong dung do theo gio | DAT |
| 147 | LUA-ITEM-05c Shop_Env dong (false): an binh thuong | DAT |
| 148 | LUA-ITEM-05c Shop_Env dong (0): an binh thuong | DAT |
| 149 | LUA-ITEM-05a CityShop_Env mo (true): khong an | DAT |
| 150 | LUA-ITEM-05b CityShop_Env mo: khong dung do theo gio | DAT |
| 151 | LUA-ITEM-05a CityShop_Env mo (1): khong an | DAT |
| 152 | LUA-ITEM-05b CityShop_Env mo: khong dung do theo gio | DAT |
| 153 | LUA-ITEM-05c CityShop_Env dong (false): an binh thuong | DAT |
| 154 | LUA-ITEM-05c CityShop_Env dong (0): an binh thuong | DAT |
| 155 | LUA-ITEM-05a Bank_Env mo (true): khong an | DAT |
| 156 | LUA-ITEM-05b Bank_Env mo: khong dung do theo gio | DAT |
| 157 | LUA-ITEM-05a Bank_Env mo (1): khong an | DAT |
| 158 | LUA-ITEM-05b Bank_Env mo: khong dung do theo gio | DAT |
| 159 | LUA-ITEM-05c Bank_Env dong (false): an binh thuong | DAT |
| 160 | LUA-ITEM-05c Bank_Env dong (0): an binh thuong | DAT |
| 161 | LUA-ITEM-05d khong mo gi: do theo gio dung duoc | DAT |
| 162 | LUA-ITEM-06 pham chat 0 khong huy: ma 31000005 | DAT |
| 163 | LUA-ITEM-06 pham chat 0 khong huy: ma 10102012 | DAT |
| 164 | LUA-ITEM-06 pham chat 0 khong huy: ma 10102013 | DAT |
| 165 | LUA-ITEM-06 pham chat 0 khong huy: ma 10100031 | DAT |
| 166 | LUA-ITEM-06 pham chat 0 khong huy: ma 10100032 | DAT |
| 167 | LUA-ITEM-06 pham chat 0 khong huy: ma 10124001 | DAT |
| 168 | LUA-ITEM-06 pham chat 0 khong huy: ma 10141001 | DAT |
| 169 | LUA-ITEM-06 pham chat 0 khong huy: ma 10155001 | DAT |
| 170 | LUA-ITEM-06 pham chat 0 khong huy: ma 0 | DAT |
| 171 | LUA-ITEM-06 pham chat 0 khong huy: ma 10113000 (chua co ten) | DAT |
| 172 | LUA-ITEM-06 pham chat 0 khong huy: ma 70500001 | DAT |
| 173 | LUA-ITEM-07a trang bi dom thi huy: ma 10110000 | DAT |
| 174 | LUA-ITEM-07a trang bi dom thi huy: ma 10115000 | DAT |
| 175 | LUA-ITEM-07a trang bi dom thi huy: ma 10120000 | DAT |
| 176 | LUA-ITEM-07a trang bi dom thi huy: ma 10123000 | DAT |
| 177 | LUA-ITEM-07a trang bi dom thi huy: ma 10440000 | DAT |
| 178 | LUA-ITEM-07a trang bi dom thi huy: ma 10445000 | DAT |
| 179 | LUA-ITEM-07a trang bi dom thi huy: ma 10450000 | DAT |
| 180 | LUA-ITEM-07a trang bi dom thi huy: ma 10453000 | DAT |
| 181 | LUA-ITEM-07a trang bi dom thi huy: ma 10570000 | DAT |
| 182 | LUA-ITEM-07a trang bi dom thi huy: ma 10573000 | DAT |
| 183 | LUA-ITEM-07b giu vu khi theo ma 10100000 | DAT |
| 184 | LUA-ITEM-07c khong tich giu thi huy 10100000 | DAT |
| 185 | LUA-ITEM-07b giu vu khi theo ma 10108000 | DAT |
| 186 | LUA-ITEM-07c khong tich giu thi huy 10108000 | DAT |
| 187 | LUA-ITEM-07b giu vu khi theo ma 10404001 | DAT |
| 188 | LUA-ITEM-07c khong tich giu thi huy 10404001 | DAT |
| 189 | LUA-ITEM-07b giu vu khi theo ma 10430000 | DAT |
| 190 | LUA-ITEM-07c khong tich giu thi huy 10430000 | DAT |
| 191 | LUA-ITEM-07b giu vu khi theo ma 10436000 | DAT |
| 192 | LUA-ITEM-07c khong tich giu thi huy 10436000 | DAT |
| 193 | LUA-ITEM-07d pham chat khac 0 khong huy | DAT |
| 194 | LUA-HEAL-01 cuoi ngua khong uong | DAT |
| 195 | LUA-HEAL-02 xuong ngua uong ngay | DAT |
| 196 | LUA-HEAL-03 nut Hoi phuc khi cuoi ngua | DAT |
| 197 | LUA-HEAL-03b mau day thi khong bao cuoi ngua | DAT |
| 198 | LUA-HEAL-04 dang cuoi ngua khong doi cach bam | DAT |
| 199 | LUA-HEAL-05 do an thu khong lam doi cach bam | DAT |
| 200 | LUA-HEAL-06a hong 2 lan van giu | DAT |
| 201 | LUA-HEAL-06b hong 3 lan thi do cach khac | DAT |
| 202 | LUA-HEAL-07a ma ngua 0 la dang cuoi | DAT |
| 203 | LUA-HEAL-07b khong co ham GetMountID thi uong binh thuong | DAT |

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

## LUA hai duoc, khai khoang: DAT (đạt 15, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | KD4-01 khong ket qua 50 giay | DAT |
| 2 | KD4-01 co log bo boc | DAT |
| 3 | KD4-01 nhip sau bo qua boc do | DAT |
| 4 | KD4-02 cho du thoi gian di vong | DAT |
| 5 | KD4-02 khong ghi ly do vuc | DAT |
| 6 | KD4-02b lan hai bo 30 phut | DAT |
| 7 | KD4-03 khong doi qua doi lai | DAT |
| 8 | KD4-03b boc gan hon nhieu thi doi | DAT |
| 9 | KD4-04 thu lai toi da 2 lan | DAT |
| 10 | KD4-04 co log ket qua | DAT |
| 11 | KD4-04 khong ghi diem hoc khi hut | DAT |
| 12 | KD4-06 ghi diem hoc sau khi thu | DAT |
| 13 | KD4-06 log OK | DAT |
| 14 | KD4-05 bo diem hoc trung | DAT |
| 15 | KD4-05 vong tuan ngan hon | DAT |

## LUA di vong tuong Nhan Nam: DAT (đạt 7, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | KD4-08 tui chu U, tu (239,234): lay du 3 boc duoi 45 giay | DAT |
| 2 | KD4-08 tui chu U, tu (226,240): lay du 3 boc duoi 45 giay | DAT |
| 3 | KD4-08 tui chu U, tu (222,255): lay du 3 boc duoi 45 giay | DAT |
| 4 | KD4-08 tui chu U, tu (260,240): lay du 3 boc duoi 45 giay | DAT |
| 5 | KD4-08 tui chu U, tu (240,270): lay du 3 boc duoi 45 giay | DAT |
| 6 | KD4-08 tui chu U, tu (232,238): lay du 3 boc duoi 45 giay | DAT |
| 7 | KD4-09 dang vong qua tuong thi khong bo boc | DAT |

## LUA logic 01: DAT (đạt 49, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | LUA-L1-01 khong tich AOE thi khong ra chieu | DAT |
| 2 | LUA-L1-02 AOE: dung chieu trong Pet, dung ten | DAT |
| 3 | LUA-L1-03 khong co chieu AOE thi khong danh bua | DAT |
| 4 | LUA-L9-01 dang co pet, tu doi pet bat: giu nguyen | DAT |
| 5 | LUA-L9-02 chua co pet thi xuat | DAT |
| 6 | LUA-L9-03 khong tu doi thi xuat dung pet da chon | DAT |
| 7 | LUA-L17-01 thieu mau: goi pet phu | DAT |
| 8 | LUA-L17-02 chua keo pet chinh ve | DAT |
| 9 | LUA-L17-03 dung chieu xong tra pet chinh | DAT |
| 10 | LUA-L17-04 goi mai khong duoc: het 8 lan thi tha | DAT |
| 11 | LUA-L17-05 nghi 60 giay | DAT |
| 12 | LUA-L17-06 het nghi thi goi lai | DAT |
| 13 | LUA-L17-07 du mau thi tha | DAT |
| 14 | LUA-L17-08 tra pet chinh | DAT |
| 15 | LUA-L6-01 doc trang thai danh trong Player | DAT |
| 16 | LUA-L6-02 dang tat | DAT |
| 17 | LUA-L11-01 chet thi bao hut | DAT |
| 18 | LUA-L11-02 khong co chieu thi bao hut | DAT |
| 19 | LUA-L11-03 phim F bao da ra | DAT |
| 20 | LUA-L3-01 doi truong cach 10 o: chay toi | DAT |
| 21 | LUA-L3-02 cach 5 o: dung | DAT |
| 22 | LUA-L3-03 dang danh, cach 14 o: khong bo quai | DAT |
| 23 | LUA-L3-04 dang danh, cach 20 o: chay toi | DAT |
| 24 | LUA-L3-05 LA_KEY thi khong chay | DAT |
| 25 | LUA-L3-05 KHONG_KEY thi khong chay | DAT |
| 26 | LUA-L3-05 TAT thi khong chay | DAT |
| 27 | LUA-L3-05 TAM thi khong chay | DAT |
| 28 | LUA-L3-06 khong thay, khac may: dung cho | DAT |
| 29 | LUA-L3-07 khong thay, cung may: di toi map cua doi truong | DAT |
| 30 | LUA-L3-08 theo ten | DAT |
| 31 | LUA-L3-09 ten rong | DAT |
| 32 | LUA-L3-10 dang thao tac thi khong chay | DAT |
| 33 | LUA-L3-11 chet thi khong chay | DAT |
| 34 | LUA-L3-12 khong goi chay don dap | DAT |
| 35 | LUA-L4-01 bam dong y: C�c h� c� �ng � truy�n t�ng v� L�c D߽ng? | DAT |
| 36 | LUA-L4-01 bam dong y: B�n c� mu�n v�o ph� b�n kh�ng? | DAT |
| 37 | LUA-L4-01 bam dong y: #cFF0000еi tr߷ng tri�u t�p#r c�c h� | DAT |
| 38 | LUA-L4-02 khong bam: C� ch�c mu�n h�y v�t ph�m n�y? | DAT |
| 39 | LUA-L4-02 khong bam: D�ng 5 nguy�n b�o � truy�n t�ng? | DAT |
| 40 | LUA-L4-02 khong bam: Truy�n t�ng t�n ph� 10 v�ng? | DAT |
| 41 | LUA-L4-02 khong bam: C� �ng � giao d�ch? | DAT |
| 42 | LUA-L4-02 khong bam: B�n mu�n r�i �i? | DAT |
| 43 | LUA-L4-02 khong bam: Mua v�t ph�m n�y? | DAT |
| 44 | LUA-L4-02 khong bam: B�ng l� ch�a bi�t | DAT |
| 45 | LUA-L4-03 khong co bang | DAT |
| 46 | LUA-LG2-01 khong co duong thi ghi dau ket | DAT |
| 47 | LUA-LOG2-01 dung dang, bo xuong dong | DAT |
| 48 | LUA-LOG2-02 loai sai thi log thuong | DAT |
| 49 | LUA-LOG2-03 tham so nil khong loi | DAT |

## LUA ve thanh: DAT (đạt 30, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | LUA-VT-01 tui chua day thi khong ve | DAT |
| 2 | LUA-VT-02 day tui: ve thanh, ban het | DAT |
| 3 | LUA-VT-03 quay lai bai cu | DAT |
| 4 | LUA-VT-04 cac buoc | DAT |
| 5 | LUA-VT-05 ban dung NPC mac dinh | DAT |
| 6 | LUA-VT-06 tra lai cau hinh di duong | DAT |
| 7 | LUA-VT-07 chi co mon bao ve: khong ban, dung cho o thanh | DAT |
| 8 | LUA-VT-08 tui het day thi ve bai | DAT |
| 9 | LUA-VT-09 ban khong duoc: bo buoc, co log | DAT |
| 10 | LUA-VT-10 NPC da nho | DAT |
| 11 | LUA-VT-11 day tui thi cat ca module | DAT |
| 12 | LUA-VT-12 trong pho ban thi khong ve | DAT |
| 13 | LUA-VT-13 Thuong nhan dang chay thi khong ve | DAT |
| 14 | LUA-VT-14 do hong: sua roi ve | DAT |
| 15 | LUA-VT-15 bang nguong thi chua ve | DAT |
| 16 | LUA-VT-16 sua khong duoc: thoi, nghi 10 phut | DAT |
| 17 | LUA-VT-17 dang nghi thi khong ve lai | DAT |
| 18 | LUA-VT-18 het nghi thi xet lai | DAT |
| 19 | LUA-VT-19 dang lam nhiem vu thi khong cat ngang de sua | DAT |
| 20 | LUA-VT-20 thieu do: mua, moi lan toi da 99 | DAT |
| 21 | LUA-VT-21 con 1 mon thi chua ve | DAT |
| 22 | LUA-VT-22 NPC khong ban: log, nghi | DAT |
| 23 | LUA-VT-23 tui chua doc duoc thi khong ve | DAT |
| 24 | LUA-VT-24 mau thap chua du 5 giay | DAT |
| 25 | LUA-VT-25 mau thap 5 giay: tri lieu roi ve | DAT |
| 26 | LUA-VT-26 chet thi huy vong | DAT |
| 27 | LUA-VT-27 Dia Phu: ra thanh, khong quay lai | DAT |
| 28 | LUA-VT-28 NPC khong mo cua hang 40 giay thi bo buoc | DAT |
| 29 | LUA-VT-29 qua 20 phut thi huy vong | DAT |
| 30 | LUA-VT-30 co ban kinh bai: de FightStep tu len bai | DAT |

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

## LUA pho ban t_logic02: DAT (đạt 21, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | M3 TA_ ket: thu lai 1 lan roi dung | DAT |
| 2 | M3 SM_ ket: thu lai 1 lan roi dung | DAT |
| 3 | M3 CT_ ket: thu lai 1 lan roi dung | DAT |
| 4 | M3 CP_ ket: thu lai 1 lan roi dung | DAT |
| 5 | M3 LT_ ket: thu lai 1 lan roi dung | DAT |
| 6 | M3 BTD_ ket: thu lai 1 lan roi dung | DAT |
| 7 | M3 TN_ ket: thu lai 1 lan roi dung | DAT |
| 8 | M3 CD_ ket: thu lai 1 lan roi dung | DAT |
| 9 | M3 KC_ ket: thu lai 1 lan roi dung | DAT |
| 10 | M3 TC_ ket: thu lai 1 lan roi dung | DAT |
| 11 | M3 ket nam trong hang doi thao tac van thay | DAT |
| 12 | M3 ket ngan roi het: khong dung | DAT |
| 13 | M3 van di duoc xa: khong dung | DAT |
| 14 | M3 Q bang tu lo | DAT |
| 15 | M3 Ky nang song: chi tim lai duong, khong dung | DAT |
| 16 | QuenKet xoa het nho ket | DAT |
| 17 | M4 doc hut mon phai 8 giay: cho | DAT |
| 18 | M4 qua 10 giay moi dung | DAT |
| 19 | M1 doc hong 2 lan thi bo o, khong lap mai | DAT |
| 20 | M1 hong 1 lan chua bo o | DAT |
| 21 | M2 ban do khong co duong: 60 giay thi bo o | DAT |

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
| 1 | GUI-CFG-02 bat het: 25 o toi dung module | DAT |
| 2 | GUI-CFG-03 ten cay co dau, nhay, gach cheo con nguyen | DAT |
| 3 | GUI-CFG-04 Trung Ac, Chinh tuyen luon tat | DAT |

## GUI->LUA cau hinh tat: DAT (đạt 3, hỏng 0, đã biết 0)

| # | Testcase | Kết quả |
|---|---|---|
| 1 | GUI-CFG-02 tat het: 25 o toi dung module | DAT |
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


## DOT BIEN ui_helpers: DAT (đạt 22, hỏng 0, đã biết 0)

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
| 14 | test bat duoc: ban ca mon bao ve | DAT |
| 15 | test bat duoc: nhat: bo qua mon bao ve | DAT |
| 16 | test bat duoc: hoi sinh som | DAT |
| 17 | test bat duoc: nhan loi moi nguoi la | DAT |
| 18 | test bat duoc: ban kinh > thanh >= | DAT |
| 19 | test bat duoc: uu tien nguoc thu tu | DAT |
| 20 | test bat duoc: danh xac chet | DAT |
| 21 | test bat duoc: cong nham diem | DAT |
| 22 | test bat duoc: xep tui khong cho 60 giay | DAT |
