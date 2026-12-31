# SPEC QB-22: Q bang giữ đúng Q trong phó bản, hộ tống không bỏ thú, có lối thoát

Ngày 31/12/2026. Nền: `d293874`. Chỉ sửa Lua, không build Core/GUI.

## 1. Nguyên nhân (log máy công ty 31/12, ZzHàNhizZ)
- 09:35:44 Q Thương Nghiệp (600018, mua Trầm Hương) nghỉ 10 phút. 09:36:27 vào Mục trường (scene 117, 128x128, hệ số 2.5) để hộ tống Kê Mê Thất (Q Phát Triển 600009).
- 09:37:32 và 09:37:44 mất dấu thú khi đang đánh quái quanh (108,54); `Fight` được gọi trước việc bám thú. Tìm 8 phút không thấy.
- 09:45:45 Thương Nghiệp hết nghỉ. `StepInner` chọn chữ đầu tiên trong thứ tự có Q, không biết đang ở phó bản của Q nào, nên `InstanceFight` chạy theo Thương Nghiệp.
- 10:00:45 kẹt 15 phút, `LeaveInstance` không tìm được NPC rời. 10:01:45 xoá dấu kẹt của chính Thương Nghiệp rồi lại chọn nó: lặp mãi (10:16:46 lặp lại).
- `st.pb` tạo lại thì mất `htSkip`, nên 10:09 và 10:14 Auto nhắm đánh KimCầm (NPC đích).
- ZzTiểuLinhzZ 10:01:58: Q xong lúc 10:01:29 nhưng đồng hồ 15 phút không tính lại nên báo kẹt oan.
- 30/12 13:01 (log máy nhà, theo mô tả): Khuếch Trương vào phó bản mang số 154, trùng bảng `SPECIAL` của iAuto nên rẽ vào hàm `Special`, hệ số 1 thay vì 5, đứng im 10 phút.
- iAuto `Class106.method_11`: tìm đối tượng tên chứa "Mê Thất", cách >= 2 ô thì chạy tới rồi bấm lại liên tục; không thấy thì đánh quái gần và đi 17 điểm.
- Chưa có bằng chứng hủy Q có làm game đưa ra khỏi Mục trường hay không. Phần 2.5 phải chịu được cả hai khả năng.

