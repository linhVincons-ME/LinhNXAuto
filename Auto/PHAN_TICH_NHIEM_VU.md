# Kiểm kê tab Nhiệm vụ (06/12/2026, Sandy)

> **Cập nhật 06/12 (THAY_DOI 39):** đã đối chiếu từng hàm NhiemVu* của GAutoFree. Làm thêm (demo): Linh Thú, Lv28-40, Tàng Bảo Đồ, Xây Dựng, Cầu Phúc, Q1/Q2 Tô Châu. Khóa có lý do: Luyện Kim, Tàng Kinh Các, YTO, PHLM, PMP, LL Tầm Bảo, Tụ Bảo Bồn, Bách Hoa Duyên, Tu Dưỡng Con, Cầu Nguyện, Đoạt Bảo Rương. Chi tiết ở THAY_DOI_VA_SUA_LOI.md mục 39.

Đây là bảng kiểm kê, chưa code nhiệm vụ mới. Sau khi Sandy duyệt thứ tự và trả lời câu hỏi ở cuối, tôi làm từng mục một.

## Cách kiểm tra "Kiếm Long đã mở chưa"

Tôi dùng 3 nguồn, tất cả đều chỉ đọc:

1. **Dữ liệu Tiên nhân chỉ lộ** (`bin/kl_map_graph_raw.txt`, lấy từ `DataPool:GetAutoSearchScene*`).
   - Chỉ tính các scene thế giới chính (id < 200, có cổng nối với Lạc Dương, Tô Châu, Đại Lý).
   - Lọc NPC theo tên và chức danh.
   - Tiên nhân chỉ lộ còn có khoảng 70 scene id 205–843, tên chung chung (Điền vực 1, Lĩnh Nam 1, Hải Khẩu 1…), không có cổng nào nối vào thế giới chính.
     - Trong đó có NPC Phiêu Miểu Phong, Lâu Lan Liên Hoàn, Tầm Bảo Hiệu Úy…
     - Tôi coi các NPC này là **dữ liệu client chưa mở**, không phải bằng chứng đã mở (xem câu hỏi Q1).
2. **Bảng tên scene của client** (`GetCurrentSceneNameById` 0..600, tôi probe trực tiếp trên game PID 7660).
   - Client có đủ tên scene: Trân Long kỳ cuộc 44, Yến Tử Ổ 37/69, Phiêu Miểu Phong 416, Phụng Hoàng Lăng Mộ 442, Lâu Lan Bảo Tàng Động 407…
   - Có tên scene **không** có nghĩa server đã mở, vì client Kiếm Long là bản đầy đủ.
3. **Nhật ký nhiệm vụ** (`DataPool:GetPlayerMission_*`) của nhân vật đang chơi: 18 nhiệm vụ.
   - Gồm: Cô Tô Mộ Dung, Đả Tiểu Mộc Nhân Hạng, Viện trợ của phái Thiếu Lâm, Thiên sư kỳ đãi (1–10), Huyết Dục Thần Binh, Một tên cũng không thể thoát…
   - Chưa có nhiệm vụ nào thuộc các mục trong bảng. Bảng tóm tắt nhiệm vụ (`GetMissionOutlineNum`) trả về 0.

Ký hiệu:

- **Mở**: có NPC giao hoặc NPC vào ở scene chính.
- **Chưa chắc**: có scene hoặc NPC nhưng chưa rõ là NPC của nhiệm vụ này.
- **Chưa mở**: không có NPC hoặc scene vào được trong thế giới chính.

Mục "Chưa mở" sẽ giữ trạng thái tắt, tooltip "chưa mở trong Kiếm Long", và tôi không code.

## Bảng kiểm kê

