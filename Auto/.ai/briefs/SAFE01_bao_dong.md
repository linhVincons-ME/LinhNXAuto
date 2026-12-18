# BRIEF cho agy: SAFE-01 Báo động & đứng im — changelog 46c

Spec (Sandy đã duyệt "Theo đề xuất" 18/12, làm ĐÚNG theo spec): `SUA_LOI/2026-12-18_SPEC_SAFE01_BAO_DONG_VA_DUNG_IM.md`. Đọc hết spec và `CLAUDE.md` trước.

## Được sửa
- `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `src/KL3DAuto.Gui/GLogin.cs` (chỉ phần báo mất kết nối / thoát game), file .cs mới nếu cần cho danh sách báo động (nhớ thêm vào .csproj nếu project không tự gom *.cs).
- Lua module (`lua/modules/*.lua`) CHỈ khi cần nối số đếm vào trạng thái (spec 2.2) — tránh nếu được.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `### 46c. [SAFE-01] ...` ở CUỐI file (sau 46a), cùng kiểu các mục 45z/46a: nguyên nhân, sửa gì theo hàm, danh sách `IdleWhitelistPrefixes` và nguồn từng mã, cách kiểm tra.

## Quy tắc
- Ô mới thêm vào CUỐI nhóm cha / cuối danh sách lưu .ini để không lệch thứ tự ô .ini kiểu cũ; cấu hình theo từng nhân vật; .ini cũ không có khoá mới phải đọc được với giá trị mặc định của spec.
- Không dùng MessageBox. Không đụng các ô đang `Off(...)` (Báo động câu hỏi, Báo động PK).
- Nếu sửa Lua: Lua 5.0.1 — không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, chuỗi không chứa `\`.
- Không xoá code cũ liên quan; chỉ thêm.
- KHÔNG chạy lệnh terminal; chỉ đọc/tìm/sửa file. Claude sẽ tự build.
- Gặp chỗ spec không khớp code (tên hàm, trường không có...) thì chọn cách gần nhất với spec và ghi vào mục "CÂU HỎI CHO CLAUDE"; nếu không thể làm thì dừng và ghi lý do.

## Cuối cùng
Tạo `.ai/briefs/SAFE01_bao_cao.md`: tóm tắt thay đổi (file, hàm, dòng) + mục "CÂU HỎI CHO CLAUDE".
