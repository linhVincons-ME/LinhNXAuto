# Báo cáo FIX-21a: Core tìm NGƯỜI CHƠI theo tên và tìm LÒ/BÀN CHẾ (C++)

## 1. Đã làm

### `src/KL3DAuto.Core/dllmain.cpp`
- **Việc 1 — `KL3D_FindPlayer(tên, x, y, bán_kính)`**:
  - Dò vtable `.?AVCObject_PlayerOther@@` qua `FindVtableByRtti` trong `PlayerInitSafe()` / `PlayerInit()` (bọc `__try/__except`). Nếu không tìm thấy vtable thì trả `""` và trạng thái `"TAT: khong tim thay vtable CObject_PlayerOther"`.
  - Duyệt `WalkServerMap(VisitPlayer, &c)`, lọc đúng `*(void***)obj == g_vtPlayer`, tính khoảng cách từ `OFF_OBJ_POS_X` (`+0x44`) / `OFF_OBJ_POS_Z` (`+0x4C`), chọn đối tượng gần `(x, y)` nhất trong bán kính (mặc định `80.0f`).
  - So tên bằng `ReadObjNameSafe` (bọc SEH quanh `ReadObjName`) + `strcmp`. Khi `tên` rỗng thì không lọc tên mà trả người chơi gần nhất theo khoảng cách.
  - Định dạng kết quả giống `FormatNpc`: `"%d|%.1f|%.1f|%s"` (`key|x|z|tên`, đổi `|` trong tên thành khoảng trắng), kèm chuỗi trạng thái.
  - Đăng ký `RegisterOne(L, "KL3D_FindPlayer", Lua_KL3D_FindPlayer)` ngay cạnh `KL3D_FindNpc`.
- **Việc 2 — `KL3D_ListPlatforms(x, y, bán_kính)`**:
  - Trong `MapInit()` (cùng chỗ khởi tạo `g_vtTransport`), dò thêm `g_vtPlatform = FindVtableByRtti(base, size, ".?AVCTripperObject_Platform@@")`. Không có vtable thì trả `""` và trạng thái `"TAT: khong tim thay vtable CTripperObject_Platform"`. Không ảnh hưởng `g_mapStatus` của `KL3D_ListNpcs` / `KL3D_ListTransports`.
  - Duyệt `WalkServerMap(VisitPlatform, &c)`, lọc `*(void***)obj == g_vtPlatform`, toạ độ lấy từ `OFF_OBJ_POS_X` / `OFF_OBJ_POS_Z`.
  - **Offset đã chọn cho `d0..d7`**: đọc 8 DWORD (`int`) an toàn bằng `SafeReadInt` (mỗi ô bọc `__try/__except`, lỗi trả `-1`) bắt đầu từ **`OFF_TRIPPER_DEF = +0x100`** đến **`+0x11C`** (`+0x100, +0x104, +0x108, +0x10C, +0x110, +0x114, +0x118, +0x11C`). Đây là đúng offset trường dữ liệu riêng đầu tiên của `CTripperObject_Resource` (`m_pGrowPointDef`) ngay sau phần đầu chung của `CTripperObject`.
  - Chỉ giữ các đối tượng trong bán kính (mặc định `30.0f`), chèn trực tiếp theo thứ tự khoảng cách tăng dần, tối đa 16 phần tử.
  - Định dạng `"%d|%.1f|%.1f|%d|%d|%d|%d|%d|%d|%d|%d;"` (`key|x|z|d0..d7;`), kèm chuỗi trạng thái (`"OK vtPl=... off=+0x100"` hoặc `"TAT: ..."`).
  - Đăng ký `RegisterOne(L, "KL3D_ListPlatforms", Lua_KL3D_ListPlatforms)` ngay cạnh `KL3D_ListTransports`.

### `lua/kl3d_ui_helpers.lua` (thêm cuối file, chuẩn Lua 5.0.1)
- `KL3DUI.PlayerFind(name, x, y, r)` -> `{ sid, x, y, name }` hoặc `nil`. Tên đi qua `KL3DUI.ToGame(tostring(name))`, bán kính mặc định `80`. Core cũ chưa có `KL3D_FindPlayer` thì trả `nil`.
- `KL3DUI.ListPlatforms(x, y, r)` -> mảng `{ { sid, x, y, d = { d0..d7 } }, ... }` xếp gần trước, bán kính mặc định `30` (nếu thiếu `x`/`y` thì tự lấy `KL3DUI.GetPos()`). Core cũ chưa có `KL3D_ListPlatforms` thì trả `{}`.
- Tuân thủ Lua 5.0.1: không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không `\` trong chuỗi; chỉ dùng `string.gfind`, `table.getn`.

### `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Đã thêm mục `## FIX-21a (21/12)` vào cuối file.

## 2. Kiểm tra (không chạy lệnh terminal theo yêu cầu)
- Đã rà soát thủ công cú pháp C++ (MSVC x86, không có C++ destructor trong block `__try` nên không dính C2712), kích thước buffer (`g_playerOut[512]`, `g_platOut[4096]` đủ cho 16 dòng), và cú pháp Lua 5.0.1.
- Chưa biên dịch / chạy thử trên game thật (do brief yêu cầu không chạy lệnh terminal). Cần build lại `KL3DAuto.Core.dll` khi tắt game trước khi thử thực tế.

## 3. CÂU HỎI CHO CLAUDE
1. **Offset tên của `CObject_PlayerOther`**: `CObject_PlayerMySelf` (kế thừa từ `CObject_PlayerOther`) đang dùng `OFF_OBJ_CHARDATA = +0x11C` và `OFF_CHARDATA_INNER = +0x08` trong `PreviewOutfitSelfSafe`, giống hệt `CObject_PlayerNPC`, nên khả năng cao `ReadObjName` đọc được ngay tên của `CObject_PlayerOther`. Tuy nhiên chưa đo trực tiếp trên game thật; nếu khi thử thực tế `name` trả rỗng hoặc lệch thì vẫn hoạt động được với `tên = ""` nhờ `ReadObjNameSafe`, và cần kiểm tra lại chuỗi `CObject_PlayerOther -> CharacterData -> Name` nếu `KL3D_FindPlayer("TênKey", ...)` không khớp.
2. **Bố cục `d0..d7` của `CTripperObject_Platform` tại `+0x100..+0x11C`**: Nếu `CTripperObject_Platform` lưu `m_nPlatformID` (int, ví dụ `1` = lò luyện đan) trực tiếp trong vùng `+0x100..+0x11C` thì Lua sẽ thấy ngay số `1`. Ngược lại, nếu `+0x100` là con trỏ tới struct `PlatformDef*` (giống `CTripperObject_Resource` có `def` ở `+0x100` rồi mới đọc `+0x0C` từ `def`), thì `d0` sẽ là địa chỉ bộ nhớ (có thể đổi giữa các lần mở game). Sau lần đầu Sandy bấm "Lấy lò" cạnh lò luyện đan, cần xem log `d0..d7` để xác nhận có cần dereference `+0x100` như `Resource` không.
