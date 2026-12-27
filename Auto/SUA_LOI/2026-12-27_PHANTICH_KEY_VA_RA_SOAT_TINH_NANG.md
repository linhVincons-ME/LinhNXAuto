# PHÂN TÍCH: Đánh theo Key và rà soát toàn bộ tính năng

- Ngày 27/12/2026. Yêu cầu của Sandy: "Đánh theo key là chọn mục tiêu theo đội trưởng trong tổ đội", tham khảo iAuto và GAuto, rà lại toàn bộ tính năng.
- Đã làm: đọc mã Auto, mã iAuto, mã GAutoFree (dịch ngược), dịch ngược tĩnh `KL3DClient.exe` (file ngày 27/12 02:58), đọc log 20 đến 27/12.
- **Chưa thử gì trong game.** Đọc bộ nhớ game đang chạy từ ngoài bị Windows từ chối (lỗi 5), nên các vị trí bộ nhớ dưới đây mới xác nhận trên file. Chưa sửa dòng code nào.
- Đặc tả sửa Key: `2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md`.

## 1. Vì sao "Key" hiện tại chưa đúng

1. **Không chọn mục tiêu theo Key.** `KL3DUI.FightStep` (`lua/kl3d_ui_helpers.lua:2343`) chỉ chạy lại gần Key rồi bật auto đánh của game. Không có chỗ nào đọc Key đang đánh con gì.
2. **Key không phải đội trưởng.** Key là nhân vật được chuột phải "Đặt làm Key nhóm" (`MainForm.cs:8518`). Chưa đặt thì đánh như 1:1.
3. **Auto đánh của game tự đổi mục tiêu.** Khi `AutoHit(1)` bật và nhân vật rảnh, client tự tìm quái thù địch còn sống **gần nhất** rồi chọn nó (0x440460 gọi 0x426520). Vì vậy dù chọn đúng quái của đội trưởng, để auto đánh bật thì mục tiêu vẫn bị đổi. Chế độ Key phải tắt `AutoHit`.

Điểm 3 cũng ảnh hưởng "Gom" và "Ưu tiên/Bỏ qua": cả hai chọn quái xong lại bật `AutoHit`.

## 2. iAuto và GAuto làm thế nào

| Tình huống | iAuto (`Class106.cs:25120`, `:26107`, `:27367`) | GAutoFree (`AutoAccount.cs:11780-12030`, `:2925`) |
|---|---|---|
| Key là ai | Đội trưởng thật của tổ đội | Người đứng đầu tổ đội (`AllMembers[0]`) |
| Biết mục tiêu bằng cách nào | Đọc nhân vật đội trưởng trong bộ nhớ: trạng thái 7 (đang ra chiêu) và mã mục tiêu | Cùng máy: đọc thẳng mục tiêu của acc đội trưởng. Khác máy: theo dõi gói tin "ai đánh ai" |
| Khi đội trưởng đang đánh | Chọn đúng con đó rồi đánh | Chọn nếu đòn đánh cách chưa tới 10 giây, đánh nếu chưa tới 5 giây và quái còn máu |
| Đội trưởng chưa đánh | Không tự chọn quái | Chờ (trừ khi bật "Đánh hỗ trợ") |
| Không thấy đội trưởng | Tự đánh như thường | Khác bản đồ thì không đánh theo; không có tổ đội thì đánh như thường |
| Chính mình là đội trưởng | Đánh như thường | Đánh như thường |

## 3. Kiếm Long có gì để làm (đọc từ client)

| Cần | Có sẵn trong game |
|---|---|
| Biết đội trưởng | Dữ liệu tổ đội: GUID đội trưởng, danh sách thành viên có GUID, mã server, bản đồ, tên. `Player:IsLeader()` so đúng GUID |
| Biết đội trưởng đang đánh ai | Mọi nhân vật đều lưu chiêu và mã mục tiêu của lần ra chiêu gần nhất: +0x148 trạng thái (7 = ra chiêu), +0x1D8 chiêu, +0x1DC mã server mục tiêu. Client ghi các ô này khi nhận tin ra chiêu của **bất kỳ ai** trong tầm nhìn, nên dùng được cả khi đội trưởng ở máy khác |
| Chọn mục tiêu | Hàm của game: `CObjectManager` ô ảo +0x50 (mã server). Hàm Lua của game làm cùng việc: `SetMainTargetFromList(mã, cần là địch, đánh luôn)` |

