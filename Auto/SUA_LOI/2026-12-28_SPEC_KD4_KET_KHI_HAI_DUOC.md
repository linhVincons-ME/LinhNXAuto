# KD-4: Kẹt khi hái dược, đào khoáng (Nhạn Nam)

- Ngày: 28/12/2026. Sandy báo: ZzTiểuLinhzZ luôn bị kẹt khi hái dược ở Nhạn Nam.
- Chỉ sửa `lua/modules/mod_ky_nang_song.lua`. agy sửa code, Claude viết đặc tả, testcase và duyệt.

## 1. Bằng chứng (đọc trực tiếp lúc 04:28 đến 04:38 ngày 28/12)
| Giờ | Quan sát | Nguồn |
|---|---|---|
| 04:29:44 | Chạm bọc (186,195) từ (190,195), không lên thanh thu | Tệp bọc đang lấy |
| 04:29:53 | `Ket tai (190,195) -> dich (186,195)`, mới thử cách 1 | Log |
| 04:29:54 | Bỏ bọc 30 phút, ghi lý do "vực?" | Log |
| 04:31:10 đến 04:34:42 | Nhắm mãi bọc (239,249) suốt 3 phút 32 giây, vẫn cưỡi ngựa, **không có dòng log nào**, không bỏ bọc | Tệp bọc đang lấy, log |
| 04:33:55 | Sandy bấm "Reset điểm" | Log |
| 04:34:49 trở đi | Lấy được ba bọc sát nhau (239,249), (240,249), (246,243) rồi chạy bình thường | Tệp bọc đang lấy |

Đối chiếu vùng cản trong dữ liệu map của game (`yannan`, 390 vùng):
- (186,195) nằm ở vùng đi được, **không phải vực**.
- (239,249) nằm trong túi chữ U: vách ở phía tây, nam và đông, chỉ mở ở phía bắc (khoảng y 257 đến 264). Đứng ở phía nam thì bọc gần theo đường thẳng nhưng phải đi vòng.

## 2. Nguyên nhân
1. **Đã chứng minh:** chọn bọc theo đường thẳng và chọn lại từ đầu mỗi nhịp, không giữ mục tiêu.
2. **Đã chứng minh:** gần bọc mà 6 giây không tiến là bỏ. Cách đi vòng số 2 chỉ chạy sau 9 giây nên không bao giờ được dùng.
3. **Đã chứng minh:** không ghi log kết quả từng bọc nên kẹt mà log im lặng.
4. **Chưa chứng minh:** vì sao giới hạn 60 giây không nổ ở (239,249). Bộ đếm hiện khoá theo mã bọc và bị xoá mỗi lần tới gần 6 ô. Cách sửa: thêm bộ đếm khoá theo vị trí, không bị xoá theo hai đường đó.
5. **Đã chứng minh (phân tích 27/12):** đi tuần theo thứ tự lộn xộn. Ở Nhạn Nam một vòng 62 điểm dài khoảng 5.306 ô, đi điểm gần nhất trước chỉ khoảng 1.251 ô; 18 điểm trùng.

## 3. Yêu cầu
### 3.1. Giới hạn theo vị trí
- `G.canh[ClaimKey(n)] = { ms, at }`. Chỉ dùng khi `opts.touch`. Mỗi nhịp `StepGather` chọn được mục tiêu mà chưa chạm (`G.cur == nil`): cộng `nowMs - at` vào `ms`, mỗi lần cộng tối đa 3000, bỏ qua khi âm; rồi `at = nowMs`.
- Đặt đoạn này ngay sau khi có `target`, trước mọi `return` về ngựa, chạy, xuống ngựa, chờ chạm.
- `ms >= 45000`: `MarkBad(target, nowMs, "qua 45 giay khong lay duoc")`, `MarkTaken`, xoá `G.canh[khoá]`, `G.goKey/goSince/goBest/goBestAt`, `G.cur = nil`, bỏ claim, `GAutoAdapter.ResetStuck()`, trả `"BO_BOC_KET", false`.
- Xoá mục khi thu xong bọc đó hoặc khi đưa vào danh sách đen. Quá 5 phút không đụng tới thì bắt đầu lại từ 0.

### 3.2. Giữ mục tiêu
- `G.muc = { sid, key }`. Lúc chọn bọc, nếu bọc `G.muc` vẫn hợp lệ (cùng các điều kiện lọc) và còn trong `lim + 15` thì chỉ đổi sang bọc khác khi bọc đó gần hơn ít nhất 15 điểm số. Xoá `G.muc` khi thu xong, bỏ bọc, hoặc không có mục tiêu.
- Trồng trọt (`opts.touch` rỗng) giữ nguyên cách cũ.

### 3.3. Cho đi vòng trước khi bỏ
- Trong `CheckMoveStuck` khi `opts.touch`: đổi 6000 thành 16000, `stuckLim` từ 2 thành 4. Trồng trọt giữ nguyên.
- Lý do ghi log đổi "khong lai gan duoc (vuc?)" thành "khong lai gan duoc".
- `MarkBad`: lần đầu ở một vị trí bỏ 10 phút, từ lần thứ hai bỏ 30 phút (`G.lanBad[khoá]`). Dòng log ghi đúng số phút.

