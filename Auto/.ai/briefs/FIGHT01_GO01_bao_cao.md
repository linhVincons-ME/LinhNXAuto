# Báo cáo thực hiện brief FIGHT-01 (46g) + GO-01 (46h)

- **Ngày:** 18/12/2026
- **Phạm vi:** Chỉ đọc / tìm / sửa file theo `.ai/briefs/FIGHT01_GO01.md` và đặc tả `SUA_LOI/2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md`. KHÔNG chạy lệnh terminal.

## Chi tiết từng bước (1–12)

### FIGHT-01 (46g)
1. **Lua helpers đọc quái / mục tiêu / tách danh sách (`lua/kl3d_ui_helpers.lua`):**
   - `PipeTokens(s)` (dòng ~1821–1829): tách chuỗi ngăn bởi `|` thành bảng chữ thường qua `GL(...)` và `Trim(...)`; dùng lại `MatchAny(nameLower, tokens)` có sẵn (dòng 367, `string.find(..., 1, true)`).
   - `ListMobsLocal()` (dòng ~1832–1850) và `IsMobDeadLocal(m)` (dòng ~1852–1857): đọc `KL3D_ListMobs` định dạng `sid,x,y,hp,flag,tên;...` (viết lại trong helpers, không gọi sang `mod_q_bang.lua`), bỏ quái chết khi `flag ~= 0` hoặc `hp == 0`.
   - `MainTargetNpcLocal()` (dòng ~1860–1881): đọc `KL3D_MainTargetNpc()` định dạng `sid|x|y|tên`.
   - Tuân thủ Lua 5.0.1: không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, không chứa `\` trong chuỗi; mọi lời gọi Core/game bọc `pcall`.

2. **`KL3DUI.FightStep` (`lua/kl3d_ui_helpers.lua`, dòng ~1883–2042):**
   - Thêm 2 tham số cuối `prioCsv, ignoreCsv`. Khi cả 2 rỗng/nil (`not hasPrio and not hasIgn`), không gọi `KL3D_ListMobs` / `KL3D_MainTargetNpc`, chạy y như cũ. Giữ nguyên các nhánh `DEAD` / `LENBAI` / `NHAT`.
   - Chế độ `->Tên`: nếu quái từ `KL3DUI.NpcFind` khớp danh sách Bỏ qua thì coi như không thấy và tìm con khớp tên gần nhất không bị bỏ qua trong `Tâm đánh` qua `ListMobsLocal()`.
   - Chế độ `Tự do`: thực hiện đúng 4 bước đặc tả (lọc `Tâm đánh` bỏ quái chết + Bỏ qua; nhắm con Ưu tiên gần nhất khi mục tiêu chính chưa phải Ưu tiên với `Ready("prio", nowMs, 1500)` / `Mark`; mục tiêu chính là Bỏ qua thì đổi sang con không-bỏ-qua gần nhất hoặc `SetAutoTrain(false)` + trả `TIM_QUAI` nếu hết; Core cũ không có `KL3D_ListMobs` thì log 1 lần `FIGHT-01: Core chua co KL3D_ListMobs, bo qua Uu tien/Bo qua` và đánh như cũ).

3. **Log Lua & đọc log phía C#:**
   - `lua/kl3d_ui_helpers.lua`: thêm `KL3DUI._fightLog`, `KL3DUI._fightNoListMobsLogged` và hàm `FightLog(kind, msg, nowMs)` (dòng ~1805–1819), nối bằng `string.char(10)`, giới hạn tối đa 1 dòng / 10 s mỗi loại (`Ready("flog_" .. kind, nowMs, 10000)`), phần chữ Việt có dấu đổi sang VISCII bằng `ToGame(...)` trước khi ghép tên quái game.
   - `src/KL3DAuto.Gui/MainForm.cs` (`TickAccount`, dòng ~4642–4654): sau khi gọi `KL3DUI.FightStep` (khi có cấu hình Ưu tiên hoặc Bỏ qua), đọc và xoá `KL3DUI._fightLog`, ghi `AppendLog("[" + acc.CharName + "] " + dòng)`.

4. **Truyền danh sách Ưu tiên / Bỏ qua sang Lua (`src/KL3DAuto.Gui/MainForm.cs`):**
   - Thêm `"list.mobPriority"` và `"list.mobIgnore"` vào `ListKeys` (dòng ~2062), `GetListField` (dòng ~2219–2220), `SetListField` (dòng ~2240–2241).
   - `TickAccount` (dòng ~4634–4639): đọc `GetL(acc.Settings, "list.mobPriority")` và `GetL(acc.Settings, "list.mobIgnore")`, truyền thêm `LuaStr(prio), LuaStr(ignore)` vào `KL3DUI.FightStep`.

5. **GUI nút `Ưu tiên/Bỏ qua...` và hộp thoại (`src/KL3DAuto.Gui/MainForm.cs`):**
   - `BuildTabTongHop` (dòng ~566–576 và ~694–707): thu gọn `pnlMode` về rộng `294` để trống khoảng `(300, 32, 120x22)` cùng hàng `Tự do / ->Tên`, thêm `_btnMobFilter` vào **CUỐI** `tab.Controls` (không lệch chỉ số `.ini` cũ).
   - `NormalizeMobList`, `CountPipeItems`, `UpdateMobFilterButtonText`, `ShowMobFilterDialog` (dòng ~3180–3265): mở `Form` nhỏ 2 `TextBox` Multiline (`Ưu tiên (mỗi dòng 1 tên)` / `Bỏ qua (mỗi dòng 1 tên)`), nút `Lưu`/`Huỷ` cho nhân vật đang chọn (không có nhân vật thì log nhắc chọn); chuẩn hoá bỏ dòng trống, cắt khoảng trắng, bỏ ký tự `|`, ngăn bằng `|`; lưu vào `acc.Settings`, gọi `RememberProfile(acc)` và `SaveSettings()`; cập nhật chữ nút `Ưu tiên N / Bỏ qua M` (hoặc `Ưu tiên/Bỏ qua...` khi cả hai = 0) trong `ShowMobFilterDialog`, `ApplyAccountToUi` (dòng ~2320), và khi `_selectedPid = 0` (`TickCore`, dòng ~4123).

6. **Changelog 46g:**
   - Đã ghi mục `### 46g. [FIGHT-01] ...` cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