**Phương án đề xuất: theo đúng cách iAuto, viết trong Core.** Ưu điểm là chạy cả khi đội trưởng ở máy khác hoặc chơi tay, không phải bắt gói tin. Bổ sung cách của GAuto cho acc cùng máy: lấy mục tiêu đội trưởng đang chọn, dùng khi chưa kịp thấy chiêu đầu.

## 4. Rà soát toàn bộ tính năng

### 4.1 Lỗi mới tìm ra: gọi sai chỗ nên hàm không chạy

Game Kiếm Long đặt nhiều hàm **bên trong đối tượng** (`Player:...`, `PlayerPackage:...`), nhưng Auto kiểm tra như hàm toàn cục. Khi đó phép kiểm trả "không có hàm" và tính năng lặng lẽ không làm gì, không báo lỗi. Tìm bằng cách đối chiếu tự động bảng đăng ký hàm của client với mọi lời gọi trong Lua và `MainForm.cs`. Cần một phép đọc trong game để chốt (mục 5).

| Mã | Tính năng | Chỗ sai | Hậu quả |
|---|---|---|---|
| N1 | **Theo sau > Đội trưởng** | `MainForm.cs:6508` gọi `InTeamFollowMode`, `SendAgreeTeamFollow` toàn cục; thật ra thuộc `Player` | Không theo. Kể cả sửa xong, hàm này chỉ *đồng ý* khi đội trưởng đã bấm gọi theo |
| N2 | **Theo sau > Tên** | `MainForm.cs:6506` chỉ gọi `SetAutoRunTargetNPCName` | Hàm này chỉ ghi tên NPC đích, không ra lệnh chạy |
| N3 | **Tự sửa đồ** khi mở cửa hàng | `kl3d_ui_helpers.lua:3009`, `:4258` kiểm `IsNpcShopOpen` toàn cục (chỗ bán đồ `:2195` đã dùng đúng `KL3DUI.Fn`) | Không bao giờ sửa |
| N4 | **Tự bấm đồng ý chuyển cảnh** | `MainForm.cs:6513` và nhiều module gọi `DoConfirm` toàn cục; trong client nó là hàm của thành bang, cần tham số | Không bấm gì |
| N5 | **Hủy trang bị dỏm** | `kl3d_ui_helpers.lua:2176` kiểm `GetItemQuality` toàn cục | Hiện không hủy gì. **Không được sửa riêng lỗi này**: sửa xong mà chưa có kiểm tra loại món thì có thể hủy cả thuốc (mục A2 báo cáo 26/12) |
| N6 | **Tự duyệt đơn vào đội**, **mời acc cùng máy** khi đã có đội | `:2890`, `:2927` gọi `Player:IsTeamLeader()`; đúng phải là `Player:IsLeader()` | Đội trưởng không duyệt đơn; chỉ mời được lúc chưa có đội |
| N7 | Kiểm tra auto đánh đang bật | `:2221` kiểm `IsAutoTrainActive` toàn cục | Luôn coi là đang tắt, nên gửi lại lệnh bật/tắt mỗi nhịp |

### 4.2 Lỗi mới khác

| Mã | Tính năng | Vấn đề |
|---|---|---|
| N8 | **Tự ăn thuốc HP** | Log 20 đến 24/12: 9.896 lần dùng HP nhưng 9.616 lần báo "không làm thay đổi máu" (con số này gồm cả thuốc pet). Phần lớn là "Ngân Đan Hồ Lô" của ZzTiểuLinhzZ. Auto cứ thử mãi một món, không chuyển sang món khác. Chưa rõ vì sao game không nhận |
| N9 | **Tự ăn thuốc Pet** | 26 và 27/12: 277 lần dùng, 287 lần báo không tác dụng, chỉ 5 lần báo tìm được cách. Auto cũng không đo máu pet để biết có tác dụng. Thất bại của pet còn làm đổi luôn cách uống HP/MP vì dùng chung. Client có hàm cho pet ăn riêng (`Pet:Feed`) |
| N10 | **Tự đổi Pet cấp 30** | Nếu đồng thời chọn "Xuất Pet", mỗi 10 nhịp Auto gọi lại pet cũ (`MainForm.cs` bước 2), hai tính năng giành nhau |
| N11 | **Trị liệu và sửa đồ tại thành** | Chỉ chạy khi máu hoặc khí dưới 65% (`MainForm.cs:6528`), nên máu đầy thì không sửa đồ |
| N12 | **Dùng item theo thời gian** | Ghi mốc đã dùng trước khi biết kết quả (`RunTimedItems`); dùng hụt vẫn phải chờ hết chu kỳ |
| N13 | **Kỹ năng có Delay** | Tính là đã ra chiêu dù chiêu chưa ra được, nên chiêu bị trễ cả chu kỳ |
| N14 | **Tự nhặt** khi đánh theo Key | Tắt đánh và chạy đi nhặt tối đa 4 giây mỗi bọc, tách khỏi đội |
| N15 | **Buff Nga My**, chọn đồng đội dự phòng | `:1689` gọi `SetMainTargetFromList` thiếu tham số. Ít ảnh hưởng vì đường chính vẫn có |
| N16 | "Tên" trong chế độ đánh | Ở Auto này là tên **quái**; ở GAuto là tên **người** cần đánh theo |

