# SPEC 47a: Kỳ Cuộc, Túc Cầu, Ác Tặc, Ác Bá làm y chang iAuto (20/12/2026)

Sandy (20/12 19:41): "rà y chang iAuto... giống chính xác tọa độ, cách vào, cả đi nhanh hay chậm; bản Kiếm Long thì nhanh là siêu tốc; Ác Tặc Ác Bá cũng y chang iAuto; chưa rõ thì hỏi kỹ."

Nguồn: `E:\TLBB\Lauto\LAuto\src\iAuto`:
- `Class106.cs`: method_39 (Ác Tặc), method_40 (Ác Bá), method_54 (Túc Cầu), method_62 (Kỳ Cuộc), method_151, method_218, method_422/423/424/427, dòng 20110, 20550, 26174, 28955, 29076.
- `Res_369A2264.resx` mục `[MAP]`. Class210 đọc ini nên **khoá trùng thì lấy dòng cuối**.
- Class5xx: toạ độ NPC.

## 1. iAuto làm từng bước

### 1.1 Kỳ Cuộc (method_62, scene 61)
1. Đi tới Vương Tích Tân `Class576.class530_28` Lạc Dương **(366,228)**. iAuto còn khai báo một Vương Tích Tân thứ hai `class530_29` (270,88), nhưng method_62 không dùng nó. Hội thoại chưa mở thì nói chuyện.
2. Có dòng **script 401001 opt 110** thì bấm, xong lượt (lượt sau làm tiếp).
3. Bấm dòng **script 90 opt 113 (Chậm)**, hoặc **90/112 (Nhanh)** nếu tích menu "Nhanh" hay Setting "Đi cờ nhanh" (`Class226.Boolean_57`). **Mặc định: Chậm.** Chờ 1 s. Trả lời có `#{FBJR_091019_13}` thì cả đội cùng nhận việc.
4. Bấm dòng 401001/-1, đóng hội thoại.
5. Trong scene 61:
   - Gom đội (method_214) và `Player:StopFollow()`.
   - Đánh chung; mục tiêu xa thì chạy tới (26174).
   - **Đi khi rảnh (28955):** đủ 3 điều kiện thì đi tới **vị trí hiện tại + rand(-40,40) mỗi trục**:
     - không có quái quanh > 20 s (`Stopwatch_22`),
     - vào scene > 12 s (`Stopwatch_0`),
     - đứng yên > 3 s (`Stopwatch_3`).
     Tới nơi đứng 3 s mà vẫn rảnh thì đi điểm khác ngay (không chờ lại 20 s).
   - **Rảnh > 60 s và boss chưa chết:** method_423, đi điểm ngẫu nhiên trên **vòng tròn bán kính 40** quanh vị trí hiện tại (scene 61 không có `[MAP]`).
   - **Boss chết** (`Boolean_30`): chờ **20 s**, đi tới **Tế Thánh (40,40)**. Cách < 8 ô thì `QuestFrameOptionClicked(-1,44000,0)` và bấm NPC "tethanh".

### 1.2 Túc Cầu (method_54, scene 233)
1. Đi tới Vu Thiên Thiên `Class584.class530_20` Tô Châu **(285,242)**. iAuto còn khai báo một Vu Thiên Thiên thứ hai `class530_21` **(188,148)**, không dùng.
2. Nói chuyện, chờ 1 s, bấm dòng có chữ **"Hoành Tảo Mẫu Đơn Uyển"**. **Không có cấp 2.** Trả lời có `#{FBJR_091019_13}` thì bỏ việc.
3. Trong scene 233:
   - Chỉ gom đội (method_214) và theo đội (method_367). **Không đi lang thang.**
   - Đánh chung; mục tiêu xa thì chạy tới (26174).
4. **Ra:** khi đang "về" (`Boolean_33`) và cách (37,31) < 5 ô thì nói NPC "dongthe", bấm **"Đưa ta về Tô Châu"**.

