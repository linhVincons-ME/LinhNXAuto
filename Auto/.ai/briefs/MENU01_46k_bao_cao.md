# Báo cáo thực hiện MENU-01 (46k): Menu chuột phải trên danh sách nhân vật

- **Brief:** `.ai/briefs/MENU01_46k_menu_chuot_phai.md`
- **Đặc tả:** `SUA_LOI/2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md`
- **Lưu ý phạm vi:** Không chạy lệnh terminal, chỉ đọc/tìm/sửa đúng các file trong phạm vi; không đụng `bin/`.

## Chi tiết các bước đã làm

### 1. `src/KL3DAuto.Gui/AccountContext.cs`
- **Dòng 87–88:** Thêm `public int ManualExitAt = 0;` ngay sau `IdleExitRequestedAt` để lưu thời điểm `Environment.TickCount` khi người dùng chọn "Thoát + đăng nhập lại" từ menu chuột phải.

### 2. `lua/kl3d_ui_helpers.lua` (chuẩn Lua 5.0.1)
- **Dòng 1179–1194 (`KL3DUI.MenuPet(mode, idx)`):** Đặt ngay sau `KL3DUI.RecallPet()`.
  - Kiểm tra `Pet` và `PetCount()` (local có sẵn trong file); nếu `cnt <= 0` trả `__KL3D_OUT = "KHONG_CO_PET"`.
  - `mode == 1`: kiểm tra `KL3DUI.IsDead()` (`BO_QUA|dang chet`), chuẩn hoá `target` (vượt biên `[0, cnt-1]` thì về `0`), gọi `KL3DUI.EnsurePet(target, 0)`, trả `"OK|xuat <target>"`.
  - `mode == 0`: gọi `KL3DUI.RecallPet()`, trả `"OK|thu"`.
