# TT-01: Trồng trọt gieo thẳng qua Core, bỏ các bước bấm Người Rơm

- Ngày: 29/12/2026. Sandy yêu cầu: gieo trực tiếp qua DLL, khỏi bấm từng bước ở NPC.
- agy sửa code. Claude viết đặc tả và duyệt. Không commit, không push khi Sandy chưa yêu cầu.
- File sửa: `lua/modules/mod_ky_nang_song.lua`, test. **Không sửa Core, không sửa GUI.**
- Số dòng dưới đây lấy từ bản trên máy D: lúc 11:00 ngày 29/12. Tìm theo tên hàm nếu lệch.

## 1. Mục tiêu và giới hạn

| | Hiện tại | Sau khi sửa |
|---|---|---|
| Lần gieo đầu ở mỗi Người Rơm | Mở hộp, chọn Sớm/Muộn, chọn cây | Giữ nguyên, Auto học mã dòng cây |
| Các lần sau | Lặp lại 3 bước trên | Gửi 1 lệnh gieo, đọc câu trả lời, đóng hộp |
| Khi lệnh thẳng không chạy | | Tự về cách bấm cũ |

- **Hộp trả lời vẫn hiện:** server trả câu "Các hạ bắt đầu trồng trọt" bằng hộp thoại, Auto đọc rồi đóng như hiện nay. Chỉ bớt hộp chọn Sớm/Muộn và hộp chọn cây.
- **Tốc độ:** từ thu xong đến gieo lại hiện khoảng 3 giây trong vụ 332 giây, nên chỉ bớt được vài giây mỗi vụ.
- **Không làm:** gieo từ xa, gieo khi chưa đủ giờ, đổi cách thu hoạch.

## 2. Căn cứ

| Điều | Mức chắc chắn | Nguồn |
|---|---|---|
| Core có `KL3D_EventRequest(npcCid, scriptId, exIndex, eventType)` | Đã đọc code | `dllmain.cpp` 1135-1243, bọc `KL3DUI.EventRequest` |
| Server có trả lời gói này | Có log Sư Môn 21, 24, 25/12, nhưng lúc đó hộp thoại **đang mở** | `mod_su_mon.lua` 532-567 |
| Lệnh gieo nhận thẳng số cây, không kiểm đã qua menu 254/255 | Chỉ đọc script server tham khảo | `osuzhou_zhongzhipai1.lua`, `ezhongzhi_xuanzezhiwu.lua` |
| Game thật dùng cùng script 714093, 714021 và 713550 | Đã thấy trong log | `Auto_2026-12-25.log`, `Auto_2026-12-26.log` |
| Gửi được khi hộp thoại **chưa mở** | **Chưa biết**, phải thử trong game | |
| `eventType` đúng cho dòng gieo | **Chưa biết**, xem bước 0 | Số 1 từng gây thoại lỗi ở phó bản phái 221901, 225901 |

## 3. Bước 0: xác định `eventType` (làm trước khi code)

Đọc `KL3DClient.exe` ở hai chỗ game tự dựng gói `CGEventRequest` (ghi chú cũ: 0x454915 và 0x41122c; bản client mới đã dời địa chỉ, tìm bằng RTTI `.?AVCGEventRequest@Packets@@`). Xem `QuestFrameOptionClicked(dòng, script, lựa chọn)` ghi gì vào `+0x0C` (`eventType`) và `+0x14` (`exIndex`).

- Ghi kết quả vào báo cáo: giá trị cố định, hay lấy từ dòng hội thoại (dòng gieo có loại 6).
- Đặt vào hằng `TT_EVT_TYPE`, luôn truyền đủ 4 tham số khi gọi.
- Nếu `+0x14` không phải là "lựa chọn", hoặc không xác định được: **dừng và báo lại**, không đoán.

## 4. Yêu cầu

### 4.1. Học mã dòng cây
- Bảng `ModKyNangSong.GieoMem = ModKyNangSong.GieoMem or {}`.
- Khoá: `map|x|y|tên cây|som` hoặc `|muon`, với x, y là toạ độ thật của Người Rơm làm tròn xuống.
- Trong `ChoosePlantOption`, khi bấm dòng cây (`byName` hoặc `byOpt`, kể cả nhánh `return` sớm), trả thêm `{ script, opt }` của đúng dòng đã bấm. Chỉ nhận khi `kind == "id"`, script trong 714000-714999, opt từ 1 đến 48.
- Chỉ ghi vào `GieoMem` sau khi `tt.verify` đọc được câu "bắt đầu trồng".
- **Không** suy script từ bản đồ và không ghi cứng: trong script tham khảo, các Người Rơm khác nhau có thể mang script khác nhau.

### 4.2. Gửi lệnh gieo thẳng
Đặt trong `StepTrongTrot`, sau đoạn `tt.pauseUntil`, trước `OpenNpcDialog`. Chỉ gửi khi đủ các điều kiện:
1. `obj` có thật, `obj.sid >= 0`, nhân vật cách không quá 2,5 ô (điều kiện sẵn có).
2. `DialogCount() == 0` và bảng Vật phẩm đang đóng.
3. Có mục `GieoMem` cho đúng khoá và mục đó chưa bị tắt (`off`).
4. Không có `tt.verify`, `tt.direct`, `tt.directLo` đang chờ.
5. `CropsAt` không thấy cây nào quanh Người Rơm. Không đọc được thì đi cách cũ.

