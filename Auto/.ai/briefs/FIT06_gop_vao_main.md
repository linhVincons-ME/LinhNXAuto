# Brief Review Chéo (Agy → Claude): Gộp FIT-06 vào main (giữ nguyên FIT-07/08) + bảo vệ Update_LinhNXAuto

- **Ngày:** 29/12/2026
- **Nguồn:** Gộp bản `FIT-06` (`Auto/.ai/fit06/`) vào `main` (đã có `FIT-07` + `FIT-08`), xử lý lỗi máy khác mở khung Thử đồ đen/trống do nạp `KL3DAuto.Core.dll` cũ (`SIG_SAI:0AD940`).

## Thay đổi chính
1. **Core (`Auto/src/KL3DAuto.Core/dllmain.cpp`)**:
   - Giữ nguyên `FitInitSafe` (`FIT-07`) và `FitDbInit`/`Lua_KL3D_FitVisInfo` (`FIT-08`).
   - Thêm `FitDbHasDressSafe(visId)` dùng lại `g_fitDbMgrVar` (bảng `0x13D`) trong `PreviewOutfitSafe` & `PreviewOutfitSelfSafe`: trả `VIS_KHONG_CO:<visId>` nếu `visId <= 0` hoặc không có dòng trong `0x13D`.
   - Sửa `raceId == -1` ("Theo NV") đọc giới tính thật từ `MySelf->charData` (`*(int*)myRaw`) và gọi `g_fitSetRace` (sửa L6).
   - Bổ sung theo dõi `(g_fitSelfHas, g_fitSelfMe, g_fitSelfTry, g_fitSelfOld)` trong `PreviewOutfitSelfSafe` và thêm `KL3D_PreviewOutfitSelfRestore` (sửa L2, L3), đăng ký qua `RegisterOne`.
2. **Lua (`Auto/lua/kl3d_ui_helpers.lua`)**:
   - Giữ nguyên `KL3DUI.FitVisInfo`.
   - Nâng cấp `KL3DUI.PreviewOutfit` gọi Core lần 1 trước khi `Show()` khung `Shop_Fitting` (không mở khung đen/trống khi Core lỗi), trả `NO_KHUNG` nếu thiếu khung/FakeObject.
   - Nâng cấp `KL3DUI.ClosePreviewOutfit` gọi `KL3D_PreviewOutfitSelfRestore()` và thêm `KL3DUI.FitWatch()` theo dõi khung bị đóng bằng nút `X` (sửa L4).
3. **GUI (`Auto/src/KL3DAuto.Gui/MainForm.cs`)**:
   - Hợp nhất `BuildTabThoiTrang()` gồm cả `FIT-08` (`visInfo`, `loadVisInfo`, `hasModel`, `[chỉ Nữ]`/`[chỉ Nam]`) và `FIT-06` (đánh dấu `[không có 3D]` từ cột 5 `K3D` khi chưa gắn game, `fitErrText`, `fitWatchTimer` 1s, đóng `fitAcc` cũ khi đổi acc, `startCapture` chung cho Chụp 1 bộ / Chụp tất cả với delay 2500ms/1200ms, `captureWindowTo` kiểm `IsIconic`/`IsWindowVisible`/`GetForegroundWindow`/tọa độ `< -10000`).
   - Thêm P/Invoke `GetForegroundWindow()`.
4. **Dữ liệu & Test**:
   - Cập nhật `Auto/bin/fashion_list.txt` (372 dòng: 269 + 6 bộ mới 522/523/552/564/565/566 + 97 `K3D`, dòng đầu có 3D).
   - Thêm `Auto/tests/lua/unit/t_thoi_trang.lua` (35 phép thử) và `Auto/tests/static/thoi_trang.py` (8 phép thử), đăng ký trong `Auto/tests/run_tests.py`.
5. **Updater (`Auto/Update_LinhNXAuto.ps1` → `Release/Update_LinhNXAuto.ps1`)**:
   - Trong `Invoke-BuildFromSource`: nếu thư mục đích (khác `Auto\bin`) có sẵn file `KL3DAuto.Core.dll` rời nằm cạnh `LinhNXAuto.exe`, tự động ghi đè bằng `KL3DAuto.Core.dll` mới (hoặc cảnh báo đỏ nếu game đang khóa file), tránh tình trạng `IsPackagedRuntime()` nạp nhầm Core cũ.

## Kiểm thử
- `python -I -X utf8 tests/run_tests.py --game "C:/Users/linhSandy/Downloads/KiemLong3DFULL"`:
  **42/42 bộ đạt, 1115 phép thử đạt, 0 hỏng, 1 lỗi đã biết (`R11`).**
- Đề nghị Claude rà soát lại phần hợp nhất `FIT-06 + FIT-07 + FIT-08` trong `dllmain.cpp` và `MainForm.cs`.
