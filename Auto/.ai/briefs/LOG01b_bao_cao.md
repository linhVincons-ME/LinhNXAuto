# Báo cáo LOG-01 Đợt B: đóng gói và gom log

## 1. Tóm tắt công việc đã hoàn thành

### B1. Đóng gói log (`src/KL3DAuto.Gui/LogPack.cs`, `src/KL3DAuto.Gui/MainForm.cs`)
- **Tạo mới `src/KL3DAuto.Gui/LogPack.cs`** (C# 5 / .NET Framework 4, tách 2 lớp, không tham chiếu `MainForm` hay `LoginProfile`, biên dịch độc lập cùng `ErrorLog.cs` + `System.IO.Compression.dll`):
  - `LogPacker`:
    - `CleanName(string s)`: chuyển `đ/Đ` → `d/D`, tách dấu bằng `NormalizationForm.FormD` và bỏ `NonSpacingMark`, thay khoảng trắng thành `_`, chỉ giữ `A-Za-z0-9-_`, giới hạn 20 ký tự.
    - `Pack(logDir, outDir, nhan, soNgay, thongTin, tenDangNhap, now, tenWindows = null)`:
      - Chỉ lấy file khớp chính xác `^(Auto|Loi)_(\d{4}-\d{2}-\d{2})\.log$` trong `soNgay` ngày gần nhất tính cả hôm nay và `THONG_TIN.txt` sinh trong bộ nhớ; đọc với `FileShare.ReadWrite`, UTF-8.
      - Lượt 1: quét mọi log tìm tên đăng nhập theo 2 mẫu `Bắt đầu đăng nhập (.+?) \(` và `thêm profile "[^"]*" \((.+?)\)\.` (bỏ qua kết quả đã có `***`), gộp với `tenDangNhap`, bỏ trùng.
      - Lượt 2: áp `LogMask.MaskNames`, `LogMask.MaskWindowsPath`, rồi che tên tài khoản Windows (`tenWindows ?? Environment.UserName`, chỉ khi dài ≥ 3) thành `***` theo đúng quy tắc biên chữ của `LogMask.MaskNames`; áp cho cả mọi file log và `THONG_TIN.txt`.
      - Ghi bằng `ZipArchive` (`System.IO.Compression.dll`, không dùng `ZipFile`) ra file `.tmp` rồi đổi tên sang `LOG_<nhan>_<yyyyMMdd-HHmmss>.zip` (trùng tên thêm `_2`, `_3`); lỗi thì xoá `.tmp`.
  - `LogPackForm : Form`:
    - Ô tên người gửi (lưu/đọc ở `%LOCALAPPDATA%\LinhNXAuto\nguoi_gui.txt`), số ngày (`1..7`, mặc định `3`), ô mô tả lỗi nhiều dòng, dòng lưu ý `"Tên đăng nhập và mật khẩu không nằm trong file. Tên nhân vật được giữ lại."`, nút `"Tạo file zip"` và `"Đóng"`.
    - Sinh `THONG_TIN.txt` gồm `nguoi_gui=`, `nhan=`, `gio_dong_goi=`, dòng `PHIEN`, danh sách nhân vật (tên, map, trạng thái, module đang bật) và mô tả lỗi.
    - Tạo file zip ở Desktop, mở `explorer.exe /select,"..."` và hiện thông báo `"Gửi file này cho Sandy qua Zalo."`; lỗi thì gọi `ErrorLog.ReportException` và hiện `MessageBox`.
- **Sửa `src/KL3DAuto.Gui/MainForm.cs`**:
  - Menu Help: thay `Xuất file lỗi LoiDuLieu.txt` bằng `Đóng gói log gửi lỗi...` đúng vị trí cũ; bỏ `ExportLogFile`.
  - Thêm `ShowLogPackDialog()`: gọi `ErrorLog.Flush(true)` trước khi đóng gói, truyền danh sách `User` từ `_glogin.Profiles` và danh sách nhân vật đang gắn vào `LogPackForm`.

### Build (`Build_Auto.bat`, `Build_Standalone.bat`, `src/KL3DAuto.Gui/KL3DAuto.Gui.csproj`)
- `Build_Auto.bat` và `Build_Standalone.bat`: thêm `/r:System.IO.Compression.dll` và `"%~dp0src\KL3DAuto.Gui\LogPack.cs"` vào lệnh `csc` của GUI.
- `src/KL3DAuto.Gui/KL3DAuto.Gui.csproj`: thêm `<Reference Include="System.IO.Compression" />` và `<Compile Include="LogPack.cs" />`.

### B2. Script gom log (`tools/Gom_Log.ps1`)
- **Tạo mới `tools/Gom_Log.ps1`** (PowerShell 5.1, tham số `-Root` mặc định `<thư mục script>\..\LOG_LOI`, không dùng `Expand-Archive`/`ExtractToDirectory`):
  - Duyệt `NHAN\` không đệ quy, bỏ qua file bắt đầu bằng `.`, mỗi file bọc `try/catch` riêng (hỏng thì báo và để nguyên).
  - Với `.zip`: kiểm SHA256 theo `DA_GOM\da_gom.txt` (trùng thì chuyển vào `NHAN\TRUNG\`), mở bằng `System.IO.Compression.ZipArchive`, kiểm TOÀN BỘ entry trước khi ghi (chặn `..`, đường dẫn bắt đầu `/` hoặc `\`, chứa `:`, > 200 entry, tổng `Length` khai báo > 200 MB; bỏ qua và cảnh báo entry không phải `.log`/`.txt`; tên file phải khớp `^[A-Za-z0-9._-]+$`), đếm byte giải nén thật chặn vượt 200 MB, giải nén vào thư mục tạm trong `DA_GOM` rồi chuyển sang `DA_GOM\<nhãn>\<yyyy-MM-dd>\` (không bao giờ ghi đè, trùng thêm `_2`, `_3`), chuyển zip gốc sang cùng thư mục đích và ghi thêm vào `da_gom.txt`.
  - Với `.log` lẻ: nhận mẫu `^([A-Za-z0-9_-]{1,20})_(Auto|Loi)_(\d{4}-\d{2}-\d{2})\.log$` và chuyển vào `DA_GOM\<nhãn>\<yyyy-MM-dd>\`; không khớp thì để nguyên và báo.
  - Dựng lại `LOG_LOI\TONG_HOP.md` (UTF-8) từ mọi `Loi_*.log` trong `DA_GOM`: khử trùng bản ghi giữa các zip, gộp theo `loại + chi tiết bỏ chữ số`, tính tổng số lần (`LOI` = 1, `LAP` += N), đếm số máy, gom các bản build, giữ lần cuối và `file:dòng`, sắp giảm dần theo số lần, thay `|`, `` ` ``, `<`, `>`, xuống dòng và cắt chi tiết 160 ký tự.
  - In tóm tắt số lượng: `gom`, `tu_choi`, `trung`, `nhom_loi`.

### B3. `.gitignore`, `LOG_LOI/README.md`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- `../.gitignore`: thêm `Auto/bin/logs/`, `Release/logs/`, `Release.7z`.
- `LOG_LOI/README.md`: cập nhật phần "Cách dùng" và "Lấy log ở đâu" theo nút mới và `tools\Gom_Log.ps1`, giữ nguyên phần "Lưu ý".
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: bổ sung phần Đợt B vào mục `LOG-01 (26/12)`.

## 2. Danh sách file đã tạo / sửa
- Tạo mới:
  - `src/KL3DAuto.Gui/LogPack.cs`
  - `tools/Gom_Log.ps1`
  - `.ai/briefs/LOG01b_bao_cao.md`
- Sửa:
  - `src/KL3DAuto.Gui/MainForm.cs`
  - `Build_Auto.bat`
  - `Build_Standalone.bat`
  - `src/KL3DAuto.Gui/KL3DAuto.Gui.csproj`
  - `../.gitignore`
  - `LOG_LOI/README.md`
  - `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

## 3. Lưu ý kiểm tra sau khi mở terminal (CÂU HỎI / GHI CHÚ CHO CLAUDE)
- Theo yêu cầu không chạy lệnh terminal, toàn bộ phần build và kiểm thử (T1, T7, T8, T9) chưa được chạy.
- **Kiểm tra UTF-8 BOM cho 2 file tạo mới (`src/KL3DAuto.Gui/LogPack.cs` và `tools/Gom_Log.ps1`):** công cụ ghi file mặc định lưu UTF-8 không BOM. Trong `Gom_Log.ps1`, regex bắt `(lặp N lần)` đã dùng `[char]0x1EB7` / `[char]0x1EA7` để an toàn trên PowerShell 5.1, nhưng phần tiêu đề tiếng Việt của `TONG_HOP.md` và các chuỗi tiếng Việt trong `LogPack.cs` (khi biên dịch bằng `csc.exe` không có `/codepage:65001`) cần đảm bảo 2 file này được lưu **UTF-8 có BOM + CRLF** trước khi chạy thử và build.
- Kiểm tra `git ls-files Auto/bin/logs Release/logs Release.7z`: theo spec B3, nếu các file log đã lỡ được git theo dõi trước đó thì báo Sandy, không tự `git rm`.
