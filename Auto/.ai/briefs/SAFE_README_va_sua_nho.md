# BRIEF cho agy: mục lục README + sửa nhỏ SAFE-05 bước 1

## 1. `SUA_LOI/README.md`
Thêm 5 dòng mục lục theo đúng bảng ở cuối `SUA_LOI/2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md` (mục "Dòng mục lục cần thêm vào SUA_LOI/README.md"), vào CUỐI bảng mục lục hiện có, cùng kiểu các dòng đang có (tên file là link `[file](file)`). Thêm 1 dòng thứ 6 cho file review: `2026-12-18_REVIEW_SAFE01_02_05.md` | REVIEW | 46c, 46d, 46e | Review của Claude cho SAFE-01, SAFE-02, SAFE-05 bước 1. Không sửa các dòng khác.

## 2. `lua/kl3d_ui_helpers.lua` — `KL3DUI.DiagBank` / `DiagBankCheck`
Trong lua 5.0.1, `string.format("%d", nil)` báo lỗi và vì nút gọi bằng `pcall(KL3DUI.DiagBank)` nên Sandy sẽ không thấy dòng log nào. Bọc MỌI đối số `%d` / `%.1f` trong 2 hàm này bằng `tonumber(x) or -1` (ví dụ `sc`, `usedBefore`, `maxBefore`, `totalBefore`, `pick.slot`, `pick.itemId`, các giá trị ở mục 4b). Không đổi logic khác. Lua 5.0.1 như quy tắc CLAUDE.md.

Câu hỏi 1–3 trong SAFE05_bao_cao.md: giữ như hiện tại, chờ log trong game rồi Claude quyết ở bước 2.

## Quy tắc
KHÔNG chạy lệnh terminal; chỉ đọc/tìm/sửa file. Không sửa file khác. Thêm 1 dòng ghi chú cuối mục 46e trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` về sửa nhỏ mục 2.
