# SPEC LOG-01: Gom log lỗi Auto từ nhiều máy, nhiều người dùng

Ngày: 26/12/2026. Mục changelog: LOG-01. Trạng thái: Sandy đã chốt (26/12), đã check chéo, bản 2.
Đọc trên máy công ty: MainForm.cs, KL3DMemory.cs, dllmain.cpp (26/12), log 21, 24, 25, 26/12.

## 1. Hiện trạng

| Việc | Hiện nay | Chỗ trong code |
|---|---|---|
| Ghi log | `AppendLog` ghi ra khung GUI và `logs\Auto_yyyy-MM-dd.log` cạnh exe, UTF-8 | MainForm.cs:2284-2316 |
| Nhiều nhân vật | Chung 1 file, phân biệt bằng `[Tên NV]` | như trên |
| Xoá log | Lúc mở Auto, xoá file cũ hơn 7 ngày | MainForm.cs:2307-2312 |
| Xuất log | `LoiDuLieu.txt` = nội dung khung GUI | MainForm.cs:2318 |
| Lỗi trong Lua | `LUA_ERR:` và `SEH_ERR:` được log | MainForm.cs:5785-5786 |

### Các lỗ hổng

- **L1. Không biết log của ai, bản nào.** Không có tên máy/người, không có mã bản build. `KL3DUI.Version` vẫn là "46o ... (18/12)" dù code đã tới SM-13 (25/12), nên không dùng để nhận bản được.
- **L2. Nút xuất gần như vô dụng.** Khung GUI bị xoá khi quá 12.000 ký tự, trong khi log 25/12 nặng 2,3 MB (20.894 dòng).
- **L3. Game văng thì không biết vì sao.** Log chỉ có "MẤT KẾT NỐI" và "Game đã tắt" (24/12 18:04, 25/12 17:40). Không phân biệt được người dùng tự tắt, mất mạng hay game crash.
- **L4. Auto tự văng thì không có dấu vết.** `Main()` (MainForm.cs:8184) không có `ThreadException` và `UnhandledException`.
- **L5. Lỗi bị nuốt.** Nhịp Step gọi `QueryLua`. Khi game đơ hoặc Core chưa sẵn sàng, hàm trả chuỗi rỗng, lý do nằm trong `LastLuaError` nhưng Step không log (MainForm.cs:5784-5786).
- **L6. Lộ tên đăng nhập.** `GLogin.cs:120` ghi nguyên `p.User`, `GLogin.cs:722` cũng vậy. Mật khẩu thì không thấy trong 4 file log đã đọc.
- **L7. Mất dòng.** Hàng đợi Lua chỉ giữ 30 dòng (`gauto_adapter.lua:2462`), dòng cũ bị bỏ im lặng. Giờ trong log là giờ GUI nhận, không phải giờ xảy ra: 25/12 lúc 17:39:53 có 23 dòng cùng một giây, ngay trước khi mất kết nối 17:40:01.
- **L8. Lỗi chìm trong log thường.** 25/12 chỉ có 3 dòng BÁO ĐỘNG trong 20.894 dòng, còn riêng kiểu "QB doi muc tieu ly do=c" có hơn 2.600 dòng.
- **L9. Log có thể bị commit.** `.gitignore` của repo không chặn `Auto/bin/logs/`.

## 2. Thư mục gom log (đã tạo)

```
Auto\LOG_LOI\
  README.md      hướng dẫn
  .gitignore     chặn log lên GitHub
  NHAN\          thả log mới nhận vào đây
  DA_GOM\<nhan>\<yyyy-MM-dd>\   log đã xử lý
```

## 3. Việc cho agy

### Đợt A: log đủ thông tin

**A1. Dòng đầu phiên.** Mỗi lần mở Auto ghi 1 dòng:
`PHIEN: nhan=<nhãn> ban=<yyyyMMdd-HHmm giờ ghi của exe> exe=<8 ký tự SHA256 của exe> core=<8 ký tự SHA256 Core.dll> lua=<8 ký tự SHA256 gộp file lua> win=<bản Windows> goi=<dev|1file>`.
Core và lua lấy đúng file đang nạp (`ResolveCoreDllPath`, `FindLuaDir`). Qua nửa đêm sang file mới thì ghi lại dòng PHIEN.

- Nhãn `nhan` là mã ngẫu nhiên `MAY-xxxx`, tạo 1 lần, lưu ở `%LOCALAPPDATA%\LinhNXAuto\nhan.txt`. KHÔNG lưu trong `KL3DAuto.ini`: ini được git theo dõi nên các máy sẽ trùng nhãn. Không dùng tên máy Windows vì hay chứa tên thật.
- Core đang nằm trong game có thể khác file trên đĩa (Build_Auto giữ Core cũ khi game đang chạy). Core thêm hàm Lua `KL3D_CoreVer()` trả `__DATE__ " " __TIME__`. GUI hỏi 1 lần sau khi gắn game và ghi log. Core cũ không có hàm thì ghi "bản cũ".

