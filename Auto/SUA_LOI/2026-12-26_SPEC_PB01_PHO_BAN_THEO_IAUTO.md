# SPEC PB-01: Kỳ Cuộc, Ác Tặc, Ác Bá chạy đúng iAuto, không xét giờ

- Ngày: 26/12/2026. Trạng thái: **bản đặc tả, chưa giao agy, chưa có code**.
- Changelog: mở mục mới, sửa 46z, 47a, 47b, 47e. Phân tích và số dòng iAuto: `2026-12-26_PHANTICH_PHO_BAN_KY_CUOC_AC_TAC_AC_BA.md` (mục 4 và 6).
- Sandy chốt 26/12 15:02: mọi thứ theo iAuto; không quan tâm giờ, tích vào là chạy với map đã chọn.
- Lua 5.0.1: không dùng `#`, `%`, `gmatch`, `s:method()`.

## Phần A. Nền chung (làm trước)

**A1. Nhận phó bản không dựa vào số map cố định.** Thêm `KLQuest.InstCheck(st, kind)`:
- Ghi `st.outScene` (map ngoài) ngay trước khi bấm NPC.
- Coi là đã vào khi: vừa bấm dòng vào trong 15 s, **và** scene đổi khác `st.outScene`, **và** tên map hiện tại khác tên map ngoài hoặc scene không thuộc `KLMapGraph.Known`.
- Lưu `st.instScene`, `st.instName`; mọi `MoveTo`, `WanderFight` dùng `st.instScene`, không dùng 44/48/139-147.
- Auto bật khi đã đứng sẵn bên trong (chưa có `st.outScene`): Kỳ Cuộc nhận tên "Trân Long Kỳ Cuộc"; Ác Tặc nhận tên theo số 48 (`GetCurrentSceneNameById(48)`); Ác Bá nhận tên phái khi scene **không** phải map phái thật. Chỉ trùng số mà khác tên thì **không** nhận.
- `ShouldRunNow` dùng cùng hàm này.

**A2. Toạ độ bản thân.** Trong phó bản đã nhận ở A1, `KL3DUI.GetPos()` dùng `KL3D_SelfPos` của Core. Core trả rỗng thì dùng hệ số `320 / bề rộng` lấy từ `GetSceneSize`. Không để tự học hệ số ở các map này. `MoveTo` phải dùng cùng hệ toạ độ.

**A3. Log chẩn đoán**, một lần mỗi lượt vào: số map, tên map, kích thước, toạ độ Core và toạ độ cũ, tên các quái kèm danh hiệu nếu đọc được. Ghi nguyên văn mọi câu trả lời của NPC.

## Phần B. Bỏ giờ, chọn map, ưu tiên

**B1.** Bỏ điều kiện giờ của Ác Tặc và Ác Bá trong `ShouldRunNow` và `Step`. Bỏ trạng thái `ATAB_*_CHO_GIO`. Có thể giữ giờ trong tooltip.

**B2.** GUI thêm ô chọn map Ác Tặc cạnh `_cboxAcTac`, lưu theo nhân vật: `Ngẫu nhiên` (0, bốc trong 3/4/6/7/8), `Vô Lượng Sơn` 6, `Kính Hồ` 5, `Kiếm Các` 7, `Thái Hồ` 4, `Tung Sơn` 3, `Đôn Hoàng` 8. Truyền vào `C.AtMap`. Đổi lựa chọn thì xoá `st.atMap`.

**B3.** Ô phái Ác Bá thêm: Mộ Dung 435, Đường Môn 521, Quỷ Cốc 197, Đào Hoa Đảo 720, Vạn Kiếm Cốc (Tuyệt Tình) 318, Ác Nhân Cốc 437.

**B4.** Phó bản đang tích thì chạy trước các việc đơn, kể cả Q bang và Thương nhân, vì Sandy tự tích khi muốn đi. Thứ tự: Ác Tặc, Ác Bá, Kỳ Cuộc, Túc Cầu. NPC từ chối thì bỏ tích và việc cũ chạy tiếp.
- Ngoại lệ an toàn, iAuto không có: đang ở trong phó bản của việc khác, hoặc đang áp tải/hộ tống, thì đợi xong mới đi.

