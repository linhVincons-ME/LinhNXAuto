# Báo cáo FIX-21b: Làm lại Chế Dược thành module có list giống Trồng trọt

## 1. Đã làm

### `lua/modules/mod_che_duoc.lua` (chuẩn Lua 5.0.1)
- Sửa bảng tên 14 nghề `CRAFT_AB` khớp đúng `lua/data/che_duoc_recipes.txt` (2 Chế Dược, 11 Khai Quang, 12 Thuật Thánh Hỏa, 13 Nấu Tửu, 14 Huyền Băng Thuật, 15 Chế Cổ, 16 Chế Độc, 17 Chế Phù, 18 Luyện Đan, 19 Kỳ Môn Độn Giáp, 52 Ma Lệ Thuật, 56 Cẩm Nang Đường Môn, 58 Phù Lục Phương Tề, 60 Lục Điển Đào Hoa).
- Thêm `ModCheDuoc.CaptureLo()`: gọi `KL3DUI.ListPlatforms(px, py, 8)`. Có lò thì lấy lò gần nhất, log đủ `d0..d7` qua `GAutoAdapter.Log` và trả `"OK|scene|x|y|d0,d1,...,d7"`; không có lò thì trả `"POS|scene|px|py"`.
- Viết lại `ModCheDuoc.Step(nowMs)` thành máy trạng thái:
  1. Kiểm tra `PrescrId` trong tập công thức đã học (cache 60 s) -> thiếu trả `CD_DUNG_CHUA_HOC`.
  2. Công thức `NeedLo = true` (do C# đẩy xuống theo cột `can_lo`):
     - Có `LoMap >= 0` và `(LoX > 0 or LoY > 0)`: khác map hoặc cách > 3 ô thì gọi `GAutoAdapter.MoveTo(LoX, LoY, LoMap, nowMs, 2)` -> `CD_DI_LO`; kẹt cứng (`KET_CUNG` / `KET_LO_TRINH_KHONG_CO_DUONG`) -> `CD_DUNG_KET_DUONG`.
     - Chưa lưu tọa độ lò: gọi `KL3DUI.ListPlatforms(px, py, 30)`, ưu tiên lò khớp `LoSig` (chỉ so các giá trị `d` trong khoảng `-1..65535` để bỏ qua con trỏ), không khớp thì lấy lò gần nhất; không có lò nào -> `CD_DUNG_CHUA_CO_LO`.
  3. Tới vị trí: tắt auto-train (`KL3DUI.SetAutoTrain(false)`), xuống ngựa nếu đang cưỡi (`GAutoAdapter.Ride(false, nowMs)` -> `CD_XUONG_NGUA`).
  4. `KL3D_ActionState() == 8` -> `CD_DANG_CHE`. Chưa đủ `TimeMs + 800 ms` kể từ lần gọi chế trước -> `CD_CHO`.
  5. Kiểm tra `before = GetPrescr_Item_Maximum(pid)`: `<= 0` -> `CD_DUNG_HET_NL`. Gọi `LifeAbility:Do_Combine(pid, 1)` rồi dự phòng `Compound_Preparation(pid)`.
  6. Lần `Step` sau khi hết trạng thái 8 và đủ thời gian chờ: đọc `after = GetPrescr_Item_Maximum(pid)`. `after < before` -> tăng `doneCount`, đặt lỗi liên tiếp = 0; ngược lại tăng lỗi liên tiếp, đủ 3 lần -> `CD_DUNG_KHONG_CHE_DUOC` kèm log gợi ý `"thiếu hoạt lực / sai vị trí / đang di chuyển"`.
  7. `MaxCount > 0` và `doneCount >= MaxCount` -> `CD_XONG`.
  - Mỗi thay đổi trạng thái chỉ log 1 dòng (không spam mỗi nhịp). Tự reset bộ đếm khi đổi `PrescrId`, `MaxCount`, hoặc bật lại `Enabled`.
- Tuân thủ Lua 5.0.1: không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không `\` trong chuỗi.

### `lua/kl3d_auto_main.lua`
- Dời nhánh `ModCheDuoc` lên **ngay sau `ModKyNangSong`** (trước Kỳ Cuộc, Túc Cầu, Trừng Ác, Ác Tặc/Ác Bá, Sư Môn, ...).
- **Lý do vị trí ưu tiên**: Chế Dược thuộc nhóm Kỹ năng sống (nằm chung hàng và chung panel mở rộng với Khoáng/Dược/Trồng trọt), nên khi người dùng tích Chế Dược thì nó cần được chạy ngay mà không bị các module nhiệm vụ lặp/tuần tra khác che mất, đồng thời nhận cùng cấu hình di chuyển (`UseRunFast`, `RideDist`, `UseKLGraph = true`, `UseDichTram = true`) để tự đi liên map tới lò luyện đan.

### `src/KL3DAuto.Gui/MainForm.cs` và `src/KL3DAuto.Gui/AccountContext.cs`
- Đọc `lua\data\che_duoc_recipes.txt` một lần qua `FindLuaDir()` (thiếu file thì combo rỗng và log 1 dòng cảnh báo lúc khởi động).
- Thêm ô tích **"Chế Dược"** (`_cboxCheDuoc`) vào CUỐI `p1.Controls` (hàng Kỹ năng sống, cạnh Trồng trọt).
- Thêm nhóm **"Chế Dược"** (`grpCD`) vào CUỐI `_pnlKnsDetail.Controls` (dưới `grpTT`), dời 2 nút "Dò bọc quanh đây" và "Đóng cài đặt K.N.Sống" xuống `y = 392`, đặt `AutoScrollMinSize = (0, 424)`.
  - Thứ tự control trong `grpCD`: combo Nghề (`_cboCDNghe`), combo Vật phẩm (`_cboCDItem`, hiện `[✓ ]Tên (Cấp N, HL x)`, xếp theo cấp, lọc theo nghề, lưu **id công thức** vào cấu hình nhân vật), Số lượng (`_numCDCount`, 0 = tới hết), Thành lò (`_cboCDLoMap`) + X (`_numCDLoX`) + Y (`_numCDLoY`) + nút "Lấy lò" (`_btnCDLayLo`, chỉ bật khi nghề đang chọn có `can_lo=1`), nút "Đọc từ game" (đọc `ModCheDuoc.ListLearned`, lưu `LearnedCraftIds` riêng trên `AccountContext`, đánh dấu `✓` không đổi lựa chọn), nhãn gợi ý.
  - "Lấy lò": gọi `ModCheDuoc.CaptureLo()`, ghi kết quả `OK|map|x|y|sig` hoặc `POS|map|x|y` vào ô Thành/X/Y của đúng nhân vật đang chọn (`_writeOnly = acc`), lưu `cd.loSig` vào `acc.Settings` và log rõ.
- `AccountRuntimeConfig`: thêm `CheDuoc`, `CDPrescr`, `CDCount`, `CDLoMap`, `CDLoX`, `CDLoY`, `CDLoSig`; thêm `CheDuoc` vào `AnyModuleOn`; hiện `"Chế Dược"` ở cột Chế độ cạnh `"K.N.Sống"`.
- `BuildModuleConfigLua`: đẩy `ModCheDuoc.Config` (`Enabled`, `PrescrId`, `MaxCount`, `LoMap`, `LoX`, `LoY`, `LoSig`, `NeedLo`, `TimeMs`).
- `TickAccount`: khi trạng thái trả về `CD_XONG` hoặc `CD_DUNG_*` thì gọi `StopQuestBox(acc, _cboxCheDuoc, "ModCheDuoc", "Chế Dược", st)`. Thêm dừng Chế Dược trong `StopActiveModulesForIdle`.
- Bỏ menu `"Tự Chế Dược / Nghề Môn Phái..."` và hàm `ShowCheDuocDialog` (giữ nguyên menu `"Cất đồ vào Thương khố (đang mở)..."`).

### `Build_Standalone.bat`
- Đã kiểm tra script đóng gói `LinhNXAuto.payload.gz`: bản cũ chỉ gom `*.lua` trong `lua/`, thiếu `lua\data\*.txt`. Đã bổ sung đoạn gom `lua\data\*.txt` vào `Build_Standalone.bat` để bản 1 file `LinhNXAuto.exe` có đủ `che_duoc_recipes.txt`.

### `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Đã thêm mục `## FIX-21b (21/12)` vào cuối file.

## 2. Kiểm tra (không chạy lệnh terminal theo yêu cầu)
- Đã rà soát thủ công cú pháp C# (`MainForm.cs`, `AccountContext.cs`), cú pháp Lua 5.0.1 (`mod_che_duoc.lua`, `kl3d_auto_main.lua`) và PowerShell trong `Build_Standalone.bat`.
- Chưa biên dịch / chạy thử trên game thật (do brief yêu cầu không chạy lệnh terminal). Cần chạy `Build_Auto.bat` (và `Build_Standalone.bat` nếu đóng gói bản 1 file) để kiểm tra biên dịch và thử thực tế.

## 3. CÂU HỎI CHO CLAUDE
1. **Dữ liệu `d0..d7` từ `CaptureLo` trên lò luyện đan thật**: Khi Sandy đứng cạnh lò luyện đan và bấm "Lấy lò", log sẽ in `d=[d0,d1,...,d7]`. Nhờ xem log để xác nhận ô nào chứa ID loại lò (`1`) và liệu `d0` có phải là con trỏ (đã được lọc bỏ khi so `LoSig` nếu nằm ngoài `-1..65535`).
2. **Thứ tự ưu tiên khi cùng tích Trồng trọt + Chế Dược**: Hiện `kl3d_auto_main.lua` đặt `ModKyNangSong` trước `ModCheDuoc`. Nếu người dùng tích cả 2 cùng lúc thì K.N.Sống chạy trước; muốn Chế Dược chạy thì chỉ tích Chế Dược (hoặc có cần tự tắt ô kia khi tích không?).
