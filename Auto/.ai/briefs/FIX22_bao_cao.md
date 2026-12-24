# Báo cáo FIX-22: 8 lỗi tái diễn trong log 22–24/12

Ngày: 25/12/2026
Phạm vi sửa: chỉ các file trong `.ai/fix22/` (`gauto_adapter.lua`, `modules/mod_q_bang.lua`, `modules/mod_ky_nang_song.lua`, `modules/mod_thuong_nhan.lua`, `modules/mod_tang_bao_do.lua`, `MainForm.cs`). Không sửa `lua/`, `src/`, `bin/`, không chạy lệnh terminal/git.

## Chi tiết từng mục đã sửa

### Mục 1 — Ra Thành Bang (`modules/mod_q_bang.lua`)
- `ExitCandidates`: lọc bỏ khỏi `near` các tên có trong `U().MyPetNames()` (nếu có hàm).
- Thêm `ModQBang._ExitNext(E)`: tăng `E.ci` và xoá `talkAt`, `openAt`, `menu`, `noRow`, `missAt`, `talkFail`.
- `ExitCity`:
  - Kiểm tra `E.waitUntil` ở đầu mục 2 (NPC), trả `"CHO_VONG_RA_THANH"` trong lúc nghỉ 5 s giữa các vòng.
  - Khi `NpcFind(c.name, c.x, c.y, 4)` nil: thử lại bán kính 10; vẫn nil thì đặt `E.missAt`, chờ tối đa 10 s (trả `"CHO_NPC_RA_THANH"`) mới chuyển NPC kế. Thấy NPC thì xoá `E.missAt`.
  - Đặt `E.talkAt = nowMs` khi `NpcTalk` trả `why == "OK"` (hoặc `okt`). Khi hộp thoại đang mở mà `E.talkAt` nil và `(E.menu or 0) == 0`: đóng hộp, xoá `E.openAt`, ghi log 1 lần "đóng hộp thoại lạ", trả `"DONG_HOP_LA"`.
  - Nhánh không có dòng ra thành (`THU_NPC_KHAC`): đóng hộp, xoá `E.talkAt/openAt/menu` và nói lại tối đa 3 lần (`E.noRow`, trả `"NOI_LAI"`), lần 3 mới chuyển `E.ci + 1`.
  - Hết danh sách (`not c`): thử tối đa 3 vòng (`E.round` 0 -> 1 -> 2), nghỉ 5 s (`E.waitUntil`) rồi quét lại; hết 3 vòng mới dừng như cũ.

### Mục 1b — Cảnh báo sai `expectScene` (`gauto_adapter.lua`)
- `GAutoAdapter.MoveTo`:
  - Khi đặt `mv.expectScene` (nhánh `mv.hopKey ~= hk`), lưu thêm `mv.expectFrom = p.SceneID`, `mv.expectDest = destScene`, `mv.expectAt = nowMs`.
  - Khi đổi map: chỉ in cảnh báo khi `mv.expectFrom == mv.lastScene`, `mv.expectDest == destScene`, `nowMs >= mv.expectAt`, `nowMs - mv.expectAt < 60000` và `p.SceneID ~= destScene`. Xoá cả 4 biến (`expectScene`, `expectFrom`, `expectDest`, `expectAt`) khi đổi map.

### Mục 2 — Kỹ Thuật 600014 bị cắt "15 phút" (`modules/mod_q_bang.lua`)
- Chỗ khởi tạo State đầu file và `Stop`: xoá `lastDone`.
- `StepInner`:
  - Đổi điều kiện Q mới thành `m.memo ~= st.lastMemo or (st.lastDone and not m.done)`, luôn cập nhật `st.lastDone = m.done and true or false` sau khối này.
  - Khi `m == nil`: xoá `st.lastMemo = nil` và `st.lastDone = nil`.
  - Khi đang trong phó bản (`InInstance(scene)`) và `st.lastHpAt` trong 30 s gần nhất: nâng ngưỡng cắt từ 15 phút lên trần cứng 30 phút (1800000 ms).

