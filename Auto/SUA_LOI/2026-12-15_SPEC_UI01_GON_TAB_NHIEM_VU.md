# SPEC UI-01 (45t): gọn tab Nhiệm vụ

- Ngày: 2026-12-15. Sandy yêu cầu (kèm ảnh tab Nhiệm vụ). Phân tích: Claude. Code: agy.
- File: `src/KL3DAuto.Gui/MainForm.cs`. Chỉ GUI, không sửa Lua.

## Lý do
- Trừng Ác (Phó Kiếp Sinh Đại Lý) và Tàng Bảo Đồ (Ngô Giới Tô Châu) là cùng Q 229020 "Trừng hung đả đồ" trên server.
- Xây Dựng đã là 1 chữ trong Q Bang hội.
- Lv28-40 không có ở bản Kiếm Long này.

## Quy tắc
KHÔNG xoá control và KHÔNG xoá field cấu hình (`TrungAc`, `XayDung`, `TanThu`) để không lệch thứ tự ô của .ini cũ (CLAUDE.md quy tắc 5). Dùng ẩn + ép tắt.

## Việc làm (số dòng là ước lượng, tìm theo tên)
1. **Trừng Ác** (`_cboxTrungAc`, ~989): `Visible = false`, `Checked = false`. Khi đọc hồ sơ cũ (~3468) và khi đẩy cấu hình xuống Lua (~4157) luôn coi `TrungAc = false` (`ModTrungAc.Config.Enabled = false`). Bỏ tooltip của nó (~1044).
2. **Tàng Bảo Đồ** (`_cboxBTD`): đổi chữ "Tàng Bảo Đồ (demo)" thành "Tàng Bảo Đồ". Tooltip mô tả BTD-3: nhận Q Trừng hung ở Ngô Giới (Tô Châu), mỗi vòng 1000 tiền, đi tới điểm dùng Trừng ác lệnh, giết quái, nhặt Bảo tàng đồ, trả Q; ô vòng; ô "Mở BTĐ nhặt được".
3. **Xây Dựng** (`_cboxXayDung`, ~990): `Visible = false`, `Checked = false`; luôn coi `XayDung = false` ở các chỗ dùng (~3251, ~3471, ~3853, ~4214, ~4232, ~4243). Muốn chạy Xây Dựng thì chọn chữ Xây Dựng trong cài đặt Q Bang hội.
4. **Lv28-40** (`_cboxTanThu`): đổi chữ thành "Q Tân Thủ", khoá giống các ô "chưa mở" (thêm vào bảng locked dùng hàm `Off(...)` để có màu vàng), tooltip: "Q Tân Thủ (Lv28-40): chưa có trên bản Kiếm Long này." Luôn coi `TanThu = false` khi đẩy xuống Lua.
5. **Q Bang hội** (~1167): đổi "Q Bang hội (demo)" thành "Q Bang hội". Sửa luôn chú thích dòng ~109 bỏ chữ demo.
6. **Bố cục**: hàng Trừng Ác/Lv28-40/Tàng Bảo Đồ sau khi ẩn Trừng Ác: đặt "Q Tân Thủ" ở x=24 và "Tàng Bảo Đồ" ở x=158 (hàng BTĐ vòng/Mở BTĐ bên dưới căn theo), chỉ đổi `Location`, không đổi thứ tự `Controls`. Hàng Luyện Kim/Xây Dựng/Tụ Bảo Bồn: để trống chỗ Xây Dựng hoặc dời Tụ Bảo Bồn sang x=140 (chỉ `Location`).
7. Ghi changelog mục 45t trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## Check test
- Mở hồ sơ cũ có TrungAc/XayDung = true: không chạy `ModTrungAc`, Q bang không tự thêm chữ Xây Dựng.
- .ini cũ nạp không lệch ô.
- Ảnh tab khớp mô tả.