| # | Mục | Trạng thái hiện tại (LinhNXAuto) | Nguồn tham chiếu | Có trong Kiếm Long (NPC, scene) | Kiếm Long đã mở chưa | Độ khó | Đề xuất |
|---|---|---|---|---|---|---|---|
| 1 | Ác Tặc | **Đã sửa 06/12 (THAY_DOI 36)**: chỉ tuần tra khi đang ở map 48 "Dã ngoại trại phỉ"; ở ngoài thì đứng yên. Trước đây auto cố tìm đường tới map 48 nên kẹt. (Cũ: `mod_ac_tac_ac_ba.lua` tuần tra các điểm ATAB của GAuto, bật auto-train của game.) | GAuto TLBB.db bảng ATAB (toạ độ). GAutoFree "Ác tặc". | Điểm tuần tra lấy theo toạ độ GAuto (server TLBB khác), chưa đối chiếu hết với Kiếm Long. | Mở (quái có ở map chính) | Thấp | Giữ. Chuyển đường đi sang sơ đồ map mới (đi thẳng liên map). Kiểm từng điểm có quái trên Kiếm Long. |
| 2 | Ác Bá (môn phái) | **Đã sửa 06/12 (THAY_DOI 36, demo)**: tự đi liên map tới NPC vào phó bản của phái, bấm dòng vào; trong phó bản tuần tra 3 điểm quái của Kiếm Long. | GAuto ATAB + PhuBanRaVao (vào/ra phó bản môn phái). | Phó bản môn phái nối với 9 map môn phái (scene 182–190 → Thiếu Lâm … Thiên Sơn, trong Tiên nhân chỉ lộ). | Mở | Thấp | Giữ. Thêm tự vào/ra phó bản theo NPC môn phái (GAuto PhuBanRaVao) nếu Sandy cần. |
| 3 | Linh Thú | Tắt (checkbox disabled). | GAutoFree: "Auto tự tìm Linh Thú để vào đánh", đếm số vòng. | Có scene Thánh Thú Sơn 158/515, cổng từ Nha Môn 112 (290,60). Có quái Thâm thủy thánh thú (Nhạn Nam 82,73), Bát trảo thánh thú (Nhạn Bắc 153,202). Không thấy NPC giao "Linh Thú". | Chưa chắc | Trung bình | Hỏi Sandy (Q2). Nếu là đánh boss thánh thú ở map ngoài thì dùng module đánh chung. |
| 4 | Trừng Ác | **Đã làm 06/12 (THAY_DOI 36, demo)**: `mod_trung_ac.lua`. | GAutoFree: "Auto Trừng Ác từ A -> Z", "tìm bọc Trừng Ác". | **Phó Kiếp Sinh – "Tận sức trừ ác"**, Đại Lý (50,175). | Mở | Trung bình | Làm sớm: nhận Q, đọc mục tiêu qua `GetPlayerMission*`, đi bằng sơ đồ map, đánh bằng module chung, trả Q. |
| 5 | Lv28 – 40 | Tắt | GAutoFree: "Auto nhiệm vụ chính tuyến từ LV28 -> 40". | 47 NPC "Nhiệm vụ kịch tình" (A Tử LD 59,83; A Bích TC 128,74; Mộ Dung Phục TC 129,76; Mộc Uyển Thanh ĐL 107,136…). Nhân vật đang có Q "Cô Tô Mộ Dung". | Mở | Cao (chuỗi dài, mỗi bước khác nhau) | Làm sau. Cần ghi lại từng bước trên Kiếm Long. |
| 6 | Mở Tàng Bảo Đồ | Tắt | GAutoFree menu "Mở Tàng Bảo Đồ". iAuto `dictionary_1` "mở Tàng Bảo Đồ". | Đây là vật phẩm, không phải NPC. Chưa thấy NPC liên quan trong Tiên nhân chỉ lộ. | Chưa chắc | Trung bình | Hỏi Sandy (Q3): server có rơi Tàng Bảo Đồ không? Nếu có: dùng vật phẩm qua hàm game, đi tới toạ độ, đào, đánh quái ra. |
| 7 | Luyện Kim | Tắt | GAutoFree đọc Q từ Alt+Q, dùng "điểm hành động", "Luyện Kim chậm" khi hết điểm. Đây là nhiệm vụ **bang hội**. | Bang: Quản lý bang hội Phạm Thuần Nhân LD (140,95), dịch chuyển bang TC (224,184), ĐL (182,118). Scene Bang Hội Trú Địa 417. "Đại sư luyện kim" TC (251,151), ĐL (218,110) là thầy kỹ năng, không phải Q. | Mở (theo bang) | Trung bình | Gộp vào `mod_q_bang` (đã có khung Q bang 8 chữ). Hỏi Q4. |
| 8 | Xây Dựng | Tắt ở tab này; **demo** trong Q Bang hội (`mod_q_bang`, chữ XayDung). | GAutoFree "Auto Xây Dựng", đọc toạ độ từ Alt+Q. iAuto Q bang. | Như Luyện Kim. | Mở (theo bang) | Trung bình | Không làm riêng. Ô này bật chữ XayDung của Q bang. Hỏi Q4. |
| 9 | Tụ Bảo Bồn | Tắt | GAutoFree "Tụ Bảo Bồn (Cá nhân)", đào khoáng, tự nhận phỉ thúy. | Không thấy NPC hay scene "Tụ Bảo" trong dữ liệu. | Chưa mở | — | Tắt, ghi "chưa mở trong Kiếm Long". |
| 10 | Bách Hoa Duyên | Tắt | GAutoFree "Bách Hoa Duyên (Cá nhân)", đọc Q từ Alt+Q. | Không thấy NPC. Chỉ có Phương Bách Hoa, thầy khinh công Minh Giáo, không liên quan. | Chưa mở | — | Tắt. |
| 11 | Tu Dưỡng Con | Tắt | GAutoFree "Tu Dưỡng Con", đếm vòng. | Không thấy NPC. Có Nguyệt Lão (đăng ký kết hôn) LD (47,62), không phải Q này. | Chưa mở | — | Tắt. |
| 12 | Tàng Kinh Các | Tắt | GAutoFree "auto Tàng Kinh Các". GAuto PhuBanRaVao. | Scene Tàng Kinh Các 122/128/129/183/185/411. Scene 183, 185 nối với Cái Bang, Võ Đương, trong có quái Ác Hầu, Tâm Ma. Chưa rõ NPC đưa vào. | Chưa chắc | Trung bình | Hỏi Sandy (Q5). Có thể chính là phó bản môn phái ở mục 2. |
| 13 | Kỳ Cuộc | **Đã làm 06/12 (THAY_DOI 37, demo)**: `mod_ky_cuoc.lua`, phần đi tới NPC và vào scene 44. Giờ mở / tổ đội chờ Q6. | GAutoFree: "Auto tự vào bản đồ Trân Long Kỳ Cuộc", có "Kỳ cuộc nhanh". | **Người tiếp dẫn kỳ cuộc**: Vương Tích Tân LD (271,88), Trương Dịch Quốc TC (174,147), Lưu Trọng Phủ ĐL (274,95). Scene Trân Long kỳ cuộc 44. | Mở (có NPC) | Trung bình | Làm: tới NPC gần nhất, vào scene 44, đánh bằng module chung. Cần biết giờ mở (Q6). |
| 14 | PHLM | Tắt | GAutoFree `cboxIsPHLM`, nút mở rộng. | Scene Phụng Hoàng Lăng Mộ 442, Phụng Hoàng Bình Nguyên 443 chỉ có tên. Không có cổng hay NPC trong thế giới chính. | Chưa mở | — | Tắt. |
| 15 | Quest Sư Môn | **Đã làm 06/12 (THAY_DOI 37, demo)**: `mod_su_mon.lua`. | GAutoFree "Quest Sư Môn (Cá nhân)", đọc Q từ Alt+Q. GAuto bảng ItemNV (vật phẩm Q theo môn phái). | **Người giao nhiệm vụ môn phái** đủ 9 phái, ví dụ Tuệ Phương Thiếu Lâm (96,82), Hồng Thông Cái Bang (92,77), Lâm Nham Minh Giáo (98,105), Trương Trung Hành Võ Đương (78,95), Bản Phàm Thiên Long (95,88), Tần Quán Tiêu Dao (119,152), Mãnh Long Nga My (95,86), Vương Ngạn Tinh Túc (96,92)… | Mở | Trung bình | Làm sớm: nhận Q, đọc loại Q (đánh / tìm vật phẩm / đưa thư) qua `GetPlayerMission*`, không cần Alt+Q. |
| 16 | Cầu Phúc | Tắt | GAutoFree: "Cầu phúc bằng Chúc phúc mao bút", hủy vật phẩm theo lựa chọn. | **Kỳ Phúc Thiên Quan – "Kỳ Phúc"**, Đại Lý (180,180). Có thể đúng NPC. | Chưa chắc (có NPC, cần xác nhận) | Thấp | Hỏi Sandy (Q7). Nếu đúng: tới NPC, chọn dòng cầu phúc, dùng mao bút. |
| 17 | Cầu Nguyện | Tắt | GAutoFree: tự trả Q khi xong, có giới hạn lượt/ngày. | Không thấy NPC "cầu nguyện". | Chưa mở | — | Tắt. Nếu Sandy biết NPC thì báo tôi. |
| 18 | Đoạt Bảo Rương | Tắt | GAutoFree "Dũng Đoạt Bảo Rương" (sự kiện, nhặt rương). | Không thấy NPC hay scene. | Chưa mở | — | Tắt. |
| 19 | Phiêu Miễu Phong | Tắt | GAutoFree "Sơ chiến / Khiêu chiến". GAuto phubanpp "PMP" (15 điểm). iAuto "Càn quét" PMP. | Scene 416 chỉ có tên. NPC "Phiêu Miểu Phong chuyển vận sứ" chỉ nằm trong scene lạ "Điền vực 1", không nối vào thế giới chính. | Chưa mở (Q1) | — | Tắt. |
| 20 | LL Tầm Bảo | Tắt | GAutoFree "Lâu Lan Tầm Bảo", tập trung đội tới Lâu Lan. | Kim Cửu Linh "Tầm Bảo Hiệu Úy", Chuyển dịch: Lâu Lan: chỉ ở "Điền vực 1". Scene 186 "Lâu Lan" là phó bản môn phái Thiên Long, khác. | Chưa mở (Q1) | — | Tắt. |
| 21 | Q1 Tô Châu | Tắt | GAuto/GAutoFree nhóm "Q123 Tô Châu": Q1 có "câu", chờ PT, cấp. Phần "mua giờ" trả bằng GG là tính năng thu phí của chính GAutoFree. | Không xác định được NPC. Tô Châu có 2 NPC "Nhiệm vụ liên hoàn phó bản" (Hoa Kiếm Vũ 251,108; Tiền Hoành Vũ 62,162) và "Nhiệm vụ Thuỷ lao" Hô Diên Báo (244,215). | Chưa chắc | Cao | Hỏi Sandy (Q8): Q1/Q2 trên Kiếm Long là gì. Không làm phần mua giờ. |
| 22 | Q2 Tô Châu | Tắt | GAutoFree "Q2 - Tô Châu từ A -> Z", "tìm quái bị sót". | Như Q1. | Chưa chắc | Cao | Như Q1. |
| 23 | YTO | Tắt | GAutoFree "Yến Tử Ổ - 2pt - 1h", gia hạn giờ. GAuto phubanpp "YTO" (35 điểm, map id của server GAuto). | Scene Yến Tử Ổ 37/69 chỉ có tên, không nằm trong Tiên nhân chỉ lộ. Có NPC "Yến Tử" ở Nha Môn (54,65), chưa rõ. | Chưa chắc | Cao | Hỏi Sandy (Q9). Không làm phần gia hạn hay mua giờ. |

