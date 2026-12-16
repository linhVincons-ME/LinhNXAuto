# PHÂN TÍCH: Danh sách Q bang theo từng loại, và Q "Tìm món" đang bị xử lý sai

Ngày 2026-12-16. Chỉ phân tích, chưa sửa code. Nguồn: script và bảng của server gốc TLBB (`event/city/ecity_*.lua`, `MissionItem_HashTable.txt`, `ShopTable.txt`, `general_recipe.lua`, `foodmat.lua`, `*_growpoint.txt`), log thật của Auto tới 16/12 13:42, và `lua/modules/mod_q_bang.lua` (bản QB-16; số dòng bên dưới theo bản này).

**Giới hạn:** danh sách món, công thức, tỉ lệ và bãi lấy từ server gốc TLBB. Kiếm Long có thể đã chỉnh. Dòng nào ghi "đã gặp" là có trong log thật.

## 1. Kết luận

1. Sandy nói đúng. Q ghi "(Có thể dùng kỹ năng ... để thu thập / chế tạo)" không phải Q đi mua. Tôn Tiến Bảo không bán nhóm này.
2. Log 16/12: ZzHàNhizZ 12:01 nhận "Sinh Thái Nhục Tùng", 12:03:50 lật 10 trang không có rồi **DỪNG** `KHONG_AI_BAN`. ZzTiểuLinhzZ 12:49 nhận "Kim Ngân Hoa", 12:50:54 cũng dừng như vậy.
3. Nguyên nhân: hàm `Tim` (dòng 2371) không đọc phần trong ngoặc. Mọi Q "Tìm" không ghi người bán đều bị đưa vào Tiền Trang.
4. Phần trong ngoặc đủ để phân loại:

| Phần trong ngoặc của Q | Cách làm đúng | Auto đang làm | Kết quả |
|---|---|---|---|
| "Có thể đến chỗ ... Hà Sinh Tài / Chúc Tam Niệm ... để mua" | Tới NPC đó mua | `BuyAtAim` (2244) | Đúng. Đã mua Nguyên Hồ, Tỳ Bà, Trữ Ma, Ngân Khoáng Thạch |
| Không có ngoặc, món mã 20108xxx (đồ rơi từ quái) | Mua ở Tôn Tiến Bảo | `Tim` (2371) | Đúng. Mọi món nhóm này trong danh sách Q đều có trong shop 122-131 |
| "kỹ năng hái thuốc để thu thập" | Hái ở bãi | `Tim`, vào Tiền Trang | **SAI**, dừng |
| "kỹ năng khai khoáng để thu thập" | Đào ở bãi | `Tim`, vào Tiền Trang | **SAI**, dừng |
| "kỹ năng trồng trọt để thu thập" | Trồng rồi gặt | `Tim`, vào Tiền Trang | **SAI**, dừng |
| "kỹ năng nấu ăn để chế tạo" | Nấu, hoặc có sẵn món | `Tim`, vào Tiền Trang | **SAI**, dừng |
| "Đáp đúng ..." (câu thơ) | Trả lời ở NPC | `Tim`, vào Tiền Trang | **SAI** theo code, chưa gặp trong log |

Auto đã kiểm túi trước khi đi mua (`_CountBagItemExact`, 1450), nên nếu bỏ sẵn món vào túi thì Q vẫn trả được.

## 2. Danh sách đầy đủ theo từng chữ

Mỗi lần nhận, server bốc ngẫu nhiên đều một Q con của chữ đó.

| Chữ (NPC) | Mã | Loại Q | Auto xử lý (dòng) | Đánh giá |
|---|---|---|---|---|
| **Công Trình** (Mã Ứng Hùng 65,55), cấp 20 | 600003 | Tìm 1 món | `H.CongTrinh` 2604, `Tim` | Đúng với đồ mua; **sai với khoáng phải đào** |
| | 600004 | Diệt trộm, phó bản | `GiverAll` 2535 | Đúng, đã gặp |
| | 600005 | Giao vũ khí cho NPC | `TalkR` 1352 | Đúng, đã gặp |
| | 600006 | Đánh quái lấy N món | `Fight` 1791 | Đúng, đã gặp |
| **Phát Triển / Nông** (Châu Thế Hữu 129,99), cấp 30 | 600008 | Tìm 1 món | `H.PhatTrien` 2621, `Tim` | Đúng với đồ mua; **sai với món nấu ăn và cây trồng** |
| | 600009 | Hộ tống thú | `GiverAll` | Đúng, đã gặp |
| | 600010 | Giao cây tươi cho NPC | `TalkR` | Đúng, đã gặp |
| | 600011 | Đánh quái lấy N mầm/hạt | `Fight` | Đúng, đã gặp |
| **Kỹ Thuật / Thư** (Cầu Tả), cấp 40 | 600013 | Câu thơ cổ, 3 đáp án | `H.KyThuat` 2656, `Tim` | **Sai**: đi Tiền Trang |
| | 600014 | Diệt đố quái Thư Các, phó bản | `GiverAll` | Theo code là đúng, chưa gặp |
| | 600015 | Giao sách cho NPC | `TalkR` | Theo code là đúng, chưa gặp |
| | 600016 | Đánh quái cướp lại N món | `Fight` | Theo code là đúng, chưa gặp |
| **Thương Nghiệp** (Mục Dịch 46,91), cấp 40 | 600018 | Tìm 1 món | `H.ThuongNghiep` 2673, `Tim` | Đúng với đồ mua; **sai với cây thuốc phải hái** |
| | 600019 | Đuổi ác bá ở chợ, phó bản | `GiverAll` | Đúng, đã gặp |
| | 600020 | Báo NPC trả nợ / lấy hàng | `TalkR` | Đúng sau QB-16 |
| | 600021 | Đánh quái lấy Sổ Thu Chi | `AimNpcOrFight` 1962 | Đúng, đã gặp |
| **Khuếch Trương / Trường** (Đồng Phù Dung 148,96), cấp 40 | 600024 | Đưa thư kết giao | `TalkR` | Đúng, đã gặp |
| | 600025 | Chỉ điểm đệ tử, phó bản | `GiverAll` | Đúng, đã gặp |
| | 600026 | Cứu viện môn phái | `TalkR` | Đúng: chạy thật xong Q lúc 16/12 13:54 (ZzHàNhizZ, Thiên Sơn) |
| | 600027 | Tìm 1-3 món | `H.KhuyechTruong` 2638, `Tim` | Đúng: tất cả là đồ 20108xxx |
| **Quốc Phòng / Binh** (Võ Đại Uy) | 600031 | Tuần La lệnh, bắt gián điệp | `QuocPhong` 2789 | Đã sửa 15/12, chờ chạy thật |
| | 600032 | Truy bắt kẻ phản bội | `QuocPhong` | Theo code là đúng, chưa gặp |
| | 600033 | Chuyển tình báo cho NPC | `QuocPhong` | Theo code là đúng, chưa gặp |
| | 600034 | Ám sát tham quan | `QuocPhong` | Theo code là đúng, chưa gặp |
| | 600044 | Phản kích, giết N quái | `Fight` | Theo code là đúng, chưa gặp |
| **Xây Dựng** (Đại Chủ Quản), cấp 10 | 600036 | Mượn dụng cụ của NPC | `H.XayDung` 2551 | Đúng, đã gặp |
| | 600037 | Đuổi kẻ gây sự (Q phụ của 600036) | phó bản | Chưa gặp |
| | 600038 | Đánh quái lấy vật liệu | `AimNpcOrFight` | Đúng, đã gặp |
| | 600039 | Giết thủ lĩnh, phó bản | `GiverAll` | Đã gặp |
| **Nghiên Cứu** (Đại Chủ Quản), cấp 10 | 600041 | Tìm tâm đắc từ quái | `H.NghienCuu` 2568 | Chưa gặp, chưa kiểm chứng |
| | 600042 | Tìm hợp chất | `H.NghienCuu` | Chưa gặp, chưa kiểm chứng |
| | 600043 | Tìm 1 món | `Tim` | Đúng: cấp 1-5 đều là đồ 20108xxx |