### 4.3 Từng tab

| Tab | Tính năng | Kết quả rà |
|---|---|---|
| Tổng hợp | 1:1 | Đường gọi đúng |
| | Gom, Ưu tiên/Bỏ qua | Bị auto đánh của game đổi sang quái gần nhất (mục 1.3) |
| | Key | Sai, sửa theo SPEC KEY-01 |
| | Tên quái, Pet, Bán kính, Lên bãi | Không thấy lỗi mới |
| | Theo sau | N1, N2 |
| | HP, MP, Pet | N8, N9; và A4, A5 báo cáo 26/12 (có thể bán thuốc khi cửa hàng mở, nhận nhầm món theo mô tả) |
| | Buff Nga My | N15 |
| Kỹ năng | Xoay chiêu, buff chu kỳ | N13. Tự vệ PK đang khóa |
| Vật phẩm | Nhặt, lọc nhặt, hủy, bán, mua | A1 đến A3 báo cáo 26/12 **vẫn còn nguyên**; N3, N5, N12. Đầy túi về thành rồi đứng đó, kể cả đang làm nhiệm vụ |
| Thương nhân | Full auto | Lỗi nhận phiếu 14:45 ngày 27/12 là do đếm thiếu lượt; đã có SPEC FIX-27, đang ở bản sao |
| Nhiệm vụ | Q Bang, Sư Môn, Q123, Tàng Bảo Đồ | Log 26, 27/12 chủ yếu là dừng vì đủ lượt. Q123 tự ra phó bản và Q Bang tọa độ đang sửa ở luồng riêng |
| | Kỳ Cuộc, Ác Tặc, Ác Bá, Túc Cầu | Đang làm ở PB-01, không trùng việc |
| | Linh Thú, Cầu Phúc | Mới là demo, chưa hoàn chỉnh |
| | Các ô khóa | Giữ khóa, lý do như báo cáo 26/12 |
| Tiện ích | Tổ đội | N6 |
| | Tự đồng ý lời mời acc cùng máy, rao chat, tự lên cấp, tự cộng điểm | Không thấy lỗi mới. Cộng điểm không hoàn tác được |
| | Bấm đồng ý | N4 |
| Menu | Đổi pet, trị liệu | N10, N11 |
| | Triệu tập, ẩn game, đăng nhập lại, gom log | Không thấy lỗi mới |
| Thời trang | Xem thử đồ | Chỉ xem lại đường gọi, không thử |

Không thấy lỗi mới nghĩa là đọc mã không thấy, không phải đã thử chạy.

## 5. Thứ tự đề xuất

| Bước | Việc | Lý do |
|---|---|---|
| 1 | Lệnh chỉ đọc trong game: in ra hàm nào có thật, đọc trạng thái và mục tiêu của đội trưởng | Chốt mục 3 và 4.1 trước khi viết code. Cần 2 nhân vật chung đội |
| 2 | KEY-01 cùng N1, N2, N7 | Đúng yêu cầu chính, dùng chung phần đọc đội trưởng |
| 3 | Chặn mất đồ: A1 đến A5, N5 | Đang có trong bản hiện hành |
| 4 | N3, N4, N6, N8 đến N13, và Gom, Ưu tiên/Bỏ qua | Sửa nhỏ, độc lập |
| 5 | Vòng về thành, bán, mua, sửa, quay lại bãi | Đợt 2 báo cáo 26/12 |
