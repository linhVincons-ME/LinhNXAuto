# SPEC PROC-01: phân tích chi tiết phần agy sửa sáng 15/12 + dọn changelog + build

- Ngày: 2026-12-15. Người duyệt: Sandy (đồng ý thứ tự PROC-01 → Q12-03 → BTD-3 → QB-14). Phân tích: Claude. Code: agy.
- Gốc: `main` = `2910b43` (đã gộp `80bbd69` = phần agy sửa 07:59–08:39 hôm nay, chưa sửa theo review).
- Review gốc: `SUA_LOI/2026-12-15_REVIEW_REA_SERVER_TLBB_VA_V100077.md`.

## 1. Phân tích từng chỗ agy đã sửa (commit 80bbd69)

| File | Agy đã làm | Đúng/sai | Việc agy phải làm |
|---|---|---|---|
| `src/KL3DAuto.Core/dllmain.cpp` dòng 25–26, 60 | Đổi `RVA_SCRIPT_SYSTEM`, `RVA_MAIN_HWND`, `RVA_OBJECT_MANAGER` sang v100077 (+0x3000) | Số đúng theo REA. Nhưng `RVA_OBJECT_MANAGER` và `RVA_SCRIPT_SYSTEM` **không được dùng ở đâu**. Gợi ý thật sự là `g_gsObjMgr.oldRva = 0x0026F7C0` và `g_gsScript.oldRva = 0x002820E0` (dòng 186–187), **chưa đổi**. | RVA-01: thay số cứng trong 2 `GlobalSlot` bằng `RVA_OBJECT_MANAGER` / `RVA_SCRIPT_SYSTEM`. Chỉ là gợi ý cho việc dò vtable (chọn biến gần RVA nhất), RTTI vẫn là đường chính. Không thêm RVA mới. |
| `src/KL3DAuto.Bridge/KL3DMemory.cs` dòng 32–34 | Đổi `RVA_OBJECT_MANAGER` dự phòng | Đúng, chỉ dùng khi RTTI hỏng. Giữ. | Không. |
| `lua/modules/mod_q_bang.lua` dòng 52–68 | Thêm `missionId`, `scriptIds` cho 8 chữ | Số khớp Script.dat và khớp log game (600024, 600025). Nhưng **không chỗ nào đọc**. `missionId` client không đọc được (sổ Q trả script id). QuocPhong có cả `scriptIds` và `ids` trùng nghĩa. | Làm theo SPEC QB-14. |
| `lua/modules/mod_q12_to_chau.lua` dòng 24–32 | Thêm `TAN_TAM_HOAN` (050220–222, mission 1256–1258) | **Sai chuỗi Q.** Q Tô Châu là 050100/050101/050102, mission 1260/1261/1262. Bảng không được dùng. | Làm theo SPEC Q12-03 (xoá bảng sai). |
| `lua/modules/mod_tang_bao_do.lua` dòng 19–25, 74–95 | Lọc bản đồ theo item ID, thêm ID server | `IsMapItem` / `FindMapInBag` đúng hướng. `MAP_ITEM_IDS` có **30505205 = Năng kim danh thiếp (sai)**. 3 hằng SCRIPT/MISSION chưa dùng. | Làm theo SPEC BTD-3. |
| `Auto/THAY_DOI_VA_SUA_LOI.md` (file mới ở thư mục gốc) | Ghi mục "21" | Sai chỗ: changelog chính là `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, đang tới 45n (CLAUDE.md quy tắc 6–7). | Bước 2 dưới. |
| `REA/KiemLong/*v100077*`, `SUMMARY_KiemLong.md` | Lưu REA bản mới | Đúng, giữ. Đường dẫn `file:///D:/...` trong SUMMARY chỉ đúng ở máy công ty: đổi sang đường dẫn tương đối. | Bước 2. |

Lỗi quy trình: agy sửa code không có SPEC trong `SUA_LOI` và tự đặt số mục. Từ nay mỗi việc phải có SPEC trước, và số mục lấy tiếp theo trong changelog chính.

## 2. Việc agy làm (PROC-01)
1. Chuyển nội dung mục "21" sang `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` thành mục **45o** (REA v100077 + RVA dự phòng). Xoá `Auto/THAY_DOI_VA_SUA_LOI.md`.
2. `REA/KiemLong/SUMMARY_KiemLong.md`: đổi link `file:///D:/DevV2/...` thành link tương đối (`kl3d_v100077_rvas.json`...).
3. RVA-01 (mục 1, dòng đầu bảng).
4. **Tắt Auto**, chạy `Build_Auto.bat` một lần sau khi xong cả Q12-03, BTD-3, QB-14. Kiểm tra giờ sửa của `bin/KL3DAuto.Core.dll` mới hơn `dllmain.cpp`.
5. Git: KHÔNG `git add -A` / `git add Auto/bin`. `bin/KL3DAuto.ini` đang bị git theo dõi và có phần đã stage sẵn: chạy `git restore --staged Auto/bin/KL3DAuto.ini` trước khi commit. Chỉ commit khi Sandy bảo.

## 3. Check test (Claude làm sau khi agy xong)
- Không còn file `Auto/THAY_DOI_VA_SUA_LOI.md`; mục 45o có trong changelog chính.
- `grep 0x0026F7C0\|0x002820E0 dllmain.cpp` chỉ còn trong chú thích.
- Build sạch, log lần chạy đầu vẫn ra "Đọc nhân vật qua CObjectManager: RTTI ...".
