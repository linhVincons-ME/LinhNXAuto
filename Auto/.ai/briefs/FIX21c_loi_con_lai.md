# FIX-21c: Sửa các lỗi còn lại theo review 21/12

KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit. Báo cáo: `.ai/briefs/FIX21c_bao_cao.md` (liệt kê từng mục: file:dòng, trước/sau; mục "CÂU HỎI CHO CLAUDE" nếu không chắc). Changelog: mục "FIX-21c (21/12)" cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
Đọc trước: `SUA_LOI/2026-12-21_REVIEW_RA_SOAT_CODE_21_12.md` (mã mục A/B/C) và `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md` mục 3. FIX-21a đã thêm `KL3D_FindPlayer` / `KL3DUI.PlayerFind`; FIX-21b đã làm lại Chế Dược (không đụng lại phần đó).

## A3 Đánh theo Key
- Lua `KL3DUI.FightStep`: tìm Key bằng `KL3DUI.PlayerFind(keyName, x, y, 80)` thay cho `NpcFind`. Không thấy thì đánh như 1:1, và log 1 lần mỗi 60 s "Key '<tên>' không ở gần".
- C#: thêm mục menu chuột phải danh sách nhân vật **"Đặt làm Key nhóm"** (thêm cuối menu `_lvMenu`). Mục này lưu `group.key.<số nhóm>=<Tên nhân vật>` vào phần cấu hình chung, theo nhóm của nhân vật đó. `FindGroupLeaderName` trả đúng tên Key của nhóm; chưa đặt thì trả rỗng, và FightStep chạy như 1:1 (log 1 lần). Nhân vật chính là Key thì không theo ai.
- Trả lại mặc định "Nhóm số" về giá trị cũ là 4? **Không.** Giữ 1, nhưng đọc và ghi "Nhóm số" theo nhân vật. Kiểm `_numGroup` có trong `_controlKeys` (lưu theo nhân vật); nếu không có thì thêm đúng cách, và ghi trong báo cáo.

## A4 Tự thoát game khi xong ngày
- Trong `StopQuestBox`: sau khi bỏ tích ô vừa dừng, đọc lại cấu hình của **đúng nhân vật đó**. Chỉ thoát khi không còn module nào bật (`AnyModuleOn == false`).
- Thoát mềm: `proc.CloseMainWindow()`. Sau 10 s mà tiến trình chưa thoát mới `Kill()` (dùng timer hoặc kiểm ở nhịp sau, không chặn luồng UI). Log từng bước.
- "Tự thoát" và "Tự chạy lại 00:05" loại trừ nhau: tích cái này thì bỏ tích cái kia và log lý do.
- Cờ chạy lại SM/TN lưu vào `acc.Settings` (khoá `auto.reset0h.sm`, `auto.reset0h.tn`, `auto.reset0h.date`) để mở lại Auto vẫn còn.

## A5 Tự đổi pet
- `KL3DUI.AutoSwitchPet` thành máy trạng thái (`KL3DUI._petSw = {phase, from, to, at, tries}`): thu pet cũ → chờ ≥ 3 s → `Go_Fight(to)`, kiểm `ActivePetIndex() == to`, thử tối đa 3 lần cách 5 s. Vẫn hỏng thì `Go_Fight(from)` và trả `SWITCH_FAIL`. Khi đang ở giữa chừng mà `ActivePetIndex() < 0` thì không trả `NO_ACTIVE` dừng hẳn.

## B1 Trị liệu / sửa đồ
- `RepairAll` chỉ khi shop NPC đang mở (`IsNpcShopOpen`, giống code helpers khoảng dòng 2752) và cách lần trước ≥ 60 s.
- Đi tới NPC trị liệu bằng `GAutoAdapter.MoveTo(x, y, scene, nowMs, 3)` thay cho `AutoRunToTarget`.
- C# 12d: thay điều kiện `string.IsNullOrEmpty(acc.ModuleStatus)` bằng `!cfg.AnyModuleOn`.
- Toạ độ và tên NPC trị liệu chưa kiểm chứng: không thấy NPC (`NO_NPC`) 3 lần liên tiếp ở một thành thì log 1 dòng có `KL3DUI.ListNpcs()` gần đó (tối đa 15 tên) để Claude sửa bảng, rồi thôi thử ở thành đó tới khi đổi map.

