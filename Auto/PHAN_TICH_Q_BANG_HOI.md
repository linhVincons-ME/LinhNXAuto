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
| **iAuto** (`E:\TLBB\Lauto\LAuto\src\iAuto\Class106.cs`, `method_7` … `method_14`) | **Có, đủ 8 loại** | Nguồn tham khảo chính. Mình chỉ đọc để hiểu cách làm, không chép code. |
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