### 1.3 Ác Tặc (method_39, method_218, method_151; scene trong 170)
1. Chọn ngẫu nhiên 1 map trong **3 Tung Sơn, 4 Thái Hồ, 6 Vô Lượng Sơn, 7 Kiếm Các, 8 Đôn Hoàng** (Setting `Boolean_14` thì luôn là 4). Đi tới **(100,100)** của map đó.
2. Trong map đó:
   - method_151 tìm NPC Ác Tặc gần nhất: tên có "c T" + "o Ph", dài 15 ký tự (nghi là "Ác Tặc Đạo Phỉ"), hoặc kiểu model "rebel"/"thief". Thấy thì bấm vào. Trả lời `#{FZXX_170414_2…}` thì đội cùng làm.
   - Không thấy thì method_422: đi tới **1 điểm ngẫu nhiên trong `[MAP]` của map đó**. Lấy dòng cuối của mỗi khoá, ví dụ `8=276,145-220,158-…`, `3=65,54-104,90-…`, `4=122,60-…`, `6=43,172-…`, `7=106,47-…`.
3. Trong scene **170**:
   - Có quái trong 18 ô thì đánh.
   - **Boss chết** (quái có danh hiệu, máu 0) thì chờ **12 s** rồi method_365. Gói 21 (`method_378(21)`) nghi là rời phó bản.
   - Rảnh thì method_423: đi **lần lượt các điểm `[MAP]170`** (dòng cuối: `90,80-96,84-110,44-103,16-59,23-32,25-20,31-19,21-45,76-23,95`). Cách điểm ≤ 5 ô thì sang điểm sau.

### 1.4 Ác Bá (method_40; phó bản 173..181, 618, 681, 742, 829, 1001)
1. Dùng **Key Ác Bá** (một đội viên giữ key, `Int32_40`; key ở người khác thì chuyển đội trưởng cho người đó).
2. Ở map phái của mình (`Int32_48`, scene 9..17):
   - method_151 tìm NPC (rebel/thief…) để bấm vào. Trả lời `#{FBJR_091019_12}` thì cả đội làm.
   - Không thấy thì method_422: đi điểm ngẫu nhiên trong `[MAP]` của map phái (9..17).
   - Không ở map phái thì đi tới (100,100) map phái.
3. Trong phó bản:
   - Có quái trong 18 ô thì đánh, theo đội.
   - **Boss** (model "acba"/"tyrant") máu 0 thì chờ **15 s** rồi rời.
   - Rảnh:
     - lần đầu method_427(8): đi lệch **±8 ô** quanh vị trí hiện tại;
     - sau đó method_423: đi **lần lượt các điểm `[MAP]` của phó bản**, ví dụ 173 Thiếu Lâm dòng cuối `92,113-107,95-91,110-71,84-109,84-95,76-96,79-95,130`, 180 Tinh Túc `96,134-95,101-96,74-74,53-95,50`.

## 2. So với Auto hiện tại