## Phần C. Từng phó bản

**C1. Dừng khi NPC từ chối** (cả bốn phó bản). Câu trả lời chứa `FBJR_091019_13` (Kỳ Cuộc, Túc Cầu), `FBJR_091019_12` (Ác Bá), `FZXX_170414_2` (Ác Tặc) thì trả `KC_DUNG_HET_LUOT` / `TC_DUNG_HET_LUOT` / `ATAB_DUNG_AT_HET_LUOT` / `ATAB_DUNG_AB_HET_LUOT`; GUI bỏ đúng ô đó.
- `MainForm.cs:5798-5799` thêm nhánh `ATAB_DUNG_AT`, `ATAB_DUNG_AB`.
- Dự phòng, vì Kiếm Long có thể dùng câu khác: bấm 5 lần liền ở các NPC khác nhau mà không vào thì dừng, ghi nguyên văn câu trả lời.

**C2. Kỳ Cuộc.** Sau khi ra ngoài **không** dừng: xoá state và quay lại NPC đi lượt nữa. Boss chỉ nhận "Viễn Cổ Kỳ Hồn" với máu = 0; bỏ các từ dự phòng và bỏ luật "khuất trong 15 ô là chết". Sau 20 s tới Tế Thánh, **mở bảng rồi** bấm 44000/0.

**C3. Ác Tặc.** Boss chết = quái có danh hiệu, máu = 0; sau đó chờ 12 s rồi lên ngựa và đứng yên. Nếu Core chưa đọc được danh hiệu thì thêm vào `KL3D_ListMobs`. Không thấy quái 40 s thì xoá cờ boss, đi điểm tiếp.

**C4. Ác Bá.** Boss chết = tên "Ác Bá", máu = 0; chờ 15 s rồi như C3. Đánh xong quái thường vẫn đi điểm theo iAuto.

**C5.** Ác Tặc và Ác Bá: có quái gần thì xuống ngựa trước khi đánh, như `WanderFight`.

**C6. Tin Ác Bá.** Đọc khung chat: câu có "giang hồ" và tên phái. Giữ danh sách tin, không chỉ tin cuối. Cách bắt chat trong Kiếm Long cần dò; chưa có thì dùng phái chọn trên GUI, rồi tới phái của nhân vật.

## Phần D. Tổ đội (làm sau khi A-C chạy được)

- `Player:IsTeamLeader()` = 1 hoặc không có đội: chạy quy trình như trên.
- Có đội và không phải đội trưởng: **không** tự đi NPC. Ngoài phó bản thì đi theo đội trưởng, cách ≤ 4 ô. Trong phó bản thì đánh quái trong 18-20 ô, hết quái thì về gần đội trưởng.
- Đội trưởng chỉ bấm NPC khi các acc cùng đội đang mở trong Auto đã đứng cạnh.
- Ác Bá: phái đích khác phái đội trưởng mà trong đội có acc đúng phái thì chuyển đội trưởng bằng `Player:AppointLeader(i)`. Không có acc đúng phái thì iAuto đứng yên. Đề xuất: vẫn thử một lần, bị từ chối thì dừng và ghi log.
- Các hàm đội này iAuto dùng trên TLBB; kiểm tra có tồn tại trong Kiếm Long trước khi gọi.

## Bảng điểm bổ sung (lấy từ `[MAP]` của iAuto)

Ngoài phó bản, thêm vào `ModAcTacAcBa.PTS`:

