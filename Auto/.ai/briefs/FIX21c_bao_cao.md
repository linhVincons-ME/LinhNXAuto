# Báo cáo FIX-21c: Sửa các lỗi còn lại theo review 21/12

Phạm vi: chỉ đọc/tìm/sửa file theo `.ai/briefs/FIX21c_loi_con_lai.md`, không chạy lệnh terminal, không commit, không sửa `mod_che_duoc.lua` hay `dllmain.cpp`.

---

## A3. Đánh theo Key
- **`lua/kl3d_ui_helpers.lua`** (`KL3DUI.FightStep`, khoảng dòng 2067–2090):
  - **Trước:** tìm Key bằng `KL3DUI.NpcFind(KL3DUI.ToGame(keyName), x, y, 80)`, không log khi thiếu Key.
  - **Sau:** đổi sang `KL3DUI.PlayerFind(keyName, x, y, 80)` (hàm đã tự `ToGame` bên trong). Không thấy Key thì tiếp tục đánh như 1:1 và log 1 lần mỗi 60 s (`Ready("key_miss", nowMs, 60000)`): `ToGame("Key '" .. keyName .. "' không ở gần")`.
- **`src/KL3DAuto.Gui/AccountContext.cs`** (dòng 120–126):
  - Thêm `public bool NoGroupKeyLogged = false;`.
- **`src/KL3DAuto.Gui/MainForm.cs`**:
  - Thêm trường `_groupKeys` (`Dictionary<int, string>`) và mục menu `_miSetGroupKey` **"Đặt làm Key nhóm"** ở cuối `_lvMenu` (`BuildCharContextMenu`, dòng ~7472–7500; bật trong `OnCharMenuOpening` khi chọn đúng 1 nhân vật đã vào game).
  - `MenuSetGroupKey()`: lưu `_groupKeys[gNo] = acc.CharName`, ghi `group.key.<nhóm>=<Tên>` vào phần cấu hình chung của `KL3DAuto.ini` (`SaveSettings`, `LoadSettings`, `MigrateLegacy`) và log.
  - `FindGroupLeaderName(AccountContext self, int groupNo)`: trả tên Key đã đặt của nhóm; chưa đặt hoặc `self` chính là Key thì trả `string.Empty`.
  - Trong `TickAccount` (nhánh `DanhQuai`): khi `cfg.DanhTheoKey` bật mà nhóm chưa đặt Key (và nhân vật không phải Key), log 1 lần (`acc.NoGroupKeyLogged`) rồi chạy `FightStep` như 1:1. Bổ sung pop `KL3DUI._fightLog` khi `!string.IsNullOrEmpty(keyLeader)` để hiện log `"Key '...' không ở gần"`.
  - **Kiểm tra `_numGroup` trong `_controlKeys`:** `_numGroup` là trường `private NumericUpDown _numGroup` của `MainForm` (khởi tạo trong `BuildQuickBar` với `Value = 1`, trước `BuildControlKeyIndex`). `BuildControlKeyIndex()` duyệt mọi trường `NonPublic | Instance` kiểu `NumericUpDown` nên `_numGroup` **đã có sẵn** trong `_controlKeys` với khóa `"ui.numGroup"` và **không** nằm trong `_globalControls` → đã đọc/ghi theo từng nhân vật đúng cách, không cần thêm mới.

---

## A4. Tự thoát game khi xong ngày
- **`src/KL3DAuto.Gui/AccountContext.cs`** (dòng 121):
  - Thêm `public DateTime SoftExitRequestedAt = DateTime.MinValue;`.
