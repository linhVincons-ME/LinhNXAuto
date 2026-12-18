# Báo cáo thực hiện mục 46j: Sửa báo nhầm "MẤT KẾT NỐI" khi đổi map

- **Brief:** `.ai/briefs/SAFE01_46j_bao_nham_mat_ket_noi.md`
- **Nguyên tắc tuân thủ:** Không chạy lệnh terminal; chỉ đọc/tìm/sửa file; giữ cú pháp C# .NET 4.0 (không dùng `?.`, `$"..."`, `nameof`).

## Các bước đã thực hiện

1. **`src/KL3DAuto.GUI/AccountContext.cs` (dòng 82–83)**
   - Thêm 2 trường cạnh `DisconnectAlarmed`:
     - `public DateTime NotInGameSince = DateTime.MinValue;`
     - `public DateTime InGameSince = DateTime.MinValue;`

2. **`src/KL3DAuto.GUI/MainForm.cs` (`TickCore`, dòng 4195–4218 — ngay trước lời gọi `TickAccount`)**
   - `inGameNow == true`:
     - Nếu `acc.InGameSince == DateTime.MinValue` thì đặt `= DateTime.Now`.
     - Đặt `acc.NotInGameSince = DateTime.MinValue`, `acc.WasInGame = true`.
     - Chỉ xoá `acc.DisconnectAlarmed = false` khi `(nowDt - acc.InGameSince).TotalSeconds >= 60.0`.
   - Nhánh đang đọc tên (`snap.PlayerMySelfPtr != IntPtr.Zero && acc.CharName == "(Đang đọc)"`):
     - Coi như vẫn trong game, bỏ qua tick đó (không đặt `NotInGameSince`, không cập nhật `InGameSince`/`WasInGame`, không gọi `NotifyDisconnected`).
   - `inGameNow == false` và `acc.WasInGame`:
     - Đặt `acc.InGameSince = DateTime.MinValue`.
     - Nếu `acc.NotInGameSince == DateTime.MinValue` thì đặt `= DateTime.Now`.
     - Chỉ gọi `NotifyDisconnected(acc, cfg)` khi `(nowDt - acc.NotInGameSince).TotalSeconds >= 20.0`.
   - Giữ nguyên:
     - `NotifyDisconnected` và `GLoginOnDisconnected`.
     - Dòng `acc.DisconnectAlarmed = false;` ở nhánh `Process.Kill` thất bại (nay ở dòng 4728).
     - Nhánh `TickCore` gỡ PID khi tiến trình game tắt hẳn (dòng 4072–4076): vẫn gọi `NotifyDisconnected` ngay lập tức.

3. **`src/KL3DAuto.GUI/GLogin.cs`**
   - **`GLRun` (dòng 35):** Thêm trường `public bool LostNotified;`.
   - **`BeginLogin` (dòng 143):** Đặt lại `r.LostSince = 0; r.LostNotified = false;` khi bắt đầu đăng nhập / đăng nhập lại.
   - **`TickPlaying` khi `InGame(acc)` đúng (dòng 355–360):**
     - Đặt `r.LostSince = 0;` và `r.LostNotified = false;`.
     - Khi đang ở trạng thái chờ xác nhận (`r.LostSince != 0`) và `!r.PendingResume`, khôi phục trạng thái về `"Đang chơi: " + acc.CharName` để không bị kẹt chữ `"Mất nhân vật, chờ xác nhận..."` sau khi đổi map xong.
   - **`TickPlaying` khi lạc khỏi game (dòng 405–433):**
     - Chỉ đặt `if (r.LostSince == 0) r.LostSince = now;` (không `Say`, không gọi `OnDisconnected` ngay).
     - Nếu `alive && unchecked(now - r.LostSince) < 20000` thì `SetStatus(r, "Mất nhân vật, chờ xác nhận...")` và `return`.
     - Khi quá 20 s (hoặc `!alive` thì ngay lập tức) và `!r.LostNotified`: đặt `r.LostNotified = true`, sau đó mới `Say(...)` và gọi `OnDisconnected(...)` như cũ.
     - Phần đếm `RELOG_WAIT_MS` vẫn tính từ `r.LostSince`, logic `AutoRelog` / `Relogs` giữ nguyên.
   - **`EnterPlaying` (dòng 440–441):** Thêm `r.LostNotified = false;` ngay sau `r.LostSince = 0;`.

4. **Changelog — `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (dòng 2809–2830)**
   - Thêm mục `### 46j. [SAFE-01 sửa] Báo nhầm MẤT KẾT NỐI khi đổi map (18/12/2026)` ở cuối file, ghi đầy đủ hiện tượng, nguyên nhân, thay đổi từng file/hàm, ngưỡng 20 s / 60 s, và xác nhận nhánh game tắt hẳn vẫn báo ngay.

## Trạng thái kiểm tra
- Chưa chạy build C# do ràng buộc không chạy lệnh terminal. Đã đọc lại toàn bộ các đoạn đã sửa để kiểm tra cú pháp C# .NET 4.0 và logic luồng trạng thái.

## CÂU HỎI CHO CLAUDE
1. Trong `GLogin.cs` `TickPlaying` (dòng 357–358), khi `InGame(acc)` trở lại đúng sau khi đang chờ xác nhận (`r.LostSince != 0 && !r.PendingResume`), đã thêm `SetStatus(r, "Đang chơi: " + acc.CharName);` để cột Trạng thái L-Login không bị giữ nguyên chữ `"Mất nhân vật, chờ xác nhận..."` sau khi tải cảnh xong. Nhờ Claude xác nhận cách xử lý này phù hợp với kỳ vọng.
2. Trong `GLogin.cs` `TickPlaying`, nếu `acc.CharName == "(Đang đọc)"` trong vài tick thì `InGame(acc)` trả về `false` và `r.LostSince` vẫn bắt đầu đếm nhưng được trì hoãn 20 s nên sẽ không báo nhầm trừ khi kẹt `"(Đang đọc)"` liên tục quá 20 s. Có cần tách riêng nhánh `"(Đang đọc)"` trong `GLogin.cs` giống `MainForm.cs` không hay giữ nguyên theo ngưỡng 20 s là đủ?
