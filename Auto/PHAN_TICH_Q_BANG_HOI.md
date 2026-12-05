# Phân tích Nhiệm vụ Bang hội (Q bang theo "chữ") — 05/12

Tài liệu này chỉ phân tích, **chưa viết code**. Code chỉ bắt đầu khi Sandy đã trả lời các câu hỏi ở mục 6.

Nguyên tắc (Sandy 01:23): mọi việc đều ưu tiên đi qua Core.dll, tức là gọi hàm của chính game trên luồng game.
- Địa chỉ hàm dò bằng RTTI hoặc mẫu byte, có kiểm tra; sai thì tự tắt.
- Chỉ khi game không có hàm phù hợp mới dùng Lua/UI, và tài liệu này ghi rõ từng chỗ như vậy.

## 1. "Chữ" là gì

Mỗi "chữ" là **một công trình trong thành bang**. Mỗi công trình có một NPC giao nhiệm vụ riêng, và mỗi chữ ứng với một loại Q.

Nguồn: menu "Bang" của iAuto. Mô tả của bang KiếmKhách trong game cũng ghi: "MN TP TRUNG LÀM Q BANG **CHỮ NHA** NHÉ".

| Chữ (công trình) | Loại Q | Tên nhiệm vụ để dò trong sổ nhiệm vụ | NPC / vị trí trong thành (theo iAuto, bản TLBB) |
|---|---|---|---|
| **Nha** (Nha môn) | Xây Dựng | "Xây dựng nhiệm vụ" (`#{MS_CL_106}` ở một số server) | NPC ở (100,55) |
| **Nha** | Nghiên Cứu | "Nghiên cứu nhiệm vụ" / `#{MS_CL_142}` | (100,55) |
| **Trường** (Diễn võ trường) | Khuếch Trương | "mở rộng" / `#{MS_CL_33}` | (148,96) |
| **Thương** (Chợ) | Thương Nghiệp | "thương nghiệp" / "Nhiệm Vụ Chợ" / `#{MS_CL_26}` | Mộc Dịch (46,91) |
| **Công** | Công Trình | "Nhiệm vụ công trình" / `#{MS_CL_01}` | (66,55) |
| **Thư** (Thư các) | Kỹ Thuật | "Nhiệm vụ kỹ thuật" / "khoa kỹ" / `#{MS_CL_21}` | (74,93) |
| **Lật / Lương** (kho lương) | Phát Triển | "Nhiệm vụ phát triển" / `#{MS_CL_13}` | (129,99) |
| **Binh** | Quốc Phòng | ID nhiệm vụ 600031 / 600032 / 600033 / 600034 / 600044 | Võ Đại Uy (135,50) |

**Đã kiểm tra trên game của bạn (PID 3204, ZzHàNhizZ, bang KiếmKhách):**
- Đang có nhiệm vụ **600038 "Xây dựng nhiệm vụ"**. Sổ nhiệm vụ ghi: "Mai Lĩnh Sơn Hoa Viên, Sơn Việt Tử Tế `{_INFOAIM120,71,33,-1}` đã cướp Hoàng Lê Mộc …, cần các hạ đi đoạt lại".
- Biến nhiệm vụ: `0,600038,2,300014,40004275,300373,1,0`.
- Như vậy Kiếm Long dùng **đúng hệ nhiệm vụ thành bang kiểu TLBB** mà iAuto đang xử lý:
  - mã `{_INFOAIM x,y,scene}` chỉ chỗ cần đến;
  - mã `#{BHRW_091224_1}` là đuôi chú thích;
  - biến 0 = 1 nghĩa là đã xong.

## 2. Các auto khác làm thế nào

