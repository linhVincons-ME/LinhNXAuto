# SPEC NM-04: Buff Nga My không lên khi đào khoáng, hái dược, làm Q

Claude phân tích 28/12/2026, agy code. Mục changelog: `NM-04`.

## 1. Bằng chứng (log ZzTiểuLinhzZ 22–28/12)

So từng cặp dòng "Buff Nga My ... cho bản thân (HP x%)" cách nhau dưới 16 giây, chia theo dòng "Len ngua / Xuong ngua => OK" gần nhất:

| Ngày | Đang cưỡi: máu không tăng / có tăng | Dưới đất |
|---|---|---|
| 22/12 | 1788 / 4 | trạng thái suy ra không chắc |
| 23/12 | 1679 / 9 | trạng thái suy ra không chắc |
| 24/12 | 2390 / 14 | trạng thái suy ra không chắc |
| 26/12 | 576 / 0 | 33 lần hết cần buff, 28 lần không tăng |
| 27/12 | 452 / 1 | 4 lần hết cần buff, 4 lần không tăng |
| 28/12 | không có | 4 / 4 lần hết cần buff (đang đánh trong phó bản) |

Ví dụ: 27/12 00:24 đến 00:29 báo buff 23 lần, máu đứng ở 80%.

- **G1.** Cưỡi ngựa thì game không cho ra chiêu, nhưng `RunNgaMyBuff` không kiểm tra ngựa (chỉ P.Quang có). `tam:DoAction` không ném lỗi nên Auto ghi là đã buff.
- **G2.** `_nmCastUntil` chỉ được `KL3DUI.FightStep` tôn trọng. Xung Hư niệm khoảng 4 giây; `KL3DAuto.Step` chạy mỗi khoảng 0,5 giây nên module ra lệnh chạy, lên ngựa, thọc bọc và cắt ngang chiêu. Đúng lúc đánh quái trong phó bản thì FightStep chờ, nên chỗ đó buff được.
- **G3.** Đang thu thập (act 8) vẫn ra chiêu, có thể làm hỏng lần thu.
- **G4.** Vừa thu / đánh xong là module lên ngựa ngay, không còn lúc nào dưới đất để buff.
- **Thanh Tâm:** code đã ưu tiên 424 trước 407. Danh sách chiêu đã lưu của Tiểu Linh không có 421 và 424 (hai chiêu cùng sách 7), có đủ các chiêu khác đến 422, nên nhiều khả năng chưa học. Chưa kiểm trong game. 11 lần log ghi "Thanh Tâm" trong 22–26/12; những lần đã xem ngữ cảnh đều rơi đúng lúc đổi map, khi danh sách chiêu của game chưa ổn định.

## 2. Rà từng ô

| Ô | Kết quả |
|---|---|
| Buff Nga My | Sai: G1–G4 |
| Chọn mục tiêu khi Buff | Sai: bỏ tích thì chiêu cho đồng đội, pet, hồi sinh rơi vào mục tiêu đang chọn sẵn |
| Phạm vi | Đúng; nhưng khi làm Q, đồng đội xa 14–25 ô làm nhân vật bỏ việc chạy theo |
| Ư.tiên b.thân, Party | Đúng |
| Pet | Đúng ngưỡng; sai mục tiêu nếu bỏ tích "Chọn mục tiêu" |
| Ô trống + DS (danh sách phụ) | Sai: tích "Ưu tiên acc cùng máy" thì danh sách phụ vẫn chạy dù đã bỏ tích |
| D.sách + DS | Đúng; danh sách trống thì buff tất cả mà không báo |
| P.Quang | Sai: tính người cách tới 25 ô trong khi chiêu chỉ tới 7 ô, phí một chu kỳ |
| Ư.tiên bọc | Đúng |
| Tự hồi sinh đồng đội | Sai: không kiểm tra ngựa; hỏng thì im lặng |
| Ưu tiên acc cùng máy | Đúng, chỉ áp dụng cho người cùng tổ đội |
| Chọn chiêu | Chọn tay 407 thì bỏ qua Thanh Tâm dù đã học |

