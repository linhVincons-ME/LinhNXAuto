# Brief cho agy: mục 46m, tự đồng ý lời mời đội từ nhân vật trong Auto

Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md` (bảng hàm mục 1).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Chỉ sửa `lua/kl3d_ui_helpers.lua`, `src/KL3DAuto.Gui/MainForm.cs`, thêm changelog. Không đụng `bin/`. Có gì không rõ: "CÂU HỎI CHO CLAUDE" trong `.ai/briefs/TEAM_46m_bao_cao.md`.

Lua 5.0.1: không `#`, `%`, `gmatch`, `match`, `...`, `s:method()` trên chuỗi; chuỗi không chứa `\`. C# .NET 4.0: không `?.`, `$"..."`, `nameof`.

## 1. Lua: `KL3DUI.AutoAcceptTeam(allowCsv, nowMs)` (đặt ngay sau `KL3DUI.InviteToTeam`)
1. `allowCsv`: tên các nhân vật đang mở trong Auto, ngăn bằng dấu phẩy (GUI truyền qua `LuaStr`, đã là mã game). Tách bằng `string.find(s, ",", p, true)` như `RunTeamHelper` mục 3, `Trim` từng tên, bỏ tên rỗng, lưu vào bảng `allow[ten] = true` (so khớp NGUYÊN tên, phân biệt hoa thường như game trả về; KHÔNG dùng `GL`/`MatchAny` vì đó là khớp một phần).
2. Trả kết quả (đồng thời gán `__KL3D_OUT`):
   - `Player`/`DataPool` nil, hoặc `DataPool.GetInviteTeamCount` / `DataPool.GetInviteTeamMemberInfo` / `Player.AgreeJoinTeam` không phải function (kiểm trong `pcall`) → `"LOI|thieu ham"` + tên hàm thiếu.
   - `KL3DUI.IsDead()` → `"BO_QUA|dang chet"`.
   - Đã có đội: `DataPool.GetTeamMemberCount` là function và `pcall` trả số > 0 → `"BO_QUA|da co doi"`.
   - `cnt = tonumber(DataPool:GetInviteTeamCount()) or 0` (trong pcall); lỗi → `"LOI|GetInviteTeamCount"`; `cnt <= 0` → `"KHONG_CO"`.
   - Lặp `i = 0 .. cnt-1` (tối đa 10): `local okN, nm = pcall(function() return DataPool:GetInviteTeamMemberInfo(i, 0) end)`; `nm = Trim(tostring(nm or ""))`. Gặp `nm ~= ""` và `allow[nm]`: `local ok = pcall(function() Player:AgreeJoinTeam(i) end)`; ok → trả `"OK|" .. nm`; lỗi → `"LOI|AgreeJoinTeam"`. Dừng ở lời mời đầu tiên khớp.
   - Không lời mời nào khớp: trả `"BO_QUA|nguoi la:" .. <tên người mời đầu tiên đọc được, hoặc "?">`. KHÔNG gọi `RejectJoinTeam`, KHÔNG đồng ý.
3. Toàn bộ thân hàm bọc để không bao giờ ném lỗi ra ngoài.

## 2. GUI (`src/KL3DAuto.Gui/MainForm.cs`)
4. Ô mới `_cboxPTAccAuto` = `new CheckBox { Text = "Tự đồng ý mời đội từ acc trong Auto", Location = new Point(7, 88), AutoSize = true, Checked = true }`, khai báo cạnh `_cboxPTMoiCungMay` (dòng ~67). Thêm vào CUỐI `gTeam.Controls.AddRange(...)` (~dòng 1629), tăng chiều cao `TiGroup("Hỗ trợ tổ đội", 92, ...)` thành 114. Tooltip: `"Chỉ nhận lời mời từ nhân vật đang mở trong Auto này (so đúng tên). Không phụ thuộc cài đặt tự đồng ý tổ đội trong game. Người lạ: bỏ qua, không đồng ý, không từ chối."`
5. Cấu hình theo nhân vật: thêm trường `PTAccAuto` vào `AccountRuntimeConfig` (dòng ~3629), đọc `_cboxPTAccAuto.Checked` ở chỗ dựng cfg từ UI (~3718) và `GetB(map, _cboxPTAccAuto, true)` ở chỗ dựng từ hồ sơ (~3949) — MẶC ĐỊNH BẬT cho hồ sơ cũ chưa có khoá. Kiểm tra cơ chế lưu/nạp ô (cách các ô `_cboxPT*` được lưu vào `acc.Settings` / .ini theo thứ tự ô); ô mới đặt cuối nhóm nên không lệch thứ tự. Nếu cơ chế nạp đặt `Checked=false` khi .ini cũ thiếu khoá thì làm sao cho mặc định vẫn là bật, ghi rõ trong báo cáo.
6. Gọi định kỳ trong `TickAccount`, đặt NGAY TRƯỚC khối `if (!acc.IsAutoEnabled)` (~dòng 4462) để chạy cả khi Tạm dừng:
   - Điều kiện: `cfg.PTAccAuto && !acc.IsDead && acc.UiHelperBootstrapped && acc.Mem != null && acc.Mem.IsCoreInjected()` và đang trong game (`!string.IsNullOrEmpty(acc.CharName) && !acc.CharName.StartsWith("(")`), khoảng 1 s/lần: dùng mốc thời gian riêng `acc.TeamAcceptAt` (thêm `public DateTime TeamAcceptAt = DateTime.MinValue;` vào `AccountContext.cs` — được phép sửa file này cho trường đó) và chỉ chạy khi `(DateTime.Now - acc.TeamAcceptAt).TotalMilliseconds >= 1000`.
   - `string others = GetSamePcOtherNames(acc);` rỗng thì bỏ qua.
   - `kq = acc.Mem.QueryLua("if KL3DUI and KL3DUI.AutoAcceptTeam then KL3DUI.AutoAcceptTeam(" + LuaStr(others) + ", " + now + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end")` trong try/catch.
   - `kq` bắt đầu `"OK|"` → `AppendLog("[Đội][" + AlarmCharName(acc) + "] đã đồng ý vào đội của " + <phần sau OK|>)`.
   - `kq` bắt đầu `"BO_QUA|nguoi la:"` → log `"[Đội][tên] lời mời từ X: không phải acc trong Auto, bỏ qua"` CHỈ 1 lần cho mỗi X (lưu X cuối đã log vào `acc.TeamStrangerLogged`, trường string mới trong AccountContext; đổi X mới log lại).
   - `"LOI|..."` → log 1 lần mỗi 5 phút / nhân vật (dùng thêm trường `acc.TeamAcceptErrAt`). `KHONG_CO`, `BO_QUA|da co doi`, `BO_QUA|dang chet` → không log.
7. Không đổi hành vi ô "Đồng ý lời mời" cũ và `RunTeamHelper`.

## 3. Changelog
8. Thêm cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục `### 46m. [TEAM] Tự đồng ý lời mời đội từ nhân vật trong Auto (`SUA_LOI/2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md`, 18/12/2026)`.

## Báo cáo
`.ai/briefs/TEAM_46m_bao_cao.md`: từng bước, file + dòng; "CÂU HỎI CHO CLAUDE".