**A2. File lỗi riêng `logs\Loi_yyyy-MM-dd.log`.** Thêm `ReportError(loai, acc, chiTiet)`. Mỗi lỗi ghi: giờ, loại, nhãn, bản, nhân vật, map và toạ độ, `ModuleStatus`, module đang bật, chi tiết, 40 dòng log gần nhất của đúng nhân vật đó (hàng đợi vòng trong bộ nhớ). Loại:

| Loại | Khi nào |
|---|---|
| `GAME_CRASH` | mã thoát `0xCxxxxxxx`, `0xE06D7363` hoặc `0x80000003` |
| `GAME_TAT` | game tắt với mã khác, trừ khi Auto tự đóng (MainForm.cs:5687, 6029, 6245, 7143 và thoát do đứng im bằng `ExitToServer`) hoặc người dùng thoát theo lệnh (`ManualExitAt`) |
| `MAT_KET_NOI` | game còn chạy nhưng rớt server |
| `TU_VONG` | nhân vật chết (chỗ `CheckDeathAlarm`) |
| `DUNG_IM` | đứng im đủ số phút đã đặt, và "KẸT LẶP" |
| `HIEN_THANH_QUAI` | nhân vật hiện thành quái quá 3 phút |
| `LUA_ERR`, `SEH_ERR` | lỗi Step hiện có, và lỗi lấy từ `KL3D_LastSeh()` (A5) |
| `CORE_BAN` | `LastLuaError` khác rỗng ngay sau `QueryLua` của Step, liên tục từ 10 giây (L5) |
| `AUTO_LOI` | ngoại lệ trong GUI, gồm "Lỗi chu kỳ" |
| `MODULE_DUNG` | module tự dừng, xem dưới |

- **MODULE_DUNG** chỉ gọi tại các chỗ `StopQBang`/`StopQuestBox` trong nhịp Step (MainForm.cs:5789-5822), khi ô thật sự vừa bị bỏ tích. Bỏ qua mã xong việc (`_XONG`, `_DU_VONG`, `_HET_LUOT`, "đủ số vòng"). Không so mẫu `*_DUNG_*` trên trạng thái. Không gọi từ `StopActiveModulesForIdle`.
- **Tách PHÁT HIỆN khỏi BÁO ĐỘNG** (MainForm.cs:7017, 7040, 7057): phát hiện thì gọi `ReportError` kể cả khi ô báo động tắt, sau đó mới xét ô tích để `RaiseAlarm`. Không đổi thời điểm, âm thanh, hành động của báo động hiện có. Ô tắt thì chỉ ghi log. Riêng đứng im: bộ đếm để ghi log dùng biến riêng, vì bộ đếm báo động hiện tại bị đặt lại khi ô tắt; dùng chung thì bật ô lên sẽ báo sớm hơn trước.
- `RaiseAlarm` không tự gọi `ReportError`, tránh ghi 2 lần.

Chống tràn: cùng nhân vật + cùng loại + cùng chi tiết (đã bỏ chữ số) trong 5 phút thì chỉ tăng bộ đếm, hết 5 phút ghi `(lặp N lần)` với N là số lần bị gộp thêm. `GAME_CRASH` và `GAME_TAT` không gộp.

**A3. Biết vì sao game tắt.**
1. Khi gỡ tài khoản trong `TickCore` (MainForm.cs:4950), TRƯỚC `goneAcc.Dispose()`: chuyển quyền sở hữu process handle và mapping handle sang danh sách `_choMaThoat`, kèm PID, tên, giờ, 40 dòng log cuối, cờ Auto tự đóng. `Dispose` không đóng lại handle đã chuyển.
2. Mỗi nhịp kiểm `GetExitCodeProcess`, tối đa 30 giây, không chặn GUI. Khác 259 thì phân loại và ghi. Quá hạn thì ghi "tiến trình chưa thoát". (Danh sách game dò theo cửa sổ, nên cửa sổ có thể mất trước khi tiến trình thoát hẳn.) Nếu PID đó được gắn lại thì bỏ mục chờ.
3. `TryAutoAttach` tự `Dispose` khi thấy game chết (KL3DMemory.cs:443): lưu `LastExitCode` và lệnh cuối trước dòng đó.
4. Handle mapping giữ riêng, CHỈ ĐỌC, chỉ map 4 KB đầu, không bao giờ chạm `SECRET_OFFSET`. Core xoá byte đầu sau mỗi lệnh, nên byte đầu khác 0 thì ghi tối đa 300 byte với nhãn "lệnh cuối chưa xong", KHÔNG kết luận là nguyên nhân. Lệnh có `KL3DLogin` thì chỉ ghi "đang đăng nhập" (tên đăng nhập nằm trong đó dạng `string.char`).
5. Đóng mapping handle TRƯỚC process handle, ngay sau khi đọc xong. `IsCoreInjected()` dựa vào mapping còn tồn tại; process handle còn mở thì Windows chưa dùng lại PID, nên đóng đúng thứ tự này sẽ không bao giờ báo sai cho game mới.
6. Sau 5 giây, tìm trong Event Log "Application" trong 2 phút gần nhất, nguồn `Application Error`, `Application Hang`, `Windows Error Reporting`, có `KL3DClient.exe`. Chạy ở luồng nền. Không có thì ghi "Windows không ghi nhận".

