# Review lần 2: các thay đổi agy làm theo REVIEW_CHO_AGY.md (mục 44a–44g, 10/12/2026)

Người review: Claude. Người sửa: agy.

## Kết quả kiểm tra

- `luac -p` toàn bộ `lua/` và `lua/modules/`: **0 lỗi**.
- Quét luật Lua 5.0.1 (`#`, `%`, `gmatch`, `...`, `s:method()`, `\\`): **0 vi phạm**.
- Lua đã được nạp lại vào game lúc 23:49:23 trên cả 2 nhân vật (log: "Đã nạp KL3DUI bản 44f").
- **L5 xác nhận chạy đúng trong game:** log 23:50:52 in đúng "thành đích=Lạc Dương, dòng: Quay về Lạc Dương", không còn lỗi font.
- **L6 xác nhận chạy đúng trong game:** phiên bản hiện "44f".
- **Chưa build xong:** `bin\KL3DAuto.Core.dll` và `bin\KL3DAuto.Gui.exe` vẫn là bản cũ vì đang bị khóa (agy cũng ghi CS0016). Chỉ `Bridge.exe` là bản mới.
  - Cảnh báo trên nút ĐI/VỀ (L1 phần GUI) và L7 chưa có hiệu lực.
  - Cần tắt Auto và game, chạy lại `Build_Auto.bat`.

## Đạt

- **L1 (Lua):** cảnh báo "Chỉ chạy" mỗi 60 giây; `GoNpc` bắt `KET_HAN`. Mã C# nằm đúng trong lambda của nút ĐI/VỀ.
- **L2 (Khai khoáng/Hái dược):** `CheckMoveStuck` dùng đúng `MarkTaken`, `G.cur = nil`, `Claim(nil)`. Bộ đếm được reset khi đổi bọc hoặc khi tới nơi.
- **L4:** `MaxStuck = 12`, trả `false, "KET_HAN"`, log 1 lần cho mỗi đích. Các module cũ so `~= "ARRIVED"` nên vẫn an toàn.
- **L7:**
  - `PoolInit` dò `CDataPool` qua RTTI (chuỗi `.?AVCDataPool@@` có trong exe game). Nếu RTTI không thấy thì dùng `g_sellPoolPtr`.
  - `g_poolPtr` cùng nghĩa với `g_sellPoolPtr`: đều là địa chỉ biến toàn cục, rồi đọc `*` ra con trỏ.
  - Sửa `ResolveGlobalSafe` để không trả `base + 0` khi `oldRva == 0`: đúng.

## Cần sửa thêm

### R1. (Cao) L3 lọc sai scene. Lỗi nằm ở đặc tả của Claude, không phải lỗi của agy
- Phó bản Q Khuếch Trương ("Trường võ") có **scene ID động**, giống Công địa. Log hôm nay:
  - 22:12:01 vào scene **58** ("tên đang hiện / tên theo ID: Trường võ / Huyệt mộ").
  - 23:42:47 vào scene **79** ("Trường võ / Vạn Kiếp Cốc").
  - Changelog 43l ghi scene 48.
  - Cả 3 lần đều vào tại (31,13) với cùng bộ điểm. Lần ở scene 79 xong Q bình thường lúc 23:45.
- Vì vậy điều kiện `chu.id == "KhuyechTruong" and scene ~= 48 and scene ~= 53` trong `mod_q_bang.lua` (khoảng dòng 1687–1692) **tắt nhầm** bộ điểm ở chính phó bản đó, mỗi khi nó nhận ID khác 48/53.
- Sửa:
  - Bỏ điều kiện scene, trả lại `local wantCfg = ModQBang.PB_POINT[chu.id]`, chỉ giữ nhánh `or P.cfgDisabled`.
  - Giữ nguyên phần bỏ điểm không tới được (45 giây hoặc `stuckCount >= 6`). Đây là phần sửa đúng nguyên nhân kẹt ở (48,48).
  - Nếu muốn lọc phó bản, so theo **tên** (`U().SceneName()` chứa "Trường võ") giống `SCALE_BY_NAME` của Công địa. Không so theo ID.
- Sửa lại mục 44c trong changelog cho đúng.

### R2. (Trung bình) Trồng trọt: bỏ nhầm Người Rơm và log lặp mỗi giây
- File `mod_ky_nang_song.lua`, khoảng dòng 1310–1317.
- **(a) Bỏ nhầm NPC:** `if tt.auto then autoBad[tt.auto.sid] ...` chạy cả khi NPC đang kẹt là NPC người chơi cài (`npc.auto == false`), hoặc là NPC 2 tự chọn (`tt.auto2`). Khi đó Auto đánh dấu hỏng nhầm một Người Rơm khác.
  - Làm theo mẫu có sẵn ở dòng ~1459:
    ```lua
    if npc.auto then
        local a = (targetIdx == 2) and tt.auto2 or tt.auto
        if a then tt.autoBad = tt.autoBad or {} tt.autoBad[a.sid] = nowMs end
        if targetIdx == 2 then tt.auto2 = nil else tt.auto = nil end
    elseif HasNpc(3 - targetIdx) then
        tt.activeIdx = 3 - targetIdx
    end
    ```
- **(b) Log lặp:** sau `KET_HAN`, `MoveTo` vẫn trả `KET_HAN` cho cùng đích (xem R3). Vì `tt.moveNpc` đã bị xóa, mỗi tick lại vào nhánh "bo chay toi Nguoi Rom" và ghi log.
  - Bọc log bằng `Every("tt_ket_" .. targetIdx, nowMs, 30000)`, hoặc sửa R3.

