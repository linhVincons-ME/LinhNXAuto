# BRIEF cho agy: TN-25 Thương nhân - chọn món theo mức giá cao nhất, 30 s mở lại shop, không mua tiền lẻ

CHỈ sửa `lua/modules/mod_thuong_nhan.lua`, và thêm mục `### 45w. [TN-25] ...` vào CUỐI `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (cùng kiểu với 45v, CRLF, UTF-8). Không chạy lệnh terminal, không đụng tệp khác. Lua 5.0.1 (không `#`, `%`, `...`, gmatch/match, `s:method()`, không `\` trong chuỗi). `ModThuongNhan.Step` không được thêm upvalue: hàm mới gắn vào bảng `ModThuongNhan`. Đổi `ModThuongNhan.TN_VER` thành "TN-25 ...".

Sandy chốt 15/12 (chỉ cho `C.BuyMode == 0` "Tự chọn"; BuyMode 1 giữ nguyên).

## A. Mức giá
Mỗi món có 3 mức giá: thấp / giữa / cao. Đã biết (từ bảng iAuto và ảnh game):
4900/7140/9450 (Lương Thực), 7350/10710/14175, 9800/14280/18900, 12250/17850/23625, 14700/21420/28350.
Tạo `ModThuongNhan.PRICE_LEVELS = { {4900,7140,9450}, ... }` và hàm:
- `ModThuongNhan.PricePeak(def, price)`: giá thuộc 1 bộ => trả mức cao của bộ đó. Không thuộc bộ nào => max(price, giá cao nhất từng thấy của def trong `ModThuongNhan.PeakSeen[def]`). Cập nhật `PeakSeen` mỗi lần đọc shop. `PeakSeen` để ngoài State, không cần lưu file.
- `ModThuongNhan.PriceIsLow(price)`: true khi price là mức THẤP của 1 bộ đã biết. Giá lạ => false.

## B. Chọn món (`PickBuy`, BuyMode 0)
Thay toàn bộ "bước 1 / bước 2 tiền lẻ / HistSpread" bằng:
1. Món đích = món có `PricePeak` cao nhất trên TOÀN BỘ món trong shop, KỂ CẢ món đang hết hàng (amount 0). Bằng nhau thì lấy giá hiện tại cao hơn.
2. Ở thành bạn (lượt về): bỏ qua món đang `PriceIsLow`, lấy món kế tiếp theo cùng cách xếp. Nếu mọi món đều bị bỏ qua thì lấy món đích như bước 1. Điều khiển bằng `C.BackLowAction`: "KE" (mặc định, như trên) hoặc "CHO" (không mua, chờ: `st.waitMainReason = "gia dang muc thap nhat"`).
   Ở thành mình (lượt đi): mức thấp vẫn mua.
3. cash < giá món đích => trả nil, KHÔNG đặt `waitMainReason`: giữ tiền và đổi chiều đi luôn. Không bao giờ mua món rẻ hơn bằng tiền lẻ.
4. Còn tiền mà món đích hết hàng, hoặc `st.maxAfford` < giá (mua hụt) trong khi cash >= giá => `st.waitMainReason = "het hang chinh"`, trả nil (chờ, không mua món khác). cash == nil và maxAfford < giá => trả nil, không chờ.
5. Tin hệ thống (`HasLeSysMsg`): túi đầy / đạt ngưỡng / hạn mức => trả nil, không chờ (đi luôn). Riêng "ngân phiếu không đủ" mà cash đọc được >= giá món đích thì KHÔNG coi là hết tiền, chờ như mục 4.
6. Shop không đọc được món nào => giữ cách xử lý hiện có.
7. Món trả về đặt `isExtra = false`.
Log 1 lần mỗi lần mở shop / khi món đích đổi: "TN-25 mon dich <tên> gia <p> (muc cao <peak>) tai <scene>".
Bỏ phần mã tiền lẻ không còn dùng (`leMode`, `leStage`, LE_FALLBACK...) nếu chắc chắn không còn chỗ nào gọi; giữ tên xuất trong `ModThuongNhan._T` (có thể thêm PricePeak, PriceIsLow).

## C. Chuyến cuối
Bỏ việc dừng mua sớm theo `EstFriendReturn` ("vừa đủ để đầy phiếu"): vẫn mua tới khi tiền không đủ mua món đích. GIỮ 1 trường hợp: tiền trên phiếu ĐÃ >= fullNeed và túi không còn hàng => không mua, về trả phiếu.

## D. Chờ
Mọi chỗ chờ đang đóng/mở lại shop mỗi 60000 ms (chờ hàng chính, chờ giá ở cả hai thành) đổi thành hằng `ModThuongNhan.REOPEN_MS = 30000`. Log 5 phút giữ nguyên.

## Giữ nguyên
Luật bán (không bán lỗ, >3 lần mới bán, chờ giá), bán sạch túi mới trả phiếu, TN-24b, sellStuck, lưu trạng thái.

Cuối cùng in: từng mục sửa ở dòng nào, "CÂU HỎI CHO CLAUDE".
