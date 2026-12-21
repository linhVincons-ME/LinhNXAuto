# FIX-21a: Core tìm NGƯỜI CHƠI theo tên và tìm LÒ/BÀN CHẾ (C++)

KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit. Báo cáo: `.ai/briefs/FIX21a_bao_cao.md` (có mục "CÂU HỎI CHO CLAUDE" nếu có gì không chắc). Changelog: thêm mục "FIX-21a (21/12)" vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
Đặc tả chung: `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md`.

## Vì sao
- `KL3D_FindNpc` chỉ duyệt object có vtable `CObject_PlayerNPC` (`dllmain.cpp` VisitNpc, khoảng dòng 486), nên chế độ "Đánh theo Key" không bao giờ thấy nhân vật Key (người chơi).
- Chế Dược cần đứng cạnh **lò luyện đan** (ability.txt: bàn phụ trợ ID 1, khoảng cách 5). Exe game có RTTI `.?AVCTripperObject_Platform@@`, cùng họ với `CTripperObject_Resource` / `_Transport` mà Core đang quét.

## Việc 1: `KL3D_FindPlayer(tên, x, y, bán_kính)` -> `"key|x|z|tên"` hoặc `""`, kèm trạng thái
- Lấy vtable `.?AVCObject_PlayerOther@@` bằng `FindVtableByRtti`, giống cách đang lấy `g_vtNpc` (khoảng dòng 443). Không có vtable thì trả `""` và trạng thái `"TAT: khong tim thay vtable CObject_PlayerOther"`.
- Duyệt bằng `WalkServerMap`. Lọc đúng vtable PlayerOther, so tên bằng `ReadObjName` + `strcmp` (giống VisitNpc), chọn đối tượng gần (x, y) nhất trong bán kính. Định dạng giống `FormatNpc`.
- Tên rỗng thì trả người chơi gần nhất. Bán kính mặc định 80.
- Bọc `__try/__except` như các hàm khác. Đăng ký bằng `RegisterOne(L, "KL3D_FindPlayer", ...)` cạnh `KL3D_FindNpc`.
- Nếu `ReadObjName` không đọc được tên của PlayerOther (offset tên khác NPC), ghi rõ trong báo cáo và vẫn trả đối tượng theo khoảng cách khi tên rỗng.

## Việc 2: `KL3D_ListPlatforms(x, y, bán_kính)` -> danh sách `"key|x|z|d0|d1|d2|d3|d4|d5|d6|d7;"...`, kèm trạng thái
- vtable `.?AVCTripperObject_Platform@@` lấy qua RTTI (cùng chỗ khởi tạo `g_vtTransport`, khoảng dòng 1290). Không có thì trả `""` và trạng thái TAT.
- Duyệt giống `Lua_KL3D_ListMapObjs` / transport. Toạ độ lấy cùng offset `OFF_OBJ_POS_X` / `OFF_OBJ_POS_Z` như NPC và tripper.
- `d0..d7` = 8 DWORD (int) đọc an toàn ngay sau phần đầu chung của tripper. Chưa biết offset "ID loại bàn", nên trả thô để Lua tự học ID lò luyện đan: lần đầu Sandy bấm "Lấy lò" cạnh lò, Auto ghi lại các giá trị.
  - Chọn vùng đọc: nếu trong Core đã có offset đọc ID tài nguyên của `CTripperObject_Resource` thì đọc từ offset đó, rồi 7 DWORD tiếp theo. Nếu không có thì đọc 8 DWORD kể từ ngay sau vtable + 0x?? theo đúng cấu trúc tripper đang dùng. Ghi rõ offset đã chọn trong báo cáo.
- Chỉ trả object trong bán kính (mặc định 30), xếp theo khoảng cách tăng dần, tối đa 16.
- Đăng ký `KL3D_ListPlatforms`.

## Việc 3: Lua bọc hàm (`lua/kl3d_ui_helpers.lua`, thêm cuối file)
- `KL3DUI.PlayerFind(name, x, y, r)` -> `{sid, x, y, name}` hoặc nil. Tên đi qua `KL3DUI.ToGame` như NpcFind.
- `KL3DUI.ListPlatforms(x, y, r)` -> mảng `{sid, x, y, d = {d0..d7}}`, xếp gần trước. Core cũ chưa có hàm thì trả `{}`.
- Lua 5.0.1: không `#`, `%`, `gmatch/match`, `...`, `s:method()`, không `\` trong chuỗi. Dùng `string.gfind`, `table.getn`.

## Phạm vi file
- Chỉ sửa: `src/KL3DAuto.Core/dllmain.cpp`, `lua/kl3d_ui_helpers.lua` (chỉ thêm 2 hàm ở cuối), `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (chỉ thêm mục cuối).
- Tạo: `.ai/briefs/FIX21a_bao_cao.md`.
- Không đụng file khác. Không đổi hành vi các hàm Core đang có.