- **Dòng 2609–2621 (`KL3DUI.MenuMount(want)`):** Đặt ngay sau `KL3DUI.ToggleMount()`, đúng nguyên văn spec 3.3 (chết -> `BO_QUA|dang chet`; `want==1` đã cưỡi -> `BO_QUA|da cuoi`; `want==0` đi bộ -> `BO_QUA|dang di bo`; gọi `ToggleMount()`; `want==0` lỗi thì dự phòng `GAutoAdapter.DispelRide()`; còn lại `LOI|...`).
- **Kiểm tra Lua 5.0.1:** Không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()` trên chuỗi, không dùng `\` trong chuỗi, không có biến `L[`.

### 3. `src/KL3DAuto.Gui/MainForm.cs` (chuẩn C# .NET 4.0)
- **Dòng 123–129:** Khai báo các field `_lvMenu`, `_miShowGame`, `_miHideGame`, `_miCenterGame`, `_miMountUp`, `_miMountDown`, `_miPetOut`, `_miPetIn`, `_miInviteTeam`, `_miExitRelog`.
- **Dòng 215–216:** Khai báo bổ sung `[DllImport("user32.dll")] private static extern bool IsIconic(IntPtr hWnd);` (kiểm tra trước: `RECT`, `SWP_NOSIZE`, `SWP_NOZORDER`, `ShowWindow`, `SetForegroundWindow`, `GetWindowRect`, `SetWindowPos` đã có sẵn từ dòng 197–224).
- **Dòng 433–476:**
  - Gọi `BuildCharContextMenu()` ngay cạnh cấu hình `_lvChars`.
  - Không gán `_lvChars.ContextMenuStrip`; xử lý chuột phải trong `MouseDown` / `MouseUp` bằng `_lvChars.HitTest(e.Location)`: dòng chưa chọn → bỏ chọn các dòng khác, chọn & focus dòng đó; dòng đã chọn → giữ nguyên nhóm; chỗ trống → không mở menu. Giữ nguyên `_lvDblClickGuard`, `ItemCheck`, và `MouseDoubleClick`.
  - Nối câu `\nChuột phải = menu nhanh (ẩn/hiện, ngựa, pet, mời đội, thoát + đăng nhập lại).` vào tooltip `_lvChars` (dòng 476).
- **Dòng 5705–5709 (`NotifyDisconnected`):** Chặn `RaiseAlarm` khi `acc.ManualExitAt != 0 && (uint)unchecked(Environment.TickCount - acc.ManualExitAt) < 180000u`: vẫn đặt `DisconnectAlarmed = true`, ghi `AppendLog("[Menu][<tên>] đang thoát theo lệnh, bỏ qua báo mất kết nối")` và `return`. Quá 3 phút tự hết (an toàn tràn `TickCount`).
- **Dòng 6204–6595:**
  - `GetSelectedAccounts()` (dòng 6205–6218): lấy danh sách các dòng đang chọn qua `it.Selected && it.Tag is int` + `GetAccountByPid`, không tự lấy tất cả khi rỗng. `ToggleSelectedGames()` (dòng 6599–6607) gọi lại `GetSelectedAccounts()` và giữ dòng dự phòng `if (list.Count == 0) list.AddRange(_accounts);` cho `Ctrl+PageDown`.
  - `IsAccountReadyForLua(acc)` (dòng 6220–6223): `acc != null && acc.Mem != null && acc.Mem.IsCoreInjected() && acc.UiHelperBootstrapped`.
  - `BuildCharContextMenu()` (dòng 6225–6272): dựng đủ 6 nhóm + 2 gạch ngăn đúng thứ tự spec, bật `ShowItemToolTips = true`.
  - `OnCharMenuOpening()` (dòng 6274–6341): cập nhật `Enabled` các mục, tooltip `"Cần profile G-Login bật Tự đăng nhập lại"` cho `_miExitRelog`, dựng lại submenu "Mời vào đội của" với các nhân vật đang mở + sẵn sàng có ít nhất 1 dòng chọn khác mình (trống hiện mục mờ `"(không có nhân vật khác)"`; sao chép biến vòng lặp `AccountContext lAcc = leader;` cho đúng C# 4.0).
  - `MenuShowHideGame(bool hide)` (dòng 6343–6357): gọi `ToggleGameWindow(acc, hide)` + log `[Menu][tên] Hiện game/Ẩn game => OK`.
  - `MenuCenterGames()` (dòng 6359–6388): nếu `GameHidden` gọi `ToggleGameWindow(acc, false)`, nếu `IsIconic` gọi `ShowWindow(hwnd, 9)`, tính toạ độ giữa `Screen.FromHandle(hwnd).WorkingArea`, `SetWindowPos(..., SWP_NOSIZE | SWP_NOZORDER)`, `SetForegroundWindow(hwnd)` + log.
  - `MenuMount(bool up)` (dòng 6390–6417): gọi `KL3DUI.MenuMount(1/0)`, khi Lên ngựa OK log thêm `(đang niệm ~2,5 s, auto di chuyển có thể cắt ngang)`.
  - `MenuPet(bool summon)` (dòng 6419–6457): đọc `GetPetIdx(acc.Settings, _cboXuatPet, acc)` theo chính `acc`; "Không xuất" (-1) khi Xuất pet dùng pet `0`; khi Thu pet nếu `cfgPetIdx >= 0` log nhắc Auto đang bật Xuất Pet; `KHONG_CO_PET` log `không có pet`.
  - `MenuInviteToTeam(AccountContext leader)` (dòng 6459–6522): mời từng mục tiêu trong dòng chọn khác `leader` qua `InviteTeam(LuaStr(target.CharName))`, gửi mục đầu ngay và các mục sau cách nhau 300 ms bằng `System.Windows.Forms.Timer` (dừng + `Dispose` khi hết hoặc form đóng), không `Thread.Sleep`.
  - `MenuExitAndRelog()` (dòng 6524–6595): lọc dòng hợp lệ (sẵn sàng + `_glogin.HasAutoRelogForPid(acc.Pid)`), hỏi `MessageBox` Yes/No với số dòng hợp lệ N, log các dòng bị bỏ qua, đặt `acc.ManualExitAt` (tránh giá trị 0) trước khi gọi `KL3DUI.ExitToServer()`, không đụng `IdleExitRequestedAt` và `_idleExitCount`.
- **Kiểm tra C# .NET 4.0:** Không dùng `?.`, `$"..."`, `nameof`, `=>` cho thân hàm/property, `out var`.

### 4. Changelog & Mục lục
- **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`:** Thêm mục `### 46k. [MENU-01] Menu chuột phải trên danh sách nhân vật (...)` ở cuối file.
- **`SUA_LOI/README.md`:** Đã có sẵn dòng 77 cho `2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md` (mục `46k (MENU-01)`), nên không cần sửa thêm.

## CÂU HỎI CHO CLAUDE
1. **Nhãn tiêu đề mục 1 ("Hiện game" / "Ẩn game") khi đang ẩn/hiện:** Hiện làm đúng spec 3.1 (2 mục riêng, đều bật khi có `WindowHandle`, gọi `ToggleGameWindow(acc, false/true)`). Lưu ý `ToggleGameWindow` tự ghi 1 dòng `[tên] Ẩn game/Hiện game` khi trạng thái đổi, cộng thêm dòng `[Menu][tên] Ẩn game/Hiện game => OK` theo spec 2 — không biết Claude có muốn giữ cả hai dòng log hay bỏ log trùng khi trạng thái không đổi không?
2. **Dọn `_lvMenu` khi đóng form:** `_lvMenu` chưa được `Dispose()` trong `OnFormClosed` (tương tự các `ContextMenuStrip` tự tạo khác; khi đóng ứng dụng tiến trình kết thúc ngay). Có cần thêm `if (_lvMenu != null) _lvMenu.Dispose();` vào `OnFormClosed` không?
3. **Submenu "Mời vào đội của" khi chọn nhiều dòng (ví dụ chọn A và B):** Hiện cho phép liệt kê cả A (mời B) và B (mời A), ngoài các nhân vật C không nằm trong dòng chọn (mời cả A và B). Nếu muốn chỉ liệt kê nhân vật hoàn toàn nằm ngoài dòng chọn thì có thể siết lại điều kiện trong `OnCharMenuOpening`.
