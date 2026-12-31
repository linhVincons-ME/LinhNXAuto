# SPEC QB-21 (phần GUI): đứng im thì tự gỡ trước, chỉ bỏ tích việc đang kẹt

Ngày 31/12/2026. Nền: main `2fc6e39`. Viết lại phần từng làm ở máy nhà ngày 30/12 (chưa lên GitHub). Phần Lua của QB-21 (vào nhầm bảng phó bản, canh đứng yên 90 s) đã có trong [QB-22](2026-12-31_SPEC_QB22_GIU_Q_TRONG_PHO_BAN_HO_TONG.md) mục 2.7. Không đổi Core, không thêm ô mới trên GUI, không đổi khoá `.ini`.

## 1. Lý do
- "Khi đứng im" (tab Tiện ích, Báo động) đủ số phút là làm ngay theo ô đã chọn; "Dừng module" bỏ tích MỌI việc và tạm dừng nhân vật, dù chỉ một việc kẹt.
- Log 31/12 10:37-10:59: ZzHàNhizZ đứng yên ở Lạc Dương (233,218) hơn 20 phút mà không có báo động. Trạng thái đổi qua lại `..._MOVING` / `..._DI_VONG` / `..._KET_HAN` nên đồng hồ đứng im bị đặt lại mãi.

## 2. Bộ đếm (`src/KL3DAuto.Gui/IdleGuard.cs`, mới)
Lớp thuần C# `internal sealed class IdleGuard`, mỗi `AccountContext` một đối tượng (không dùng chung), không đọc đồng hồ, không đụng form:
`IdleStep Update(DateTime now, int scene, int x, int y, string status, bool waiting, int idleMin)` trả `None` / `Unstick` / `Act`; thuộc tính `Count`, `FirstOfEpisode`; `Reset()`.
- Trạng thái chuẩn hoá: chứa `_MOVING`, `_DI_VONG`, `_LEN_NGUA`, `_KET_HAN` hoặc `_KET_CUNG` thì coi là một trạng thái chung `DI_CHUYEN`; còn lại giữ nguyên chữ.
- Đứng im = cùng scene, cách điểm neo <= 2 ô, trạng thái chuẩn hoá không đổi. Đổi thì đặt neo mới và đếm giờ lại từ đầu.
- `waiting` (đang chờ có chủ ý): đếm giờ lại từ đầu, giữ `Count`, trả `None`.
- Đủ `idleMin` phút: `Count < 3` thì `Count + 1`, đếm giờ lại, trả `Unstick`; đã 3 lần thì trả `Act` đúng 1 lần.
- `Count` và cờ `Act` về 0 khi: đổi scene; đi xa điểm đứng lúc tự gỡ lần gần nhất hơn 5 ô; chưa `Act` và đã 2 x `idleMin` kể từ lần gỡ gần nhất mà không đứng im lại; đã `Act` và trạng thái chuẩn hoá đổi.
- Đồng hồ lùi: `Reset()`.
- `FirstOfEpisode` đúng ở lần `Unstick` đầu tiên của một đợt.

## 3. `MainForm.cs`
- `CheckIdleAlarm` dùng `IdleGuard` thay `IdleSince` / `IdleSig` / `IdleAlarmed` (xoá các trường thừa, đổi nhân vật và `ResetIdleTrack` gọi `Reset()`). Điều kiện vào hàm và cách tính `waiting` (`IsIdleWhitelisted`, KEY_CHO / KEY_XA) giữ như cũ. `CheckIdleReport` giữ nguyên, trừ việc dùng chung hàm chuẩn hoá trạng thái để ca Lạc Dương cũng ghi `DUNG_IM`.
- `Unstick`: lần đầu của đợt thì `RaiseAlarm` như cũ; mỗi lần gọi `KL3DAuto.TuGo(nowMs)` qua `QueryLua` (có `try/catch`, chỉ khi đã nạp Lua), log 1 dòng `[Đứng im][tên] tự gỡ lần n/3: <việc> - <kết quả>, trạng thái ..., (x,y)`.
- `Act`: `RaiseAlarm` thêm "đã tự gỡ 3 lần không được", rồi `HandleIdleAction` như cũ.
- "Dừng module" (`AlarmIdleAction == 1`, và chỗ "Thoát game" chuyển sang Dừng module): chỉ bỏ tích việc đang kẹt.
  - Hàm thuần `internal static List<string> IdleStopKeys(string code, string status, ...)`: xác định việc từ mã `KL3DAuto.ViecDangChay()`, không có thì theo tiền tố trạng thái (`QB_`, `TN_`, `SM_`, `KC_`, `TC_`, `ATAB_AT`, `ATAB_AB`, `LT_`, `CP_`, `BTD_` / `SORT_`, `Q12_Q1` / `Q12_Q2` / `Q12_Q3`, `Q12_`, `CD_`, `KNS_`, `TT_`). `ATAB` và `Q12` chỉ dừng đúng loại ghi trong trạng thái; không ghi rõ thì dừng các loại đang bật của nhóm đó. `TT_` dừng Trồng trọt; `KNS_` dừng Khoáng / Dược.
  - `StopActiveModulesForIdle` thêm tham số danh sách khoá (null = tất cả, như cũ). Tắt ô nào vẫn qua `StopQBang` / `StopQuestBox` nên ghi lý do cho Chạy tuần tự như cũ.
  - Đọc lại cấu hình: còn việc khác đang bật thì KHÔNG tạm dừng nhân vật, `IdleGuard.Reset()`, log "đã bỏ tích <việc>, chạy tiếp: <các việc còn lại>". Hết việc thì tạm dừng như cũ.
  - Không xác định được việc, hoặc không ô nào được tắt: dừng tất cả như cũ. Việc là Thương nhân mà đang cầm ngân phiếu (`ModThuongNhan.DangCamPhieu`): dừng tất cả như cũ, vì việc khác không được chạy khi đang cầm phiếu.
  - Trường hợp `SAFE_KET_LAP` và Process.Kill thất bại: giữ dừng tất cả.
