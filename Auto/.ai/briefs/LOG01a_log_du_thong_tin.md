# Brief LOG-01 Đợt A: log đủ thông tin

Đây là công cụ hỗ trợ cho game MMORPG của chính chủ dự án.
Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md` mục 1, 3 (Đợt A). Brief này là chi tiết của spec. Hai bên khác nhau hoặc không khớp code thì DỪNG phần đó và ghi vào báo cáo mục "CÂU HỎI CHO CLAUDE", không tự chế.

Thư mục đang mở là BẢN SAO LÀM VIỆC. Sửa thẳng tại đây. KHÔNG đụng `D:\DevV2`. Không chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit.

Chỉ làm Đợt A. KHÔNG làm B1, B2, B3.

## Ràng buộc chung
- C# 5, .NET Framework 4 (csc v4.0.30319): KHÔNG dùng `?.`, `$"..."`, `nameof`, `=>` cho thân hàm, `out var`, khởi tạo auto-property, `await`.
- Giữ BOM và CRLF của từng file (MainForm.cs, AccountContext.cs, KL3DMemory.cs, dllmain.cpp có BOM; GLogin.cs, gauto_adapter.lua không BOM). KHÔNG định dạng lại dòng không liên quan.
- Lua 5.0.1: theo quy tắc 4 của CLAUDE.md.
- Lỗi khi ghi log không bao giờ được làm hỏng Auto: bọc try/catch.
- Không đổi hành vi hiện có của Auto ngoài những gì ghi dưới đây.

## File
- Mới: `src/KL3DAuto.Gui/ErrorLog.cs`
- Sửa: `src/KL3DAuto.Gui/MainForm.cs`, `AccountContext.cs`, `GLogin.cs`, `src/KL3DAuto.Bridge/KL3DMemory.cs`, `src/KL3DAuto.Core/dllmain.cpp`, `lua/gauto_adapter.lua`, `Build_Auto.bat`, `Build_Standalone.bat` (thêm ErrorLog.cs vào lệnh csc của GUI), `KL3DAuto.Gui.csproj` (thêm Compile), `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (thêm mục `## LOG-01 (26/12): ...` ở cuối, ghi "chưa thử trong game")
- Báo cáo: `.ai/briefs/LOG01a_bao_cao.md` (sửa gì, dòng nào, chỗ lệch spec, câu hỏi)

`KL3DMemory.cs` dùng chung với `Bridge.exe` (không có ErrorLog.cs), nên KHÔNG được gọi ErrorLog từ đó.

## 1. ErrorLog.cs
Toàn bộ là lớp static, KHÔNG đụng control, dùng 1 khoá chung. Phải biên dịch được riêng (chỉ phụ thuộc System.*, để viết bài thử), nên không tham chiếu MainForm, AccountContext, KL3DMemory.

