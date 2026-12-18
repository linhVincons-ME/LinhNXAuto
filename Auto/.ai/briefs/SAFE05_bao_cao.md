# Báo cáo agy — SAFE-05 Bước 1 (dò thương khố) — changelog 46e

## 1. Tóm tắt thay đổi
- **`lua/kl3d_ui_helpers.lua`**
  - Thêm `KL3DUI.DIAG_BANK_ENABLED = true` (kèm comment bật/tắt theo quy tắc 12/12), `KL3DUI.DiagBank()` và `KL3DUI.DiagBankCheck()` cùng các hàm phụ nội bộ (`DiagListFuncs`, `DiagBagSnapshot`, `DiagIsSlotLocked`, `DiagItemPrice`, `DiagPickCheapestBagItem`).
  - `KL3DUI.DiagBank()` thực hiện đủ 4 mục của bước 1 (mọi lời gọi bọc `pcall`, không gửi byte thô, chuẩn Lua 5.0.1 không `#`/`%`/`gmatch`/`match`/`...`/`s:method()`/`L[`/`\`):
    1. Kiểm tra `_G["BankTable"]`, `_G["Bank"]` (`type`, `IsInstance`, hàm trực tiếp, `getmetatable(Bank).__index`, thăm dò các hàm dự kiến `SaveMoneyToBank`/`GetMoneyFromBank`/`GetBankMoney`/`EnumItem`/`GetRentBoxNum`/`GetRentBoxInfo`/`Close`/`GetNpcId`/`OpenBank`, và quét `_G` tìm các khoá chứa `bank`).
    2. Kiểm tra `_G["Bank_Env"]` (tồn tại/kiểu, `this`, `EnvVisible("Bank_Env")` và tối đa 12 khoá mẫu).
    3. Log danh sách dòng hội thoại NPC đang mở qua `DataPool:GetNPCEventList_Item` (`i`, `kind`, `t`, `script`, `opt`, `text`) cùng `Quest_Env.vis`, tên NPC và vị trí hiện tại.
    4. Nếu `Bank_Env` tồn tại và `EnvVisible("Bank_Env") == true` (và nhân vật không chết): đếm số ô + tổng số món trong túi trước, chọn 1 món rẻ nhất (ưu tiên `GetPrice() > 0` thấp nhất, không đọc được giá thì lấy món đầu tiên) không khoá (`IsLock`/`IsLocked`), gọi `ActivateBagItem(pick.act, pick.slot)` (đường `Packet_Env` đã tự hiệu chỉnh sẵn), lưu trạng thái chờ kiểm tra vào `KL3DUI._diagBankPending` và phát dấu `DIAG_BANK_PENDING`. Nếu không xác định được thương khố đang mở thì **không** `DoAction`, chỉ log rõ lý do.
  - `KL3DUI.DiagBankCheck()`: chạy sau ~2 s để đếm lại túi trước/sau (`used/max`, `total`, `delta`), so sánh `id`/`sl`/`ten` của slot vừa thử, và log thông báo hệ thống mới từ `KL3DUI._lastSysMsg`.
- **`src/KL3DAuto.Gui/MainForm.cs`**
  - Thêm nút **"Dò thương khố"** vào **CUỐI** nhóm `Khác (LinhNXAuto)` trong `BuildTabTienIch()` (không đụng thứ tự ô `.ini` cũ, giữ nguyên toàn bộ SAFE-01 và SAFE-02).
  - Thêm phương thức `DiagBank()` gọi `KL3DUI.DiagBank()` qua `QueryLua` (có kiểm tra hot-reload Lua trước khi gọi), in từng dòng vào log GUI + file log; nếu nhận `DIAG_BANK_PENDING`, chạy một `Timer` 2200 ms (không chặn luồng game) rồi gọi `KL3DUI.DiagBankCheck()` để log kết quả trước/sau.
- **`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`**
  - Thêm mục `### 46e. [SAFE-05 bước 1] ...` ở cuối file (sau 46d), kèm hướng dẫn 2 lần bấm cho Sandy chạy thử trong game.
- Không tạo file `PHANTICH` kết quả dò (chờ log thật trong game). Không chạy lệnh terminal.

## 2. CÂU HỎI CHO CLAUDE
1. **Cách kiểm tra cửa sổ thương khố đang mở nếu `Bank_Env` không tồn tại hoặc dùng tên khác:** Hiện `DiagBank` chỉ gọi `DoAction` khi `EnvVisible("Bank_Env") == true` để đảm bảo an toàn tuyệt đối (không bấm nhầm đồ khi thương khố chưa mở). Sau khi Sandy bấm lần 1, nếu log mục `1c. _G *bank*` cho thấy game dùng tên khung khác (VD `Bank2_Env` hoặc tương tự), ta có cần sửa lại điều kiện nhận diện khung ở bước 1 trước khi thử lần 2 không?
2. **Thứ tự thử phương thức `Packet_Env` khi `ActivateBagItem` chưa tự hiệu chỉnh:** Nếu Sandy bấm "Dò thương khố" ngay sau khi vào game mà chưa từng ăn thuốc (`KL3DUI._useConfirmed == false`), `ActivateBagItem` sẽ thử từ `USE_METHODS[1]` (`goc:DoAction`, yêu cầu túi đồ đang mở để tìm nút trong `Packet_Env`) rồi mới tới `tam:DoAction`. Nếu túi đồ đang đóng hoặc `DoAction` cần `DoSubAction` (chuột phải) thay vì `DoAction` (chuột trái) để cất vào thương khố, bước 2 ta có nên tách cách bấm riêng cho thương khố giống `RightClickBagItem` của phần bán hàng không?
3. **Bắt chuỗi thông báo `GCBankAddItemHandler_Info_Item_Save_To_Bank_Ok`:** Hiện `KL3DUI.HookSysMsg()` bọc 3 hàm `PushDebugMessage`, `ShowSystemInfo`, `ShowSystemTipInfo`. Nếu game hiển thị thông báo cất thương khố qua sự kiện/kênh chat hệ thống khác (không đi qua 3 hàm trên), từ log bước 1 ta có thể xác nhận dựa vào biến động túi (`used`/`total`/slot) và hỏi thêm Sandy chụp/chép dòng thông báo trong khung chat hệ thống không?
