# Phân tích: skill đánh quái và skill buff (28/12/2026)

Yêu cầu của Sandy: rà sâu, đối chiếu các bên, đưa đề xuất, **chưa code**. Mục changelog: chưa có (chưa đổi code).

Nguồn: `MainForm.cs`, `lua/kl3d_ui_helpers.lua`, `bin/KL3DAuto.ini`, log 21 đến 28/12, chuỗi trong `KL3DClient.exe` và `UISystem.dll` (bản ở Downloads), iAuto `Class106.cs`/`Class525.cs`, bảng `Skillset.json` xuất từ GAuto, ghi chú thử trong game của KLAuto (26/11, client cũ hơn).
Chưa thử gì trong game ở lượt này.

## 1. Kết luận

1. **Danh sách đánh quái lẫn chiêu không phải để đánh** vì `ListSkills` lấy mọi kỹ năng có tên, không lọc gì.
2. **Buff hỗ trợ không chạy vì danh sách buff đang trống** ở mọi nhân vật trong `KL3DAuto.ini`, giống ảnh Sandy gửi. Tích "Buff hỗ trợ" mà chưa bấm "Thêm" thì Auto không làm gì và cũng không báo.
3. **Kể cả khi đã thêm, buff vẫn dễ hụt**: Auto ghi "đã buff" trước khi bấm chiêu, nên hụt một lần là chờ hết chu kỳ (mặc định 300 s).

## 2. Skill đánh quái

### 2.1. Danh sách đang lưu

| Nhân vật | Chung | Tân thủ (241 đến 249, 274) | Đánh | Buff | Cả hai cờ / đặc biệt | GAuto không có |
|---|---|---|---|---|---|---|
| ZzHàNhizZ | 7 | 9 | 11 | 6 | 1 | 3 |
| ZzTiểuLinhzZ | 7 | 7 | 6 | 10 | 2 | 3 |
| Harper | 7 | 1 | 6 | 10 | 3 | 3 |
| DOOM | 7 | 5 | 0 | 0 | 0 | 21 |
| CaffeeSữa, ZzHàSữazZ | 5 | 0 | 0 | 0 | 0 | 0 |

- Cột Đánh/Buff theo cờ `isattack`/`isbuff` của GAuto. Chưa tính các dòng phím F.
- Chung: 1 Thu phục, 2 Trân Thú Xuất Chiến, 19 Huyễn Sức Chuyển Đổi, 21 Triệu Hồi Thú Cưỡi, 22 Hồi thành, 34 Tân Thủ Khinh Công, 35 Đả Tọa. Tích nhầm 21 hoặc 22 là lên ngựa hoặc về thành giữa lúc đánh.
- Tiểu Linh đang tích **413 Hộ Tâm Quyết** trong danh sách đánh, cùng F1 và F5. GAuto xếp 413 là buff. Delay 0 nên cứ 3 lượt chiêu thì 1 lượt là buff này (khoảng 2,7 s một lần ở nhịp 900 ms).

### 2.2. Lỗi

| Mã | Lỗi | Ở đâu | Mức chắc chắn |
|---|---|---|---|
| S1 | Không lọc chiêu chung, tân thủ, buff, hồi máu, bị động | `ListSkills`, `LoadSkillsFromGame` | Chắc (code + ini) |
| S2 | Chỉ tự nạp một lần khi danh sách trống. Học chiêu mới không tự thêm, chiêu cũ không bị bỏ; phải bấm "Nạp từ game" | `MainForm.cs:6750` | Chắc (code) |
| S3 | Phím F luôn báo "đã ra chiêu". Nếu client không có hàm `MainMenuBar_Clicked` thì nhánh dự phòng lấy chiêu thứ N trong sách chứ không phải ô F thứ N, lại gọi `DoAction` là hàm mà đối tượng chiêu không có, nên không làm gì | `CastSlot`, `CastSkillKey` | Code: chắc. Hàm này có trong game hay không: chưa biết |
| S4 | Kiểm hồi chiêu bằng `GetCoolDown` không có tác dụng: exe không có tên hàm này. Chiêu đang hồi vẫn được bấm và báo "OK" | `FindAndCastSkill` | Chắc với bản exe đã quét |
| S5 | Chiêu gọi qua nút tạm luôn báo thành công dù game không ra chiêu, nên Delay và xoay vòng tính sai | `FindAndCastSkill` | Chắc: log Buff Nga My có hàng nghìn lần báo buff trên ngựa mà HP không lên |
| S6 | Không kiểm mục tiêu trước khi bấm; chiêu cần nộ 500/1000 và chiêu chọn vị trí không được xử lý riêng | `CastNextAttackSkill` | Chắc (code) |

S2 cũng có nghĩa: danh sách lưu của Tiểu Linh không có Thanh Tâm (424) **không** chứng minh là chưa học. Phần buff Nga My đọc trực tiếp từ game, không dùng danh sách lưu này.

## 3. Skill buff

| Mã | Lỗi | Hậu quả |
|---|---|---|
| B1 | Danh sách trống thì thoát im lặng | Tưởng đang buff nhưng không có gì chạy. Đây là tình trạng hiện tại |
| B2 | Ô chọn mặc định là "Phím F1" và liệt kê cả chiêu đánh, Hồi thành, Thú Cưỡi | Dễ thêm nhầm |
| B3 | Ghi giờ buff **trước** khi bấm, không đọc kết quả | Hụt một lần là chờ cả chu kỳ, mặc định 300 s |
| B4 | Không kiểm đang cưỡi ngựa, đang niệm, đang thu thập, đang chạy | Trên ngựa chiêu không ra (log Nga My), Auto vẫn tính là xong |
| B5 | Không kiểm buff đã có trên người chưa | Buff thừa, hoặc mất buff mà không biết |
| B6 | Chết xong không xóa giờ buff cũ | Hồi sinh vẫn chờ hết chu kỳ |
| B7 | Không giữ lượt khi niệm; vòng đánh, đào khoáng, làm Q chen vào | Có thể cắt ngang chiêu niệm lâu (suy từ code) |
| B8 | Tắt hẳn khi "Tự chạy thương nhân" | Có chủ ý trong code, nhưng giao diện không ghi |
| B9 | Không có dòng log nào | Không tra được khi lỗi |

