# BUFF-01: buff tự theo thời gian của chiêu và giữ thế không hạn

Yêu cầu của Sandy (28/12/2026): thời gian buff mặc định theo thời gian của chiêu, gần như chỉ việc tích; nghiên cứu phương án cho buff tâm pháp 30 không hạn thời gian, thường mỗi phái có 2 chiêu.
Trạng thái: Sandy chọn **phương án A** (28/12/2026); đã code, đưa vào bản chính 28/12/2026; chưa thử trong game. Đi trước: `2026-12-28_PHANTICH_SKILL_DANH_QUAI_VA_SKILL_BUFF.md`.

## 1. Kết quả đo trong game (28/12, 09:00, chỉ đọc, 2 nhân vật)

- `GetDesc()` trả mô tả đầy đủ: "kéo dài 27 phút", "Kỹ năng Bị động", "Không thể tác dụng cùng...". Đủ để phân loại và lấy thời gian, không cần bảng ghi cứng.
- `MainMenuBar_Clicked` có trong game, nên phím F đi đúng đường (nghi ngờ S3 ở bản phân tích không xảy ra). Ô F đọc được chiêu đang gắn; F7 của Tiểu Linh trống.
- `GetCoolDown` và `DoAction` không có trên đối tượng chiêu (xác nhận S4).
- `GetOwnerXinfa`: chiêu chung và tân thủ là -9999 hoặc -1, chiêu phái là số dương. 241 và 246 là tân thủ nhưng là buff thật (5 phút).
- Danh sách buff trên người: `BuffList()` đọc được; tip bắt đầu bằng tên chiêu. `GetBuffTimeTextByIndex` trả số: thế không hạn là 0, buff có hạn lớn hơn 0 (có vẻ là giây, chưa đối chiếu). 0 không đủ để kết luận là thế: buff trang bị và buff pet cũng là 0.
- ZzTiểuLinhzZ **chưa học Thanh Tâm (424)**, nên hồi máu bằng Xung Hư (407) là đúng.

| Phái | Buff có hạn | Thế không hạn (chọn 1 trong 2) | Chiêu ăn theo thế |
|---|---|---|---|
| Nga My | 422 Tọa Hoài Bất Loạn 27 phút | 412 Tuyệt Kiếm Thức (thủ: nộ nhanh hơn 30%, Xung Hư niệm nhanh gấp đôi) / 416 Diệt Kiếm Thức (công: 30% làm quái Hư Nhược) | 413 cần 412; 417 cần 416 |
| Tinh Túc | 452 Bách Độc 27 phút, 439 Hàm Tiếu 30 phút, 436 Ngô Công 10 phút, 438 Đàm Tiếu 8 phút | 442 Mộc Độn (thủ: nộ nhanh hơn 30%, thêm máu) / 446 Thủy Độn (công: thêm sát thương độc) | 443 cần 442; 447 cần 446 |
| Mọi phái | 241 Ngoại Công Hộ Thể, 246 Nội Công Hộ Thể: 5 phút | | |

Hai thế loại trừ nhau, niệm 5 s, hồi 30 s. Lúc đo Tiểu Linh đang ở Tuyệt Kiếm, Hà Nhi đang ở Thủy Độn.

Theo mã chiêu, 8 phái khác có cặp ở cùng vị trí (chiêu đầu phái +11 và +15). Đây là **suy đoán từ bảng GAuto**, chưa đo; code nhận bằng mô tả nên không phụ thuộc bảng này: Thiếu Lâm 292/296, Minh Giáo 322/326, Cái Bang 352/356, Võ Đang 382/386, Thiên Long 472/476, Thiên Sơn 502/506, Tiêu Dao 532/536, Mộ Dung 772/776.

## 2. Phân loại từ mô tả

Xét theo thứ tự, chuẩn hóa dấu trước (game ghi lẫn "Thuỷ"/"Thủy"):
1. "Bị động": ẩn.
2. "Không thể tác dụng cùng": **thế không hạn**; tên thế kia lấy ngay sau cụm này.
3. "Tiêu hao ... Nộ Khí": chiêu nộ, không tự buff.
4. Xinfa âm: chung hoặc tân thủ, ẩn (kể cả chiêu tân thủ có tấn công như 242, 243, 244, 247, 274). Giữ lại buff từ 60 s trở lên (241, 246).
5. "Cần trang bị vũ khí", "tấn công đơn thể", "công kích đơn": đánh.
6. Trị liệu, hồi sinh, hồi phục Huyết: hồi máu, để phần Buff Nga My lo. 411 vẫn cấm.
7. "kéo dài N giây/phút" từ 60 s trở lên: **buff có hạn N**.
8. Còn lại: "Chưa rõ", hiện ở cả hai khung, không tự tích.

