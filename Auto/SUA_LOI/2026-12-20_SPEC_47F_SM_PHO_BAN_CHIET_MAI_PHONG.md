# 47f: Q Sư Môn phó bản phái khác (Chiết Mai Phong): vào không đủ bước, vào rồi đứng im (20/12/2026)

## Hiện tượng (Sandy 20:39 + ảnh 20:41)
- Nhân vật: ZzTiểuLinhzZ, Nga Mi, cấp 69. Đây là **Q Sư Môn loại 4** (script 229003), không phải Q bang.
- Memo: "đi tìm Cúc Kiếm ở phái Thiên Sơn `_INFOAIM101,44,17`, ông ấy sẽ dẫn các hạ đi khiêu chiến…".
- Ảnh: nhân vật đã ở trong "Chiết Mai Phong" (toạ độ 27,47), quái "Thiên Sơn Tuyết Quái (69)" đứng ngay cạnh, Auto không đánh.

## Log (bin/logs/Auto_2026-12-20.log)
| Giờ | Việc |
|---|---|
| 20:37:44 | Nhận Q, dịch trạm sang Thiên Sơn: OK. |
| 20:38:11 | Nói Cúc Kiếm, dòng `1:228901,0 Chiết Mai Phong` → bấm + QuestFrameAcceptClicked → đóng hộp thoại. |
| 20:38:22 | Lần 2: hộp thoại vẫn y như cũ (chưa nhận được Q phó bản). |
| 20:38:32 | `FB_KHONG_XONG` → **hủy Q Sư Môn**, chờ 15 phút. |
| 20:39:32 | Nhân vật đã ở scene 192 (Chiết Mai Phong). Đi về giao Q (15): "không có đường 192 → 15", dừng. |

## Nguyên nhân (mod_su_mon.lua `WorkFuBen`, ~1505-1585)
1. **Bấm thiếu bước.**
   - Code chỉ bấm 1 dòng cấp 1 rồi `QuestFrameAcceptClicked` và `NpcClose()` ngay sau ~1 s.
   - iAuto (Class106 33029-33055, nhánh PhuBan): bấm dòng script chứa 8898/888, chờ 1 s, AcceptClicked; rồi **đọc lại danh sách dòng mới** và bấm mọi dòng loại 10, chờ 1 s, AcceptClicked. Tức là có bước cấp 2.
   - Code đóng hộp thoại trước khi bước cấp 2 kịp hiện, nên không vào, hoặc vào trễ.
2. **Chờ quá ngắn.** Sau khi bấm chỉ chờ 8 s, chưa thấy `m.done` thì tính 1 lần hụt; 2 lần hụt thì hủy Q. Vào phó bản thực tế trễ hơn thế, nên Q bị hủy trước khi vào.
3. **Không có bước đánh trong phó bản.**
   - Spec SM-02 giả định "server đánh dấu Q sư môn xong ngay lúc nhận Q phó bản" (theo script TLBB gốc), nên code chỉ chờ `m.done` rồi hủy Q phó bản.
   - Kiếm Long: trong phó bản có quái "Thiên Sơn Tuyết Quái" cần đánh. Code còn hủy Q phó bản ngay khi thấy `fbM and scene ~= targetSc`, tức là vừa vào đã hủy.
4. **Hủy Q Sư Môn khi đang trong phó bản** thì không ai đưa nhân vật ra. Bước chờ 15 phút gọi đi về NPC giao Q, không có đường, dừng.

## Sửa (chỉ mod_su_mon.lua)
### A. Bấm vào phó bản như iAuto (2 cấp)
Thay Queue sau khi bấm dòng cấp 1 (`hit`) bằng:
1. AcceptClicked.
2. Bước cấp 2, sau 1 s:
   - hộp thoại còn mở thì log `"phó bản cấp 2: " .. Q.OptionsText()`;
   - bấm dòng đầu tiên khớp: `o.t == 10`, hoặc script chứa "8898" / "888", hoặc (`o.kind ~= "text"` và chữ có "khiêu chiến" / "tiến vào" / "đồng ý" / "xác nhận" / "vào");
   - rồi AcceptClicked.