### Mục 3 — Trồng trọt dừng mà GUI không bỏ tích (`MainForm.cs`, `modules/mod_ky_nang_song.lua`)
- `MainForm.cs` (cạnh nhánh `CD_XONG`/`CD_DUNG_`): thêm xử lý `if (st != null && st.StartsWith("TT_DUNG")) StopQuestBox(acc, _cboxTrongTrot, "ModKyNangSong", "Trồng trọt", st, "ModKyNangSong.Config.TrongTrot = false");` (giữ nguyên Khai khoáng / Hái dược chạy kèm).
- `modules/mod_ky_nang_song.lua` (`StepTrongTrot`): lưu `tt.lastStepAt = nowMs` sau phép so sánh; đầu hàm nếu `tt.stopped` và có `tt.lastStepAt` và (`nowMs < tt.lastStepAt` hoặc cách > 3000 ms) thì gọi `ModKyNangSong.ResetTrongTrotTam()` và ghi log "tích lại, chạy tiếp".

### Mục 4 — Thương Nhân nhận phiếu thất bại (`modules/mod_thuong_nhan.lua`)
- `ResetTam`, `StartGo`, `StartBack`: xoá thêm `nhanRound`, `nhanWaitUntil`.
- Thêm `ModThuongNhan._LogNhanOpts()` (log tối đa 6 dòng text + script/opt từ `NpcOptions`) và `ModThuongNhan._NhanRoundFail(st, nowMs, why)` (tối đa 3 vòng, mỗi vòng hỏng thì đóng hộp, xoá `nhanPending/nhanTry/nhanMiss`, chờ 20 s trả `"TN_CHO_NHAN_LAI"`; đủ 3 vòng mới đặt `nhanFailStop`).
- `TraPhieu` và `ModThuongNhan.Step`:
  - Đổi mọi mã dừng hẳn sang tiền tố `TN_DUNG_`: `TN_DUNG_NHAN_PHIEU_THAT_BAI`, `TN_DUNG_TRA_PHIEU_THAT_BAI`, `TN_DUNG_KHONG_MO_SHOP`, `TN_DUNG_KHONG_BAN_DUOC`.
  - Nhận được phiếu (`noteSlot ~= nil`): xoá `nhanRound`, `nhanWaitUntil`.
  - Đầu `Step` (khi `cfg.Enabled`): nếu `st.lastStepAt` tồn tại và (`nowMs < st.lastStepAt` hoặc cách > 3000 ms) và có cờ dừng đang bật thì xoá các cờ dừng, `nhanRound/nhanWaitUntil/nhanTry/nhanMiss/nhanPending`, `shopFailRounds = 0` và gọi `ResetSellState(st)`. Không lưu `lastStepAt` ra file.

### Mục 5 — Tàng Bảo Đồ 229020 tìm quái (`modules/mod_tang_bao_do.lua`)
- Đổi `ModTangBaoDo.TIM_QUAI_MS = 360000` (6 phút) và thêm `ModTangBaoDo.TIM_QUAI_MAX_MS = 1200000` (trần cứng 20 phút).
- Thêm `ModTangBaoDo._IsDoatBaoMob`, `ModTangBaoDo._FindDoatBaoMob`, `ModTangBaoDo._ReadSelfHp`.
- `ModTangBaoDo._PatrolAround`: thêm tham số `radius` (mặc định 10).
- `ModTangBaoDo._ClearQuestRun` và 2 chỗ bắt đầu dùng lệnh trong `StepQNgoGioi`: xoá/khởi tạo các biến mới (`v5AtUse`, `summoned`, `summonedAt`, `lastDoatBaoAt`, `doatBaoHpSid/Val/At`, `reUseLogAt`, `lastSelfHp`, `selfHpDropAt`). Nhánh không thấy lệnh sau 3 lần đặt `summoned = true`.
- `StepQNgoGioi` (nhánh `st.cmdUsedAt`):
  - Xác định `st.summoned = true` khi `vars[5] ~= st.v5AtUse`, hoặc thấy quái sống chứa "đoạt bảo" mới trong 40 ô, hoặc >= 5 s lệnh không còn trong túi.
  - Chưa `summoned`: dùng lại lệnh bất kể `everSawNewMob` (lần đầu >= 5 s, các lần sau giãn cách 8 s), dừng đánh, xuống ngựa, lệch 1–2 ô trong bán kính `arriveR`, log tối đa 1 dòng/30 s; giữa hai lần dùng chỉ đánh tự vệ khi máu mình tụt (hoặc quái trong 8 ô nếu không đọc được máu).
  - Đã `summoned`: ưu tiên quái chứa "đoạt bảo" gần nhất trong 60 ô (bỏ pet mình), cập nhật `doatBaoHpAt` khi hp quái giảm; nếu > 90 s không thấy quái "đoạt bảo" thì `_PatrolAround` với bán kính 25 ô.
  - Giới hạn 6 phút từ mốc muộn nhất trong (`cmdUsedAt`, `summonedAt`, `doatBaoHpAt`), trần cứng 20 phút từ `cmdUsedAt`; câu log hủy ghi rõ `summoned=`, `v5`, lệnh còn/hết.

