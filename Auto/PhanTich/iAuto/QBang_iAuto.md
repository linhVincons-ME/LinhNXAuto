# Q Bang hội 8 chữ trong iAuto — phân tích hành vi (REA)

Nguồn: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto\` (máy kia: `E:\TLBB\Lauto\LAuto\src\iAuto\`).
Chỉ mô tả hành vi để viết lại cho Kiếm Long; không chép code. Đối chiếu với `lua/modules/mod_q_bang.lua` bản QB-1 (05/12).
Tài liệu dự án liên quan: `PHAN_TICH_Q_BANG_HOI.md`, `THAY_DOI_VA_SUA_LOI.md` mục 21, 26.

> **Cập nhật 05/12 (QB-2):** `mod_q_bang.lua` đã viết lại theo đúng các nhánh iAuto trong bảng dưới (danh sách chữ có thứ tự ▲▼, ô "Hủy Q Bang Nguyên Liệu", tự mua). Cột "mod_q_bang.lua hiện tại" là bản QB-1 trước khi sửa. Xem `THAY_DOI_VA_SUA_LOI.md` mục 27.

## 1. Ánh xạ mã nguồn
| Chữ (menu iAuto) | `Enum17` | Hàm | Dòng trong `Class106.cs` | Tên Q dò trong sổ | NPC giao Q (TLBB) |
|---|---|---|---|---|---|
| Nha -> Xây Dựng | `NhiemVuXayDung` | `method_10` | 2279–2474 | "ây dựng" (server 14.225.202.199 / 115.146.123.246: "MS_CL_106") | gần (100,55) |
| Nha -> Nghiên Cứu | `NhiemVuNghienCuu` | `method_9` | 2036–2276 | "Nghiên cứu nhiệm vụ" / `#{MS_CL_142}` | gần (100,55) |
| Trường -> Khuếch Trương | `NhiemVuKhuyechTruong` | `method_12` | 2686–2971 | "mở rộng" / `#{MS_CL_33}` | gần (148,96) |
| Thương -> Thương Nghiệp | `NhiemVuThuongNghiep` | `method_14` | 3176–3409 | "thương nghiệp" / "Nhiệm Vụ Chợ" / `#{MS_CL_26}` | "Mộc Dịch" (46,91) |
| Công -> Công Trình | `NhiemVuCongTrinh` | `method_8` | 1839–2033 | "Nhiệm vụ công trình" / `#{MS_CL_01}` | gần (66,55) |
| Thư -> Kỹ Thuật | `NhiemVuKyThuat` | `method_13` | 2974–3173 | "Nhiệm vụ kỹ thuật" / "khoa kỹ" / `#{MS_CL_21}` | gần (74,93) |
| Lật -> Phát Triển | `NhiemVuPhatTrien` | `method_11` | 2477–2683 | "Nhiệm vụ phát triển" / `#{MS_CL_13}` | gần (129,99) |
| Binh -> Quốc Phòng | `NhiemVuQuocPhong` | `method_7` | 1531–1836 | ID 600031/32/33/34/44 | điểm cố định `Class569.class530_18` |

Khác:
- Đăng ký hàm: `Class106.cs:9890–9897` (`dictionary4[Enum17.NhiemVu…] = new Action(this.method_…)`).
- Menu: `GUI.Designer.cs:2299` (thứ tự mục), chữ hiển thị `GUI.Designer.cs:2305…2328`; ánh xạ mục → `Enum17` ở `GUI.cs:299–314`.
- Vào thành bang: `Class106.method_387` (`Class106.cs:31162`): tới NPC bang của thành chính, bấm dòng `#{BHCS_090219_07}` / "Vào thành".
- Thành bang: `Class527.method_2(scene)` = `scene >= 501 && scene <= 545` (`Class527.cs:1813`).
- Ô cài đặt: `Setting.Designer.cs:220` "Hủy Q Bang Nguyên Liệu" (`Class226.Boolean_80`), `:229` "Hủy Q Binh Môn Phái" (`Class226.Boolean_81`); gán ở `Setting.cs:674, 698`.
- NPC giao Q = NPC **không phải pet**, tên có dấu cách, **gần toạ độ chữ nhất** (lambda `Class107.method_22…69`).
- Dòng hội thoại "tên Q" bấm qua `Class520.method_7(tên, list_1)` với `list_1 = {1, 3, 4}` (`Class106.cs:41691`).

