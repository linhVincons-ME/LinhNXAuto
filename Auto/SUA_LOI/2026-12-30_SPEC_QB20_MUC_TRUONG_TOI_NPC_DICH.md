# SPEC QB-20: Q bang Mục trường (hộ tống 600009) xong thì tới thẳng NPC đích

Ngày 30/12/2026. Nền: `8e3a4d4` (`mod_q_bang.lua` giống hệt main `697125b`). Chỉ sửa Lua, không cần build Core/GUI.

## 1. Nguyên nhân (log 22-30/12)
- Q xong, `LeaveInstance` (nhánh `isHT`) tuần tra 5 điểm (64,64) (32,32) (96,32) (96,96) (32,96), 18 s mỗi điểm.
- (64,64) không vào được. (32,96) gần NPC đích nhất nhưng đường từ (96,96) phải vòng gần hết bản đồ, hết 18 s trước khi tới (suy ra từ nhịp log: vòng 52 s, lần nào cũng kẹt ở (64,40)).
- KEEP-01 bỏ mốc dừng 90 s nên chạy vòng mãi (ZzHàNhizZ 30/12 10:58-11:07).
- Nạp lại Auto / Ctrl+W giữa phó bản: `LeaveInstance` tạo `st.pb` không có `mapW`, `mapH`, hệ số về 1.00, nên 5 điểm chỉ còn trong góc (16..48) (log 11:07:46 `Ket tai (120,120)`, 11:08:03 `he so 1.00 -> 2.50`).
- NPC đích đổi tên theo Q, chỗ đứng có vẻ cố định: Ngô Ấn Nhi (20,103) ngày 17/12, Dương Oanh Oanh (21,103) ngày 30/12. Core chỉ liệt kê NPC game đang nạp nên đứng xa không thấy.
- iAuto có sẵn đường 17 điểm cho map này (`[MAP] 126`), kết thúc ở (21,94).

## 2. Phạm vi
Sửa `lua/modules/mod_q_bang.lua`; `.gitignore` (gốc repo); test mới `tests/lua/pb01/t_qb20.lua`, đăng ký trong `tests/run_tests.py`; `SUA_LOI/README.md` (1 dòng cuối bảng) và `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (1 mục cuối file). KHÔNG sửa file nào khác, không commit. Test cũ giữ nguyên, trừ đúng MỘT chỗ: `11b` trong `tests/lua/pb01/t_keep01_qb.lua`.

Lý do ngoại lệ `11b`: test này chạy ở map 128x128 và so đúng chữ `PB_HT_TIM_DICH`, là tên trạng thái của cách cũ. Giữ nguyên map 128 và 12 nhịp x 10 s, giữ ý "quá 90 s vẫn tìm NPC đích, không dừng"; đổi điều kiện thành: CẢ 12 nhịp đều bắt đầu bằng `QB_PhatTrien_PB_HT_`, không nhịp nào chứa `DUNG` hoặc `CHO_THU_LAI`. Không đổi gì khác trong file này. Trạng thái cũ `PB_HT_TIM_DICH` (map khác 128x128) được kiểm ở test 10 của `t_qb20.lua`, cũng quá 90 s.

Ràng buộc: Lua 5.0.1. Không `#` lấy độ dài (dùng `table.getn`), không toán tử `%` (dùng `math.mod`), không `gmatch`/`match`, không `...`, không gọi `s:method()` trên chuỗi, không dấu `\` trong chuỗi (dùng `string.char(92)`), không đặt biến tên `L`. Hàm mới gắn vào bảng `ModQBang` (không thêm `local function` cấp file: tránh giới hạn 200 local, 32 upvalue).
Chữ tiếng Việt so với chữ trong game phải qua `U().ToGame` / `U().GL` như code hiện có. Mọi trạng thái trả về không chứa `KET_` hay `DUNG`.

## 3. Việc phải làm
### 3.1 Hằng
`ModQBang.MUC_TRUONG = { q = 600009, w = 128, h = 128, dich = { x = 21, y = 103 }, duong = { 17 điểm } }`, 17 điểm đúng thứ tự:
(90,90) (88,85) (96,84) (109,52) (107,43) (108,21) (95,20) (76,21) (63,28) (50,29) (47,20) (32,25) (23,21) (20,31) (42,40) (42,72) (21,94).
Nhận Mục trường bằng hộ tống (`isHT` / `isPhatTrienHT` sẵn có) VÀ cỡ map 128x128. Không dùng số scene, không dùng tên map. Cỡ khác 128x128: giữ nguyên cách cũ (5 điểm).

