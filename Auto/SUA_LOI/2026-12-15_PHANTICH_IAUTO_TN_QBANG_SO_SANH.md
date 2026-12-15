# Phân tích 15/12: iAuto xử lý Thương nhân, Q bang và đánh quái thế nào, so với bản của mình

Chỉ đọc, chưa sửa code. Sandy đã chọn "Chờ, tôi muốn xem lại" nên chưa giao agy.
Nguồn: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto\Class106.cs` (số dòng bên dưới là của tệp này nếu không ghi khác). iAuto là của TLBB, số map và một số dòng hội thoại khác Kiếm Long.
Không tham khảo phần iAuto tự trả lời câu hỏi chống treo máy.

## 1. Thương nhân (`method_471`, 34510-34953; `472` trả phiếu, `473` nhận phiếu, `474` mở shop)

| Việc | iAuto | Bản mình (`mod_thuong_nhan.lua`) |
|---|---|---|
| Nhận ra hàng chính | Theo bảng giá viết sẵn. Thành mình có 4900, thành bạn có 9450 (34701, 34885). Rau 5100/6250 và Chỉ Trương 4080/3600 không có trong bảng | Cùng bảng giá (`BUY_PRICES_LV1/LV2`) |
| Mua hàng chính | 10 vòng, mỗi vòng nói lại NPC để mở lại shop, quét 12 ô, ô nào còn hàng thì mua | Tương tự, mỗi lần 1 món |
| Hết hàng chính | Nếu phiếu còn từ 9450 trở lên thì đứng lại, nhịp sau mua tiếp, không có hạn giờ (34703-34709, 34887-34893). Nhưng chỉ chờ khi cờ `Boolean_19` chưa bật. Cờ bật khi game báo không đủ tiền / túi đầy / chạm ngưỡng (16832) và tắt khi đổi map (3905 -> `method_254`) | Không chờ, chuyển ngay sang "bước tiền lẻ" |
| Mua thêm | Mua món 4900/7140/9800 (34714, 34898), sau đó nếu phiếu còn từ 9450 (thành bạn) hoặc 4900 (thành mình) thì mua **mọi món** có giá không quá số tiền còn lại, 10 vòng (34723, 34907) | Mua rau tới hết tiền, đánh dấu `extra` |
| Xét thành bên có bán được không | Không xét | Không xét với đồ mua thêm |
| Bán | Mọi món như nhau: bán khi giá bán > 3 lần giá mua. Món nào lãi mà chưa tới 3 lần thì đứng chờ, không hạn giờ | Hàng chính giống iAuto. Đồ mua thêm không được chờ, chỉ bán kèm khi đã bán được hàng chính. **Đây là chỗ gây kẹt rau** |
| Bán lỗ | Không bao giờ. Món giá bán không cao hơn giá mua bị bỏ qua và mang theo | Chỉ bán lỗ đồ mua thêm khi bán kèm |
| Trả phiếu | Phiếu đúng bằng mức đầy thì trả **trước khi bán** (34847-34850). Nếu chưa đầy: bán hết món có lãi rồi bấm trả + nhận phiếu mới 5 lần (34871-34890) | Trả trước khi bán khi đầy phiếu; có nhánh trả mức tối thiểu |
| Hàng còn sót | Không kiểm tra. Nhận phiếu mới thì server xoá hàng thương nhân trong túi (`city0_building5.lua`, opt 2) | Không kiểm tra khi đầy phiếu |
| Chuyến cuối | Không có xử lý riêng | Không có |
| Nhiều người mua cùng lúc | Không có gì riêng ngoài việc mở lại shop trước mỗi lần mua | Mở lại shop khi mua hụt |

**Nên lấy:** rau được chờ giá tốt như hàng chính; hết gạo mà tiền còn nhiều thì đứng chờ và mở lại shop.
**Không nên lấy:** chờ vô hạn; mua mọi món vừa tiền; trả phiếu trước khi bán.
**Đề xuất cũ thay đổi:** bỏ quy tắc "đồ mua thêm chỉ bán kèm". Giữ hạn chờ, bán sạch trước khi trả phiếu và chuyến cuối mua vừa đủ, vì iAuto không có các phần này.

## 2. Q bang mua đồ
(`method_8` đến `method_14`; mẫu Phát Triển 2477-2683, Khuếch Trương 2686-2971)
- Q "Tìm…" không có toạ độ: nếu Q đã xong thì đi trả. Bật ô "Hủy Q Bang Nguyên Liệu" (`Class226.Boolean_80`) thì hủy **mọi** Q loại này. Không bật thì tới Tôn Tiến Bảo lật 11 trang, món nào có tên nằm trong nội dung Q thì gửi lệnh mua.
- Món có Hà Sinh Tài: tới (95,152), mua đúng tên.
- Không kiểm tra món đã vào túi, không đọc số lượng, chỉ mua 1 rồi đọc lại Q.
- Không có món trong 11 trang: xoá bộ nhớ đệm rồi làm lại từ đầu, không báo, không dừng. **iAuto cũng kẹt lặp như mình**, và không có hạn 15 phút.
- Nên giữ đề xuất của mình: tìm trong túi, kiểm tra sau khi mua, chỉ hủy Q không mua được.

## 3. Q Binh 600031 Tuần La (`method_7`, 1531-1836)
- Tìm "Tuần La Lệnh" theo tên trong cả ngăn đạo cụ, nguyên liệu **và nhiệm vụ** (`Class214.IEnumerable_0` = 3 ngăn; ngăn nhiệm vụ là 20 ô cuối). Mình chỉ quét ngăn đạo cụ: đây là chỗ thiếu.
- Dùng lệnh, đọc số trong `[ ]`: 3 số thì lấy số 2 và 3, 2 số thì lấy cả hai; tới nơi dùng lệnh lần nữa. Mình đã làm giống.
- Trong thành bang, có quái đánh được ở gần là đánh, không xét tên.
- **iAuto không bấm dòng hội thoại** để gián điệp thành địch. Script server gốc của Kiếm Long cần dòng 300024/1, nên phần này phải tự làm thêm.
- Không thấy lệnh thì lặp lại, không báo.

## 4. Q hộ tống Thố Mê Thất 600009 (`method_11`, 2487-2515)
- Trong phó bản: có NPC thì tới nói; không có NPC thì tìm đối tượng tên chứa "Mê Thất", cách từ 2 ô thì chạy tới và bấm vào nó; còn lại đánh quái gần và đi tuần.
- Không có xử lý lúc hoàn thành hay chờ game đưa ra.
- Nên lấy: bám theo và bấm con thú. Tự thêm: nói với Dương Lâm khi xong, chờ khoảng 15 giây, không báo dừng oan.

## 5. Đánh quái của Q (`method_307` 25100, `method_328` 27360)
- Mỗi Q tự gọi đánh, **không cần bật Train**. Giống mình.
- Không lọc theo tên quái của Q: chọn quái đánh được, ưu tiên danh sách cài sẵn, con đang nhắm vào mình, rồi con gần nhất. Danh sách "Chỉ đánh" là cài đặt chung, không lấy từ Q.
- iAuto tự chọn từng mục tiêu rồi gõ phím đánh, không bật auto đánh của game.
- Khoá theo tên quái của Q là phần mình làm thêm. Cách tự chọn mục tiêu của iAuto cho thấy hướng này có cơ sở, nhưng vẫn phải thử trong game.

## 6. Khuếch Trương (Trường) vào phái (`method_12`)
- Ở map môn phái iAuto chỉ tới nói chưởng môn và bấm dòng loại 10, **không đánh quái** ở đó.
- Vào phó bản mới đánh mọi quái và đi tuần; hết quái thì cứ 10 giây nói với đệ tử một lần.
- Mình làm giống. Chưa giải thích được ca Sandy gặp, vẫn cần tên nhân vật, phái, log hoặc ảnh.

## 7. Câu hỏi còn mở
| Câu hỏi | iAuto trả lời |
|---|---|
| Chờ gạo bao lâu | Chờ không hạn giờ (khi cờ chưa bật). Không cho biết shop bao lâu có hàng lại |
| Chờ giá bao lâu | Chờ tới khi trên 3 lần, không hạn giờ |
| Có bán lỗ để dọn túi không | Không bán lỗ. Trái với yêu cầu "bán hết trước khi trả phiếu", nên Sandy phải quyết |
| Món không NPC nào bán | Chỉ có ô hủy tất cả; không thì lặp mãi |
| Q Trường không đánh | Không trả lời được |

## 8. Người bán ghi trong Q (Sandy nhắc 15/12)
- iAuto: Q "Tìm…" có toạ độ thì **chỉ nhận ra Hà Sinh Tài** (viết sẵn (95,152), Lạc Dương; 1966, 2193, 2419, 2615, 2834, 3106, 3221). Riêng Nghiên Cứu (2108): "Tìm…" có toạ độ thì tới đó **đánh quái**, không mua. Không có chỗ nào đọc tên người bán bất kỳ để tới mua.
- Bản mình: `BuyAtAim` đọc tên món `#Y..#`, tên người bán `#R..#W` và toạ độ `_INFOAIM` ngay trong Q, nên mua được ở bất kỳ người bán nào Q ghi (ví dụ Chúc Tam Niệm (237,168)). Q không ghi người bán mới tới Tôn Tiến Bảo.
- Tỉ lệ đếm lại theo ghi chú của từng món (`MissionItem_HashTable.txt`, cấp 1 đến 5 của công trình):