### Mục 6 — Xuống ngựa timeout (`gauto_adapter.lua`)
- `GAutoAdapter.Ride` (chỉ nhánh `want == false`):
  - Theo dõi `R.sceneSeen`/`R.sceneAt` từ `ui.GetScene()` và `R.mountOkAt` lúc "Len ngua => OK". Trong 1200 ms sau đổi map hoặc 800 ms sau lên ngựa OK: trả `"CASTING"`, chưa bấm.
  - Hết 1500 ms lần thử 1 vẫn cưỡi: lần thử 2 dùng `GAutoAdapter.DispelRide()` (`Player:DispelBuffByIndex`, có chú thích lý do) và chờ thêm 1500 ms.
  - Chỉ ghi log lỗi khi cả 2 cách đều hỏng, đặt `R.dmFailUntil = nowMs + 3000` (nghỉ 3 s) và trả `"READY"` để không khoá module.

### Mục 7 — Dịch trạm không thấy NPC (`gauto_adapter.lua`)
- `DtNext`: xoá thêm `D.waitNpcAt = nil`.
- `GAutoAdapter.UseDichTram`: sau 3 s chờ vẫn không khớp tên, trước khi gọi `DtNext`, tìm NPC gần `(c.x, c.y)` nhất trong 5 ô (có tên, không thuộc `ui.MyPetNames()`, không chứa "đệ tử"). Thấy thì dùng luôn và log 1 lần/cạnh (tên thật + toạ độ + thay cho tên cũ); không thấy ai thì log tối đa 8 NPC trong 16 ô rồi mới `DtNext`. Không sửa bảng `DICH_TRAM`/`MON_PHAI`.

### Mục 8 — Hộ tống Khuếch Trương (`modules/mod_q_bang.lua`)
- Thêm `ModQBang._LiveBadNear(x, y, r, nowMs)`, `ModQBang._TryUnlockBadSid(P, st, mob, nowMs)` (tối đa 1 lần xoá / 5 s mỗi sid), và `ModQBang._KtBoPhoBan(chu, m, nowMs, why)`.
- `InstanceFight`:
  - Trong nhánh hộ tống (`rescueQ and P.detuTalkAt`) và nhánh chưa nói (`elseif escortNpc`): nếu `mobNear == 0` mà có quái sống bị `badSid` trong 12 ô quanh đệ tử thì gỡ `badSid` (tối đa 1 lần / 5 s) và gọi `Fight` tại vị trí con quái (rad 10).
  - Đặt `P.detuEscorted = true` khi bấm dòng 600026/2; nếu sau đó nói lại mà `NpcTalk` trả `TU_CHOI` thì khôi phục trạng thái hộ tống (`detuTalkAt`, `detuMoved`, `detuStopSince`, `detuLastMovePos`, `detuAskAt = nil`).
  - Log "không thấy đệ tử" chỉ in khi mất dấu liên tục > 5 s (`P.detuLostAt`, `P.detuLostLogged`).
  - Thay cả 4 chỗ `Stop("KT_DE_TU_KHONG_CHAY")` và chỗ `Stop("KT_DUNG_YEN")` bằng `ModQBang._KtBoPhoBan(...)` và đảm bảo trả lại `gc.RideDist = oldRide` ở mọi nhánh.

## Lượt 2 (sửa theo review R1–R5)