Ngoài ra có 600045 (lấy tình báo thành bang khác, đi theo tổ đội). Đây không phải Q vòng của 8 chữ và Auto không làm.

## 3. Q "Tìm món": đủ món theo cấp công trình của thành bang

"Cấp" là cấp của công trình tương ứng trong thành. Ở cấp thấp nhất, món đã gặp trong log khớp với danh sách này.

### 3.1 Thương Nghiệp 600018

| Cấp | Mua ở NPC | Phải hái thuốc | Phải đào khoáng | Không ghi nguồn, không có ở Tôn Tiến Bảo | Tôn Tiến Bảo |
|---|---|---|---|---|---|
| 1 | Bạch Anh, Bồ Hoàng, Xuyên Bối, Nguyên Hồ, Tỳ Bà | Cam Thảo, Kim Ngân Hoa | - | - | Kỳ Đặc Vị Tuyến, Quái Vị Nhục, Tàn Khuyết Nội Đan, Lục Sắc Dịch Thể, Hồng Sắc Dịch Thể, Máu của quái vật |
| 2 | Tỳ Bà, Cẩu Kỷ, Trầm Hương | Cam Thảo, Kim Ngân Hoa, Hoàng Cầm, Đỗ Trọng, Thương Thuật, Phục Linh | - | - | Tàn Khuyết Nội Đan, Hoàn Chỉnh Nội Đan, Phát Quang Nội Đan, Máu của quái vật, Lông của quái vật, Móng vuốt kỳ lạ |
| 3 | - | Đỗ Trọng, Thương Thuật, Phục Linh, Phòng Phong, Hương Nhu, Hoàng Liên, Đương Qui, Quế Tâm, Hương Phụ | - | - | Phát Quang Nội Đan, Hoàn Mỹ Nội Đan, Thiểm Lượng Nội Đan, Móng vuốt kỳ lạ, Hắc ám nha xỉ, Dã man chi huyết |
| 4 | - | Đương Qui, Quế Tâm, Hương Phụ, Hoắc Hương, Hồi Thần Thảo, Thủ Ô | - | Đông Trùng Hạ Thảo, Long Quì Tử | Thiểm Lượng Nội Đan, Vô Hà Nội Đan, Thú Đan, Dã man chi huyết, Mảnh Linh Đan, Linh Đan |
| 5 | - | Hoắc Hương, Hồi Thần Thảo, Thủ Ô | - | Đông Trùng Hạ Thảo, Long Quì Tử, Tượng Bối, Nhân Sâm | Vô Hà Nội Đan, Thú Đan, Yêu Đan, Mảnh Linh Đan, Linh Đan, Dị Đan |
| 6 | - | Đương Qui, Quế Tâm, Hương Phụ, Hoắc Hương, Hồi Thần Thảo, Thủ Ô | - | Đông Trùng Hạ Thảo, Long Quì Tử | Thiểm Lượng Nội Đan, Vô Hà Nội Đan, Thú Đan, Dã man chi huyết, Mảnh Linh Đan, Linh Đan |

### 3.2 Công Trình 600003