- **`src/KL3DAuto.Gui/MainForm.cs`**:
  - `BuildMenu()` (dòng ~268–296): gắn `CheckedChanged` loại trừ lẫn nhau giữa `_mExitWhenQuestDone` và `_mResetAtMidnight` (tích cái này tự bỏ tích cái kia và log lý do). Trong `LoadSettings()`, nếu `.ini` cũ bật cả hai thì tự tắt `_mExitWhenQuestDone`.
  - `StopQuestBox()` (dòng ~6068–6112):
    - **Trước:** `doneDayReal` là `proc.Kill()` ngay, cờ chạy lại 00:05 chỉ giữ trong RAM.
    - **Sau:** lưu cờ chạy lại vào `acc.Settings` (`auto.reset0h.sm`, `auto.reset0h.tn`, `auto.reset0h.date`, và loại khỏi `CopyConfigFrom`). Khi `_mExitWhenQuestDone.Checked`, đọc lại `var afterCfg = ReadConfigForAccount(acc);`; nếu `afterCfg.AnyModuleOn` còn `true` thì chỉ log chưa thoát; nếu `false` thì gửi thoát mềm `proc.CloseMainWindow()`, đặt `acc.SoftExitRequestedAt = DateTime.Now`, đặt `acc.DisconnectAlarmed = true` và log.
  - `TickAccount()` (dòng ~5546–5566 & ~5804–5856):
    - Kiểm `acc.SoftExitRequestedAt`: sau ≥ 10 s mà tiến trình chưa thoát mới `proc.Kill()` và log (không chặn luồng UI).
    - Mục 12c (Reset 00:05): đọc/ghi bền qua `acc.Settings` (`auto.reset0h.sm`, `auto.reset0h.tn`, `auto.reset0h.date`) nên tắt mở lại Auto vẫn giữ cờ.

---

## A5. Tự đổi Pet
- **`lua/kl3d_ui_helpers.lua`** (`KL3DUI.AutoSwitchPet`, dòng ~4130–4225):
  - **Trước:** gọi `Pet:Go_Relax(cur)` rồi `Pet:Go_Fight(nextIdx)` liền nhau không chờ; nếu hỏng thì lần sau `ActivePetIndex() < 0` trả `NO_ACTIVE` mãi.
  - **Sau:** chuyển thành máy trạng thái `KL3DUI._petSw = { phase, from, to, at, tries }`, kiểm tra trước khi kiểm `Ready` và `ActivePetIndex() < 0`:
    1. Bắt đầu: `Go_Relax(cur)`, đặt `phase = "RELAX"`.
    2. `RELAX`: chờ ≥ 3 s → gọi `Go_Fight(to)`, đặt `phase = "FIGHT", tries = 1`.
    3. `FIGHT`: nếu `ActivePetIndex() == to` → xong (`SWITCHED|from->to`); nếu chưa, chờ mỗi 5 s gọi lại `Go_Fight(to)` tối đa 3 lần; quá 3 lần vẫn hỏng → hoàn tác `Go_Fight(from)`, log và trả `"SWITCH_FAIL"`.
- **`src/KL3DAuto.Gui/MainForm.cs`** (12e, dòng ~5795): log thêm khi Lua trả `"SWITCH_FAIL"`.

---

## B1. Trị liệu / sửa đồ
- **`lua/kl3d_ui_helpers.lua`** (`KL3DUI.HealAndRepairAtCity`, dòng ~4015–4089):
  - **Trước:** gọi `RepairAll` không kiểm `IsNpcShopOpen` và không giãn nhịp; đi bằng `AutoRunToTarget`; `NO_NPC` không log chẩn đoán.
  - **Sau:**
    - Chỉ gọi `RepairAll` khi `IsNpcShopOpen()` là `true`/`1`, cách lần trước ≥ 60 s (`Ready("city_repair", nowMs, 60000)`), và `CheckRepairNeeded() > 0`.
    - Đi tới NPC bằng `GAutoAdapter.MoveTo(h.x, h.y, sc, nowMs, 3)` (dự phòng `AutoRunToTarget` nếu chưa nạp adapter).
    - Theo dõi `KL3DUI._healNoNpc = { scene, count, skip }`: `NO_NPC` 3 lần liên tiếp ở một thành thì log 1 dòng kèm tối đa 15 NPC gần từ `KL3DUI.ListNpcs()`, rồi đánh dấu `skip = true` cho thành đó tới khi đổi map.