**A4. Auto tự văng.** `Main()`: `Application.SetUnhandledExceptionMode(CatchException)`, gắn `Application.ThreadException` và `AppDomain.UnhandledException`, ghi thẳng `AUTO_LOI` kèm stack trace. Phần ghi file phải là hàm static có khoá, không đụng control, vì có thể gọi từ luồng khác.

**A5. Core DLL (theo quy tắc ưu tiên DLL).** `ExecuteSharedLua` (dllmain.cpp) dùng `__except (SehLoc(GetExceptionInformation()))`.
- `SehLoc` chép ra biến tĩnh: mã lỗi, địa chỉ lỗi dạng `module+offset`, tối đa 8 địa chỉ gọi, và với `0xE06D7363` thêm tên kiểu ngoại lệ lấy từ ThrowInfo. Mọi lần đọc bộ nhớ bọc `__try` riêng. Không cấp phát bộ nhớ.
- Địa chỉ gọi: hàm lọc chạy bên trên các khung của bộ phân phối ngoại lệ (ntdll, SEH handler). `CaptureStackBackTrace` gọi tại đó trả các khung này trước, nên chỉ lấy 8 khung thì gần như không còn khung của game. Vì vậy đi theo chuỗi EBP bắt đầu từ `ContextRecord` (x86, cùng kiểu dữ liệu với `CaptureStackBackTrace`), giới hạn trong vùng stack của luồng. Lỗi tràn stack thì bỏ phần này.
- Giữ tiền tố `SEH_ERR:`. Ví dụ `SEH_ERR:0xC0000005@KL3DClient.exe+0x1234 goi=...`.
- Lệnh gửi với `wParam=0` không trả kết quả, nên thêm hàm Lua `KL3D_LastSeh()` trả lỗi gần nhất rồi xoá. GUI hỏi cùng nhịp `PopLog`.
- KHÔNG gắn `SetUnhandledExceptionFilter` hay vectored handler vào game: đụng cách game xử lý lỗi, dễ dính anti-cheat (quy tắc 3). Thông tin crash lấy từ ngoài ở A3 vì lúc đó game đã chết, DLL không còn chạy.

**A6. Hàng đợi Lua.** `GAutoAdapter.Log`: 30 lên 100 dòng, đếm số dòng bị bỏ, `PopLog` chèn `(mất N dòng log)`. Vùng trả kết quả của Core khoảng 32 KB, nên mỗi lần `PopLog` lấy tối đa 30.000 byte, phần còn lại để lần sau. Lua 5.0: dùng `table.getn`, `string.len`.

**A7. Che thông tin.** Hàm `MaskUser`: tên từ 6 ký tự giữ 2 ký tự đầu và 1 ký tự cuối (`sa***z`), ngắn hơn thì thành `***`. Che ngay trong `Say()` (GLogin.cs:497) và mọi lời gọi `_log` của form L-Login, gồm cả tên profile trùng tên đăng nhập (GLogin.cs:903 lấy tên đăng nhập làm tên profile khi để trống). Lúc xoá hoặc sửa profile phải che cả tên của profile vừa xoá và tên cũ.

