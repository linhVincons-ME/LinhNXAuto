# Báo cáo KEY-01b: sửa sau rà soát lần 1

Chỉ sửa 2 tệp trong bản sao `.ai/key01/` (giữ nguyên BOM/CRLF, chuẩn Lua 5.0.1, không commit, không chạy/tắt Auto hay game).

## 1. Đã sửa (file:dòng)

### `.ai/key01/src/KL3DAuto.Core/dllmain.cpp` (UTF8-BOM, CRLF)
- `2617-2631` (`KeyTargetSafe`):
  - Phân tách lỗi tạm (`return 0`: `!omVar` -> `TAM:chua co ObjMgr`, `!me` -> `TAM:chua co MySelf`, `!dp` -> `TAM:chua co DataPool`) với lỗi tắt hẳn (`return -1`: `omVar != g_keyOmVar` -> `TAT:OM khong khop M1`).
  - Đọc thêm `myAct = *(int*)(me + OFF_MYSELF_ACTION)`.
- `2750-2751`: Thêm trường thứ 15 `myAct` ở cuối chuỗi trả về của `KL3D_KeyTarget` (giữ nguyên 14 trường cũ).
- `2755-2790` (`Lua_KL3D_KeyTarget`):
  - Lỗi SEH (`__except`) gán `ok = 0` (`TAM:SEH`).
  - `g_keyInit != 1` hoặc `ok < 0` trả `("TAT", lý_do)`; `ok == 0` trả `("TAM", lý_do)`.

### `.ai/key01/lua/kl3d_ui_helpers.lua` (UTF-8 NO-BOM, CRLF)
- `2451-2474` (`KL3DUI.KeyStep`):
  - Xử lý `tt == "TAM"`: gọi `KeyCallAutoHitOff(nowMs)`, giữ nguyên `st`, log kind `"key_tam"` (10 giây/lần qua `FightLog`), trả `"KEY_CHO"`.
  - Không đưa `probeSt`/`raw` qua `ToGame`, chỉ `ToGame` phần chữ cố định rồi nối `SafeStr(...)`.
- `2476-2492`:
  - `KHONG_KEY`: log một lần `"Đánh theo Key: chưa có tổ đội và nhóm chưa đặt Key, đánh như 1:1"` (cờ `KL3DUI._keyNoKeyLogged`), chỉ mở khoá log lại khi gặp `LA_KEY` hoặc có Key (`OK` / `KHONG_THAY`).
  - `LA_KEY`: không log, đặt `KL3DUI._keyNoKeyLogged = false`, reset trạng thái và trả `nil`.
- `2505`: Đọc `local myAct = tonumber(f[15])` (không gán mặc định để phân biệt khi thiếu trường 15).
- `2516, 2527, 2561, 2606, 2690`: Bỏ đưa tên Key (`dispName`, `keyId`) và lý do (`selRes`) qua `ToGame`; chỉ `ToGame` phần chữ cố định rồi nối `SafeStr(...)`.
- `2623-2630`: Nhánh `sidMinhChon == st.sid`: nếu `not onlyPet`, `myAct ~= nil and myAct ~= 7`, có `SetMainTargetFromList` và `Ready("key_atk", nowMs, 1500)` thì `Mark("key_atk", nowMs)` và `pcall(SetMainTargetFromList, st.sid, true, true)`; vẫn trả `"TRAIN"`.
- `2645-2648`, `2667-2684`: Khi chọn mới thành công (nhánh `KL3D_SelectTarget == "OK"` hoặc nhánh dự phòng `SetMainTargetFromList` đã xác nhận `curSel == st.sid`) và đã gọi ra đòn (`not onlyPet`) thì cũng `Mark("key_atk", nowMs)`.

## 2. Kiểm tra

- Biên dịch thử `.ai/key01/src/KL3DAuto.Core/dllmain.cpp` bằng MSVC x86 ra thư mục tạm: **OK (`CL_EXIT=0`, 0 lỗi, 0 cảnh báo)**.
- BOM & CRLF: `dllmain.cpp` = UTF8-BOM + CRLF (`LF_only=0`), `kl3d_ui_helpers.lua` = NO-BOM + CRLF (`LF_only=0`).
- Quy tắc Lua 5.0.1 trong `KeyStep`: 0 vi phạm (`#` chỉ xuất hiện trong chuỗi literal `"#"`).

## 3. Điểm chưa chắc / chưa kiểm

- **`LA_KEY` đặt lại `_keyNoKeyLogged = false`**: Khi đang là `LA_KEY` (đội trưởng) rồi rời tổ đội sang `KHONG_KEY`, coi là "đã từng có Key" nên sẽ log lại `KHONG_KEY` 1 lần. Nếu chỉ muốn tính "đã từng có Key" khi từng theo Key khác (`OK`/`KHONG_THAY`) thì cần bỏ dòng đặt `false` ở nhánh `LA_KEY`.
- **Trường `backup` (`tenDuPhong`) trong `KHONG_THAY`**: `dispName` dùng `tenKey` (từ Core, đã là bảng mã game) hoặc dự phòng `backup` từ GUI. Hiện cả hai đều nối trực tiếp không qua `ToGame`; giả định `tenDuPhong` truyền từ GUI đã ở bảng mã game giống tên nhân vật trong game.
- Chưa kiểm thực tế trong game (không chạy/tắt game hay Auto theo yêu cầu).
