# BRIEF cho agy: TN-24 (changelog 45v)

Sandy đã duyệt 15/12/2026. CHỈ làm mục F của spec (kèm F+).
CHỈ sửa `lua/modules/mod_thuong_nhan.lua` và changelog mục **45v. [TN-24]**. Không sửa tệp Lua khác. Không xoá hàm đang xuất ở `ModThuongNhan._T`.

## Luật chung
- Đọc hết 2 tệp: `SUA_LOI/2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md` (spec gốc) và `SUA_LOI/2026-12-15_SPEC_QB15_TN24_BO_SUNG.md` (bổ sung, ƯU TIÊN khi khác nhau). Theo `CLAUDE.md`.
- Lua 5.0.1: không `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()`, không dấu `\` trong chuỗi. Dùng `table.getn`, `string.gfind`, `math.mod`. Hàm `local` phải khai báo TRƯỚC chỗ dùng. Một hàm tối đa 32 upvalue và 200 biến local mỗi hàm/tệp: thiếu chỗ thì gắn hàm mới vào bảng module.
- Chữ tiếng Việt so với chữ trong game phải qua `U().ToGame` / `U().GL` như code hiện có.
- KHÔNG commit, KHÔNG đụng `bin/`, KHÔNG build, KHÔNG chạy lệnh terminal. Chỉ đọc/tìm/sửa file.
- Giữ nguyên phần code không liên quan, giữ log chẩn đoán đang có.
- Chỗ nào không rõ hoặc không khớp code thật: DỪNG phần đó và báo, không đoán.
- Changelog: thêm mục vào CUỐI `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` theo kiểu mục 45r/45t: nguyên nhân, sửa gì theo hàm, cách kiểm tra. Chỉ ghi "đã kiểm tra" cho việc thật sự đã làm.

## Cuối cùng
In ra: danh sách hàm đã sửa, phần nào CHƯA làm, và "CÂU HỎI CHO CLAUDE" (ghi "không có" nếu không có).
