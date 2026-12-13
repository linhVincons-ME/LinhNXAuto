# BRIEF cho agy: XP-01 Xa phu theo iAuto — changelog 45k

Spec (đã được Sandy duyệt, làm ĐÚNG theo spec): `SUA_LOI/2026-12-13_SPEC_XP01_XA_PHU_THEO_IAUTO.md`. Đọc hết spec trước.

## Chỉ được sửa
- `lua/gauto_adapter.lua`
- Tạo mới `.ai/briefs/XP01_changelog.md` chứa nội dung mục changelog `### 45k. [XP-01] ...` (cùng kiểu mục 45i/45j trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: nguyên nhân, sửa gì theo hàm, cách kiểm tra). KHÔNG sửa trực tiếp `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, `SUA_LOI/README.md`, `lua/kl3d_ui_helpers.lua`, `lua/modules/mod_q_bang.lua` (một tiến trình khác đang sửa các file này cùng lúc; Claude sẽ tự chèn changelog). Nếu thấy BẮT BUỘC phải sửa file khác thì dừng, ghi vào mục "CÂU HỎI CHO CLAUDE".

## Quy tắc
- Lua 5.0.1: không dùng `#`, toán tử `%`, `string.gmatch`, `select('#')`, `...` kiểu 5.1; dùng `table.getn`, `string.gfind`, `math.mod`, `arg` cho vararg.
- Không xoá code cũ liên quan chức năng: chú thích lại (`--[[ ... ]]` hoặc `--` từng dòng) kèm ghi chú `-- bo theo XP-01 45k, thay bang XA_PHU_LINES`. Cẩn thận chú thích khối không được chứa `]]` bên trong.
- Không chạy lệnh terminal; chỉ đọc/tìm/sửa file. Auto đang chạy và tự nạp lại lua khi file đổi: hãy sửa xong trọn vẹn, nhất quán trong một lần ghi, rà kỹ cú pháp (end/then/do khớp) trước khi lưu.

## Điểm cần làm (tóm tắt, chi tiết trong spec)
1. Thêm `GAutoAdapter.XA_PHU_LINES = { "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }` và `GAutoAdapter.XA_PHU_SKIP = { "Lâu Lan" }` cạnh bảng `XA_PHU` (~dòng 127).
2. `XaPhuDest(city)` (~1376): trả về các scene tìm được bằng tên BẰNG ĐÚNG (trim) trong `KLMapGraph.Scenes` cho 3 tên trên (bỏ qua 3 thành chính 0/1/2, và bỏ tên nằm trong XA_PHU_SKIP); không thấy tên nào thì log 1 lần `Xa phu: khong tim thay map '<ten>' trong KLMapGraph`. Vẫn cộng `XA_PHU_DEST` điền tay (nếu có) nhưng cũng loại Lâu Lan và 3 thành chính.
3. Bỏ bước học: chú thích `LearnXaPhu` (~1386) và đoạn gọi nó trong luồng đi map (~1070-1076, `_xp.learned`). Cạnh `xp` trong `GetEdges` (~316) dùng `XaPhuDest` mới.
4. `UseDichTram` (~1213) nhánh `gatetype == "xp"`: chọn dòng có text (trim) BẰNG ĐÚNG `destName`; dòng chứa tên trong XA_PHU_SKIP không bao giờ bấm. Không chuỗi con, không theo vị trí. Giữ nguyên chờ hộp 8 s, DoConfirm, chờ đổi map 10 s, 2 lần không đổi map -> DtNext + bỏ cạnh như cũ. Lần đầu mở hộp Xa phu ở mỗi thành: log các dòng `Xa phu <NPC>: dong i '<text>' script=<s> opt=<o>` bằng `DtLogOptions` sẵn có (1 lần mỗi thành).
5. Không xuống ngựa khi nói chuyện Xa phu; không thêm cạnh xp giữa 3 thành chính.

## Cuối cùng
Ghi tóm tắt các thay đổi (hàm + dòng) và mục "CÂU HỎI CHO CLAUDE" (nếu có) vào cuối `.ai/briefs/XP01_changelog.md` dưới tiêu đề `## BÁO CÁO AGY`.
