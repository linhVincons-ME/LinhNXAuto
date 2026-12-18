# Brief cho agy: mục 46j, sửa báo nhầm "MẤT KẾT NỐI" khi đổi map

Đọc trước: `CLAUDE.md`. KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Chỉ sửa các chỗ dưới đây (C# .NET 4.0, không dùng cú pháp C# 6 trở lên: không `?.`, không `$"..."`, không `nameof`). Có gì không rõ, ghi vào "CÂU HỎI CHO CLAUDE" trong báo cáo `.ai/briefs/SAFE01_46j_bao_cao.md`.

## Hiện tượng (log 18/12 15:53–15:56)
Nhân vật vẫn chạy bình thường nhưng Auto báo `[BÁO ĐỘNG][...] MẤT KẾT NỐI` mỗi 40–60 s, ngay trước dòng `Doi map:`. Khi qua cổng / tải cảnh, `snap.PlayerMySelfPtr` bằng 0 vài tick nên `acc.CharName = "(Chọn NV)"`.
- `MainForm.cs` `TickAccount` (~dòng 4195): `inGameNow == false` một tick là gọi `NotifyDisconnected` ngay; tick sau vào lại game thì `acc.DisconnectAlarmed = false`, lần đổi map sau lại báo.
- `GLogin.cs` `TickPlaying` (~dòng 398–410): `InGame(acc)` sai một tick là `Say("... Nhân vật thoát khỏi game (rớt mạng?).")` và gọi `OnDisconnected` ngay (log có nhiều dòng `L-Login [HaNhi] Nhân vật thoát khỏi game` đúng lúc đổi map).

## Sửa

1. `AccountContext.cs`: thêm `public DateTime NotInGameSince = DateTime.MinValue;` và `public DateTime InGameSince = DateTime.MinValue;` (cạnh `DisconnectAlarmed`).
2. `MainForm.cs` `TickAccount`, khối `inGameNow`:
   - `inGameNow` = true: nếu `InGameSince == MinValue` thì đặt `= DateTime.Now`; đặt `NotInGameSince = MinValue`; `WasInGame = true`. CHỈ xoá `DisconnectAlarmed = false` khi `(Now - InGameSince) >= 60 s`.
   - `inGameNow` = false và `WasInGame`: đặt `InGameSince = MinValue`; nếu `NotInGameSince == MinValue` thì đặt `= Now`; CHỈ gọi `NotifyDisconnected(acc, cfg)` khi `(Now - NotInGameSince) >= 20 s`.
   - Tên đang đọc: nếu `snap.PlayerMySelfPtr != IntPtr.Zero` mà `CharName == "(Đang đọc)"` thì coi như vẫn trong game (không tính là rớt, không đặt `NotInGameSince`; cũng không cập nhật `InGameSince`/`WasInGame` gì thêm, chỉ bỏ qua tick đó).
   - Dòng `acc.DisconnectAlarmed = false` khác ở ~dòng 4716 (nhánh Process.Kill thất bại) giữ nguyên.
3. `NotifyDisconnected`: giữ nguyên. Nhánh `TickCore` gỡ PID (game tắt hẳn, ~dòng 4072) giữ nguyên, vẫn báo ngay.
4. `GLogin.cs` `TickPlaying`:
   - Thêm trường `bool LostNotified` vào `GLRun`.
   - Khi `InGame(acc)` đúng: như cũ `r.LostSince = 0`, thêm `r.LostNotified = false`.
   - Khi lạc khỏi game: `if (r.LostSince == 0) r.LostSince = now;` (không Say/không gọi gì ở đây). Nếu `alive` và `unchecked(now - r.LostSince) < 20000` thì `SetStatus(r, "Mất nhân vật, chờ xác nhận...")` và `return` (đang tải cảnh). Khi đã quá 20 s (hoặc `!alive` thì ngay lập tức) và `!r.LostNotified`: đặt `r.LostNotified = true`, rồi mới `Say(...)` + gọi `OnDisconnected` như code cũ. Phần đếm `RELOG_WAIT_MS` vẫn tính từ `r.LostSince` như cũ, phần `AutoRelog` / `Relogs` không đổi.
   - Tìm mọi chỗ khác đặt `r.LostSince = 0` (bắt đầu chơi / đăng nhập lại) và đặt `r.LostNotified = false` cùng chỗ.
5. `MainForm.cs` `GLoginOnDisconnected`: giữ nguyên (đã được G-Login trì hoãn 20 s).

## Changelog
6. Thêm cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục `### 46j. [SAFE-01 sửa] Báo nhầm MẤT KẾT NỐI khi đổi map (18/12/2026)`: hiện tượng, nguyên nhân, sửa từng file/hàm, ngưỡng 20 s / 60 s, nhánh game tắt hẳn vẫn báo ngay.

## Báo cáo
`.ai/briefs/SAFE01_46j_bao_cao.md`: từng bước, dòng nào; mục "CÂU HỎI CHO CLAUDE".
