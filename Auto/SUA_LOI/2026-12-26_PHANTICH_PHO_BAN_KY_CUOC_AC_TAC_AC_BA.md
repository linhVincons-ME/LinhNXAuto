# PHÂN TÍCH: Phó bản Trân Long Kỳ Cuộc, Ác Tặc, Ác Bá (kèm Túc Cầu)

- Ngày: 26/12/2026, cập nhật lần 2 sau khi Sandy trả lời 15:02. Chỉ phân tích, **chưa sửa dòng code nào**.
- Sandy chốt: mọi câu hỏi lấy theo iAuto; **không xét giờ**, tích là chạy, theo map đã chọn. Spec cho agy: `2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md`.
- Changelog liên quan: 46z, 47a, 47b, 47e. Spec gốc: `2026-12-20_SPEC_47A_Y_CHANG_IAUTO_KC_TC_ATAB.md`.
- Nguồn đã đọc: `mod_ky_cuoc.lua` (KC-3), `mod_ac_tac_ac_ba.lua` (ATAB-3b), `mod_tuc_cau.lua` (TC-2), `kl_quest.lua`, `kl3d_ui_helpers.lua`, `gauto_adapter.lua`, `kl3d_auto_main.lua`, `MainForm.cs`, `dllmain.cpp`; iAuto `Class106.cs`; GAuto `TLBB.db`; script server TLBB; log Auto 19, 21, 24, 25, 26/12.
- Mức chắc chắn ghi ở từng mục: **[Code/log]** = thấy trực tiếp; **[Suy luận]** = tính ra, cần thử trong game; **[TLBB]** = luật server TLBB cũ, Kiếm Long có thể khác.

## 1. Kết luận

1. Các bước cơ bản (NPC, dòng thoại, giờ, điểm đi) phần lớn đã chép đúng iAuto. **Chưa phó bản nào được chứng minh chạy trọn một lượt.** Log 5 ngày trên máy công ty không có dòng `KC_`, `ATAB_`, `TC_` nào. Kỳ Cuộc mới có một lần vào được (20/12 18:25, máy nhà), không có log bên trong.
2. Hai lỗi nền phải sửa trước, vì chúng làm hỏng cả bốn phó bản:
   - **Nhận phó bản bằng số map cố định** trong khi Kiếm Long cấp số map động.
   - **Toạ độ bản thân trong phó bản nhiều khả năng bị sai hệ số**, nên Auto tưởng không có quái ở gần.
3. Ác Tặc và Ác Bá thiếu điều kiện dừng: NPC từ chối vì hết lượt hay thiếu đội thì Auto vẫn bấm lại đến hết giờ.
4. Auto không xử lý tổ đội, trong khi luật TLBB bắt buộc từ 3 người và đội trưởng bấm.

## 2. Thứ tự ưu tiên hiện tại [Code/log]

Mỗi nhịp chỉ chạy **một** việc, lấy việc đầu tiên đang bật:

Q bang > Thương nhân > Kỹ năng sống > Chế Dược > **Kỳ Cuộc** > **Túc Cầu** > Trừng Ác > **Ác Tặc/Ác Bá khi đúng giờ hoặc đang trong phó bản** > Sư Môn > Lv28-40 > Q1/Q2/Q3 > Cầu Phúc > Linh Thú > Tàng Bảo Đồ > Ác Tặc/Ác Bá ngoài giờ (đứng chờ).

Hệ quả:
- Đang bật Q bang hoặc Thương nhân thì tới giờ Ác Tặc/Ác Bá, Auto **không** đi.
- Kỳ Cuộc và Túc Cầu cùng bật thì Kỳ Cuộc chạy xong, tự bỏ tích, rồi mới tới Túc Cầu.
- Ác Tặc/Ác Bá có thể cắt ngang Sư Môn, kể cả khi Sư Môn đang ở trong phó bản.
- Ác Tặc và Ác Bá cùng bật thì Ác Tặc được xét trước. Các phút :55 đến :59 lúc 15h, 19h, 21h đáng lẽ đi Ác Bá lại thuộc về Ác Tặc.

## 3. Quy trình từng phó bản

### 3.1. Trân Long Kỳ Cuộc

