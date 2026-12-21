# Sơ đồ map Kiếm Long (từ "Tiên nhân chỉ lộ")

Sinh tự động từ `DataPool:GetAutoSearchSceneStartEnd/GetAutoSearchSceneItem` của game, ngày 2026-12-05. Dữ liệu cho Lua: `lua/kl_map_graph.lua`.

- Scene có dữ liệu Tiên nhân chỉ lộ: 128 (trong đó 55 scene thế giới thường, id < 200).
- Cổng dịch chuyển (cạnh có hướng, có toạ độ): 102, nối 67 scene.
- Cổng chưa rõ đích (phó bản / tên không khớp): 13.
- NPC vận chuyển (xa phu, dịch trạm, NPC về thành ở môn phái): 27 — chưa biết đích, chưa dùng.

## Ví dụ lộ trình (ít cổng nhất)

- **Lạc Dương → Mai Lĩnh**: Lạc Dương (159,287) → Tung Sơn (286,247) → Thái Hồ (215,281) → Tô Châu (182,287) → Tây Hồ (265,286) → Võ Di (283,180) → Mai Lĩnh
- **Lạc Dương → Đại Lý**: Lạc Dương (33,130) → Đôn Hoàng (231,286) → Kiếm Các (36,286) → Đại Lý
- **Lạc Dương → Tô Châu**: Lạc Dương (159,287) → Tung Sơn (286,247) → Thái Hồ (215,281) → Tô Châu
- **Đại Lý → Mai Lĩnh**: Đại Lý (288,151) → Vô Lượng Sơn (287,77) → Kính Hồ (285,44) → Tô Châu (182,287) → Tây Hồ (265,286) → Võ Di (283,180) → Mai Lĩnh
- **Tô Châu → Thạch Lâm**: Tô Châu (32,162) → Kính Hồ (38,284) → Vô Lượng Sơn (32,176) → Đại Lý (159,287) → Nhĩ Hải (34,279) → Thạch Lâm
- **Lạc Dương → Nhĩ Hải**: Lạc Dương (33,130) → Đôn Hoàng (231,286) → Kiếm Các (36,286) → Đại Lý (159,287) → Nhĩ Hải
- **Lạc Dương → Tây Hồ**: Lạc Dương (159,287) → Tung Sơn (286,247) → Thái Hồ (215,281) → Tô Châu (182,287) → Tây Hồ

## Cổng theo từng map