| Cấp | Mua ở NPC | Phải hái thuốc | Phải đào khoáng | Không ghi nguồn, không có ở Tôn Tiến Bảo | Tôn Tiến Bảo |
|---|---|---|---|---|---|
| 1 | Đồng Khoáng Thạch, Thiết Khoáng Thạch, Ngân Khoáng Thạch | - | - | - | Hoại Trạo Đao Bỉnh, Tàn Khuyết Đao Bỉnh, Phá Tổn Đao Bỉnh, Hoại Trạo Thương Cán, Tàn Khuyết Thương Cán, Phá Tổn Thương Cán, Hoại Trạo Kiếm Sao, Tàn Khuyết Kiếm Sao, Phá Tổn Kiếm Sao, Hoại Trạo Song Côn, Tàn Khuyết Song Côn, Phá Tổn Song Côn, Hoại Trạo Phiến Cốt, Tàn Khuyết Phiến Cốt, Phá Tổn Phiến Cốt, Hoại Trạo Hoàn Phiến, Tàn Khuyết Hoàn Phiến, Phá Tổn Hoàn Phiến |
| 2 | Ngân Khoáng Thạch, Hàn Thiết Khoáng Thạch | - | Kim Khoáng Thạch | - | Phá Tổn Đao Bỉnh, Phá Cựu Đao Bỉnh, Hoàn Hảo Đao Bỉnh, Phá Tổn Thương Cán, Phá Cựu Thương Cán, Hoàn Hảo Thương Cán, Phá Tổn Kiếm Sao, Phá Cựu Kiếm Sao, Hoàn Hảo Kiếm Sao, Phá Tổn Song Côn, Phá Cựu Song Côn, Hoàn Hảo Song Côn, Phá Tổn Phiến Cốt, Phá Cựu Phiến Cốt, Hoàn Hảo Phiến Cốt, Phá Tổn Hoàn Phiến, Phá Cựu Hoàn Phiến, Hoàn Hảo Hoàn Phiến |
| 3 | - | - | Kim Khoáng Thạch, Huyền Thiết Khoáng Thạch, Thủy Tinh Khoáng Thạch | - | Hoàn Hảo Đao Bỉnh, Phổ Thông Đao Bỉnh, Phát Quang Đao Bỉnh, Hoàn Hảo Thương Cán, Phổ Thông Thương Cán, Phát Quang Thương Cán, Hoàn Hảo Kiếm Sao, Phổ Thông Kiếm Sao, Phát Quang Kiếm Sao, Hoàn Hảo Song Côn, Phổ Thông Song Côn, Phát Quang Song Côn, Hoàn Hảo Phiến Cốt, Phổ Thông Phiến Cốt, Phát Quang Phiến Cốt, Hoàn Hảo Hoàn Phiến, Phổ Thông Hoàn Phiến, Phát Quang Hoàn Phiến |
| 4 | - | - | Thủy Tinh Khoáng Thạch, Phỉ Thúy Khoáng Thạch, Chấn Vũ Khoáng Thạch | - | Phát Quang Đao Bỉnh, Hoàn Mỹ Đao Bỉnh, Thiểm Lượng Đao Bỉnh, Phát Quang Thương Cán, Hoàn Mỹ Thương Cán, Thiểm Lượng Thương Cán, Phát Quang Kiếm Sao, Hoàn Mỹ Kiếm Sao, Thiểm Lượng Kiếm Sao, Phát Quang Song Côn, Hoàn Mỹ Song Côn, Thiểm Lượng Song Côn, Phát Quang Phiến Cốt, Hoàn Mỹ Phiến Cốt, Thiểm Lượng Phiến Cốt, Phát Quang Hoàn Phiến, Hoàn Mỹ Hoàn Phiến, Thiểm Lượng Hoàn Phiến |
| 5 | - | - | Phỉ Thúy Khoáng Thạch, Chấn Vũ Khoáng Thạch, Long Huyết Khoáng Thạch | - | Hoàn Mỹ Đao Bỉnh, Thiểm Lượng Đao Bỉnh, Thất Thái Đao Bỉnh, Hoàn Mỹ Thương Cán, Thiểm Lượng Thương Cán, Thất Thái Thương Cán, Hoàn Mỹ Kiếm Sao, Thiểm Lượng Kiếm Sao, Thất Thái Kiếm Sao, Hoàn Mỹ Song Côn, Thiểm Lượng Song Côn, Thất Thái Song Côn, Hoàn Mỹ Phiến Cốt, Thiểm Lượng Phiến Cốt, Thất Thái Phiến Cốt, Hoàn Mỹ Hoàn Phiến, Thiểm Lượng Hoàn Phiến, Thất Thái Hoàn Phiến |
| 6 | - | Đương Qui, Quế Tâm, Hương Phụ, Hoắc Hương, Hồi Thần Thảo, Thủ Ô | - | Đông Trùng Hạ Thảo, Long Quì Tử | Thiểm Lượng Nội Đan, Vô Hà Nội Đan, Thú Đan, Dã man chi huyết, Mảnh Linh Đan, Linh Đan |

### 3.3 Phát Triển 600008

| Cấp | Mua ở NPC | Phải trồng | Phải nấu ăn |
|---|---|---|---|
| 1 | Tiểu Mạch, Đại Mễ, Trữ Ma, Thảo Miên | - | Dầu tiền, Khảo Ngọc Mễ, Lục Đậu Cao, Chi Ma Bính, Nhục Ty Hương Cô, Cô Thương Nhục, Sinh Thái Nhục Tùng, Tương Ngưu Nhục, Mễ Chỉ Bính, Nhất Phẩm Chúc, Hoa Sinh Thang Viên, Hồng Đậu Phạn, Quả Nhân Đậu Bì |
| 2 | Ngọc Mễ, Hoa Sinh, Á Ma, Mộc Miên | - | Khảo Ngọc Mễ, Chi Ma Bính, Cô Thương Nhục, Tương Ngưu Nhục, Mễ Chỉ Bính, Nhất Phẩm Chúc, Hoa Sinh Thang Viên, Hồng Đậu Phạn, Quả Nhân Đậu Bì, Tứ Hỷ Hoàn Tử, Bánh Ngư Hương Gia, Toan Lạp Ngư Phiến, Tửu Chưng Kê |
| 3 | - | Hồng Thự, Cao Lương, Hoàng Ma, Vân Miên | Cẩm Sắc Sao Phạn, Bánh khoai, Nhu Mễ Cao, Dầu Diện Cân, Hạnh Nhân Tô, Thanh Minh Ba, Khiếu Hóa Kê, Kiêu Chấp Ngư Phiến, Mã Nghĩa Thượng Thụ, Tạc Hoàng Hoa Ngư, Quan Thang Bao, Lạp Thiêu Hương Loa, Đào Tô, Đồng Tử Cao, Diệp Nhi Ba, Từ Ba, Tam Tiên Quyển, Hồng Muộn Hùng Trảo, Tử Thái Thang, Hồng Thiêu Giáp Ngư, Bài Cốt Chúc |
| 4 | - | Chi Ma, Lục Đậu, Cẩn Ma, Nhung Miên | Hương Cô Thái Bao, Ba Tiêu Ham Phạn, Bát Trân Thuẫn Kê Thang, Phấn Chưng Áp Nhục, Đề Ty Phát Cao, Bánh Hồng Đậu Bản Tử, Kim Bao Ngân, Liên Tử Ý Mễ Canh, Thanh Tố Nhu Mễ Từ, Nhục Hoàn Hồ Lạp Thang, Túy Bài Cốt, Hồng Đậu Thiêu Trư Thủ, Đại Đế Bát Hải Sâm, Ma Lạt Áp Châm, Hương Cô Hoạt Kê, Phỉ Thúy Song Đông Đế Bàng, Sơn Tiêu Chưng Hoản |
| 5 | - | Chi Ma, Lục Đậu, Cẩn Ma, Nhung Miên | Hương Cô Thái Bao, Ba Tiêu Ham Phạn, Bát Trân Thuẫn Kê Thang, Phấn Chưng Áp Nhục, Đề Ty Phát Cao, Bánh Hồng Đậu Bản Tử, Kim Bao Ngân, Liên Tử Ý Mễ Canh, Thanh Tố Nhu Mễ Từ, Nhục Hoàn Hồ Lạp Thang, Túy Bài Cốt, Hồng Đậu Thiêu Trư Thủ, Đại Đế Bát Hải Sâm, Ma Lạt Áp Châm, Hương Cô Hoạt Kê, Phỉ Thúy Song Đông Đế Bàng, Sơn Tiêu Chưng Hoản |
| 6 | - | Chi Ma, Lục Đậu, Cẩn Ma, Nhung Miên | Hương Cô Thái Bao, Ba Tiêu Ham Phạn, Bát Trân Thuẫn Kê Thang, Phấn Chưng Áp Nhục, Đề Ty Phát Cao, Bánh Hồng Đậu Bản Tử, Kim Bao Ngân, Liên Tử Ý Mễ Canh, Thanh Tố Nhu Mễ Từ, Nhục Hoàn Hồ Lạp Thang, Túy Bài Cốt, Hồng Đậu Thiêu Trư Thủ, Đại Đế Bát Hải Sâm, Ma Lạt Áp Châm, Hương Cô Hoạt Kê, Phỉ Thúy Song Đông Đế Bàng, Sơn Tiêu Chưng Hoản |