| Bước | Auto hiện tại | iAuto | Script TLBB |
|---|---|---|---|
| Giờ | Không kiểm tra (theo Sandy 20/12: mở cả ngày) | 11:30-14:30, 20:30-21:59 | 11:30-14:30, 20:30-22:30 |
| NPC | Vương Tích Tân, Lạc Dương (0), (271,88) | giống | Lạc Dương |
| Dòng 1 | 401001/110 | giống | giống |
| Dòng 2 | 90/113 Thường (mặc định), 90/112 Siêu tốc | giống | có |
| Dòng 3 | 401001/-1 rồi đóng bảng | giống | có |
| Chờ vào | 12 s, không vào thì dừng và bỏ tích | bỏ việc khi NPC báo mã từ chối | |
| Điều kiện | **Không kiểm tra** | gom đội, đội trưởng làm | từ 3 người, đội trưởng bấm, cả đội đứng gần, cấp ≥ 10, không PK, 1 lượt/ngày |
| Bên trong | Đánh bán kính 15; rảnh 20 s đi lệch ±40; rảnh 60 s đi vòng tròn 40 | giống | Vào ở (40,40), bàn cờ trong khoảng 37-91; 30 s sau mới ra quái; 200 quân cờ rồi tới boss |
| Boss | "Viễn Cổ Kỳ Hồn" và các từ dự phòng | đúng tên và máu = 0 | Bước cuối, tại khoảng (63,63), chỉ ra khi đã giết hết quân |
| Ra | 20 s sau, tới Tế Thánh (40,40), tối đa 5 lần | 20 s, bấm 44000/0 khi bảng đang mở | 44000/0 = ra, 44000/1 = huỷ; cũng có đếm ngược tự đẩy ra |
| Sau khi ra | `KC_DUNG_XONG`, bỏ tích | bỏ việc | về Lạc Dương (268,87) |

### 3.2. Ác Tặc

| Bước | Auto hiện tại | iAuto | Script TLBB |
|---|---|---|---|
| Giờ | 13, 15, 17, 19, 21, 2h, trọn cả giờ | giống | cùng 6 mốc giờ; NPC tồn tại 60 phút |
| Map | Chọn ngẫu nhiên một lần: 3 Tung Sơn, 4 Thái Hồ, 6 Vô Lượng, 7 Kiếm Các, 8 Đôn Hoàng | giống | Có bảng điểm cho 24 map (3-8, 18-35), chia theo cấp |
| Tìm NPC | Tới (100,100), tìm "Ác Tặc Tạo Phản" trong 100 ô, không có thì đi điểm ngẫu nhiên | giống | 30 NPC/map; một đội vào thì NPC đó mất |
| Bấm | 50013/-1, hoặc lần lượt mọi dòng cách 300 ms; chờ 5 s | giống | 50013 |
| Điều kiện | **Không kiểm tra** | gom đội | từ 3 người, đội trưởng bấm, đứng gần, cấp ≥ 20 |
| Bên trong | Đánh trong 18 ô, hết quái đi 10 điểm lần lượt | giống | Vào ở (76,110); giết hết quái thường mới ra boss ở khoảng (19,102); ai rời đội bị đẩy ra |
| Boss chết | **Không nhận biết**, đi tuần tiếp | chờ 12 s rồi lên ngựa | đếm ngược 30 s, tự đưa về map cũ |
| Giới hạn | Không có | | 30 phút |
| Lượt sau | Tìm NPC tiếp cho tới hết giờ | dừng khi NPC báo mã từ chối | |

### 3.3. Ác Bá

| Bước | Auto hiện tại | iAuto |
|---|---|---|
| Giờ | 0, 4, 10, 12, 16, 20, 22h, phút 0-30, và từ phút 55 của giờ trước | tương đương |
| Chọn phái | Ô chọn trên GUI > tin hệ thống (hiệu lực 40 phút) > phái mình | đọc chữ trong khung chat, chuyển đội trưởng cho người thuộc phái đó |
| Tìm NPC | (100,100) của phái, "Giang hồ tà đạo" trong 100 ô, bỏ NPC quá 10 s chưa vào | giống |
| Bên trong | Lệch ±8 ô lần đầu, rồi đi điểm của phái | giống |
| Boss chết | **Không nhận biết** | tên có "acba"/"tyrant", máu = 0, chờ 15 s rồi lên ngựa |
| Phái hỗ trợ | 9 phái cũ | có thêm một số phái mới |

Không tìm thấy script Ác Bá trong phần server TLBB đã đọc, nên cột luật server để trống.

### 3.4. Túc Cầu (đọc kèm)

Vu Thiên Thiên, Tô Châu (187,147), chỉ bấm "Hoành Tảo Mẫu Đơn Uyển", map 516. Bên trong chỉ đánh, không đi lang thang, không tự ra. Khác hai loại trên, module này tự học số map thật nếu khác 516.

## 4. Vấn đề tìm được, xếp theo mức nặng

