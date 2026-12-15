### 45m. [PHU-01] Định Vị Phù: đọc map + tọa độ trực tiếp từ vật phẩm qua Core `KL3D_BagItemRaw`, quét túi tự động & bật cho Tàng Bảo Đồ (`SUA_LOI/2026-12-13_SPEC_PHU01_DINH_VI_PHU_DOC_TU_VAT_PHAM.md`, 13/12/2026)
- **Nguyên nhân:**
  1. Bảng `GAutoAdapter.PHU` trống và `PlayerPackage:GetItemName`/`GetItemDesc` là `nil` trong bản game hiện tại nên `TryPhu` luôn thoát (`0` lần dùng phù dù ô "Dùng phù dịch chuyển" mặc định BẬT).
  2. Dữ liệu Định Vị Phù (map tại `extra+0x50`, X tại `+0x52`, Y tại `+0x54`, trạng thái/số lần tại `+0x4C..+0x4F`) nằm ngay trong vùng nhớ `extra` của vật phẩm nhưng Core mới chỉ đọc `param0/param1` (`KL3D_BagItemParam`), chưa có hàm đọc đủ word `+0x54` và 64 byte chẩn đoán.
  3. `kl3d_auto_main.lua` mới chỉ bật `UsePhu` cho nhánh `ModQBang`, chưa bật cho `ModTangBaoDo`.
- **Sửa:**
  - `src/KL3DAuto.Core/dllmain.cpp`:
    - Thêm `BagItemRawSafe` + `Lua_KL3D_BagItemRaw` và đăng ký `KL3D_BagItemRaw` trong `RegisterTripperFunctions` (cạnh `KL3D_BagItemParam`, giữ nguyên `KL3D_BagItemParam`).
    - Dùng cùng đường lấy item (`PoolInit`, `VF_POOL_GETITEM`, `VF_ITEM_IDTABLE`, `VF_ITEM_EXTRA`), bọc `__try/__except`, trả `"EMPTY"` / `"NO_EXTRA"` / `"BADARG"` / `"OFF"` / `"ERR"` như hàm cũ; khi thành công trả `OK|<defId>|<p0>|map=<u16@0x50>|a=<u16@0x52>|b=<u16@0x54>|u8=<b4C>,<b4D>,<b4E>,<b4F>|hex=<64 byte extra+0x30..0x6F>` với bộ đệm `static char out[320]` (`sprintf_s`).
  - `lua/gauto_adapter.lua`:
    - Thêm `GAutoAdapter.PHU_DEFIDS` (khởi tạo `[30501022] = true`) và `GAutoAdapter._phu.unkLogged`; giữ nguyên bảng `GAutoAdapter.PHU` làm dự phòng.
    - Thêm `ParsePhuRaw`, `PhuIsOutOfCharges` (kèm `TODO PHU-01`: tạm coi hết lần khi cả 3 byte `4D, 4E, 4F` đều `= 0`, chờ xác nhận byte "còn" sau 1 lần dùng theo spec 4.2), `GAutoAdapter.ScanPhu(nowMs)`: chỉ chạy khi `type(KL3D_BagItemRaw) == "function"`, duyệt `0..(BagMax-1)` (chỉ gọi Core cho ô có vật phẩm khi có `BagAction`/`ActionId`), loại hoàn toàn phù trắng (`p0 == 0` hoặc `a == 0`), nhận phù có `defId` trong `PHU_DEFIDS`, log 1 lần `"Phu moi? defId=<d> idx=<i> map=<m> a=<a> b=<b> u8=<...>"` cho `defId` lạ giống bố cục (không tự dùng). Cache 30 s, làm mới khi đổi `SceneID` (`OnSceneChanged`) và ngay sau khi dùng phù; log `"Phu trong tui: ..."` 1 lần mỗi khi danh sách thay đổi.
    - Cập nhật `UsePhu(entry, nowMs, destScene)`, `UsePhuTo(to, nowMs)` và `TryPhu(p, destScene, path, nowMs, nx, ny)` (giữ bản cũ trong chú thích `-- PHU-01 45m`):
      - `TryPhu` nhận thêm `nx, ny` từ `MoveTo`; ưu tiên nguồn `ScanPhu` trước `GAutoAdapter.PHU`. Phù có `map == destScene` (và đang không ở `destScene`) dùng ngay không cần điều kiện chặng; phù map trung gian giữ điều kiện rút ngắn `>= 2` chặng; nhiều phù cùng map chọn `(x,y)` gần `(nx,ny)` nhất (không có `nx,ny` lấy phù đầu).
      - `UsePhu` gọi lại `KL3D_BagItemRaw(idx)` ngay trước khi kích hoạt để xác nhận túi chưa xê dịch và phù vẫn khớp `map`/còn lần/không trắng; khoá `fail` theo `"idx"..idx..":"..map` (12 s không đổi map bỏ 5 phút); log `"Dung phu idx=<i> map=<m> (<x>,<y>) -> dich <scene>"`.
      - `UsePhuTo(to, nowMs)` hỗ trợ cả `to` là số (dùng phù quét được) và `"BANG"` (giữ bảng `PHU`).
      - `OnSceneChanged` xoá cache quét phù (`scanAt`/`scanScene`) và xoá `usingAt` khi `pending` hoàn tất.
  - `lua/kl3d_auto_main.lua`:
    - Nhánh `ModTangBaoDo`: bật `GAutoAdapter.Config.UsePhu = (not ModQBang) or (not ModQBang.Config) or (ModQBang.Config.DungPhu ~= false)` (dùng chung ô "Dùng phù" ở khung Q bang). Các module khác giữ `UsePhu = false`; Thương nhân vẫn bị chặn bởi `IsTrader()`.
