# SPEC PHU-01: Định Vị Phù đọc map + tọa độ từ chính vật phẩm (theo iAuto)

- Ngày: 2026-12-13 (Claude phân tích, agy code). **Sandy duyệt 13/12 18:23.**
- Mục changelog: **45m** (45k = XP-01, 45l = QB-12 của thread khác)
- Phạm vi: `src/KL3DAuto.Core/dllmain.cpp` (1 hàm), `lua/gauto_adapter.lua`, `lua/kl3d_auto_main.lua`. Không đổi GUI.
- Ưu tiên DLL (quy tắc dự án): dữ liệu phù đọc trong Core, Lua chỉ quyết định.

## 1. Hiện trạng

- Ô "Dùng phù dịch chuyển" (`MainForm.cs:1248`, mặc định BẬT) → `UsePhu`. Nhưng `GAutoAdapter.PHU` (`gauto_adapter.lua:155`) trống ⇒ `TryPhu` (~1545) luôn thoát. Log 09–13/12: **0 lần dùng phù**. Ô này hiện là ô chết.
- `PhuSlot(name)` (~1494) tìm theo tên đúng từng chữ; `PlayerPackage:GetItemName/GetItemDesc` là **nil** trong bản game này.

## 2. iAuto làm thế nào (D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto)

- `Class516.cs:183-192`: với vật phẩm loại phù, đọc **ushort** tại extra+0x50 = map, +0x52, +0x54 = tọa độ (tàng bảo đồ dùng +0x54 = X, +0x52 = Y ở TLBB; thứ tự đảo theo bản game).
- Phù trắng: word +0x52 == 0. Phù dùng được: word +0x52 > 0.
- `Class106.cs:31520 method_404`: phù có map == map đích ⇒ dùng. Không so khoảng cách, nhiều phù cùng map lấy cái đầu.
- `Class106.cs:26743-26755`: đang cưỡi thì xuống ngựa, chờ 1000 ms, `PlayerPackage:UseItem(slot)`. Không có popup xác nhận. Lượt sau kiểm tra đổi map.
- Định vị lần đầu (`method_123`): chỉ `UseItem` phù trắng, đứng đâu ghi chỗ đó.

## 3. Đã xác nhận trong game (13/12 18:2x, ZzHàNhizZ, gọi Core `KL3D_BagItemParam`)

| idx túi (ô UI) | Phù | defId | p0 (int@+0x4C) | p1 (int@+0x50) | map = p1&0xFFFF | p1>>16 |
|---|---|---|---|---|---|---|
| 0 (ô 1) | trắng | 30501022 | 0 | 0x00000000 | 0 | 0 |
| 1 (ô 2) | Tô Châu | 30501022 | 0x0808080A | 0x00E00001 | **1** | **224** |
| 2 (ô 3) | Lạc Dương | 30501022 | 0x0808080A | 0x008E0000 | **0** | **142** |

Tooltip trong game (ảnh Sandy 18:21): ô 2 = "Vị trí định vị là Tô Châu **(224,185)** Số lần sử dụng còn **(8/8)**"; ô 3 = "Lạc Dương **(142,96)** … (8/8)".
⇒ word +0x52 = **X** đúng đơn vị hiển thị (224, 142 khớp tooltip). Y (185, 96) gần như chắc ở word +0x54.
⇒ p0 = 0x0808080A (byte +0x4C=0x0A, +0x4D=0x08, +0x4E=0x08, +0x4F=0x08): có 2 byte 0x08 = 8/8 lần dùng; byte nào là "còn" và byte nào là "tối đa" cần xác nhận sau 1 lần dùng (byte "còn" sẽ thành 0x07). Phù trắng p0 = 0.
Kết luận: offset của iAuto đúng với Kiếm Long. Map 0 = Lạc Dương, 1 = Tô Châu. Word +0x52 là một trục tọa độ (≠0 khi đã định vị). Trục còn lại nhiều khả năng ở +0x54, **chưa đọc**.
Lưu ý: Tử Sắc Định Vị Phù là cấp 1, còn các màu/cấp khác (Sandy) ⇒ **không** lọc theo defId cố định.

## 4. Yêu cầu sửa