## 2. Đoạn trích ngắn (để tra, không dùng lại nguyên văn)
- Đọc sổ (`Class106.method_280`, `Class106.cs:24270`): duyệt `DataPool:GetPlayerMission_Memo(cnt)` cnt = 0..19, `string.find(string.lower(name), string.lower(tên))`; biến 0 = 1 → `'Done'`; hết 20 ô → `'None'`.
- Hủy Q (`Class512.method_40/41`, `Class512.cs:266–278`): mở sổ, Q có id/tên khớp **hoặc** `GetPlayerMission_Variable(cnt,0) == 2` → `DataPool:Mission_Abnegate_Popup(cnt, …)`, rồi bấm OK hộp xác nhận.
- Tìm mua ở Thương hội (vd. `Class106.cs:1940–1960`): tới "65,40,224"; lặp i = 1..11: nói NPC đứng trong 3 ô quanh (65,40) → bấm dòng (181000, 4) → bấm dòng thứ i (trang) → nếu món nào trong shop có tên nằm trong mô tả Q thì mua (`method_431`).
- Hà Sinh Tài (vd. `Class106.cs:2419–2437`): tới "95,152,0", nói "Hà Sinh Tài", món = chuỗi giữa `#Y` và `#` trong Q, tìm đúng tên trong shop → mua 1.
- Quốc Phòng 600031 (`Class106.cs:1718–1749`): dùng "Tuần La Lệnh", lấy chuỗi giữa `[` `]` của hội thoại; 3 phần → x = phần 2, y = phần 3; 2 phần → x, y; scene = 501.

## 3. Đối chiếu chi tiết iAuto ↔ `mod_q_bang.lua` (05/12, theo yêu cầu "chọn list giống iAuto, từng Q y chang")

Nguồn trên máy này: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto` (bản dịch ngược; máy kia ở `E:\TLBB\...`).
Chỉ đọc để mô tả hành vi, không chép code. Hàm iAuto: `Class106.method_7` (Quốc Phòng), `_8` (Công Trình), `_9` (Nghiên Cứu),
`_10` (Xây Dựng), `_11` (Phát Triển), `_12` (Khuếch Trương), `_13` (Kỹ Thuật), `_14` (Thương Nghiệp); vào thành `method_387`.

### 3.1 Giao diện và thứ tự chạy của iAuto
- Menu chuột phải của nhân vật → **"Q Bang"** → 8 mục tick (đúng thứ tự trong menu):
  `Nha -> Xây Dựng`, `Nha -> Nghiên Cứu`, ─, `Trường -> Khuếch Trương`, `Thương -> Thương Nghiệp`, `Công -> Công Trình`, `Thư -> Kỹ Thuật`, `Lật -> Phát Triển`, `Binh -> Quốc Phòng`.
- Mỗi mục là **1 việc** trong danh sách việc chung của nhân vật (cùng danh sách với các việc khác: trồng trọt, sư môn…).
  Mỗi nhịp iAuto chạy **việc đầu tiên** trong danh sách mà có hàm xử lý → thứ tự = thứ tự việc trong danh sách.
- Mình **không thấy** chỗ nào iAuto tự bỏ một chữ khi hết lượt (khác các việc khác có `List_5.Remove`). Tức là chữ đứng đầu chạy mãi; người dùng tự bỏ tick.
- Tab Cài đặt có 2 ô liên quan:
  - **"Hủy Q Bang Nguyên Liệu"**: Q dạng "Tìm…"/"Đáp đúng…" thì **hủy Q** thay vì đi mua (hủy theo tên Q, đồng thời hủy mọi Q có biến 0 = 2, tức Q thất bại).
  - **"Hủy Q Binh Môn Phái"**: hủy Q 600032 (và Q thất bại) — đã có ở mình (`C.HuyQP600032`).

### 3.2 Khung chung mỗi chữ (iAuto)
1. Đang ở **phó bản riêng của Q** (scene đặc biệt, xem 7.4) → đánh/đi theo kịch bản phó bản, không đọc sổ.
2. Đọc mô tả Q **một lần** (tìm theo tên Q, không phân biệt hoa thường; ở vài server dùng mã `#{MS_CL_xx}`), cắt đuôi `#{BHRW_091224_1}`; trả `Done` (biến 0 = 1) / `None` (không có) / nội dung.
   Sổ nhiệm vụ chưa mở thì mở (`PushEvent('TOGLE_MISSION')`) và chờ 1 s.