### A. Phải sửa trước khi thử

**PB-1. Số map phó bản là số động [Code/log; mức ảnh hưởng tới Ác Tặc/Ác Bá là suy luận]**
- Log 19-26/12: cùng một phó bản "Thư phòng" xuất hiện ở số 45, 46, 48, 51, 67, 83, 90, 92, 105, 134. Số **48**, số Auto coi là Ác Tặc, từng là "Thư phòng" của Q bang.
- `mod_ac_tac_ac_ba.lua:132-133` chỉ so số 48 và 139-147. Hai hậu quả:
  - Vào Ác Tặc nhưng nhận số khác: Auto không biết mình đã vào, và cố chạy về map ngoài.
  - Đang làm Sư Môn hoặc Q3 mà phó bản trúng số 48: Auto Ác Tặc chen vào, bất kể giờ.
- Kỳ Cuộc nhận được theo tên (`KLQuest.InScene`), nhưng vẫn đưa số 44 cố định vào `WanderFight` và `MoveTo` (`mod_ky_cuoc.lua:131, 149, 182`), nên số khác 44 thì đi lại hỏng.
- Đề xuất: nhận theo **tên map** (`GetCurrentSceneName`), ghi số thật lúc vào rồi dùng số đó cho mọi lệnh đi. Trúng số nhưng khác tên thì không nhận.

**PB-2. Toạ độ bản thân sai hệ số [Suy luận mạnh, chưa thử trong game]**
- `GetPos` chỉ dùng toạ độ thật từ Core khi map có trong sơ đồ hoặc là thành bang (`kl3d_ui_helpers.lua:524-544`). 44, 48, 139-147, 516 không thuộc nhóm đó nên dùng cách cũ với hệ số 1.
- Hệ số đúng theo số liệu đã có là khoảng 320 / bề rộng map: 64 → 5 (log Q bang), 192 → 1,67, 128 → 2,5. Hai map 44 và 48 có vẻ rộng 128 (theo cỡ file `.nav`), tức toạ độ của mình bị phóng to khoảng 2,5 lần.
- Toạ độ quái lại là số thật. So hai số này thì khoảng cách sai: Auto thấy "không có quái gần", đi lang thang sai chỗ, không nhận boss chết trong 15 ô, không biết đã tới Tế Thánh.
- `MoveTo` có thể tự học hệ số sau khi kẹt hai lần, nên có lúc tự khỏi. Điều đó làm lỗi lúc có lúc không.
- Đề xuất: trong các phó bản này dùng thẳng `KL3D_SelfPos` của Core (đúng hướng tiêm DLL); dự phòng thì tính hệ số từ `GetSceneSize`.

**PB-3. Ác Tặc/Ác Bá không có điều kiện dừng [Code/log]**
- Module không bao giờ trả trạng thái dừng và `MainForm.cs:5798-5799` chỉ xử lý `KC_DUNG`, `TC_DUNG`. NPC từ chối thì Auto bấm lại đến hết giờ. Ác Tặc còn không bỏ qua NPC hỏng như Ác Bá.
- Spec 47a của tôi **hiểu sai** các mã `#{FBJR_091019_12}`, `#{FBJR_091019_13}`, `#{FZXX_170414_2...}`. Trong iAuto, gặp mã này là **xoá việc khỏi danh sách**, không phải "đội đã nhận việc". Khả năng cao nghĩa là hết lượt.
- Đề xuất: ghi log câu trả lời của NPC, gặp mã hoặc chữ hết lượt thì `ATAB_DUNG_HET_LUOT` và bỏ tích.

**PB-4. Không xử lý tổ đội [Code/log; luật 3 người là TLBB]**
- Mọi nhân vật đều tự chạy tới NPC và tự bấm. Nếu Kiếm Long giữ luật TLBB, thành viên không phải đội trưởng sẽ không thấy dòng vào: Kỳ Cuộc báo `KHONG_THAY_DONG`, bỏ tích, và khi đội trưởng kéo vào thì nhân vật đó **đứng im**.
- Đề xuất: đội trưởng gom đủ người rồi mới bấm; thành viên đứng cạnh đội trưởng, chờ được kéo vào rồi tự đánh.

### B. Sai lệch so với iAuto, làm hỏng một phần

