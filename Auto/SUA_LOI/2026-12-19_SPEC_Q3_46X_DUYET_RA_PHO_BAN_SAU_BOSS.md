# SPEC 46x: Q3 Tô Châu chỉ bấm duyệt ra phó bản khi đã xong boss + bọc, hoặc người kéo đã ra

- Ngày: 2026-12-19. Yêu cầu Sandy 15:51: "khi ra thì cần ấn duyệt để chuyển cảnh, nhưng có những lúc auto của người kéo vô tình kéo đúng ra chỗ ra nhưng đoạn đó không cần duyệt, vậy thì auto chỉ duyệt khi đã tiêu diệt xong boss, bọc đồ đã nhặt (nếu có), hoặc đã có người kéo ra ngoài thì là xong."
- Phân tích: Claude (chỉ đọc). Code: agy. Mã changelog: 46x (46w đang do phiên GHOST-01 làm dở).

## 1. Nguyên nhân
| Chỗ | Hành vi hiện tại |
|---|---|
| `src/KL3DAuto.Gui/MainForm.cs:5063-5065` (bước 12 "Tự đồng ý chuyển cảnh") | Cứ 12 nhịp gọi `DoConfirm()` của game cho **mọi** nhân vật, **không có điều kiện**. Menu `_mAutoConfirmScene` ("Tự bấm đồng ý chuyển cảnh", `MainForm.cs:345`) mặc định **bật**; ô "Tự bấm bảng đồng ý" (`MainForm.cs:1770`) là cùng một ô. |
| `MainForm.cs:5055-5061` (bước 11 "Theo sau" / Theo đội trưởng) | Thành viên ở chế độ đi theo (`SendAgreeTeamFollow`), nên khi auto của người kéo chạy qua vùng cổng ra (scene 80, vùng 8..13 x 19..24) thì thành viên cũng bị kéo vào vùng, hộp duyệt chuyển cảnh hiện ra. |
| `lua/modules/mod_q12_to_chau.lua:701-722` (B0 của `StepNhanTra`) | Trong phó bản khi Q3 chưa xong thì chỉ trả `Q12_TRONG_PB_CHO`, không chặn gì. Q3 không có chỗ nào tự bấm duyệt; người bấm là bước 12 ở GUI. |
| `mod_q12_to_chau.lua:563-686` (46n `StepQ3RaPhoBan`) | Khi Q3 XONG thì nhặt bọc rồi chạy vào cổng (10,21); tới nơi chỉ chờ 8 s rồi đi ra đi vào lại, **không gọi DoConfirm**, dựa hoàn toàn vào bước 12. Nếu Sandy tắt ô "Tự bấm bảng đồng ý" thì 46n không ra được. |

=> Hộp duyệt bị bấm đồng ý ngay cả khi boss chưa chết: bước 12 bấm mù.

Ghi chú log 19/12: các dòng "Q3 -> XONG" đều được ghi khi đã ở Tô Châu (trả Q 4 s sau), chưa thấy dòng 46n "Q3 xong trong phó bản" → hoặc Q12 không chạy bước trong phó bản (module khác ưu tiên hơn ở `kl3d_auto_main.lua` chuỗi `elseif`), hoặc scene phó bản ở Kiếm Long không phải 80. Vì vậy cổng chặn ở mục 3 **tự tính đủ** (không phụ thuộc 46n đã chạy) và ghi chẩn đoán scene.

## 2. Nguồn dữ liệu (ưu tiên DLL / hàm game)
| Cờ | Nguồn | Ghi chú |
|---|---|---|
| bossDead | Sổ Q: Q3 (mission 1262 / script 50102) `m.done` qua `KLQuest.ReadMissions` (`DataPool:GetPlayerMission_*` của game). Server đặt hoàn thành cho **cả đội** khi giết thủ lĩnh phỉ (quái 4130) — xem spec 46n mục 2. | Không cần tên boss. |
| lootDone | Core `KL3D_ListTrippers` (đã có, `CountLootBoxesInRadius` dòng 540) trong bán kính `C.BanKinh`; hoặc 46n đã sang pha `RA`. | Chờ tối thiểu 3 s cho bọc rơi, tối đa 20 s. |
| leaderLeft | Hàm game `DataPool:GetTeamMemberCount()`, `DataPool:GetTeamMemberInfo(idx)` (tên = giá trị đầu), `DataPool:IsTeamMemberInScene(idx)` (có trong `REA/KiemLong/kl3d_lua_apis.txt:391`). | Core chưa có danh sách người chơi khác / đội. Dùng Lua API của game, ghi lý do: chưa có hàm C++ tương ứng đã dò. |
| Bấm đồng ý | `DoConfirm` (hàm C của game, `kl3d_lua_apis.txt:73`) — giữ như cũ. | Không gửi gói thô. |
| Từ chối | Không gọi `DoConfirm`; nếu khung xác nhận đang hiện thì `this:Hide()` (hàm UI của game, như `KL3DUI.NpcClose`). | Game không có hàm "Cancel" C nào trong danh sách. |