3. Xử lý theo dạng (7.3). Làm xong 1 thao tác thì xoá bộ nhớ đệm, nhịp sau đọc lại.
4. `Done` **hoặc** `None` → cùng 1 chu trình ở NPC giao Q (NPC thật gần toạ độ chữ nhất, trong thành bang; chưa ở thành thì `method_387` vào thành):
   bấm dòng chứa tên Q (ưu tiên loại 1/3/4) → bấm dòng loại 1 → `Continue(1)` (Công Trình: `Continue(0)`) → `Complete(0)` → nói lại → bấm tên Q → loại 1 (Thương Nghiệp bấm 2 lần) → `Accept`.
5. Vào thành bang: đứng ở NPC bang của thành chính, bấm dòng `#{BHCS_090219_07}` / "Vào thành". Thành bang = scene **501–545**.

### 3.3 Từng chữ: iAuto làm gì, mình đang làm gì
Ký hiệu: **=** giống; **≈** gần giống; **≠** khác; **✗** thiếu.

| Chữ / NPC | Dạng Q (nhận biết của iAuto) | iAuto làm | `mod_q_bang.lua` hiện tại |
|---|---|---|---|
| **Xây Dựng** (Nha 100,55; "ây dựng" / MS_CL_106) | "thư mật", "Đi đến", "Mật tín…", "Đến…" | tới INFOAIM, nói NPC `#R..#W`, bấm tên Q, loại 1, **bấm dòng loại 10** | ≈ (mình bấm tên/loại 1 rồi loại 10, nhưng gộp chung với "Lấy/Đem/Sau đó…") |
| | có INFOAIM (dạng còn lại, VD Q đang giữ 600038) | tới điểm; **có NPC đứng trong 3 ô quanh điểm** → nói, bấm tên Q, loại 1, bấm hết; không có → đánh quanh điểm. Túi có vật phẩm `TaskTools7_10` → dùng | ≠ mình chỉ nói khi tìm thấy đúng tên `#R..#W` trong 12 ô; ✗ chưa dùng `TaskTools7_10` |
| | "Hộ tống" | về NPC Nha, bấm tên Q, bấm hết | ≈ (demo) |
| | "Tìm…" không INFOAIM | **về NPC Nha**, bấm tên Q, bấm hết (không đi Thương hội) | ≠ mình mở Thương hội rồi dừng |
| | "Hà Sinh Tài" | tới (95,152) scene 0, mở shop Hà Sinh Tài, mua món `#Y..#` | ✗ dừng (Sandy: chưa bật) |
| **Nghiên Cứu** (Nha 100,55) | "Tìm…" không INFOAIM | Thương hội (65,40) scene 224: 11 lần (nói NPC → dòng 181000/4 → trang i) tìm món có tên trong Q → **mua**; hoặc hủy Q nếu bật "Hủy Q Bang Nguyên Liệu" | ≠ mở Thương hội rồi dừng |
| | "Tìm…" có INFOAIM | đánh quanh điểm; túi có `TaskTools7_11` → dùng | ≈ đánh; ✗ vật phẩm |
| | "Lấy", "thư mật", "Mật thư", "Nhận được", "Mật tín", "Đến" | nói NPC `#R..#W`, bấm tên Q, loại 1 | ≈ |
| | Q kết thúc bằng ",501" | tới điểm trong thành, dùng `TaskTools7_15` | ✗ |
| | "đầu mối" / "manh mối" | dùng `TaskTools7_15` | ✗ |
| | "Hộ tống" | NPC Nha, tên Q, loại 1, bấm hết | ≈ |
| | dạng khác | dùng `TaskTools7_11` nếu có | ✗ |
| **Công Trình** (Công 66,55; "Nhiệm vụ công trình" / MS_CL_01) | "Lấy…", "Đem…" | nói NPC `#R..#W`, tên Q, loại 1 | = |
| | "Từ…" | đánh quanh INFOAIM tới khi xong | = |
| | "diệt" + "tất cả" | **về NPC Công**, tên Q, loại 1, bấm hết (không đánh) | ≠ mình đi đánh |
| | "Tìm…" | Thương hội / hủy | ≠ dừng |
| | Trả/nhận | `Continue(0)` | = (`cont = 0`) |
| **Phát Triển** (Lật 129,99; MS_CL_13) | Lấy/Đem; Từ; Hộ tống/Bảo hộ; Tìm/Đáp đúng; Hà Sinh Tài | như Công Trình; Hộ tống → NPC Lật bấm hết | ≈; Tìm ≠ |
| **Khuếch Trương** (Trường 148,96; "mở rộng" / MS_CL_33) | "Lấy…", "Sau đó…" | nói NPC `#R..#W`, tên Q, loại 1 | = |
| | có INFOAIM ở scene "an toàn" | nói NPC `#R..#W`, bấm dòng loại 10 | ≈ |
| | "Từ…" | đánh | = |
| | Hộ tống / chỉ điểm / help train | NPC Trường, tên Q, loại 1, bấm hết; trong phó bản: cứ 10 s nói với NPC "detu/disciple" bấm loại 10 | ≠ mình dừng ở "chỉ điểm" |
| | Tìm / Đáp đúng | Thương hội / hủy | ≠ |
| **Kỹ Thuật** (Thư 74,93; MS_CL_21) | Lấy/Đem; Từ | như trên | = |
| | "Tiêu diệt tất cả" / "Thư Các" | **về NPC Thư**, bấm hết | ≠ mình đi đánh |
| | Tìm / Đáp đúng | Thương hội / hủy | ≠ |
| **Thương Nghiệp** (Mộc Dịch 46,91; "thương nghiệp" / "Nhiệm Vụ Chợ" / MS_CL_26) | có "95,152" | mua ở Hà Sinh Tài | ✗ dừng |
| | "Thông báo…" | nói NPC `#R..#W`, tên Q, loại 1; xong khi túi có "Sổ Sách" | ≈ |
| | "#YSổ Sách#W" | đánh quanh INFOAIM tới khi túi có "Sổ Sách" | = |
| | "Mục Dịch" (không bắt đầu "Tìm") | Mộc Dịch, tên Q, loại 1, bấm hết | ≠ mình chạy cả chu trình trả/nhận |
| | có INFOAIM | NPC trong 3 ô quanh điểm → nói, bấm hết; không → đánh; dùng `TaskTools7_10` | ≈ / ✗ vật phẩm |
| | Tìm | Thương hội / hủy | ≠ |
| **Quốc Phòng** (Binh, NPC cố định; ID 600031/32/33/34/44) | Done | bấm loại 2 → Continue(1) → Complete(1); bấm loại 3 → Continue(1) → Complete(1) | ≈ (mình gộp cả nhận vào cùng 1 lượt) |
| | None | bấm **mọi** dòng loại 1 rồi mọi dòng loại 3, **không** bấm Accept | ≠ mình có Accept |
| | 600031 Tuần La | dùng "Tuần La Lệnh", đọc `[a,b,c]` → x = b, y = c (hoặc `[x,y]`), scene **501** (thành bang); tới đó dùng Lệnh lần nữa, đánh tới hết quái | ≠ mình lấy 2 số đầu (sai khi có 3 số) và dùng scene hiện tại |
| | 600032 / 600033 / 600034 | tới INFOAIM, nói NPC gần nhất, bấm loại 10 hoặc 2 / loại 2 / loại 10 | ≈ (mình bấm thêm tên Q + loại 1 trước) |
| | 600044 | đánh | = |
| | Hủy 600032 | tuỳ chọn, hủy cả Q thất bại | ≈ (mình chưa hủy Q thất bại) |