```lua
    [5] = { {241,47}, {198,51}, {85,39}, {68,105}, {157,93}, {79,128}, {124,180}, {120,207}, {51,205}, {63,273}, {119,272}, {210,239}, {257,255}, {274,221}, {231,203}, {226,144}, {189,168}, {283,152}, {264,95}, {228,71}, {281,73} }, -- Kính Hồ
    [435] = { {70,157}, {68,117}, {92,107}, {54,58}, {115,44}, {157,90}, {142,146} }, -- Mộ Dung, iAuto 284
    [521] = { {169,138}, {126,68}, {91,84}, {75,41}, {102,27}, {34,76}, {51,141}, {89,162} }, -- Đường Môn, iAuto 615
    [197] = { {100,65}, {96,61}, {110,78}, {37,69}, {42,38} }, -- Quỷ Cốc, iAuto 678
    [720] = { {137,65}, {192,72}, {188,55}, {231,140}, {274,164}, {236,234}, {195,197}, {170,199}, {155,169}, {125,174}, {125,258}, {111,246}, {85,177}, {43,110}, {110,128}, {143,139}, {118,105}, {103,77}, {147,68} }, -- Đào Hoa Đảo, iAuto 731
    [318] = { {181,337}, {192,312}, {218,319}, {250,310}, {256,263}, {255,239}, {256,189}, {256,166}, {284,354} }, -- Tuyệt Tình / Vạn Kiếm Cốc, iAuto 824
    [437] = { {133,113}, {144,72}, {178,123}, {59,83}, {40,157} }, -- Ác Nhân Cốc, iAuto 987
```

Trong phó bản Ác Bá, bảng mới `PTS_INST_AB`, khoá là số map phái bên ngoài:

```lua
    [435] = { {142,136}, {152,69}, {165,50}, {131,37}, {115,45}, {58,28}, {53,61}, {75,111}, {79,135}, {64,138}, {34,163} }, -- Mộ Dung, iAuto 288
    [521] = { {167,117}, {127,64}, {96,67}, {99,68}, {31,74}, {73,35}, {73,32}, {74,40}, {75,49}, {71,41} }, -- Đường Môn, iAuto 618
    [197] = { {136,147}, {79,142}, {86,100}, {108,120}, {38,135}, {39,89}, {42,74}, {108,68}, {113,80}, {153,81}, {147,115}, {144,143}, {96,61} }, -- Quỷ Cốc, iAuto 681
    [720] = { {215,180}, {204,179}, {175,165}, {162,164}, {160,149}, {127,112}, {123,112}, {118,96}, {162,75}, {160,56} }, -- Đào Hoa Đảo, iAuto 742
    [318] = { {181,340}, {192,312}, {218,319}, {239,317}, {253,313}, {255,269}, {265,258}, {256,239}, {255,180}, {256,166} }, -- Tuyệt Tình / Vạn Kiếm Cốc, iAuto 829
    [437] = { {44,199}, {30,192}, {42,152}, {47,109}, {47,64}, {77,92}, {113,111}, {128,113}, {109,55}, {84,48}, {84,38} }, -- Ác Nhân Cốc, iAuto 1001
```

9 phái cũ: chuyển `PTS[139..147]` sang `PTS_INST_AB[9..17]`, giữ nguyên điểm. Toạ độ 9 phái cũ đã đối chiếu với GAuto; **6 phái mới chưa đối chiếu với Kiếm Long**, điểm nào không đi tới được thì bỏ qua sang điểm sau.

## Nghiệm thu

1. Kiểm cú pháp Lua 5.0 mọi file đã sửa; GUI build sạch.
2. Ngoài giờ, tích Ác Tặc với map Kính Hồ: nhân vật đi ngay tới Kính Hồ.
3. Trúng số map 48 nhưng tên khác (phó bản Q bang): Ác Tặc không chen vào.
4. Trong từng phó bản: toạ độ trong log khớp bản đồ game, đứng cạnh quái thì có trạng thái `_DANH_TRAIN`.
5. Kỳ Cuộc: xong một lượt thì quay lại NPC; bị từ chối thì bỏ tích.
6. Ác Tặc, Ác Bá: bị từ chối thì bỏ đúng ô của mình, ô còn lại vẫn chạy.
