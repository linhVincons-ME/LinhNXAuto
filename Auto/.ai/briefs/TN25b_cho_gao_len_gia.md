# BRIEF cho agy: TN-25b (bổ sung TN-25, câu trả lời cuối 15/12 15:01)

CHỈ sửa `lua/modules/mod_thuong_nhan.lua` và changelog. Không chạy lệnh terminal. Lua 5.0.1, không thêm upvalue cho `Step`.

1. Lượt về (mua ở thành bạn): món đích đang ở mức THẤP => ĐỨNG CHỜ tại NPC tới khi giá lên mức giữa/cao. KHÔNG mua món kế tiếp, KHÔNG đi tay không. Bỏ hẳn `C.BackLowAction` và nhánh "KE": món đích luôn là món có mức cao nhất toàn shop, rồi mới xét mức thấp. Đặt `st.waitMainReason = "gia thap"`; mở lại shop mỗi `REOPEN_MS`; log mỗi 5 phút: "Thương nhân: chờ <tên món> lên giá (đang mức thấp)". Thứ tự xét: tiền đã đầy phiếu + túi rỗng => về; cash < giá => đi luôn; mức thấp => chờ; hết hàng => chờ.
2. Lượt đi (thành mình): không xét mức thấp, mua món đích ở mọi mức.
3. Giá lạ (không có trong `PRICE_LEVELS`): log "TN-25 gia la <giá> tai <scene>" (1 lần mỗi giá mỗi lượt mở shop), coi là mức GIỮA: `PricePeak` = max(giá cao nhất từng thấy của def, giá hiện tại x 9450/7140 làm tròn). `PriceIsLow` = false.
4. Changelog: chuyển nội dung 45w thành phần "Bổ sung TN-25" nằm trong mục 45v (không để mục 45w riêng), ghi cả các điểm trên.

Cuối cùng in đã sửa dòng nào, "CÂU HỎI CHO CLAUDE".
