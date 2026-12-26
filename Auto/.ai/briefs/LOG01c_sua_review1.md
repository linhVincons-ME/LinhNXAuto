# Brief LOG-01 vòng sửa 1 (sau review và chạy thử Đợt B)

Đây là công cụ hỗ trợ cho game MMORPG của chính chủ dự án. Thư mục đang mở là bản sao làm việc, sửa thẳng tại đây, KHÔNG đụng `D:\DevV2`. Không chạy lệnh terminal, chỉ đọc/tìm/sửa file. Chỉ sửa đúng 5 mục dưới. Báo cáo: `.ai/briefs/LOG01c_bao_cao.md`.

1. **Thừa BOM.** `src/KL3DAuto.Gui/LogPack.cs` và `tools/Gom_Log.ps1` đang có 3 BOM liên tiếp ở đầu (`EF BB BF` x3). PowerShell báo `param is not recognized` rồi chạy tiếp với thư mục sai. Mỗi file phải còn ĐÚNG 1 BOM. Cách làm: xoá các ký tự U+FEFF ở đầu dòng 1 (dòng 1 phải là `using System;` và `param(`); nếu công cụ ghi file tự giữ 1 BOM thì KHÔNG gõ thêm ký tự BOM nào.
2. **Gom_Log.ps1, gộp sai.** Dòng `=== LAP` đã đổi `|` thành `/` trong nv và chitiet, còn `=== LOI` giữ nguyên `|`, nên cùng một lỗi bị tách 2 nhóm. Trong `Add-ErrorRecord`, thay `|` bằng `/` trong `ChiTiet` và `Nv` trước khi tạo dedupKey và groupKey.
3. **Gom_Log.ps1, số quá lớn làm dừng script.** `[int]$mLap.Groups[6].Value` với số dài (zip là dữ liệu không tin cậy) ném lỗi ngoài mọi try/catch, từ đó TONG_HOP.md không bao giờ tạo lại được. Regex chỉ nhận `(\d{1,6})`, và `SoLan`, `$totalEvents` dùng `[long]`.
4. **LogPack.cs, tên zip.** Đang lấy tên người gửi thay cho nhãn máy, 2 người cùng tên sẽ gộp chung một thư mục. Tên zip luôn là `LOG_<nhãn máy MAY-xxxx>_<giờ>.zip`; người gửi chỉ nằm trong `THONG_TIN.txt` (`nguoi_gui=` + `CleanName` của tên đã nhập).
5. **LogPack.cs, code trùng.** `IsWordChar` và `ReplaceWholeWordIgnoreCase` chép lại từ `LogMask`. Trong ErrorLog.cs đổi `ReplaceWholeWordIgnoreCase` thành `internal static` và LogPack gọi lại nó; xoá 2 hàm chép.