### R3. (Trung bình) `KET_HAN` không bao giờ tự hết cho cùng một đích
- File `gauto_adapter.lua`. `stuckCount` chỉ reset khi `ARRIVED` hoặc khi đổi `destKey`. Module nào giữ nguyên đích sẽ nhận `KET_HAN` mãi và không thử lại lần nào nữa. Các module bị ảnh hưởng:
  - Q bang đi tới NPC: `mod_q_bang.lua:340`.
  - `KLQuest.TalkAt` / `TalkAtRaw`: `kl_quest.lua:134`, `154`.
  - Thương nhân `GoNpc`.
  - Trồng trọt với NPC người chơi cài.
- Trước đây Auto còn đi vòng. Nay Auto đứng im tới chốt 15 phút của Q bang, hoặc đứng im luôn với Thương nhân.
- Sửa (đề xuất):
  - Khi trả `KET_HAN` lần đầu, ghi `mv.ketAt = nowMs`.
  - Nếu `nowMs - mv.ketAt >= 30000` thì `mv.stuckCount = 0`, `mv.ketLogged = nil`, `mv.ketAt = nil`, để Auto thử thêm 1 vòng đi vòng (12 lần) rồi mới báo kẹt lại.
  - Thêm hàm `GAutoAdapter.ResetStuck()` để module chủ động reset khi đã đổi kế hoạch.
  - Reset `ketAt` cùng chỗ với `ketLogged` (đổi đích, `ARRIVED`).

## Việc của Sandy
- ZzHàNhizZ đã bỏ "Chỉ chạy" (`ini` dòng 102 = 0).
- **ZzTiểuLinhzZ vẫn đang tích "Chỉ chạy"** (dòng 303 = 1) và chưa tích "Tự nhận phiếu" (dòng 293 = 0).

## Bổ sung 23:58 (log mới sau khi Lua nạp lại): Khai khoáng vẫn kẹt

### R4. (Cao) Kẹt nằm ở vòng TUẦN TRA, không phải lúc chạy tới bọc. L2 chưa bao phủ chỗ này
- Log ZzTiểuLinhzZ:
  - 23:56:02 "Reset vòng tuần tra", rồi 23:57:07 → 23:58:04 "Ket tai (105,268) map 18 -> dich (269,241)" 11 lần, sau đó "Ket han ... sau 12 lan, dung di vong".
  - Đích (269,241) là điểm tuần tra đã ghi. Không có dòng "Khai khoang: bo boc", vì `CheckMoveStuck` chỉ nằm ở nhánh chạy tới bọc.
  - Lần kẹt 1 tiếng trước đó (đích (42,266), 22:16 → 23:16) cũng là điểm tuần tra.
- Nguyên nhân: `GAutoAdapter.Patrol.Step` (`gauto_adapter.lua` khoảng dòng 1284–1290) gặp `state == "KET_HAN"` chỉ gán `st.status = "KET_HAN"` rồi giữ nguyên `st.idx`, nên đứng mãi ở cùng một điểm. `mod_ky_nang_song.lua:813` không xử lý trạng thái này.
- Sửa `Patrol.Step`: khi `state == "KET_HAN"` thì:
  - ghi log "Tuần tra: bỏ điểm (x,y) không tới được";
  - đặt `st.idx = st.idx + 1`, `st.arrivedAt = nil`, `st.ketRun = (st.ketRun or 0) + 1`;
  - reset kẹt bằng `GAutoAdapter._mv.stuckCount = 0` / `ketLogged = nil` (hoặc `ResetStuck()` ở R3);
  - trả `"BO_DIEM_KET"`.
  - Đặt `st.ketRun = 0` khi tới được một điểm (`ARRIVED`).
- Kẹt cứng: nếu `st.ketRun >= 3`, tức 3 điểm liên tiếp đều `KET_HAN` từ cùng một vị trí (lệch < 3 ô), thì nhân vật đang kẹt cứng, không phải do điểm.
  - Trả `"KET_CUNG"`, ghi log 1 lần mỗi 60 giây: "Nhân vật kẹt cứng tại (x,y) map m, hãy kéo ra bằng tay".
  - `mod_ky_nang_song` dừng tuần tra khi nhận `KET_CUNG`. Đúng quy tắc của Sandy: kẹt thì dừng, không chạy lung tung.
- Lưu ý từ log: ở (105,268) map 18, cả lệnh lùi 10 ô lẫn lên ngựa ("cho cam cuoi / bi ngat") đều không có tác dụng, kể cả sau khi đăng nhập lại lúc 23:55. Nhiều khả năng ô này nằm ngoài lưới tìm đường của game.

## Bổ sung 00:01 (log Sandy gửi): sửa lại R1
- 23:56:54: Q Khuếch Trương lần này vào phó bản **khác hẳn**. Scene 54, tên đang hiện là "Ngũ Thần Động" (tên theo ID là "Cái Bang Tửu Diếu"), map 64x64, quái "Hải Tặc Thử Biến Dị", không có đệ tử.
- Bộ điểm `PB_POINT.KhuyechTruong` (16,16 … 48,48) chỉ đúng cho phó bản **"Trường võ"**, vốn vào tại (31,13).
- **R1 sửa lại thành chọn bộ điểm theo TÊN map:**
  - Nếu `U().SceneName()` chứa "Trường võ" (so bằng `GL(ToGame(...))`) thì dùng `PB_POINT.KhuyechTruong`.
  - Các phó bản khác (Ngũ Thần Động…) đánh quanh chỗ vào (`P.x, P.y`, `rad = 30`).
- Tuyệt đối không so theo scene ID. Bản agy đang chạy (lọc 48/53) tình cờ đúng ở Ngũ Thần Động, nhưng sai ở Trường võ khi ID là 58/79.
- "Hoc he so toa do map 16 = 1.667" rồi nói chuyện được với NPC và vào phó bản ngay: tự học hệ số chạy đúng, không cần sửa.
