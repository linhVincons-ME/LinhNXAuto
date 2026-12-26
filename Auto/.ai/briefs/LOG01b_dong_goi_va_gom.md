# Brief LOG-01 Đợt B: đóng gói và gom log

Đây là công cụ hỗ trợ cho game MMORPG của chính chủ dự án.
Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md` mục 3 (Đợt B), và `src/KL3DAuto.Gui/ErrorLog.cs` (đã có từ Đợt A; đúng mẫu bản ghi `=== LOI`, `=== LAP`, `=== HET`).
Không khớp code hoặc gặp bug thì DỪNG phần đó, ghi vào báo cáo mục "CÂU HỎI CHO CLAUDE", không tự chế.

Thư mục đang mở là BẢN SAO LÀM VIỆC. Sửa thẳng tại đây. KHÔNG đụng `D:\DevV2`. Không chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit.

Ràng buộc: C# 5 / .NET Framework 4 (không `?.`, `$""`, `nameof`, `out var`), giữ BOM + CRLF từng file, không định dạng lại dòng không liên quan.

## File
- Mới: `src/KL3DAuto.Gui/LogPack.cs`, `tools/Gom_Log.ps1`
- Sửa: `MainForm.cs`, `Build_Auto.bat`, `Build_Standalone.bat`, `KL3DAuto.Gui.csproj`, `../.gitignore`, `LOG_LOI/README.md`, mục LOG-01 trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
- Báo cáo: `.ai/briefs/LOG01b_bao_cao.md`

## B1. LogPack.cs
Tách 2 lớp. Lớp lõi biên dịch được chỉ với ErrorLog.cs (để viết bài thử), không tham chiếu MainForm hay LoginProfile.

`internal static class LogPacker`
- `string Pack(string logDir, string outDir, string nhan, int soNgay, string thongTin, IList<string> tenDangNhap, DateTime now)`: trả đường dẫn zip `LOG_<nhan>_<yyyyMMdd-HHmmss>.zip`; trùng tên thì thêm `_2`, `_3`.
- CHỈ lấy `Auto_yyyy-MM-dd.log` và `Loi_yyyy-MM-dd.log` (khớp đúng mẫu tên) có ngày trong `soNgay` ngày gần nhất tính cả hôm nay, và `THONG_TIN.txt` sinh ra trong bộ nhớ. Không lấy file nào khác.
- Đọc file với `FileShare.ReadWrite`, UTF-8.
- Che, áp cho mọi file và cả THONG_TIN.txt:
  1. Lượt 1, quét mọi log tìm tên đăng nhập bằng 2 mẫu: `Bắt đầu đăng nhập (.+?) \(` và `thêm profile "[^"]*" \((.+?)\)\.`. Bỏ qua kết quả đã có `***`.
  2. Danh sách che = tên truyền vào + tên tìm được, bỏ trùng.
  3. Lượt 2: `LogMask.MaskNames` theo danh sách, rồi `LogMask.MaskWindowsPath`, rồi tên tài khoản Windows (`Environment.UserName`, chỉ khi dài >= 3) thành `***` (cùng quy tắc biên chữ của MaskNames). Tham số `string tenWindows = null` để thử.
- Ghi bằng `ZipArchive` (`System.IO.Compression.dll`), KHÔNG dùng `ZipFile`. Viết ra file `.tmp` rồi đổi tên; lỗi thì xoá `.tmp`.
- `string CleanName(string s)`: bỏ dấu tiếng Việt (FormD, bỏ NonSpacingMark, đ/Đ thành d/D), dấu cách thành `_`, chỉ giữ `A-Za-z0-9-_`, tối đa 20 ký tự.

`internal sealed class LogPackForm : Form`: ô tên người gửi (nhớ ở `%LOCALAPPDATA%\LinhNXAuto\nguoi_gui.txt`), số ngày (1..7, mặc định 3), ô mô tả lỗi nhiều dòng, dòng chữ "Tên đăng nhập và mật khẩu không nằm trong file. Tên nhân vật được giữ lại.", nút "Tạo file zip" và "Đóng". Tạo ở Desktop, xong thì mở Explorer chọn sẵn file (`explorer.exe /select,"..."`) và báo "Gửi file này cho Sandy qua Zalo". Không tự gửi đi đâu. Lỗi thì hiện MessageBox và `ErrorLog.ReportException`.