**A8. Dọn log.** Giữ 7 ngày, tổng `logs\` tối đa 200 MB, xoá file cũ nhất trước. Áp cho cả `Auto_*` và `Loi_*`. Không bao giờ xoá file của hôm nay.

### Đợt B: đóng gói và gom

**B1. Menu Help > "Đóng gói log gửi lỗi..."**, thay mục `LoiDuLieu.txt`. Hộp thoại: tên người gửi (nhớ lại), số ngày (mặc định 3), ô mô tả lỗi. Kết quả: `LOG_<nhãn>_<yyyyMMdd-HHmmss>.zip` ở Desktop, rồi mở Explorer chọn sẵn file.
- Bên trong: `Auto_*.log`, `Loi_*.log`, `THONG_TIN.txt` (nội dung dòng PHIEN, mô tả, danh sách nhân vật, module đang bật).
- CHỈ lấy theo danh sách trên. Không lấy `KL3DAuto.accounts`, `update_config.ini`, `KL3DAuto.ini`.
- Trước khi nén, thay mọi tên đăng nhập có trong LoginProfiles, tên tài khoản Windows và `C:\Users\<tên>` bằng bản che, để log cũ cũng sạch.
- Profile đã xoá thì không còn trong danh sách, nên lấy thêm tên đăng nhập theo 2 mẫu câu trong log cũ: `Bắt đầu đăng nhập <...>` và `thêm profile "..." (<...>)`.
- Tên người gửi và nhãn máy lưu trong `%LOCALAPPDATA%\LinhNXAuto`, không lưu trong ini.
- Tên người gửi bỏ dấu, chỉ giữ `A-Z a-z 0-9 - _`, tối đa 20 ký tự.
- Dùng `ZipArchive`, không dùng `ZipFile`, không dùng cú pháp C# 6 (csc của Framework 4 chỉ hiểu C# 5). Thêm `/r:System.IO.Compression.dll` vào cả `Build_Auto.bat` và `Build_Standalone.bat`. File log đang ghi thì mở với `FileShare.ReadWrite`.

**B2. `tools\Gom_Log.ps1`** (chạy trên máy Sandy): đọc `LOG_LOI\NHAN\`, giải nén vào `DA_GOM\<nhãn>\<ngày>\`, tạo `LOG_LOI\TONG_HOP.md` gồm bảng lỗi gộp theo loại + chi tiết đã bỏ số: số lần, số máy, bản build, lần cuối, file:dòng.
- Zip từ người khác là dữ liệu không tin cậy: chỉ giải `.log` và `.txt`, từ chối đường dẫn có `..` hoặc tuyệt đối, tối đa 200 MB mỗi zip.
- Trùng tên thì thêm số, không ghi đè. File `.log` lẻ cũng nhận.

**B3. `.gitignore` gốc:** thêm `Auto/bin/logs/`, `Release/logs/` và `Release.7z`. Nếu log đã được git theo dõi thì báo Sandy, không tự `git rm`.

## 4. Kiểm thử sau khi agy code xong

Claude review rồi kiểm:

| # | Kiểm | Đạt khi |
|---|---|---|
| T1 | Tắt hết game và Auto, rồi chạy Build_Auto.bat và Build_Standalone.bat | không lỗi, cả 3 file mới ra |
| T2 | Mở Auto 2 lần | có 2 dòng PHIEN, cùng nhãn |
| T3 | Đóng game bằng nút X | `GAME_TAT`, không phải `GAME_CRASH` |
| T4 | Kết thúc game bằng Task Manager | ghi mã thoát, Auto không treo |
| T5 | Giả lập `LUA_ERR` lặp 100 lần | 1 bản ghi + `(lặp N lần)` |
| T6 | Ném thử ngoại lệ trong GUI (bản test) | có stack trace trong `Loi_` |
| T7 | Đóng gói, tìm tên đăng nhập, mật khẩu, tên Windows trong zip | 0 kết quả |
| T8 | Gom 2 zip từ 2 nhãn, chạy 2 lần | không ghi đè, bảng đúng số |
| T9 | Zip có đường dẫn `..\` và zip hỏng | bị từ chối, script chạy tiếp |
| T10 | Lua 5.0: nạp gauto_adapter.lua, đẩy 150 dòng | giữ 100, báo mất 50 |
| T11 | Chạy 30 phút với 2 nhân vật (Sandy thử trong game) | Auto không chậm hơn, không lỗi mới |
| T12 | Tắt hết ô báo động, để nhân vật đứng im | có `DUNG_IM` trong `Loi_`, không kêu, không thoát game |
| T13 | Tắt rồi mở lại game ngay, 5 lần | Core tiêm đủ 5 lần, không rò handle |
| T14 | Core bản test ném ngoại lệ C++ và lỗi truy cập | có module+offset và danh sách gọi, game không văng |

T3, T4, T11, T12, T13, T14 cần game thật.

## 5. Sandy đã chốt (26/12)

1. Log để ở `Auto\LOG_LOI`, không lên GitHub.
2. Người dùng bấm nút tạo zip rồi tự gửi qua Zalo. Auto không tự động gửi.
3. Che tên đăng nhập, giữ tên nhân vật.
4. Giữ log trên máy người dùng 7 ngày.
5. Làm luôn phần tìm lý do game văng (A3, A5) trong đợt đầu.