iAuto (`Class106.method_89`): không hồi khi trạng thái là 2 (chạy), 5 (niệm), 9 (chết) và hai cờ khác; dò Thanh Tâm trước, không có mới Xung Hư; truyền thẳng id đồng đội vào chiêu; khi hồi sinh thì gọi `method_366` (gỡ buff cưỡi) trước. GAuto: chỉ có tên hàm và ô cấu hình, không có thân hàm để so.

## 3. Sửa `lua/kl3d_ui_helpers.lua`

### 3.1 Giữ lượt: `KL3DUI.NmGate(nowMs)` trả true / false
- True khi `_nmCastUntil` còn hạn (giữ điều kiện chặn đồng hồ lùi, tối đa 12000 ms).
- Khi đang chờ chiêu (`KL3DUI._nm.phase == "CAST"`), mỗi lần gọi tự kiểm:
  - `KL3D_ActionState() == 5` thì `seen = true`.
  - `seen` rồi mà act khác 5 thì xong: `_nmCastUntil = 0`, `fails = 0`.
  - Quá 1000 ms chưa `seen`, act đọc được (>= 0), HP của người được buff không tăng và chiêu không vào hồi chiêu thì là **hụt**: `_nmCastUntil = 0`, `fails + 1`, log tối đa 1 lần / 60 s "Buff Nga My: <chiêu> không lên (act=.., cưỡi=..)". Hụt P.Quang / hồi sinh thì bỏ Mark `nmpq` / `nmrevive` để được thử lại.
  - Không có `KL3D_ActionState`: chờ theo thời gian như cũ.
- Hụt 3 lần liền: nghỉ 15 s, không giữ lượt, không ra chiêu, để module không bị đứng.
- `RunNgaMyBuff` gọi `NmGate` ở đầu thay cho đoạn kiểm `_nmCastUntil`.

### 3.2 Khi nào được ra chiêu
Tính xem có ai cần (bản thân, đồng đội, pet, P.Quang, hồi sinh) **trước**, không gọi `SetAutoTrain(false)` khi chưa chắc ra chiêu. Có người cần thì xét lần lượt:
1. Đổi map chưa quá 2500 ms: bỏ qua lượt này (tránh 424 ảo).
2. Act 8, bảng nhặt đồ mở, hội thoại NPC, shop NPC hoặc hiệu buôn mở: không ra chiêu, chỉ đặt `_nmNeedAt = nowMs`.
3. Đang cưỡi: tắt ô mới (3.3) thì bỏ qua, không đặt `_nmCastUntil`, không ghi log "đã buff".
4. Act 2 (đang chạy): `SetAutoTrain(false)`, `AutoRunToTarget` tới chính chỗ đang đứng, giữ lượt 900 ms; lượt sau act khác 2 thì ra chiêu. Tối đa 3 lần, sau đó ra chiêu luôn.
5. Còn lại: ra chiêu.

`KL3DUI.NmWantHeal(nowMs)`: true khi `_nmNeedAt` chưa quá 1500 ms và không trong lúc nghỉ. Giữ liên tục tối đa 15 s, sau đó false 30 s.

### 3.3 Ô mới "Xuống ngựa để buff" (tham số thứ 18 `dismountOn`, mặc định tắt)
Bật và đang cưỡi mà có người cần: giữ lượt, gọi `GAutoAdapter.Ride(false, nowMs)` tới khi xuống rồi ra chiêu. Không làm khi thú cưỡi đang được gọi, khi thiếu `GAutoAdapter`, hoặc khi đang có hội thoại / shop. Quá 6 s chưa xuống được thì nghỉ 60 s.

### 3.4 Chọn mục tiêu
Đồng đội, pet, hồi sinh **luôn** chọn mục tiêu trước khi ra chiêu; chọn không được thì không ra chiêu. Bỏ tích "Chọn mục tiêu khi Buff" nghĩa là: xong chiêu thì chọn lại quái cũ (`KL3D_MainTargetNpc` trước khi chọn, `KL3D_SelectTarget(sid)` sau khi xong).

