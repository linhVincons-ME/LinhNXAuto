# Brief cho agy: mục 46l, sửa mời đội (hàm `InviteTeam` toàn cục không tồn tại)

Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md` (mục 3 bảng hàm thật).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Chỉ sửa `lua/kl3d_ui_helpers.lua`, `src/KL3DAuto.Gui/MainForm.cs`, thêm changelog. Không đụng `bin/`. Có gì không rõ, ghi "CÂU HỎI CHO CLAUDE" trong `.ai/briefs/TEAM_46l_bao_cao.md`.

Lua 5.0.1: không `#`, `%`, `gmatch`, `match`, `...`, `s:method()` trên chuỗi; chuỗi không chứa `\`. C# .NET 4.0: không `?.`, `$"..."`, `nameof`.

## 1. Hàm Lua dùng chung (`lua/kl3d_ui_helpers.lua`, đặt ngay TRƯỚC `function KL3DUI.RunTeamHelper`)

```lua
--- 46l: Mời vào tổ đội bằng hàm thật của game. name = tên nhân vật (mã game); rỗng/nil = mời mục tiêu đang chọn.
--- Trả về chuỗi "OK|<hàm>" hoặc "LOI|<lý do>" và gán __KL3D_OUT.
function KL3DUI.InviteToTeam(name)
```
Thứ tự:
1. `name = name and tostring(name) or ""`, bỏ khoảng trắng hai đầu bằng `Trim`.
2. Có tên:
   a. Nếu `Friend ~= nil` và (đọc trong `pcall`) `type(Friend.InviteTeam) == "function"`: `local ok = pcall(function() Friend:InviteTeam(name) end)`; ok → kết quả `"OK|Friend:InviteTeam"`.
   b. Không được thì nếu `Target ~= nil` và `type(Target.SendTeamRequest) == "function"`: `pcall(function() Target:SendTeamRequest(name) end)`; ok → `"OK|Target:SendTeamRequest"`.
   c. Không được → `"LOI|khong co Friend:InviteTeam/Target:SendTeamRequest"` (nếu có hàm mà pcall lỗi thì ghi kèm thông báo lỗi ngắn).
3. Không tên: chỉ dùng `Target:SendTeamRequest()` (không tham số, mời mục tiêu đang chọn) theo cùng kiểu kiểm tra + pcall → `"OK|Target:SendTeamRequest(muc tieu)"`, không có → `"LOI|khong co Target:SendTeamRequest"`.
4. `__KL3D_OUT = kq` và `return kq`.
KHÔNG dùng `Target:SendTeamApply` (đó là xin vào đội). KHÔNG gọi hàm toàn cục `InviteTeam`, `GetCurrentSelectName`.

## 2. Thay các chỗ gọi cũ
5. `KL3DUI.RunTeamHelper` mục 3: thay điều kiện `type(InviteTeam) == "function"` bằng `KL3DUI.InviteToTeam ~= nil`, và `pcall(InviteTeam, rawName)` bằng `KL3DUI.InviteToTeam(rawName)` (đã tự pcall bên trong). Giữ nguyên phần còn lại.
6. `MainForm.cs` `MenuInviteToTeam` (menu chuột phải 46k): chuỗi Lua thành
   `"if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam(" + LuaStr(target.CharName) + ") else __KL3D_OUT='LOI|chua nap KL3DUI' end"` gọi qua `QueryLua`; kết quả rỗng → `"LOI|khong co ket qua"` (không còn mặc định "OK"). Giữ nguyên log `[Menu][L] Mời vào đội (R) => <kq>` và Timer 300 ms.
7. Nút "Mời đội" thanh nhanh (`MainForm.cs` ~dòng 518): mời mục tiêu đang chọn của nhân vật đang chọn (`ActiveAccount`):
   - Không có nhân vật / chưa nạp Core + helpers (`IsAccountReadyForLua`) → `LogT("Mời đội: chưa chọn nhân vật / chưa nạp Core")`.
   - Ngược lại `QueryLua("if KL3DUI and KL3DUI.InviteToTeam then KL3DUI.InviteToTeam('') else __KL3D_OUT='LOI|chua nap KL3DUI' end")`, bọc try/catch, rồi `LogT("Mời đội (mục tiêu đang chọn) => " + kq)`.
   - Sửa câu tooltip thành `"Mời mục tiêu đang chọn (người chơi) vào tổ đội. Mời nhân vật khác trong Auto: chuột phải dòng nhân vật > Mời vào đội của."`. Sửa chú thích cũ "InviteTeam có trong bảng Lua API" cho đúng.

## 3. Changelog
8. Thêm cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục `### 46l. [TEAM] Sửa mời đội: dùng Friend:InviteTeam / Target:SendTeamRequest (`SUA_LOI/2026-12-18_REVIEW_46L_MOI_DOI.md`, 18/12/2026)`: nguyên nhân, 3 chỗ sửa, hàm mới.

## Báo cáo
`.ai/briefs/TEAM_46l_bao_cao.md`: từng bước, file + dòng; "CÂU HỎI CHO CLAUDE".