### 3.4. Bọc còn nguyên sau khi thu
- `KHONG_CO_DO` khi `opts.touch` mà `ListTrippers()` vẫn còn đúng `sid` đó: không `MarkTaken`, `G.cur = nil`, `G.thieu[TakenKey] + 1`, trả `"THU_LAI_" .. sid, false`. Tối đa 2 lần cho một bọc, sau đó làm như cũ.

### 3.5. Log kết quả
- Một dòng cho mỗi bọc khi `opts.touch` kết thúc bằng thu xong, quá giờ, `BOC_LOI_*`: `Khai khoang: boc <sid> (x,y) kn=<abil> loai=<type> => <ket qua>, <giây> giay`. Thời gian tính từ lúc bắt đầu nhắm (`G.canh`, không có thì từ `cur.at`).

### 3.6. Đi tuần điểm gần nhất
- Chỉ cho Kỹ năng sống thường (không `job`, không `dungIm`).
- `DiemTuan(map)`: điểm GAuto cộng điểm học; bỏ điểm học cách một điểm đã nhận dưới 10 ô. Dựng lại khi đổi map hoặc đi hết một vòng (không dựng lại giữa vòng, vì sẽ quay về các điểm vừa qua).
- Thứ tự: bắt đầu từ điểm gần nhân vật nhất, mỗi bước chọn điểm gần nhất chưa có trong danh sách. Tính một lần khi dựng, lưu vào `ModKyNangSong._tuan`, `Patrol.idx = 1`. Bỏ chọn ngẫu nhiên và ngoại lệ Thái Hồ cho trường hợp này. Q bang (`job`) giữ nguyên.

### 3.7. Điểm tự học
- Chỉ `LearnPoint` khi thu xong với kết quả `OK` (không ghi khi mới nhìn thấy), không làm khi `job`.
- `MarkBad` từ lần thứ hai: xoá điểm học trong vòng 3 ô quanh vị trí đó, đánh dấu cần lưu.
- Giữ nguyên tệp và định dạng cũ.

### 3.8. Đang vòng qua tường thì chưa phải kẹt (bổ sung 28/12, 05:00)
- Sandy gửi ảnh lúc 04:35: đoạn tường quanh (239,249) làm nhân vật vòng đi vòng lại, phải chạy tay.
- Mô phỏng trên vùng cản thật của Nhạn Nam: bản cũ chạm bọc xuyên qua tường, rồi đổi qua lại giữa bọc trong túi và bọc ngoài tường, 5 phút vẫn không lấy đủ. Bản KD-4 lấy đủ 3 bọc trong 10 đến 27 giây.
- 40 vị trí ngẫu nhiên sát tường (đường vòng dài hơn 1,8 lần đường thẳng): bản cũ hụt 11 ca, KD-4 hụt 1 ca vì luật "16 giây không lại gần". Sửa: nhân vật còn chạy (mỗi 6 ô) thì tính lại mốc 16 giây; hạn chung 45 giây giữ nguyên. Sau sửa hụt 0 ca.
- Giới hạn của mô phỏng: giả định lệnh chạy của game tự tìm được đường vòng qua tường. Cần xem lại trong game.

## 4. Quy tắc
Lua 5.0.1: không `#`, toán tử `%`, `gmatch`, `match`, `...`, `s:method()`, dấu gạch chéo ngược trong chuỗi, biến tên `L`. Giữ kiểu xuống dòng và mã hoá. Không thêm hàm thừa.

## 5. Vì sao dùng Lua
Danh sách bọc, chạm bọc, vị trí đã đi qua Core. Phần sửa là luật chọn và đếm giờ, không cần hàm mới của game.

## 6. Kiểm thử
| Mã | Nội dung |
|---|---|
| KD4-01 | Chạy qua lại 4 phút không tới bọc, mã bọc đổi liên tục: bỏ bọc trước 50 giây, có log |
| KD4-02 | Đứng yên gần bọc: thử ít nhất cách 2 rồi mới bỏ, trước 20 giây |
| KD4-03 | Hai bọc gần bằng nhau: không đổi qua lại |
| KD4-04 | Thu xong mà bọc còn: thu lại tối đa 2 lần |
| KD4-05 | Đi tuần: vòng ở Nhạn Nam ngắn hơn 2.000 ô, không trùng điểm |
| KD4-06 | Điểm học chỉ ghi sau khi thu được, xoá khi hỏng hai lần |
| KD4-08 | Túi chữ U (239,249), 6 vị trí xuất phát: lấy đủ 3 bọc dưới 45 giây |
| KD4-09 | Đường vòng 69 ô mà khoảng cách thẳng 8 ô: không bỏ bọc |
| KD4-07 | Trồng trọt và Q bang giữ hành vi cũ |

Cần thử trong game: để Tiểu Linh hái ở Nhạn Nam 30 phút, xem các dòng "Khai khoang: boc".
