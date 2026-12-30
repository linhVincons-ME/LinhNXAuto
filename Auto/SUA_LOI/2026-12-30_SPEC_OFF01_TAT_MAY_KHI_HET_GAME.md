# SPEC OFF-01 (30/12/2026): Tắt máy khi thoát hết game, chờ L-Login và ép đóng phần mềm

Mục changelog: `OFF-01`. Nền: `origin/main` a6c0e9a (đã có SEQ-01).
Sandy chốt 30/12: "Sửa, có ép đóng phần mềm" (chờ đăng nhập lại xong mới tính hết game; máy chắc chắn tắt, file chưa lưu ở phần mềm khác sẽ mất).

Không đi qua Core.dll (quy tắc 1): tắt máy là việc của Windows, xảy ra khi không còn game nào để tiêm; game không có hàm cho việc này.

## 0. AN TOÀN (bắt buộc)
- KHÔNG AI được chạy lệnh tắt / khởi động lại / ngủ máy thật: không gõ `shutdown`, không gọi `ExitWindowsEx`, `Restart-Computer`, `Stop-Computer`, không chạy thử "xem có đúng không". Máy đang chạy game thật.
- KHÔNG mở KL3DAuto.Gui.exe, không đụng tiến trình KL3DClient / KL3DAuto đang chạy.
- Lệnh tắt máy thật chỉ được gán trong hàm dựng chạy thật của MainForm. Hàm dựng dùng cho test (`MainForm(string testSettingsPath)`) và đối tượng tạo bằng `GetUninitializedObject` phải để hàm này là `null`; `null` thì chỉ ghi log, không làm gì.
- Test chỉ dùng hàm giả tăng biến đếm.

## 1. Lỗi đang có
`MainForm.cs` `TickCore`: `_accounts` rỗng một nhịp là đếm 60 giây rồi tắt.
1. L-Login đang chờ đăng nhập lại (30 giây) thì máy vẫn tắt.
2. Game mở lại trong lúc đếm thì vẫn tắt.
3. Game còn chạy nhưng chưa gắn được (không có trong `_accounts`) bị coi là hết game.
4. `shutdown /s /t 0` không có `/f`: phần mềm khác hỏi lưu file thì máy không tắt.
5. Bảng đếm có Owner là cửa sổ Auto: Auto thu nhỏ thì bảng bị ẩn theo.
6. `SaveSettings` lỗi thì bỏ luôn lệnh tắt.

## 2. Lớp quyết định: file mới `src/KL3DAuto.Gui/ShutdownGuard.cs`
Lớp thuần `internal sealed class ShutdownGuard`: không WinForms, không Process, không đọc đồng hồ. Mã C# 5 (csc 4.0.30319: không `$""`, `?.`, `nameof`, `=>` cho thành viên).

```
internal enum ShutdownAction { None, StartCountdown, CancelCountdown, RunShutdown }
const long EMPTY_NEED_MS = 20000; const long MAX_GAP_MS = 5000; const int COUNTDOWN_SEC = 60;
bool HadGame, Counting, BySchedule; int Left;   // chỉ đọc từ ngoài
ShutdownAction Tick(long nowMs, bool armed, bool gameAlive, bool exitPending, bool loginPending);
ShutdownAction CountdownSecond(bool gameAlive, bool loginPending);
bool StartSchedule();
void UserCancel();
void ResetEmpty();
```
- `Tick` (mỗi nhịp TickCore):
  - `gameAlive` → `HadGame = true` (kể cả khi đang đếm hoặc chưa tích).
  - Đang đếm → `None`.
  - "Trống" = `armed && HadGame && !gameAlive && !exitPending && !loginPending`. Không trống → xoá mốc trống, `None`.
  - Trống: nhịp đầu đặt mốc = `nowMs`. Hai nhịp cách nhau quá `MAX_GAP_MS` (Auto treo, máy ngủ) hoặc đồng hồ lùi → đặt lại mốc. Đủ `EMPTY_NEED_MS` từ mốc → `HadGame = false`, `Counting = true`, `BySchedule = false`, `Left = 60`, xoá mốc, trả `StartCountdown`.
  - Mốc trống chỉ tính từ lúc đã tích (bỏ tích là xoá mốc).