### 3.4 Phó bản riêng của Q (iAuto, scene TLBB — **phải dò lại trên Kiếm Long**)
| Chữ | Scene | iAuto làm |
|---|---|---|
| Thương Nghiệp | 124 | đánh, đi về (27,27) |
| Công Trình | 125 | đánh, đi lại giữa (34,24) và (30,27) |
| Phát Triển / Khuếch Trương | 126 | nói NPC gần nhất; không có thì tới NPC "Mê Thất"; đánh |
| Kỹ Thuật | 127 | đánh, đi lại giữa (31,21) và (31,41) |
| Quốc Phòng | 133–141, 155 | đánh |
| Khuếch Trương | 142–150, 154 | đánh, nói NPC đệ tử loại 10 |
| Nghiên Cứu | 151 | đánh; quá 1 phút thì đi (49,48) |
| Xây Dựng | 152, 153 | đánh |
Mình **chưa có** phần này: nếu Q đưa vào phó bản, module sẽ cố chạy về INFOAIM và có thể kẹt.

### 3.5 Khác biệt ở khung chung
| Việc | iAuto | Mình |
|---|---|---|
| Chọn chữ | 8 việc riêng trong danh sách việc, chạy theo thứ tự danh sách | 1 ô "Q Bang hội" + 8 ô chữ; giữ Q nào làm Q đó, rồi nhận chữ kế tiếp |
| Hết lượt | không tự bỏ (người dùng bỏ tick) | 2 lần nhận hụt → coi là hết lượt, hết cả 8 → dừng |
| Q thất bại (biến 0 = 2) | hủy khi bật 1 trong 2 ô hủy | ✗ chưa xử lý |
| Hủy Q nguyên liệu | có ô "Hủy Q Bang Nguyên Liệu" | ✗ |
| Mua Thương hội / Hà Sinh Tài | tự mua | dừng, làm tay |
| Vật phẩm Q (`TaskTools7_10/11/15`, "Sổ Sách", "Tuần La Lệnh") | tự dùng | chỉ dùng Tuần La Lệnh |
| Quá lâu 1 Q | không có | dừng sau 15 phút |

