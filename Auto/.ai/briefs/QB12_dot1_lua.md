# BRIEF cho agy: QB-12 đợt 1 (chỉ Lua) — changelog 45l

Đọc trước: `CLAUDE.md` (quy tắc Lua 5.0.1) và `SUA_LOI/2026-12-13_SPEC_QB12_TANG_TOC_DANH_PHO_BAN.md`.
Đợt này CHỈ làm mục 3.2 (bản dự phòng, KHÔNG có Core mới), 3.4, 3.5, 3.6 và log mục 5.
KHÔNG làm 3.1 (Core, dllmain.cpp) và 3.3 (MainForm.cs). KHÔNG sửa file .cpp/.cs.
KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file. KHÔNG commit.
Chỉ sửa: `lua/modules/mod_q_bang.lua`, `lua/kl3d_ui_helpers.lua`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## Luật bắt buộc
- Lua 5.0.1: không `#`, không toán tử `%`, không `gmatch`/`match`, không `select`, không `...`, không `s:method()`, không biến `L[`, không dấu `\` trong chuỗi. Dùng `table.getn`, `string.find`, `math.mod`.
- Mọi lời gọi Core / API game bọc `pcall`, kiểm tra `type(...) == "function"`. `KL3D_ListMobs` CHƯA có: viết code dò `type(KL3D_ListMobs) == "function"`, không có thì hp = -1 (không biết) và chạy bản dự phòng.
- Không xoá log chẩn đoán cũ.
- Hành vi NGOÀI phó bản (QB-11, các handler H.* gọi `Fight(aim, nowMs)`) phải GIỮ NGUYÊN. Logic mới trong `Fight` chỉ bật khi `aim.pb == true`.

## Việc cần làm

### A. `InstanceFight` (mod_q_bang.lua ~2206-2216) gọi Fight
- Đổi thành `Fight({ x = tx, y = ty, scene = scene, pb = true, name = pbName }, nowMs)`.
- `pbName`: nếu `chu.id ~= "KhuyechTruong"` và có `m` thì `Between(m.memo, "#R", "#W")` (không rỗng, `string.len <= 40`), ngược lại nil. (Khuếch Trương: tên #R..#W thường là đệ tử, không lọc.)
- Các lời gọi `Fight` khác trong InstanceFight (nhánh đệ tử / hộ tống Khuếch Trương ~2046, ~2103) thêm `pb = true` nhưng KHÔNG thêm name.

### B. 3.2 dự phòng — `Fight` (~1131), chỉ khi `aim.pb`
Thay `if not st.fightAt or nowMs - st.fightAt >= 2000` bằng hàm quyết định `lyDo`:
- Luôn yêu cầu `>= 300 ms` từ lần bấm trước (`st.fightAt`).
- a) `st.lastSid == nil` → lyDo "a".
- b) `st.lastSid` không còn trong `ListNpcs()` (hoặc có `KL3D_ListMobs` và hp == 0 / flag chết) → "b".
- c) `KL3D_MainTargetNpc()` trả chuỗi RỖNG (game không còn mục tiêu) → "c". KHÔNG so sid với chuỗi của MainTargetNpc (chưa chắc cùng hệ id) — chỉ log lần đầu cả 2 sid để kiểm tra: `QB-12 sid lastSid=.. maintarget=..`.
- d) chỉ khi có hp (>= 0): hp mục tiêu không giảm 4 s → thêm `st.badSid[sid] = nowMs + 30000`, lyDo "d". Khi hp = -1 bỏ qua (d).
- Trần dự phòng: đã >= 2000 ms từ lần bấm trước → lyDo "t" (giữ như cũ).
- Khi chọn: lưu `st.lastSid = npc.sid`, `st.lastMob = npc.name`, `st.fightAt = nowMs`.
- `FindNearestMob` và `PbMobsNear`: bỏ sid có trong `st.badSid` còn hạn (hết hạn thì xoá), bỏ con hp == 0 / flag chết khi có `KL3D_ListMobs`. Thêm 1 hàm nội bộ đọc `KL3D_ListMobs` (định dạng dự kiến `sid,x,y,hp,flag,tên;...`), không có thì trả nil.
- Khi KHÔNG `aim.pb`: giữ nguyên đúng code cũ (2000 ms, PickAll, NpcClose, badMob QB-11).
- Reset `st.lastSid`, `st.badSid`, bộ đếm thống kê khi `st.badMob` được reset (chỗ đổi memo ~2531) và khi vào phó bản mới (`st.pb` tạo mới).

### C. 3.4 lọc tên trong phó bản
- Trong `Fight` khi `aim.pb` và `aim.name`: tìm theo tên trước. Nếu không có con khớp tên → ghi `st.pbNameMissSince` (lần đầu), 10 s liền không khớp thì tìm không lọc tên (vẫn bỏ skip set / đệ tử / badMob / badSid). Có con khớp lại thì xoá `pbNameMissSince`. Log 1 lần khi bỏ lọc: `QB-12 10s khong co quai ten <name>, danh quai bat ky`.

### D. 3.5 KHÔNG nhặt đồ trong phó bản
- `Fight` khi `aim.pb`: KHÔNG gọi `PickAll`.
- `InstanceFight` mỗi lần chạy đặt `KL3DUI._qbNoLootUntil = nowMs + 3000`.
- `kl3d_ui_helpers.lua`:
  - `KL3DUI.AutoLoot` (1949) và `KL3DUI.LootBoxStep`: đầu hàm, nếu `KL3DUI._qbNoLootUntil` và `nowMs` hợp lệ và `nowMs < KL3DUI._qbNoLootUntil` thì `__KL3D_OUT = ""` (AutoLoot) / `return ""` (LootBoxStep) và thoát. Lưu ý `nowMs` của AutoLoot có thể nil → khi nil thì không chặn.
  - `FightStep` (~2155): bỏ qua `_lootBusyUntil` khi `_qbNoLootUntil` còn hạn.
  - Nâng `KL3DUI.Version = "45l / QB-12 doi muc tieu nhanh pho ban (13/12)"`.
- Ngoài phó bản giữ nguyên.

### E. 3.6 `stay` (InstanceFight, nhánh "side" ~2147-2180)
- Tính `stay` khi lấy cfg (chỗ `P.cfg = wantCfg`): `cfg.stay == true` HOẶC mọi cặp điểm trong `cfg.pts` cách nhau <= 10 ô (`U().Dist`). Chỉ 1 điểm cũng là stay. Lưu `P.stay`, log 1 lần: `QB-12 pho ban stay=<true/false> (<so diem> diem)`.
  - Chú ý: Khuếch Trương dùng `P.ntdCfg` (5 điểm xa nhau) → tự ra false; không đụng logic đệ tử.
- Khi `P.stay`: ở điểm hiện tại (bán kính rad) KHÔNG đổi điểm vì "het quai 3s" hay "qua 60s"; chỉ đổi điểm khi `PbMobsNear(tx, ty, rad) == 0` liên tục `ModQBang.PB_WAIT_IDLE_MS` (60 s). Log `... - stay het quai 60s`.
- Khi không stay: điều kiện "het quai 3s" thành: hết quái 3 s VÀ nhân vật đứng yên > 2 s. Đứng yên: lưu `P.lastPx, P.lastPy, P.stillSince`; vị trí đổi > 0.5 ô thì `stillSince = nowMs`. "qua 60s" giữ nguyên.
- Nhánh "bỏ điểm không tới được" (goSince 45 s / stuck) giữ nguyên.

### F. Log mục 5
- Mỗi lần đổi mục tiêu trong phó bản: `Log("QB doi muc tieu ly do=" .. lyDo .. " sau=" .. ms .. " tu lan bam truoc, sid=" .. sid .. ", ten=", tenGame .. ", hp=" .. hp)` (tên game để ở tham số thứ 2 như các Log khác có tên tiếng Việt từ game).
- Mỗi 60 s trong phó bản: `QB-12 thong ke 60s: doi=<n> tb=<ms> khong_quai=<s>s` (số lần đổi mục tiêu, trung bình ms giữa 2 lần, số giây PbMobsNear == 0 quanh điểm). Reset bộ đếm sau mỗi lần ghi.

### G. Changelog
Thêm mục `### 45l. [QB-12] ...` vào CUỐI `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (sau 45j), cùng kiểu 45i: nguyên nhân N1/N4/N5/N6, sửa theo từng file, ghi rõ đợt 1 chưa làm 3.1/3.3, ghi chú quy tắc 1 CLAUDE.md (Core chưa có HP quái nên tạm Lua, đợt 3 làm `KL3D_ListMobs`).

## Cuối cùng
Ghi tóm tắt các chỗ đã sửa (file:dòng). Gặp chỗ spec không rõ hoặc mâu thuẫn với code → KHÔNG tự đoán ngoài brief, ghi vào mục "CÂU HỎI CHO CLAUDE" ở cuối câu trả lời.