### 3.4 Khuếch Trương 600027 và Nghiên Cứu 600043

Cấp 1-5: mọi món đều có ở Tôn Tiến Bảo. Cấp 6: cả hai chỉ hỏi Dịch Dung Đan (shop 19), chưa có đường mua trong Auto.

| Cấp | Khuếch Trương 600027 | Nghiên Cứu 600043 |
|---|---|---|
| 1 | Hoại Trạo Thiên Nhãn, Tàn Khuyết Thiên Nhãn, Phá Tổn Thiên Nhãn, Hoại Trạo Địa Tâm, Tàn Khuyết Địa Tâm, Phá Tổn Địa Tâm, Hoại Trạo Huyền Ty, Tàn Khuyết Huyền Ty, Phá Tổn Huyền Ty, Hoại Trạo Hoàng Cốt, Tàn Khuyết Hoàng Cốt, Phá Tổn Hoàng Cốt, Hoại Trạo Băng Cơ, Tàn Khuyết Băng Cơ, Phá Tổn Băng Cơ, Hoại Trạo Tuyết Phách, Tàn Khuyết Tuyết Phách, Phá Tổn Tuyết Phách, Hoại Trạo Hàn Vân, Tàn Khuyết Hàn Vân, Phá Tổn Hàn Vân | Hoại Trạo Đao Bỉnh, Tàn Khuyết Đao Bỉnh, Hoại Trạo Thương Cán, Tàn Khuyết Thương Cán, Hoại Trạo Kiếm Sao, Tàn Khuyết Kiếm Sao, Hoại Trạo Song Côn, Tàn Khuyết Song Côn, Hoại Trạo Phiến Cốt, Tàn Khuyết Phiến Cốt, Hoại Trạo Hoàn Phiến, Tàn Khuyết Hoàn Phiến, Hoại Trạo Thiên Nhãn, Tàn Khuyết Thiên Nhãn, Hoại Trạo Địa Tâm, Tàn Khuyết Địa Tâm, Hoại Trạo Huyền Ty, Tàn Khuyết Huyền Ty, Hoại Trạo Hoàng Cốt, Tàn Khuyết Hoàng Cốt, Hoại Trạo Băng Cơ, Tàn Khuyết Băng Cơ, Hoại Trạo Tuyết Phách, Tàn Khuyết Tuyết Phách, Hoại Trạo Hàn Vân, Tàn Khuyết Hàn Vân, Kỳ Đặc Vị Tuyến, Quái Vị Nhục, Lục Sắc Dịch Thể, Hồng Sắc Dịch Thể |
| 2 | Phá Tổn Thiên Nhãn, Phá Cựu Thiên Nhãn, Hoàn Hảo Thiên Nhãn, Phá Tổn Địa Tâm, Phá Cựu Địa Tâm, Hoàn Hảo Địa Tâm, Phá Tổn Huyền Ty, Phá Cựu Huyền Ty, Hoàn Hảo Huyền Ty, Phá Tổn Hoàng Cốt, Phá Cựu Hoàng Cốt, Hoàn Hảo Hoàng Cốt, Phá Tổn Băng Cơ, Phá Cựu Băng Cơ, Hoàn Hảo Băng Cơ, Phá Tổn Tuyết Phách, Phá Cựu Tuyết Phách, Hoàn Hảo Tuyết Phách, Phá Tổn Hàn Vân, Phá Cựu Hàn Vân, Hoàn Hảo Hàn Vân | Phá Tổn Đao Bỉnh, Phá Cựu Đao Bỉnh, Phá Tổn Thương Cán, Phá Cựu Thương Cán, Phá Tổn Kiếm Sao, Phá Cựu Kiếm Sao, Phá Tổn Song Côn, Phá Cựu Song Côn, Phá Tổn Phiến Cốt, Phá Cựu Phiến Cốt, Phá Tổn Hoàn Phiến, Phá Cựu Hoàn Phiến, Phá Tổn Thiên Nhãn, Phá Cựu Thiên Nhãn, Phá Tổn Địa Tâm, Phá Cựu Địa Tâm, Phá Tổn Huyền Ty, Phá Cựu Huyền Ty, Phá Tổn Hoàng Cốt, Phá Cựu Hoàng Cốt, Phá Tổn Băng Cơ, Phá Cựu Băng Cơ, Phá Tổn Tuyết Phách, Phá Cựu Tuyết Phách, Phá Tổn Hàn Vân, Phá Cựu Hàn Vân, Tàn Khuyết Nội Đan, Hoàn Chỉnh Nội Đan, Máu của quái vật, Lông của quái vật |
| 3 | Hoàn Hảo Thiên Nhãn, Phổ Thông Thiên Nhãn, Phát Quang Thiên Nhãn, Hoàn Hảo Địa Tâm, Phổ Thông Địa Tâm, Phát Quang Địa Tâm, Hoàn Hảo Huyền Ty, Phổ Thông Huyền Ty, Phát Quang Huyền Ty, Hoàn Hảo Hoàng Cốt, Phổ Thông Hoàng Cốt, Phát Quang Hoàng Cốt, Hoàn Hảo Băng Cơ, Phổ Thông Băng Cơ, Phát Quang Băng Cơ, Hoàn Hảo Tuyết Phách, Phổ Thông Tuyết Phách, Phát Quang Tuyết Phách, Hoàn Hảo Hàn Vân, Phổ Thông Hàn Vân, Phát Quang Hàn Vân | Hoàn Hảo Đao Bỉnh, Phổ Thông Đao Bỉnh, Hoàn Hảo Thương Cán, Phổ Thông Thương Cán, Hoàn Hảo Kiếm Sao, Phổ Thông Kiếm Sao, Hoàn Hảo Song Côn, Phổ Thông Song Côn, Hoàn Hảo Phiến Cốt, Phổ Thông Phiến Cốt, Hoàn Hảo Hoàn Phiến, Phổ Thông Hoàn Phiến, Hoàn Hảo Thiên Nhãn, Phổ Thông Thiên Nhãn, Hoàn Hảo Địa Tâm, Phổ Thông Địa Tâm, Hoàn Hảo Huyền Ty, Phổ Thông Huyền Ty, Hoàn Hảo Hoàng Cốt, Phổ Thông Hoàng Cốt, Hoàn Hảo Băng Cơ, Phổ Thông Băng Cơ, Hoàn Hảo Tuyết Phách, Phổ Thông Tuyết Phách, Hoàn Hảo Hàn Vân, Phổ Thông Hàn Vân, Phát Quang Nội Đan, Hoàn Mỹ Nội Đan, Móng vuốt kỳ lạ, Hắc ám nha xỉ |
| 4 | Phát Quang Thiên Nhãn, Hoàn Mỹ Thiên Nhãn, Thiểm Lượng Thiên Nhãn, Phát Quang Địa Tâm, Hoàn Mỹ Địa Tâm, Thiểm Lượng Địa Tâm, Phát Quang Huyền Ty, Hoàn Mỹ Huyền Ty, Thiểm Lượng Huyền Ty, Phát Quang Hoàng Cốt, Hoàn Mỹ Hoàng Cốt, Thiểm Lượng Hoàng Cốt, Phát Quang Băng Cơ, Hoàn Mỹ Băng Cơ, Thiểm Lượng Băng Cơ, Phát Quang Tuyết Phách, Hoàn Mỹ Tuyết Phách, Thiểm Lượng Tuyết Phách, Phát Quang Hàn Vân, Hoàn Mỹ Hàn Vân, Thiểm Lượng Hàn Vân | Phát Quang Đao Bỉnh, Hoàn Mỹ Đao Bỉnh, Phát Quang Thương Cán, Hoàn Mỹ Thương Cán, Phát Quang Kiếm Sao, Hoàn Mỹ Kiếm Sao, Phát Quang Song Côn, Hoàn Mỹ Song Côn, Phát Quang Phiến Cốt, Hoàn Mỹ Phiến Cốt, Phát Quang Hoàn Phiến, Hoàn Mỹ Hoàn Phiến, Phát Quang Thiên Nhãn, Hoàn Mỹ Thiên Nhãn, Phát Quang Địa Tâm, Hoàn Mỹ Địa Tâm, Phát Quang Huyền Ty, Hoàn Mỹ Huyền Ty, Phát Quang Hoàng Cốt, Hoàn Mỹ Hoàng Cốt, Phát Quang Băng Cơ, Hoàn Mỹ Băng Cơ, Phát Quang Tuyết Phách, Hoàn Mỹ Tuyết Phách, Phát Quang Hàn Vân, Hoàn Mỹ Hàn Vân, Thiểm Lượng Nội Đan, Vô Hà Nội Đan, Dã man chi huyết, Mảnh Linh Đan |
| 5 | Hoàn Mỹ Thiên Nhãn, Thiểm Lượng Thiên Nhãn, Thất Thái Thiên Nhãn, Hoàn Mỹ Địa Tâm, Thiểm Lượng Địa Tâm, Thất Thái Địa Tâm, Hoàn Mỹ Huyền Ty, Thiểm Lượng Huyền Ty, Thất Thái Huyền Ty, Hoàn Mỹ Hoàng Cốt, Thiểm Lượng Hoàng Cốt, Thất Thái Hoàng Cốt, Hoàn Mỹ Băng Cơ, Thiểm Lượng Băng Cơ, Thất Thái Băng Cơ, Hoàn Mỹ Tuyết Phách, Thiểm Lượng Tuyết Phách, Thất Thái Tuyết Phách, Hoàn Mỹ Hàn Vân, Thiểm Lượng Hàn Vân, Thất Thái Hàn Vân | Thiểm Lượng Đao Bỉnh, Thất Thái Đao Bỉnh, Thiểm Lượng Thương Cán, Thất Thái Thương Cán, Thiểm Lượng Kiếm Sao, Thất Thái Kiếm Sao, Thiểm Lượng Song Côn, Thất Thái Song Côn, Thiểm Lượng Phiến Cốt, Thất Thái Phiến Cốt, Thiểm Lượng Hoàn Phiến, Thất Thái Hoàn Phiến, Thiểm Lượng Thiên Nhãn, Thất Thái Thiên Nhãn, Thiểm Lượng Địa Tâm, Thất Thái Địa Tâm, Thiểm Lượng Huyền Ty, Thất Thái Huyền Ty, Thiểm Lượng Hoàng Cốt, Thất Thái Hoàng Cốt, Thiểm Lượng Băng Cơ, Thất Thái Băng Cơ, Thiểm Lượng Tuyết Phách, Thất Thái Tuyết Phách, Thiểm Lượng Hàn Vân, Thất Thái Hàn Vân, Thú Đan, Yêu Đan, Linh Đan, Dị Đan |
| 6 | Dịch Dung Đan | Dịch Dung Đan |

