# SPEC MENU-01: Menu chuột phải trên danh sách nhân vật (46k)

Sandy duyệt 18/12 16:14. Tham khảo menuListView của iAuto (2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md mục 5). agy code, Claude review.

## 1. Phạm vi
ContextMenuStrip cho _lvChars. CHỈ gồm:
1. Hiện game / Ẩn game: ToggleGameWindow(acc, false/true).
2. Đưa ra giữa màn hình: hiện nếu đang ẩn, rồi đặt cửa sổ vào giữa WorkingArea màn hình chứa nó.
3. Lên ngựa / Xuống ngựa: Lua KL3DUI.IsMounted/ToggleMount, xuống dự phòng GAutoAdapter.DispelRide.
4. Xuất pet / Thu pet: KL3DUI.EnsurePet(idx,0) / KL3DUI.RecallPet().
5. Mời vào đội của ► (nhân vật khác): trưởng đội gọi InviteTeam(tên dòng).
6. Thoát + đăng nhập lại: KL3DUI.ExitToServer(), G-Login đăng nhập lại.
KHÔNG làm: mua shop KNB/Thông Bảo, Gift Code, Debug, Split View, triệu tập, Lục Phù, Select Server, Quit đơn. KHÔNG gửi gói byte thô. Lệnh trong game chạy qua acc.Mem.ExecuteLua/QueryLua, bọc pcall.

## 2. Hành vi chung
- Chuột phải lên dòng chưa chọn: bỏ chọn dòng khác, chọn dòng đó. Lên dòng đã chọn: giữ nhóm đang chọn. Chỗ trống: không mở menu.
- Lệnh áp cho tất cả dòng đang chọn (cách lấy danh sách như ToggleSelectedGames), trừ mục 5.
- Mục 3,4,5,6 mờ nếu không dòng nào có Mem.IsCoreInjected() && UiHelperBootstrapped; nhân vật chưa sẵn sàng thì bỏ qua, log "[Menu][tên] bỏ qua: chưa nạp Core".
- Mỗi lệnh log 1 dòng "[Menu][tên] <lệnh> => <kết quả>".
- Không thêm ô cấu hình, không lưu gì vào profile.
- Thêm vào tooltip _lvChars: "Chuột phải = menu nhanh (ẩn/hiện, ngựa, pet, mời đội, thoát + đăng nhập lại)."

## 3. Chi tiết
3.1 Hai mục riêng "Hiện game", "Ẩn game" (không đảo trạng thái).
3.2 Đưa ra giữa: GameHidden thì ToggleGameWindow(acc,false) trước; IsIconic thì ShowWindow(hwnd,9); GetWindowRect + Screen.FromHandle(hwnd).WorkingArea; SetWindowPos(hwnd, IntPtr.Zero, x, y, 0, 0, SWP_NOSIZE|SWP_NOZORDER); SetForegroundWindow.
3.3 Hàm Lua mới trong lua\kl3d_ui_helpers.lua cạnh KL3DUI.ToggleMount:
```lua
function KL3DUI.MenuMount(want)
    if KL3DUI.IsDead() then __KL3D_OUT = "BO_QUA|dang chet" return end
    local m = KL3DUI.IsMounted()
    if want == 1 and m then __KL3D_OUT = "BO_QUA|da cuoi" return end
    if want == 0 and not m then __KL3D_OUT = "BO_QUA|dang di bo" return end
    local ok, why = KL3DUI.ToggleMount()
    if ok then __KL3D_OUT = "OK|" .. tostring(why) return end
    if want == 0 and GAutoAdapter and GAutoAdapter.DispelRide then
        __KL3D_OUT = "OK|" .. tostring(GAutoAdapter.DispelRide()) return
    end
    __KL3D_OUT = "LOI|" .. tostring(why)
end
```
GUI: QueryLua("if KL3DUI and KL3DUI.MenuMount then KL3DUI.MenuMount(1) else __KL3D_OUT='LOI|chua nap KL3DUI' end"). Lên ngựa OK thì log thêm "đang niệm ~2,5 s, auto di chuyển có thể cắt ngang". Lua 5.0: không #, %, ..., s:method() trên chuỗi.
3.4 Xuất pet: idx = pet chọn trong ô Xuất Pet của chính nhân vật đó (cấu hình đã nạp của acc); "Không xuất" thì pet 0. Thu pet: RecallPet. Nếu đang bật tự xuất (XuatPet>=0) mà Thu pet: vẫn thu, log "Auto đang bật Xuất Pet nên sẽ xuất lại; đổi ô Xuất Pet thành Không xuất nếu muốn thu hẳn." PetCount()==0: log "không có pet".
3.5 Submenu liệt kê nhân vật khác đang mở và đã nạp Core; trống thì mục mờ "(không có nhân vật khác)". Chọn trưởng đội L: với mỗi dòng chọn R khác L, chạy trên L: pcall(function() if type(InviteTeam)=='function' then InviteTeam(<LuaStr(R.CharName)>) end end), cách nhau 300 ms bằng Timer/BeginInvoke, KHÔNG Thread.Sleep trên luồng giao diện. Bên nhận đồng ý thủ công. Dò (chỉ đọc) xem bảng Lua API có hàm đồng ý lời mời đội không (AgreeTeam/AcceptTeam/TeamInvite...): chỉ ghi tên vào review, không thêm tự đồng ý.
3.6 Hộp xác nhận "Thoát N nhân vật về màn chọn server rồi đăng nhập lại?". Mục mờ với dòng không có G-Login tự đăng nhập lại (HasAutoRelogForPid false), tooltip "Cần profile G-Login bật Tự đăng nhập lại"; chọn nhiều thì bỏ qua dòng đó có log. Gọi QueryLua("if KL3DUI and KL3DUI.ExitToServer then KL3DUI.ExitToServer() else __KL3D_OUT = 'LOI|chua nap KL3DUI' end"). Đặt acc.ManualExitAt = Environment.TickCount (trường mới AccountContext). Trong 3 phút: NotifyDisconnected không báo động (không âm thanh, không dòng đỏ), chỉ log "[Menu][tên] đang thoát theo lệnh, bỏ qua báo mất kết nối"; không đặt IdleExitRequestedAt (không Process.Kill 30 s); không cộng _idleExitCount. G-Login đăng nhập lại theo thời gian chờ sẵn có, tự chạy tiếp theo ô SAFE-02 như thường.

## 4. Kiểm tra
1. luac LuaPlus.dll (hoặc 5.0.3) kl3d_ui_helpers.lua sạch.
2. Build GUI file riêng: 0 lỗi, không cảnh báo mới.
3. Giả lập MenuMount 6 ca: chết; want=1 đã cưỡi; want=0 đi bộ; ToggleMount OK; ToggleMount lỗi want=1 -> LOI; lỗi want=0 -> DispelRide.
4. Đọc code: chuột phải dòng chưa chọn/đã chọn/chỗ trống; mục mờ đúng; không Thread.Sleep luồng giao diện; ManualExitAt chặn báo động 3 phút rồi tự hết.
5. Sandy thử trong game sau Build_Auto.bat.

## 5. Ghi nhận
Mục 46k trong THAY_DOI_VA_SUA_LOI.md, 1 dòng README.md. Chưa commit, không git add -A.