| Bước | iAuto | Auto (46z / ATAB-2) | Khác |
|---|---|---|---|
| KC NPC | Vương Tích Tân (366,228) | (271,88), theo Tiên nhân chỉ lộ KL | Toạ độ (hỏi Q1) |
| KC cách vào | 401001/110 → 90/113 (Chậm) hoặc 90/112 (Nhanh) → 401001/-1 | bấm theo chữ "kỳ cuộc", cấp 2 chữ "nhanh"/"chậm" | Sửa: bấm theo script/opt trước, chữ "siêu tốc" cho Nhanh |
| KC Nhanh/Chậm | Mặc định Chậm, có menu chọn | `C.Nhanh` chỉ trong Lua, không có ô | Thêm ô (hỏi Q3) |
| KC đi khi rảnh | rảnh 20 s + vào > 12 s + đứng yên 3 s → ±40; tới nơi 3 s đi tiếp; rảnh 60 s → vòng tròn 40 | rảnh 20 s → ±40; tới nơi chờ lại 20 s | Sửa thời gian |
| KC ra | boss chết 20 s → Tế Thánh (40,40), 44000/0 | giống | Tên boss (hỏi Q4) |
| TC NPC | Vu Thiên Thiên (285,242) | (187,147) | Toạ độ (hỏi Q1) |
| TC cách vào | chỉ dòng "Hoành Tảo Mẫu Đơn Uyển" | thêm cấp 2 + Nhận | Bỏ cấp 2 |
| TC trong | không đi lang thang | đi lang thang ±40 | Bỏ lang thang |
| TC ra | lúc "về", (37,31) "Đưa ta về Tô Châu" | 3 lần lang thang không quái → (37,31) | Hỏi Q6 |
| Ác Tặc | map ngẫu nhiên 3/4/6/7/8 → (100,100) → tìm NPC Ác Tặc, đi điểm `[MAP]` → vào 170 → đi điểm `[MAP]170` → boss chết 12 s → rời | chỉ tuần tra map 48 khi đã đứng trong đó, ở ngoài thì đứng yên | Khác hẳn, viết lại |
| Ác Bá | key → map phái, tìm NPC/đi điểm `[MAP]` → phó bản → ±8 rồi điểm `[MAP]` → boss chết 15 s → rời | NPC cố định ở map phái → phó bản 182..190, 3 điểm, đứng 20 s mỗi điểm | Khác hẳn, viết lại |

## 3. Câu hỏi cho Sandy (chưa code Ác Tặc / Ác Bá trước khi có trả lời)
Xem báo cáo gửi Sandy 20/12. Câu trả lời ghi vào mục 4.

## 4. Tra lại nguồn (Sandy 19:49 "iAuto / GAuto có thông tin không?")
- **Toạ độ trong map iAuto = Kiếm Long, chỉ khác số map.**
  - GAuto (`GAuto_Auto_Full/TLBB.db`, bảng Map) dùng số Kiếm Long:
    - 44 Trân Long Kỳ Cuộc (khớp log 18:25);
    - 48 Dã Ngoại Phỉ Trại;
    - 139..147 "<phái> (Phó Bản)" (bảng PhuBanRaVao);
    - 516 Mẫu Đơn Uyển.
  - iAuto dùng số TLBB cũ: 61, 170, 173..181, 233.
  - Bằng chứng toạ độ trùng: `[MAP]170` ≈ GAuto ATAB 48 / `pathpoints.txt [ACTAC]`; `[MAP]173` (dòng đầu) = GAuto ATAB 9; `[MAP]180` = GAuto ATAB 16.
- **Bảng đổi số map:** 61→44, 170→48, 173 TL→139, 174 CB→140, 175 MG→141, 176 VĐ→142, 177 TLong→143, 178 TD→144, 179 NM→145, 180 TT→146, 181 TS→147, 233→516. Map 3/4/6/7/8/9..17 giữ nguyên số.
- **NPC thành:** iAuto có cả (270,88) Vương Tích Tân (`Class576.class530_29`) và (188,148) Vu Thiên Thiên (`Class584.class530_21`). Hai chỗ này trùng Tiên nhân chỉ lộ Kiếm Long (271,88)/(187,147) → dùng toạ độ Kiếm Long.
- **Tên NPC:**
  - Ác Tặc = "Ác Tặc Tạo Phản" (GAuto strings dòng 9627; iAuto mẫu tên "c T"+"o Ph", dài 15).
  - Ác Bá = "Giang hồ tà đạo" (GAuto strings dòng 9629 "Thief Raid"; iAuto khoá "gianghot").
- **"Key Ác Bá"** là nhân vật dẫn đội, không phải vật phẩm:
  - iAuto đọc tin hệ thống từ phút 55 đến phút 05 có "giangho" + tên phái (dòng 16861), rồi chuyển đội trưởng cho đội viên thuộc phái đó (method_40).
  - Auto chạy từng nhân vật nên đi **phái của chính nhân vật**, giống đội trưởng iAuto.