### R1 — Gỡ `badSid` có tác dụng & giới hạn 12 lần (`modules/mod_q_bang.lua`)
- Thêm `ModQBang._BadExhausted(P, sid)` trả `true` khi `P.badUnlockN[sid] > 12`.
- Sửa `ModQBang._TryUnlockBadSid`: khi gỡ, nếu `st.lastHpSid == mob.sid` thì xoá `st.lastHpSid`, `st.lastHpVal`, `st.lastHpAt`; đếm `P.badUnlockN[sid]` kèm máu `P.badUnlockHp[sid]` (máu giảm so với lần gỡ trước thì đếm lại từ 1); quá 12 lần không giảm máu thì thôi không gỡ và trả `false`.
- `ModQBang._LiveBadNear`: bỏ qua các sid đã `_BadExhausted`.

### R2 — Không đi nói với đệ tử giữa hai lần gỡ & giữ tâm đánh (`modules/mod_q_bang.lua`)
- Thêm `ModQBang._GetBadFocusMob(P, escortNpc)`: trả về quái `P.badFocusSid` nếu còn sống, chưa exhausted và trong 15 ô quanh đệ tử; ngược lại xoá `P.badFocusSid`.
- `InstanceFight`:
  - Nhánh hộ tống (`rescueQ and P.detuTalkAt`): có `cand` chưa `_BadExhausted` nhưng chưa tới hạn gỡ 5 s -> đặt `P.detuStopSince = nowMs`, lưu `P.badFocusSid = cand.sid` và coi như `badMobHT = cand`, `mobNearHT = 1`. Khi có `badMobHT` hoặc `ModQBang._GetBadFocusMob(P, escortNpc)` thì gọi `Fight` với tâm là vị trí con quái đó (rad 10).
  - Nhánh chưa nói (`elseif escortNpc`): có `cand` chưa exhausted (kể cả chưa tới hạn 5 s) thì lưu `P.badFocusSid = cand.sid`, luôn `Fight` quanh con đó và return; ở nhánh dọn quái trước khi nói cũng ưu tiên tâm `ModQBang._GetBadFocusMob(P, escortNpc)`.

### R3 — `ExitCity` giữ `round` sau 300 s & giới hạn `near` (`modules/mod_q_bang.lua`)
- `ExitCandidates`: giới hạn danh sách `near` lấy tối đa 3 NPC gần nhất.
- `ExitCity`: khi tạo lại `E` vì quá 300 s trên cùng `scene`, giữ lại `round = oldE.round`.

### R4 — Đếm NPC dịch trạm từ chối / lỗi (`gauto_adapter.lua`)
- `DtNext` và chỗ khởi tạo `D` đầu `UseDichTram`: đặt `D.rejects = 0`.
- `GAutoAdapter.UseDichTram`: khi `NpcTalk` trả `why == "OK"` thì đặt `D.rejects = 0`; khi `why == "TU_CHOI"` hoặc `why == "ERR"` thì tăng `D.rejects`, đủ 3 lần thì đặt `D.rejects = 0`, gọi `DtNext(D, "NPC tu choi noi chuyen")` và trả `"DT_KHONG_MO_DUOC"`.

### R5 — Dùng lại lệnh ngay tại chỗ khi điểm lệch không đi tới được (`modules/mod_tang_bao_do.lua`)
- `StepQNgoGioi` (nhánh chưa `summoned`): khi đã trong `arriveR` quanh `(pt.x, pt.z)` và `useElapsed >= reUseGap + 6000`, hoặc `MoveTo` trả `"KET_CUNG"` (gọi `ResetStuck` nếu có), thì dùng Trừng ác lệnh ngay tại chỗ thay vì đi tiếp.
- **R6 (lượt 3, `modules/mod_tang_bao_do.lua` / `StepQNgoGioi`)**: chỉ gọi `FindBagItemByDefId` khi `not st.summoned`; khi đã `summoned` chỉ quét 1 lần trong nhánh hủy Q để ghi `detail`.

## CÂU HỎI CHO CLAUDE

Không có điểm chưa rõ; cả 5 mục R1–R5 đều đã triển khai đúng spec, tuân thủ Lua 5.0.1 và kiểm tra đồng hồ lùi.