- **`src/KL3DAuto.Gui/MainForm.cs`** (12d, dòng ~5780):
  - **Trước:** `string.IsNullOrEmpty(acc.ModuleStatus)`
  - **Sau:** `!cfg.AnyModuleOn` (và gọi `EnsureAutoLuaLoaded(acc)` khi cần trị liệu để có `GAutoAdapter.MoveTo`).

---

## B2. Triệu tập
- **`src/KL3DAuto.Gui/AccountContext.cs`** (dòng 122–125):
  - Thêm `SummonMap = -1`, `SummonX`, `SummonY`, `SummonUntil`.
- **`src/KL3DAuto.Gui/MainForm.cs`**:
  - `SummonGroupToLeader()` (dòng ~7666–7698): bỏ điều kiện `|| theo` (chỉ đặt đích cho acc cùng nhóm `accGroup == leaderGroup`), đặt `SummonMap/X/Y` và `SummonUntil = DateTime.Now.AddMinutes(3)`.
  - `TickAccount()` (dòng ~5590–5626): còn hạn thì `summoning = true`, `EnsureAutoLuaLoaded`, `StopFightIfNeeded`, gọi `GAutoAdapter.MoveTo(x, y, sc, now, 3)` mỗi 3 nhịp, tạm bỏ qua nhánh `FightStep` (`&& !summoning`). Khi trả `ARRIVED` hoặc hết hạn 3 phút thì xoá đích và log.
  - `SwitchProfile()` (dòng ~3208): xoá trạng thái triệu tập khi đổi nhân vật.

---

## B3. Gom quái
- **`lua/kl3d_ui_helpers.lua`** (`KL3DUI.FightStep`, dòng ~2124–2165):
  - **Trước:** nằm trước kiểm `outside` và `prioTok/ignTok`, gọi `KL3DUI.SelectTarget` (không tồn tại), không lọc quái chết/pet/Bỏ qua/tầm/bán kính, không xếp thứ tự.
  - **Sau:** dời xuống **sau** kiểm `outside` và chỗ tính `prioTok/ignTok`. Lọc: `m.sid > 0`, không chết (`not IsMobDeadLocal(m)`), không phải pet mình (`not petSkip[m.name]`), `Dist(x, y, m.x, m.y) <= searchRad`, nếu `useRadius and radius > 0` thì `Dist(m.x, m.y, trainX, trainY) <= radius`, không khớp `ignTok`. Xếp theo `PrioRank` (ưu tiên lên đầu) rồi khoảng cách tăng dần. Chọn mục tiêu bằng `Player:TalkToNpc(pick.sid)`.

---

## B4. Scene 184 (Lôi đài, bỏ Mạn Đà = 184)
- **`lua/gauto_adapter.lua`**:
  - Bỏ `GAutoAdapter.MON_PHAI[184]` (ghi chú chờ Sandy xác minh).
  - Trong `UseDichTram`: đánh dấu `D.pending.isManDa` khi bấm `script == 990010, opt == 9` hoặc dòng có chữ `"mạn đà"`. Trong `OnSceneChanged`: nếu `D.pending.isManDa` thì log `"[MP] Man Da scene = " .. tostring(curSc)`.
- **`lua/kl_map_graph.lua`**: bỏ `{ 184, 143, 159, "U Thảo" }` trong `KLMapGraph.Npcs`.
- **`lua/modules/kl_quest.lua`**: `KLQuest.MENPAI_MAP[12] = -1`; `MySectMap()` trả `nil` nếu `sc == nil or sc < 0`.
- **`lua/modules/mod_ac_tac_ac_ba.lua`**: `MENPAI_MAP[12] = -1`; `SECT_KEYS` Mạn Đà đặt `map = -1` (bỏ qua khi hệ thống báo); `StepAcBaOutside` dừng trả `"ATAB_AB_KHONG_RO_MAP"` khi `not sect or sect < 0`.
- **`lua/modules/mod_su_mon.lua`**: bỏ `GIVER[184]`, đặt `SECT[12].sc = -1`, bỏ `SRV[592]` (và đặt `ModSuMon.SERVER_SCENE[592] = nil`), đặt `SECT_NAME_SCENE["man da"] = nil` và `"man da son trang" = nil`; `SECT_BY_SC` chỉ nạp khi `info.sc >= 0`; `Step` dừng với `Stop("KHONG_RO_MAP")` khi không rõ scene/phái.