Gọi `KL3DUI.EventRequest(obj.sid, m.script, m.opt, TT_EVT_TYPE)`.
- Thành công: `tt.direct = { at, slot, key, sid, hl }` với `hl` là hoạt lực trước khi gửi. Trả `"TT_GIEO_THANG_" .. slot, false`. **Chưa** tăng `tt.count`, **chưa** đổi ô sang GROWING.
- Không thành công (`NO_CORE`, `OFF`, `NOTFOUND`...): đặt `off = true` cho khoá, log lý do 1 lần, đi tiếp cách cũ ngay trong nhịp đó.
- Mỗi lần gieo chỉ gửi **một** gói. Không gửi lặp.

### 4.3. Đọc câu trả lời
Đặt ngay sau đoạn xử lý `tt.verify`. Khi còn `tt.direct`, không làm việc nào khác của Trồng trọt. Xét **đúng thứ tự** này (so chữ bằng `GL`, thêm cả bản có dấu và không dấu vào từ khoá):

| Thứ tự | Câu trả lời | Xử lý |
|---|---|---|
| 1 | "trồng trọt liên tục" | Chưa đủ giờ: đóng hộp, chờ theo mục 4.4 |
| 2 | "đã được trồng", "một lúc nữa" | Ô bận: đi đúng nhánh `BUSY` hiện có |
| 3 | "bắt đầu trồng" | Thành công: ghi nhận như nhánh `clicked and planted`, `plantedAt` = `tt.direct.at` |
| 4 | "Got Error" | `off = true`, đóng hộp, về cách cũ |
| 5 | Khớp `KEY_OUT` | `StopTrongTrot` như hiện nay |
| 6 | Câu khác, hoặc hộp có dòng bấm được | Log nguyên câu, đóng hộp, cộng 1 lỗi cho khoá, về cách cũ |
| 7 | Quá 3 giây không có hộp | Cộng 1 lỗi, đặt `tt.directLo = { slot, at }`, về cách cũ |

- Khoá có 2 lỗi thì `off = true` cho tới khi bấm Reset Trồng trọt hoặc mở lại game. Gieo thẳng thành công thì xoá đếm lỗi.
- Đồng hồ lùi (`nowMs < tt.direct.at`): đặt lại `at = nowMs`.
- Nhánh `BUSY` và nhánh ghi nhận "đã gieo" phải tách thành hàm cục bộ dùng chung cho cả hai cách. Không chép đôi.
- Log thành công: `Trong trot: gieo thang <cây> tai NPC <n> (lan <k>, hoat luc <trước> -> <sau>)`.

### 4.4. Chống gieo hai lần và chống dừng nhầm
Hiện câu "**Không thể** trồng trọt liên tục, khoảng N phút..." khớp từ khoá "không thể" của `KEY_OUT`, nên Auto sẽ dừng hẳn Trồng trọt. Sửa cho **cả hai cách** gieo, xét câu này trước `KEY_OUT`:
- Đang có `tt.directLo` cùng ô, chưa quá 60 giây: lệnh thẳng trước đó đã ăn. Đặt ô GROWING với `plantedAt = tt.directLo.at`, xoá `directLo`. Câu "đã được trồng" trong trường hợp này xử lý giống vậy.
- Không có `directLo`: đọc số N trong câu, đặt `tt.choLuot = { from = nowMs, ms = (N + 1) phút }`, tối thiểu 30 giây, tối đa 75 phút, không đọc được N thì 60 giây. Trong lúc chờ trả `"TT_CHO_LUOT_<giây>s", true` để Khai khoáng vẫn chạy.
- Nếu lượt đó đã bị đếm (`tt.count`) thì trả lại, giống nhánh `KEY_OUT` hiện nay.
- `directLo` tự xoá sau 60 giây hoặc khi đã dùng.

### 4.5. Sửa kèm: cây không có trong danh sách của Người Rơm
Lỗi có sẵn, thấy trong log:
- 25/12 17:18:50, Người Rơm 714021: chọn Vân Miên, danh sách không có Vân Miên, Auto vẫn ghi "da gieo", server trả `x713550_OnDefaultEvent Got Error`.
- 26/12 14:14:18, Người Rơm 714093: chọn Cao lương, cũng không có trong danh sách, cùng lỗi.

Nguyên nhân theo code: không thấy cây thì `byPlantVerb` nhận cả dòng chữ "Xin chọn loại vật **trồng**" (loại `text`, script -1, lựa chọn -1) rồi bấm vào đó. Nếu bỏ riêng nhánh này, nhánh dự phòng `idOpts` lại có thể bấm nhầm cây khác.