- **Kiểm tra:** Đã rà soát thủ công cú pháp C++ (`dllmain.cpp`) và chuẩn Lua 5.0.1 (`gauto_adapter.lua`, `kl3d_auto_main.lua`: không `#`, không toán tử `%`, không `gmatch`/`match`, không `s:method()`, cân khối `if/for/function/end`). Chưa build Core và chưa chạy lệnh terminal theo yêu cầu.

## BÁO CÁO AGY

### Tóm tắt thay đổi (`file:hàm:dòng`)
- `src/KL3DAuto.Core/dllmain.cpp`:
  - `BagItemRawSafe`: dòng 833–866
  - `Lua_KL3D_BagItemRaw`: dòng 868–885
  - `RegisterTripperFunctions`: dòng 1411 (`RegisterOne(L, "KL3D_BagItemRaw", Lua_KL3D_BagItemRaw);`)
- `lua/gauto_adapter.lua`:
  - Khởi tạo `PHU_DEFIDS` / `_phu.unkLogged`: dòng 162–167
  - `MoveTo` truyền `nx, ny` vào `TryPhu`: dòng 1079–1080
  - `OnSceneChanged` xoá cache quét phù & `usingAt`: dòng 1592–1602
  - `ParsePhuRaw`: dòng 1623–1642
  - `PhuIsOutOfCharges`: dòng 1646–1648 (kèm `TODO PHU-01`)
  - `GAutoAdapter.ScanPhu`: dòng 1652–1721
  - `PhuFailKey`, `PhuUsable`: dòng 1723–1734
  - Bản cũ chú thích lại (`-- PHU-01 45m`): dòng 1736–1795
  - `GAutoAdapter.UsePhu`: dòng 1797–1846
  - `GAutoAdapter.UsePhuTo`: dòng 1848–1868
  - `GAutoAdapter.TryPhu`: dòng 1870–1933
- `lua/kl3d_auto_main.lua`:
  - `KL3DAuto.Step` nhánh `ModTangBaoDo`: dòng 109–110

### Nhận xét về `lua/modules/mod_tang_bao_do.lua` (chỉ đọc, không sửa)
- Trong `ModTangBaoDo.Step` (dòng 133–138), khi đọc được toạ độ đích (`not t.here`), module gọi `GAutoAdapter.MoveTo(t.x, t.y, t.scene, nowMs, 1)` với đủ toạ độ `(t.x, t.y, t.scene)`. Do đó, khi `UsePhu` đã bật ở `kl3d_auto_main.lua`, `TryPhu(p, destScene, path, nowMs, nx, ny)` sẽ tự áp dụng và chọn phù cùng map gần `(t.x, t.y)` nhất mà không cần sửa `mod_tang_bao_do.lua`.
- Lưu ý: `ModTangBaoDo` hiện lấy toạ độ bản đồ qua `ItemDesc` (`GetItemDesc` — vốn `nil` ở bản game này nên có thể rơi vào `t.here = true`); phần đọc tọa độ Tàng Bảo Đồ từ `extra` là phạm vi khác, chưa sửa trong PHU-01.

### CÂU HỎI CHO CLAUDE
1. **Thứ tự `LeaveScene` vs `TryPhu` trong `GAutoAdapter.MoveTo` (`lua/gauto_adapter.lua:1072-1081`):** Hiện `GAutoAdapter.LeaveScene` (dòng 1072) chạy **trước** `GAutoAdapter.TryPhu` (dòng 1080). Khi đứng ở **Thành Bang** làm Q bang có đích ở Tô Châu (như kịch bản kiểm tra mục 5.3 của spec), nếu `LeaveScene` của `mod_q_bang.lua` chủ động chạy ra NPC rời thành bang trước thì `TryPhu` sẽ chưa được gọi cho tới khi đã ra khỏi thành bang. Không biết trong Kiếm Long có dùng được Định Vị Phù trực tiếp từ trong Thành Bang hay không (và trong phó bản thì không dùng được phù nên vẫn cần `LeaveScene` trước) — nếu dùng được từ Thành Bang, Claude có muốn đổi thứ tự hoặc cho `LeaveScene` nhường `TryPhu` khi ở Thành Bang không?
2. **Build Core.dll:** Vì không chạy lệnh terminal trong phiên này, cần build lại `KL3DAuto.Core.dll` để game có hàm `KL3D_BagItemRaw` và tiến hành bước xác nhận 4.2 (so `b` với Y trên tooltip và xác định byte số lần còn trong `+0x4D..+0x4F`).
