# BRIEF cho agy: TN-24b (sửa sau soát)

CHỈ sửa `lua/modules/mod_thuong_nhan.lua` (hàm `ModThuongNhan.Step`) và bổ sung 1 dòng vào mục 45v đã có trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal, không đụng tệp khác. Lua 5.0.1.

Lỗi (mô phỏng được, 1000 chuyến qua lại): phiếu đã đầy (cash >= fullNeed), trong túi còn hàng MUA Ở THÀNH MÌNH và ở thành bạn giá bán <= giá mua. Ở thành bạn `SellGoods` trả waiting=false nên đổi chiều BACK, về thành mình lại đổi chiều GO, lặp mãi.

Sửa: ở thành bạn (scene == friend), sau bước bán, nếu đọc lại NoteMoney thấy phiếu đã đầy mà túi còn món có `ModThuongNhan.ItemOrigin(...) == home` thì đứng chờ tại thành bạn giống nhánh chờ ở thành mình: log mỗi 5 phút "còn <món> chưa đạt giá, chưa về trả phiếu", mỗi 60 s đóng shop để mở lại, trả "TN_CHO_GIA". Không mua, không đổi chiều, không bán lỗ. Phiếu chưa đầy thì giữ nguyên hành vi hiện tại. Không đổi gì khác.

Cuối cùng in: đã sửa gì, "CÂU HỎI CHO CLAUDE".