- **Sau khi boss chết** iAuto không tự ra: method_365 = kỹ năng 21 "Triệu hồi" (lên ngựa; GAuto SkillDataNew 21). Hệ thống tự đưa ra.
- **Bấm NPC Ác Tặc/Ác Bá** (method_151, Class520.method_0):
  - Có dòng 50013/-1 thì bấm dòng đó; không thì **bấm lần lượt mọi dòng**. Chờ 5 s.
  - Ác Bá: bấm cùng 1 NPC quá 10 s mà chưa vào thì bỏ NPC đó.
- **Còn hỏi Sandy:** tên boss Kỳ Cuộc; Túc Cầu kết thúc thế nào; giờ/lượt ở Kiếm Long; chỗ đặt ô Siêu tốc.

## 5. Sửa (giao agy)

### 5.1 lua/modules/kl_quest.lua — `KLQuest.WanderFight(st, scene, radius, nowMs, tag, noWander)`
- Thêm tham số `noWander`: true thì không bao giờ đi lang thang (Túc Cầu).
- Đổi thời gian đi lang thang cho đúng iAuto (dòng 28955 + method_62/method_423):
  - Theo dõi đứng yên: lưu `st.lpX, st.lpY`. Mỗi lượt vị trí đổi > 0.5 ô thì `st.stillAt = nowMs`.
  - Điều kiện đi: rảnh (`nowMs - st.lastFightAt >= 20000`), `nowMs - st.enterAt >= 12000`, đứng yên ≥ 3000 ms, chưa có điểm đang đi.
  - Chọn điểm:
    - rảnh ≥ 60000 ms: điểm trên vòng tròn bán kính 40 (method_423): `x = px + rand(-40,40)`, `dy = floor(sqrt(1600 - (x-px)^2))`, `y = py + dy` hoặc `py - dy` (ngẫu nhiên 1/2);
    - còn lại: `px + rand(-40,40)`, `py + rand(-40,40)`.
    - Giới hạn như cũ.
  - Tới nơi / KET_CUNG / 25 s: bỏ điểm, đặt tâm đánh mới. **KHÔNG** đặt lại `lastFightAt` (đứng yên 3 s mà vẫn rảnh thì đi tiếp ngay như iAuto).

### 5.2 lua/modules/mod_ky_cuoc.lua (KC-3)
- `ModKyCuoc.NPC` chỉ còn `{ scene = 0, npc = "Vương Tích Tân", x = 271, y = 88 }`. `PickNpc` trả NPC đó.
- **Cách vào theo iAuto method_62**, mỗi lượt 1 bước, dùng `Q.Queue`, cách ≥ 1 s:
  1. Mở hội thoại (`Q.TalkAt`). Log `"dòng NPC: " .. Q.OptionsText()`.
  2. Có dòng script 401001 opt 110 thì bấm nó, đợi 1 s rồi đọc lại dòng (log `"dòng cấp 2: …"`). Không có thì bấm dòng có chữ "kỳ cuộc"/"trân long" (dự phòng). Không có cả hai thì log, DỪNG `KHONG_THAY_DONG`.
  3. Chọn tốc độ:
     - `C.Nhanh`: dòng script 90 opt 112, không có thì dòng có chữ "siêu tốc";
     - không: dòng 90/113, không có thì dòng có "kỳ cuộc"/"bình thường"/"chậm"/"tiến vào" mà **không** có "siêu tốc".
     - Đợi 1 s.
  4. Có dòng 401001/-1 thì bấm, rồi `ui.NpcClose()`. Đặt `st.clickAt`, chờ vào 44 tối đa 12 s như cũ.
- **Ra theo iAuto (dòng 29076, 20550):** boss chết 20 s thì `GAutoAdapter.MoveTo(40,40,44,…)`. Cách (40,40) < 8 ô thì:
  - `Q.Call("QuestFrameOptionClicked", -1, 44000, 0)`;
  - rồi `Q.TalkAt` với Tế Thánh (NpcFind theo tên trong 60 ô quanh (40,40), không có thì (40,40)) để bấm NPC; mở được thì log dòng và bấm dòng có chữ rời/ra/về.
  - Thử 5 lần mỗi 3 s như cũ.
