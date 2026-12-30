# HK-01: Đề xuất cột phím tắt cho Auto (30/12/2026)

Trạng thái: Sandy đã chốt "Theo đề xuất, đổi được phím" (30/12 08:53). Spec giao code: `2026-12-30_SPEC_HK01_COT_PHIM_TAT.md`.
Nguồn đã đọc: `wt_keep01\Auto\src` (máy công ty), iAuto `GUI.cs:667-700`, `GAuto_Auto_None.exe` (GAutoFree), `GAuto Crack.exe`, `KL3DClient.exe`, `Accounts\sandy01z\Acce_Custom.ini`.

## 1. Hiện trạng

| Auto | Cách làm | Nhận xét |
|---|---|---|
| Auto của mình | Chỉ 1 phím dùng được khi đang ở trong game: Ctrl+PageDown ẩn/hiện game (`MainForm.cs`, `RegisterHotKey`). Ctrl+O, Ctrl+Shift+O, Ctrl+M, Ctrl+Shift+G, Ctrl+Shift+L chỉ chạy khi cửa sổ Auto đang được chọn. | Ctrl+PageDown bị chiếm trên toàn máy, nên Chrome và Excel không dùng được phím này để chuyển tab. Ctrl+Delete đang gắn vào mục chưa hỗ trợ. |
| iAuto | 34 phím cố định, đăng ký toàn máy. Phím theo từng nhân vật áp cho cửa sổ game đang mở, phím nhóm áp cho mọi acc. Có bảng "PHÍM TẮT ĐIỀU KHIỂN NHANH" để xem. | Dễ nhớ, nhưng chiếm cả Ctrl+W, Ctrl+P, Ctrl+O của trình duyệt. Alt+W và Alt+Z trùng phím của game. |
| GAutoFree / GAuto | Cửa sổ "Phím tắt" có 44 chức năng, mỗi chức năng tự gán một phím đơn. Mặc định chưa gán phím nào. Phím được gửi vào DLL trong game, áp cho đúng nhân vật bấm phím, có bóng thông báo. | Tự gán được và biết đúng nhân vật, nhưng người mới mở ra không có phím nào. |

## 2. Phím game đang dùng, phải tránh

Đọc từ `Acce_Custom.ini` của sandy01z và cách giải mã trong `KL3DClient.exe` (0x10000 = Ctrl, 0x20000 = Alt, 0x40000 = Shift). Người chơi đổi được phím trong game nên máy khác có thể khác.