Ghi chú:
- Khoáng + Dược và Trồng trọt nằm cùng tab, đã chạy (`mod_ky_nang_song.lua`), không thuộc đợt này.
- Q Bang hội (demo) đã có module riêng.

## Thứ tự đề xuất (chỉ các mục "Mở")

1. **Ác Tặc / Ác Bá**: chuyển sang đi liên map bằng sơ đồ mới, kiểm điểm tuần tra trên Kiếm Long (sửa nhỏ).
2. **Trừng Ác**: Phó Kiếp Sinh, Đại Lý.
3. **Quest Sư Môn**: 9 NPC môn phái, đọc Q bằng DataPool.
4. **Kỳ Cuộc**: 3 NPC tiếp dẫn, scene 44.
5. **Cầu Phúc**: nếu Sandy xác nhận Kỳ Phúc Thiên Quan.
6. **Luyện Kim / Xây Dựng**: gắn vào Q bang hội.
7. **Lv28–40**: làm cuối vì dài nhất.

Mục "Chưa chắc" chờ Sandy trả lời. Mục "Chưa mở" giữ tắt với tooltip "chưa mở trong Kiếm Long".

Cách làm cho mọi mục, theo CLAUDE.md:
- Tìm NPC bằng Core `KL3D_FindNpc`, đi bằng sơ đồ map (`kl_map_graph.lua`), đánh bằng module chung `KL3DUI.FightStep`.
- Đọc Q bằng `DataPool:GetPlayerMission_*`.
- Phần hội thoại hay nhận/trả Q dùng Lua của game, vì chưa dò được hàm C++ tương ứng.
- Mục nào chưa chắc thì ghi nhãn "(demo)".
- Mỗi mục: build, ghi THAY_DOI, không commit.