- Gọi `Q.WanderFight(..., "KC")` (không noWander).

### 5.3 lua/modules/mod_tuc_cau.lua (TC-2)
- `ModTucCau.SCENE = 516` (Mẫu Đơn Uyển, GAuto). `IsInside` = scene 516, hoặc `LearnedScene`, hoặc tên có "mẫu đơn". Giữ học scene.
- **Cách vào theo iAuto method_54:** `Q.TalkAt(187,147,1,"Vu Thiên Thiên")`. Mở được thì log dòng; sau 1 s (Queue) bấm **chỉ** dòng có chữ "hoành tảo mẫu đơn uyển" (dự phòng "mẫu đơn"). **Không** bấm cấp 2, **không** QuestFrameAccept. Đặt `st.clickAt`, chờ vào 12 s. Không vào được thì log dòng hiện tại và DỪNG `CHUA_VAO_DUOC`. Bỏ dùng `KLQuest.EnterVia`.
- **Trong map:** `Q.WanderFight(st, scene, C.BanKinh, nowMs, "TC", true)` (không đi lang thang). **Bỏ** luật "3 lần lang thang → về (37,31)".
- Giữ hàm ra (37,31) "Đưa ta về Tô Châu" nhưng chỉ chạy khi `ModTucCau.Config.TuVe == true` (mặc định false, iAuto chỉ về khi có lệnh). Ra khỏi map thì `TC_DUNG_XONG`.

### 5.4 lua/modules/mod_ac_tac_ac_ba.lua (ATAB-3, viết lại theo iAuto method_39/40/151/218/422/423/424/427)
- Giữ tên bảng/Config (`EnabledAcTac`, `EnabledAcBa`), hàm `Step(nowMs, force)`, `Reset()`, `InstSect(scene)` (nếu file khác còn gọi), `MENPAI_MAP`, `MySect()`. Trạng thái trả về tiền tố `ATAB_`. Khi đánh trả `"ATAB_AT_DANH_TRAIN"` / `"ATAB_AB_DANH_TRAIN"` (GUI xoay kỹ năng theo `_DANH_TRAIN`).
- `ModAcTacAcBa.PTS` = bảng điểm `[MAP]` iAuto đã đổi số map Kiếm Long (mục 6, chép nguyên).
- `AC_TAC_MAPS = {3,4,6,7,8}`, `AC_TAC_INST = 48`, `AB_INST = {[139]=9,[140]=10,[141]=11,[142]=12,[143]=13,[144]=14,[145]=15,[146]=16,[147]=17}`.
- **Hàm đi tuần trong phó bản `PatrolInst(st, pts, nowMs)`** (method_424):
  - Lần đầu chọn chỉ số điểm gần nhân vật nhất.
  - Cách điểm hiện tại ≤ 5 ô thì sang điểm sau, hết thì quay lại điểm 1.
  - `GAutoAdapter.MoveTo(x, y, scene, nowMs, 3)`.
- **Trong phó bản (Ác Tặc 48 / Ác Bá 139..147):**
  - Có quái sống trong 18 ô (`KLQuest.ListMobs`, flag 0, hp ≠ 0) thì `st.mobAt = nowMs`.
  - `nowMs - st.mobAt <= 2000` thì đánh: `KL3DUI.FightStep(false, 18, -1, px, py, nowMs)`, nhặt mỗi 3 s, trả `_DANH_TRAIN`.
  - Ngược lại:
    - **chỉ Ác Bá**, lần đầu trong phó bản (`not st.did8`): đi tới `px + rand(-8,8)`, `py + rand(-8,8)` (method_427), đặt `st.did8 = true`;
    - sau đó `PatrolInst` theo `PTS[scene]`, trả `ATAB_xx_DI_DIEM_i`.
  - Đổi scene thì xoá `st.idx`, `st.did8`, `st.mobAt`.