## 3. Hành vi mới

### 3.1 Lua `lua/modules/mod_q12_to_chau.lua` (chỉ file này cho phần Lua)
Thêm sau `CountLootBoxesInRadius` (trước `StepQ3RaPhoBan`):

1. Trạng thái `ModQ12.Gate = ModQ12.Gate or {}` (không nằm trong `NewState()` để `Stop()`/`Reset()` không xoá giữa chừng; tự xoá khi ra khỏi phó bản), gồm: `seen = {}` (tên đội viên đã từng thấy trong scene phó bản), `doneAt` (giây os.time lần đầu thấy Q3 xong), `lastKey` (lý do lần log trước), `diag` (đã log chẩn đoán lần này chưa), `scene`.
2. `local function NowSec()` = `pcall(os.time)`, lỗi thì 0.
3. `local function InQ3PhoBan(ui, m)`:
   - `sc == 80` → true; `sc == 1` (Tô Châu) → false.
   - `KLMapGraph and KLMapGraph.Known and KLMapGraph.Known[sc] == true` → false (map thường).
   - Scene lạ: true nếu có Q3 trong sổ (`m ~= nil`), ngược lại false.
4. `local function TeamLeftName(g)`: trả tên đội viên **đã từng thấy trong scene này** mà nay `IsTeamMemberInScene` báo không ở cùng scene; ngược lại nil.
   - Thiếu `DataPool` / `GetTeamMemberCount` / `IsTeamMemberInScene` → nil.
   - Mỗi idx `0..cnt-1`: tên = giá trị đầu của `DataPool:GetTeamMemberInfo(idx)` (pcall, string); rỗng thì bỏ qua. `inScene = (r == 1 or r == true)` với `r = DataPool:IsTeamMemberInScene(idx)` (pcall; lỗi thì bỏ qua idx đó).
   - `inScene` → `g.seen[name] = true`; không `inScene` và `g.seen[name]` → trả `name`.
   - Lần đầu mỗi lượt phó bản (`g.diag` chưa có): log 1 dòng chẩn đoán: scene, số đội viên, từng `tên=giá trị thô IsTeamMemberInScene`, hoặc "không có IsTeamMemberInScene, chỉ xét boss + bọc".
5. `function ModQ12.ExitConfirmGate()` → trả `true` (cho bấm) hoặc `false` (chặn), kèm lý do thứ 2. Thứ tự:
   1. `not C.Q3` → `true, "Q3_TAT"` (không đổi hành vi các việc khác).
   2. `ui.IsDead and ui.IsDead()` → `true, "CHET"` (để hồi sinh như cũ).
   3. `m = FindMissionFor(Q.ReadMissions(), "Q3")`. Không `InQ3PhoBan(ui, m)` → xoá `ModQ12.Gate` về rỗng, `true, "NGOAI_PB"`.
   4. Scene đổi so với `g.scene` → xoá `seen`, `doneAt`, `diag`, `lastKey`; ghi `g.scene`.
   5. `m == nil` → `true, "KHONG_CO_Q3"` (giữ hành vi cũ).
   6. `left = TeamLeftName(g)`; có → `true, "NGUOI_KEO_DA_RA " .. left`.
   7. `not m.done` → `false, "CHUA_GIET_BOSS"`.
   8. `g.doneAt == nil` → `g.doneAt = NowSec()`.
   9. `ModQ12.State.q3pb and ModQ12.State.q3pb.phase == "RA"` → `true, "DA_NHAT_XONG"`.
   10. `el = NowSec() - g.doneAt` (âm thì đặt lại doneAt, el = 0). `el < 3` → `false, "CHO_BOC_ROI"`. `el >= 20` → `true, "HET_20S_NHAT"`.
   11. `CountLootBoxesInRadius(ui, tonumber(C.BanKinh) or 15) > 0` → `false, "CON_BOC"`; ngược lại `true, "DA_NHAT_XONG"`.
   - Khi kết quả `false`: gọi `RejectExitBox(reason)` (mục 6). Mỗi khi `reason` khác `g.lastKey` thì log 1 dòng (chỉ log khi đang trong phó bản, tức không log cho `Q3_TAT`/`NGOAI_PB`):
     - cho phép: `"Q3 duyệt ra: CHO PHÉP (" .. reason .. ")."`
     - chặn: `"Q3 duyệt ra: CHẶN (" .. reason .. ")" .. (đóng được khung thì " - đã đóng " .. tênEnv) .. "."`
   - Toàn bộ thân hàm bọc pcall bên trong; lỗi → log 1 lần và trả `true` (không làm hỏng hành vi cũ).
