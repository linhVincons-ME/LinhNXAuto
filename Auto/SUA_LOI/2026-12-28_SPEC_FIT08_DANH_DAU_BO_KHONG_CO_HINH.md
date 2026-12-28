# SPEC FIT-08: đánh dấu bộ thời trang không có hình 3D bằng bảng của game (28/12/2026)

## Lỗi (Sandy, 28/12 17:53, ảnh)
Mặc thử nhiều bộ cho Nam đều ra cùng một bộ đồ gốc của phái (ví dụ `10162210 Ngọc Vũ Thanh Trù`, Vis 221). Core vẫn trả `OK`.

Nguyên nhân (REA client 27/12): `CObject_PlayerOther::UpdateEquip` (0x43C860) tra số Vis trong bảng `EquipDress.txt` (id bảng 0x13D). Không có dòng thì dùng visual thật của nhân vật, avatar hiện đồ gốc. Bảng này chung cho Nam, Nữ. Có dòng thì từng phần (mũ +4, áo +8, găng +0xC, giày +0x10) tra tiếp bảng 0x12D, lấy model theo giới tính: `rec[race*2+1]` (chuỗi model), 0 = Nữ, 1 = Nam.
`fashion_list.txt` có 366 bộ, 97 bộ (Vis dưới 250, 999, 1001) nhiều khả năng không có dòng trong bảng (máy nhà kiểm dữ liệu cũng ra 97).

## Core (`src/KL3DAuto.Core/dllmain.cpp`)
1. `FitDbInit()` dò 1 lần, bọc `__try`, không ghi cứng địa chỉ, sai thì tự tắt với `TAT:<bước>`. Tìm trong section thực thi:
   - (a) `55 8B EC 83 7D 08 00 7F 04 33 C0 5D C3 8B 0D <4> 85 C9 75 ?? 8B 0D <mgrVar> 68 3D 01 00 00 8B 01 FF 50 40`: có ít nhất 1 chỗ (bản này 4 chỗ), mọi chỗ phải cùng `mgrVar`.
   - (b) đúng 1 chỗ `8B 01 83 F8 01 0F 87 <4> 03 C0 8B 4C 82 04 8B 44 82 08`, và trong 0x70 byte trước nó có `8B 0D <mgrVar> 68 2D 01 00 00 8B 01 FF 50 40` cùng `mgrVar`.
   - (c) đúng 1 chỗ `8B 47 08 85 C0 7E ?? 6A 00 50 6A 02`, ngay sau đó (trong 0x20 byte) có `8B 47 0C 85 C0 7E ?? 6A 00 50 6A 03`.
   `mgrVar` phải nằm trong ảnh exe.
2. Tra bảng: `mgr = *(DWORD*)mgrVar`; `tbl = mgr->vt[0x40/4](id bảng)` và `rec = tbl->vt[0](id dòng)`, cả hai là `__thiscall` một tham số int. `mgr`, `tbl` NULL thì trả `CHUA_SAN_SANG`.
3. Hàm Lua `KL3D_FitVisInfo(csv)` nhận `"221,250,..."`, trả hai chuỗi: `kq`, `trạng thái` (`OK` hoặc lý do). `kq` có đúng một ký tự cho mỗi số: `0` = không có dòng trong bảng 0x13D; không thì `4` + 1 nếu Nữ có model + 2 nếu Nam có model (`4`..`7`). "Có model" = phần áo (`+8`) > 0, có dòng trong bảng 0x12D và chuỗi model của giới tính đó khác NULL, khác rỗng. Tối đa 1000 số, số sai hoặc <= 0 thì `0`. Bọc `__try`, lỗi thì trả `"", "SEH_ERR"`. Đăng ký bằng `RegisterOne`.

## Lua (`lua/kl3d_ui_helpers.lua`)
`KL3DUI.FitVisInfo(csv)`: Core cũ thì `__KL3D_OUT = "CORE_CU"`; trạng thái OK thì `__KL3D_OUT = "OK:" .. kq`; không thì `__KL3D_OUT = "TAT:" .. trạng thái`. Trả về `__KL3D_OUT`. Không đổi `PreviewOutfit`.

## GUI (`MainForm.cs`, `BuildTabThoiTrang`)
1. `Dictionary<int,int> visInfo` (null = chưa biết). `loadVisInfo(acc)`: nếu null thì gọi `KL3DUI.FitVisInfo` với mọi Vis khác nhau trong danh sách; kết quả `OK:` và đúng độ dài thì lưu. Không được thì giữ null, ghi log một lần mỗi lần mở Auto, tab chạy như cũ. Lưu xong thì vẽ lại danh sách, giữ bộ đang chọn.
2. Gọi `loadVisInfo` khi bấm Mặc thử, Chụp 1 bộ, Chụp tất cả (trước khi vào luồng nền), và khi mở tab Thời trang nếu đang gắn game. Mở tab mà chưa gắn game thì không ghi log.
3. `refreshList`: khi đã biết, bộ `0` hoặc `4` thêm đuôi ` [không có 3D]` và xếp cuối; `5` thêm ` [chỉ Nữ]`; `6` thêm ` [chỉ Nam]`. Thứ tự còn lại giữ nguyên. `lblCount` thêm số bộ có hình.
4. Mặc thử bộ không có hình cho giới tính đang chọn: không gọi Core, ghi log `Bộ <tên> (Vis:x) không có hình 3D cho Nam/Nữ trong game, mặc thử sẽ chỉ ra đồ gốc.` "Theo NV" thì chỉ chặn khi không có hình cho cả hai.
5. Chụp 1 bộ, Chụp tất cả: bỏ qua giới tính không có hình, không coi là lỗi; cuối cùng ghi số lượt đã bỏ qua.

## Test
- `core_sig_test.cpp`: `CORE-SIG-21` FitDbInit khớp trên exe thật; `CORE-SIG-22` hỏng 1 byte mẫu (b) thì tắt đúng lý do. Tăng tối thiểu bộ CORE 20 -> 22.
- `t_ui_helpers.lua`: 3 phép thử `FitVisInfo` (Core cũ, OK, lỗi) với `KL3D_FitVisInfo` giả, trả lại biến toàn cục sau khi thử. Tăng tối thiểu tương ứng.

## Tài liệu, ràng buộc
Thêm mục FIT-08 vào `THAY_DOI_VA_SUA_LOI.md` và một dòng README. Không sửa `fashion_list.txt` (FIT-06 máy nhà đang giữ). Lua 5.0.1 và C# 5 (csc 4.0.30319: không dùng `$""`, `?.`, `nameof`, `out var`). Build Core `/W3 /WX`. Giữ bảng mã, kiểu xuống dòng.
