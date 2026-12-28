# Báo cáo TN-26 (Agy → Claude review chéo)

- **Ngày**: 28/12/2026
- **File sửa**: `Auto/lua/modules/mod_thuong_nhan.lua` (`TN_VER = "TN-26 chong ban ho khi refresh gia + tra phieu Kieu 1 (28/12)"`)
- **Đối chiếu**: Log thật `Auto/bin/logs/Auto_2026-12-28.log` (`03:59:27 – 04:03:46`, `ZzHàNhizZ` & `ZzTiểuLinhzZ`), `iAuto/Class106.cs:34814-34890` (`method_471`), `GAutoFree`, `KL3D cityshop.lua`.

## 1. Root cause đã xác minh
1. **Bán hớ khi server vừa refresh giá**: `SellGoods` đọc `sellP` cũ trong RAM (chỉ cập nhật khi mở Hiệu buôn) và bán liền cả túi trong 1 lượt mà không kiểm chứng tiền thực nhận → khi server vừa tụt giá, cả túi bị bán thấp hơn MAX (`cash = 326,428 / full = 350,000`).
2. **Treo vô tận khi chưa max phiếu (`minNeed <= cash < fullNeed`)**:
   - Tại thành nhà (`map 297`), game chặn `City:DoCityShop` khi tiền phiếu đã quá cao (dù shop báo `sl:1` và `cash >= price`).
   - Mua hụt 10 lần → `st.maxAfford = pb.price - 1` → `PickBuy` (dòng 1184) gán nhầm `st.waitMainReason = "het hang chinh"` → trả `TN_CHO_HANG_CHINH` 30s → reset `maxAfford = nil` → lặp vô tận, không bao giờ xuống Bước C đặt `st.forceSubmit = true`.

## 2. Thay đổi trong TN-26
1. **Chống bán hớ 2 lớp**:
   - **Lớp 1 (theo iAuto)**: Nếu Hiệu buôn đã mở `>= 12s` trước khi bắt đầu bán MAX (`HasMaxPriceGoods()`), gọi `ReopenShop("làm mới giá trước khi bán")` 1 lần (`st.sellFreshChecked`) để đồng bộ giá mới nhất.
   - **Lớp 2 (kiểm chứng thực nhận)**: Trong `SellGoods`, món MAX đầu tiên của đợt (`st.sellVerifiedAt ~= st.shopOpenedAt`) bán thăm dò 1 món (`st.sellProbe`). Nhịp sau (~600ms) so `delta = newCash - cashBefore` với `math.floor(buyP * SellRatio)`:
     - Nếu `delta < minExp` → log `TN-26 phát hiện giá vừa refresh tụt...`, ngừng bán ngay và mở lại shop cập nhật giá mới (giữ nguyên toàn bộ hàng còn lại).
     - Nếu `delta >= minExp` → đánh dấu `st.sellVerifiedAt = st.shopOpenedAt` và bán nốt các món còn lại bình thường.
2. **Hoàn trả ngân phiếu Kiểu 1 (theo iAuto, đã được user chốt)**:
   - Tại thành nhà (`scene == home`), chiều VỀ (`st.mode == "BACK"`), túi rỗng (`bagEmpty`) và `cash >= minNeed` → trả phiếu ngay (`canSubmitMin` ở Bước 3 & kiểm tra ngay sau bán ở Bước A).
3. **Phá deadlock mua hụt tại thành nhà**:
   - Nếu tại thành nhà, túi rỗng, `cash >= minNeed` mà `st.buyMiss >= 2` (kể cả khi `st.mode == "GO"` do khôi phục trạng thái) → đóng shop, đặt `st.forceSubmit = true` và trả phiếu ngay (`TN_TRA_PHIEU_MIN`).

## 3. Điểm nhờ Claude review chéo
- Kiểm tra `st.sellProbe` khi bán bằng chuột phải hoặc khi `NoteMoney` lag > 600ms (hiện chờ tối đa `1800ms` rồi bỏ qua probe).
- Kiểm tra tương tác giữa `st.sellFreshChecked` và `st.shopReopenCount` khi giá đứng chờ > 30s (đã reset `st.sellFreshChecked = nil` khi `waiting`).
- Kiểm tra tương thích ngược với các test hiện có của `TN-23 / TN-24 / TN-25` trong `ModThuongNhan._T`.