- F1 đến F10 (kỹ năng), F11, F12, Tab, phím mũi tên lên/xuống, Delete, các chữ và số đơn.
- Alt + 0-9, A, C, D, E, F, H, J, M, O, Q, R, S, T, V, W, X, Z, dấu `-` `,` `.` và phím `` ` ``, Alt+Lên/Xuống, Alt+Delete.
- Ctrl+1, Ctrl+2, Ctrl+Tab.

Còn trống: gần như toàn bộ nhóm Ctrl + chữ, Insert, Pause, Home, End, PageUp, PageDown.

## 3. Bộ phím đề xuất

### Đợt 1: Auto đã có sẵn chức năng, chỉ cần nối phím

| Phím | Chức năng | Áp cho | Nguồn phím | Hàm / ô có sẵn |
|---|---|---|---|---|
| Insert | Bật / tạm dừng auto | Nhân vật đang mở | iAuto | `IsAutoEnabled` |
| Pause | Tạm dừng / chạy lại tất cả | Mọi nhân vật | iAuto | như trên, lặp mọi acc |
| Ctrl+K | Bật / tắt dùng skill | Nhân vật đang mở | iAuto (iAuto áp cho mọi acc) | `_cboxSkillOnOff` |
| Ctrl+Q | Đánh theo Key / về chế độ trước | Cả nhóm | iAuto | `_rdioKey` |
| Ctrl+Shift+F | Bật / tắt theo sau | Cả nhóm | iAuto | `_cboxTheoSau` |
| Ctrl+G | Bật / tắt nhặt đồ | Nhân vật đang mở | GAuto có chức năng, phím tự chọn | `_cboxTuNhatVatPham` |
| Ctrl+U | Lên ngựa | Cả nhóm | iAuto | `KL3DUI.MenuMount(1)` |
| Ctrl+D | Xuống ngựa | Cả nhóm | iAuto | `KL3DUI.MenuMount(0)` |
| Ctrl+T | Xuất / thu pet | Nhân vật đang mở | GAuto có chức năng, phím tự chọn | `MenuPet` |
| Ctrl+Shift+Z | Sắp xếp tay nải | Nhân vật đang mở | iAuto dùng Alt+Z, đổi vì trùng phóng to bản đồ | `MenuPackUpBags` |
| Ctrl+F1 | Mời các acc cùng nhóm vào đội | Cả nhóm | iAuto | `KL3DUI.InviteToTeam(tên)` |
| Alt+F1 | Triệu tập nhóm về chỗ mình | Cả nhóm | iAuto | `SummonGroupToLeader` |
| Ctrl+W | Xoá bộ nhớ tạm khi Auto bị kẹt | Nhân vật đang mở | iAuto (Refresh) | `ResetTempMemory` |
| Ctrl+PageDown | Ẩn / hiện game | Các dòng đang chọn, không chọn thì tất cả | đang có | `ToggleSelectedGames` |

"Cả nhóm" = các nhân vật cùng "Nhóm số" với nhân vật đang mở.

### Đợt 2: cần kiểm tra hoặc viết thêm chức năng rồi mới gắn phím

- Ctrl+Phải / Ctrl+Trái / Ctrl+Xuống: thương nhân đi tới / quay về / dừng (iAuto).
- Ctrl+B: mở thương khố từ xa (iAuto). Server Kiếm Long có cho mở xa không thì chưa thử.
- Bật nhanh từng Q (Q bang, Sư Môn, Khoáng + Dược, Trồng trọt): GAuto có, để trống phím cho người dùng tự gán.

### Không làm

Auto PK, Đầu Thai, Thổ Linh Châu, di chuyển vòng tròn, Giám Định: Auto của mình chưa có chức năng tương ứng.

## 4. Giao diện cột phím tắt

Cột nằm bên phải cửa sổ chính, rộng khoảng 200 px, có nút `»` để thu/mở và nhớ trạng thái. Cửa sổ hiện rộng 442 px, mở cột thành khoảng 645 px.

```
┌ PHÍM TẮT ─────────── [«] ┐
│ [x] Bật phím tắt         │
│ [x] Insert     Bật/dừng  │
│ [x] Pause      Dừng hết  │
│ [x] Ctrl+K     Skill     │
│ [x] Ctrl+Q     Theo Key  │
│ ...                      │
│ [Mặc định]               │
└──────────────────────────┘
```

- Nháy đúp cột phím rồi bấm phím mới để đổi. Trùng phím khác hoặc trùng phím game thì báo đỏ và không lưu.
- Nháy đúp tên chức năng là chạy luôn, dùng thay nút bấm.
- Ô tích để tắt từng phím. Lưu chung cho cả Auto trong `KL3DAuto.ini`, không theo nhân vật.
- Mỗi lần bấm ghi một dòng log: `[Phím][tên nhân vật] Ctrl+K: TẮT skill`.

## 5. Cách làm kỹ thuật (theo quy tắc ưu tiên DLL)

1. Core đã móc cửa sổ game (`HookedWndProc`, `dllmain.cpp:3907`). Thêm nhận `WM_KEYDOWN` / `WM_SYSKEYDOWN`, so với bảng phím do GUI gửi xuống, khớp thì gửi mã chức năng + PID về GUI và nuốt phím. Bỏ qua phím giữ lặp (bit 30 của lParam).
2. Nhờ vậy phím chỉ chạy khi đang ở trong game, biết đúng nhân vật và không chiếm phím của trình duyệt.
3. Cần dò trước: game nạp DirectInput, nên chưa chắc phím tới được `HookedWndProc`. Bước đầu chỉ ghi log phím nhận được. Nếu không tới, dùng phương án dự phòng: GUI gọi `RegisterHotKey` khi cửa sổ trước mặt là game và gỡ ra khi rời game.
4. Khi mọi game đang ẩn thì không có cửa sổ game nhận phím, nên Ctrl+PageDown vẫn đăng ký toàn máy như hiện nay.
5. Nhân vật đang mở có thể khác dòng đang chọn trong Auto. Khi đó phải ghi vào `acc.Settings` của nhân vật đó, không đổi ô tích trên màn hình của nhân vật khác.
6. Đang gõ chat: không chặn phím đơn nào là chữ hoặc số. Insert và Pause không ảnh hưởng chat.
7. Sửa Core nên phải build lại DLL và mở lại game một lần.

## 6. Kiểm thử

- Bấm từng phím ở 2 game đang mở: chỉ nhân vật phía trước đổi trạng thái, trừ các phím nhóm.
- Mở Chrome: Ctrl+W, Ctrl+T, Ctrl+D chạy bình thường.
- Trong game: F1-F10, Alt+A, Alt+Z, Ctrl+1, Ctrl+2 vẫn như cũ.
- Giữ phím 2 giây: chỉ chạy một lần.
- Đổi phím, tắt rồi mở lại Auto: phím mới còn nguyên.