- **Ác Tặc ngoài phó bản:**
  - `st.atMap` chưa có thì chọn ngẫu nhiên trong `AC_TAC_MAPS`, log `"Ác Tặc: chọn map N (tên)"`.
  - Chưa ở `st.atMap` thì `GAutoAdapter.MoveTo(100,100,st.atMap,…)`.
  - Ở map đó: tìm NPC tên "Ác Tặc Tạo Phản" gần nhất trong tầm nhìn (`KL3DUI.NpcFind(ui.ToGame("Ác Tặc Tạo Phản"), px, py, 100)`).
    - Có: `Q.TalkAt(npc.x, npc.y, map, "Ác Tặc Tạo Phản", nowMs, "actac", 3)`. Mở được thì bấm theo mục 4 (50013/-1, không có thì lần lượt mọi dòng qua Queue cách 300 ms), log dòng, chờ 5 s.
    - Không có: đang đứng yên thì đi tới 1 điểm ngẫu nhiên trong `PTS[map]` (method_422), log 1 lần mỗi điểm. Đang đi thì đi tiếp tới điểm đó.
- **Ác Bá ngoài phó bản:**
  - Map phái = `MySect()`. Không rõ thì trả `ATAB_AB_KHONG_RO_MON_PHAI`.
  - Chưa ở map phái thì `MoveTo(100,100,sect)` (iAuto method_111(100,100,Int32_48)).
  - Ở map phái: tìm NPC "Giang hồ tà đạo" gần nhất (bỏ sid trong `st.abBad`).
    - Có: TalkAt + bấm như Ác Tặc. Bấm cùng sid quá 10 s chưa vào thì `st.abBad[sid] = true`.
    - Không có: đi điểm ngẫu nhiên `PTS[sect]` (method_422).
- **Không** dùng NPC cố định/script 9035 cũ, **không** dùng GAutoAdapter.Patrol và DwellMs nữa. Xoá bảng SECT/INST_POINTS cũ (giữ `MENPAI_MAP`).
- Bảng điểm `[MAP]` lấy **dòng cuối** mỗi khoá (Class210 ghi đè).

### 5.5 GUI src/KL3DAuto.Gui/MainForm.cs (cần build sau 46w)
- Hàng Tàng Kinh Các (dòng ~1104): đổi sang overload 4 ô, thêm `out _cboxKCSieuToc, "Siêu tốc", 335` ở **cuối** hàng. Field mới `_cboxKCSieuToc` (khai báo cùng dòng `_cboxTangKinhCac…`).
  - Tooltip: "Kỳ Cuộc chọn dòng Siêu tốc (iAuto: Nhanh, 90/112). Bỏ tích = Chậm (90/113), mặc định như iAuto."
- Cấu hình: thêm `KCSieuToc` cuối danh sách bool (cùng chỗ `TucCau`); đọc GUI/map như `TucCau`. Chuỗi Lua dòng ModKyCuoc thêm `; c.Nhanh = " + B(cfg.KCSieuToc) + "`.
- `"Ác Bá (demo)"` → `"Ác Bá"`. Tooltip Ác Tặc / Ác Bá viết lại theo 5.4 (ngắn), bỏ "(demo)".

