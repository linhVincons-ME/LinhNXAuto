# BRIEF cho agy: SAFE-05 BƯỚC 1 (chỉ dò thương khố) — changelog 46e

Spec: `SUA_LOI/2026-12-18_SPEC_SAFE05_CAT_THUONG_KHO_KHI_DAY.md`. Làm **CHỈ mục 2 "Bước 1: dò"**. KHÔNG làm bước 2 (không thêm ô "Cất thương khố khi đầy", không đổi nhánh đầy túi).

## Được sửa
- File Lua đang chứa các hàm `KL3DUI.*` chẩn đoán khác (tìm theo mẫu các hàm Diag có sẵn, ví dụ trong `lua/kl3d_ui_helpers.lua`): thêm `KL3DUI.DiagBank()`.
- Một đường gọi để Sandy bấm thử trong game: nút "Dò thương khố" trên GUI (`src/KL3DAuto.Gui/MainForm.cs`, thêm vào CUỐI nhóm cha phù hợp, ví dụ nhóm chẩn đoán/tiện ích đang có) gửi lệnh Lua gọi `KL3DUI.DiagBank()` theo đúng cách các nút chẩn đoán hiện có đang gọi Lua.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `### 46e. [SAFE-05 bước 1] ...` ở CUỐI file (sau 46d), ghi cách Sandy chạy thử.

## DiagBank làm gì (chỉ đọc + log, có comment cách bật/tắt theo quy tắc 12/12 như các Diag khác)
1. Tìm instance/lớp `BankTable` / `Bank` (theo mẫu lớp `XxxTable` / instance `Xxx` như `City`), log từng hàm có thật (type == function).
2. Log `Bank_Env` có tồn tại không (và kiểu).
3. Log các dòng hộp thoại NPC đang mở qua `DataPool:GetNPCEventList_Item` (text, script, option) — Sandy sẽ đứng cạnh NPC thương khố và mở hộp thoại.
4. Nếu cửa sổ thương khố đang mở: đếm số món trong túi, thử `DoAction` 1 món rẻ nhất/đầu tiên không khoá trong túi theo đường dùng vật phẩm đã tự hiệu chỉnh sẵn (Packet_Env, giống cách module khác đang dùng vật phẩm), chờ ~2 s rồi đếm lại; log trước/sau. Nếu không xác định được thương khố đang mở thì KHÔNG DoAction, chỉ log lý do.
- Mọi lời gọi bọc `pcall`; không gửi gói byte thô (CLAUDE.md mục 2).

## Quy tắc
- Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không biến `L[`, chuỗi không chứa `\`. Dùng `table.getn`, `string.find`, `math.mod`.
- Auto tự nạp lại Lua khi file đổi: sửa trọn vẹn một lần, rà end/then/do khớp.
- Giữ nguyên phần SAFE-01/SAFE-02 vừa thêm. KHÔNG chạy lệnh terminal; chỉ đọc/tìm/sửa file.

## Cuối cùng
Tạo `.ai/briefs/SAFE05_bao_cao.md`: tóm tắt thay đổi + mục "CÂU HỎI CHO CLAUDE". Không tạo file PHANTICH kết quả dò (chưa có log trong game).
