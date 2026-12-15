# BRIEF cho agy: BTD-3 sửa 2 lỗi thấy trong log chạy thật 15/12 10:59-11:07 (mục 45q)

Thư mục gốc: `Auto/`. Chỉ sửa `lua/modules/mod_tang_bao_do.lua` + changelog. Lua 5.0.1, không chạy lệnh terminal, không build, không commit, không đụng `bin/`. Auto đang chạy và tự nạp lại Lua: ghi trọn vẹn 1 lần, đúng cú pháp.

## 1. Auto tự tắt ngay sau khi dùng Trừng ác lệnh
- Log: `11:01:47 Tàng Bảo Đồ: DỪNG (BTD_DUNG_LENH).` và lặp lại 11:07:25.
- GUI (`MainForm.cs`) coi mọi trạng thái bắt đầu bằng `BTD_DUNG` là DỪNG rồi bỏ tích ô. `BTD_DUNG_LENH` và `BTD_DUNG_LENH_LAI` (nghĩa là "dùng lệnh") trùng tiền tố.
- Sửa: đổi thành `BTD_XAI_LENH` và `BTD_XAI_LENH_LAI`. Chỉ `Stop()` được trả chuỗi bắt đầu bằng `BTD_DUNG`. Rà cả file để chắc không còn trạng thái nào khác (kể cả ghép chuỗi `"BTD_" .. x`) bắt đầu bằng `BTD_DUNG`.

## 2. Nhầm hội thoại của dịch trạm là của Ngô Giới
- Log 11:04:21: đang ở Lạc Dương (map 0) trên đường về trả Q, dịch trạm mở hội thoại (script 990010), module báo `trả Q: không thấy dòng 229020 (lần 1/3)` rồi đóng khung đó.
- Nguyên nhân: `TalkToNgoGioi` trả `"OPEN"` ngay khi có bất kỳ khung hội thoại nào đang mở. Nhiều lần như vậy sẽ `Stop("KHONG_TRA_DUOC")` / `Stop("KHONG_NHAN_DUOC")` oan.
- Sửa: chỉ trả `"OPEN"` khi đang ở Tô Châu (`Q.InScene(1)`) và cách vị trí Ngô Giới đã biết tối đa 6 ô. Ngoài trường hợp đó thì KHÔNG đóng khung (dịch trạm đang dùng), tiếp tục gọi `MoveTo` như thường.
- Thêm: khung mở gần Ngô Giới nhưng không có dòng script 1058 lẫn 229020 (NPC khác) thì đóng khung và nói chuyện lại, không tính vào `acceptMiss` / `returnRetry`, tối đa 5 lần rồi mới tính như cũ.

## Changelog
Thêm 1 dòng "Sửa sau chạy thật (BTD03c)" vào mục 45q.

In hàm đã sửa và mục "CÂU HỎI CHO CLAUDE".
