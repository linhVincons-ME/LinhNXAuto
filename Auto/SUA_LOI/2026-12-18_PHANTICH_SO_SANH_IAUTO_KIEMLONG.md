# PHÂN TÍCH: So sánh iAuto với KiemLongAuto theo từng nhóm, đề xuất làm / chưa làm

- Ngày: 2026-12-18. Người hỏi: Sandy. Phân tích: Claude (chỉ đọc, không code).
- Nguồn iAuto: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto` (GUI/Setting/Univer/TabLogin Designer). Chi tiết từng mục: [2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md](2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md).
- Nguồn KiemLongAuto: bản `review-1712/MainForm.cs` (17/12, gồm tab Thời trang chưa commit), các SPEC trong SUA_LOI, ghi chú dự án.
- Lộ trình hiện tại (ghi nhận 15–17/12): PROC-01 → Q12-03 (Q Tô Châu) → BTD-2a → QB-14; còn dở QB-15/TN-24, QB-18 hộ tống (chạy thử 17/12 vẫn dừng), review 46b Thời trang 3D. Rất nhiều mục đã merge nhưng **chưa chạy thử trong game**.

Ký hiệu đề xuất: **NÊN LÀM NGAY** (phục vụ trực tiếp việc đang làm, rủi ro thấp) · **ĐỂ SAU** (có ích nhưng không gấp) · **KHÔNG LÀM** (không hợp Kiếm Long, rủi ro, hoặc trái quy tắc).

---

## Tổng quan cấu trúc

| | iAuto | KiemLongAuto |
|---|---|---|
| Thanh menu | 7 menu, ~340 lệnh bấm 1 lần (Player, Hourly, Quest, Fuben, All, i, Go) | 5 menu, ~20 lệnh, chủ yếu hệ thống (Hệ thống, Tiện ích, Thiết lập, L-Login, Help) |
| Tab | 7 tab chính + 3 tab dưới | 7 tab: Tổng hợp, Kỹ năng, Vật phẩm, Thương nhân, Nhiệm vụ, Thời trang, Tiện ích |
| Cách chọn việc | Mỗi việc là **một lệnh menu**, bấm là chạy cho các nhân vật đang chọn | Mỗi việc là **ô tích + cài đặt trong tab**, chạy theo lịch/vòng lặp |
| Cài đặt | Gom vào tab Setting (~100 ô) + tab Config (23 danh sách tên) | Rải trong từng tab, theo hồ sơ từng nhân vật |
| Cách điều khiển game | Gói tin + lệnh của server riêng iAuto (đường đi, càn quét) | Tiêm Core.dll gọi hàm game (quy tắc dự án), Lua 5.0 |

Khác biệt lớn nhất: iAuto là "bảng lệnh" (bấm việc gì làm việc đó), KiemLongAuto là "bảng cấu hình" (tích rồi để chạy). Không cần đổi kiểu giao diện; chỉ nên mượn **danh sách việc** và **tuỳ chọn hay** của iAuto.

---

## Nhóm 1. Quản lý game và đăng nhập

| Chức năng | iAuto | KiemLongAuto | Ghi chú |
|---|---|---|---|
| Mở nhiều game | Menu i → Mở 1/2/3/4/5/6/12/24/48/96 game, Chọn đường dẫn | Tiện ích → Mở thêm game, Mở thêm nhiều game, Chọn lại đường dẫn | Giống |
| Ẩn/hiện game | All → Hide; chuột phải Hide/Show/Center/Maximize | Hệ thống → Ẩn/Hiện, Đưa game lên trước; "Ẩn game kiểu không thu nhỏ" | Giống, iAuto thêm Center/Maximize |
| Chia màn hình | Split View 2x2 … 9x8 | Không có | Khác |
| Danh sách tài khoản, tự đăng nhập | Tab Login: nhóm #1#2#3, Relog, Wait, Wait 0h, Stop, Select Server, Copy User+Pass, Run Launcher | L-Login: Quản lý profile (mật khẩu DPAPI), Mở Update client | iAuto mạnh hơn: **Relog tự động khi rớt**, chờ 0h |
| Tạo nhân vật / tên đẹp / Clone Zing | Có | Không | |
| Fake Mac, vượt giới hạn máy | Setting → Fake Mac | Không | |
| Thoát/Quit All, Quit OFFLINE | All | Hệ thống → Thoát | |

**Đề xuất**
- **NÊN LÀM NGAY: Relog khi mất kết nối** (kết hợp Báo động "Mất kết nối" ở nhóm 9). Game hay sập do rò bộ nhớ ảo (12/12) nên Q bang, thương nhân chạy dài bị đứt; tự đăng nhập lại giúp chạy thử qua đêm. Dựa trên profile L-Login đã có.
- ĐỂ SAU: Split View, Center/Maximize, nhóm tài khoản #1#2#3.
- **KHÔNG LÀM**: Fake Mac / giả HWID để vượt giới hạn tài khoản mỗi máy (đã từ chối 06/12), Clone Zing, Tạo nhân vật/Tên đẹp.

## Nhóm 2. Đánh quái, train

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Đánh quái, bán kính, quay lại bãi | Key: Attack, Quay Lại Bãi, Bán Kính; Setting Tầm Xa | Tổng hợp: Đánh quái, Bán kính, Tâm đánh, Map, Lấy toạ độ, Lên bãi |
| Chỉ đánh / ưu tiên / bỏ qua theo tên | Config: Chỉ Đánh, Ưu Tiên, Bỏ Qua, Tuyên Chiến | Tổng hợp: Tự do / ->Tên (một danh sách) |
| Lùa quái (Lure) | Có | Không |
| Only Pet | Có | Có |
| Skill | Key: chọn skill theo nhân vật | Kỹ năng: skill đánh quái, nhịp, delay ưu tiên, buff hỗ trợ |
| Đánh theo key / theo sau key | i → Đánh Theo Key, Theo Sau Key, Buộc theo sau | Tổng hợp: Theo sau đội trưởng |
| Auto PK, chỉ đánh người | Có | Ghi "chưa hỗ trợ trên Kiếm Long" |

**Đề xuất**
- ĐỂ SAU: tách danh sách **Ưu tiên / Bỏ qua** riêng như Config iAuto. Hữu ích cho QB-11 (bấm nhầm NPC thân thiện) nhưng QB-11 đã có cách lọc riêng.
- ĐỂ SAU: Lùa quái, Đánh theo key.
- KHÔNG LÀM lúc này: Auto PK, Tuyên chiến (không phục vụ Q, rủi ro khoá acc).

## Nhóm 3. Hồi phục, buff, pet

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| % ăn máu, % MP | Setting Hồi Phục (thanh trượt) | Tổng hợp HP/MP; Tiện ích HP< MP< |
| Buff Nga My | Ngamy: Không dùng Xung Hư, Hồi sinh đồng đội, Buff pet, Buff cùng máy, Buff tất cả; % Buff Ngamy | Buff Nga My: chọn mục tiêu, phạm vi, ưu tiên bản thân/party/DS, P.Quang, ưu tiên HP thấp nhất, tự hồi sinh, ưu tiên acc cùng máy |
| Buff Tuyệt Tình / Quỷ Cốc / Ngai ngược | Có % riêng | Không |
| Pet | Cộng điểm pet, Dùng skill pet, Tự xuất pet, Tự thu pet cấp >= | Xuất pet, Tự thu pet cấp >=, HP pet |
| Trị liệu ở NPC | Trị liệu khi hết máu/khí, trước phó bản, sau tử vong | Không thấy | 

**Nhận xét**: Nga My của mình đã chi tiết hơn iAuto (theo quy tắc 11/12: Xung Hư = buff máu, loại Hồi Thiên Thuật).

**Đề xuất**
- **NÊN LÀM NGAY: "Trị liệu trước khi vào phó bản" và "Trị liệu sau khi tử vong"**. Phục vụ trực tiếp Q12-03 Tô Châu và phó bản Q bang (QB-10/12/18), nơi nhân vật chết rồi đứng im.
- ĐỂ SAU: buff Tuyệt Tình / Quỷ Cốc, Cộng điểm pet, Dùng skill pet.

## Nhóm 4. Vật phẩm, thương khố

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Nhặt đồ | i → Nhặt đồ gần, Nhặt đồ, Lọc đồ; Config Chỉ Nhặt | Vật phẩm: Nhặt hết / trừ / theo DS |
| Hủy / Bán | Config Hủy, Bán; Đi bán rác khi đầy; Tự bán rác khi phụ bản | Hủy vật phẩm, Danh sách bán, Hủy trang bị dỏm, Đầy thùng về thành |
| Dùng / Mua | Config Dùng, Mua; Tự mua Tư Bổ Đan; Mua đồ sau khi chết | Mua đồ, Dùng item theo thời gian, Tự ăn x2/x4 |
| Cất / Lấy thương khố | Config Cất, Lấy, Cất Thiên Cơ; menu Thương khố (Mở từ xa, Cất, Lấy, Lấy vàng) | Không có |
| Gom đồ/vàng/KNB về 1 nhân vật | Menu Gom; Config Gom, Gom KNB, Chia | Không |
| Sắp xếp tay nải | Có | Không |
| Mở hộp (Thần Binh, Điển Tịch, Vũ Ước, Hoa Đại) | Có | Mở BTĐ nhặt được (riêng BTĐ) |
| Sửa trang bị | Đi sửa (Võ hồn/Thần khí/Trang bị), Sửa khi độ bền | Tự sửa khi mở shop |

**Đề xuất**
- **NÊN LÀM NGAY (nhỏ): "Cất đồ vào thương khố khi đầy"** để Q bang nguyên liệu và BTĐ không dừng vì đầy túi. Chỉ làm nếu tìm được hàm game mở thương khố qua Core; nếu không thì ĐỂ SAU.
- ĐỂ SAU: Sắp xếp tay nải, Mở hộp tự động.
- **KHÔNG LÀM lúc này**: Gom/Chia đồ, vàng, KNB giữa các nhân vật (giao dịch không hoàn tác, dễ mất đồ nếu lỗi).

## Nhóm 5. Thương nhân

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Chạy thương nhân | Menu Thương Nhân: Dừng/Quay về/Đi tới (phím Ctrl+mũi tên); Life: thành mình/thành bạn, nút <- -> | Tab Thương nhân: tự chạy, số lượt, ĐI/VỀ/Dừng, Hướng nào?, thành mình/bạn theo ID map, giá cao hơn, mua chỉ định / tự chọn, bán bằng gói tin, đếm lượt ngày |
| Skill tăng tốc khi chạy | Setting | Tiện ích: Skill chạy nhanh |
| Thoát khi xong thương nhân | Có | Không |
| Ngân phiếu đổi tiền mặt, Hủy ngân phiếu | Có | Trả phiếu trong vòng chạy |

**Nhận xét**: Tab Thương nhân của mình đã chi tiết hơn iAuto (iAuto còn có tab Trader ẩn ghi "đang hoàn thiện").

**Đề xuất**: KHÔNG thêm gì mới. Chỉ hoàn thành TN-24 trong QB-15 và chạy thử thực tế. ĐỂ SAU: "Thoát game khi xong thương nhân" (gộp vào nhóm 9).

## Nhóm 6. Nhiệm vụ (Quest, Hourly, Fuben)

| Nhiệm vụ | iAuto | KiemLongAuto | Trạng thái của mình |
|---|---|---|---|
| Q Bang (Xây dựng, Nghiên cứu, Khuyếch trương, Thương nghiệp, Công trình, Kỹ thuật, Phát triển, Quốc phòng) | Quest → Bang (8 chữ) | Nhiệm vụ → Q Bang hội, chọn chữ, thứ tự theo iAuto | Đang làm (QB-14..18), chưa ổn trong game |
| Hủy Q Bang nguyên liệu, Hủy Q Binh Môn Phái | Setting | Có (ô tích riêng) | Giống |
| Q1/Q2/Q3 Tô Châu | Fuben; Q3 Nhanh/Chậm; "Bỏ Boss 2 Q2" | Q1/Q2/Q3 Tô Châu, số vòng tối đa | Đang làm (Q12-03) |
| Tàng Bảo Đồ | Mở Bảo Tàng Đồ, Chờ giao TBĐ | BTĐ, Mở BTĐ nhặt được | Đang làm (BTD-2a) |
| Ác Tặc (6 map), Ác Bá (15 phái), Tàng Kinh Các (3 map) | Hourly | Ác Tặc; Ác Bá (demo); Tàng Kinh Các | Ác Bá demo |
| Kỳ Cuộc, Lâu Lan Tầm Bảo (Nhanh/Chậm) | Hourly | Kỳ Cuộc (demo), LL Tầm Bảo | |
| Bách Hoa Duyên, Con cái (Tu dưỡng) | Quest | Bách Hoa Duyên, Tu Dưỡng Con | |
| Sư Môn, Trừng Ác | Quest | Sư Môn (demo), Trừng Ác (demo) | |
| Đoạt Bảo Rương, Phiêu Miễu Phong, Yến Tử Ô | Quest/Fuben | Có trong danh sách | |
| Cốt truyện (13 loại), Daily (Rót rượu, Bảo vệ bang, Vận may…), Bí Cảnh, Sinh Tiêu, Kiếm Tung, Võ Đạo, Trà Đạo | Có | Không | Nhiều mục Kiếm Long chưa mở |
| Phó bản: Thiếu Thất Sơn, Tứ Tuyệt Trang, Phúc Địa, Vương Lăng, Tam Thần, Binh Thánh Kỳ Trận, Quan Sơn Hải, Sát Tinh, Thủy Lao, Thanh Khưu, Thủy Nguyệt Sơn Trang, Q Lâu Lan | Fuben | Không | |
| Càn quét phó bản (thủ công, toàn bộ, 5 lần, Vàng) | Fuben → Càn Quét | Không | iAuto dùng lệnh càn quét, không vào phó bản |
| Boss Trường Cảnh, Dã Trư, Thiên Giáng Kỳ Thú, Phụng Hoàng Lăng Mộ, Đoạn Bảo Mã Tặc | Hourly | Không | |
| Tuỳ chọn phó bản: Phụ bản đủ người, Tự kéo phụ bản, Hỗ trợ, Luôn buff, Không tự nhặt | Setting Phụ Bản | Không | |

**Đề xuất**
- **NÊN LÀM NGAY**: chỉ đi tiếp đúng thứ tự lộ trình: **PROC-01 → Q12-03 Tô Châu → BTD-2a → QB-14**, rồi sửa QB-18 (2.1 trong review 17/12). Mượn từ iAuto đúng 2 tuỳ chọn phục vụ Tô Châu: **"Bỏ Boss 2 Q2 Tô Châu"** và **"Phụ bản đủ người / Tự kéo phụ bản"** (chờ đủ đội rồi mới vào).
- ĐỂ SAU (sau khi Q bang + Tô Châu + BTĐ chạy ổn trong game): đưa Ác Bá, Kỳ Cuộc, Sư Môn, Trừng Ác từ demo lên chạy thật; Càn quét (cần kiểm tra Kiếm Long có lệnh càn quét không).
- **KHÔNG LÀM lúc này**: các phó bản/hoạt động Kiếm Long chưa mở (11 mục đã làm mờ từ 06/12), Cốt truyện, Boss. Mỗi cái cần đi kiểm tra game trước.

## Nhóm 7. Kỹ năng sống và chế tạo

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Khai khoáng, Hái dược, Hái hoa, Thu thập, Khai thác | Key (ô bật/tắt) | Khai khoáng & Hái dược (KK-02), Nhặt tuyết |
| Trồng trọt | Life: Trồng + chọn cây Sớm/Muộn (~48 loại) | Trồng trọt 2 NPC Người Rơm, thành, cây, Sớm/Muộn, thu hoạch khi chín |
| Chế đồ | Craft: Chế Nội/Mix/Ngoại, Hủy trang bị theo dòng/sao | Không |
| Đục, Khảm, Trác, Hợp đá | Life | Không |
| Luyện kim, Tụ Bảo Bồn | Không rõ | Có (theo GAutoFree) |

**Đề xuất**: ĐỂ SAU toàn bộ. Q bang nguyên liệu đã quyết (16/12): thiếu đồ thì ghi log và bỏ qua, tự hái/đào là tuỳ chọn tắt mặc định. Chế đồ/đục/khảm là thao tác tốn nguyên liệu, không hoàn tác: KHÔNG LÀM lúc này.

## Nhóm 8. Trang bị, đổi, nhận thưởng (menu Player của iAuto)

iAuto có ~150 lệnh bấm-là-chạy: Đục lỗ, Nâng bảo châu, Tăng sao lệnh bài, Mở tàn ấn, Tôi luyện, Thần khí lên 8 sao / cường hoá 9/99, Cường hoá trong tay nải lên 7, Chế thần khí, Tháo/đeo trang bị, Giám định, Đi đổi (Phiếu ngọc, Cổ lan ngọc, Hiệp ấn, Chân nguyên…), Đi nhận (Thiên mạch phúc trạch, Chiến công, Lễ bao, Lệnh bài, x2 x3 Võ ý…), Đi mở shop, Học tâm pháp lên 30…100, Tu luyện, Nhận x2/Đông x2, Chế độ PK. KiemLongAuto **không có** nhóm này.

**Đề xuất**
- ĐỂ SAU: các lệnh "Đi nhận" thưởng hằng ngày (Điểm danh, Lễ bao, Nhận x2/Đông x2) — an toàn, có ích, nhưng cần dò NPC/ID Kiếm Long.
- **KHÔNG LÀM lúc này**: cường hoá, tăng sao, đục lỗ, tôi luyện, đổi đồ, tháo/đeo. Tiêu hao tài nguyên, không hoàn tác, lỗi là mất đồ thật.

## Nhóm 9. Di chuyển

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Đi tới điểm | Menu Go (đọc `iAuto.Go.json`), đường đi lấy từ server iAuto | GoToMap tự dựng từ dữ liệu scene (128 scene, 102 cổng), dịch trạm 3 thành, Hướng nào? |
| Phù / định vị | Định vị Thổ Linh Châu, Định vị phù, Lục phù 1–12, Thêm toạ độ | Dùng phù dịch chuyển, Dùng T.L.Châu, PHU-01 |
| Xa phu | Dùng Xa Phu Dịch Chuyển (3 vùng xa) | Dùng Xa phu (XP-01 theo iAuto) |
| Triệu tập, di chuyển vòng tròn, lưu/lên vị trí luyện | Có | Lấy toạ độ / Lên bãi |
| Không dùng ngựa / xuống ngựa khi rảnh | Có | Luôn cưỡi ngựa >8 ô, Ngựa khi xa > |

**Đề xuất**: KHÔNG làm thêm. Phần đi lại của mình là nền của Q bang và đã theo iAuto ở chỗ cần. ĐỂ SAU: menu "Go" do người dùng tự khai điểm đến (dễ, có ích khi chạy thử). KHÔNG LÀM: lấy đường đi từ server (iAuto dùng server riêng, đã quyết 05/12 tự dựng).

## Nhóm 10. Tổ đội

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Mời/tạo/vào/giải tán đội | Chuột phải Tổ đội: Mời đội, Set nhóm, Tự tạo nhóm, Quản lý nhóm, Vào đội trống | Tiện ích: Tự lập đội & mời acc cùng máy, Đồng ý lời mời, Cho vào pt, DS cấm pt |
| Chấp nhận mời | Chấp nhận bạn bè / tất cả | Đồng ý lời mời |
| Theo sau | Cho tổ đội theo sau, Chỉ theo sau cùng map | Theo sau đội trưởng |

**Đề xuất**: ĐỂ SAU, trừ khi Q12-03 cần đi đội: khi đó mượn "Quản lý nhóm" (gán acc vào nhóm cố định) của iAuto.

## Nhóm 11. Báo động, tự thoát, hiệu suất

| Chức năng | iAuto | KiemLongAuto |
|---|---|---|
| Báo động | Mất kết nối, Sắp hết máu, Bị PK, Tử vong | Báo động câu hỏi, Báo động PK |
| Thoát game khi | Đầy tay nải, Tử vong, Xong nhiệm vụ, Xong thương nhân, Cấp đạt, Đứng im N phút, Online/Offline N giờ | Thoát nếu không trả lời, Tắt máy (Shutdown), Thoát xác sau |
| Hiệu suất | Tối ưu CPU/RAM, Tắt âm, Ẩn chat, Mở/ẩn/hiện game tối đa, Không dùng CPU[0], Delay Auto 250 ms | Làm nhẹ auto, Ẩn game không thu nhỏ, Dọn bộ nhớ tạm, Tắt máy khi thoát hết game |
| Tự bấm bảng duyệt/OK | Có | Có (Tự bấm bảng đồng ý, Tự đồng ý chuyển cảnh) |

**Đề xuất**
- **NÊN LÀM NGAY: Báo động "Mất kết nối" + "Tử vong" và "Dừng/báo khi đứng im N phút"**. Đây là thứ giúp chạy thử Q bang/Tô Châu/BTĐ mà không phải ngồi canh, và phát hiện ngay chỗ kẹt (QB-18 đứng im 90 s). Ghi log rõ lý do.
- ĐỂ SAU: Tối ưu RAM (có thể giảm sập do rò bộ nhớ, nhưng cần đo trước), Tắt âm game.

## Nhóm 12. Không liên quan / không làm

- Tab **Pay**, GiftCode, Send Chip, x2 Chip, Update: bản quyền riêng của iAuto. KHÔNG LÀM (quy tắc 01/12: không chép code bản quyền/crack).
- Tab **Chat** giữa người dùng iAuto, **inbox**: cần server riêng. KHÔNG LÀM.
- Vượt Captcha, Fake Mac: KHÔNG LÀM.
- Thời trang 3D: chỉ KiemLongAuto có, iAuto không có.

---

## Tóm tắt đề xuất

### Nên làm ngay (gắn với lộ trình, rủi ro thấp)
1. Tiếp tục đúng thứ tự: PROC-01 → Q12-03 Tô Châu → BTD-2a → QB-14, sửa QB-18 và review 46b Thời trang.
2. Báo động + dừng khi **mất kết nối / tử vong / đứng im N phút** (nhóm 11).
3. **Relog tự động** khi rớt, dùng profile L-Login (nhóm 1).
4. **Trị liệu trước phó bản / sau tử vong** (nhóm 3).
5. Tuỳ chọn phó bản cho Tô Châu: **Bỏ Boss 2 Q2**, **Phụ bản đủ người** (nhóm 6).
6. (Nếu có hàm game) **Cất thương khố khi đầy** (nhóm 4).

Mục 2–6 đều phải theo quy tắc tiêm Core.dll trước, chỉ bấm giao diện khi không có hàm game, và ghi rõ trong spec.

### Để sau (khi Q bang, Tô Châu, BTĐ đã chạy ổn trong game)
Ác Bá / Kỳ Cuộc / Sư Môn / Trừng Ác từ demo lên thật; Càn quét; danh sách Ưu tiên/Bỏ qua; Lùa quái; buff Tuyệt Tình/Quỷ Cốc; pet; nhận thưởng hằng ngày; menu Go tự khai; Quản lý nhóm; Split View; sắp xếp tay nải; tối ưu RAM.

### Không làm (lúc này hoặc không bao giờ)
Cường hoá / tăng sao / đục / tôi luyện / đổi đồ / tháo đeo; Gom/Chia đồ-vàng-KNB; chế đồ; Auto PK, Tuyên chiến; phó bản và hoạt động Kiếm Long chưa mở; Fake Mac, Clone Zing, Vượt captcha; Pay, Chat, inbox, Update của iAuto.

## Câu hỏi cho Sandy
- Mục 2–6 ở trên: Sandy muốn gộp vào một spec chung (ví dụ "SAFE-01 chạy thử không canh") hay tách từng spec nhỏ để giao agy sau Q12-03?


---

## Cập nhật 18/12 chiều: kiểm tra code trước khi ra spec (Sandy: "Theo đề xuất")

Đọc code bản máy công ty D: (17/12) thì 3 trong 6 mục "nên làm ngay" phải sửa lại:

| Mục | Kết quả kiểm tra | Quyết định |
|---|---|---|
| 1. Lộ trình | PROC-01 (45o), Q12-03 (45p), QB-14 (45r), BTD-3/4 đã làm. Còn dở: QB-18 (45z, chạy thử vẫn dừng), review 46b Thời trang | Làm tiếp QB-18 và 46b trước |
| 2. Báo động + đứng im | Tử vong đã có xử lý (Treo / Out game / Lên bãi) nhưng không báo động; không có giám sát đứng im chung | **Spec SAFE-01** |
| 3. Tự đăng nhập lại | **Đã có** trong G-Login (06/12): rớt 30 s, tối đa 5 lần. Thiếu: sau khi vào lại luôn để Tạm dừng (quy tắc 06/12) | **Spec SAFE-02**, Sandy duyệt 18/12 (ô riêng, mặc định tắt) |
| 4. Trị liệu trước phó bản / sau tử vong | Tô Châu đang ở chế độ chỉ nhận/trả Q, không vào phó bản; tự ăn máu (`AutoEat`) và chế độ "Lên bãi" đã có. Lợi ích thấp | **Bỏ**, xem lại khi Auto tự đánh phó bản |
| 5. Bỏ Boss 2 Q2 / Phụ bản đủ người | Chỉ có nghĩa khi Auto tự chạy phó bản Tô Châu; hiện chế độ `NHAN_TRA` không vào phó bản | **Bỏ** lúc này |
| 6. Cất thương khố khi đầy | Game có `BankTable`, gói `CGBankAddItem`; Lua không có hàm cất từng món; iAuto gửi gói byte thô (không chép được) | **Spec SAFE-05**, bước 1 dò trước |

Dòng mục lục cần thêm vào `SUA_LOI/README.md` (agy thêm khi đưa file vào repo):

| File | Loại | Mục changelog | Mô tả |
|---|---|---|---|
| 2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md | PHANTICH | — | Toàn bộ 7 menu, 7 tab, 3 tab dưới của iAuto |
| 2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md | PHANTICH | — | So sánh 12 nhóm iAuto / KiemLongAuto, đề xuất làm / để sau / không làm |
| 2026-12-18_SPEC_SAFE01_BAO_DONG_VA_DUNG_IM.md | SPEC | 46c (tạm) | Báo động mất kết nối / tử vong / đứng im N phút, hành động khi đứng im |
| 2026-12-18_SPEC_SAFE02_TIEP_TUC_AUTO_SAU_KHI_DANG_NHAP_LAI.md | SPEC | 46d (tạm) | Tự chạy tiếp auto sau khi G-Login đăng nhập lại do rớt (Sandy đã duyệt 18/12, ô mặc định tắt) |
| 2026-12-18_SPEC_SAFE05_CAT_THUONG_KHO_KHI_DAY.md | SPEC | 46e (tạm) | Cất đồ vào thương khố khi đầy túi: dò trước, code sau |
