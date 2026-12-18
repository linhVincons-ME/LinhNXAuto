# REVIEW 46l: lỗi "không có InviteTeam" khi mời đội

- Ngày: 2026-12-18. Người dò: Claude (máy công ty). Sandy báo 16:30: menu chuột phải (46k) log `[Menu][ZzTiểuLinhzZ] Mời vào đội (ZzHàNhizZ) => LOI|khong co InviteTeam`.

## 1. Nguyên nhân
Code gọi hàm toàn cục `InviteTeam(name)`. Trong Kiếm Long, `InviteTeam` KHÔNG phải hàm toàn cục mà là **phương thức của bảng `Friend`**. Cùng lỗi ở 3 chỗ: menu chuột phải 46k (`MenuInviteToTeam`), nút "Mời đội" ở thanh nhanh (`MainForm.cs` ~dòng 518, còn gọi thêm `GetCurrentSelectName` không có trong bảng API), và `KL3DUI.RunTeamHelper` mục 3 "Tự lập đội & mời acc cùng máy" (lâu nay không mời được ai).

## 2. Cách dò (chỉ đọc, không gọi thử trong game)
- `REA/KiemLong/kl3d_lua_apis.txt`: có tên `InviteTeam`, `SendTeamRequest`, `SendTeamApply`, `AgreeJoinTeam`, `SendAgreeJoinTeam_TeamMemberInvite`...
- `REA/KiemLong/dec_0x48b7b8.json` (bản exe cũ): `InviteTeam` được đăng ký trong khối hàm của bảng `Friend` (cùng `IsPlayerIsFriend`, `CallOf`, `ViewFeel`); `SendTeamRequest`, `SendTeamApply` thuộc bảng `Target`.
- Exe hiện tại (`KL3DClient.exe` sha256 95b881d8…, khác bản REA) đã đổi địa chỉ, nên tìm lại theo chuỗi tên: `InviteTeam` → hàm 0x004D8060; `SendTeamRequest` → 0x004BF570; `SendTeamApply` → 0x004BF3B0. Dịch ngược bằng Ghidra headless (dự án tạm, không phân tích, không sửa file game).
- `Interface.axp` bị nén/mã hoá nên không đọc được script UI; iAuto không cần tới vì đã đọc được mã máy.

## 3. Hàm thật
| Lời gọi Lua | Tham số | Làm gì |
|---|---|---|
| `Friend:InviteTeam(ten)` | tham số 2 là chuỗi tên (tối đa 29 byte, mã game) | dựng gói mời tổ đội của game (vtable 0x60E31C) với tên và gửi qua hàm mạng của game. **Không cần đứng gần.** Không phải chuỗi thì không làm gì. |
| `Target:SendTeamRequest(ten)` | có chuỗi tên | gửi cùng gói mời như trên theo tên. |
| `Target:SendTeamRequest()` | không tham số | mời **mục tiêu đang chọn** (chỉ khi mục tiêu là người chơi). |
| `Target:SendTeamApply(ten)` / `()` | như trên | **xin vào đội** của người đó (gói khác 0x60E340), không phải mời. |
| `Player:AgreeJoinTeam(0)` | | đồng ý lời mời (đang dùng ở ô Tự đồng ý lời mời). |

Đều là hàm của game, chạy trên luồng game, gói tin do game dựng (đúng CLAUDE.md mục 1, 2). Tên truyền từ GUI qua `LuaStr` đã được mã hoá VISCII khi gửi Lua (`KL3DMemory.LuaEncoding`), nên không cần `ToGame`.

## 4. Sửa (giao agy, mục 46l)
- Thêm `KL3DUI.InviteToTeam(name)`: có tên → `Friend:InviteTeam(name)`, dự phòng `Target:SendTeamRequest(name)`; tên rỗng → `Target:SendTeamRequest()` (mời mục tiêu đang chọn). Trả `OK|<hàm>` hoặc `LOI|<lý do>`.
- Menu chuột phải, nút Mời đội thanh nhanh, `RunTeamHelper` đều gọi hàm này.
- Người được mời ở xa: không cần xử lý riêng vì mời theo tên.

## 5. Kết quả kiểm tra
- Diff agy đúng brief: thêm `KL3DUI.InviteToTeam` trước `RunTeamHelper`; `RunTeamHelper` mục 3, menu chuột phải (`MenuInviteToTeam`) và nút Mời đội thanh nhanh đều gọi hàm này; kết quả rỗng giờ log `LOI|khong co ket qua` thay vì `OK`.
- Biên dịch `kl3d_ui_helpers.lua` bằng `LuaPlus.dll` của game: sạch.
- Giả lập 9 ca, đều đạt: có `Friend:InviteTeam` → dùng nó (tên đã cắt khoảng trắng); không có `Friend` → `Target:SendTeamRequest(tên)`; `Friend:InviteTeam` báo lỗi → chuyển sang Target; không có hàm nào → `LOI|...`; tên rỗng/nil → `Target:SendTeamRequest()` mời mục tiêu; tên rỗng mà không có Target → `LOI`; đọc `Friend.InviteTeam` bị lỗi → không sập, chuyển Target; `RunTeamHelper` tự lập đội rồi mời đủ 2 tên.
- Chạy lại giả lập cũ (FightStep 46i, MenuMount 46k): vẫn đạt.
- Build GUI ra file riêng (Auto đang mở nên không ghi đè `bin`): 0 lỗi, không có cảnh báo mới.
- Cần Sandy thử trong game: chuột phải nhân vật > Mời vào đội của > chọn trưởng đội; bên kia phải nhận được lời mời. Nút Mời đội thanh nhanh: chọn một người chơi làm mục tiêu rồi bấm.
