# HEAL-02: Kiểm tra tự hồi máu / mana khi bật nhiệm vụ

- Ngày: 31/12/2026, máy công ty. Claude phân tích, chưa sửa code.
- Nguồn: `bin/logs/Auto_2026-12-31.log` (tới 13:44), `bin/KL3DAuto.ini`, `MainForm.cs`, `kl3d_ui_helpers.lua`, ảnh Sandy gửi (log trên ảnh 13:34).

## 1. Đã xác nhận
- Trong `MainForm.cs`, `AutoEat` được gọi trước phần nhiệm vụ và không có điều kiện nào tắt nó khi tích nhiệm vụ hay Chạy tuần tự.
- Mana vẫn được uống khi Chạy tuần tự và Q bang đang chạy. ZzHàNhizZ: 13:19:31, 13:25:20, 13:25:49, 13:32:18, 13:35:37, 13:36:30, 13:39:50. ZzTiểuLinhzZ cũng uống nhiều lần từ 11:40 tới 13:37.
- Lúc chụp ảnh, máu và mana của cả hai đều trên mốc, nên Auto chưa uống là đúng cấu hình:

| Nhân vật | Máu / mốc | Mana / mốc |
|---|---|---|
| ZzHàNhizZ | 61% / 60 | 22% / 20 |
| ZzTiểuLinhzZ | 82% / 70 | 44% / 40 |

- Đang cưỡi ngựa thì không uống (HEAL-01, Sandy quyết định 28/12).

## 2. Chưa xác nhận
- **Cả ngày không có lần uống thuốc MÁU nào** ở cả hai nhân vật. Log không ghi % máu nên không biết do máu chưa xuống dưới mốc hay do uống không được.
- Log ngày 28/12 và 31/12 không có lần uống máu nào kể từ ITEM-01 (28/12, nhận thuốc theo mã). Chưa có bằng chứng trong game rằng thuốc máu chạy sau thay đổi đó. Bảng GAuto ghi Kim Đan Hồ Lô là 31000000 và 31000005, cả hai nằm trong dải đang nhận; chưa đối chiếu được với bảng vật phẩm của Kiếm Long.

## 3. Lỗ hổng thấy trong code
Khi máu hoặc mana dưới mốc mà túi không có món nào Auto nhận ra, `AutoEat` im lặng, không ghi log. Nhìn từ ngoài giống như chức năng không chạy.

## 4. Cách thử
Xuống ngựa, đặt mốc máu cao hơn % máu hiện tại, chờ vài giây. Có dòng `Tự hồi phục: HP:...` là thuốc máu chạy. Không có dòng đó thì cần tên thuốc máu trong túi.

## 5. Đề xuất (chờ Sandy)
- Ghi log khi thiếu máu / mana mà không tìm thấy thuốc, kèm mã và tên món gần giống trong túi, tối đa 1 lần mỗi 5 phút.
- Thêm % máu và mana vào dòng `Tự hồi phục`.
- Nếu mục 4 không uống: bổ sung mã thuốc máu còn thiếu.

## 6. Bổ sung: Kinh Mạch Nghịch Hành (KMNH, Tinh Túc)
- Menu KMNH đang bật (`menu.kmnh=1`). Log 31/12: ZzHàNhizZ dùng 51 lần từ 11 giờ tới 12:52:02, có cả lúc Q bang và Chạy tuần tự đang chạy. Sau 12:52 không dùng lần nào (xem log tới lúc viết). Buff Thuỷ độn có trong danh sách buff đã log lúc 11 giờ.
- KMNH đổi máu lấy khí, điều kiện cố định trong `MainForm.cs`: khí < 70% **và máu > 70%**, không cưỡi ngựa, không mở hội thoại NPC.
- Mốc uống máu của ZzHàNhizZ là 60. Khi máu nằm từ 60% tới 70% thì KMNH không chạy (máu không trên 70) mà thuốc máu cũng không uống (máu chưa dưới 60). Khí cạn dần tới 20% rồi mới uống bình khí. Ảnh 13:34 đúng trạng thái này: máu 61%, khí 22%.
- Suy luận (log không ghi % máu): máu vào khoảng 60-70% sau 12:52. Khớp với lần uống mana đầu tiên lúc 13:19:31.
- Cách xử lý không cần sửa code: đặt mốc máu của nhân vật Tinh Túc trên 70, ví dụ 75. Bước này cũng là phép thử thuốc máu ở mục 4.
- Đề xuất code (chờ Sandy): khi KMNH bật và khí < 70% mà máu <= 70%, tự uống thuốc máu tới trên 70% dù mốc máu đặt thấp hơn.