## Câu hỏi cho Sandy

- **Q1.** Tiên nhân chỉ lộ có ~70 scene "lạ" (Điền vực 1, Lĩnh Nam 1…) chứa NPC Phiêu Miểu Phong, Lâu Lan Tầm Bảo, Cao Xương, Hỏa Diệm Sơn, nhưng không có cổng nào nối vào. Trên server Kiếm Long, Sandy có thấy PMP / Lâu Lan Tầm Bảo mở không?
- **Q2.** "Linh Thú" trên Kiếm Long là gì: boss thánh thú ngoài map (Nhạn Nam, Nhạn Bắc) hay Thánh Thú Sơn (qua Nha Môn)? NPC nào đưa vào?
- **Q3.** Server có rơi Tàng Bảo Đồ không? Tên vật phẩm chính xác là gì?
- **Q4.** Luyện Kim và Xây Dựng: gộp vào Q Bang hội đang có (bật đúng chữ), hay cần chạy riêng như GAutoFree (đọc Q đang nhận, chế độ "chậm" khi hết điểm hành động)?
- **Q5.** "Tàng Kinh Các" Sandy muốn là phó bản môn phái (Ác Hầu, Tâm Ma) hay Tàng Kinh Các khác? NPC nào?
- **Q6.** Kỳ Cuộc mở giờ nào, cần tổ đội không?
- **Q7.** Cầu Phúc có phải ở Kỳ Phúc Thiên Quan, Đại Lý (180,180) không? Dùng vật phẩm "Chúc phúc mao bút" không?
- **Q8.** Q1 / Q2 Tô Châu trên Kiếm Long là nhiệm vụ gì, NPC nào? Có phải "Nhiệm vụ liên hoàn phó bản" (Hoa Kiếm Vũ / Tiền Hoành Vũ) không?
- **Q9.** YTO (Yến Tử Ổ) có vào được trên Kiếm Long không? Vào qua NPC nào?