## 6. Bảng điểm [MAP] iAuto đổi sang số Kiếm Long (chép nguyên vào `ModAcTacAcBa.PTS`)
```
ModAcTacAcBa.PTS = {
    [3] = { {65,54}, {104,90}, {64,125}, {115,155}, {54,180}, {50,264}, {112,255}, {92,222}, {154,174}, {204,202}, {122,42}, {217,176}, {231,242}, {204,275}, {268,273}, {269,224}, {272,134}, {283,77} }, -- iAuto [MAP] 3
    [4] = { {122,60}, {125,117}, {114,162}, {95,210}, {45,227}, {95,275}, {130,213}, {185,190}, {226,234}, {245,180}, {215,129}, {175,85}, {175,47}, {249,67}, {277,122}, {265,196} }, -- iAuto [MAP] 4
    [6] = { {43,172}, {49,268}, {81,266}, {97,220}, {82,183}, {124,160}, {129,207}, {159,269}, {152,178}, {146,154}, {187,142}, {176,84}, {180,48}, {146,50}, {136,82}, {88,49}, {56,52}, {91,80}, {139,130}, {93,129}, {41,82}, {54,160}, {197,232}, {265,263}, {230,248}, {234,224}, {232,254}, {272,94}, {269,64}, {253,40}, {228,91}, {181,64} }, -- iAuto [MAP] 6
    [7] = { {106,47}, {151,44}, {141,79}, {186,95}, {216,45}, {245,74}, {237,54}, {256,105}, {218,149}, {171,160}, {257,238}, {260,264}, {275,278}, {230,271}, {178,277}, {217,239}, {128,238}, {85,269}, {49,251}, {110,214}, {68,180}, {48,139}, {45,89}, {65,50} }, -- iAuto [MAP] 7
    [8] = { {276,145}, {220,158}, {255,56}, {171,103}, {144,54}, {188,67}, {105,50}, {97,69}, {133,108}, {75,170}, {43,240}, {122,176}, {66,267}, {129,236}, {111,278}, {151,269}, {179,212}, {219,249}, {255,261} }, -- iAuto [MAP] 8
    [9] = { {118,107}, {137,136}, {135,79}, {90,74}, {69,64}, {66,108}, {67,146}, {94,108} }, -- iAuto [MAP] 9
    [10] = { {93,100}, {127,111}, {130,149}, {146,108}, {153,55}, {102,60}, {41,58}, {43,143} }, -- iAuto [MAP] 10
    [11] = { {115,139}, {156,143}, {153,113}, {93,50}, {56,41}, {41,87}, {41,153}, {80,148}, {45,114} }, -- iAuto [MAP] 11
    [12] = { {45,138}, {46,168}, {53,183}, {70,174}, {109,165}, {54,184}, {40,147}, {60,185}, {72,142}, {78,96} }, -- iAuto [MAP] 12
    [13] = { {105,108}, {130,117}, {145,151}, {159,157}, {159,140}, {121,70}, {78,60}, {44,41} }, -- iAuto [MAP] 13
    [14] = { {147,116}, {146,146}, {97,125}, {68,56}, {53,88}, {49,159}, {97,125}, {145,58} }, -- iAuto [MAP] 14
    [15] = { {96,83}, {57,142}, {36,108}, {45,41}, {94,37}, {142,106}, {146,153}, {146,46} }, -- iAuto [MAP] 15
    [16] = { {83,132}, {50,134}, {69,107}, {48,86}, {65,99}, {94,95}, {109,117}, {145,93} }, -- iAuto [MAP] 16
    [17] = { {94,118}, {68,93}, {47,138}, {47,74}, {130,52}, {118,98}, {133,76}, {143,136} }, -- iAuto [MAP] 17
    [48] = { {90,80}, {96,84}, {110,44}, {103,16}, {59,23}, {32,25}, {20,31}, {19,21}, {45,76}, {23,95} }, -- iAuto [MAP] 170
    [139] = { {92,113}, {107,95}, {91,110}, {71,84}, {109,84}, {95,76}, {96,79}, {95,130} }, -- iAuto [MAP] 173
    [140] = { {83,98}, {69,107}, {69,90}, {43,110}, {45,76}, {56,58}, {84,65}, {67,68} }, -- iAuto [MAP] 174
    [141] = { {98,145}, {97,104}, {96,79}, {97,69}, {106,68}, {97,54} }, -- iAuto [MAP] 175
    [142] = { {102,167}, {80,135}, {81,104}, {59,101}, {77,86}, {46,58}, {87,57}, {94,58}, {87,55}, {74,139} }, -- iAuto [MAP] 176
    [143] = { {95,115}, {75,108}, {114,106}, {96,90}, {70,54}, {42,48}, {86,36}, {109,36}, {153,46}, {146,57}, {122,65}, {96,38} }, -- iAuto [MAP] 177
    [144] = { {46,149}, {67,145}, {123,136}, {142,126}, {146,57}, {64,61}, {52,67}, {120,90}, {127,75}, {110,92} }, -- iAuto [MAP] 178
    [145] = { {89,144}, {86,88}, {66,112}, {52,90}, {46,47}, {113,110}, {112,101}, {95,61}, {95,41}, {51,61}, {44,51}, {57,56}, {38,109}, {53,89}, {95,41} }, -- iAuto [MAP] 179
    [146] = { {96,134}, {95,101}, {96,74}, {74,53}, {95,50} }, -- iAuto [MAP] 180
    [147] = { {78,115}, {110,118}, {80,97}, {73,98}, {113,96}, {94,63}, {61,49}, {61,62}, {119,50}, {94,47}, {105,38}, {38,34} }, -- iAuto [MAP] 181
}
```

