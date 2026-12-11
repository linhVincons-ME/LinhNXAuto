# SPEC cho agy: Q bang chậm/treo khi ẩn game + phó bản Ngũ Thần Động không tìm đệ tử
Claude phân tích (11/12 22:2x). agy code. Lua 5.0.1 rules. Ghi changelog sau mục của SPEC_RESET_BO_NHO_TAM.

## Cách ẩn game hiện tại (MainForm.cs ToggleGameWindow ~4979, TickAccount ~3636)
ShowWindow(7 = thu nhỏ) rồi ShowWindow(0 = ẩn) + SetProcessWorkingSetSize(-1,-1) (đẩy RAM game ra đĩa),
mỗi 8 tick ép ẩn lại, mỗi 160 tick nén RAM lại.
Lệnh Lua vẫn chạy (WndProc hook, log vẫn ra đều 3-4 s), nhưng có 2 rủi ro:
1. Game D3D khi bị THU NHỎ thường giảm/ngừng vòng cập nhật (di chuyển, AutoHit, cập nhật đối tượng). Dấu hiệu trong log 11/12:
   - Hà Nhi map 12: 21:41→22:1x act=2 (đang chạy) mà toạ độ đứng yên (171,121); Sandy mở game ra thì nhân vật đã ở cạnh NPC.
   - Tiểu Linh Ngũ Thần Động: 22:09:57→22:16:18 chỉ "DANH_TRAIN Bí Ẩn Khách" 6 phút, không thấy đệ tử; đúng lúc Sandy thao tác GUI (22:16:17) thì thấy đệ tử ngay.
   (Chưa chắc chắn 100% vì log KHÔNG ghi lúc nào game bị ẩn → cần mục C1.)
2. Nén RAM mỗi 160 tick làm game phải nạp lại trang nhớ → khựng/“treo” vài giây mỗi lần, nhất là khi đang đánh.

### C1. Log ẩn/hiện (bắt buộc, để kiểm chứng)
- ToggleGameWindow và chỗ ép ẩn lại trong TickAccount: AppendLog "[Tên] Ẩn game" / "[Tên] Hiện game" (chỉ khi trạng thái đổi).

### C2. Đo game có bị "ngủ" khi ẩn không
- Lua (mỗi 30 s khi acc.GameHidden): đọc đồng hồ của game (vd `GetTickCount` hoặc hàm thời gian game dùng trong UI; agy tìm hàm có sẵn)
  và Player:GetPos(); log "[Tên] Ẩn: game tick +X ms / thực +30000 ms, vị trí đổi Y ô, act=…".
- Nếu game tick < 50% thời gian thực, hoặc act=2 mà vị trí không đổi 2 lần liên tiếp → log "Game ngủ khi ẩn".

### C3. Cách ẩn mới không thu nhỏ (tuỳ chọn trong GUI, MẶC ĐỊNH BẬT)
- Checkbox mới ở CUỐI group Tiện ích: "Ẩn game kiểu không thu nhỏ (giữ game chạy đủ nhịp)".
- Khi bật: thay ShowWindow(7)+ShowWindow(0) bằng: lưu vị trí cũ, SetWindowPos(hwnd, -32000, -32000, giữ kích thước, SWP_NOACTIVATE|SWP_NOZORDER)
  + đặt WS_EX_TOOLWINDOW để ẩn khỏi taskbar. Hiện lại: trả vị trí/kiểu cũ. KHÔNG gọi ShowWindow(7).
- Bỏ nén RAM định kỳ (160 tick) khi đang Q bang/đánh; chỉ nén 1 lần lúc ẩn.
- Giữ cách cũ khi tắt checkbox (để so sánh).

## Ngũ Thần Động: có đệ tử nhưng Auto chỉ đánh quanh chỗ vào
- Log 22:09:57 vào (14,40); 22:16:18 thấy "Đệ tử của Tinh Túc" tại (17,20), cách chỗ vào ~20 ô.
- mod_q_bang.lua ~1641: PB_KT_NO_PATROL = {"Ngũ Thần Động"} (do Claude đề xuất 10/12 khi lần đó không có đệ tử) → sai cho lần này.
### Sửa D1
- Ngũ Thần Động vẫn đánh quanh chỗ vào TRƯỚC, nhưng nếu 60 s không thấy đệ tử (quét bán kính 60 như log 1939) thì
  chuyển sang tuần tra 5 điểm KhuyechTruong nhân hệ số theo kích thước map (map 64x64 → các điểm 16/32/48 dùng được nguyên).
- Thấy đệ tử thì làm như Trường võ (nói chuyện / hộ tống).

## Kiểm thử
1. luac -p + quét Lua 5.0.
2. Sandy: ẩn game kiểu mới khi Q bang → log C2 cho thấy game tick ≈ thực, nhân vật vẫn chạy/đánh.
3. So với ẩn kiểu cũ (tắt checkbox) để xác nhận nguyên nhân.
4. Ngũ Thần Động: sau ≤60 s không thấy đệ tử thì đi tuần tra, tìm thấy và hộ tống.