Chạy thử trên mô tả thật của 2 nhân vật: mọi chiêu phái ra đúng loại; còn 409, 413, 447 là "Chưa rõ". 409 (khiên) và 413 (hồi khí) cho dùng theo thời gian hồi chiêu (60 s, 5 phút); 447 đã có tính năng riêng.

## 3. Buff có hạn: chỉ việc tích

- Khung buff tự liệt kê mọi buff đã học, có sẵn cột "Thời gian" (27 phút, 5 phút...). Bỏ bước chọn chiêu, nhập giây, bấm Thêm. Vẫn sửa giây tay được khi muốn.
- Buff lại khi không thấy buff trên người, hoặc thời gian còn lại dưới 10% (tối thiểu 10 s). Không đọc được buff thì dùng thời gian chiêu trừ 10%.
- Chỉ ghi "đã buff" khi thấy buff trên người. Hụt thì thử lại sau 5 s; hụt 3 lần nghỉ 60 s và ghi log.
- Cưỡi ngựa, đang niệm, đào, hái, mở hội thoại, chết: hoãn, không tính là đã buff. Dùng chung phần giữ lượt niệm của NM-04.
- Chiêu cần thế (417, 413) chỉ chạy khi đang ở đúng thế.

## 4. Thế không hạn: ba phương án

| | Cách làm | Được | Mất |
|---|---|---|---|
| **A. Giữ một thế (khuyên dùng)** | Hai thế nằm cùng khung buff, cột thời gian ghi "Không hạn". Tích thế này thì thế kia tự bỏ tích. Auto chỉ bấm khi thấy mất thế | Đúng ý chỉ việc tích; không niệm thừa | Không tự đổi theo tình huống |
| B. Tự đổi thủ/công | Máu thấp hoặc cần hồi máu thì về thủ, đánh quái thì sang công | Tận dụng cả hai | Mỗi lần đổi mất 5 s niệm và 30 s hồi, dễ đổi qua lại, ngắt đánh và hồi máu |
| C. Bấm theo chu kỳ | Coi như buff thường, mỗi N phút bấm lại | Đơn giản | Niệm 5 s vô ích; bấm lại lúc đang bật có thể tắt thế (chưa thử) |

Chi tiết phương án A:
- Chỉ bấm khi **đọc được danh sách buff** và không thấy thế đã chọn 2 lần liền cách nhau 2 s. Không đọc được thì không bấm, để tránh vô tình tắt thế.
- Đang ở thế kia mà người dùng tích thế này: đổi 1 lần, chờ hết hồi 30 s.
- Mới tích lần đầu: ưu tiên bấm lúc không đánh. Mất thế giữa lúc đánh thì chờ hết quái hiện tại, tối đa 20 s.
- Mặc định không tích gì. Gợi ý trên giao diện: Nga My chuyên hồi máu chọn Tuyệt Kiếm; Tinh Túc dùng Kinh Mạch Nghịch Hành (447) phải chọn Thủy Độn. Nếu đang bật 447 mà tích Mộc Độn thì báo xung đột.

## 5. Khung đánh quái

- Chỉ hiện chiêu đánh, chiêu nộ, "Chưa rõ" và phím F (kèm tên chiêu đang gắn, ô trống ghi "trống"). Chiêu chung, tân thủ và buff ẩn, có ô "Hiện tất cả".
- Giữ thứ tự, dấu tích, Delay cũ. 413 của Tiểu Linh đang tích ở khung đánh: ghi log gợi ý, không tự bỏ.

## 6. Kỹ thuật và phép thử

- Đọc chiêu và buff bằng hàm Lua của game, vì game có sẵn và đã đo được. Ra chiêu vẫn theo cách NM-04 (nút hành động); chuyển qua Core cần dò hàm trong exe, để đợt sau.
- `list.buffSkills` giữ khuôn dạng cũ; giây = 0 nghĩa là tự theo chiêu. Hiện mọi nhân vật đều để trống nên không phải chuyển đổi.
- Test: bộ phân loại với mô tả thật đã đo (60 chiêu); mất buff, còn 10%, hụt, cưỡi ngựa, chết, không đọc được buff; tích thế này bỏ thế kia; thiếu `GetDesc`.
- Trong game phải xem: buff có hạn hiện tip gì trên người; bấm lại thế đang bật thì sao; thế còn không sau khi chết hoặc đổi map; đơn vị của thời gian còn lại.