6. `local function RejectExitBox(reason)`: với mỗi env trong `{ "MessageBox_Self_Env", "MessageBoxCommon_Env", "MessageBox_Other_Env" }`: nếu `KL3DUI.EnvVisible(env) == true` thì `pcall(function() _G[env].this:Hide() end)`; trả tên env đã đóng (nối bằng ","), hoặc "" nếu không có khung nào hiện. **Không** đóng `Quest_Env` / `TeamMessageBox1_Env` (lời mời đội). Nếu đang chặn mà có `Quest_Env` hiện thì chỉ ghi tên đó vào dòng log (để biết hộp duyệt có phải hội thoại NPC không), không đóng.
7. Trong `StepQ3RaPhoBan` (46n), nhánh `mvSt == "ARRIVED"` và `not pb.nudge`: cứ ≥ 1500 ms (theo `nowMs`, trường mới `pb.cfAt`) thì `local okG, allow = pcall(ModQ12.ExitConfirmGate)`; `okG and allow` và `type(DoConfirm) == "function"` → `pcall(DoConfirm)`. Để 46n ra được cả khi Sandy tắt ô "Tự bấm bảng đồng ý". Không đổi phần còn lại của 46n.
8. Không đổi Q1/Q2, `StepDemo`, B1–B3.

### 3.2 GUI `src/KL3DAuto.Gui/MainForm.cs` — CHỈ sửa khối bước 12 (dòng ~5063-5065)
Thay chuỗi Lua của bước 12 thành (giữ điều kiện C# `_mAutoConfirmScene.Checked && (_tickCount % 12 == 0)`):
```lua
if type(DoConfirm)=='function' then local okc = true; if ModQ12 and type(ModQ12.ExitConfirmGate)=='function' then local g1, g2 = pcall(ModQ12.ExitConfirmGate); if g1 and g2 == false then okc = false end end; if okc then pcall(DoConfirm) end end
```
- Không đụng chỗ khác trong MainForm.cs (đang có phiên GHOST-01 sửa dở cùng file). Sửa đúng một khối bằng thay chuỗi, không ghi đè cả file.
- Không thêm ô GUI, không đổi .ini.

## 4. Kiểm tra
1. Cú pháp Lua 5.0: `mod_q12_to_chau.lua` (không `#`, `%`, `...`, `gmatch`, `s:method()`, `L[`, `\` trong chuỗi). Nạp thử trong game bằng io.open + loadstring.
2. Giả lập (stub DataPool/KL3DUI):
   a. Q3 tắt → luôn true. b. Ở Tô Châu → true, Gate xoá. c. Scene 80, Q3 đang làm, không ai ra → false CHUA_GIET_BOSS, có khung MessageBox_Self hiện → bị Hide. d. Q3 xong, < 3 s → false CHO_BOC_ROI. e. Q3 xong, còn bọc, < 20 s → false CON_BOC. f. Hết bọc → true. g. Xong, còn bọc ≥ 20 s → true. h. Q3 đang làm, đội viên A từng ở scene nay không → true NGUOI_KEO_DA_RA A. i. Đội viên chưa từng vào phó bản (luôn không cùng scene) → vẫn false. j. Chết → true. k. Lỗi trong hàm → true. l. Scene lạ không có Q3 → true.
3. Build GUI (C# đổi) bằng `Build_Auto.bat` **chỉ khi game và Auto tắt, và sau khi GHOST-01 (46w) xong** (build lúc này sẽ gói luôn code dở của 46w).
4. Sandy thử trong game: nhân vật thành viên tích Q3 + Theo đội trưởng + "Tự bấm bảng đồng ý". Cho người kéo chạy qua cổng ra trước khi giết boss → log "Q3 duyệt ra: CHẶN (CHUA_GIET_BOSS) - đã đóng ..." và nhân vật **ở lại**. Giết boss → sau nhặt bọc log "CHO PHÉP" rồi ra. Người kéo ra trước → "CHO PHÉP (NGUOI_KEO_DA_RA ...)". Gửi dòng chẩn đoán đội (mục 3.1.4) và dòng CHẶN nếu khung đóng không đúng.

## 5. Rủi ro
- Chưa biết hộp duyệt ra là khung nào (`MessageBox_Self` / `MessageBoxCommon` / khác). Nếu không phải 3 khung ở mục 3.1.6 thì chỉ "bỏ qua" (không bấm), dòng log CHẶN sẽ cho biết khung đang hiện.
- `IsTeamMemberInScene` chưa kiểm trên Kiếm Long; dòng chẩn đoán in giá trị thô. Không có hàm → chỉ xét boss + bọc (đúng yêu cầu a+b).
- Hộp đã bị đóng/bỏ qua mà người kéo vẫn đứng trong vùng cổng: game có thể hiện lại hộp, Auto chặn lại mỗi lần (log chỉ khi đổi lý do).
- Khi chặn, thành viên vẫn đi theo đội trưởng (không tắt đi theo).

## 6. Bản sửa 46x-2 (Sandy trả lời 19/12 23:16) — THAY mục 3 ở các điểm sau
Sandy chốt:
- Đội trưởng kéo ra thì **không hiện hộp duyệt**, tự qua map → như bình thường (trả/nhận Q). Không cần xét "người kéo đã ra".
- Boss ngã xuống là bọc đã rơi; Auto **không cần tự nhặt** (chức năng nhặt chung của Auto lo). Chỉ chờ **5 s** sau khi boss chết rồi **chủ động đi ra**, không chờ đội trưởng.
- Boss chết: dùng hiệu ứng chết; không thấy thì kiểm qua sổ Q (Q3 xong).
- Hộp duyệt hiện mà boss chưa chết (lúc mới vào, đội trưởng chạy qua điểm rời) → **đóng hộp**, không bấm.
- Cổng ra (10,21) scene 80 đúng. Chỉ áp cho Q3. Đội trưởng tự ra: bỏ qua (không làm riêng).

Sửa code `lua/modules/mod_q12_to_chau.lua` (chỉ file này; MainForm.cs giữ như bản 46x, không sửa thêm):
1. **Bỏ xét đội**: xoá `TeamLeftName` và mọi gọi tới nó, bỏ `g.seen`, `g.diag`, bước 3.1.5.6 (`NGUOI_KEO_DA_RA`).
2. **bossDead** = Q3 trong sổ `m.done` (như cũ; server đặt xong đúng lúc boss chết). Không có tên/hiệu ứng boss đọc được qua Core nên dùng sổ Q.
3. **ExitConfirmGate** thứ tự mới: Q3 tắt → true `Q3_TAT`; chết → true `CHET`; ngoài phó bản Q3 → true `NGOAI_PB` (xoá Gate); `m == nil` → true `KHONG_CO_Q3`; `not m.done` → false `CHUA_GIET_BOSS` (đóng hộp như cũ); `g.doneAt` = lần đầu thấy xong; `el < 5` → false `CHO_5S_BOSS_CHET`; ngược lại true `BOSS_CHET_5S`. Bỏ các nhánh `q3pb.phase == "RA"`, `CHO_BOC_ROI`, `HET_20S_NHAT`, `CON_BOC`, `DA_NHAT_XONG`.
4. **StepQ3RaPhoBan (46n)**: pha `NHAT` thay bằng **chờ 5000 ms** kể từ lúc thấy Q3 xong (trạng thái trả `Q12_Q3_PB_CHO_5S`), **không gọi** `LootBoxStep` / `PickAll`, không đếm bọc; hết 5 s → sang `RA` (log "Q3 boss chết đủ 5 s, đi ra cổng (10,21)."), tắt auto đánh như cũ, chạy tới (10,21), tới nơi gọi cổng chặn + `DoConfirm` mỗi 1,5 s; thử lại 3 lần / 2 phút giữ nguyên. Sửa dòng log đầu thành "Q3 xong (boss chết) trong phó bản tại (x,y), chờ 5 s rồi ra cổng (10,21)."
5. `CountLootBoxesInRadius` không còn dùng thì xoá (tránh code chết).
6. **Chẩn đoán** (log đã cho thấy 46n chưa từng chạy): trong B0 của `StepNhanTra`, khi không ở Tô Châu và ô Q3 tích, mỗi lần scene đổi ghi 1 dòng: `"Q3 chẩn đoán: scene=" .. sc .. ", Q3 trong sổ=" .. (KHONG_CO/DANG_LAM/XONG)`. Dùng trường mới `st.q3diagScene` để chỉ log khi đổi scene.
7. Lua 5.0.1 như CLAUDE.md.

Kiểm tra: (a) mới vào, đội trưởng chạy qua cổng, Q3 chưa xong → hộp bị đóng, log CHẶN (CHUA_GIET_BOSS); (b) boss chết → 5 s sau tự chạy ra, tới cổng bấm duyệt, về Tô Châu trả/nhận Q; (c) trong 5 s đó hộp hiện → chặn `CHO_5S_BOSS_CHET`; (d) đội trưởng kéo ra (không hộp) → về Tô Châu trả/nhận như thường.

### 6b. Bổ sung cho 46x-2 (chốt cùng đợt, ưu tiên hơn mục 6 nếu khác)
1. **Nhận biết boss chết (ưu tiên Core)**: thêm `ModQ12.Q3_BOSS_KEYS = { "thủ lĩnh", "thu linh", "đầu lĩnh", "dau linh", "trại chủ", "trai chu" }`. Trong phó bản Q3, mỗi lần xét đọc Core `KL3D_ListMobs` (định dạng `sid,x,y,hp,flag,tên;...`, parse như `ListMobsLocal` ở `kl3d_ui_helpers.lua:2059`, dùng `string.gfind` của Lua 5.0, không `gmatch`): mob có tên khớp khóa (so bằng `TextMatchesKeys`) là boss. Đã thấy boss (`g.bossSid`) mà nay `hp <= 0` hoặc sid đó biến mất khỏi danh sách → `g.bossDeadAt = NowSec()` (nguồn "CORE"). Dự phòng: Q3 trong sổ `m.done` → nếu chưa có `bossDeadAt` thì đặt (nguồn "SO_Q"). Log 1 lần "Q3 boss chết (nguồn CORE|SO_Q)". Lần đầu vào scene 80 log 1 dòng chẩn đoán danh sách tên mob (tối đa 15 tên, cắt 400 ký tự) để biết tên boss thật. Không thêm hàm Core mới.
2. Thời gian chờ: từ `bossDeadAt`, chờ 5 s rồi bật cờ **đang ra** (`ModQ12.Gate.leaving = true`, đặt trong `StepQ3RaPhoBan` khi sang pha `RA`); nếu vì lý do gì 46n chưa chạy, gate coi `el >= 8` là đủ (trần 8 s).
3. **Bấm duyệt chỉ khi đủ 3 điều kiện**: boss đã chết + cờ `leaving` + đứng cách (10,21) ≤ 3 ô (`ui.Dist`). Ngược lại `false` và đóng hộp; lý do: `CHUA_GIET_BOSS`, `CHO_5S_BOSS_CHET`, `CHUA_DANG_RA`, `XA_CONG`. (Ngoại lệ trần 8 s ở mục 2: nếu `el >= 8` mà `leaving` chưa bật thì vẫn cần ≤ 3 ô.)
4. Qua map xong (về Tô Châu, B0 thấy `st.q3pb ~= nil`): xoá `ModQ12.Gate`, log "Q3 ra phó bản: XONG" (thay dòng "Q3 đã ra khỏi phó bản, về Tô Châu.").
5. MainForm.cs bước 12: giữ như 46x (đã gọi `ModQ12.ExitConfirmGate`), không sửa.

### 6c. Sửa sau review 46x-2 (Claude)
- `KL3D_ListMobs` chỉ trả quái trong tầm nhìn. "Boss biến mất khỏi danh sách" chỉ được coi là chết khi nhân vật đang đứng **cách vị trí boss lần cuối thấy ≤ 15 ô** (lưu `g.bossX`, `g.bossY` mỗi lần thấy boss). Xa hơn (ví dụ lúc mới vào, đội trưởng kéo chạy đi chỗ khác) thì không tính là chết. `hp <= 0` / `flag ~= 0` (Core: flag = 1 khi hp = 0) vẫn tính là chết như cũ. Dự phòng sổ Q giữ nguyên.