| Chữ | Q ghi rõ người bán | Không ghi, Tôn Tiến Bảo có | Không ai bán |
|---|---|---|---|
| Công Trình | 14 / 10 / 0 / 0 / 0 % | 86% | 0 / 4 / 14 / 14 / 14 % |
| Phát Triển | 24 / 24 / 0 / 0 / 0 % | 0% | 76 / 76 / 100 / 100 / 100 % |
| Thương Nghiệp | 41 / 21 / 0 / 0 / 0 % | 40 đến 47% | 12 / 39 / 60 / 57 / 54 % |
| Khuếch Trương | 0% | 100% | 0% |

- Số đã báo trước đó **không đổi**, vì lần trước đã trừ các món Q ghi người bán. Nhóm "không ai bán" gần như đều có ghi chú phải tự làm bằng kỹ năng: nấu ăn, trồng trọt, hái thuốc, khai khoáng.
- Đây là bảng của server gốc, server đang chơi có thể khác.
- Mô phỏng `mod_q_bang.lua`: cả 7 chữ (trừ Quốc Phòng) đều tới đúng Chúc Tam Niệm (237,168) map 1 và gửi lệnh mua; Hà Sinh Tài (95,152) cũng đúng. Chưa thử trong game.
- Bảng server gốc chỉ có 2 người bán được ghi trong Q của 5 loại Q tìm đồ đã đếm: Hà Sinh Tài (14 món) và Chúc Tam Niệm (5 món).
- Hai dạng bản mình **chưa xử lý**: (a) Q có người bán và toạ độ nhưng không có chữ "mua" -> `KHONG_RO_DANG`, đứng yên; (b) Q có tên người bán nhưng không có toạ độ -> đi nhầm tới Tôn Tiến Bảo. Chưa thấy hai dạng này trong log hay bảng server.
