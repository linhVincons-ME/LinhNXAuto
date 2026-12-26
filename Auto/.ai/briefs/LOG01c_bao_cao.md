# Báo cáo LOG-01 vòng sửa 1

Đã hoàn thành đủ 5 mục trong `.ai/briefs/LOG01c_sua_review1.md` (chỉ đọc/sửa file trong thư mục làm việc, không chạy lệnh terminal, không đụng `D:\DevV2`).

## Chi tiết các thay đổi

1. **Thừa BOM (`src/KL3DAuto.Gui/LogPack.cs`, `tools/Gom_Log.ps1`)**
   - Đã xoá 2 BOM thừa ở đầu mỗi file để mỗi file còn đúng 1 UTF-8 BOM (`EF BB BF`).
   - Đã kiểm tra lại bằng `read_file`: dòng 1 của `LogPack.cs` là `using System;` và dòng 1 của `Gom_Log.ps1` là `param(` (không còn ký tự `U+FEFF` thừa).

2. **Gom_Log.ps1, gộp sai (`tools/Gom_Log.ps1`)**
   - Trong `Add-ErrorRecord`, đã chuẩn hoá `$Nv` và `$ChiTiet` (xử lý `$null` thành `''` và thay `|` bằng `/`) trước khi tạo `$dedupKey` và `$groupKey`, đảm bảo dòng `=== LOI` và `=== LAP` của cùng một lỗi luôn gộp chung một nhóm.

3. **Gom_Log.ps1, số quá lớn làm dừng script (`tools/Gom_Log.ps1`)**
   - Đổi regex `$rxLapPattern` từ `(\d+)` sang `(\d{1,6})`.
   - Đổi tham số `$Count` của `Add-ErrorRecord`, `$lapCount`, trường `SoLan` (`[long]0`), và `[long]$totalEvents` sang kiểu `[long]`.

4. **LogPack.cs, tên zip (`src/KL3DAuto.Gui/LogPack.cs`)**
   - Trong `LogPackForm.BtnPack_Click`: luôn truyền `_nhanMay` vào `LogPacker.Pack(...)` để tên zip luôn là `LOG_<nhãn máy MAY-xxxx>_<giờ>.zip` thay vì dùng tên người gửi.
   - Trong `LogPackForm.BuildThongTin`: ghi `nguoi_gui=` + `LogPacker.CleanName(nguoiGui)` vào `THONG_TIN.txt`.

5. **LogPack.cs, code trùng (`src/KL3DAuto.Gui/ErrorLog.cs`, `src/KL3DAuto.Gui/LogPack.cs`)**
   - Trong `src/KL3DAuto.Gui/ErrorLog.cs`: đổi `LogMask.ReplaceWholeWordIgnoreCase` thành `internal static` (kèm kiểm tra `string.IsNullOrEmpty(text) || string.IsNullOrEmpty(target)`).
   - Trong `src/KL3DAuto.Gui/LogPack.cs`: xoá 2 hàm chép `IsWordChar` và `ReplaceWholeWordIgnoreCase`, cập nhật `MaskContent` gọi trực tiếp `LogMask.ReplaceWholeWordIgnoreCase(r, winUser, "***")`.

## Lưu ý kiểm chứng

- Do yêu cầu không chạy lệnh terminal, các thay đổi được rà soát bằng đọc trực tiếp từng file sau khi sửa; chủ dự án/CI cần chạy lại build C# và chạy thử `tools/Gom_Log.ps1` (kèm kiểm tra byte đầu file `EF BB BF` x1) ở bước kiểm tra tiếp theo.