## B2 Triệu tập
- C#: `AccountContext` thêm `SummonMap/SummonX/SummonY/SummonUntil`. Nút Triệu tập chỉ đặt đích cho acc **cùng nhóm** (bỏ điều kiện "đang Tự theo"), hạn 3 phút.
- Trong vòng nhịp của từng acc: còn hạn thì gọi `GAutoAdapter.MoveTo(x, y, sc, now, 3)` mỗi 3 nhịp, tạm không chạy FightStep. Kết quả `ARRIVED` hoặc hết hạn thì xoá đích và log.

## B3 Gom quái
- Không có `KL3DUI.SelectTarget`. Chọn mục tiêu bằng `Player:TalkToNpc(mob.sid)` như nhánh Ưu tiên đang làm.
- Danh sách gom: bỏ quái chết, pet của mình và quái khớp Bỏ qua (`MatchAny(GL(name), ignTok)`). Chỉ lấy quái cách nhân vật ≤ Tâm đánh, và nếu bật bán kính thì cách tâm bãi ≤ bán kính. Xếp theo khoảng cách; quái khớp Ưu tiên lên đầu. Đặt đoạn gom **sau** chỗ tính `prioTok/ignTok` và kiểm ra khỏi bãi.

## B4 Scene 184
- 184 là Lôi đài (SoDoMap). Bỏ Mạn Đà = 184 ở: `GAutoAdapter.MON_PHAI[184]`, `KLMapGraph.Npcs` dòng U Thảo, `KLQuest.MENPAI_MAP[12]`, `ModAcTacAcBa.MENPAI_MAP[12]` và SECT_KEYS Mạn Đà, `ModSuMon.GIVER[184]`, `ModSuMon.SECT[12].sc`, `SRV[592]`, `SECT_NAME_SCENE["man da..."]`.
- Mạn Đà để "chưa rõ scene" (`-1`, ghi chú "chờ Sandy xác minh"). Code SM/AT-AB gặp phái hoặc scene chưa rõ thì dừng với lý do `KHONG_RO_MAP`, không chạy về map sai.
- Dịch trạm vẫn bấm được dòng "Môn Phái - Mạn Đà" (opt 9) nếu code đi theo chữ. Khi tới nơi sau khi bấm dòng đó, log `"[MP] Man Da scene = <GetScene()>"` để Claude điền.

## B5 Core/Lua nhúng
- `ResolveCoreDllPath` và danh sách thư mục Lua: chỉ ưu tiên bản nhúng khi exe đang chạy **là** bản đóng gói (`EmbeddedRuntime.RuntimeDir` khác rỗng **và** cạnh exe không có `KL3DAuto.Core.dll` / `..\lua`). Chạy `bin\KL3DAuto.Gui.exe` thì dùng `bin\` và `lua\` như trước. Ghi rõ logic trong báo cáo.

## B6 Sắp túi
- `KL3DUI.PackUpBag(force, nowMs)`: giãn nhịp bằng `nowMs` (60 s), bỏ `os.clock`. Sửa 2 chỗ gọi trong C# để truyền `now`.

## C1, C2, C7, C9
- C1 `mod_su_mon.lua` TalkGiver: `local px, py = 0, 0; if ui and ui.GetPos then px, py = ui.GetPos() end`.
- C2 `FindSM`: chỉ nhận id có trong `ModSuMon.SECT[*].script` (dựng bảng tra một lần), thay cho dải 229000-229035.
- C7 Split View: nếu `targets.Count > cols*rows` thì `rows = ceil(count/cols)`.
- C9 Xoá ghi chú cũ "Ghi chú phái mới (chưa làm vì chỉ chơi Tinh Túc)" trong `mod_su_mon.lua`.
- Đổi `ModSuMon.VER` thành `"SM-12 (21/12)"`.

## Phạm vi file
- Sửa: `lua/kl3d_ui_helpers.lua`, `lua/gauto_adapter.lua`, `lua/kl_map_graph.lua`, `lua/modules/kl_quest.lua`, `lua/modules/mod_ac_tac_ac_ba.lua`, `lua/modules/mod_su_mon.lua`, `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (thêm mục cuối).
- Tạo: `.ai/briefs/FIX21c_bao_cao.md`.
- Không sửa `mod_che_duoc.lua`, `dllmain.cpp` hay file khác.
- Lua 5.0.1: không `#`, `%`, `gmatch/match`, `...`, `s:method()`; không `\` trong chuỗi.
