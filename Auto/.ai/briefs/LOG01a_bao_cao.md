# Báo cáo thực hiện LOG-01 Đợt A (`LOG01a_log_du_thong_tin`)

Ngày: 26/12/2026
Phạm vi: Toàn bộ các mục của Đợt A (A1–A8). Không làm Đợt B (B1, B2, B3). Không chạy lệnh terminal, không commit.

## 1. Các file đã tạo / sửa

### 1.1. `src/KL3DAuto.Gui/ErrorLog.cs` (mới)
- Toàn bộ là lớp `internal static` / `ErrorInfo`, dùng 1 khoá chung `_lock`, không đụng control WinForms, chỉ phụ thuộc `System.*` và `Microsoft.Win32` (biên dịch độc lập được với `csc` .NET Framework 4 / C# 5).
- `LogMask`:
  - `MaskUser(string u)`: rỗng/null -> `""`; dài >= 6 -> 2 ký tự đầu + `***` + ký tự cuối; ngắn hơn -> `***`.
  - `MaskNames(string text, IEnumerable<string> names)`: xếp tên dài trước, bỏ tên rỗng, thay không phân biệt hoa thường khi ký tự liền trước/sau không phải chữ/số/`_`.
  - `MaskWindowsPath(string text)`: thay `X:\Users\<tên>` và `X:/Users/<tên>` thành `X:\Users\***` (dừng ở `\`, `/`, `"`, `\r`, `\n`).
- `ErrorInfo`: `Loai, NhanVat, Map, ToaDo, TrangThai, Module, ChiTiet, LogGanNhat, KhongGop`.
- `ErrorLog`:
  - `LogDir`, `Clock`, `NhanFile`, `PhienLine`.
  - `NhanMay()`: đọc/kiểm tra `^[A-Za-z0-9_-]{1,20}$` tại `%LOCALAPPDATA%\LinhNXAuto\nhan.txt`, thiếu/sai thì tạo `MAY-xxxx` bằng `RNGCryptoServiceProvider` và lưu (lỗi ghi vẫn dùng trong phiên).
  - `Sha8(string path)` (mở `FileShare.ReadWrite`) và `Sha8LuaDir(string dir)` (duyệt đệ quy `*.lua`, xếp theo đường dẫn tương đối chữ thường `StringComparer.Ordinal`, băm gộp).
  - `SetPhien(...)`: dựng `PHIEN: nhan=... ban=... exe=... core=... lua=... win=... goi=...` (đọc `ProductName` + `CurrentBuild` từ registry, dự phòng `Environment.OSVersion.Version`), đặt lại cờ ghi phiên khi `PhienLine` thay đổi.
  - `WriteAuto(string line)`: lưu 40 dòng log chung gần nhất, ghi `Auto_yyyy-MM-dd.log` (UTF-8), tự chèn dòng `PHIEN:` ở dòng đầu phiên, khi sang ngày mới, và ngay khi `SetPhien` cập nhật.
  - `Report(ErrorInfo e)`: ghi `Loi_yyyy-MM-dd.log` đúng mẫu `=== LOI ...` / `=== HET`, qua `MaskWindowsPath`, giới hạn chi tiết 2000 ký tự (`AUTO_LOI` 6000), chống tràn 5 phút theo `loai + nv + chitiet bỏ chữ số` (bỏ qua khi `KhongGop = true`), ghi bản lặp `=== LAP ... | (lặp N lần)` (đổi `|` thành `/` trong `nv` và `chitiet`).
  - `Flush(bool all)`: xả các bản lặp hết hạn 5 phút (hoặc tất cả khi `all = true`).
  - `ReportException(string noi, Exception ex)`: ghi `AUTO_LOI` kèm 40 dòng log chung gần nhất, an toàn đa luồng.
  - `Clean()`: xoá `Auto_*.log`, `Loi_*.log` cũ hơn 7 ngày và cắt xuống <= 200 MB (cũ nhất trước), không bao giờ xoá file ngày hôm nay.

### 1.2. `src/KL3DAuto.Core/dllmain.cpp`
- Thêm `#include <stdarg.h>` và `#include <intrin.h>`.
- Thêm `g_sehText[1024]`, `g_sehLast[1024]`, `SafeReadByte`, `SehAppend` (dùng `_vsnprintf_s(..., _TRUNCATE, ...)`), `FormatAddrModOff` (`VirtualQuery` với `MEM_IMAGE` + `GetModuleFileNameA`), `ReadMsvcExceptionType` (đọc `ThrowInfo + 0x0C` -> `CatchableTypeArray + 4` -> `CatchableType + 4` -> `TypeDescriptor + 8`, tối đa 80 ký tự in được), `SehLoc(EXCEPTION_POINTERS*)`:
  - Ghi `0xCODE@mod+0xOFF`, thêm `doc|ghi 0xADDR` với `0xC0000005` (`NumberParameters >= 2`), thêm `kieu=...` với `0xE06D7363` (`NumberParameters >= 3`), thêm `goi=mod+0x..<...` tối đa 8 khung đi theo chuỗi EBP trong `[__readfsdword(8), __readfsdword(4))` (bỏ khi `EXCEPTION_STACK_OVERFLOW`).
  - Không cấp phát bộ nhớ động; không gắn `SetUnhandledExceptionFilter` hay vectored handler.
- Thêm `Lua_KL3D_LastSeh` và `Lua_KL3D_CoreVer` (`__DATE__ " " __TIME__`), đăng ký trong `RegisterTripperFunctions`.
- Cập nhật `ExecuteSharedLua`: dùng `__except (SehLoc(GetExceptionInformation()))`, `wParam == 1` ghi `SEH_ERR:<g_sehText>` bằng `_snprintf_s(..., _TRUNCATE, ...)`, `wParam == 0` chép sang `g_sehLast`, giữ nguyên xoá buffer và `WipeSecret()`.

### 1.3. `lua/gauto_adapter.lua`
- Dòng 2458–2492 (`GAutoAdapter.Log`, `GAutoAdapter.PopLog`):
  - Tăng giới hạn hàng đợi `GAutoAdapter.LogQ` từ 30 lên 100 dòng, đếm `GAutoAdapter.LogLost = GAutoAdapter.LogLost or 0`.
  - `PopLog`: nếu `LogLost > 0` chèn dòng đầu `(mất N dòng log)` rồi đặt lại 0; gom từ đầu hàng tới khi vượt 30000 byte thì dừng (luôn lấy ít nhất 1 dòng), phần còn lại giữ cho lần sau; tuân thủ Lua 5.0.1 (`table.getn`, `string.len`).

### 1.4. `src/KL3DAuto.Bridge/KL3DMemory.cs`
- Không tham chiếu `ErrorLog` (dùng chung với `Bridge.exe`).
- Thêm `_hMapRead` (`FILE_MAP_READ = 0x0004`) với khoá `_mapReadLock`, `LastExitCode`, `LastPendingCmd`.
- `IsCoreInjected()`: mở giữ `_hMapRead` chỉ đọc khi mapping tồn tại và chưa mở.
- Thêm `ReadLastCommandFromMapping`: chỉ `MapViewOfFile(..., FILE_MAP_READ, 0, 0, 4096)`, byte đầu = 0 trả `""`, gặp `KL3DLogin` trong 4096 byte trả `"đang đăng nhập"`, ngược lại giải mã tối đa 300 byte bằng `LuaEncoding` và đổi ký tự điều khiển thành dấu cách, luôn `UnmapViewOfFile`.
- `TryAutoAttach`: trước `Dispose()` khi tiến trình đã chết, lưu `LastExitCode` (nếu khác 259) và `LastPendingCmd` qua hàm đọc chung; khi gắn mới thì xoá 2 giá trị này.
- `TakeDying()` và `public sealed class DyingProcess : IDisposable`: chuyển quyền sở hữu `_processHandle` và `_hMapRead`, `Dispose()` đóng `_hMapRead` TRƯỚC `_processHandle`.

### 1.5. `src/KL3DAuto.Gui/AccountContext.cs`
- Thêm các trường: `RecentLog` (`Queue<string>`), `IdleLogSince`, `IdleLogSig`, `IdleLogged`, `CoreBanSince`, `CoreBanLogged`, `CoreVerAsked`, `CoreCoLastSeh`, `AutoClosedAt`. Không xoá `CoreVerAsked`/`CoreCoLastSeh` trong `ResetLuaState()`.

### 1.6. `src/KL3DAuto.Gui/GLogin.cs`
- `GLoginManager.Say()`: che tên đăng nhập bằng `LogMask.MaskNames` với `AllKnownUsers()` (mọi `Profiles` và mọi `_runs`).
- `LoginProfileManagerForm`: thêm `LogMasked(string s, params string[] them)`, nối 3 chỗ `_log` (thêm, sửa truyền cả `p.User` và `dlg.Result.User`, xoá truyền `p.User`). Không che trên MessageBox, ListView hay lệnh gửi game.

### 1.7. `src/KL3DAuto.Gui/MainForm.cs`
- `Main()`: gắn `Application.SetUnhandledExceptionMode(CatchException)`, `Application.ThreadException`, `AppDomain.CurrentDomain.UnhandledException` (kèm `Flush(true)`), gọi `ErrorLog.Clean()` trước khi mở form.
- Constructor: gọi `UpdateErrorLogPhien()` trước `LoadSettings()` và dòng log đầu tiên.
- `AppendLog`: đẩy dòng phù hợp vào `acc.RecentLog` (tối đa 40), bỏ qua ghi `_txtLog` nếu đã dispose, gọi `ErrorLog.WriteAuto` (bỏ `_logDir`, `_logCleaned`).
- `EnsureUiHelpersLoaded`: hỏi `KL3D_CoreVer()` 1 lần cho mỗi lần gắn game, log `[PID n] Core trong game: ...` hoặc `bản cũ`, đặt `acc.CoreCoLastSeh`.
- `CheckLuaFilesChanged`: khi Lua đổi, gọi `UpdateErrorLogPhien()` 1 lần theo `_lastPhienLuaStamp` để ghi thêm 1 dòng `PHIEN:` mới.
- `SwitchProfile`: reset thêm `IdleLogSince`, `IdleLogSig`, `IdleLogged`, `CoreBanSince`, `CoreBanLogged`.
- `Timer_Tick` và `_glogin.Tick()`: thêm `ErrorLog.ReportException`.
- `ReportError`, `BuildErrorInfo`, `ActiveModules`, `ShouldReportModuleStop`:
  - `NotifyDisconnected(acc, cfg, bool gameConChay)`: báo `MAT_KET_NOI` khi `gameConChay == true` sau đoạn `ManualExitAt` (gỡ PID truyền `false`, 2 chỗ còn lại truyền `true`).
  - `CheckDeathAlarm`: báo `TU_VONG` ngay sau `DeathAlarmed = true`.
  - `CheckIdleReport`: tách biến riêng (`IdleLog*`), gọi ngay trước `CheckIdleAlarm`; các chỗ ngoài `CheckIdleAlarm` gọi `ResetIdleTrack` đều gọi kèm `ResetIdleLogTrack`.
  - `"KẸT LẶP"` trong `HandleIdleAction`: báo `DUNG_IM` trước `RaiseAlarm`.
  - Hiện thành quái quá 3 phút: báo `HIEN_THANH_QUAI` trước `RaiseAlarm`.
  - Nhịp Step: kiểm `LastLuaError` ngay sau `QueryLua` -> `CORE_BAN` sau >= 10 s liên tục; `LUA_ERR`/`SEH_ERR` gọi `ReportError`; `ModuleStatus` khi `SEH_ERR:` cắt tới dấu cách đầu tiên; `StopQBang`/`StopQuestBox` trả `bool` và chỉ báo `MODULE_DUNG` trong nhịp Step (bỏ qua `_XONG`, `_DU_VONG`, `_HET_LUOT`, `"đủ số vòng"`, gom khối Q12 thành 1 báo cáo); hỏi `KL3D_LastSeh()` sau `PopLog` khi `CoreCoLastSeh == true`.
- Game tắt (A3):
  - Đặt `MarkAutoClosed(acc)` ngay trước 4 chỗ Kill/CloseMainWindow (`proc.Kill` thoát mềm, `p.Kill` sau 30 s, `proc.CloseMainWindow` xong ngày, `p.Kill` đứng im) và khi `ExitToServer` do đứng im trả OK.
  - Đoạn gỡ PID: `TakeDying()` đưa vào `_choMaThoat` cùng snapshot `ErrorInfo` và `IsAutoClosed(goneAcc)` trước `goneAcc.Dispose()`.
  - `ProcessPendingGameExits` và `ErrorLog.Flush(false)` mỗi 5 s chạy trong `TickCore` trước chỗ `return` sớm khi `_accounts.Count == 0`.
  - `QueryWindowsEventLog` chạy trên `ThreadPool` sau 5 s (hạn chờ 20 s), duyệt tối đa 2000 mục / 2 phút trong Event Log `"Application"`, kiểm PID hex với `Application Error`.
  - `OnFormClosed`: ghi nốt `_choMaThoat`, đóng handle, rồi `ErrorLog.Flush(true)`.

### 1.8. File build & tài liệu
- `Build_Auto.bat`, `Build_Standalone.bat`: thêm `"%~dp0src\KL3DAuto.Gui\ErrorLog.cs"` vào lệnh `csc` của GUI.
- `src/KL3DAuto.Gui/KL3DAuto.Gui.csproj`: thêm `<Compile Include="ErrorLog.cs" />`.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `## LOG-01 (26/12): ...` ở cuối, ghi rõ chưa build / chưa thử trong game.

## 2. Chỗ lệch spec
- Không phát hiện mâu thuẫn giữa `SUA_LOI/2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md`, brief `.ai/briefs/LOG01a_log_du_thong_tin.md` và mã nguồn hiện có.

## 3. Câu hỏi cho Claude / Lưu ý kiểm thử
- Không có điểm mơ hồ cần dừng.
- Do ràng buộc không chạy lệnh terminal, các file chưa được biên dịch thử bằng `Build_Auto.bat` / `Build_Standalone.bat` và chưa chạy test Lua 5.0.1 — Claude kiểm tra build (T1), biên dịch độc lập `ErrorLog.cs` và bài thử Lua 5.0 (T10) ở bước review.
