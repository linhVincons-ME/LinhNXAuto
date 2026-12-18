# Brief cho agy: FIGHT-01 (46g) + GO-01 (46h)

Đọc trước: `CLAUDE.md`, đặc tả `SUA_LOI/2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md` (làm đúng đặc tả này).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Không sửa ngoài phạm vi đặc tả. Thấy chỗ đặc tả sai / không làm được: ghi vào "CÂU HỎI CHO CLAUDE" trong báo cáo, không tự chế cách khác.

Lua 5.0.1 (CLAUDE.md mục 4): KHÔNG `#`, `%`, `string.gmatch`, `string.match`, `...`, `s:method()` trên chuỗi; chuỗi không chứa `\` (dùng `string.char(92)`). Dùng `table.getn`, `string.gfind`, `string.find(s, x, 1, true)`. Mọi lời gọi hàm game / Core bọc `pcall`.

## FIGHT-01 (`lua/kl3d_ui_helpers.lua`, `src/KL3DAuto.Gui/MainForm.cs`)

1. Lua: thêm hàm local đọc `KL3D_ListMobs` (định dạng `sid,x,y,hp,flag,tên;...`, xem cách parse ở `lua/modules/mod_q_bang.lua` hàm local `ListMobs`, dòng ~1512 — viết lại trong helpers, KHÔNG gọi sang mod_q_bang) và hàm đọc `KL3D_MainTargetNpc()` (`sid|x|y|tên`, xem `mod_ky_nang_song.lua` dòng ~161). Hàm tách danh sách `|` thành bảng chữ thường (`KL3DUI.GL`) và hàm khớp "chứa chuỗi" (có sẵn `MatchAny`/`CsvTokens` thì dùng lại, lưu ý chúng tách theo dấu gì).
2. `KL3DUI.FightStep`: thêm 2 tham số cuối `prioCsv, ignoreCsv`. Cả hai rỗng / nil → code chạy **y như hiện tại** (không gọi ListMobs). Ngược lại làm theo đặc tả mục "Hành vi" (Tự do: bước 1–4; ->Tên: con tìm được thuộc Bỏ qua thì coi như không thấy, tìm con khớp tên khác không bị bỏ qua bằng ListMobs). Khoá nhịp `Ready("prio", nowMs, 1500)` / `Mark`. Giữ nguyên các nhánh DEAD / LENBAI / NHAT phía trên.
3. Log Lua: `KL3DUI._fightLog` (chuỗi, nối bằng `string.char(10)`), mỗi loại tối đa 1 dòng / 10 s. C#: trong nhánh `else if (cfg.DanhQuai && !fightPaused)` sau khi gọi FightStep, đọc và xoá `KL3DUI._fightLog` (giống cách đọc `ModKyNangSong._evLog`), ghi `AppendLog("[" + acc.CharName + "] " + dòng)`.
4. C#: lời gọi `KL3DUI.FightStep` (dòng ~4274) thêm 2 đối số `LuaStr(prio)`, `LuaStr(ignore)` lấy từ `acc.Settings["list.mobPriority"]` / `["list.mobIgnore"]` (không có khoá = rỗng). Trong Settings lưu ngăn bằng `|`; bỏ dòng trống, cắt khoảng trắng; bỏ ký tự `|` trong tên.
5. GUI: nút `Ưu tiên/Bỏ qua...` trên tab Tổng hợp (tìm chỗ trống gần `pnlMode`, không đè ô khác; thêm vào cuối `tab.Controls`). Bấm mở `Form` nhỏ (2 `TextBox` Multiline có nhãn `Ưu tiên (mỗi dòng 1 tên)` / `Bỏ qua (mỗi dòng 1 tên)`, nút Lưu/Huỷ) cho **nhân vật đang chọn**; không chọn nhân vật thì log nhắc chọn. Lưu vào `acc.Settings` và gọi đúng hàm lưu settings theo nhân vật mà `list.attackSkills` đang dùng (tìm `list.attackSkills` để xem cách lưu xuống file). Chữ trên nút cập nhật `Ưu tiên N / Bỏ qua M` khi đổi nhân vật chọn và sau khi lưu (N/M = 0 thì giữ chữ `Ưu tiên/Bỏ qua...`).
6. Changelog mục `### 46g. [FIGHT-01] ...` cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## GO-01 (`src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`)

7. Menu `Go` thêm **sau** `Help` (dòng ~341–360). `DropDownOpening` đọc lại `bin\KL3DAuto.Go.txt` (đường dẫn = `AppDomain.CurrentDomain.BaseDirectory`), dựng mục theo đặc tả. Đọc/ghi file UTF-8, bắt mọi ngoại lệ (log, không văng). File mẫu khi chưa có:
   ```
   # Menu Go: mỗi dòng  Tên hiển thị|mapId|x|y
   # Ví dụ: Tô Châu - Tiền trang|1|200|150
   ```
   `Thêm vị trí hiện tại...`: hỏi tên bằng hộp thoại nhập chữ tự dựng (Form nhỏ có TextBox, .NET 4.0 không có InputBox sẵn ngoài Microsoft.VisualBasic — không thêm tham chiếu mới), lấy `acc.LastSceneId`, `acc.LastPosX`, `acc.LastPosY`. `Sửa danh sách...`: `Process.Start("notepad.exe", path)`.
8. `AccountContext`: thêm `string GoName`, `int GoMap = -1`, `int GoX`, `int GoY`, `DateTime GoSince = DateTime.MinValue`.
9. Bấm điểm đến: nhân vật đang chọn phải `!acc.IsAutoEnabled`, đã nạp KL3DUI (`acc.UiHelperBootstrapped`) và AutoLua (cần `GAutoAdapter`; nếu chưa có thì gọi `EnsureAutoLuaLoaded(acc)`; vẫn chưa được thì log lý do và thôi). Đủ điều kiện thì đặt các trường Go + log `GO: bắt đầu đi tới <tên> (map x,y)`.
10. `TickAccount`: đặt bước Go **ngay trước** khối `if (!acc.IsAutoEnabled) { ResetIdleTrack... return; }` (dòng ~4038) vì Go chỉ chạy khi Tạm dừng. Khi `acc.GoMap >= 0`: nếu `acc.IsAutoEnabled` hoặc `acc.IsDead` → xoá chuyến + log lý do; quá 10 phút → xoá + log; còn lại cứ `_tickCount % 5 == 1` gọi `QueryLua("if GAutoAdapter and GAutoAdapter.MoveTo then local ok, a, b = pcall(GAutoAdapter.MoveTo, x, y, map, now) __KL3D_OUT = tostring(ok) .. '|' .. tostring(a) .. '|' .. tostring(b) else __KL3D_OUT = 'NOADAPTER' end")`; chứa `ARRIVED` → log `GO: đã tới <tên>` + xoá chuyến. Trạng thái dòng hiện `Go: <tên>` (chỗ gán `stateText = "Tạm dừng"` dòng ~3963: nếu đang Go thì hiện `Go: <tên>`).
11. Xoá chuyến khi: nhân vật ra màn đăng nhập / mất PID (chỗ `ResetIdleTrack` ở nhánh màn đăng nhập và chỗ gỡ PID), `SwitchProfile` (đổi nhân vật), mục `Dừng đi`.
12. Changelog mục `### 46h. [GO-01] ...`.

## Báo cáo

Ghi `.ai/briefs/FIGHT01_GO01_bao_cao.md`: từng bước 1–12 sửa ở file/hàm/dòng nào; chỗ chưa làm và vì sao; "CÂU HỎI CHO CLAUDE".