### 3.5 Món của các Q giao đồ (NPC bang đưa sẵn, không phải tìm)

- **600005 vũ khí:** Đao, Thương, Kiếm, Kích, Phủ, Việt, Câu, Xoa, Thảng, Liêm, Sóc, Bổng, Tiên, Giản, Chùy, Trảo, Thiết quải, Lưu tinh
- **600010 cây tươi:** Tiểu mạch tươi, Đại Mễ tươi, Ngọc Mễ tươi, Hoa Sinh tươi, Hồng Thử tươi, Cao Lương tươi, Chi Ma tươi, Lục Đậu tươi, Hoàng Đậu tươi, Tàm Đậu tươi, Mã Linh Thử tươi, Vu Đầu tươi, Trữ Ma tươi, Thảo Miên tươi, Á Ma tươi, Mộc Miên tươi, Hoàng Ma tươi, Vân Miên tươi, Cẩn Ma tươi, Nhung Miên tươi, Thanh Ma tươi, Thái miên tươi, La Bố Ma tươi, Lục Địa Miên tươi
- **600015 sách:** Dịch kinh trân bản, Liên sơn trân bản, Qui tàng trân bản, Hoàng đế nội kinh trân bản, Thiên kim phương trân bản, Sơn hải kinh trân bản, Thủy kinh chú Trân Bản, Thần Tiên Truyện Trân Bản, Liệt tiên truyện trân bản, Chu thiên tử truyện trân bản
- **600036 dụng cụ:** Cưa dùng cho nghề mộc, Bào dùng cho nghề mộc, Phủ dùng cho nghề mộc, Mực đấu dùng cho nghề mộc, Tạc tử dùng cho nghề mộc, Mộc củ dùng cho nghề mộc, Mộc quy dùng cho nghề mộc, Ngõa đao dùng cho nghề xây dựng, Thiết Sản dùng cho nghề xây dựng, Chuyên đao dùng cho nghề xây dựng, Sư Võng dùng cho nghề xây dựng, Bút vẽ dùng cho nghề vẽ, Đao khắc dùng cho nghề vẽ, Sắc bản dùng cho nghề vẽ, Ấn sàng dùng cho nghề vẽ
- **600038 vật liệu (đánh quái lấy):** Kim Ty Nam dùng cho nghề mộc, Tử Đàn Mộc dùng cho nghề mộc, Hồng Mộc dùng cho nghề mộc, Hoàng Lê Mộc dùng cho nghề mộc, Đàn Hương Mộc dùng cho nghề mộc, Hoa Cương Thạch dùng cho nghề xây dựng, Thạch Khôi dùng cho nghề xây dựng, Tinh Sa dùng cho nghề xây dựng, Ngọc Thạch dùng cho nghề xây dựng, Lưu Ly Ngõa dùng cho nghề xây dựng, Thạch Thanh dùng cho nghề vẽ, Chu Sa dùng cho nghề vẽ, Chử Hoàng dùng cho nghề vẽ, Mộc Than dùng cho nghề vẽ, Khắc Thạch dùng cho nghề vẽ

