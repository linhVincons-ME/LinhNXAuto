# SM-06 (47d): Sư Môn sửa D–I theo SM-04 (20/12/2026)

Sandy chốt thứ tự: A, B, C (đã xong ở SM-05) → D–I (bản này) → J Core (chưa làm).
Phân tích gốc: `2026-12-20_PHANTICH_SM04_RA_SOAT_Q_SU_MON.md` mục 4.

## D. Loại 4 / 8 phó bản: thêm dòng dự phòng như iAuto
iAuto (method_428, nhánh "PhuBan"):
1. Nói NPC trùng tên trong memo.
2. Bấm mọi dòng có `script` (chuỗi) chứa "8898" hoặc "888", rồi `QuestFrameAcceptClicked`.
3. Rồi bấm mọi dòng loại 10, rồi `QuestFrameAcceptClicked`.

`WorkFuBen` (mod_su_mon.lua) — giữ thứ tự cũ, thêm vào bộ lọc `ClickWhereOpt`:
- `o.t == 10` hoặc `o.script == fbScript` (như cũ);
- **mới:** `tostring(o.script)` chứa "8898" hoặc "888" (`string.find(..., 1, true)`);
- dò chữ `fbKeys` như cũ (chỉ khi `fbScript <= 0`). Thêm vào `fbKeys`: "phó bổn", "khiêu chiến", "đồng ý".
- NPC phó bản phái khác (loại 8 / loại 4 ở phái khác): `SafeTalk(aim.x, aim.y, targetSc, <tên NPC trong memo>, …)`. Tên lấy `aim.name` (Q.ParseAim trả name), không còn chuỗi rỗng. Thêm tham số `npcName` cho `WorkFuBen` (mặc định "" khi gọi loại 4 phái mình).

## E. Loại 7 Khai quang
Dùng WorkType2. SM-05 đã thêm dự phòng 8898 cho cả loại 2/7. Không đổi thêm.

## F. Loại 0 "Q khó" như iAuto (nhánh NhiemVuKho)
`WorkType0`, mỗi lượt 1 bước qua `Q.Queue` cách 1 s:
1. Về NPC giao Q (`TalkGiver`).
2. Lần đầu mỗi Q (`qs.khoAsked` chưa có):
   - bấm dòng có chữ `#{TJQQ_90428_1}`, chờ 1 s;
   - bấm dòng có chữ `#{INTERFACE_XML_557}`;
   - đặt `qs.khoAsked = true`, log `"Q khó: đã nhờ trợ giúp (TJQQ/INTERFACE_XML_557)"`;
   - trả `SM_KHO_NHO_TRO_GIUP`;
   - lượt sau chờ 30 s (`qs.khoAt`) xem `m.done`.
3. Cấp ≥ 150 (`Player:GetData("LEVEL")`): bấm dòng chứa "đồng môn tương trợ", chờ 1 s, bấm dòng chứa "đồng ý". Log.
4. Không có các dòng trên, hoặc sau 30 s vẫn chưa xong → `AbandonOrStop(m, "NHIEM_VU_KHO", ...)` như cũ.
5. So chữ `#{…}`: so trên `o.text` thô (`string.find(o.text, "#{TJQQ_90428_1}", 1, true)`). Log Kiếm Long cho thấy dòng hiện mã thô dạng `#{OBJ_luoyang_0007}`.

## G. NPC giao Q phái mới
Sandy: chỉ có nhân vật Tinh Túc. **Không làm.** Ghi chú trong code cạnh `GIVER`: iAuto có Mộ Dung (69,125 server 284 → 435), Đường Môn (100,64 server 615 → 521).

## H. GATHER_GP
Đã xong ở SM-05.

## I1. Lưu số vòng theo nhân vật ra file (tắt game không mất)
Theo mẫu `mod_thuong_nhan.lua` (`StateFilePath` / `SaveState` / `LoadState`, dòng ~436-520):
- File: `<KL3DUI.DumpDir hoặc TEMP>/kl3d_sm_<tên an toàn>.txt`. Tên an toàn như TN: `string.gsub(nm, "[^A-Za-z0-9_%-]", "_")`, backslash đổi bằng `string.char(92)`.
- Nội dung 2 dòng `date=<Today()>` và `rounds=<n>`.
- `CharRec()`: lần đầu mỗi nhân vật trong phiên (`rec.loaded` chưa có) đọc file; `date` khớp `Today()` thì lấy `rounds`. Bọc pcall.
- `AddRound()`: sau khi cộng, ghi file. Gặp `SM_DUNG_HET_LUOT_NGAY` thì ghi `rounds = 60` (tức max).
- `SyncDay()` đổi ngày thì ghi file với rounds 0.
- Log khi đọc được: `"Sư Môn: hôm nay đã làm N vòng (đọc từ file)"` (1 lần).

## I2. GUI miễn kiểm đứng yên khi nhặt
`MainForm.cs` `IdleWhitelistPrefixes`: thêm `"SM_TT_",  // mod_su_mon.lua: nhặt điểm thu thập (đứng thao tác/chờ bảng nhặt)`. Cần build.

## Phạm vi
- `lua/modules/mod_su_mon.lua` (`VER = "SM-06 (20/12)"`).
- `MainForm.cs` chỉ I2.
- Không build, không commit, không làm J. Lua 5.0.1 theo CLAUDE.md.