Sửa trong `ChoosePlantOption`:
- `byPlantVerb` chỉ nhận `kind == "id"` và `farmScript`.
- Hộp là danh sách cây (có dòng `id` script 714xxx với opt 1-48, không có dòng 254/255) mà `byName` và `byOpt` đều trống: không bấm gì, trả mã `"KHONG_CO_CAY"` kèm tên các cây đang có.
- `StepTrongTrot` nhận mã này: đóng hộp, `StopTrongTrot(tt, "Nguoi Rom o day khong trong duoc <cây>. Dang co: ...")`. Không tăng `tt.count`.

### 4.6. Dọn trạng thái
- `ResetTrongTrot`: xoá `tt.direct`, `tt.directLo`, `tt.choLuot` và toàn bộ `GieoMem`.
- `ResetTrongTrotTam`: xoá 3 biến tạm, giữ `GieoMem`.
- Đổi cây hoặc Sớm/Muộn: khoá khác nên tự học lại, không cần xử lý thêm.

## 5. Ràng buộc
- Lua 5.0.1 theo `CLAUDE.md`: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, biến `L[`, dấu gạch chéo ngược.
- Không gửi byte thô. Chỉ dùng `KL3DUI.EventRequest`.
- Không đổi thu hoạch, chọn Người Rơm, cách di chuyển, Khai khoáng, Hái dược.
- Không đổi giá trị mặc định `eventType` trong Core vì Sư Môn đang dùng.

## 6. Testcase (giả lập)
Thêm `tests/lua/unit/t_trong_trot.lua` và đăng ký trong `tests/run_tests.py`. Chạy qua `ModKyNangSong.Step`, không gọi hàm nội bộ.

| Mã | Tình huống | Kết quả đúng |
|---|---|---|
| TT01-01 | Lần đầu, `GieoMem` trống | Đi cách cũ, không gửi `EventRequest`; sau "bắt đầu trồng" thì có mục nhớ |
| TT01-02 | Lần hai cùng Người Rơm | Đúng 1 `EventRequest` với đúng sid, script, opt, `eventType`; 0 lần `TalkToNpc` |
| TT01-03 | Trả lời "bắt đầu trồng" | Ô GROWING, `count` tăng 1, hộp đã đóng |
| TT01-04 | Không có hộp trong 3 giây | Không gửi lại gói; về cách cũ |
| TT01-05 | Sau 04, cách cũ nhận "liên tục" | Ô GROWING, `plantedAt` là lúc gửi thẳng, không dừng |
| TT01-06 | "liên tục, khoảng 3 phút", không có `directLo` | Chờ 4 phút, không dừng; Khai khoáng vẫn được gọi |
| TT01-07 | "đã được trồng" | Vào nhánh bận, không tăng `count` |
| TT01-08 | "Got Error" | Khoá bị tắt, lần sau đi cách cũ |
| TT01-09 | Core trả `OFF` hoặc thiếu hàm | Đi cách cũ, không lỗi Lua, log 1 lần |
| TT01-10 | 2 lỗi liên tiếp | Khoá bị tắt; Reset Trồng trọt thì học lại |
| TT01-11 | Hai Người Rơm khác script | Mỗi NPC gửi đúng script của mình |
| TT01-12 | Chọn Cao lương, danh sách như log 26/12 | Không bấm dòng nào, `count` không đổi, dừng và log tên cây đang có |
| TT01-13 | Hộp thoại khác đang mở, hoặc cách xa hơn 2,5 ô | Không gửi lệnh thẳng |
| TT01-14 | Câu "hết hoạt lực" | Vẫn dừng như hiện nay |

Chạy test mới và các bộ `mod_ky_nang_song` khi đang sửa. Chạy toàn bộ test một lần trước khi bàn giao.

## 7. Thử trong game (Sandy)
Dùng 1 nhân vật, vụ Sớm, cây có trong danh sách của Người Rơm:
1. Bật Trồng trọt, để chạy ít nhất 4 vụ. Hai vụ đầu (mỗi Người Rơm một vụ) vẫn bấm như cũ.
2. Từ vụ thứ ba phải có log `gieo thang`, hoạt lực giảm, và khoảng 5 phút sau có log `chin 4 cay`.
3. Gửi log nếu thấy `Got Error`, "về cách cũ" hoặc Trồng trọt tự dừng.

**Đạt** khi có ít nhất 2 vụ gieo thẳng ra đủ 4 cây và không vụ nào bị gieo hai lần. Nếu server không nhận lệnh khi hộp chưa mở, Auto phải tự về cách cũ. Khi đó giữ mục 4.4 và 4.5, rồi báo lại để quyết định có bỏ phần gieo thẳng không.

## 8. Bàn giao
- Kết quả bước 0, danh sách hàm đã sửa, kết quả test.
- Thêm mục TT-01 vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, ghi rõ "chưa thử trong game".
- Thêm dòng này vào `SUA_LOI/README.md`:

`| [2026-12-29_SPEC_TT01_GIEO_THANG_QUA_CORE.md](2026-12-29_SPEC_TT01_GIEO_THANG_QUA_CORE.md) | SPEC | TT-01 | Trồng trọt gieo thẳng qua Core, tự về cách cũ khi lỗi; chống dừng nhầm khi chưa đủ giờ; không gieo nhầm khi cây không có trong danh sách |`
