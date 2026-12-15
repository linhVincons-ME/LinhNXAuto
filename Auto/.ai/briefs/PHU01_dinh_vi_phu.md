# BRIEF cho agy: PHU-01 Định Vị Phù đọc từ vật phẩm — changelog 45m

Spec (Sandy đã duyệt, làm ĐÚNG theo spec): `SUA_LOI/2026-12-13_SPEC_PHU01_DINH_VI_PHU_DOC_TU_VAT_PHAM.md`. Đọc hết spec trước.
XP-01 (45k) vừa sửa `lua/gauto_adapter.lua` xong — giữ nguyên phần Xa phu đó.

## Chỉ được sửa
- `src/KL3DAuto.Core/dllmain.cpp`: thêm 1 hàm `KL3D_BagItemRaw` + 1 dòng `RegisterOne` (cạnh `KL3D_BagItemParam`, ~dòng 790-830 và ~1354). KHÔNG đổi `KL3D_BagItemParam`.
- `lua/gauto_adapter.lua`: phần phù (~dòng 150-160 và ~1488-1565), chỗ gọi `TryPhu` (~1068).
- `lua/kl3d_auto_main.lua`: nhánh `ModTangBaoDo` (~dòng 103-109) đặt `UsePhu`.
- Tạo mới `.ai/briefs/PHU01_changelog.md` chứa mục `### 45m. [PHU-01] ...` (kiểu mục 45i/45j trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`).
- KHÔNG sửa `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, `SUA_LOI/README.md`, `lua/kl3d_ui_helpers.lua`, `lua/modules/mod_q_bang.lua` (tiến trình khác đang sửa). Nếu BẮT BUỘC phải sửa file khác thì dừng, ghi vào "CÂU HỎI CHO CLAUDE".

## Quy tắc
- Lua 5.0.1: không `#`, không toán tử `%`, không `string.gmatch`; dùng `table.getn`, `string.gfind`, `math.mod`, `math.floor` (không có toán tử bit: tách byte bằng chia nguyên/`math.mod`).
- Không xoá code cũ liên quan chức năng: chú thích lại kèm ghi chú `-- PHU-01 45m`.
- Không chạy lệnh terminal; chỉ đọc/tìm/sửa file. Auto đang chạy và tự nạp lại lua khi file đổi: sửa trọn vẹn trong một lần, rà kỹ cú pháp trước khi lưu.

## 1. Core `KL3D_BagItemRaw(ô_túi 0..254)`
- Cùng đường như `BagItemParamSafe` (PoolInit, VF_POOL_GETITEM, VF_ITEM_IDTABLE, VF_ITEM_EXTRA), bọc `__try/__except` như `Lua_KL3D_BagItemParam`; trả "EMPTY"/"NO_EXTRA"/"BADARG"/"OFF"/"ERR" như hàm cũ.
- OK: `OK|<defId>|<p0 int@+0x4C>|map=<u16@0x50>|a=<u16@0x52>|b=<u16@0x54>|u8=<b4C>,<b4D>,<b4E>,<b4F>|hex=<64 byte extra+0x30..0x6F, hex liền>`. Bộ đệm `static char out[...]` đủ lớn (>= 256). Dùng `sprintf_s`.

## 2. Lua `GAutoAdapter.ScanPhu(nowMs)`
- Có `KL3D_BagItemRaw` (type function) mới chạy; không có thì trả bảng rỗng (giữ đường cũ bằng bảng PHU).
- Duyệt idx 0..(KL3DUI.BagMax()-1) (hoặc 0..99 nếu không có BagMax); chỉ gọi Core cho ô có vật phẩm (`KL3DUI.BagAction`/`ActionId` > 0 nếu có) để nhẹ.
- Parse chuỗi OK. Nhận là phù khi defId ∈ `GAutoAdapter.PHU_DEFIDS` (khởi tạo `{ [30501022] = true }`), `p0 ~= 0`, `a > 0`. Ô có defId lạ nhưng bố cục giống (p0 ~= 0, a > 0, map là scene có tên trong `KLMapGraph.Scenes`, và byte 4D..4F ≤ 50) => KHÔNG tự dùng, chỉ log 1 lần `Phu moi? defId=<d> idx=<i> map=<m> a=<a> b=<b> u8=<...>` để Sandy xác nhận rồi thêm tay vào PHU_DEFIDS.
- Mỗi phù: `{ idx=, map=, x=a, y=b, u8=..., defId= }`. Số lần dùng: CHƯA xác định byte nào là "còn" (spec 4.2) => tạm thời: nếu cả 3 byte 4D,4E,4F đều = 0 thì coi hết lần, bỏ qua. Ghi chú TODO rõ ràng.
- Cache 30 s; làm mới khi đổi `SceneID` và ngay sau khi dùng phù. Log tóm tắt 1 lần mỗi lần danh sách thay đổi: `Phu trong tui: idx=1 map=1 (224,185) u8=10,8,8,8; ...` (để Sandy so b với tooltip).
- KHÔNG BAO GIỜ dùng phù trắng (p0 == 0 hoặc a == 0).

## 3. Chọn & dùng phù
- `TryPhu(p, destScene, path, nowMs, nx, ny)`: thêm 2 tham số toạ độ đích (truyền `nx, ny` ở chỗ gọi ~1068). Nguồn phù = ScanPhu (ưu tiên) + bảng `GAutoAdapter.PHU` cũ (giữ, để trống).
  - Phù có map == destScene và đang không ở destScene => dùng ngay (như iAuto, không cần điều kiện chặng).
  - Phù map trung gian => giữ điều kiện cũ (rút ngắn ≥ 2 chặng).
  - Nhiều phù cùng map: chọn (x,y) gần (nx,ny) nhất; không có nx,ny thì lấy phù đầu.
- Dùng: giữ `UsePhu` (xuống ngựa, `KL3DUI.ActivateBagItem(act, slot)`, 12 s không đổi map => bỏ phù đó 5 phút). Với phù quét được, khoá `fail` theo `"idx"..idx..":"..map`; slot = idx, act = `KL3DUI.BagAction(idx)`. Trước khi dùng gọi lại Core cho idx đó để chắc vẫn là đúng phù (map khớp) — túi có thể đã xê dịch.
  - Log: `Dung phu idx=<i> map=<m> (<x>,<y>) -> dich <scene>`.
- `UsePhuTo(to, nowMs)` (Q bang dùng cho "BANG"): to là số thì cũng dùng phù quét được có map == to; to là "BANG" giữ như cũ (bảng PHU). Không đổi mod_q_bang.lua.

## 4. Phạm vi
- `kl3d_auto_main.lua` nhánh `ModTangBaoDo`: thêm `GAutoAdapter.Config.UsePhu = (not ModQBang) or (ModQBang.Config.DungPhu ~= false)` (cùng ô GUI "Dùng phù" ở khung Q bang). Các module khác giữ `UsePhu = false`. Thương nhân vẫn bị chặn bởi `IsTrader()`.
- Kiểm tra `mod_tang_bao_do.lua` có đi map qua `GAutoAdapter` (hàm có toạ độ đích) không; nếu có thì phù tự áp dụng qua TryPhu. Không sửa mod_tang_bao_do.lua; ghi nhận xét vào báo cáo.

## Cuối cùng
Ghi tóm tắt thay đổi (file:hàm:dòng) và "CÂU HỎI CHO CLAUDE" vào cuối `.ai/briefs/PHU01_changelog.md` dưới `## BÁO CÁO AGY`.