`THONG_TIN.txt`: `nguoi_gui=`, `nhan=`, giờ đóng gói, dòng PHIEN, mỗi nhân vật 1 dòng (tên, map, trạng thái, module đang bật), rồi mô tả.

## MainForm.cs
Menu Help: thay mục `Xuất file lỗi LoiDuLieu.txt` bằng `Đóng gói log gửi lỗi...` (cùng vị trí). Bỏ `ExportLogFile`. Truyền User của mọi LoginProfile (từ `_glogin.Profiles`). Trước khi đóng gói gọi `ErrorLog.Flush(true)`.

## Build
Cả 2 file .bat: thêm `LogPack.cs` và `/r:System.IO.Compression.dll` vào lệnh csc của GUI. csproj: Compile + Reference.

## B2. tools/Gom_Log.ps1
PowerShell 5.1, lưu UTF-8 CÓ BOM. Tham số `-Root` (mặc định `<thư mục script>\..\LOG_LOI`). Không dùng Expand-Archive hay ExtractToDirectory.
- Đọc từng file trong `NHAN\` (không đệ quy; bỏ qua file bắt đầu bằng dấu chấm). Mỗi file bọc try/catch riêng: hỏng thì báo, để nguyên trong `NHAN\`, đi tiếp.
- `.zip` là dữ liệu KHÔNG tin cậy. Mở bằng `System.IO.Compression.ZipArchive`. Kiểm TOÀN BỘ entry trước khi ghi bất cứ gì; từ chối cả zip khi: có entry chứa `..`, bắt đầu bằng `/` hoặc `\`, có `:`; quá 200 entry; tổng `Length` khai báo > 200 MB. Entry không phải `.log`/`.txt` thì bỏ qua và báo. Chỉ dùng TÊN FILE của entry (bỏ thư mục), và tên phải khớp `^[A-Za-z0-9._-]+$`. Khi giải nén, đếm byte thật và dừng nếu quá 200 MB (Length có thể khai gian).
- Nhãn: từ tên zip `LOG_<nhan>_<yyyyMMdd-HHmmss>.zip`, chỉ nhận `^[A-Za-z0-9_-]{1,20}$`, không khớp thì `KHONG_RO`. Ngày: từ tên zip, không có thì ngày ghi của file.
- Đích `DA_GOM\<nhan>\<yyyy-MM-dd>\`. Trùng tên thì thêm `_2`, `_3`, không bao giờ ghi đè. Giải nén vào thư mục tạm trong `DA_GOM` trước, xong hết mới chuyển; lỗi thì xoá thư mục tạm.
- Xong thì chuyển zip gốc vào cùng thư mục đích. Zip có SHA256 trùng một zip đã gom (`DA_GOM\da_gom.txt`, mỗi dòng `<sha256> <tên>`) thì chuyển vào `NHAN\TRUNG\`, không giải nén lại.
- `.log` lẻ: nhãn là phần trước `_Auto_`/`_Loi_`, ngày lấy từ tên file, chuyển vào `DA_GOM` như trên. Tên không khớp `<nhãn>_(Auto|Loi)_yyyy-MM-dd.log` thì để nguyên và báo.
- `TONG_HOP.md` (UTF-8): tạo lại từ MỌI `Loi_*.log` trong `DA_GOM` mỗi lần chạy. Bản ghi trùng (cùng nhãn máy trong bản ghi, giờ, loại, nhân vật, chi tiết) chỉ tính 1 lần, vì 2 zip của cùng máy có thể chứa cùng một ngày. Gộp theo loại + chi tiết đã bỏ chữ số. Cột: loại, chi tiết, số lần (LOI tính 1, LAP cộng N), số máy, các bản build, lần cuối, `file:dòng` của lần cuối. Sắp theo số lần giảm dần. Ký tự `|`, `` ` ``, `<`, `>` và xuống dòng trong dữ liệu phải thay để không phá bảng. Chi tiết cắt 160 ký tự.
- Cuối cùng in tóm tắt: gom được mấy, từ chối mấy, trùng mấy, mấy nhóm lỗi.

## B3
`.gitignore` gốc: thêm `Auto/bin/logs/`, `Release/logs/`, `Release.7z`.
`LOG_LOI/README.md`: sửa phần "Cách dùng" và "Lấy log ở đâu" theo nút mới và `tools\Gom_Log.ps1`; giữ phần Lưu ý.
