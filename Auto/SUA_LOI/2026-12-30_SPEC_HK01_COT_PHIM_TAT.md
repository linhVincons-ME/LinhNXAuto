# SPEC HK-01: Cột phím tắt (giao agy code)

Sandy chốt 30/12 08:53: "Theo đề xuất, đổi được phím". Bảng 14 phím, giao diện, phím game phải tránh: xem `2026-12-30_DEXUAT_HK01_COT_PHIM_TAT.md` mục 2, 3 (chỉ Đợt 1), 4.

## Phạm vi và nơi làm

- Làm trên bản sao riêng `D:\DevV2\Auto_Free\wt_hk01`, chép từ `wt_keep01` (đã gồm TT-02 + KEEP-01). KHÔNG sửa `wt_keep01`, KHÔNG sửa hay chép đè thư mục `Auto` đang chạy, KHÔNG commit/push.
- Số dòng dưới đây lấy ở `wt_keep01\Auto\src`, tìm lại theo tên hàm trước khi sửa.

## Bước 1. Core (`KL3DAuto.Core/dllmain.cpp`)

1. Trong `HookedWndProc` (dòng 3907) thêm nhận `WM_KEYDOWN` và `WM_SYSKEYDOWN`:
   - Bỏ qua nếu bit 30 của lParam bật (giữ phím) nhưng vẫn nuốt phím nếu nó khớp bảng.
   - Tổ hợp = VK | Ctrl 0x10000 | Alt 0x20000 | Shift 0x40000, cùng mã với game. Đọc phụ bằng `GetKeyState`.
   - Khớp bảng thì `PostMessage(hwndGui, "WM_KL3D_HOTKEY", idChucNang, pid)` và `return 0`. Không gọi Lua trong nhánh này.
   - Không khớp thì chuyển nguyên cho `g_origWndProc`.
2. GUI gửi bảng phím xuống Core bằng một FileMapping riêng `KL3DAuto_Hotkey_<pid>` (hwnd GUI, số dòng, mảng {tổ hợp, id}). KHÔNG dùng chung buffer Lua 64KB. Core kiểm tra số dòng <= 64 và `IsWindow(hwndGui)`; GUI đã đóng thì không nuốt phím nào.
3. Core cũ trong game (chưa có HK-01): GUI ghi log "mở lại game để dùng phím tắt" và dùng phương án dự phòng ở bước 2.

## Bước 2. Kiểm tra phím có tới Core không

Game nạp DirectInput nên chưa chắc. Thêm cờ dò, mặc định tắt, ghi 20 phím đầu tiên nhận được vào log. Dự phòng, viết luôn: khi cửa sổ trước mặt là game thì GUI `RegisterHotKey` toàn bảng, rời game thì gỡ hết. Hai đường không được chạy cùng lúc cho một game (tránh bấm một lần chạy hai lần). Chống lặp: cùng id + PID trong 250 ms chỉ nhận một lần.

`Ctrl+PageDown` giữ `RegisterHotKey` toàn máy như cũ và không đưa vào bảng của Core. Đổi phím này trong cột thì gỡ rồi đăng ký lại.

## Bước 3. GUI (`MainForm.cs`)

1. Một bảng khai báo duy nhất: id, tên, phím mặc định, phạm vi (nhân vật / nhóm / tất cả), hàm chạy. Cột, lưu ini và gửi Core đều đọc từ bảng này.
2. Nhân vật đích = `GetAccountByPid(pid)` nhận từ Core, KHÔNG dùng `ActiveAccount`. Phạm vi nhóm = các acc cùng `_numGroup` (đọc như `SummonGroupToLeader`, dòng 9822).
3. Bật/tắt ô cấu hình: viết hàm chung ghi `acc.Settings[key]`, đặt `_settingsDirty = true`, chỉ đổi ô trên màn hình khi `acc == ActiveAccount` và bọc `_suppressUiSync` (mẫu: `StopQBang`, dòng 7515). Không để `OnSettingChanged` lan sang các dòng đang chọn.
4. `MenuMount`, `MenuPet`, `MenuPackUpBags`, `SummonGroupToLeader` đang lấy dòng đang chọn hoặc `ActiveAccount`. Tách phần lõi nhận danh sách acc; menu cũ gọi lại lõi, hành vi menu giữ nguyên.
5. Insert và Pause: đổi `IsAutoEnabled`, ô tích ở `_lvChars` và gọi `ResetTempMemory` như khi bấm ô tích. Pause: còn acc nào chạy thì dừng hết và nhớ danh sách; bấm lại chỉ bật các acc đã nhớ.
6. Ctrl+Q: lưu chế độ đánh cũ của từng acc, bấm lại thì trả về; chưa có thì về 1:1. Cả nhóm theo cùng trạng thái của nhân vật bấm phím.
7. Ctrl+F1: mời lần lượt các acc cùng nhóm bằng `KL3DUI.InviteToTeam(tên)`, bỏ qua chính mình.
8. Cột bên phải: `RelayoutForm` đang đặt cứng `ClientSize` rộng 442, sửa để cộng bề rộng cột khi mở. Chế độ thu gọn (Ctrl+M) vẫn đúng.
9. Đổi phím: bấm Esc để huỷ. Không cho trùng dòng khác. Phím trùng game (mục 2 bản đề xuất, cộng với `Acce_Custom.ini` nếu đọc được) hoặc chữ/số đơn thì báo đỏ, không lưu.
10. Lưu vào `KL3DAuto.ini` nhóm riêng `[Hotkey]`, theo id. Ini cũ không có nhóm này thì dùng mặc định. Không làm lệch các khoá cũ.
11. Ctrl+W, Ctrl+K... chỉ chạy khi đang ở trong game, không gắn vào cửa sổ Auto.
12. Bỏ `Ctrl+Delete` khỏi mục "Ẩn danh hiệu, tên pet" (chưa hỗ trợ).

## Test bắt buộc

- Test tự động cho: ghép/đọc tổ hợp phím, trùng phím, lưu/đọc ini (có và không có nhóm `[Hotkey]`), đúng nhân vật khi `ActiveAccount` khác nhân vật bấm, đúng nhóm, Pause nhớ danh sách, Ctrl+Q trả chế độ cũ.
- Chạy lại bộ test hiện có một lần khi xong. Build GUI và Core trong bản sao.
- Chưa thử được trong game thì ghi rõ "CHƯA thử game".

## Kết quả báo lại

Danh sách file + hàm đã sửa, số test đạt/trượt, lỗi còn lại, đường dẫn bản build trong `wt_hk01`.