## 7. Sandy trả lời 19:57 → sửa thêm (47a-2)
- **Ác Bá không cần key đúng môn phái:**
  - Nhân vật đi tới **phái được hệ thống báo có Giang hồ tà đạo**, không chuyển đội trưởng.
  - Cách bắt tin: mỗi lượt Step so `KL3DUI._lastSysMsg.text` với lần trước. Tin mới chứa "tà đạo" hoặc "giang hồ" (qua `KLQuest.HasKey`) thì dò tên phái: Thiếu Lâm 9, Cái Bang 10, Minh Giáo 11, Võ Đang 12, Thiên Long 13, Tiêu Dao 14, Nga My/Nga Mi 15, Tinh Túc 16, Thiên Sơn 17.
  - Có tên phái thì đặt `st.abSect = map`, `st.abSectAt = nowMs`, log `"Ác Bá: hệ thống báo Giang hồ tà đạo ở <phái> (map N)"`.
  - `abSect` hết hạn sau 40 phút. Chưa có `abSect` thì đi phái mình (`MySect()`), như iAuto.
  - Đi liên phái bằng `GAutoAdapter.MoveTo` (đã có dịch trạm phái→phái 46y-2).
- **A. Tên boss Kỳ Cuộc:**
  - Dữ liệu client Kiếm Long (Config.axp) bị mã hoá KLR1, không đọc. Tiên nhân chỉ lộ, iAuto, GAuto đều không có quái map 44.
  - → Giữ dự phòng (chờ hệ thống đưa ra) + log "KC: quái trong scene" lần đầu, để lấy tên boss từ lần chạy đầu.
- **B. Túc Cầu:** hệ thống tự đưa ra. `TuVe` mặc định false, giữ nguyên.
- **C. Giờ:**
  - Kỳ Cuộc cả ngày.
  - Ác Tặc chỉ đi tìm NPC khi giờ ∈ {13,15,17,19,21,2}. Ác Bá chỉ khi giờ ∈ {0,4,10,12,16,20,22} và phút ≤ 30 (cùng khung tin báo phút 55–05: cho phép từ phút 55 của giờ trước).
  - Ngoài giờ: không đi tìm. Đứng yên và trả `ATAB_AT_CHO_GIO` / `ATAB_AB_CHO_GIO`, log 1 lần mỗi giờ.
  - Đang trong phó bản thì vẫn đánh và đi điểm bất kể giờ.
  - Không giới hạn lượt.
  - Giờ lấy `os.date("*t")`.
- **D. GUI:**
  - Đổi ô Kỳ Cuộc thành **"Kỳ Cuộc (Thường)"**, ô **"Siêu tốc"** đặt ngay cạnh phải ô Kỳ Cuộc.
  - Hàng Tàng Kinh Các: Tàng Kinh Các x=24, Kỳ Cuộc (Thường) x=118, Siêu tốc x=236, PHLM x=318. Thứ tự Controls không quan trọng vì khoá .ini theo tên field.
  - Mặc định không tích.