| Auto | Có Q bang? | Ghi chú |
|---|---|---|
| **iAuto** (phân tích: `REA/iAuto/`; mã: `E:\TLBB\Lauto\LAuto\src\iAuto\Class106.cs`; máy này: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto`, `method_7` … `method_14`) | **Có, đủ 8 loại** | Nguồn tham khảo chính. Mình chỉ đọc để hiểu cách làm, không chép code. |
| GAutoFree (bản decompile) | Không | Chỉ có Bách Hoa Duyên, Dưa Hấu Bang, Bón Hoa… |
| GAuto (crack) | Không thấy | |
| KLAuto | Chưa làm | Chỉ ghi "Bang (8 việc xây dựng/nghiên cứu…)" trong bảng kiểm kê iAuto. |

### Khung chung của iAuto (giống nhau cho mọi chữ)
1. Mỗi vòng, đọc sổ nhiệm vụ: duyệt `DataPool:GetPlayerMission_Memo(i)`, i = 0..19, tìm theo tên nhiệm vụ của chữ đó (riêng Quốc Phòng tìm theo ID).
   - `GetPlayerMission_Variable(i,0)==1` nghĩa là **Done**.
   - Không thấy nhiệm vụ nào nghĩa là **None**.
   - Còn lại thì lấy nội dung mô tả để xử lý tiếp.
2. **None**:
   - về thành bang (`method_387`), chạy tới NPC của chữ;
   - bấm dòng hội thoại mang tên nhiệm vụ;
   - `QuestFrameMissionContinue(1)`, rồi `QuestFrameMissionComplete(0)` để trả nhiệm vụ cũ nếu còn;
   - nói chuyện lại với NPC, bấm dòng nhận, `QuestFrameAcceptClicked()`.
3. **Done**: về NPC của chữ, bấm dòng nhiệm vụ, rồi Continue và Complete để trả.
4. **Đang làm**: tách loại theo **chữ đầu câu** hoặc từ khoá trong mô tả, xem bảng ở mục 3.
5. Xong một vòng thì lặp lại. iAuto không giới hạn số lần: game hết lượt thì NPC không giao nữa, và iAuto chuyển sang việc khác.
6. Hủy nhiệm vụ: chỉ Quốc Phòng có hủy riêng loại 600032 (tuỳ chọn trong cài đặt), dùng `DataPool:Mission_Abnegate_Popup`.

## 3. Các dạng việc bên trong mỗi chữ (nhận theo mô tả nhiệm vụ)

| Dạng | Nhận biết (theo iAuto) | Việc phải làm | Có ở chữ |
|---|---|---|---|
| **A. Đi đánh / đoạt lại** | Có `{_INFOAIM x,y,scene}`, không thuộc dạng khác (ví dụ Q đang có: "…cướp … đi đoạt lại") | Chạy tới (x,y,scene), đánh quái quanh đó tới khi biến 0 = 1. Một số loại phải dùng vật phẩm nhiệm vụ trong túi (`TaskTools7_10/11/15`) | Tất cả |
| **B. Lấy / Đem đồ cho NPC** | Bắt đầu bằng "Lấy", "Đem", "Sau đó" | Chạy tới INFOAIM, nói chuyện với NPC tên `#R…#W`, bấm dòng nhiệm vụ | Công, Lật, Thư, Trường, Nha |
| **C. Thư mật / Mật tín / Đến…** | "thư mật", "Mật tín", "Mật thư", "Đi đến", "Đến…", "Nhận được" | Đưa thư: chạy tới INFOAIM, nói với NPC `#R…#W`, bấm dòng, Continue | Nha (Xây Dựng, Nghiên Cứu) |
| **D. Diệt sạch** | "Từ…" hoặc "Tiêu diệt tất cả" / "diệt … tất cả" | Tới INFOAIM, đánh hết quái ở đó | Công, Lật, Thư, Trường |
| **E. Mua đồ ở Hà Sinh Tài** | Có "Hà Sinh Tài" hoặc "95,152" | Tới Lạc Dương (95,152), mở cửa hàng Hà Sinh Tài, mua món `#Y…#`, rồi về nộp | Mọi chữ |
| **F. Tìm đồ (Thương hội / chợ)** | Bắt đầu bằng "Tìm", không có INFOAIM | Tới NPC ở (65,40) scene 224 (Tiền Trang / Thương hội), mở trang hàng (script 181000, dòng 4), lật tối đa 11 trang để tìm món ghi trong nhiệm vụ rồi mua. **Tốn tiền, giá không cố định** | Công, Thương, Thư, Lật, Trường, Nha |
| **G. Hộ tống / Bảo hộ** | "Hộ tống", "Bảo hộ" | Nói với NPC của chữ để nhận người cần hộ tống, rồi đi kèm (iAuto chỉ bấm hội thoại và đứng chờ) | Nha, Lật, Trường |
| **H. Đáp đúng (câu hỏi)** | Bắt đầu bằng "Đáp đúng" | Trả lời câu hỏi của NPC. iAuto xử lý chung với dạng "Tìm" | Lật, Thư, Trường |
| **I. Chỉ điểm đệ tử / help train** | "chỉ điểm", "help train", vật phẩm `detu` / `disciple` | Dùng vật phẩm đệ tử (kéo người mới), dạng riêng của Khuếch Trương | Trường |
| **J. Thương Nghiệp – Sổ Sách / Thông báo** | "Thông báo…", "#YSổ Sách#W", "Mục Dịch" | Thông báo: tới NPC `#R…#W` bấm dòng. Sổ Sách: tới INFOAIM, dùng vật phẩm "Sổ Sách" | Thương |
| **K. Quốc Phòng** | 600031 Tuần La (dùng "Tuần La Lệnh" để lấy toạ độ, tới đó đánh), 600032 / 600033 / 600034 (tới điểm, nói với NPC, bấm dòng 2/10), 600044 (đánh) | Như cột bên | Binh |

## 4. Cách làm đề xuất cho Kiếm Long (ưu tiên Core)

| Việc nhỏ | Qua Core (hàm game) | Ghi chú |
|---|---|---|
| Đọc sổ nhiệm vụ (tên, mô tả, ID, biến 0) | Lua `DataPool:GetPlayerMission_*` | Đây là hàm của game đã đăng ký sẵn vào Lua, dùng được ngay (đã đọc thử ở trên). Không cần Core riêng. |
| Đi tới (x,y,scene), qua cổng thành bang | `GAutoAdapter.MoveTo/GoToMap` (đang dùng) | Đã có. Phải xác minh đường vào thành bang của bang bạn (mục 6). |
| Tìm NPC theo tên hoặc toạ độ, mở hội thoại | **Core** `KL3D_FindNpc` + `KL3D_TalkNpc` (hàm gửi CGCharDefaultEvent của game) | Đã có, đang dùng cho Thương nhân. |
| Bấm dòng hội thoại, Continue / Complete / Accept | Lua `QuestFrameOptionClicked`, `QuestFrameMissionContinue`, `QuestFrameMissionComplete`, `QuestFrameAcceptClicked` | **Lua/UI.** Chưa thấy hàm C++ riêng nào đáng gọi thay. Nếu cần sẽ dò thêm `CGEventRequest` / `CGMissionAccept` / `CGMissionSubmit` bằng RTTI rồi gọi qua hàm game, như cách đã làm với CGShopSell. |
| Đánh quái quanh INFOAIM | Auto train đang có (bật/tắt đánh) + **Core** danh sách đối tượng | Đã có. |
| Dùng vật phẩm nhiệm vụ trong túi | Lua `ActivateBagItem` (hàm dùng vật phẩm của game) | Lua/UI. |
| Mua ở Hà Sinh Tài (shop NPC) | Lua shop của game (`NpcShop` / `BuyItem`) | Lua/UI. Cần dò hàm khi tới lượt. Có thể dùng gói `CGShopBuy` qua Core giống CGShopSell (đã thấy 9 chỗ dựng gói này). |
| Tìm và mua ở Thương hội (dạng F) | UI Thương hội, lật trang | **Lua/UI**, rủi ro tốn tiền, nên hỏi trước. |
| Hủy nhiệm vụ | Lua `DataPool:Mission_Abnegate_Popup` | Lua/UI. |

**Khuyên dùng:** làm theo khung và cách nhận biết của iAuto, vì iAuto là auto duy nhất có đủ 8 chữ, và sổ nhiệm vụ của Kiếm Long khớp định dạng iAuto đọc. Phần di chuyển, tìm NPC và mở hội thoại thì dùng Core sẵn có của mình.

Thứ tự làm đề xuất:
1. Khung chung (đọc sổ, nhận, trả).
2. Dạng A, B, C, D: chỉ đi, đánh và nói chuyện.
3. Dạng E: mua ở NPC.
4. Dạng G, J, K.
5. Dạng F, H, I chỉ làm khi bạn đồng ý, vì tốn tiền hoặc phải trả lời câu hỏi.

## 5. Chưa biết (phải dò trên game)

1. Bang KiếmKhách có thành bang không, và thành ở scene nào. Đã biết 279 Đông Tây Hồ và 295 Đông Nhạn Nam là thành bang. Cách vào thành: NPC cổng ở đâu.
2. Toạ độ NPC của từng chữ trong thành bang Kiếm Long. Toạ độ của iAuto là của TLBB, rất có thể khác.
3. Tên dòng hội thoại nhận và trả nhiệm vụ của từng NPC trên Kiếm Long.
4. Hà Sinh Tài có ở Lạc Dương (95,152) trên Kiếm Long không. Lần dò này không thấy NPC trong bán kính 15, nhưng nhân vật lúc đó có thể đứng xa.
5. Scene 224 (Tiền Trang / Thương hội) trên Kiếm Long là gì.
6. Số lượt Q bang mỗi ngày, và phần thưởng (bang cống, tiền).

## 6. Sandy trả lời (05/12 02:15) và cách đã làm

"Tham khảo iAuto" nghĩa là **demo**. GUI có ghi "(demo)", sau này chỉnh khi dò được dữ liệu Kiếm Long.

| # | Câu hỏi | Sandy | Đã làm |
|---|---|---|---|
| 1 | Vào thành bang | Dò theo iAuto, vào qua NPC bang Lạc Dương / Đại Lý / Tô Châu | NPC bang 3 thành (toạ độ chính rồi phụ) + dòng "Vào thành"; tự học scene thành, có ô điền tay |
| 2 | Chữ nào | Cả 8, thứ tự tự do | 8 ô chữ, mặc định tích hết |
| 3 | Toạ độ / lời thoại | Theo iAuto, sửa sau | **demo** |
| 4 | Cách nhận / trả | Tham khảo iAuto | **demo**: chu trình Continue/Complete/Accept |
| 5 | Đánh quái | Cấu hình hiện tại, chết thì dừng Auto Q | auto-train của game; chết thì bỏ tích Q bang |
| 6 | Mua Hà Sinh Tài | Chưa, ghi lại | **TODO**: gặp thì dừng, báo tên món (`C.MuaHaSinhTai = false`) |
| 7 | Thương hội / Tìm | Tham khảo iAuto | **demo**: mở Thương hội rồi dừng, mua tay |
| 8 | Đáp câu hỏi | Tham khảo iAuto | **demo**: như dạng Tìm |
| 9 | Hộ tống / đệ tử | Tham khảo iAuto | **demo**: hộ tống bấm hết dòng như iAuto; chỉ điểm đệ tử thì dừng |
| 10 | Quốc Phòng | Tham khảo chính xác iAuto | **demo**: 600031 Tuần La Lệnh, 600032/33/34 nói chuyện loại 10/2, 600044 đánh; hủy 600032 tuỳ chọn |
| 11 | Nhiều nhân vật | 1 nhân vật 1 lúc, cài riêng | Cấu hình riêng từng nhân vật |
| 12 | Thứ tự / lượt | Tự do theo iAuto | **demo**: Q đang giữ trước; 2 lần nhận hụt thì coi là hết lượt |
| 13 | Đội | 1 mình | Không xử lý đội |

Code nằm ở `lua/modules/mod_q_bang.lua` (QB-1) và GUI tab Nhiệm vụ. Xem `THAY_DOI_VA_SUA_LOI.md` mục 21.

> **Cập nhật 05/12 (QB-2):** `mod_q_bang.lua` đã viết lại theo đúng các nhánh iAuto trong bảng dưới (danh sách chữ có thứ tự ▲▼, ô "Hủy Q Bang Nguyên Liệu", tự mua). Cột "mod_q_bang.lua hiện tại" là bản QB-1 trước khi sửa. Xem `THAY_DOI_VA_SUA_LOI.md` mục 27.

## 7. Đối chiếu chi tiết iAuto ↔ `mod_q_bang.lua` (05/12, theo yêu cầu "chọn list giống iAuto, từng Q y chang")

> Bản đầy đủ kèm ánh xạ mã nguồn và đoạn trích: **`REA/iAuto/QBang_iAuto.md`**; tổng quan iAuto: `REA/iAuto/SUMMARY_iAuto.md`.

Nguồn trên máy này: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto` (bản dịch ngược; máy kia ở `E:\TLBB\...`).
Chỉ đọc để mô tả hành vi, không chép code. Hàm iAuto: `Class106.method_7` (Quốc Phòng), `_8` (Công Trình), `_9` (Nghiên Cứu),
`_10` (Xây Dựng), `_11` (Phát Triển), `_12` (Khuếch Trương), `_13` (Kỹ Thuật), `_14` (Thương Nghiệp); vào thành `method_387`.

### 7.1 Giao diện và thứ tự chạy của iAuto
- Menu chuột phải của nhân vật → **"Q Bang"** → 8 mục tick (đúng thứ tự trong menu):
  `Nha -> Xây Dựng`, `Nha -> Nghiên Cứu`, ─, `Trường -> Khuếch Trương`, `Thương -> Thương Nghiệp`, `Công -> Công Trình`, `Thư -> Kỹ Thuật`, `Lật -> Phát Triển`, `Binh -> Quốc Phòng`.
- Mỗi mục là **1 việc** trong danh sách việc chung của nhân vật (cùng danh sách với các việc khác: trồng trọt, sư môn…).
  Mỗi nhịp iAuto chạy **việc đầu tiên** trong danh sách mà có hàm xử lý → thứ tự = thứ tự việc trong danh sách.
- Mình **không thấy** chỗ nào iAuto tự bỏ một chữ khi hết lượt (khác các việc khác có `List_5.Remove`). Tức là chữ đứng đầu chạy mãi; người dùng tự bỏ tick.
- Tab Cài đặt có 2 ô liên quan:
  - **"Hủy Q Bang Nguyên Liệu"**: Q dạng "Tìm…"/"Đáp đúng…" thì **hủy Q** thay vì đi mua (hủy theo tên Q, đồng thời hủy mọi Q có biến 0 = 2, tức Q thất bại).
  - **"Hủy Q Binh Môn Phái"**: hủy Q 600032 (và Q thất bại) — đã có ở mình (`C.HuyQP600032`).

### 7.2 Khung chung mỗi chữ (iAuto)
1. Đang ở **phó bản riêng của Q** (scene đặc biệt, xem 7.4) → đánh/đi theo kịch bản phó bản, không đọc sổ.
2. Đọc mô tả Q **một lần** (tìm theo tên Q, không phân biệt hoa thường; ở vài server dùng mã `#{MS_CL_xx}`), cắt đuôi `#{BHRW_091224_1}`; trả `Done` (biến 0 = 1) / `None` (không có) / nội dung.
   Sổ nhiệm vụ chưa mở thì mở (`PushEvent('TOGLE_MISSION')`) và chờ 1 s.
3. Xử lý theo dạng (7.3). Làm xong 1 thao tác thì xoá bộ nhớ đệm, nhịp sau đọc lại.
4. `Done` **hoặc** `None` → cùng 1 chu trình ở NPC giao Q (NPC thật gần toạ độ chữ nhất, trong thành bang; chưa ở thành thì `method_387` vào thành):
   bấm dòng chứa tên Q (ưu tiên loại 1/3/4) → bấm dòng loại 1 → `Continue(1)` (Công Trình: `Continue(0)`) → `Complete(0)` → nói lại → bấm tên Q → loại 1 (Thương Nghiệp bấm 2 lần) → `Accept`.
5. Vào thành bang: đứng ở NPC bang của thành chính, bấm dòng `#{BHCS_090219_07}` / "Vào thành". Thành bang = scene **501–545**.

### 7.3 Từng chữ: iAuto làm gì, mình đang làm gì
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

### 7.4 Phó bản riêng của Q (iAuto, scene TLBB — **phải dò lại trên Kiếm Long**)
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

### 7.5 Khác biệt ở khung chung
| Việc | iAuto | Mình |
|---|---|---|
| Chọn chữ | 8 việc riêng trong danh sách việc, chạy theo thứ tự danh sách | 1 ô "Q Bang hội" + 8 ô chữ; giữ Q nào làm Q đó, rồi nhận chữ kế tiếp |
| Hết lượt | không tự bỏ (người dùng bỏ tick) | 2 lần nhận hụt → coi là hết lượt, hết cả 8 → dừng |
| Q thất bại (biến 0 = 2) | hủy khi bật 1 trong 2 ô hủy | ✗ chưa xử lý |
| Hủy Q nguyên liệu | có ô "Hủy Q Bang Nguyên Liệu" | ✗ |
| Mua Thương hội / Hà Sinh Tài | tự mua | dừng, làm tay |
| Vật phẩm Q (`TaskTools7_10/11/15`, "Sổ Sách", "Tuần La Lệnh") | tự dùng | chỉ dùng Tuần La Lệnh |
| Quá lâu 1 Q | không có | dừng sau 15 phút |

### 7.6 Cần Sandy quyết trước khi sửa code
1. **Giao diện**: làm danh sách 8 chữ **có thứ tự** (kéo lên/xuống) như iAuto, chữ đầu chạy tới khi hết lượt rồi sang chữ sau? Hay giữ kiểu hiện tại?
2. **Hết lượt**: iAuto không tự chuyển; mình đề xuất giữ "2 lần nhận hụt thì sang chữ sau". Đồng ý?
3. **Tìm / Đáp đúng**: tự mua ở Thương hội như iAuto (tốn tiền), hay thêm ô **"Hủy Q Bang Nguyên Liệu"** như iAuto, hay giữ dừng làm tay?
4. **Hà Sinh Tài**: bật tự mua như iAuto chưa?
5. **Phó bản Q** (7.4): cần Sandy chơi tay 1 lần mỗi chữ bị đưa vào phó bản để mình ghi scene/toạ độ Kiếm Long.
6. **Core**: bấm dòng hội thoại / Continue / Complete / Accept / hủy Q hiện đều là Lua của game. Theo quy tắc dự án, mình đề xuất dò gói `CGEventRequest`/`CGMission*` bằng RTTI để gọi qua Core; trong lúc chờ thì vẫn dùng Lua (ghi rõ lý do). Đồng ý thứ tự này?