### 3.6 Hay gặp tới mức nào

Tỉ lệ trong các Q "Tìm" của chữ đó mà Auto hiện xử lý sai. Q "Tìm" chiếm khoảng 1/4 số Q của mỗi chữ dưới đây, nên chia 4 để ra tỉ lệ trên mọi Q.

| Cấp | Thương Nghiệp | Công Trình | Phát Triển |
|---|---|---|---|
| 1 | 12% | 0% | 76% |
| 2 | 39% | 4% | 76% |
| 3 | 60% | 14% | 100% |
| 4 | 57% | 14% | 100% |
| 5 | 54% | 14% | 100% |
| 6 | 57% | 57% | 100% |

Phát Triển cấp 1-2 là nặng nhất: khoảng 19% mọi Q của chữ này là món nấu ăn.

## 4. Món thu thập: bãi và cấp kỹ năng

Kim Ngân Hoa và mọi cây khác ở bảng này mọc lại sau khoảng 60 giây. "Cùng lúc" là số bụi có mặt đồng thời.

| Món | Kỹ năng, cấp cần | Map (số) | Vị trí / cùng lúc |
|---|---|---|---|
| Cam Thảo | Hái dược 3 | Nhĩ Hải (24) | 40 / 8 |
| **Kim Ngân Hoa** | Hái dược 3 | Nhĩ Hải (24) | 20 / 4 |
| Hoàng Cầm | Hái dược 3 | Nhạn Nam (18) | 40 / 8 |
| Thương Thuật | Hái dược 5 | Long Tuyền (31) | 40 / 8 |
| Phục Linh | Hái dược 5 | Long Tuyền (31) | 20 / 4 |
| Phòng Phong | Hái dược 5 | Thương Sơn (25) | 40 / 8 |
| Hương Nhu | Hái dược 6 | Thương Sơn (25) | 40 / 8 |
| Hoàng Liên | Hái dược 6 | Thương Sơn (25) | 20 / 4 |
| Đương Qui | Hái dược 6 | Nhạn Bắc (19) | 40 / 8 |
| Quế Tâm | Hái dược 7 | Nhạn Bắc (19) | 40 / 8 |
| Hương Phụ | Hái dược 7 | Nhạn Bắc (19) | 20 / 4 |
| Hoắc Hương | Hái dược 7 | Võ Di (32) | 40 / 8 |
| Hồi Thần Thảo | Hái dược 8 | Võ Di (32) | 40 / 8 |
| Thủ Ô | Hái dược 8 | Võ Di (32) | 20 / 4 |
| Đông Trùng Hạ Thảo | Hái dược 9 | Thạch Lâm (26) | 50 / 10 |
| Long Quì Tử | Hái dược 10 | Thạch Lâm (26) | 50 / 10 |
| Kim Khoáng Thạch | Khai khoáng 5 | Long Tuyền (31) | 100 / 20 |
| Huyền Thiết Khoáng Thạch | Khai khoáng 6 | Thương Sơn (25) | 100 / 20 |
| Thủy Tinh Khoáng Thạch | Khai khoáng 7 | Nhạn Bắc (19) | 100 / 20 |
| Phỉ Thúy Khoáng Thạch | Khai khoáng 8 | Võ Di (32) | 100 / 20 |
| Chấn Vũ Khoáng Thạch | Khai khoáng 9 | Thạch Lâm (26) | 100 / 20 |

Đỗ Trọng ghi là phải hái (Long Tuyền, Hái dược 4), nhưng trên server gốc còn có trong shop 28 ở Tô Châu cùng Cẩu Kỷ, Trầm Hương. Tượng Bối, Nhân Sâm, Long Huyết Khoáng Thạch chỉ có ở map cấp cao, chưa khảo sát.

Toạ độ Kim Ngân Hoa ở Nhĩ Hải theo server gốc: (67,268) (55,273) (68,243) (77,239) (46,231) (55,226) (67,222) (72,214) (41,202) (54,195) (72,162) (59,145) (75,128) (88,144) (89,154) (98,155) (112,173) (123,162) (115,152) (108,144).