| Mã | Vấn đề | Bằng chứng | Đề xuất |
|---|---|---|---|
| PB-5 | Ác Tặc/Ác Bá không nhận boss chết, đi tuần tới khi bị đẩy ra | `StepInInst` 248-286 | Boss máu = 0 thì đứng nhặt đồ 12 s / 15 s, rồi lên ngựa như iAuto |
| PB-6 | Tin Ác Bá có thể không nghe được: Core chỉ bắt 3 hàm thông báo và giữ tin cuối cùng, iAuto đọc khung chat | `HookSysMsg` 3694-3713 | Đọc thêm khung chat, giữ hàng tin thay vì một tin |
| PB-7 | Kỳ Cuộc ra: lệnh 44000/0 gửi **trước** khi mở bảng, sau đó chỉ tìm chữ rời/ra/về | `mod_ky_cuoc.lua:142, 160` | Mở bảng rồi bấm đúng 44000/0 |
| PB-8 | Nhận boss quá rộng ("kỳ hồn", "thủ lĩnh", "boss"); giữ con khớp đầu tiên mãi; con đó khuất trong 15 ô cũng tính là chết | `mod_ky_cuoc.lua:30, 75-117` | Chỉ nhận đúng tên và máu = 0 |
| PB-9 | Ác Tặc/Ác Bá không xuống ngựa trước khi đánh | `StepInInst` không gọi `Ride(false)` | Xuống ngựa như `WanderFight` |
| PB-10 | Chưa chứng minh 139-147 là phó bản Ác Bá. GAuto dùng các số này cho phó bản phái mở qua NPC phái (script 9035...), và script 009035 của TLBB đưa vào 139 (95,141) là khu luyện mộc nhân | `PhuBanRaVao`, `oshaolin_xuanzheng.lua` | Vào thử một lần, ghi tên và số map |
| PB-11 | Phái mới: GUI không có trong danh sách, thiếu điểm đi. Nhân vật phái mới dùng "theo phái mình" sẽ tới (100,100) rồi báo `KHONG_CO_DIEM` | `PTS`, `MainForm.cs:1160` | Chờ Sandy cho biết có Ác Bá ở phái mới không |

### C. Rủi ro nhỏ hơn

- **PB-12.** Ác Tặc/Ác Bá cắt ngang lúc đang ở phó bản Sư Môn/Q3, có thể không tìm được đường ra. Nên đợi ra khỏi phó bản.
- **PB-13.** Boss Kỳ Cuộc chết thì trạng thái đổi ngay sang `KC_CHO_RA`: trong 20 s chờ vẫn nhặt đồ, nhưng xoay kỹ năng bị tắt. Nếu còn quái sống thì nhân vật đánh yếu.
- **PB-14.** NPC thân thiện như Tế Thánh có thể bị tính là "quái còn sống ở gần", khiến Auto không bao giờ thấy "rảnh". Chưa xác nhận.
- **PB-15.** Danh sách NPC bị bỏ qua của Ác Bá không xoá khi sang khung giờ mới.
- **PB-16.** Giờ lấy theo đồng hồ máy tính, không theo giờ server.
- **PB-17.** Đường nhanh Ác Tặc của GAuto (98,78 / 108,35 / 98,17 / 56,23 / 40,18 / 28,23 / 41,80 / 23,98 / 21,105) kết thúc gần chỗ boss hơn bộ điểm iAuto (điểm cuối 23,95). Sandy đã chốt theo iAuto nên chỉ ghi lại.

## 5. Thứ tự sửa

Xem `2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md` (chưa giao agy).

## 6. 17 câu hỏi: iAuto trả lời thế nào

Số dòng là của `Class106.cs` nếu không ghi tên file khác.

