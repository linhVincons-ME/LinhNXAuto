# SPEC Q3-02: hàm bỏ dấu sai khi game đặt bảng mã 1252, Auto không nhận ra map Q3 (28/12/2026)

## Lỗi
28/12 14:59:45 (ZzHàNhizZ, trong map "Dã ngoại trại phỉ", bảng "Các hạ có chắc muốn rời khỏi phụ bản?."): log chỉ có "Tự đồng ý chuyển cảnh: bỏ qua bảng lạ", không có dòng `Q3-01` nào. `IsInQ3Map` trả false nên không huỷ, không ra.

Nguyên nhân: `KL3DRender.dll` gọi `setlocale(LC_CTYPE, "")`, dùng chung ucrtbase với `LuaPlus.dll`. Windows để bảng mã 1252 thì `string.lower` hạ cả byte 0xC0-0xDE. `GL()` gọi `string.lower` sau bảng `VLOW` nên các chữ VISCII bị dồn vào nhau: ạ->õ, ỉ->ỳ, ỏ->ỷ, ẳ->ữ, ũ->ỹ, ủ->ỵ. `StripAccent` ra "da ngooi troi phy", "son troi doi vuong", "roi khyi phu ban".
Test cũ chạy ở locale "C" nên không bắt được. Đặt locale như game: bộ Q3 đạt 11, hỏng 14.

## Sửa
1. `lua/kl3d_ui_helpers.lua`, `GL()`: không gọi `string.lower` trên chuỗi game. Chỉ hạ A-Z và các chữ trong `VLOW`, kết quả không phụ thuộc locale. Cách làm: thêm A-Z -> a-z vào `VLOW` ngay sau khi khai báo bảng (vòng lặp `string.char`), rồi `local r = table.concat(out)`. Giữ cache và chữ ký hàm. Sửa chú thích dòng ~83 cho đúng.
2. `lua/modules/mod_q12_to_chau.lua`, `GetAccentMap()`: khi `ui.ToGame`/`ui.GL` chưa có thì trả bảng rỗng nhưng KHÔNG lưu vào `ACCENT_MAP`, để lần sau dựng lại.
3. `tests/lua/host/LuaHost.cs`: trước `lua_open()` gọi `setlocale(2, <LC>)` của `ucrtbase.dll` (Cdecl, LC_CTYPE = 2). `<LC>` lấy từ biến môi trường `KL_LOCALE`, mặc định `English_United States.1252`. Trả về null thì in `LOI_NAP locale` và thoát mã khác 0.
4. `tests/run_tests.py`: hai bộ "LUA Q3 To Chau" chạy ở cả hai locale: mặc định (1252) và `KL_LOCALE=C`. Tên bộ có ghi locale. Không giảm số phép thử tối thiểu.
5. `tests/lua/unit/t_ui_helpers.lua`: thêm phép thử: `GL(ToGame("Dã ngoại trại phỉ"))` bằng `GL(ToGame("DÃ NGOẠI TRẠI PHỈ"))`; `GL` của từng chữ thường có dấu (a ă â e ê i o ô ơ u ư y với 5 dấu, và đ) bằng chính nó; các chữ đó cho ra kết quả khác nhau từng đôi. Tăng số tối thiểu 203 trong `run_tests.py` theo số phép thử thêm.
6. Ghi mục Q3-02 vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` và một dòng vào mục lục `SUA_LOI/README.md`.

## Ràng buộc
Lua 5.0.1 theo CLAUDE.md mục 4. Giữ bảng mã, BOM và kiểu xuống dòng của từng file. Không đổi chỗ khác, không đổi `vang_khongdoi.txt`.