**Auto có sẵn gì:** `mod_ky_nang_song.lua` đã biết đi tuần, tìm bọc, thu, nhặt; lọc theo loại cây (`C.HerbType`); đã có điểm cho các map trên. Khai khoáng đã chạy thật ở Long Tuyền. Hái dược **chưa từng chạy thật**.

**Vướng:** log 16/12 11:14 ghi ZzTiểuLinhzZ **chưa học Hái dược**. Với nhân vật này, tự hái là không thể cho tới khi học và lên cấp 3. ZzHàNhizZ chưa rõ.

Cây trồng (Phát Triển cấp 3 trở lên) phải trồng ở Người Rơm và chờ chín, loại chín sớm cũng mất hơn 5 phút.

## 5. Món nấu ăn: có tự làm được không

Phần lớn món của Q ra **ngẫu nhiên** từ 6 công thức chung, không có công thức làm thẳng. Tỉ lệ tính cho mỗi lần nấu. Cấp nấu ăn cao hơn lại khó ra món cấp thấp.

Nguyên liệu mỗi lần nấu:

- **Ngũ cốc sơ / trung / cao cấp (công thức 477 / 479 / 481):** lương thực cùng bậc, tối thiểu 2 / 3 / 6 cái, cấp nấu ăn càng cao hơn bậc lương thực thì càng tốn. Tiểu Mạch, Đại Mễ, Ngọc Mễ mua ở Hà Sinh Tài; Hoa Sinh mua ở Chúc Tam Niệm; loại cao hơn phải trồng.
- **Tạp vật sơ / trung / cao cấp (478 / 480 / 482):** 2 / 3 / 6 Thực Tài cùng bậc. Một Thực Tài làm từ 10 nguyên liệu thô (cá, thịt), nên một lần nấu sơ cấp tốn 20 cái. Cá sơ cấp có bán ở Hà Sinh Tài (shop 18 của server gốc).

| Món | Gặp từ cấp | Công thức | Tỉ lệ ra mỗi lần nấu (theo cấp nấu ăn) |
|---|---|---|---|
| Dầu tiền | 1 | Ngũ cốc sơ | cấp 1: 50%; cấp 2: 15%; cấp 3+: 7.5% |
| Khảo Ngọc Mễ | 1 | Ngũ cốc sơ | cấp 2: 35%; cấp 3+: 12.5% |
| Lục Đậu Cao | 1 | Ngũ cốc sơ | cấp 1: 50%; cấp 2: 15%; cấp 3+: 7.5% |
| Chi Ma Bính | 1 | Ngũ cốc sơ | cấp 2: 35%; cấp 3+: 12.5% |
| Nhục Ty Hương Cô | 1 | Tạp vật sơ | cấp 1: 50%; cấp 2: 15%; cấp 3+: 7.5% |
| Cô Thương Nhục | 1 | Tạp vật sơ | cấp 2: 35%; cấp 3+: 12.5% |
| Sinh Thái Nhục Tùng | 1 | Tạp vật sơ | cấp 1: 50%; cấp 2: 15%; cấp 3+: 7.5% |
| Tương Ngưu Nhục | 1 | Tạp vật sơ | cấp 2: 35%; cấp 3+: 12.5% |
| Mễ Chỉ Bính | 1 | Ngũ cốc sơ | khoảng 1.1% (món bất ngờ) |
| Nhất Phẩm Chúc | 1 | Ngũ cốc sơ | khoảng 1.1% (món bất ngờ) |
| Hoa Sinh Thang Viên | 1 | Ngũ cốc sơ | khoảng 1.1% (món bất ngờ); **làm thẳng được:** Cao Lương x4 + Thịt đùi sau x2, nấu ăn 6 |
| Hồng Đậu Phạn | 1 | Ngũ cốc sơ | khoảng 1.1% (món bất ngờ) |
| Quả Nhân Đậu Bì | 1 | Ngũ cốc sơ | khoảng 1.1% (món bất ngờ) |
| Tứ Hỷ Hoàn Tử | 2 | Tạp vật sơ | khoảng 1.4% (món bất ngờ) |
| Bánh Ngư Hương Gia | 2 | Tạp vật sơ | khoảng 1.4% (món bất ngờ) |
| Toan Lạp Ngư Phiến | 2 | Tạp vật sơ | khoảng 1.4% (món bất ngờ) |
| Tửu Chưng Kê | 2 | Tạp vật sơ | khoảng 1.4% (món bất ngờ) |
| Cẩm Sắc Sao Phạn | 3 | Ngũ cốc sơ | cấp 3+: 30% |
| Bánh khoai | 3 | Ngũ cốc trung | cấp 4: 50%; cấp 5: 15%; cấp 6+: 7.5% |
| Nhu Mễ Cao | 3 | Ngũ cốc trung | cấp 5: 35%; cấp 6+: 12.5% |
| Dầu Diện Cân | 3 | Ngũ cốc sơ | cấp 3+: 30% |
| Hạnh Nhân Tô | 3 | Ngũ cốc trung | cấp 4: 50%; cấp 5: 15%; cấp 6+: 7.5% |
| Thanh Minh Ba | 3 | Ngũ cốc trung | cấp 5: 35%; cấp 6+: 12.5% |
| Khiếu Hóa Kê | 3 | Tạp vật sơ | cấp 3+: 30% |
| Kiêu Chấp Ngư Phiến | 3 | Tạp vật trung | cấp 4: 50%; cấp 5: 15%; cấp 6+: 7.5% |
| Mã Nghĩa Thượng Thụ | 3 | Tạp vật trung | cấp 5: 35%; cấp 6+: 12.5% |
| Tạc Hoàng Hoa Ngư | 3 | Tạp vật sơ | cấp 3+: 30% |
| Quan Thang Bao | 3 | Tạp vật trung | cấp 4: 50%; cấp 5: 15%; cấp 6+: 7.5% |
| Lạp Thiêu Hương Loa | 3 | Tạp vật trung | cấp 5: 35%; cấp 6+: 12.5% |
| Đào Tô | 3 | Ngũ cốc trung | khoảng 1.1% (món bất ngờ); **làm thẳng được:** Cao Lương x4 + Thịt đùi sau x2, nấu ăn 6 |
| Đồng Tử Cao | 3 | Ngũ cốc trung | khoảng 1.1% (món bất ngờ) |
| Diệp Nhi Ba | 3 | Ngũ cốc trung | khoảng 1.1% (món bất ngờ) |
| Từ Ba | 3 | Ngũ cốc trung | khoảng 1.1% (món bất ngờ) |
| Tam Tiên Quyển | 3 | Ngũ cốc trung | khoảng 1.1% (món bất ngờ); **làm thẳng được:** Cao Lương x4 + Thịt đùi sau x2, nấu ăn 6 |
| Hồng Muộn Hùng Trảo | 3 | Tạp vật trung | khoảng 1.4% (món bất ngờ) |
| Tử Thái Thang | 3 | Tạp vật trung | khoảng 1.4% (món bất ngờ) |
| Hồng Thiêu Giáp Ngư | 3 | Tạp vật trung | khoảng 1.4% (món bất ngờ) |
| Bài Cốt Chúc | 3 | Tạp vật trung | khoảng 1.4% (món bất ngờ) |
| Hương Cô Thái Bao | 4 | Ngũ cốc trung | cấp 6+: 30% |
| Ba Tiêu Ham Phạn | 4 | Ngũ cốc trung | cấp 6+: 30% |
| Bát Trân Thuẫn Kê Thang | 4 | Tạp vật trung | cấp 6+: 30% |
| Phấn Chưng Áp Nhục | 4 | Tạp vật trung | cấp 6+: 30% |
| Đề Ty Phát Cao | 4 | Ngũ cốc cao | khoảng 1.1% (món bất ngờ) |
| Bánh Hồng Đậu Bản Tử | 4 | Ngũ cốc cao | khoảng 1.1% (món bất ngờ) |
| Kim Bao Ngân | 4 | Ngũ cốc cao | khoảng 1.1% (món bất ngờ) |
| Liên Tử Ý Mễ Canh | 4 | Ngũ cốc cao | khoảng 1.1% (món bất ngờ) |
| Thanh Tố Nhu Mễ Từ | 4 | Ngũ cốc cao | khoảng 1.1% (món bất ngờ) |
| Nhục Hoàn Hồ Lạp Thang | 4 | Tạp vật cao | khoảng 1.4% (món bất ngờ) |
| Túy Bài Cốt | 4 | Tạp vật cao | khoảng 1.4% (món bất ngờ) |
| Hồng Đậu Thiêu Trư Thủ | 4 | Tạp vật cao | khoảng 1.4% (món bất ngờ) |
| Đại Đế Bát Hải Sâm | 4 | Tạp vật cao | khoảng 1.4% (món bất ngờ) |
| Ma Lạt Áp Châm | 4 | Riêng | **làm thẳng được:** Thực Tài cao x6 + cá x6, nấu ăn 9 |
| Hương Cô Hoạt Kê | 4 | Riêng | **làm thẳng được:** Thực Tài cao x6 + cá x6, nấu ăn 9 |
| Phỉ Thúy Song Đông Đế Bàng | 4 | Riêng | **làm thẳng được:** Thực Tài cao x6 + cá x6, nấu ăn 9 |
| Sơn Tiêu Chưng Hoản | 4 | Riêng | **làm thẳng được:** Thực Tài cao x6 + cá x6, nấu ăn 9 |