- `HadGame` chỉ xoá khi bắt đầu đếm vì hết game. Không xoá khi danh sách rỗng, không xoá khi đếm theo hẹn giờ.
- `CountdownSecond` (mỗi giây khi bảng hiện): không đếm → `None`. Đếm vì hết game mà `gameAlive || loginPending` → `Counting = false`, `HadGame = true`, `CancelCountdown` (xét TRƯỚC khi trừ, kể cả giây cuối). Ngược lại `Left--`; `Left <= 0` → `Counting = false`, `RunShutdown`; còn lại `None`. Đếm theo hẹn giờ bỏ qua `gameAlive`, `loginPending`.
- `StartSchedule`: chưa đếm → `Counting = true`, `BySchedule = true`, `Left = 60`, trả `true` (cần mở bảng). Đang đếm vì hết game → chuyển thành `BySchedule = true`, GIỮ `Left`, trả `false` (dùng bảng đang mở, không tự huỷ nữa). Đang đếm theo hẹn giờ → `false`.
- `UserCancel`: `Counting = false`, `BySchedule = false`, xoá mốc.
- `ResetEmpty`: chỉ xoá mốc trống.

## 3. `GLogin.cs`: thêm `public bool HasPendingLogin()`
Duyệt `_runs.Values`, trả `true` nếu có run:
- `Phase` là `WaitGame` hoặc `Login`; hoặc
- `Phase == Playing && Profile != null && Profile.AutoRelog && Relogs < RELOG_MAX` (game vừa mất, đang chờ 30 giây; tính cả trước khi `TickPlaying` kịp đặt `LostSince`).

Còn lại (`Idle`, `Stopped`, Playing không bật AutoRelog, Playing đã hết lần thử) → `false`. Không quét tiến trình trong hàm này. Không đổi hành vi nào khác của L-Login.

## 4. `MainForm.cs`
- Bỏ `_hadGame`. Thêm `_shutdownGuard`, một `Stopwatch` làm đồng hồ, `internal Action _runShutdownCommand` (mục 0), `_shutdownForm`, bộ hẹn 1 giây của bảng.
- `TickCore`: dùng lại `pids` đã quét ở đầu hàm (`gameAlive = pids.Length > 0`), KHÔNG quét thêm. Bọc `EnumerateGameProcessIds` ở đầu hàm: lỗi thì `ResetEmpty()` rồi ném lại (lỗi = coi như còn game).
- Chỗ cũ `:6016-6027`:
  - Tới giờ hẹn: như cũ (xoá `_shutdownAt`, trả chữ nút) rồi `if (StartSchedule()) mở bảng; else cập nhật chữ trên bảng`.
  - Sau đó gọi `Tick(..., armed: ô đã tích, gameAlive, _choMaThoat.Count > 0, _glogin != null && _glogin.HasPendingLogin())`; `StartCountdown` → mở bảng. Phải chạy sau `_glogin.Tick()` và `ProcessPendingGameExits`, trước `return` của nhánh `_accounts.Count == 0`.