## 4. Đối chiếu

| Việc | Auto của mình | iAuto | GAuto |
|---|---|---|---|
| Phân loại chiêu | Không | Bảng ID theo nhóm | Bảng 264 dòng, 12 phái: cờ đánh, buff, đặc biệt, chu kỳ, nộ |
| Bỏ chiêu đánh thường của phái (401, 431...) | Không | Có | Các mã này không có trong bảng |
| Buff bản thân | Theo giây, không kiểm | Có buff rồi thì bỏ qua, mất mới buff lại | Danh sách riêng, có thời lượng |
| Đọc hồi chiêu | Không được | Đọc bộ nhớ | Chưa rõ, không có mã hàm |
| Nộ | Không | Kiểm 500 hoặc 1000 | Có cột nộ |
| Chiêu vị trí | Không | Gửi kèm tọa độ quái, trong 19 ô | Ghi chú "cần X Y" |

Không dùng nguyên bảng GAuto được:
- Thiên Long, Mộ Dung, Cái Bang: gần như mọi chiêu đều bật cả hai cờ, nên không phân biệt được đánh hay buff.
- Phái của DOOM (1360 đến 1394, 21 chiêu) không có trong bảng.
- Hai nguồn có chỗ khác nhau: 438 Đàm Tiếu Tự Nhược GAuto ghi là đánh, iAuto xử lý như buff.

KLAuto đã thử lọc theo từ khóa mô tả và bỏ vì nhầm nhiều. Cách họ chốt là `GetOwnerXinfa()`: chiêu môn phái từ 0 trở lên, chiêu chung là -9999 hoặc -1. Cách này bỏ được chiêu chung nhưng không tách đánh với buff. Nhóm 241 đến 249 và 274 chưa ai đo giá trị này.

## 5. Đề xuất

### Bước 0. Đo trong game (chỉ đọc, làm trước)
- `MainMenuBar_Clicked` có tồn tại không; các ô F1 đến F10 đang chứa chiêu nào.
- `GetOwnerXinfa` và mô tả của mọi chiêu trên từng nhân vật.
- Tên buff hiện trên người sau khi bấm tay từng chiêu buff.

### Bước 1. Sửa danh sách
- Mỗi chiêu mang một loại: Đánh, Buff, Hồi máu, Khác. Thứ tự tin cậy: Sandy tự chỉnh, dữ liệu kỹ năng của game qua Core, bảng ID đã kiểm, còn lại ghi "Chưa rõ".
- Khung đánh quái chỉ hiện Đánh, Chưa rõ và phím F. Khung buff chỉ hiện Buff và Chưa rõ. Chiêu chung và tân thủ ẩn; thêm ô "Hiện tất cả" để xem lại.
- Phím F hiện tên chiêu đang gắn, ví dụ "F1: Chiêu Quân Xuất Tái".
- Tự nạp lại khi số chiêu đã học thay đổi; giữ nguyên thứ tự, dấu tích và Delay cũ.
- Chiêu buff đang tích ở khung đánh (413 của Tiểu Linh): ghi log và gợi ý chuyển sang khung buff, không tự đổi.

### Bước 2. Sửa buff
- Chỉ ghi giờ khi đã thấy buff trên người hoặc thấy nhân vật vào trạng thái niệm. Hụt thì thử lại sau 5 s; hụt 3 lần thì nghỉ 60 s và ghi lý do.
- Còn buff thì bỏ qua, mất thì buff lại. So tên buff sau khi chuẩn hóa dấu, vì game ghi "Thuỷ độn" còn tên chiêu là "Thủy Độn". Không đọc được thì quay về chu kỳ giây.
- Không bấm khi đang cưỡi, niệm, thu thập, mở hội thoại; hoãn chứ không tính là đã buff.
- Dùng chung phần giữ lượt niệm của NM-04 để đào khoáng và làm Q không cắt ngang.
- Chết hoặc vào lại game thì xóa giờ buff. Danh sách trống thì hiện chữ "Chưa có chiêu buff, chọn chiêu rồi bấm Thêm".

### Bước 3. Ra chiêu qua Core (đúng quy tắc ưu tiên DLL)
- `KL3D_SkillList()`: đọc loại chiêu, bị động, kiểu mục tiêu, hồi chiêu từ dữ liệu kỹ năng client đã nạp.
- `KL3D_UseSkill(defId, mục tiêu)`: gọi hành động kỹ năng của chính game. Trong exe có lớp `CActionItem_Skill` và gói `CGCharUseSkill`, nhưng chưa tìm được hàm cụ thể; dò không khớp thì tự tắt và dùng cách Lua hiện nay.
- Có hai hàm này mới sửa dứt điểm S4, S5, S6.

Thứ tự khuyên làm: 0, 1, 2, rồi 3. Bước 1 và 2 không phải chờ bước 3.

## 6. Ảnh hưởng tới NM-04
Do S4, điều kiện "chiêu không vào hồi chiêu" trong NM-04 luôn đúng, nên hụt được xét bằng trạng thái niệm và HP. Khi review NM-04 phải kiểm kỹ trường hợp Thanh Tâm vừa ra xong, còn hồi 1,3 s, bị đếm nhầm là hụt.