---

## B5. Core/Lua nhúng
- **`src/KL3DAuto.Gui/MainForm.cs`** (`IsPackagedRuntime`, `ResolveCoreDllPath`, `FindLuaDir`, dòng ~2355–2410):
  - **Logic mới (`IsPackagedRuntime()`):** chỉ trả `true` khi **đồng thời**:
    1. `!string.IsNullOrEmpty(EmbeddedRuntime.RuntimeDir)` (exe là bản đóng gói đã giải nén payload), **VÀ**
    2. Cạnh exe (`AppDomain.CurrentDomain.BaseDirectory`) **không có** `KL3DAuto.Core.dll`, **VÀ**
    3. `..\lua\kl3d_ui_helpers.lua` **không tồn tại**.
  - Khi `IsPackagedRuntime() == true`: `ResolveCoreDllPath` và `FindLuaDir` ưu tiên bản nhúng (`EmbeddedRuntime.CoreDllPath` / `EmbeddedRuntime.LuaDir`).
  - Khi chạy `bin\KL3DAuto.Gui.exe` (`IsPackagedRuntime() == false`): ưu tiên `bin\KL3DAuto.Core.dll` và `..\lua` (rồi `lua\`) như trước, bản nhúng chỉ làm dự phòng cuối.

---

## B6. Sắp túi
- **`lua/kl3d_ui_helpers.lua`** (`KL3DUI.PackUpBag(force, nowMs)`, dòng ~3960–3989): bỏ `os.clock()`, giãn nhịp 60 s (`60000 ms`) theo `nowMs`.
- **`src/KL3DAuto.Gui/MainForm.cs`**: truyền `now` ở mục 12b (`TickAccount`) và `NowMs()` ở `MenuPackUpBags`.

---

## C1, C2, C7, C9 & VER
- **C1 (`lua/modules/mod_su_mon.lua`, `TalkGiver`, dòng ~870):** đổi `local px, py = ui and ui.GetPos and ui.GetPos() or 0, 0` thành `local px, py = 0, 0; if ui and ui.GetPos then px, py = ui.GetPos() end`.
- **C2 (`lua/modules/mod_su_mon.lua`, dòng ~270 & ~405):** dựng bảng tra `SECT_SCRIPTS` một lần từ `ModSuMon.SECT[*].script`; `FindSM` kiểm `SECT_SCRIPTS[m.id]` thay cho dải `229000..229035`.
- **C7 (`src/KL3DAuto.Gui/MainForm.cs`, `SplitGameWindows`, dòng ~7623):** thêm `else if (targets.Count > cols * rows) rows = (int)Math.Ceiling((double)targets.Count / cols);`.
- **C9 (`lua/modules/mod_su_mon.lua`):** xóa ghi chú cũ `"Ghi chú phái mới (chưa làm vì chỉ chơi Tinh Túc)..."`.
- **VER (`lua/modules/mod_su_mon.lua`, dòng 33):** đổi `ModSuMon.VER` thành `"SM-12 (21/12)"`.

---

## CÂU HỎI CHO CLAUDE
Không có điểm vướng mắc chặn. Ghi chú nhỏ cần build & kiểm chứng khi chạy thật:
1. Cần chạy `luachk` kiểm tra cú pháp Lua 5.0.1 cả 6 file Lua đã sửa và build lại `KL3DAuto.Gui.exe`.
2. B4: khi Sandy bấm Dịch trạm → "Môn Phái - Mạn Đà" (opt 9), log `[MP] Man Da scene = <id>` sẽ hiện khi nhân vật chuyển sang map Mạn Đà (nếu đi qua `GAutoAdapter.UseDichTram`). Nếu muốn bắt cả trường hợp Sandy bấm tay trên game không qua `UseDichTram`, cần thêm 1 hook nhẹ ở ngoài `OnSceneChanged`.