### 3.2 Nạp lại giữa phó bản
- Tách khối đọc cỡ map + chọn/khoá hệ số ở đầu `InstanceFight` (từ `local w, h = -1, -1` tới dòng Log "phó bản - tên map / kích thước / hệ số") thành `ModQBang._DocMapPb(scene)` trả `w, h, scalePicked`. `InstanceFight` gọi hàm này, thứ tự và nội dung log, hành vi y như cũ.
- `LeaveInstance`, nhánh `isHT`: nếu `P.mapW`/`P.mapH` chưa có hoặc <= 4 thì gọi `_DocMapPb`. Đọc được (w > 4, h > 4, `scalePicked` đúng) thì đặt `P.mapW`, `P.mapH`, rồi đọc lại `GetPos` cho `P.x`, `P.y`. Chưa đọc được: `return "PB_HT_CHO_DOC_MAP"`, thử lại tối đa 1 lần mỗi giây, không ra lệnh chạy, không dùng cỡ mặc định 64. Các phó bản khác (không phải `isHT`) không đổi.

### 3.3 Q xong, chưa thấy NPC đích, map 128x128: `ModQBang._StepTimDichMT(P, scene, nowMs, px, py)`
Thay phần tuần tra 5 điểm trong nhánh `else` (chưa có `destNpc`). Phần tìm NPC, dọn quái quanh NPC, chạy tới và nói chuyện giữ nguyên và vẫn chạy TRƯỚC mỗi nhịp, nên thấy NPC trên đường là rẽ tới nói. Phần dọn quái sát mình (`mobNearMe`) giữ nguyên, nhưng đang đánh hoặc đang niệm lên/xuống ngựa thì đặt lại mốc kẹt.
1. Giai đoạn thẳng: danh sách đích = toạ độ đã nhớ (nếu có) rồi (21,103); hai điểm cách nhau <= 3 ô thì chỉ giữ điểm đầu. Đi tới trong 3 ô. KHÔNG giới hạn thời gian.
2. Kẹt thật: không rời quá 2 ô khỏi vị trí mốc trong 10 s là 1 lần; đủ 3 lần liên tiếp thì bỏ đích này. Rời quá 2 ô thì đặt mốc mới và đếm lại từ 0. Mỗi lần kẹt thứ 1, 2 gọi `GAutoAdapter.ResetStuck()` để ra lệnh lại. Bỏ qua mã `KET_*` / `STUCK` mà `MoveTo` trả về; không để chúng lọt ra trạng thái.
3. Tới nơi: đứng chờ 5 s, vẫn không thấy NPC thì sang đích kế; hết danh sách thì sang giai đoạn đường.
4. Giai đoạn đường: 17 điểm + (21,103) thành điểm 18. Vòng 1 bắt đầu từ điểm gần nhất trong 17 điểm, đi theo thứ tự tới điểm 18, chờ 5 s. Vòng 2 đi từ điểm 1. Tới trong 4 ô (điểm 18: 3 ô) thì sang điểm kế; kẹt thật như mục 2 thì bỏ sang điểm kế. Không giới hạn thời gian theo điểm.
5. Hết 2 vòng: log 1 dòng tên + toạ độ các NPC đang thấy, xoá trạng thái tìm trong `P` (lần sau tìm lại từ giai đoạn thẳng), `return ModQBang.ChoThuLai("KHONG_THAY_NPC_DICH ...", nowMs)`. Không `Stop`, không tắt Q bang.
Trạng thái: `PB_HT_TOI_DICH`, `PB_HT_CHO_DICH`, `PB_HT_DUONG_<i>`. Log 1 dòng khi đổi đích / đổi giai đoạn, kèm toạ độ đang đứng.

### 3.4 Tìm con thú (`_StepHoTong600009`, khi chưa thấy thú)
Map 128x128 dùng 17 điểm thay 5 điểm, bắt đầu từ điểm gần nhất; tới cuối thì đi ngược lại, về đầu thì đi xuôi (không nhảy từ điểm 17 về điểm 1). Điểm kẹt 2 lần (cách sẵn có) thì bỏ sang điểm kế theo chiều đang đi. Giới hạn mỗi điểm 40 s. Cỡ khác: như cũ.

### 3.5 Nhớ toạ độ NPC đích
- Khi thấy NPC đích: log 1 lần mỗi phó bản tên, toạ độ NPC, toạ độ mình. Dòng log "nói NPC đích" thêm toạ độ NPC.
- File `kl3d_npc_dich.txt` trong `KL3DUI.DumpDir` (cách ghép đường dẫn như `Q3PersistPath`, dùng chung mọi nhân vật), mỗi dòng `600009:128x128=21,103`. Chỉ ghi khi chưa có hoặc lệch > 3 ô; giữ nguyên các dòng khoá khác. Mọi đọc/ghi trong `pcall`; không có `io` hoặc file hỏng thì bỏ qua. Toạ độ đọc lên phải là số, trong (0, cỡ map), không thì bỏ.
- Chỉ đọc file 1 lần mỗi phó bản. Bản nhớ trong bộ nhớ: `ModQBang._npcDich`.
- `.gitignore` gốc: thêm `kl3d_npc_dich.txt`.

