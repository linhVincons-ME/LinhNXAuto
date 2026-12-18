# Brief cho agy: mục 46k, MENU-01 menu chuột phải trên danh sách nhân vật

Đọc trước: `CLAUDE.md`, đặc tả `SUA_LOI/2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md` (làm ĐÚNG và CHỈ đúng phạm vi đó).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Chỉ sửa `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `lua/kl3d_ui_helpers.lua`, và thêm mục changelog. KHÔNG đụng `bin/`. Có gì không rõ, ghi vào "CÂU HỎI CHO CLAUDE" trong `.ai/briefs/MENU01_46k_bao_cao.md`.

C# .NET 4.0 (csc v4.0.30319): KHÔNG dùng `?.`, `$"..."`, `nameof`, `=>` cho thân hàm/property, `out var`. Lua 5.0.1: không `#`, `%`, `gmatch`, `match`, `...`, `s:method()` trên chuỗi; chuỗi không chứa `\`.

## Tên thật trên máy (đã kiểm, dùng đúng các tên này)
- `MainForm.ToggleGameWindow(AccountContext acc, bool? hide)` (~dòng 6085); `ToggleSelectedGames()` (~6157) lấy danh sách dòng chọn qua `it.Selected && it.Tag is int` + `GetAccountByPid` — viết hàm `GetSelectedAccounts()` dùng chung kiểu đó (KHÔNG lấy tất cả khi rỗng).
- `SetWindowPos`, `SWP_NOSIZE`, `SWP_NOZORDER` đã khai báo trong MainForm (~dòng 214). Nếu thiếu `IsIconic`, `ShowWindow`, `GetWindowRect`, `SetForegroundWindow`, `RECT` thì khai báo thêm `[DllImport("user32.dll")]` (kiểm tra trước, đừng khai báo trùng).
- Cửa sổ game: `acc.Mem.WindowHandle`. Trạng thái ẩn: `acc.GameHidden`.
- Sẵn sàng: `acc.Mem != null && acc.Mem.IsCoreInjected() && acc.UiHelperBootstrapped`.
- Lệnh Lua: `acc.Mem.QueryLua(...)` (trả chuỗi `__KL3D_OUT`) / `acc.Mem.ExecuteLua(...)`; chuỗi truyền vào Lua dùng `LuaStr(...)` (~dòng 3487).
- Pet: ô `_cboXuatPet`; chỉ số đọc bằng `GetPetIdx(acc.Settings, _cboXuatPet, acc)` (~dòng 2934, trả -1 khi "Không"). Dùng `acc.Settings` của chính nhân vật đó, không phải ô đang hiện trên giao diện. Số pet: trong Lua dùng `Pet:GetPet_Count()` bọc pcall (hàm `PetCount()` là `local` trong helpers; có thể thêm hàm toàn cục nhỏ `KL3DUI.MenuPet(mode, idx)` trả `__KL3D_OUT` = `"KHONG_CO_PET"` / `"OK|xuat <idx>"` / `"OK|thu"` cho gọn, đặt cạnh `KL3DUI.RecallPet`).
- Ngựa: thêm `KL3DUI.MenuMount(want)` đúng mã trong spec 3.3, đặt ngay sau `KL3DUI.ToggleMount` (~dòng 2570). `GAutoAdapter.DispelRide` có trong `lua/gauto_adapter.lua`.
- Mời đội: `InviteTeam(name)` toàn cục (đã dùng trong `KL3DUI.RunTeamHelper`). Hàm đồng ý lời mời đã có trong game: `Player:AgreeJoinTeam(0)` — KHÔNG thêm tự đồng ý (chỉ để Claude ghi review).
- G-Login: `_glogin.HasAutoRelogForPid(acc.Pid)` (field tên `_glogin`, chữ thường l).
- Thoát: `KL3DUI.ExitToServer()`. Báo động: `NotifyDisconnected(acc, cfg)` (~dòng 5640), `RaiseAlarm`. `IdleExitRequestedAt`, `_idleExitCount` thuộc nhánh đứng im — menu KHÔNG đụng tới hai thứ này.
- Lưu ý 46j vừa sửa: báo mất kết nối giờ trì hoãn 20 s (`NotInGameSince`) và cả G-Login (`GLoginOnDisconnected`) đều đi qua `NotifyDisconnected`. Chặn báo động theo `ManualExitAt` đặt TRONG `NotifyDisconnected` (trước `RaiseAlarm`): nếu `acc.ManualExitAt != 0 && unchecked(Environment.TickCount - acc.ManualExitAt) < 180000` thì vẫn đặt `DisconnectAlarmed = true` như cũ nhưng không `RaiseAlarm`, chỉ `AppendLog("[Menu][tên] đang thoát theo lệnh, bỏ qua báo mất kết nối")`. Quá 3 phút thì coi như hết (không cần xoá tay). Nhánh TickCore gỡ PID (game tắt hẳn) cũng gọi NotifyDisconnected — vẫn áp dụng chặn trong 3 phút là được.
- `AccountContext`: thêm `public int ManualExitAt = 0;`.

## Việc
1. Tạo `ContextMenuStrip` cho `_lvChars` (dựng trong chỗ dựng `_lvChars`, ~dòng 425). Xử lý `MouseDown`/`MouseUp` nút phải bằng `_lvChars.HitTest`: dòng chưa chọn → bỏ chọn các dòng khác, chọn dòng đó; dòng đã chọn → giữ nhóm; chỗ trống → không mở. Không làm hỏng logic `_lvDblClickGuard` và nháy đúp đang có. Đừng gán `_lvChars.ContextMenuStrip` nếu như vậy menu mở cả ở chỗ trống; tự `Show` tại vị trí chuột.
2. Các mục theo đúng spec mục 1–3: Hiện game, Ẩn game, Đưa ra giữa màn hình, gạch ngăn, Lên ngựa, Xuống ngựa, Xuất pet, Thu pet, Mời vào đội của ► (submenu), gạch ngăn, Thoát + đăng nhập lại. Cập nhật trạng thái mờ trong `Opening`.
3. Mời đội: submenu dựng lại mỗi lần mở = các nhân vật đang mở, sẵn sàng, không nằm trong dòng chọn... (spec: "nhân vật khác"; nếu tất cả dòng chọn đều là L thì bỏ qua). Gửi lần lượt cách 300 ms bằng `System.Windows.Forms.Timer` (dừng + Dispose khi hết), KHÔNG `Thread.Sleep`.
4. Thoát + đăng nhập lại: `MessageBox` Yes/No xác nhận với N = số dòng hợp lệ; dòng không có `HasAutoRelogForPid` bỏ qua + log; nếu không dòng nào hợp lệ thì mục mờ (ToolTipText "Cần profile G-Login bật Tự đăng nhập lại"). Đặt `ManualExitAt` TRƯỚC khi gọi ExitToServer.
5. Log mỗi lệnh 1 dòng `[Menu][<tên>] <lệnh> => <kết quả>` (tên: dùng `AlarmCharName(acc)`).
6. Nối câu vào tooltip `_lvChars` (~dòng 432): `\nChuột phải = menu nhanh (ẩn/hiện, ngựa, pet, mời đội, thoát + đăng nhập lại).`
7. Changelog: thêm cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục `### 46k. [MENU-01] Menu chuột phải trên danh sách nhân vật (`SUA_LOI/2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md`, 18/12/2026)` kiểu như 46g–46j.

## Báo cáo
`.ai/briefs/MENU01_46k_bao_cao.md`: từng bước, file + dòng; mục "CÂU HỎI CHO CLAUDE".