| # | Câu hỏi | iAuto làm | Bằng chứng |
|---|---|---|---|
| 1 | Đi một mình hay lập đội | Nhiều acc cùng mở trong iAuto, cùng đội. Chỉ acc **đội trưởng** chạy việc phó bản; acc khác đi theo | 3972-3973, `method_20` 4622-4650 |
| 2 | Mấy người, ai bấm | Đội trưởng bấm. Không ép số người; có tuỳ chọn chỉ chạy khi có từ 6 acc trong đội | 4628 |
| 3 | Mấy lượt | Không đếm. Bấm tới khi NPC trả mã từ chối thì bỏ việc cho cả đội: Kỳ Cuộc và Túc Cầu `#{FBJR_091019_13}`, Ác Bá `#{FBJR_091019_12}`, Ác Tặc `#{FZXX_170414_2` | 7687, 8353-8362, 6571, 6464, 16204-16251 |
| 4 | Xong một lượt | **Đi tiếp**, vì việc còn trong danh sách tới khi gặp mã ở câu 3 | như trên |
| 5 | Đang làm việc khác | Phó bản đội đứng trước mọi việc đơn (Sư Môn, Trừng Ác, Thương nhân...) và chạy ngay | `method_20` thoát trước khi tới `method_19` |
| 6 | Đang ở phó bản khác | Không có luật đợi | `method_39`, `method_40` |
| 7 | Giờ Kỳ Cuộc | Giờ chỉ để **tô đậm menu**, không chặn chạy | `GUI.cs` 3794-3811 |
| 8 | Ra Kỳ Cuộc | Boss chết 20 s, tới Tế Thánh (40,40), bấm 44000/0. Không có bước nhặt đồ riêng | 29076-29098, 20548-20566 |
| 9 | Tên boss Kỳ Cuộc | Đúng "Viễn Cổ Kỳ Hồn" và máu = 0, không phân biệt Thường/Siêu tốc | 14647-14660 |
| 10 | Giờ Ác Tặc | Chỉ tô đậm menu, như câu 7 | `GUI.cs` 3796 |
| 11 | Map Ác Tặc | Menu chọn **6 map**: Vô Lượng Sơn 6, Kính Hồ 5, Kiếm Các 7, Thái Hồ 4, Tung Sơn 3, Đôn Hoàng 8. Mục ngẫu nhiên chỉ bốc trong 5 map, không có Kính Hồ. Không chia cấp | `GUI.Designer.cs` 2005-2044; 20823-20834 |
| 12 | Boss Ác Tặc | Không so tên: con nào **có danh hiệu** và máu = 0 thì tính là boss chết | 6417-6427 |
| 13 | Giờ Ác Bá | Chỉ tô đậm menu | `GUI.cs` 3797-3809 |
| 14 | Tin báo phái | Đọc khung chat, phút > 55 hoặc < 5, câu có "giang hồ" và tên phái | 16861-16884 |
| 15 | Khác phái, phái mới | Đội trưởng phải là acc **đúng phái**: tìm acc phái đó trong đội rồi chuyển đội trưởng; không có thì đứng yên. Có 15 phái, gồm Đào Hoa, Quỷ Cốc, Đường Môn, Mộ Dung, Tuyệt Tình, Ác Nhân Cốc | 6484-6502; `GUI.Designer.cs` 2046-2050 |
| 16 | Boss Ác Bá, cách ra | Tên "Ác Bá" (hoặc "tyrant"), máu = 0. Sau 15 s lên ngựa rồi đứng yên, không đi tìm NPC ra | 6525-6550 |
| 17 | Hai bên trùng giờ | Ác Tặc trước Ác Bá | `Enum17.cs` 203, 205 |

Hai điều iAuto không cho biết, vì nó chạy trên game khác. Cả hai lấy được từ log lần chạy đầu, không cần Sandy trả lời:
- Tên map Kiếm Long hiện ra bên trong Ác Tặc và Ác Bá.
- NPC Kiếm Long từ chối bằng đúng ba mã trên hay bằng câu chữ khác.

### Các chỗ phát hiện thêm khi tra lại
- **PB-18.** Kỳ Cuộc của ta dừng sau **một** lượt; iAuto đi tiếp tới khi NPC từ chối.
- **PB-19.** Ác Tặc thiếu ô chọn map trên GUI và thiếu Kính Hồ.
- **PB-20.** Còn chặn theo giờ ở `ShouldRunNow` và `Step`; phải bỏ theo ý Sandy.
- **PB-21.** Acc không phải đội trưởng trong iAuto đi theo đội trưởng (cách ≤ 4 ô) và chỉ đánh khi đã ở trong phó bản. Bên ta mọi acc đều tự đi.
- **PB-22.** Nhận định trước đây "phái mới thiếu điểm đi" không đúng với iAuto: tệp `[MAP]` của iAuto có đủ điểm cho 6 phái mới.

## 7. Bài thử trong game (sau khi có bản sửa nền)

| # | Làm | Đạt khi |
|---|---|---|
| 1 | Vào Kỳ Cuộc, chế độ Thường | Log ghi tên map và số map; toạ độ trong log khớp bản đồ game |
| 2 | Đứng cạnh quái trong từng phó bản | Trạng thái có `_DANH_TRAIN` |
| 3 | Boss Kỳ Cuộc chết | Sau 20 s tới Tế Thánh và ra được trong lần đầu |
| 4 | Ác Tặc: hết lượt rồi bấm lại | Auto dừng và bỏ tích, không bấm lặp |
| 5 | Ác Bá, để "Theo tin hệ thống" | Log ghi đúng phái trong tin |
| 6 | Bật Ác Tặc, vào phó bản Q bang/Sư Môn trúng số 48 | Ác Tặc không chen vào |