### GO-01 (46h)
7. **Menu `Go` và file `bin\KL3DAuto.Go.txt` (`src/KL3DAuto.Gui/MainForm.cs`):**
   - Khai báo `_goFilePath` (`Path.Combine(AppDomain.CurrentDomain.BaseDirectory, "KL3DAuto.Go.txt")`) và `_goBadLinesLogged` (dòng ~166–167).
   - `BuildMenu` (dòng ~363–367): thêm `mGo` sau `mHelp`, gắn `DropDownOpening` → `PopulateGoMenu(mGo)`.
   - `EnsureGoFileExists`, `PopulateGoMenu`, `PromptTextDialog`, `AddCurrentGoLocation`, `OpenGoFileInNotepad` (dòng ~3268–3398): tạo file mẫu UTF-8 2 dòng hướng dẫn khi chưa có; đọc lại mỗi lần mở menu, bỏ qua dòng trống/`#`, dòng sai định dạng bỏ qua và log 1 lần; bắt mọi ngoại lệ I/O; dựng các mục điểm đến, gạch ngăn, `Thêm vị trí hiện tại...` (hộp thoại tự dựng không dùng `Microsoft.VisualBasic`, lấy `acc.LastSceneId`, `acc.LastPosX`, `acc.LastPosY`), `Sửa danh sách...` (`Process.Start("notepad.exe", _goFilePath)`), `Dừng đi`.

8. **`AccountContext` (`src/KL3DAuto.Gui/AccountContext.cs`, dòng ~86–91):**
   - Thêm `GoName`, `GoMap = -1`, `GoX`, `GoY`, `GoSince = DateTime.MinValue`.

9. **Bắt đầu đi (`StartGoTo`, `src/KL3DAuto.Gui/MainForm.cs`, dòng ~3400–3445):**
   - Kiểm tra nhân vật đang chọn, `!acc.IsAutoEnabled` (đang chạy auto thì log `GO: hãy Tạm dừng nhân vật trước khi đi`), `!acc.IsDead`, đã gắn Core, nạp `KL3DUI`, và `AutoLua` (tự gọi `EnsureAutoLuaLoaded(acc)` nếu chưa nạp); đặt các trường Go + log `GO: bắt đầu đi tới <tên> (map x,y)`.

10. **Vòng lặp Go & hiển thị trạng thái (`TickAccount`, `src/KL3DAuto.Gui/MainForm.cs`):**
    - `stateText` (dòng ~4287): khi `!acc.IsAutoEnabled`, nếu `acc.GoMap >= 0` thì hiện `Go: <tên>`, ngược lại `Tạm dừng`.
    - Khối Go đặt ngay trước `if (!acc.IsAutoEnabled)` (dòng ~4362–4390): xoá chuyến + log nếu bật lại auto / chết / quá 10 phút; cứ `_tickCount % 5 == 1` gọi `GAutoAdapter.MoveTo(x, y, map, now)` qua `QueryLua` (bọc `pcall`), gặp `ARRIVED` → log `GO: đã tới <tên>` + xoá chuyến (`NOADAPTER` → dừng + log).

11. **Xoá chuyến (`ClearGoState` / `StopGoForActiveAccount`, `src/KL3DAuto.Gui/MainForm.cs`):**
    - Gọi `ClearGoState` khi: ra màn đăng nhập (`TickAccount`, dòng ~4339), mất PID (`TickCore`, dòng ~4097), đổi nhân vật (`SwitchProfile`, dòng ~2728), và bấm `Dừng đi` (`StopGoForActiveAccount`, dòng ~3447–3459).

12. **Changelog 46h:**
    - Đã ghi mục `### 46h. [GO-01] ...` cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## Chỗ chưa làm và lý do
- **Chưa biên dịch Lua (`luac -p`) và chưa build C# (`Build_Auto.bat`) / chưa chạy thử trong game:** Theo yêu cầu brief ("KHONG chay lenh terminal, chi doc/tim/sua file"). Đã rà soát thủ công cú pháp Lua 5.0.1 và C# .NET 4.0.

## CÂU HỎI CHO CLAUDE
- Không có vướng mắc hay điểm mâu thuẫn nào trong đặc tả.