### 3.5 Chiêu
- `CastNmHeal`: id 407 chọn tay xử lý như Tự động (424 trước, 407 sau). Vẫn cấm 411.
- P.Quang: đồng đội chỉ tính khi cách không quá 7 ô.

### 3.6 Chạy lại gần
- Đang có module chạy (`KL3DAuto._nmModAt` chưa quá 2000 ms): buff máu chỉ xét đồng đội trong 14 ô, không chạy theo. Hồi sinh vẫn chạy tới.
- Chạy tới một người quá 12 s chưa tới thì bỏ người đó 60 s.

### 3.7 Không cắt ngang chiêu
`CastSkillKey` và `AutoLoot` thoát sớm khi đang giữ lượt (`CastSkillKey` trả "HUT").

### 3.8 Log
- Tích D.sách mà danh sách trống: log 1 lần / 10 phút.
- Cần hồi sinh mà không dùng được 408: log 1 lần / 60 s kèm lý do.

## 4. Sửa file khác
- `lua/kl3d_auto_main.lua`, `KL3DAuto.Step`: sau phần Ghost, nếu `KL3DUI.NmGate(nowMs)` thì `__KL3D_OUT = "NM_DANG_NIEM"` và return, không gọi module. Có module chạy thì ghi `KL3DAuto._nmModAt = nowMs`.
- `lua/modules/mod_ve_thanh.lua`, `Step`: đang `st.active` mà giữ lượt thì trả lại trạng thái `VT_...` của lần trước, không làm gì thêm.
- `KL3DUI.FollowStep`: giữ lượt thì trả `NM_DANG_NIEM|`.
- `lua/gauto_adapter.lua`, `GAutoAdapter.Ride(true)`: chưa cưỡi, không trong lúc gọi ngựa, mà `KL3DUI.NmWantHeal(nowMs)` thì trả "CASTING" (chờ buff xong mới lên ngựa).
- `src/KL3DAuto.Gui/MainForm.cs`:
  - `customOn` tắt thì không lấy `NMCustomBuffList`, chỉ dùng tên acc cùng máy.
  - Ô `_cboxNMXuongNgua` "Xuống ngựa để buff", thêm vào CUỐI `grpNM`, không đè ô khác, lưu theo nhân vật như các ô bên cạnh, truyền làm tham số cuối.
  - Sửa tooltip "Chọn mục tiêu", "P.Quang" cho đúng hành vi mới.

## 5. Vì sao vẫn dùng Lua
`Core.dll` chưa có hàm ra chiêu. `tam:DoAction` là nút của chính game, chạy trên luồng game, và 28/12 đã hồi được 4 / 4 lần khi đứng dưới đất. Lỗi nằm ở thời điểm ra chiêu nên không cần dò thêm hàm mới.

## 6. Test: `tests/lua/unit/t_buff_nm.lua`, đăng ký trong `tests/run_tests.py`
Cưỡi ngựa không ra chiêu, không ghi đã buff; act 8 không ra chiêu; đang chạy thì dừng rồi ra chiêu; `KL3DAuto.Step` không gọi module khi giữ lượt và gọi lại khi xong; hụt được phát hiện và 3 lần thì nghỉ; `Ride(true)` chờ rồi tự nhả sau 15 s; có 424 thì dùng 424 kể cả khi chọn 407; 424 đang hồi không rơi sang 407; vừa đổi map không ra chiêu; bỏ tích chọn mục tiêu vẫn buff đúng người và trả lại quái; P.Quang bỏ qua người cách 8 ô; hồi sinh không ra chiêu khi cưỡi; ô "Xuống ngựa để buff" bật và tắt; đồng hồ lùi.

## 7. Cần thử trong game
Dừng chạy bằng `AutoRunToTarget` tới chỗ đang đứng; act 5 khi niệm Thanh Tâm; mục tiêu cũ được trả lại.
