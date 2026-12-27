# GHOST-02: Mục "Thử GHOST" trên menu chuột phải (26/12/2026)

Yêu cầu (Sandy, 26/12 22:40, chọn trên thẻ quyết định): "Thêm mục Thử GHOST": giả lập lỗi hiện thành quái để thử GHOST-01 ngay, không chờ lỗi thật. Nhân vật đổi cảnh, rồi 20 giây sau giả lập hết lỗi.

Dựa trên GHOST-01 (`SUA_LOI/2026-12-19_SPEC_GHOST01_HIEN_THANH_QUAI_TU_DOI_CANH.md`, changelog 46w). Changelog mới: mục `## GHOST-02 (26/12)` ở cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

Chỉ sửa `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không sửa Lua, không sửa Core.

## 1. Nguyên tắc

Chế độ thử đi qua **đúng đường thật** của GHOST-01: GUI coi như đọc được tên quái giả `GHOST_TEST` từ MySelf, nên dùng chung nhánh `isGhost` (giữ hồ sơ, gửi `KL3DAuto.GhostBegin`, cột trạng thái "GHOST: ...") và nhánh hết lỗi (gửi `KL3DAuto.GhostEnd`). Lua giữ nguyên: dừng module, qua cổng sang map kề, đọc lại map 2 lần rồi chạy tiếp.

## 2. AccountContext (thêm cuối class)

`bool GhostTest`, `DateTime GhostTestStart = MinValue`, `DateTime GhostTestSceneAt = MinValue`, `int GhostTestPollAt`.

## 3. Menu

Thêm `_miGhostTest = new ToolStripMenuItem("Thử GHOST (giả lập hiện thành quái)")` vào **cuối** `_lvMenu` (sau mục cuối hiện có, có `ToolStripSeparator` phía trước). Tooltip: "Giả lập lỗi hiện thành quái: Auto dừng module, qua cổng sang map kề, 20 giây sau khi đổi cảnh thì giả lập hết lỗi và chạy tiếp. Bấm lại khi đang thử = hủy thử."

Bấm (áp cho các dòng đang chọn, như các mục menu khác):
- Bỏ qua dòng không trong game, chưa tiêm Core, `!acc.HasLoadedSavedProfile`, hoặc đang ghost thật (`GhostSince != MinValue && !GhostTest`): log lý do.
- Đang thử (`GhostTest`): hủy thử = coi như hết lỗi (mục 5), log `[GHOST][TEST] Hủy thử`.
- Chưa thử: `GhostTest = true`, `GhostTestStart = now`, `GhostTestSceneAt = MinValue`, log `[GHOST][TEST] Bắt đầu giả lập cho <tên>`.

## 4. Đọc tên (khu vực GHOST-01, ~4445)

Ngay sau khi tính `readName` từ snapshot (MySelf khác 0) và trước điều kiện `isGhost`:
- Nếu `acc.GhostTest` và `readName == acc.ProfileCharName` thì đặt `readName = "GHOST_TEST"` (giả lập). Nếu MySelf rỗng hoặc tên đọc được khác tên thật (ví dụ lỗi thật xảy ra lúc đang thử) thì **hủy thử ngay** (`GhostTest = false`, log `[GHOST][TEST] Hủy thử: <lý do>`) và để luồng thật chạy bình thường.
- Trong nhánh `isGhost` lần đầu: khi `acc.GhostTest`:
  - không tăng `GhostCountToday` / `GhostCountDate`;
  - các dòng log dùng tiền tố `[GHOST][TEST]` thay cho `[GHOST]` (vẫn kèm map, toạ độ, ids, quái gần để thử luôn phần chẩn đoán).
- Nhánh quá 3 phút: khi `acc.GhostTest` thì **không** `RaiseAlarm`; thay vào đó log `[GHOST][TEST] Quá 3 phút chưa đổi được cảnh - hủy thử` và kết thúc thử (mục 5).
- Nhánh hết lỗi: log dùng tiền tố `[GHOST][TEST]` khi đang thử; sau khi xử lý xong thì `GhostTest = false`, `GhostTestStart/GhostTestSceneAt = MinValue`.

## 5. Kết thúc giả lập

Khi `acc.GhostTest` và đang ghost (`GhostSince != MinValue`), mỗi ~1 s (`GhostTestPollAt`) `QueryLua("if KL3DAuto and KL3DAuto.Ghost then __KL3D_OUT = tostring(KL3DAuto.Ghost.phase) end")`:
- Lần đầu thấy `DA_DOI` → `GhostTestSceneAt = now`, log `[GHOST][TEST] Đã đổi cảnh, 20 giây nữa giả lập hết lỗi`.
- `GhostTestSceneAt != MinValue` và đã qua 20 s → kết thúc: thôi đè tên (đặt cờ để tick sau `readName` là tên thật), luồng hết lỗi của GHOST-01 tự gửi `GhostEnd` và log.
- Thấy `DUNG` (không có đường / đổi qua lại 3 lần) → log `[GHOST][TEST] Lua dừng (phase=DUNG) - kết thúc thử`, kết thúc như trên.

Cách kết thúc đơn giản nhất: đặt `GhostTest = false` nhưng giữ `GhostSince` → tick sau đọc được tên thật → vào nhánh hết lỗi có sẵn. Muốn log nhánh đó có `[TEST]` thì thêm cờ `bool GhostTestEnding` (set khi kết thúc, xoá trong nhánh hết lỗi) và dùng cờ này để chọn tiền tố.

## 6. Không ảnh hưởng tính năng thật

- Không đổi bộ đếm lần/ngày, không báo động, không tạo hồ sơ, không đổi cấu hình hay `.ini`.
- Lỗi thật xảy ra khi đang thử → hủy thử, chạy luồng thật (mục 4).
- Thoát game / đổi nhân vật khi đang thử → hủy thử.

## 7. Kiểm tra

- Biên dịch GUI (csc như `Build_Auto.bat`).
- Trong game: chọn dòng ZzTiểuLinhzZ đang đào → chuột phải → "Thử GHOST". Cột trạng thái "GHOST: GHOST_TEST"; log `[GHOST][TEST] Hiện thành quái...`, `[GHOST] Bat dau...` (Lua), nhân vật qua cổng sang map kề; `[GHOST][TEST] Đã đổi cảnh...`; 20 s sau `[GHOST][TEST] Hết hiện thành quái...`, `[GHOST] Doc lai map ... tiep tuc module`; KNS tự đi về chỗ đào. Không có dòng "Đổi nhân vật", không có báo động.