**Sinh Thái Nhục Tùng (Q của Sandy):** nấu ăn cấp 1 ra 50%, cấp 2 ra 15%, cấp 3 trở lên chỉ 7,5%. Ở cấp 3 trở lên, trung bình khoảng 13 lần nấu, tức khoảng 270 nguyên liệu thô.

Auto chưa có code nấu ăn. Client có hàm `ComposeItem_Begin` nhưng chưa thử. Vì vậy không nên cho Auto tự nấu lúc này.

## 6. Huỷ Q thì mất gì

Theo `ecity_mission.lua` (`DoAbandon`): huỷ Q làm **số vòng của chữ đó về 0** (một chuỗi có 10 vòng; Q Kim Ngân Hoa của Sandy đang ở vòng 9) và khoá nhận lại **chữ đó** tới mốc :00 / :15 / :30 / :45 kế tiếp. Các chữ khác không bị ảnh hưởng.

Ô "Hủy Q Bang Nguyên Liệu" hiện có cũng sai ở `Tim` dòng 2372: nó huỷ **trước khi** kiểm túi và huỷ cả Q mà Tôn Tiến Bảo có bán. Ô này đang tắt ở mọi nhân vật.

## 7. Khuyến nghị

1. Đọc phần trong ngoặc trước khi chọn đường đi. Chỉ vào Tiền Trang khi Q **không** ghi kỹ năng.
2. Với món phải hái, trồng, nấu: kiểm túi trước. Có thì trả ngay.
3. Không có món: **giữ Q, báo tên món và nguồn, chuyển sang chữ khác**. Cách này không mất vòng và không bị khoá. Khi có món trong túi thì Auto tự trả. Chỉ dừng hẳn khi không còn chữ nào làm được.
4. Hái thuốc / đào khoáng: tự làm nếu nhân vật đã học đúng kỹ năng và đủ cấp; không thì theo mục 3. Làm thành bước riêng, sau khi thử hái dược thật.
5. Món nấu ăn: không tự nấu. Theo mục 3.
6. Ô "Hủy Q Bang Nguyên Liệu": kiểm túi trước và chỉ huỷ Q cần kỹ năng.
7. Câu thơ: có 3 đáp án, trả lời sai thì NPC hỏi lại câu khác và không mất Q. Chờ Sandy chọn.

## 8. Còn thiếu

- Cấp Hái dược, Khai khoáng, Nấu ăn của từng nhân vật.
- Chữ thật của Q câu thơ, Quốc Phòng 600032-600044 và Nghiên Cứu trên Kiếm Long.
- Mã loại cây trong bọc trên Kiếm Long có trùng server gốc không (Kim Ngân Hoa = 107).
- Hàng của Hà Sinh Tài trên Kiếm Long có giống shop 18 của server gốc không (cá, lương thực).

## 9. Sandy cần chốt

1. Không có món mà Q cần: giữ Q rồi làm chữ khác (khuyến nghị), dừng hẳn và báo, hay huỷ Q?
2. Có cho Auto tự hái thuốc / đào khoáng khi nhân vật đủ kỹ năng không?
3. Q câu thơ: Auto thử đáp án tới khi đúng, hay để Sandy tự trả lời?