- Bảng đếm (viết lại `ShutdownCountdown`):
  - Mở bằng `Show()` KHÔNG owner, `TopMost`, giữa màn hình, có trên taskbar. Chỉ một bảng tại một thời điểm.
  - Nội dung: lý do ("Đã thoát hết game." / "Tới giờ hẹn tắt máy."), "Máy sẽ tắt sau N giây.", và "Phần mềm khác sẽ bị đóng, file chưa lưu sẽ mất." Đủ chỗ, không cắt chữ. Nút "Huỷ tắt máy".
  - KHÔNG bỏ tích khi mở bảng.
  - Mỗi giây: đếm vì hết game thì quét `EnumerateGameProcessIds` (lỗi = còn game) và `HasPendingLogin()`, rồi gọi `CountdownSecond`.
  - `CancelCountdown`: đóng bảng, GIỮ tích, log "Có game hoặc L-Login mở lại, tự huỷ tắt máy. Vẫn giữ dấu tích."
  - `RunShutdown`: đóng bảng, bỏ tích, log, `SaveSettings` (try riêng, lỗi vẫn đi tiếp), rồi gọi `_runShutdownCommand` (try, lỗi ghi log).
  - Bấm Huỷ, bấm X hoặc Alt+F4: `UserCancel()`, bỏ tích (cả khi đang đếm theo hẹn giờ, để không đếm lại ngay sau khi vừa huỷ), log "Đã huỷ tắt máy." đúng 1 lần. Đóng do chương trình (hai nhánh trên) không được chạy nhầm nhánh này.
  - `OnFormClosed` của MainForm: dừng bộ hẹn, đóng bảng, không tắt máy.
- Lệnh thật: `shutdown.exe` với tham số `/s /f /t 0`, `CreateNoWindow`, `UseShellExecute = false`.
- Khi người dùng tích ô: từng có game và đang còn game → log "Sẽ tắt máy sau khi thoát hết game."; chưa từng có game → log "Chưa có game nào: sẽ tắt máy sau khi có game mở rồi thoát hết."; từng có game, nay không còn → log "Hiện không còn game: sẽ bắt đầu đếm sau khoảng 20 giây."
- Giữ chỗ cũ trong menu Tiện ích, dùng một lần, không lưu ini. Sửa ToolTip cho đúng: chờ L-Login, 20 giây xác nhận, 60 giây đếm, ép đóng phần mềm khác.

## 5. Test (`tests/gui/GuiTests.cs`, tên `GUI-OFF-xx`, thêm hàm `TestShutdown01` vào `Main`)
Lớp thuần, đồng hồ giả:
1. Đóng hết game: đủ 20 giây → StartCountdown, 60 lần CountdownSecond → RunShutdown đúng 1 lần.
2. loginPending → không đếm; vào lại (gameAlive) → không đếm.
3. Hết lần thử (loginPending về false), không còn game → đếm.
4. Văng không bật tự đăng nhập lại → đếm.
5. Có tiến trình game nhưng chưa gắn được → không đếm.
6. Trống 19,9 giây → chưa đếm; có game chen giữa → tính lại từ đầu.
7. exitPending → chưa đếm.
8. Game mở lại ở giây 30 → CancelCountdown, HadGame = true, sau đó thoát lại → đếm lại được. Mở lại ở giây cuối cũng huỷ. L-Login mở lại cũng huỷ.
9. Chưa từng có game → không bao giờ đếm. Chưa tích → không đếm; tích sau khi đã trống lâu → vẫn chờ đủ 20 giây.
10. Hẹn giờ chạy tới RunShutdown khi còn game và loginPending; đang đếm vì hết game mà tới giờ hẹn → giữ Left, không tự huỷ nữa.
11. Hai nhịp cách nhau quá 5 giây → tính lại; ResetEmpty → tính lại.
12. UserCancel → không RunShutdown.

`GLoginManager.HasPendingLogin` (dựng `_runs` bằng reflection): từng Phase, AutoRelog bật/tắt, Relogs = 5.

Trên `MainForm` dựng kiểu test, hàm giả, gọi hàm xử lý mỗi giây trực tiếp (không chờ đồng hồ thật): `_runShutdownCommand` mặc định là null; tự huỷ giữ tích; Huỷ và đóng bảng bỏ tích, không gọi hàm giả; hết giờ gọi hàm giả đúng 1 lần và bỏ tích; bảng không có Owner, TopMost; không mở hai bảng; `SaveSettings` lỗi vẫn gọi hàm giả nếu dựng được ca này.

Cập nhật số phép thử tối thiểu của "CSHARP don vi" trong `tests/run_tests.py`.

