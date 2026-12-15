# BRIEF cho agy: UI-01 (changelog 45t)

Sandy yêu cầu (15/12/2026). Thư mục gốc: `Auto/`. Implement exactly `SUA_LOI/2026-12-15_SPEC_UI01_GON_TAB_NHIEM_VU.md`, theo `Auto/CLAUDE.md`.

- Chỉ sửa `src/KL3DAuto.Gui/MainForm.cs` và `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (mục **45t. [UI-01]**). Không sửa Lua.
- Số dòng trong spec là ước lượng: tìm theo tên control/field.
- KHÔNG xoá control hay field, KHÔNG đổi thứ tự `Controls`; chỉ `Visible`, `Checked`, `Text`, `Location`, tooltip, khoá `Off(...)` và ép giá trị false.
- Hồ sơ cũ có thể đang lưu 3 ô này = 1: phải ép false ở mọi đường đọc (màn hình và hồ sơ), kể cả `AnyModuleOn`.
- File C# là UTF-8 có BOM, CRLF: giữ nguyên.
- KHÔNG chạy lệnh terminal, không build, không commit, không đụng `bin/`.
- Chỗ nào không khớp code thật thì dừng phần đó và báo, không đoán.

In danh sách chỗ đã sửa, phần chưa làm, và mục "CÂU HỎI CHO CLAUDE".