### 3.6 Cần Sandy quyết trước khi sửa code
1. **Giao diện**: làm danh sách 8 chữ **có thứ tự** (kéo lên/xuống) như iAuto, chữ đầu chạy tới khi hết lượt rồi sang chữ sau? Hay giữ kiểu hiện tại?
2. **Hết lượt**: iAuto không tự chuyển; mình đề xuất giữ "2 lần nhận hụt thì sang chữ sau". Đồng ý?
3. **Tìm / Đáp đúng**: tự mua ở Thương hội như iAuto (tốn tiền), hay thêm ô **"Hủy Q Bang Nguyên Liệu"** như iAuto, hay giữ dừng làm tay?
4. **Hà Sinh Tài**: bật tự mua như iAuto chưa?
5. **Phó bản Q** (7.4): cần Sandy chơi tay 1 lần mỗi chữ bị đưa vào phó bản để mình ghi scene/toạ độ Kiếm Long.
6. **Core**: bấm dòng hội thoại / Continue / Complete / Accept / hủy Q hiện đều là Lua của game. Theo quy tắc dự án, mình đề xuất dò gói `CGEventRequest`/`CGMission*` bằng RTTI để gọi qua Core; trong lúc chờ thì vẫn dùng Lua (ghi rõ lý do). Đồng ý thứ tự này?