### 4.1 Core: `KL3D_BagItemRaw(slot)` (bước chẩn đoán + dùng thật)
- Cùng đường lấy item như `KL3D_BagItemParam` (`dllmain.cpp:790-830`: CDataPool vt[0x84] → item, vt[0x54] defId, vt[0xBC] extra), có `__try`.
- Trả `OK|defId|hex` (kèm `|u8_4C..4F=<4 byte>` để xác định số lần dùng) với `hex` = 64 byte extra+0x30..0x6F (chẩn đoán), và thêm các trường đã giải mã: `|map=<u16@0x50>|a=<u16@0x52>|b=<u16@0x54>`.
- Không thay đổi `KL3D_BagItemParam` (thương nhân đang dùng).

### 4.2 Bước xác nhận (Sandy, trước khi bật 4.3)
- So `b` với Y trong tooltip (185 cho phù Tô Châu, 96 cho Lạc Dương). `a` = X đã khớp tooltip.
- Kiểm tra phù cấp/màu khác có cùng bố cục không.
- Dùng thử 1 lần phù Tô Châu: byte nào trong +0x4C..0x4F giảm từ 8 xuống 7 ⇒ đó là "số lần còn". Phù còn 0 lần thì ScanPhu bỏ qua.

### 4.3 Lua: quét túi thay bảng PHU gõ tay
- `GAutoAdapter.ScanPhu()`: duyệt idx túi, gọi `KL3D_BagItemRaw`, nhận là phù khi `p0 ~= 0` và map hợp lệ **và** defId nằm trong bảng `PHU_DEFIDS` (khởi tạo `{30501022}`, tự thêm defId mới khi `a>0` và bố cục giống; ghi log `Phu moi defId=...` để Sandy xác nhận). Cache 30 s, làm mới khi đổi map hoặc sau khi dùng phù.
- Cạnh phù: từ mọi scene ⇒ `map` của phù. Chọn phù khi:
  - map của phù == map đích ⇒ dùng ngay (như iAuto), nếu không đang ở map đó.
  - map của phù là map trung gian ⇒ giữ điều kiện cũ: rút ngắn ≥ 2 chặng.
  - Nhiều phù cùng map: chọn phù có (X,Y) gần điểm đích nhất (iAuto không làm, cải tiến).
- Dùng: giữ `UsePhuTo` hiện có (xuống ngựa, `KL3DUI.ActivateBagItem`, 12 s không đổi map ⇒ bỏ phù đó 5 phút). Log: `Dung phu idx=<i> map=<m> (<x>,<y>) -> dich <scene>`.
- **Không bao giờ dùng phù trắng** (p0 == 0 / a == 0) khi đi đường (dùng là ghi đè điểm định vị).
- Giữ bảng `GAutoAdapter.PHU` làm dự phòng (để trống), không xoá.

### 4.4 Phạm vi tính năng (Sandy duyệt 13/12 18:23)
- Phù dùng cho **Q bang** và **Tàng Bảo Đồ**. Không dùng cho Thương nhân và các module khác.
- `kl3d_auto_main.lua:31-41`: hiện chỉ đặt `UsePhu` khi Q bang bật. Sửa để cũng đặt `UsePhu = ô "Dùng phù"` khi module Tàng Bảo Đồ đang chạy (agy tìm đúng tên module/cờ Tàng Bảo Đồ trong `kl3d_auto_main.lua`/`MainForm.cs`; nếu chưa có module Tàng Bảo Đồ thì ghi rõ trong changelog và chỉ làm phần Q bang). Ô GUI vẫn nằm ở khung Q bang, không thêm ô mới.
- Tàng Bảo Đồ: đích là (map, X, Y) của kho báu ⇒ chọn phù cùng map, gần (X,Y) nhất.

## 5. Kiểm tra
1. Build Core 0 lỗi; Lua 5.0.1 (không `#`, `%`, `gmatch`; số học bit dùng `math.mod`/chia nguyên vì Lua 5.0 không có toán tử bit). Kiểm tra tĩnh 0 lỗi.
2. Mock: 3 ô như bảng mục 3 ⇒ ScanPhu ra 2 phù (map 1 và 0), bỏ phù trắng. Đích Tô Châu từ Hàng Châu 2 (297) ⇒ chọn idx 1.
3. Trong game: đứng ở thành bang, Q bang có điểm ở Tô Châu ⇒ log `Dung phu idx=1 map=1` và đổi map.