| Map | Cổng (x,y) → map đích |
|---|---|
| 0 Lạc Dương | (33,130) → 8 Đôn Hoàng; (159,287) → 3 Tung Sơn; (286,129) → 18 Nhạn Nam |
| 1 Tô Châu | (32,162) → 5 Kính Hồ; (181,33) → 4 Thái Hồ; (182,287) → 30 Tây Hồ |
| 2 Đại Lý | (31,151) → 7 Kiếm Các; (159,287) → 24 Nhĩ Hải; (288,151) → 6 Vô Lượng Sơn |
| 3 Tung Sơn | (34,55) → 0 Lạc Dương; (285,135) → 9 Thiếu Lâm Tự; (286,247) → 4 Thái Hồ |
| 4 Thái Hồ | (91,23) → 3 Tung Sơn; (215,281) → 1 Tô Châu; (280,32) → 10 Cái Bang Tổng Đà; (286,230) → 11 Quang Minh Điện |
| 5 Kính Hồ | (29,232) → 12 Núi Võ Đương; (38,284) → 6 Vô Lượng Sơn; (50,142) → 199 Mộ Dung Sơn Trang; (285,44) → 1 Tô Châu |
| 6 Vô Lượng Sơn | (32,176) → 2 Đại Lý; (94,286) → 13 Thiên Long Tự; (116,32) → 14 Động Lăng Ba; (287,77) → 5 Kính Hồ |
| 7 Kiếm Các | (36,286) → 2 Đại Lý; (105,40) → 8 Đôn Hoàng; (285,172) → 15 Nga My Sơn |
| 8 Đôn Hoàng | (33,277) → 16 Tinh Túc Hải; (55,34) → 17 Thiên Sơn; (231,286) → 7 Kiếm Các; (284,146) → 0 Lạc Dương |
| 9 Thiếu Lâm Tự | (96,156) → 3 Tung Sơn |
| 10 Cái Bang Tổng Đà | (91,158) → 4 Thái Hồ |
| 11 Quang Minh Điện | (97,173) → 4 Thái Hồ |
| 12 Núi Võ Đương | (95,191) → 5 Kính Hồ |
| 13 Thiên Long Tự | (95,145) → 6 Vô Lượng Sơn |
| 14 Động Lăng Ba | (37,130) → 6 Vô Lượng Sơn |
| 15 Nga My Sơn | (89,156) → 7 Kiếm Các |
| 16 Tinh Túc Hải | (96,159) → 8 Đôn Hoàng |
| 17 Thiên Sơn | (94,158) → 8 Đôn Hoàng |
| 18 Nhạn Nam | (33,58) → 20 Thảo Nguyên; (34,39) → 170 Ma Nhai Động; (248,37) → 19 Nhạn Bắc; (264,286) → 0 Lạc Dương |
| 19 Nhạn Bắc | (228,280) → 18 Nhạn Nam |
| 20 Thảo Nguyên | (119,32) → 21 Liêu Tây; (271,33) → 22 Trường Bạch Sơn; (287,258) → 18 Nhạn Nam |
| 21 Liêu Tây | (61,297) → 20 Thảo Nguyên |
| 22 Trường Bạch Sơn | (33,269) → 20 Thảo Nguyên; (286,73) → 23 Hoàng Long Phủ |
| 23 Hoàng Long Phủ | (48,287) → 22 Trường Bạch Sơn; (201,255) → 179 Tuyết Lang Hồ |
| 24 Nhĩ Hải | (34,157) → 25 Thương Sơn; (34,279) → 26 Thạch Lâm; (284,87) → 172 Ôn Tuyền Động; (287,32) → 2 Đại Lý |
| 25 Thương Sơn | (286,56) → 24 Nhĩ Hải |
| 26 Thạch Lâm | (33,250) → 28 Nam Chiêu; (112,34) → 27 Ngọc Khê; (268,128) → 24 Nhĩ Hải |
| 27 Ngọc Khê | (36,46) → 26 Thạch Lâm; (54,167) → 177 Đào Hoa Nguyên |
| 28 Nam Chiêu | (106,285) → 29 Miêu Cương; (280,45) → 26 Thạch Lâm |
| 29 Miêu Cương | (67,32) → 28 Nam Chiêu |
| 30 Tây Hồ | (34,50) → 1 Tô Châu; (91,45) → 121 Dạ Tây Hồ; (265,286) → 32 Võ Di; (287,54) → 31 Long Tuyền |
| 31 Long Tuyền | (34,274) → 30 Tây Hồ |
| 32 Võ Di | (36,33) → 30 Tây Hồ; (96,44) → 173 Hoàng Long Động; (248,286) → 34 Nam Hải; (283,180) → 33 Mai Lĩnh |
| 33 Mai Lĩnh | (33,275) → 32 Võ Di; (192,279) → 157 Miêu Nhân Động |
| 34 Nam Hải | (34,36) → 32 Võ Di; (70,188) → 178 Hải Tặc Động; (286,174) → 35 Quỳnh Châu |
| 35 Quỳnh Châu | (279,286) → 34 Nam Hải |
| 112 Nha Môn | (290,60) → 158 Thánh Thú Sơn |
| 164 Yến Vương Cổ Mộ Tầng 6 | (88,40) → 30 Tây Hồ |
| 166 Yến Vương Cổ Mộ Tầng 8 | (18,16) → 126 Bảo Tàng Động Tầng 2; (234,238) → 8 Đôn Hoàng |
| 169 Kiếm Gia | (20,10) → 148 Bảo Tàng Động tầng 3; (233,236) → 123 Bảo Tàng Động Tầng 1 |
| 182 Hậu hoa viên 3 | (96,158) → 9 Thiếu Lâm Tự |
| 183 Tàng Kinh Các | (91,159) → 10 Cái Bang Tổng Đà |
| 184 Lôi đài | (98,159) → 11 Quang Minh Điện |
| 185 Tàng Kinh Các | (95,192) → 12 Núi Võ Đương |
| 186 Lâu Lan | (96,142) → 13 Thiên Long Tự |
| 187 Lôi đài | (44,129) → 14 Động Lăng Ba |
| 188 Ngân ngai tuyết nguyên | (89,146) → 15 Nga My Sơn |
| 189 Kính Hồ Phỉ Trại | (96,142) → 16 Tinh Túc Hải |
| 190 Lôi đài | (95,148) → 17 Thiên Sơn |
| 191 Lôi đài | (17,237) → 126 Bảo Tàng Động Tầng 2; (245,16) → 149 Bảo Tàng Động tầng 4 |
| 192 Lôi đài | (26,249) → 148 Bảo Tàng Động tầng 3; (246,22) → 150 Bảo Tàng Động tầng 5 |
| 193 Khu nghỉ ngơi tại Đại Lý | (128,247) → 149 Bảo Tàng Động tầng 4 |
| 199 Mộ Dung Sơn Trang | (23,228) → 19 Nhạn Bắc |