## 2. Việc phải làm (`lua/modules/mod_q_bang.lua`)
Ràng buộc: Lua 5.0.1. Không `#` lấy độ dài, không toán tử `%`, không `gmatch`/`match`, không `...`, không `s:method()` trên chuỗi, không dấu `\` trong chuỗi, không biến tên `L`. Hàm mới gắn vào bảng `ModQBang` (không thêm `local function` cấp file). Chữ Việt so với chữ game phải qua `U().ToGame` / `U().GL`. Trạng thái mới không chứa `KET_`, `QB_DUNG`. Không gọi `Stop`.

### 2.1 Giữ Q của phó bản
- `st.pbQ = { scene, w, h, chuId, qId, at }`. Đặt khi `InInstance(scene)` và chưa có `st.pbQ` của đúng scene này, theo thứ tự:
  a. vừa từ map không phải phó bản vào (bước trước đứng ở map đó): chữ đang làm `st.curChuId`, nếu chữ đó có Q trong sổ;
  b. file nhớ (dưới đây), nếu hợp lệ;
  c. sổ có Q 600009 và map 128x128: `PhatTrien`;
  d. không xác định được: để trống và chọn chữ như cũ, bước sau thử lại.
  Hai phó bản liên tiếp khác scene thì xác định lại. Lưu ý `st.lastScene` bị cập nhật sớm trong bước, phải lấy giá trị cũ trước đó.
- File `kl3d_qb_pb_<tên an toàn>.txt` trong `KL3DUI.DumpDir`, cách làm như `Q3PersistPath` / `SaveQ3Persist` của `mod_q12_to_chau.lua`: các dòng `scene=`, `w=`, `h=`, `chu=`, `q=`, `savedAt=` (giây, `os.time`). Hợp lệ khi cùng scene, cùng cỡ map, tuổi 0..3600 s, chữ đó còn Q đúng id trong sổ. Ghi khi đặt `st.pbQ`; xoá nội dung (scene=-1) khi đã ra. Mọi thao tác file trong `pcall`. Thêm `kl3d_qb_pb_*.txt` vào `.gitignore` gốc.
- Chọn chữ (vòng chọn sau `ReadMissions`): đang trong phó bản, có `st.pbQ`, chữ đó còn tích (`C.Chu`) và còn Q trong sổ thì `chu` = chữ đó, bỏ qua nghỉ/kẹt/thiếu/hết lượt của mọi chữ. Vẫn chạy phần "Q bang thất bại" phía dưới như cũ.
- Có `st.pbQ` nhưng Q đó không còn trong sổ (đã hủy, game thu lại): KHÔNG làm Q của chữ khác trong phó bản. Chỉ rời: chờ game đưa ra 60 s (`PB_CHO_GAME_DUA_RA`), sau đó `LeaveInstance`; không ra được thì `ChoThuLai`. Ra khỏi phó bản thì làm chữ khác bình thường.
- `st.pbQ`, `st.ht` xoá khi `scene >= 0` và không còn `InInstance`. `ResetTam` giữ lại cả hai.

### 2.2 Không ra được phó bản
Nhánh `st.leaveStuck` khi `KHONG_RA_DUOC_PHO_BAN`: xoá dấu kẹt, `st.memoAt = nowMs`, `st.pb = nil` như cũ, và chữ kế tiếp phải là chữ của `st.pbQ` (nhờ 2.1). Không có `st.pbQ` thì như cũ.
Phó bản Mục trường (map 128x128 và `st.pbQ.qId == 600009`): không có NPC rời, nên MỌI lần cần rời khi Q chưa xong (`leaveStuck`, Q không còn trong sổ) dùng cổng ra ở 2.5, không dùng tìm NPC trong `LeaveInstance`. Q đã xong thì vẫn nói NPC đích như QB-20.

### 2.3 Bám thú kiểu iAuto (`_StepHoTong600009`)
Sandy chốt 31/12 10:23: làm theo iAuto (bám thú, chạy theo và bấm lại đều, 17 điểm).
Trạng thái hộ tống sống qua việc tạo lại `st.pb`: để ở `st.ht` (khoá scene + memo), gồm chỗ thấy cuối, mốc mất dấu, số lượt đường, giai đoạn thoát.
Khi thấy thú, theo đúng thứ tự:
1. Cập nhật chỗ thấy cuối, xoá mốc mất dấu và giai đoạn thoát. Log toạ độ + máu thú (máu lấy từ `ListMobs` theo sid, không có thì `?`) khi toạ độ đổi > 2 ô hoặc máu đổi, tối đa 1 dòng mỗi 5 s.
2. Cách thú > 2 ô: LUÔN chạy theo, kể cả đang có quái (`PB_HT_THEO_THU`); đã >= 2 s từ lần bấm trước thì bấm thú (`Player:TalkToNpc(sid)`), đóng hộp thoại như cũ.
3. Cách <= 2 ô và có quái cách thú <= 8 ô hoặc cách mình <= 5 ô: `Fight` quanh thú, `rad = 8`.
4. Cách <= 2 ô, không có quái: bấm thú mỗi 2 s (`PB_HT_BAM_THU`), giữa hai lần `PB_HT_CHO_THU`.
Log bấm thú: lần 1 và mỗi 10 lần.
Khi mất dấu: tới chỗ thấy cuối trước (trong 3 ô, tối đa 15 s hoặc kẹt 2 lần), sau đó 17 điểm như cũ bắt đầu từ điểm gần nhất; trên đường 17 điểm có quái cách mình <= 8 ô thì đánh (như iAuto), tối đa 20 s một chỗ. Trạng thái `PB_HT_TIM_THU`.

### 2.3b Tránh cổng ra
Cổng ra của Mục trường ở (80,117): bước vào là ra map và Q HỎNG (Sandy xác nhận 31/12). Điểm vào (69,113) chỉ cách khoảng 12 ô.
- `ModQBang.MUC_TRUONG.cong = { x = 80, y = 117 }`, `tranh = 5`, `vong = { x = 74, y = 101 }` (chỗ đã đứng được theo log).
- Trong Mục trường, khi KHÔNG phải đang thoát: mọi lệnh `MoveTo` của hộ tống (bám thú, chỗ thấy cuối, 17 điểm, `_StepTimDichMT`, đi tới NPC đích) đi qua 1 hàm `ModQBang._MoveMT(P, x, y, scene, nowMs, tol)`: đích cách cổng < 5 ô thì đẩy ra đúng 5 ô (cùng hướng từ cổng qua đích; trùng cổng thì hướng về (69,113)); đoạn thẳng từ chỗ đứng tới đích đi cách cổng < 5 ô thì đi `vong` trước. Đang đứng trong 5 ô quanh cổng thì đi ra xa cổng trước. Không được dao động: đã tới `vong` (trong 3 ô) hoặc đoạn thẳng đã an toàn thì đi tiếp tới đích. Trả về đúng giá trị của `MoveTo`.
- Thú đứng trong 5 ô quanh cổng: đứng chờ ở mép 5 ô, vẫn bấm thú, không coi là mất dấu, không báo kẹt.
- `Fight` lấy tâm trong 5 ô quanh cổng thì dùng tâm đã đẩy ra.

### 2.4 Không đánh thú và NPC đích
- Mỗi lần đọc sổ: có Q 600009 / `HO_TONG` thì `st.htTen = { thú, đích }` từ `_ParseHoTongMemo`; không có thì nil. Không phụ thuộc `st.pb`.
- `BuildMobSkipSet`: bỏ qua mọi tên khớp thú hoặc đích, so sau khi bỏ dấu cách (`ModQBang._NoSpace`, khớp chứa). Mọi nơi đang dùng `skip[n.name]` phải có tác dụng (được dùng metatable `__index`). Tên rỗng không được khớp mọi thứ.

### 2.5 Lối thoát khi mất thú
Dữ kiện: nói với KimCầm (21,103) khi Q chưa xong chỉ ra câu "Kê Mê Thất của ta không thấy nữa, hu hu hu, các hạ có thể giúp ta tìm nó về không?", không có dòng chọn. Chạy tới (80,117) thì ra khỏi map và Q thành HỎNG (`m.fail`).
Vào giai đoạn thoát (map 128x128) khi, tính từ lúc mất dấu: đủ 2 lượt đường (1 lượt = tới một đầu của 17 điểm), hoặc 6 phút, hoặc đang mở hộp thoại có cả "không thấy nữa" và "tìm nó về" (so qua `U().GL` / `ToGame`, đọc từ `Options()`; đóng hộp). Không chủ động chạy tới NPC đích để hỏi.
1. `PB_HT_THOAT_CONG`: tắt đánh, `MoveTo` tới (80,117) với sai số <= 1. Log 1 dòng lúc bắt đầu, kèm lý do và chỗ đứng.
2. Đã tới trong 1 ô (hoặc đứng yên sát cổng <= 3 ô 5 s) mà 5 s chưa đổi map: lùi về điểm cách cổng 6 ô theo hướng (69,113), tới nơi rồi bước lại. Mỗi lần bước vào là 1 lần thử; đường tới cổng quá 90 s cũng tính 1 lần. Log từng lần.
3. Đủ 3 lần vẫn trong map: hủy ĐÚNG Q hộ tống (`Abandon({ m }, ...)`, đúng id 600009), `LogLoi` 1 dòng; log ở mốc 5, 15, 30, 60 s: Q còn trong sổ không, còn trong map không. Không hủy quá 1 lần mỗi 5 s, tối đa 3 lần. Sau đó còn trong map thì cứ 60 s thử lại cổng 1 lượt 3 lần, giữa các lượt dùng `ChoThuLai`; không tuần tra, không làm Q của chữ khác trong phó bản.
4. Ra ngoài và Q hỏng: luật có sẵn "Q hỏng - hủy rồi làm Q bang tiếp" lo việc hủy. Bỏ thêm nghỉ riêng: `DangChoHuy` có sẵn đã chờ. Kiểm `st.pbQ`, `st.ht`, file nhớ đã xoá. Khi còn trong phó bản mà Q đang giữ báo hỏng (`m.fail`) thì cũng ra bằng cổng (`PB_HT_THOAT_CONG`), không hủy trước.
Thấy lại thú trước khi ra: bỏ giai đoạn thoát, bám thú. Q thành đã xong: bỏ giai đoạn thoát, làm như QB-20.
Map hộ tống cỡ khác 128x128: sau 6 phút dùng `LeaveInstance(nowMs, nil, true)`, không ra được mới hủy như mục 3.

### 2.6 Đồng hồ kẹt
Cùng memo mà Q chuyển từ chưa xong sang xong: `st.memoAt = nowMs`.

### 2.7 QB-21 (làm lại ở đây)
a. Số map phó bản do máy chủ cấp động. Mọi chữ khác `QuocPhong` không dùng `SPECIAL` nữa mà vào `InstanceFight`. Phần `Special` có mà `InstanceFight` chưa có: Phát Triển không phải hộ tống, 5 s liền không có quái trong 15 ô thì nói với NPC gần nhất trong 20 ô (lấy từ `ListNpcs`, bỏ pet, mỗi sid cách >= 30 s), bấm hết các dòng rồi đóng. Đệ tử Khuếch Trương: `InstanceFight` đã có, kiểm lại và ghi chú. `QuocPhong` giữ đường cũ nhưng mỗi lần vào phó bản gọi `_DocMapPb(scene)` 1 lần trước khi tính toạ độ.
b. Canh đứng yên trong phó bản, quanh lệnh gọi `InstanceFight`: 90 s liền không nhích quá 2 ô, không quái nào (trong danh sách đang thấy) giảm máu, không hộp thoại, không niệm ngựa, trạng thái không phải chờ có chủ ý (`PB_CHO_GAME_DUA_RA`, `PB_HT_CHO_CHUYEN_CANH`, `PB_CHO_ROI`, `PB_HOTONG_CHO`, `PB_HT_CHO_DICH`): `st.pb = nil`, `ResetPbFightState()`, `GAutoAdapter.QuenKet()`, log 1 dòng (lần sau vào `InstanceFight` tự đọc lại hệ số). Giữ `st.pbQ`, `st.ht`. Nhích quá 2 ô hoặc quái mất máu thì đếm lại từ 0. Lần thứ 3 liên tiếp: `LogLoi("QB_PB_DUNG_YEN", ...)` kèm số quái, máu thấp nhất, toạ độ, Core, hệ số; rồi `st.leaveStuck = chu.id`; không ra được thì `ChoThuLai`. Bộ đếm để ở `st`, không ở `st.pb`.

## 3. Test
`tests/lua/pb01/t_qb22.lua` (mẫu: `t_qb20.lua`), đăng ký trong `tests/run_tests.py`. Mỗi mục 2.1-2.7 ít nhất 2 phép thử, gồm:
- dựng lại chuỗi 09:36-10:01: thứ tự CongTrinh, KhuyechTruong, ThuongNghiep, PhatTrien; Thương Nghiệp đang nghỉ 10 phút; vào map 117 "Mục trường" 128x128; hết nghỉ mà trạng thái vẫn phải là `QB_PhatTrien_*`;
- nạp lại Lua (`QB.Reset()`) giữa phó bản: khôi phục từ file; không có file thì đoán 600009;
- không ra được phó bản thì quay lại Phát Triển;
- thú chạy xa trong khi có quái: đuổi theo thú, không đứng đánh; mất dấu thì tới chỗ thấy cuối trước;
- `st.pb` tạo lại vẫn không bấm thú/NPC đích như quái; tên dính chữ "KimCầm" / "Kim Cầm";
- mất thú 2 lượt đường / 6 phút / hộp thoại KimCầm: chạy tới (80,117), giả lập đổi map + Q 600009 hỏng, rồi hủy đúng 600009 (600018 còn nguyên) và làm chữ khác; không `QB_DUNG`;
- cổng thử 3 lần không ra mới hủy trong phó bản; sau hủy vẫn trong map thì không làm Thương Nghiệp, không tuần tra;
- hộ tống bình thường từ (69,113) đi hết 17 điểm, đi thẳng tới (21,103) từ (100,114), bám thú đi sát cổng: mọi vị trí đi qua cách (80,117) >= 5 ô;
- kẹt 15 phút trong Mục trường: ra bằng cổng;
- Q thành xong thì đồng hồ 15 phút tính lại;
- Khuếch Trương ở map 154 vào `InstanceFight`, hệ số đúng 5;
- đứng yên 90 s x 3.
Không sửa test cũ; test cũ mâu thuẫn với spec thì DỪNG và ghi câu hỏi.

## 4. Tài liệu
1 dòng cuối bảng `SUA_LOI/README.md`, 1 mục cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` ("Chưa thử trong game").