## 4. Test (`tests/lua/pb01/t_qb20.lua`, dùng mock/boot của pb01 như `t_keep01_qb.lua`, chỉ gọi `ModQBang.Step`)
1. Xong Q ở (96,96), map 128x128: đích chạy đầu tiên là (21,103); chạy 60 s (nhân vật có nhích) đích vẫn (21,103).
2. NPC đích xuất hiện giữa đường: rẽ tới và bấm nói chuyện đúng sid.
3. Nạp lại giữa phó bản (`ModQBang.Reset`, xoá hệ số đã học) với map 128x128: đích vẫn (21,103).
4. `GetSceneSize` trả -1: chờ, không ra lệnh chạy; đọc được rồi thì đi (21,103).
5. Không có NPC: sau (21,103) đi đủ 17 điểm đúng thứ tự, 2 vòng rồi `CHO_THU_LAI`, không có `QB_DUNG`; hết chờ thì tìm lại từ (21,103).
6. Đứng im hẳn: 3 lần 10 s mới bỏ đích; dưới 30 s chưa bỏ.
7. Nhớ toạ độ mới: NPC ở (40,60) thì ghi file; lần sau đích đầu là (40,60), không có thì tới (21,103).
8. File hỏng / toạ độ ngoài map: bỏ qua, đi (21,103).
9. Tìm thú: dùng 17 điểm, điểm kẹt sang điểm kế.
10. Không đổi: hộ tống ở map 64x64 vẫn 5 điểm cũ; phó bản không phải hộ tống không gọi đường mới.
Test 1, 3, 5, 7, 9 phải HỎNG trên mã cũ.

## 5. Sửa sau review lần 1 (THAY cho mục 3.3 điểm 2 và câu "đặt lại mốc kẹt" trong 3.3)
Lỗi trong spec: `MoveTo` tự đi vòng lệch 6 ô khi kẹt, và tự xuống/lên ngựa. Mỗi lần như vậy bộ đếm `ketN` về 0 (vì rời > 2 ô, hoặc vì đang niệm), nên điểm không tới được có thể không bao giờ bị bỏ.
Cách mới trong `_StepTimDichMT`:
- Hai mốc riêng. Mốc đứng yên (`mocX`, `mocY`, `mocAt`): rời > 2 ô, đang niệm ngựa (`castUntil`, hoặc `MoveTo` trả `LEN_NGUA` / `UNSTICK_XUONG_NGUA`), hoặc đang đánh quái thì chỉ đặt lại mốc này, KHÔNG đổi `ketN`.
- Đứng yên đủ 10 s: `ketN` tăng 1. Lần đầu (`ketN` thành 1) ghi vị trí kẹt `ketX`, `ketY`.
- `ketN` về 0 (xoá `ketX`, `ketY`) chỉ khi đã rời vị trí kẹt > 12 ô, hoặc đổi sang đích khác. Đủ 3 lần thì bỏ đích như cũ.
- Đánh quái ở nhánh `mobNearMe` của `LeaveInstance`: chỉ đặt lại mốc đứng yên, không đổi `ketN`.
- Vì lên ngựa đứng yên 4 s mỗi lần nên giữa hai lần niệm vẫn phải đếm được: khi đang niệm, dời `mocAt` thêm đúng khoảng thời gian đã niệm giữa 2 nhịp (không đặt lại bằng `nowMs`), tức là chỉ tạm ngưng đồng hồ.
Test thêm vào `t_qb20.lua`:
11. Kẹt mà cứ mỗi 6 s niệm ngựa 1,5 s (đặt `GAutoAdapter._ride.castUntil`), nhân vật không nhích: vẫn bỏ (21,103) trong 60 s.
12. Kẹt mà nhân vật dao động lệch 6 ô rồi về chỗ cũ (đứng yên 11 s giữa các lần): vẫn bỏ (21,103) sau 3 lần, trong 60 s.
13. Đang kẹt 2 lần thì rời đi 15 ô: `ketN` về 0, không bỏ đích oan.
Cập nhật số phép thử `t_qb20` trong `tests/run_tests.py` và mục QB-20 trong `THAY_DOI_VA_SUA_LOI.md`.

## 6. Sửa sau review lần 2
`MoveTo` coi là kẹt mỗi 4,5 s và từ lần thứ 2 (khoảng 9 s) tự đi vòng lệch 6 ô, tức trước mốc 10 s. Ngưỡng "rời > 2 ô" vì vậy đặt lại đồng hồ trước khi kịp đếm.
- Trong `_StepTimDichMT`: ngưỡng đặt lại mốc đứng yên đổi từ > 2 ô thành > 8 ô (đi bình thường qua 8 ô chỉ mất vài giây). Không đổi gì khác (10 s, 3 lần, 12 ô giữ nguyên).
- Test 14 trong `t_qb20.lua`: nhân vật kẹt, cứ đứng 9 s lại lệch 6 ô trong 1 s rồi về chỗ cũ, lặp lại: vẫn bỏ (21,103) trong 40 s. Test này phải hỏng với ngưỡng 2 ô.
- Cập nhật số phép thử và mục QB-20 trong `THAY_DOI_VA_SUA_LOI.md`.