3. Bước cấp 3 giống bước 2 (log `"phó bản cấp 3: "`), phòng trường hợp có thêm hộp xác nhận.
4. Bước cuối: `ui.NpcClose()` nếu còn mở. Ghi `qs.fbWaitDone = t`, `qs.fbFromSc = ui.GetScene()` (map đứng nói NPC), `qs.fbScript = fbScript`.

### B. Chờ vào: 30 s, không phải 8 s
Trong nhánh `qs.fbWaitDone`:
- `m.done` → như cũ: có Q phó bản thì hủy để ra, rồi trả Q.
- `ui.GetScene() ~= qs.fbFromSc` → **đã vào phó bản**:
  - đặt `qs.fbIn = ui.GetScene()`, `qs.fbInAt = nowMs`, `qs.fbWaitDone = nil`;
  - ghi luôn `ModSuMon.State.lastFbScene = qs.fbIn`, `ModSuMon.State.lastFbScript = fbScript`;
  - log `"đã vào phó bản scene N"` và memo Q phó bản (`Q.ById(list, fbScript)`) 1 lần.
- Còn lại: chờ tới 30 s mới tính 1 lần hụt (2 lần thì hủy như cũ).
- **Bỏ** việc hủy Q phó bản chỉ vì `fbM and scene ~= targetSc` khi `m.done` chưa đúng.

### C. Trong phó bản: đánh
Đầu `WorkFuBen`, trước các nhánh khác:
- Có `qs.fbIn` và `ui.GetScene() == qs.fbIn`:
  - `m.done` → hủy Q phó bản (có thì hủy), `qs.fbAbandonWait = nowMs`, `qs.fbIn = nil` (nhánh `fbAbandonWait` cũ lo về và trả Q). Không có Q phó bản thì để `fbAbandonWait` chờ; hết 20 s mà vẫn trong phó bản thì `Stop("FB_KHONG_RA")` kèm log "bấm Lối ra bằng tay".
  - Chưa xong:
    - `return Q.WanderFight(qs, qs.fbIn, tonumber(C.BanKinh) or 15, nowMs, "SM_FB")`. WanderFight đã đánh mọi quái `flag == 0` gần, tự đi lang thang khi rảnh, và log tên quái trong scene 1 lần.
    - Quá 10 phút (`qs.fbInAt`) chưa xong: log, hủy Q phó bản, rồi `AbandonOrStop(m, "FB_QUA_10_PHUT", ...)`.
- Có `qs.fbIn` nhưng scene khác `qs.fbIn` (đã bị đưa ra): `qs.fbIn = nil`; `m.done` thì trả Q, chưa thì thử lại (tính 1 lần hụt).

### D. Bỏ Q / dừng khi còn kẹt trong phó bản
Trong `ModSuMon.Step`, trước `Accept` (khi `not m` hoặc đang chờ 15 phút):
- Nếu `st.lastFbScene` và `U().GetScene() == st.lastFbScene`:
  - có Q phó bản `st.lastFbScript` trong sổ thì hủy nó (Core `MissionAbandon`, như nhánh cũ), log 1 lần `"còn trong phó bản, hủy Q phó bản để ra"`;
  - trả `"SM_FB_RA"`; chờ tối đa 20 s;
  - hết 20 s mà vẫn trong phó bản: `Stop("KET_PHO_BAN")`.
- Đã ra khỏi scene đó thì xoá `st.lastFbScene`.

## Ngoài phạm vi / ghi chú
- `KLMapGraph` ghi 192 = "Lôi đài" và để trong `Known`, nên GAutoAdapter tưởng là map thường. Không sửa ở 47f: nhận biết "đã vào phó bản" dựa vào đổi scene sau khi bấm, không dựa vào `Known`.
- Đính chính review tổng: `KLMapGraph.Known` có 0–35, 77, 112, 164–199… chứ không chỉ 0–15 (dòng 82 dài, lúc rà chỉ đọc 200 ký tự đầu).
  - Lỗi 1 (Q3) vẫn đúng với map ngoài `Known`: 39, 44, 48, 139–147, 435, 516, 521…
  - Mục 4 (Sư Môn đoán sai Tinh Túc) thực tế không xảy ra; sửa vẫn vô hại.
- Lua 5.0.1 theo CLAUDE.md. Không build, không commit.