## 6. Bổ sung (Sandy chốt 30/12): game do Auto đóng vì xong ngày thì L-Login thôi mở lại
Chỉ áp dụng cho "Tự thoát game khi xong ngày". Văng, đứng im (SAFE-01), "Thoát + đăng nhập lại" giữ nguyên. Không đổi ô "Tự đăng nhập lại", không ghi file tài khoản: dấu chỉ nằm trong bộ nhớ (`GLRun`).

`GLogin.cs`:
- `GLRun` thêm `bool ClosedOnPurpose; int ClosedOnPurposeAt;`.
- `public bool MarkClosedOnPurpose(int pid)`: `pid <= 0` → false. Với run `Phase == Playing` và `Pid == pid`: đặt dấu, ghi mốc `Now()`; trả true nếu có run nào được đánh. Log một dòng khi dấu chuyển từ chưa có sang có: "Auto đóng game vì đã xong ngày, sẽ không tự đăng nhập lại lần này." (chỉ khi `Profile.AutoRelog`). Gọi lại thì chỉ làm mới mốc, không log.
- `public void UnmarkClosedOnPurpose(int pid)`: bỏ dấu của run có `Pid == pid`.
- `HasPendingLogin`: run Playing đang có dấu không tính là chờ.
- `TickPlaying`, đặt NGAY SAU khi tính `alive`, trước mọi `return` khác, khi run có dấu:
  - `!alive` → bỏ dấu, `Phase = Idle`, xoá `LostSince`, `LostNotified`, `PendingResume*`, `ResumeReadySince`, trạng thái "Đã đóng vì xong ngày"; `return`. Không gọi `BeginLogin`, không tăng `Relogs`.
  - còn sống và đã quá `CLOSE_MARK_MS = 60000` từ mốc → đóng không thành công: bỏ dấu, `LostSince = 0`, log "Game vẫn còn sau khi đóng, bật lại tự đăng nhập lại.", rồi chạy tiếp bình thường.
  - còn sống, chưa quá hạn → nếu không InGame thì `return` (không đăng nhập lại vào game đang đóng); nếu còn InGame thì chạy tiếp nhánh cũ.
- Bỏ dấu ở: đầu `Start` (người dùng bấm đăng nhập), `BeginLogin`, `EnterPlaying`, `StopAll`, `Stop`.

`MainForm.cs`:
- Gọi `MarkClosedOnPurpose(acc.Pid)` ngay TRƯỚC `CloseMainWindow()` (nhánh `XONG_NGAY`) và ngay TRƯỚC `Kill()` sau 10 giây khi lý do là `XONG_NGAY` (đọc `SoftExitReason` trước khi nó bị xoá).
- Bỏ dấu khi huỷ hẹn thoát vì có module bật lại (cả hai chỗ), và khi `Kill` ném lỗi mà tiến trình vẫn còn (`GetProcessById` báo không có tiến trình = đã thoát, giữ dấu).

Test `GUI-OFF-23` trở đi (PID giả không tồn tại = game đã tắt; PID của chính tiến trình test = còn sống; KHÔNG Kill, KHÔNG CloseMainWindow tiến trình thật nào):
1. Đóng thường: có dấu, game mất → Idle, `HasPendingLogin` false ngay từ lúc đánh dấu, Relogs không tăng, sau hơn 30 giây (lùi mốc) vẫn không sang WaitGame.
2. Kill: đánh dấu lại lần hai rồi game mất → như trên, log chỉ 1 dòng.
3. Văng (không dấu) → vẫn chờ và sang WaitGame sau 30 giây.
4. Hai profile, chỉ profile đúng PID bị bỏ, profile kia vẫn chờ đăng nhập lại.
5. `Start` xoá dấu; `AutoRelog` của profile không đổi.
6. Đóng không thành công: còn sống quá 60 giây → bỏ dấu, `HasPendingLogin` lại true. `UnmarkClosedOnPurpose` cũng vậy.
7. Nhân vật cuối xong ngày: `HasPendingLogin()` đưa vào `ShutdownGuard.Tick` → đủ 20 giây thì `StartCountdown`; cùng kịch bản nhưng văng → không đếm.