- "Thoát game" khi có Tự đăng nhập lại: giữ nguyên.
- `IdleWhitelistPrefixes`: rà các trạng thái chờ có đếm giờ hoặc chờ người khác trong `lua/modules` (`KC_CHO_THU_LAI`, `TC_CHO_THU_LAI`, `BTD_CHO_THU_LAI`, `TT_CHO_LUOT_`, `Q12_CHO_CHU_NHOM`); đúng là chờ có chủ ý thì thêm, kèm chú thích nguồn. Trạng thái chờ người dùng xử lý (`Q12_Q1_THAT_BAI_CHO_TAY`) KHÔNG thêm.
- Sửa chú thích ô "Khi đứng im": tự gỡ 3 lần trước, sau đó mới làm theo lựa chọn; "Dừng module" chỉ bỏ tích việc đang kẹt.

## 4. Lua (`lua/kl3d_auto_main.lua`, và `lua/modules/mod_q_bang.lua`)
- `KL3DAuto.Step` nhớ mã việc của nhịp gần nhất: `KL3DAuto._viec` (mã như `SEQ_JOBS`, thêm `TA`, `CT`). Nhịp không chạy việc nào thì nil; chết / ghost / chờ niệm thì giữ giá trị cũ.
- `KL3DAuto.ViecDangChay()` trả mã hoặc "" qua `__KL3D_OUT`. Chế độ tuần tự trả đúng việc đang chạy.
- `KL3DAuto.TuGo(nowMs)`, mọi bước trong `pcall`, trả `"<mã>|OK"`:
  1. chung: đóng hộp thoại NPC, dừng chạy, `GAutoAdapter.QuenKet()`, tắt auto đánh, xoá `KL3DAuto._ketDuong` (dùng lại `SeqCleanup`);
  2. chỉ việc đang chạy: `QB` -> `ModQBang.TuGoDungIm(nowMs)`; `TN` -> `ModThuongNhan.ResetTam()`; `KNS` -> như `KL3DUI.ResetTamThoi` làm cho Kỹ năng sống; việc khác: chỉ xoá hàng đợi thao tác dở trong `State` (`q`, `qi`, `qWait`, `qMove` nếu có). KHÔNG gọi `Reset()` của module (mất lượt ngày).
  Không đổi `KL3DAuto.Seq.cur`, không bật/tắt việc nào.
- `ModQBang.TuGoDungIm(nowMs)`: xoá `st.q`, `st.exit`, `st.gateAlt = 1`, `st.gateKetAt = nil`; trong phó bản và KHÔNG đang rời (`st.leaveStuck`, `st.ht.thoat`) thì `st.pb = nil` + `ResetPbFightState()`. KHÔNG đụng `memoAt`, `stuck`, `rest`, `pbQ`, `ht`, `pbStill`, `thuLai*`: đồng hồ 15 phút và canh 90 s giữ nguyên nhịp riêng. Đang chờ thử lại (`st.thuLaiAt`) thì không làm gì.
Lua 5.0.1 theo `CLAUDE.md`: không `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, dấu `\` trong chuỗi; hàm mới gắn vào bảng, không thêm `local function` cấp file.

## 5. Test
- `tests/gui/GuiTests.cs`, nhóm `GUI-QB21-xx` (ít nhất 16): `IdleGuard` (đủ 3 lần gỡ rồi `Act` 1 lần; MOVING / DI_VONG xen kẽ vẫn tính đứng im; nhích <= 2 ô vẫn đứng im; đi > 5 ô hoặc đổi map về 0; chờ có chủ ý không tính; hai đối tượng không ảnh hưởng nhau; đồng hồ lùi; đánh tại chỗ có trạng thái đổi thật thì không tính), `IdleStopKeys` (từng tiền tố, mã Lua ưu tiên hơn trạng thái, không rõ thì rỗng), whitelist mới. Cập nhật số tối thiểu trong `tests/run_tests.py`.
- `tests/lua/pb01/t_qb21.lua` (ít nhất 9), đăng ký trong `run_tests.py`: `ViecDangChay` đúng ở chế độ thường và tuần tự; `TuGo` chỉ đụng việc đang chạy; Q bang giữ `memoAt`, `stuck`, `pbQ`, `ht`, `pbStill`; đang chờ thử lại không đụng; không mất lượt ngày của Sư Môn; đang rời phó bản không xoá `pb`; ghép tuần tự: tắt việc kẹt thì nhịp sau chạy việc kế.
- Không sửa test cũ; mâu thuẫn thì ghi vào "CÂU HỎI CHO CLAUDE".

## 6. Tài liệu
1 dòng cuối bảng `SUA_LOI/README.md`, 1 mục cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (chưa thử trong game).
