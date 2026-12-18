# Báo cáo agy: mục 46m — Tự đồng ý lời mời đội từ nhân vật trong Auto

## Tóm tắt thực hiện
Đã hoàn thành toàn bộ các mục trong `.ai/briefs/TEAM_46m_tu_dong_y.md` (chỉ đọc/tìm/sửa file, không chạy lệnh terminal, không đụng `bin/`).

---

## Chi tiết từng bước

### 1. Lua: `KL3DUI.AutoAcceptTeam(allowCsv, nowMs)`
- **File:** `lua/kl3d_ui_helpers.lua` (dòng **2270–2352**, đặt ngay sau `KL3DUI.InviteToTeam` và trước `KL3DUI.RunTeamHelper`).
- **Nội dung:**
  - Bọc toàn bộ thân hàm trong `pcall(function() ... end)` để không bao giờ ném lỗi ra ngoài; luôn gán `__KL3D_OUT = kq` và `return kq`.
  - Kiểm tra `Player`, `DataPool`, `Player.AgreeJoinTeam`, `DataPool.GetInviteTeamCount`, `DataPool.GetInviteTeamMemberInfo` trong `pcall`. Thiếu bất kỳ đối tượng/hàm nào → trả `"LOI|thieu ham " .. table.concat(missing, ",")`.
  - Kiểm tra `KL3DUI.IsDead()` → `"BO_QUA|dang chet"`.
  - Kiểm tra đã có đội: `DataPool.GetTeamMemberCount` là function (trong `pcall`) và trả số `> 0` → `"BO_QUA|da co doi"`.
  - Gọi `DataPool:GetInviteTeamCount()` trong `pcall`: lỗi → `"LOI|GetInviteTeamCount"`; `cnt <= 0` → `"KHONG_CO"`.
  - Tách `allowCsv` theo dấu `,` bằng `string.find(s, ",", p, true)`, `Trim` từng tên, bỏ tên rỗng, lưu `allow[ten] = true` (so khớp nguyên tên, phân biệt hoa thường, không dùng `GL`/`MatchAny`).
  - Duyệt `i = 0 .. lim - 1` (`lim = cnt > 10 and 10 or cnt`), gọi `DataPool:GetInviteTeamMemberInfo(i, 0)` trong `pcall`, `Trim(tostring(nm or ""))`. Ghi nhớ `firstName` (tên người mời đầu tiên đọc được khác rỗng). Gặp `nm ~= ""` và `allow[nm]` thì gọi `Player:AgreeJoinTeam(i)` trong `pcall` → `"OK|" .. nm` (nếu ok) hoặc `"LOI|AgreeJoinTeam"` (nếu lỗi), dừng ngay ở lời mời khớp đầu tiên.
  - Không lời mời nào khớp → trả `"BO_QUA|nguoi la:" .. (firstName or "?")`. Không gọi `RejectJoinTeam`, không đồng ý.
  - Đã rà soát chuẩn **Lua 5.0.1**: không `#`, `%`, `gmatch`, `match`, `...`, không `s:method()` trên chuỗi, không `\` trong chuỗi, không `L[`.

### 2. GUI & AccountContext
- **File:** `src/KL3DAuto.Gui/AccountContext.cs` (dòng **90–93**):
  - Thêm 3 trường runtime cho 46m:
    - `public DateTime TeamAcceptAt = DateTime.MinValue;`
    - `public string TeamStrangerLogged = string.Empty;`
    - `public DateTime TeamAcceptErrAt = DateTime.MinValue;`
- **File:** `src/KL3DAuto.Gui/MainForm.cs`:
  - **Dòng 67:** Khai báo `_cboxPTAccAuto` ngay cạnh `_cboxPTMoiCungMay`.
  - **Dòng 1612–1631:** Tăng chiều cao `TiGroup("Hỗ trợ tổ đội", 114, true, false)` (từ `92` → `114`). Tạo `_cboxPTAccAuto` (`Text = "Tự đồng ý mời đội từ acc trong Auto"`, `Location = new Point(7, 88)`, `AutoSize = true`, `Checked = true`), gán tooltip đúng nguyên văn brief, thêm vào **cuối** `gTeam.Controls.AddRange(...)`.
  - **Dòng 2790–2792 (`SwitchProfile`):** Reset `TeamAcceptAt`, `TeamStrangerLogged`, `TeamAcceptErrAt` khi đổi nhân vật trong cùng cửa sổ game.
  - **Dòng 3634 (`AccountRuntimeConfig`):** Thêm trường `PTAccAuto = true`.
  - **Dòng 3726 (`ReadConfigFromUi`):** Đọc `PTAccAuto = _cboxPTAccAuto.Checked`.
  - **Dòng 3958 (`ReadConfigFromDict`):** Đọc `PTAccAuto = GetB(map, _cboxPTAccAuto, true)`.
  - **Kiểm tra cơ chế lưu/nạp cấu hình & hồ sơ `.ini` cũ:**
    - `BuildControlKeyIndex()` (`MainForm.cs:2125-2148`) tự động sinh khóa `"ui.cboxPTAccAuto"` qua reflection theo tên trường.
    - `CaptureDefaults()` (`MainForm.cs:2243-2249`) chạy sau khi dựng UI: vì `_cboxPTAccAuto.Checked = true` lúc khởi tạo nên `_defaults["ui.cboxPTAccAuto"] = "1"`.
    - `LoadSettings()` (`MainForm.cs:2898, 2909`) khởi tạo mỗi hồ sơ từ `new Dictionary<string, string>(_defaults)` rồi mới ghi đè các khóa có trong `.ini` (cả bản v1 legacy qua `MigrateLegacy` lẫn bản v2). Do đó, hồ sơ `.ini` cũ chưa có khóa `ui.cboxPTAccAuto` sẽ tự giữ `"1"` (mặc định BẬT).
    - `ApplyAccountToUi()` (`MainForm.cs:2360-2367`) cũng gộp từ `_defaults` trước rồi mới phủ `acc.Settings`, nên hiển thị trên UI vẫn là `Checked = true` khi thiếu khóa.
    - Với `.ini` kiểu cũ theo thứ tự ô (`CollectLegacy`), `_cboxPTAccAuto` đặt ở cuối `gTeam.Controls.AddRange(...)` nên không làm lệch chỉ số của các ô cũ (`0..8`).
  - **Dòng 4469–4514 (`TickAccount`, đặt ngay trước `if (!acc.IsAutoEnabled)` ở dòng 4516):**
    - Điều kiện: `cfg.PTAccAuto && !acc.IsDead && acc.UiHelperBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected() && !string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(") && (DateTime.Now - acc.TeamAcceptAt).TotalMilliseconds >= 1000`.
    - Lấy `string others = GetSamePcOtherNames(acc);` — rỗng thì bỏ qua.
    - Gọi `QueryLua("if KL3DUI and KL3DUI.AutoAcceptTeam then KL3DUI.AutoAcceptTeam(" + LuaStr(others) + ", " + now + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end")` trong `try/catch`.
    - Xử lý kết quả:
      - `"OK|..."` → reset `acc.TeamStrangerLogged = string.Empty;` và `AppendLog("[Đội][" + AlarmCharName(acc) + "] đã đồng ý vào đội của " + kq.Substring(3))`.
      - `"BO_QUA|nguoi la:X"` → chỉ log `"[Đội][" + AlarmCharName(acc) + "] lời mời từ " + stranger + ": không phải acc trong Auto, bỏ qua"` khi `stranger != acc.TeamStrangerLogged` rồi lưu `acc.TeamStrangerLogged = stranger`.
      - `"LOI|..."` → chỉ log 1 lần mỗi 5 phút / nhân vật theo `acc.TeamAcceptErrAt`.
      - `"KHONG_CO"`, `"BO_QUA|da co doi"`, `"BO_QUA|dang chet"` → không log.
  - Không thay đổi ô `"Đồng ý lời mời"` cũ (`_cboxPTTuVao`) và `KL3DUI.RunTeamHelper`.
  - Đã rà soát chuẩn **C# .NET 4.0**: không `?.`, không `$"..."`, không `nameof`.

### 3. Changelog
- **File:** `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (cuối file, mục `### 46m. [TEAM] Tự đồng ý lời mời đội từ nhân vật trong Auto (`SUA_LOI/2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md`, 18/12/2026)`).

---

## CÂU HỎI CHO CLAUDE
1. Trong `TickAccount`, dòng `if (!EnsureUiHelpersLoaded(acc)) return;` đang nằm ở dòng 4522 (**sau** `if (!acc.IsAutoEnabled)` ở dòng 4516). Nếu một nhân vật được mở lên ở trạng thái **Tạm dừng ngay từ đầu** (ví dụ G-Login vào game không tự bật auto) và chưa từng bật auto lần nào, thì `acc.UiHelperBootstrapped` vẫn là `false` nên khối 46m sẽ chưa chạy cho đến khi `KL3DUI` được nạp (khi bật auto hoặc thao tác khác). Hiện đã làm đúng điều kiện `acc.UiHelperBootstrapped` trong brief; Claude xem có cần gọi `EnsureUiHelpersLoaded(acc)` trước khối 46m (hoặc giữ nguyên như hiện tại) không?