`internal static class LogMask`
- `string MaskUser(string u)`: null/rỗng trả ""; dài >= 6 trả `u[0..1] + "***" + ký tự cuối`; ngắn hơn trả `***`.
- `string MaskNames(string text, IEnumerable<string> names)`: thay từng tên bằng bản che, không phân biệt hoa thường, chỉ khi ký tự liền trước và liền sau KHÔNG phải chữ/số/`_` (tên "an" không được phá chữ "bạn"). Tên dài thay trước. Bỏ qua tên rỗng.
- `string MaskWindowsPath(string text)`: `X:\Users\<tên>` và `X:/Users/<tên>` thành `X:\Users\***` (không phân biệt hoa thường; tên có thể có dấu cách, dừng ở `\`, `/`, `"`, xuống dòng).

`internal sealed class ErrorInfo`: `Loai, NhanVat, Map, ToaDo, TrangThai, Module, ChiTiet` (string), `List<string> LogGanNhat`, `bool KhongGop`.

`internal static class ErrorLog`
- `string LogDir` (đặt được; mặc định `<BaseDirectory>\logs`), `Func<DateTime> Clock` (mặc định `DateTime.Now`, để thử).
- `string NhanMay()`: đọc `%LOCALAPPDATA%\LinhNXAuto\nhan.txt`; hợp lệ khi khớp `^[A-Za-z0-9_-]{1,20}$`; không có/không hợp lệ thì tạo `MAY-` + 4 ký tự hex từ RNGCryptoServiceProvider rồi lưu. Ghi file lỗi thì vẫn dùng mã đó cho phiên này. Có biến `NhanFile` đặt được để thử.
- `string Sha8(string path)`: 8 ký tự hex thường đầu của SHA256, mở FileShare.ReadWrite; lỗi trả `?`. `string Sha8LuaDir(string dir)`: mọi `*.lua` (đệ quy) xếp theo đường dẫn tương đối chữ thường, so sánh Ordinal; băm gộp (đường dẫn tương đối + nội dung).
- `void SetPhien(string exePath, string corePath, string luaDir, string goi)`: dựng và nhớ dòng `PHIEN: nhan=... ban=yyyyMMdd-HHmm exe=... core=... lua=... win=... goi=...`. `win`: lấy ProductName + CurrentBuild từ registry `HKLM\SOFTWARE\Microsoft\Windows NT\CurrentVersion` (ghi thêm build vì Windows 11 vẫn trả "Windows 10"); lỗi thì `Environment.OSVersion.Version`. Có thuộc tính `PhienLine`.
- `void WriteAuto(string line)`: ghi thêm vào `Auto_yyyy-MM-dd.log` (UTF-8). Dòng đầu tiên của phiên và lần đầu ghi sang file ngày mới: ghi `yyyy-MM-dd HH:mm:ss: ` + PhienLine trước. Chưa có PhienLine thì bỏ qua phần đó, ghi ngay khi có.
- `void Report(ErrorInfo e)`: ghi vào `Loi_yyyy-MM-dd.log` theo ĐÚNG mẫu dưới (script Đợt B sẽ đọc):
```
=== LOI 2026-12-26 16:00:00 | LUA_ERR | nhan=MAY-1a2b | ban=20261226-1339 | exe=xxxxxxxx | core=xxxxxxxx | lua=xxxxxxxx
nv=<tên>
map=<map> (<x>,<y>)
trangthai=<ModuleStatus>
module=<danh sách, cách nhau dấu phẩy>
chitiet=<1 dòng, xuống dòng đổi thành " / ">
--- log gan nhat
  <dòng log>
=== HET
```
  Bản ghi lặp: `=== LAP 2026-12-26 16:05:00 | LUA_ERR | nhan=... | nv=<tên> | chitiet=<...> | (lặp 99 lần)`
  Trong `nv`, `chitiet` của dòng LAP thay `|` bằng `/`. Chi tiết tối đa 2000 ký tự (riêng AUTO_LOI 6000, giữ xuống dòng của stack trace bằng " / "). Mọi nội dung qua `MaskWindowsPath`.
  Chống tràn: khoá = loại + nhân vật + chi tiết đã bỏ chữ số. Lần đầu ghi ngay. Trong 5 phút tính từ lần ghi đầu thì chỉ đếm. `N` là số lần bị gộp THÊM (100 lần gọi: 1 bản ghi + "lặp 99 lần"). `KhongGop = true` thì luôn ghi.
- `void Flush(bool all)`: ghi các dòng LAP đã hết 5 phút (all = true: ghi hết, dùng khi đóng Auto) và xoá khoá hết hạn. GUI gọi mỗi khoảng 5 giây.
- `void ReportException(string noi, Exception ex)`: `AUTO_LOI`, chi tiết = nơi + `ex.ToString()`, kèm 40 dòng log chung gần nhất. Gọi được từ mọi luồng. Có gộp.
- Giữ 40 dòng log chung gần nhất (nạp từ `WriteAuto`).
- `void Clean()`: gọi 1 lần lúc mở. Xoá `Auto_*.log`, `Loi_*.log` có giờ ghi cũ hơn 7 ngày; rồi nếu tổng 2 loại > 200 MB thì xoá cũ nhất trước tới khi đủ. KHÔNG BAO GIỜ xoá file mang ngày hôm nay. 1 file xoá lỗi thì đi tiếp file khác.

## 2. MainForm.cs
- `Main()`: đầu hàm, sau `EnsureExtracted`: `Application.SetUnhandledExceptionMode(UnhandledExceptionMode.CatchException)`, gắn `Application.ThreadException` (ReportException, không hiện hộp thoại, Auto chạy tiếp) và `AppDomain.CurrentDomain.UnhandledException` (ReportException + Flush(true)). `Clean()` gọi trước khi mở form.
- `WriteLogFile` gọi `ErrorLog.WriteAuto`; bỏ phần dọn cũ và `_logDir`, `_logCleaned`. `SetPhien` gọi sớm trong constructor, khi `FindLuaDir()` dùng được, trước dòng log đầu tiên. `goi` = `1file` nếu `IsPackagedRuntime()`, ngược lại `dev`. Khi `CheckLuaFilesChanged` phát hiện Lua đổi thì `SetPhien` lại và ghi thêm 1 dòng PHIEN mới vào log (1 lần cho mỗi lần đổi, không phải mỗi nhân vật).
- `AppendLog`: với mỗi `acc` trong `_accounts`, nếu dòng chứa `[<CharName>]`, `[<ProfileCharName>]` (bỏ qua tên rỗng hoặc bắt đầu bằng "("), `PID <Pid>]`, `PID <Pid>)` hoặc `PID=<Pid>)` thì đẩy dòng vào `acc.RecentLog` (Queue, giữ 40).
- `ReportError(string loai, AccountContext acc, AccountRuntimeConfig cfg, string chiTiet)`: dựng ErrorInfo từ acc (tên qua `AlarmCharName`, map = tên hoặc `map <id>`) và `ActiveModules(cfg)` (tên các cờ trong `AnyModuleOn` đang bật). acc = null được phép.
- Phát hiện (gọi ReportError; giữ NGUYÊN điều kiện, thời điểm, âm thanh, hành động của RaiseAlarm; RaiseAlarm KHÔNG tự gọi ReportError):
  - `NotifyDisconnected`: thêm tham số `bool gameConChay`. Sau đoạn bỏ qua `ManualExitAt`, nếu `gameConChay` thì `MAT_KET_NOI`; rồi mới tới điều kiện ô tích cũ. Chỗ gọi trong đoạn gỡ PID của TickCore truyền false; các chỗ khác true.
  - `CheckDeathAlarm`: ngay sau `DeathAlarmed = true`: `TU_VONG`.
  - `CheckIdleAlarm`: GIỮ NGUYÊN hàm. Thêm hàm riêng `CheckIdleReport` gọi ngay trước nó, cùng điều kiện nhưng KHÔNG xét `AlarmOn`/`AlarmIdle`, dùng biến RIÊNG trong AccountContext (`IdleLogSince`, `IdleLogSig`, `IdleLogged`), cùng số phút, chỉ gọi `ReportError("DUNG_IM", ...)` 1 lần mỗi đợt đứng im. Không RaiseAlarm, không HandleIdleAction. Những chỗ khác đang gọi `ResetIdleTrack` thì reset cả bộ biến riêng, TRỪ các lần gọi bên trong `CheckIdleAlarm`.
  - "KẸT LẶP": `DUNG_IM` ngay trước RaiseAlarm đó.
  - Hiện thành quái quá 3 phút: `HIEN_THANH_QUAI` ngay trước RaiseAlarm đó.
- Nhịp Step (chỗ gọi `KL3DAuto.Step`): ngay sau `QueryLua` đó, trước mọi lệnh khác, chép `LastLuaError`. Khác rỗng: ghi mốc `acc.CoreBanSince` (nếu chưa có); liên tục >= 10 giây thì `CORE_BAN` 1 lần cho mỗi đợt. Rỗng: xoá mốc. `LUA_ERR:`/`SEH_ERR:`: thêm ReportError, giữ dòng AppendLog cũ. ModuleStatus khi `SEH_ERR:` chỉ lấy tới dấu cách đầu tiên.
- `MODULE_DUNG`: `StopQBang`, `StopQuestBox` trả về bool (true khi ô thật sự vừa bị bỏ tích). CHỈ các lời gọi trong đoạn nhịp Step (từ `QB_DUNG` tới hết khối `Q12_DUNG`/`Q12_DU_VONG`) mới ReportError khi trả true, chi tiết `<nhãn>: <st>`, module lấy từ `cfg` của nhịp đó. Bỏ qua khi mã chứa `_XONG`, `_DU_VONG`, `_HET_LUOT` hoặc lý do là "đủ số vòng". Khối Q12 dừng 3 ô thì chỉ 1 báo cáo. Không thêm vào `StopActiveModulesForIdle`.
- `KL3D_LastSeh`: ngay sau lời gọi `PopLog` trong nhịp Step, chỉ khi `acc.CoreCoLastSeh`: `if KL3D_LastSeh then __KL3D_OUT = KL3D_LastSeh() end`; khác rỗng thì AppendLog và `SEH_ERR`. Core chỉ lưu vào chỗ này lỗi của lệnh `wParam = 0`, nên không trùng.
- `KL3D_CoreVer`: trong `EnsureUiHelpersLoaded`, sau khi nạp xong, hỏi 1 lần cho mỗi lần gắn game (cờ `CoreVerAsked`, KHÔNG xoá khi ResetLuaState): log `[PID n] Core trong game: <chuỗi>` hoặc `bản cũ`. Có hàm thì `CoreCoLastSeh = true`.
- "Lỗi chu kỳ" và "L-Login lỗi": giữ AppendLog, thêm `ErrorLog.ReportException`.
- `OnFormClosed`: ghi nốt các mục `_choMaThoat` còn lại với thông tin đang có, đóng handle, rồi `Flush(true)`. TickCore gọi `Flush(false)` khoảng mỗi 5 giây, kể cả khi `_accounts` rỗng (hàm có `return` sớm khi rỗng, nên đặt trước chỗ đó).

### Game tắt (A3)
- `AccountContext.AutoClosedAt` (int TickCount, 0 = không): đặt ngay TRƯỚC khi đóng ở 4 chỗ (`proc.Kill` thoát mềm, `p.Kill` sau 30 s, `CloseMainWindow` xong ngày, `p.Kill` khi đứng im) và khi `ExitToServer` do đứng im trả OK. Auto tự đóng = `AutoClosedAt` hoặc `ManualExitAt` trong 180 giây gần nhất (so bằng uint unchecked như code hiện có, TickCount = 0 thì dùng 1).
- Đoạn gỡ PID: SAU `NotifyDisconnected`, TRƯỚC `goneAcc.Dispose()`: `goneAcc.Mem.TakeDying()` đưa vào `_choMaThoat` cùng ErrorInfo chụp sẵn (tên, map, trạng thái, module, 40 dòng log) và cờ tự đóng.
- Mỗi nhịp TickCore (trước chỗ `return` sớm, sau đoạn gỡ PID) xử lý `_choMaThoat`:
  1. Có mã thoát (từ handle hoặc `LastExitCode`): đọc lệnh cuối, đóng mapping rồi process handle NGAY. Đặt giờ tra Event Log = lúc đó + 5 giây.
  2. Quá 30 giây chưa thoát: đóng handle, ghi chi tiết "tiến trình chưa thoát", loại `GAME_TAT`, không tra Event Log.
  3. PID đó xuất hiện lại trong `pids` và tiến trình CHƯA thoát: đóng handle, bỏ mục, AppendLog 1 dòng.
  4. Tới giờ thì tra Event Log ở ThreadPool, kết quả đọc lại ở nhịp sau (không đụng control từ luồng nền; chờ tối đa 20 giây rồi ghi "không đọc được"). Có kết quả thì ghi 1 bản ghi DUY NHẤT.
- Phân loại: `(code & 0xF0000000) == 0xC0000000`, `0xE06D7363`, `0x80000003` là `GAME_CRASH`, còn lại `GAME_TAT`. `GAME_TAT` mà Auto tự đóng/thoát theo lệnh thì chỉ AppendLog, không vào Loi_. `GAME_CRASH` luôn ghi, thêm chữ "(Auto đang tự đóng)" nếu có. `KhongGop = true`.
- Chi tiết: `mã thoát 0x........; Windows: ...; lệnh cuối chưa xong: ...` (phần lệnh cuối chỉ có khi byte đầu khác 0; không kết luận nguyên nhân). Đồng thời AppendLog 1 dòng ngắn.
- Event Log: `System.Diagnostics.EventLog("Application")`, duyệt từ cuối, dừng khi cũ hơn 2 phút trước giờ game tắt hoặc đã duyệt 2000 mục. Nguồn `Application Error`, `Application Hang`, `Windows Error Reporting`, thông điệp hoặc ReplacementStrings có `KL3DClient.exe`. `Application Error` thì lấy từ ReplacementStrings: [3] module lỗi, [6] mã, [7] offset, [8] PID dạng hex; có PID mà khác thì bỏ mục đó. Loại khác lấy 300 ký tự đầu. Không có thì "Windows không ghi nhận".

## 3. KL3DMemory.cs
- `public sealed class DyingProcess : IDisposable`: `Pid`, `uint? ExitCode`, `string LastCommand`, `bool TryGetExitCode(out uint code)`, `string ReadLastCommand()`, `void Dispose()` đóng mapping TRƯỚC process handle, gọi nhiều lần được.
- `DyingProcess TakeDying()`: chuyển `_processHandle` và handle mapping chỉ đọc sang đối tượng mới, đặt 2 trường về Zero để `Dispose` không đóng lại. Kèm `LastExitCode`, `LastPendingCmd` nếu có. Luôn trả đối tượng khác null.
- Handle mapping chỉ đọc `_hMapRead`: mở bằng `OpenFileMapping(FILE_MAP_READ = 4)` trong `IsCoreInjected()` khi mapping tồn tại và chưa có. `IsCoreInjected` có thể gọi từ 2 luồng: dùng khoá riêng hoặc `Interlocked.CompareExchange`, không rò handle. `Dispose` đóng nó.
- `ReadLastCommand`: `MapViewOfFile(FILE_MAP_READ, 0, 0, 4096)`, byte đầu = 0 thì trả "". Nếu 4096 byte đó (tới byte 0) có `KL3DLogin` thì trả "đang đăng nhập". Ngược lại tối đa 300 byte, giải mã bằng `LuaEncoding` của KL3DMemory (chuyển sang đối tượng mới), ký tự điều khiển đổi thành dấu cách. Luôn UnmapViewOfFile. TUYỆT ĐỐI không map hay đọc quá 4096 byte.
- `TryAutoAttach`: khi tiến trình đã chết, TRƯỚC `Dispose()` lưu `LastExitCode` (nếu GetExitCodeProcess thành công và khác 259) và `LastPendingCmd`. Gắn được tiến trình mới thì xoá 2 giá trị này.
- `ReadLastCommand` và nhánh lưu trước Dispose dùng chung 1 hàm, không chép code.

## 4. dllmain.cpp
- `SehLoc(EXCEPTION_POINTERS*)` trả `EXCEPTION_EXECUTE_HANDLER`, ghi vào biến tĩnh `static char g_sehText[1024]`. KHÔNG new/malloc/std::string. Dùng `sprintf_s`/`strcat_s` vào bộ đệm tĩnh (với `_TRUNCATE` hoặc kiểm chỗ trống trước: `sprintf_s` tràn sẽ gọi invalid parameter handler và làm chết game, nên dùng `_snprintf_s(..., _TRUNCATE, ...)`).
- Dạng: `0xC0000005@KL3DClient.exe+0x1234` rồi (nếu có) ` kieu=.?AVxxx@@` rồi ` goi=mod+0x..<mod+0x..`. Với lỗi truy cập (0xC0000005, >= 2 tham số) thêm ` doc|ghi 0x<địa chỉ>` sau địa chỉ lỗi.
- module+offset: `VirtualQuery` lấy `AllocationBase` (chỉ khi `Type == MEM_IMAGE`), `GetModuleFileNameA`, chỉ giữ tên file. Không ra module thì in địa chỉ thô.
- Danh sách gọi: đi chuỗi EBP từ `ContextRecord->Ebp` (KHÔNG dùng CaptureStackBackTrace, lý do trong spec A5), tối đa 8, trong `[StackLimit, StackBase)` của `NT_TIB` (đọc qua `__readfsdword(4)`, `__readfsdword(8)`), EBP phải chia hết cho 4 và tăng dần. Bỏ phần này khi mã là `EXCEPTION_STACK_OVERFLOW`.
- `0xE06D7363` (NumberParameters >= 3): `ExceptionInformation[2]` = ThrowInfo; `+0xC` = CatchableTypeArray*; `[+4]` = CatchableType* đầu; `+4` = TypeDescriptor*; `+8` = tên. Chép tối đa 80 ký tự in được. Với mã này địa chỉ lỗi nằm trong KERNELBASE, là bình thường.
- Mỗi lần đọc bộ nhớ ngoài: hàm nhỏ riêng có `__try/__except(EXCEPTION_EXECUTE_HANDLER)`. Có thể dùng lại `SafeReadDword` nếu nó đúng như vậy.
- `ExecuteSharedLua`: `__except (SehLoc(GetExceptionInformation()))`. `wParam == 1`: ghi `SEH_ERR:` + g_sehText vào vùng kết quả như cũ. `wParam == 0`: chép sang `g_sehLast`. Phần xoá buffer và WipeSecret giữ nguyên.
- `KL3D_LastSeh()`: trả `g_sehLast` rồi xoá (rỗng trả ""). `KL3D_CoreVer()`: trả `__DATE__ " " __TIME__`. Đăng ký cả 2 trong `RegisterTripperFunctions`.
- KHÔNG gắn SetUnhandledExceptionFilter hay vectored handler. Các `__except` khác giữ nguyên.

## 5. gauto_adapter.lua (A6)
- `Log`: giữ 100 dòng, mỗi dòng bỏ thì `GAutoAdapter.LogLost` tăng 1 (khởi tạo `or 0`).
- `PopLog`: có `LogLost > 0` thì chèn dòng đầu `(mất N dòng log)` rồi đặt lại 0. Lấy từ đầu hàng tới khi tổng `string.len` + xuống dòng vượt 30000 thì dừng, phần còn lại để lần sau; luôn lấy ít nhất 1 dòng. Hàng rỗng trả nil như cũ. Kết quả vẫn đặt vào `__KL3D_OUT`.

## 6. GLogin.cs (A7)
- `Say()`: `LogMask.MaskNames` với `User` của mọi profile trong Profiles và của mọi `_runs` (profile sửa/xoá có thể không còn trong danh sách).
- 3 chỗ `_log` của form (thêm, sửa, xoá) đi qua 1 hàm chung `LogMasked(string s, params string[] them)`: che theo mọi profile + tên truyền thêm. Sửa: truyền cả User cũ và mới. Xoá: truyền User vừa xoá.
- Không che trong MessageBox, danh sách trên màn hình, hay lệnh gửi vào game.
