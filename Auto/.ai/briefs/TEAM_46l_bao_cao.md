# Báo cáo thực hiện mục 46l — Sửa mời đội (`TEAM_46l_moi_doi.md`)

- **Ngày:** 2026-12-18
- **Phạm vi thực hiện:** Chỉ đọc / tìm / sửa file (`lua/kl3d_ui_helpers.lua`, `src/KL3DAuto.Gui/MainForm.cs`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`). Không chạy lệnh terminal, không đụng `bin/`.

## Chi tiết từng bước đã làm

1. **Đọc tài liệu trước khi sửa:**
   - `CLAUDE.md` (quy tắc Lua 5.0.1, quy tắc dự án).
   - `SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md` (mục 3 bảng hàm thật: `Friend:InviteTeam(ten)`, `Target:SendTeamRequest(ten)`, `Target:SendTeamRequest()`, không dùng `Target:SendTeamApply`).

2. **Thêm hàm `KL3DUI.InviteToTeam(name)` (`lua/kl3d_ui_helpers.lua`, dòng 2209–2268):**
   - Đặt ngay trước `function KL3DUI.RunTeamHelper` (dòng 2270).
   - Chuẩn hoá tên bằng `Trim(name and tostring(name) or "")`.
   - Có tên (`name ~= ""`):
     - Kiểm tra `Friend ~= nil` và `type(Friend.InviteTeam) == "function"` trong `pcall`, gọi `pcall(function() Friend:InviteTeam(name) end)` → thành công trả `"OK|Friend:InviteTeam"`.
     - Nếu chưa thành công, kiểm tra `Target ~= nil` và `type(Target.SendTeamRequest) == "function"` trong `pcall`, gọi `pcall(function() Target:SendTeamRequest(name) end)` → thành công trả `"OK|Target:SendTeamRequest"`.
     - Nếu vẫn chưa thành công → `"LOI|khong co Friend:InviteTeam/Target:SendTeamRequest"` (nếu có hàm mà `pcall` lỗi thì nối thêm thông báo ngắn đã lọc bằng `SafeStr`).
   - Không tên (`name == ""`):
     - Chỉ kiểm tra `Target ~= nil` và `type(Target.SendTeamRequest) == "function"` trong `pcall`, gọi `pcall(function() Target:SendTeamRequest() end)` → thành công trả `"OK|Target:SendTeamRequest(muc tieu)"`.
     - Không có hoặc lỗi → `"LOI|khong co Target:SendTeamRequest"` (kèm lỗi ngắn nếu `pcall` lỗi).
   - Luôn gán `__KL3D_OUT = kq` và `return kq`.
   - Không dùng `Target:SendTeamApply`, `InviteTeam`, `GetCurrentSelectName`. Đạt chuẩn Lua 5.0.1 (không `#`, `%`, `gmatch`, `match`, `...`, `s:method()` trên chuỗi, không `\` trong chuỗi, không `L[`).

3. **Sửa `KL3DUI.RunTeamHelper` mục 3 (`lua/kl3d_ui_helpers.lua`, dòng 2345–2362):**
   - Thay `if canInv and type(InviteTeam) == "function" then` (dòng 2345) bằng `if canInv and KL3DUI.InviteToTeam ~= nil then`.
   - Thay `pcall(InviteTeam, rawName)` (dòng 2359) bằng `KL3DUI.InviteToTeam(rawName)`.
   - Giữ nguyên toàn bộ phần còn lại của `RunTeamHelper`.

4. **Sửa `MenuInviteToTeam` (`src/KL3DAuto.Gui/MainForm.cs`, dòng 6503–6518):**
   - Đổi chuỗi Lua thành `"if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam(" + LuaStr(target.CharName) + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end"` và gọi qua `leader.Mem.QueryLua(lua)`.
   - Khi kết quả rỗng (`string.IsNullOrEmpty(res)`), gán `"LOI|khong co ket qua"` (bỏ mặc định `"OK"`).
   - Giữ nguyên log `[Menu][{0}] Mời vào đội ({1}) => {2}` và `System.Windows.Forms.Timer` 300 ms.

5. **Sửa nút `Mời đội` thanh nhanh (`src/KL3DAuto.Gui/MainForm.cs`, dòng 518–540):**
   - Kiểm tra `ActiveAccount` qua `IsAccountReadyForLua(acc)`: không đạt thì `LogT("Mời đội: chưa chọn nhân vật / chưa nạp Core")` và thoát.
   - Đạt thì gọi `acc.Mem.QueryLua("if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam('') else __KL3D_OUT='LOI|chua nap KL3DUI' end")` trong `try/catch` (rỗng → `"LOI|khong co ket qua"`, ngoại lệ → `"LOI|" + ex.Message`), rồi `LogT("Mời đội (mục tiêu đang chọn) => " + kq)`.
   - Đổi tooltip thành `"Mời mục tiêu đang chọn (người chơi) vào tổ đội. Mời nhân vật khác trong Auto: chuột phải dòng nhân vật > Mời vào đội của."` và cập nhật chú thích phía trên cho đúng (`Target:SendTeamRequest()` qua `KL3DUI.InviteToTeam('')`).
   - Đạt chuẩn C# .NET 4.0 (không dùng `?.`, `$"..."`, `nameof`).

6. **Cập nhật changelog (`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, dòng 2855–2867):**
   - Thêm mục `### 46l. [TEAM] Sửa mời đội: dùng Friend:InviteTeam / Target:SendTeamRequest (`SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md`, 18/12/2026)` ghi rõ nguyên nhân, hàm mới và 3 chỗ sửa.

## CÂU HỎI CHO CLAUDE

Không có câu hỏi phát sinh — yêu cầu trong brief đã rõ ràng và khớp mã nguồn. (Lưu ý kiểm tra: chưa chạy biên dịch Lua 5.0.1 hay build C# .NET 4.0 do brief cấm chạy lệnh terminal.)
