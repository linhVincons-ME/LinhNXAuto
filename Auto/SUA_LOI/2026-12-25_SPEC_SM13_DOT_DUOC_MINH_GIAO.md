# SM-13: Q Sư Môn đốt đuốc ở Minh Giáo (loại 3, map 11): phân tích và đề xuất sửa

Trạng thái: **đã sửa 25/12 (agy), Claude đã review và giả lập**, chưa thử trong game. Yêu cầu của Sandy 25/12: xem vì sao Q đốt đuốc ở map Minh Giáo hay lỗi và sửa thế nào.
Nguồn: `bin/logs` ngày 18, 19, 21, 24, 25/12 trên máy công ty; `lua/modules/mod_su_mon.lua` (WorkType3), `lua/gauto_adapter.lua` (MoveTo).

## 1. Kết quả log

Q đốt đuốc có 4 điểm (món Đuốc 40003011):

| Điểm | Toạ độ Q | Vùng dùng được (bảng SECT) | Log |
|---|---|---|---|
| Hậu thổ kỳ | 44,42 | 32,32 – 66,64 | 24/12 17:42: xong |
| Cự mộ kỳ | 132,133 | 129,130 – 147,148 | 21/12 09:59: xong |
| **Nhuệ kim kỳ** | **49,145** | 32,130 – 66,160 | **21/12 08:28: kẹt 3 phút**; 25/12 12:25: xong |
| Hồng thuỷ kỳ | 134,55 | 128,32 – 160,64 | 25/12 13:02: xong |

Lần lỗi duy nhất trong log là Nhuệ kim kỳ, 21/12:
- 08:28:23 đến 08:31:10: `Ket tai (50,148) map 11 -> dich (49,145)` 22 lần, 1 lần `Ket han`. Không dùng Đuốc lần nào.
- 08:31:15 Lua được nạp lại; 08:31:23 dùng Đuốc ngay tại chỗ, Q xong.

## 2. Nguyên nhân

1. Nhân vật không đi tới được (49,145), luôn dừng ở (50,148), cách khoảng 3,2 ô. Suy đoán: ô đích bị vật cản (Thánh hoả đàn) chiếm; chưa kiểm tra dữ liệu địa hình.
2. Code cũ (SM-09, SM-10, ngày 20/12) đòi đứng cách điểm Q tối đa 3 ô, và gặp `KET_HAN` thì cứ chờ rồi đi lại. Vì vậy đứng đúng trong vùng mà không bao giờ dùng Đuốc.
3. SM-11 (commit 0773636, 21/12 17:51) đã nới lên 5 ô khi đã ở trong vùng và cho dùng món khi `KET_HAN` trong vùng. Sau bản này, 5/5 Q đốt đuốc trong log đều trả xong, gồm 2 lần Nhuệ kim kỳ đứng ở (50,148).

Kết luận: máy nào còn chạy bản trước 21/12 17:51 thì vẫn dính lỗi này. Code hiện tại không còn lỗi đó trong log.

## 3. Chỗ còn yếu trong code hiện tại (đọc code, chưa thấy trong log)

- Nếu dừng cách điểm Q hơn 5 ô (quái chắn, vật cản khác) dù đã trong vùng, code vẫn chờ `MoveTo` thử đủ 12 lần (khoảng 70 giây theo log 21/12) mới dùng món.
- Đoạn `MoveTo` chạy trước đoạn chờ `usedAt` 4 giây, nên khi đứng cách điểm Q hơn 5 ô, lệnh đi có thể chen vào sau khi vừa dùng món.
- Code coi "cách điểm Q ≤ 5 ô" là đã tới, kể cả khi còn ngoài vùng. Dễ dính nhất là Cự mộ kỳ: điểm (132,133), vùng bắt đầu từ x=129, nên đứng ở (128,133) vẫn bấm Đuốc dù ngoài vùng.
- Mọi lượt loại 3 trong log đều bấm dùng món ít nhất 2 lần, xong khoảng 1-2 giây sau lần bấm cuối. Chưa rõ nguyên nhân.

## 4. So với iAuto / GAuto

- iAuto: đi tới `_INFOAIM` rồi dùng món Q trong túi (PHANTICH_SM04, dòng loại 3). Với Q bang, iAuto tính "tới nơi" ở 8 ô (LoTrinh_QBang_iAuto); chưa có số đọc được cho Q Sư Môn.
- GAuto/GAutoFree: chỉ thấy tên lớp `NhiemVuSuMon`, không có mã đọc được.
- Theo SPEC SM-02 mục 2, server chỉ kiểm vị trí trong hình chữ nhật, nên đứng trong vùng là đủ, không cần đúng điểm.

## 5. Đề xuất sửa (chỉ `lua/modules/mod_su_mon.lua`, hàm WorkType3)

- **R1. Đã trong vùng mà đứng yên thì dùng luôn.** Tính `inRect` = đúng map và nằm trong `rect` (không tính điều kiện "cách ≤ 5 ô"). Khi `inRect` và vị trí đổi dưới 0,8 ô trong 2,5 giây: coi như đã tới, bỏ qua `MoveTo`, sang bước xuống ngựa và dùng món. Lưu mốc trong `qs` (`vpX`, `vpY`, `vpAt`); xử lý đồng hồ lùi (`nowMs < vpAt` thì đặt lại).
- **R2. Không đi trong lúc chờ món.** Đưa đoạn chờ `usedAt` 4 giây lên trước đoạn `MoveTo`.
- **R3. Hụt 2 lần thì đi gần hơn.** Nếu dùng tại chỗ theo R1 mà 2 lần chưa xong Q, bỏ R1 cho Q đó và quay về cách hiện tại. Giữ giới hạn 4 lần rồi `DUNG_VP_HUT`.
- **R5. Có vùng thì phải vào vùng.** Q có `rect`: chỉ dùng món khi x1 ≤ x < x2 và z1 ≤ z < z2; chưa vào vùng thì tiếp tục đi, với dung sai nhỏ hơn (3 ô rồi 1 ô). Mốc "cách ≤ 5 ô" chỉ giữ cho Q không có `rect` (phái mới). `inRect` ở R1 dùng cùng điều kiện này.
- **R6. Log mỗi lần dùng món:** thêm vị trí đứng, `KL3D_ActionState` và trạng thái cưỡi, để tìm vì sao phải bấm 2 lần. Chưa đổi cách bấm.
- **R4. Log.** Khi R1 kích hoạt ghi 1 dòng: map, vùng, vị trí đứng, điểm Q, khoảng cách.

Không đổi: bảng SECT, cách chọn món, `MoveTo`, GUI, Core. Đây là logic quyết định trong Lua; dùng món vẫn qua `ActivateBagItem` như hiện nay, nên không cần thêm hàm Core.

## 6. Kiểm tra sau khi sửa

1. Lua 5.0.1 biên dịch được (không `#`, `%`, `s:method()`).
2. Giả lập: đứng yên trong vùng cách điểm 3,2 ô và 8 ô thì dùng món sau khoảng 2,5 giây; đứng yên ngoài vùng thì không dùng, kể cả (128,133) ở Cự mộ kỳ; Q không có `rect` (phái mới) chạy như cũ.
3. Chạy thật Nhuệ kim kỳ và ít nhất 1 điểm phái khác; so thời gian từ lúc tới map đến lúc dùng món.