## NPC vận chuyển (chưa biết đích)

- 0 Lạc Dương (230,129): Uông Hạn
- 0 Lạc Dương (120,196): Xa Truyền Nghĩa
- 0 Lạc Dương (139,182): Ngô Đức Xương
- 0 Lạc Dương (228,175): Triệu Minh Thành
- 1 Tô Châu (239,128): Đặng Mậu
- 1 Tô Châu (111,160): Lý Thừa Phong
- 1 Tô Châu (240,158): Xa Truyền An
- 1 Tô Châu (234,78): Lục Sĩ Tranh
- 2 Đại Lý (241,137): Thôi Phùng Cửu
- 2 Đại Lý (250,103): Xa Truyền Chí
- 2 Đại Lý (55,193): Vương Nhược Vũ
- 7 Kiếm Các (281,81): Long Giả
- 8 Đôn Hoàng (71,107): Uông Diên
- 9 Thiếu Lâm Tự (93,132): Tuệ Luân
- 10 Cái Bang Tổng Đà (95,120): Trương Toàn Tường
- 11 Quang Minh Điện (102,167): Phương Thất Phật
- 12 Núi Võ Đương (101,136): Mạc Thái Xung
- 13 Thiên Long Tự (99,120): Phá Sân
- 14 Động Lăng Ba (69,142): Lý Khôi Luỹ
- 15 Nga My Sơn (86,142): Dương Tứ Nương
- 16 Tinh Túc Hải (99,150): Thiên Lang Tử
- 17 Thiên Sơn (90,120): Ô Lão Đại
- 22 Trường Bạch Sơn (153,107): Xa Truyền Nhân
- 25 Thương Sơn (164,55): Tôn Khôn
- 28 Nam Chiêu (187,43): Xa Truyền Phúc
- 34 Nam Hải (204,259): Xa Truyền Tín
- 112 Nha Môn (82,30): Qui Giai

## Cổng chưa rõ đích

- 8 Đôn Hoàng (149,38): Bản đồ: Bảo Tàng Động
- 19 Nhạn Bắc (59,60): Bản đồ: Thảo Liêu Trường
- 19 Nhạn Bắc (139,259): Bản đồ: Cổ Mộ một
- 20 Thảo Nguyên (65,195): Bản đồ: Thủy Tinh Hồ
- 21 Liêu Tây (37,211): Bản đồ: Tiên Vương Mộ
- 21 Liêu Tây (285,45): Bản đồ: Tuyết Nguyên
- 25 Thương Sơn (278,122): Bản đồ: Dã Nhân Câu
- 26 Thạch Lâm (109,272): Bản đồ: Thụ Động
- 26 Thạch Lâm (37,273): Toàn cảnh: Diêm Hồ
- 30 Tây Hồ (42,227): Bản đồ: Thuyền Ổ
- 31 Long Tuyền (172,280): Bản đồ: Kiếm Trủng
- 31 Long Tuyền (284,154): Trường cảnh: Thanh Nguyên
- 33 Mai Lĩnh (276,29): Trường cảnh: Thanh Nguyên
