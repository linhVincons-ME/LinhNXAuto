# Báo cáo PB-01 Đợt 1 (`PB01a_nen_chung`)

- Ngày: 26/12/2026
- Phạm vi: Phần A (nền chung nhận phó bản, toạ độ, danh hiệu quái, log chẩn đoán). Không làm Phần B, C, D. Không chạy lệnh terminal, không chạy git.

## 1. Các file đã sửa

1. `src/KL3DAuto.Core/dllmain.cpp`
2. `lua/modules/kl_quest.lua`
3. `lua/kl3d_ui_helpers.lua`
4. `lua/gauto_adapter.lua`
5. `lua/modules/mod_ky_cuoc.lua`
6. `lua/modules/mod_tuc_cau.lua`
7. `lua/modules/mod_ac_tac_ac_ba.lua`
8. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

## 2. Kết quả từng mục theo brief

### Mục 1 — Core: đọc danh hiệu quái (`src/KL3DAuto.Core/dllmain.cpp`)
- **Đạt (chưa biên dịch thử vì không chạy lệnh terminal):**
  - Thêm `MobTitleInitSafe()`, `MobTitleInit()`, `ReadMobTitleSafe()`, `VisitMobTitleObj()`, `Lua_KL3D_MobTitles()`, đăng ký `KL3D_MobTitles` ngay cạnh `KL3D_ListMobs`.
  - Dò động 1 lần từ `FindCString("GetCurTitle")`, tìm `68 <VA>` với 13 byte trước là `C7 00 <fn> 6A 01 68 <thunk>`, quét 0x40 byte đầu của `fn` theo đúng mẫu 32 byte trong brief.
  - Kiểm tra chéo `offMyself == OFF_OM_MYSELF`, `offCd == OFF_OBJ_CHARDATA`, `offInner == OFF_CHARDATA_INNER`, `offKind >= 0`, `offTitle > OFF_INNER_NAME`. Sai thì tắt (`g_mobTitleOk = 0`), trạng thái `TITLE_TAT: <lý do>`, trả chuỗi rỗng.
  - Bỏ qua đối tượng có `byte[inner + offKind] == 0x1D`, độ dài 0 hoặc `>= 128`, hoặc con trỏ hỏng; mỗi đối tượng đọc trong `__try/__except` riêng; thay `;` và `,` bằng dấu cách; dùng buffer tĩnh `g_mobTitleOut[32768]` có kiểm tràn; lọc theo `g_vtNpc`.
  - Không thay đổi định dạng `KL3D_ListMobs`.

### Mục 2 — `lua/modules/kl_quest.lua`
- **Đạt:**
  - Chuyển bảng tên phái dùng chung vào `KLQuest.SECT_KEYS` (nạp trước `mod_ac_tac_ac_ba.lua`, không tạo vòng phụ thuộc); bỏ qua phái có `map < 0` (Mạn Đà `-1`).
  - Thêm `KLQuest.IsRealMap(sc)`: tên map hiện tại rỗng trả `nil`; thành bang (`205..312`, `597..704`) trả `true`; map trong `KLMapGraph.Scenes[sc]` so bằng `GL` bỏ số/khoảng trắng cuối tên với `GetCurrentSceneNameById` hoặc `ToGame(KLMapGraph.Scenes[sc])`.
  - Thêm `KLQuest.InstMark(st, nowMs, kind)` (tham số `kind` tuỳ chọn để tránh tranh chấp giữa AT và AB khi dùng chung `ModAcTacAcBa.State`).
  - Thêm `KLQuest.InstCheck(st, kind, nowMs)` và `KLQuest.InstPeek(st, kind)` theo đúng 6 bước (xử lý `sc < 0`, giữ/xoá `instScene` + `ClearInstScene`, kiểm `IsRealMap(sc) ~= false`, nhận trong 15000 ms có xử lý đồng hồ lùi, nhận theo tên cho KC/AT/AB/TC, lưu `instSect` cho AB và gọi `KL3DUI.SetInstScene`). `InstPeek` không ghi gì vào state hay `KL3DUI`.
  - Thêm `KLQuest.InstLog(st, kind, nowMs)`: ghi 1 lần mỗi lượt vào (map, size, Core pos, cũ pos, tên map qua tham số `raw`) và 1 lần dòng quái kèm `[danh hiệu]` tối đa 20 tên / 400 ký tự qua `raw`.
  - Cập nhật `KLQuest.ListMobs(withTitle)`: chỉ gọi `KL3D_MobTitles()` khi `withTitle == true` và hàm tồn tại, ghép `title` theo `sid`; Core cũ hoặc không truyền `withTitle == true` thì `title = nil`, không đổi hành vi module khác.
  - Thêm `KLQuest.LogNpcReply(st, name)`: ghi nguyên văn `OptionsText()` và `KL3DUI._lastSysMsg` qua `raw`, chống lặp theo lần ghi trước.

### Mục 3 — Toạ độ phó bản (`lua/kl3d_ui_helpers.lua` & `lua/gauto_adapter.lua`)
- **Đạt:**
  - `lua/kl3d_ui_helpers.lua`:
    - Thêm `KL3DUI.SetInstScene(sc, name)`, `KL3DUI.ClearInstScene()`, `KL3DUI.IsInstScene(sc)` (chỉ đúng khi scene hiện tại == `sc` đã đăng ký và tên map còn khớp).
    - `KL3DUI.SceneScaleInfo(sc)`: kiểm `IsInstScene(sc)` trước tiên, trả `320 / bề rộng` (lấy từ `GetSceneSize`, không đọc được thì `1`), nguồn `"pho_ban"`.
    - `KL3DUI.UsingCorePos(sc)`: `IsInstScene` trả `true` (kể cả khi Core rỗng) để `MoveTo` không tự học hệ số.
    - `KL3DUI.GetPos()`: `IsInstScene` dùng `KL3D_SelfPos`, rỗng thì rơi về `ReadOldPos()` (chia hệ số `320 / bề rộng` qua `SceneScale`).
    - Map chưa đăng ký giữ nguyên hành vi cũ.
  - `lua/gauto_adapter.lua`:
    - Kiểm tra `GetPlayerInfo` (đã gọi `KL3DUI.GetPos()`), `MoveTo` (đã chặn tự học hệ số khi `UsingCorePos` là `true`), và `IssueRun` (dòng 767).
    - Sửa tối thiểu 1 dòng tại `IssueRun` (dòng 767): thêm điều kiện `(KL3DUI.IsInstScene and KL3DUI.IsInstScene(scene))` vào `isInst` để luôn gọi `AutoRunToTarget(x, y)` 2 tham số trong phó bản đã đăng ký (phòng trường hợp số map động trùng `KLMapGraph.Known` và bề rộng 320 có hệ số 1).

### Mục 4 — Các module phó bản
- **Đạt:**
  - `lua/modules/mod_ky_cuoc.lua`: bỏ `ModKyCuoc.SCENE` và `Q.InScene`, chuyển sang `Q.InstCheck(st, "KC", nowMs)`, dùng `st.instScene` cho `WanderFight`, `MoveTo`, `TalkAt`; gọi `InstMark` trước từng lần bấm (cấp 1, cấp 2, cấp 3), `InstLog` khi ở trong, `LogNpcReply` sau khi bấm / khi chờ / khi hết hạn chờ; `VER = "PB-01a (26/12)"`.
  - `lua/modules/mod_tuc_cau.lua`: bỏ `ModTucCau.SCENE`, `ModTucCau.LearnedScene`, `IsInside`, chuyển sang `Q.InstCheck(st, "TC", nowMs)`, dùng `st.instScene` cho `WanderFight` và `StepExit`; gọi `InstMark`, `InstLog`, `LogNpcReply`; `VER = "PB-01a (26/12)"`.
  - `lua/modules/mod_ac_tac_ac_ba.lua`: bỏ `AB_INST` và so sánh số map trực tiếp; `ModAcTacAcBa.SECT_KEYS = KLQuest.SECT_KEYS`; chuyển `PTS[139..147]` sang `ModAcTacAcBa.PTS_INST_AB[9..17]` và thêm đủ 6 phái mới (`435`, `521`, `197`, `720`, `318`, `437`) đúng từng toạ độ theo spec; giữ `PTS[48]` tra bằng hằng số `ModAcTacAcBa.AC_TAC_INST`; `ShouldRunNow` dùng `Q.InstPeek` (giữ nguyên phần giờ); `Step` dùng `Q.InstCheck` + `Q.InstLog`; `StepInInst` dùng `st.instScene` và tra `PTS_INST_AB[st.instSect]` cho AB / `PTS[AC_TAC_INST]` cho AT; `RunClickQueue` và `StartNpcClick` gọi `InstMark` trước mỗi lần bấm và `LogNpcReply` khi bấm / chờ / hết chờ; `VER = "PB-01a (26/12)"`.
  - Đã kiểm tra tương thích với `lua/modules/mod_chinh_tuyen.lua` (gọi `ModKyCuoc.Step(nowMs, true)`, `ModAcTacAcBa.Step(nowMs, "AB"/"AT")`) và `lua/modules/mod_su_mon.lua:2900` (đọc `ModAcTacAcBa.PTS[targetMap]` cho map phái bên ngoài): đều giữ nguyên hoạt động đúng.

### Mục 5 — Changelog
- **Đạt:** đã thêm mục `## PB-01 (26/12): Phó bản Kỳ Cuộc, Ác Tặc, Ác Bá theo iAuto` cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, ghi rõ "chưa thử trong game".

## 3. Chỗ cần lưu ý / chưa kiểm chứng tự động

1. **Chưa biên dịch Core và chưa chạy trình kiểm cú pháp Lua 5.0.1** do quy định không chạy lệnh terminal trong đợt này. Cần build `KL3DAuto.Core.dll` và kiểm tra cú pháp Lua 5.0.1 trước khi thử trong game.
2. **Lưu ý nhỏ trong `KLQuest.InstCheck` cho `ModAcTacAcBa`:** vì Ác Tặc và Ác Bá dùng chung bảng `ModAcTacAcBa.State`, đã bổ sung trường `st.instKind` và tham số tuỳ chọn thứ 3 `kind` cho `KLQuest.InstMark(st, nowMs, kind)` để khi bật cả hai ô cùng lúc, `InstCheck(st, "AT", nowMs)` không nhận nhầm lượt bấm hoặc phó bản đang lưu của `"AB"`. Các module gọi 2 tham số `InstMark(st, nowMs)` vẫn chạy bình thường.
3. **Không phát hiện mâu thuẫn trong brief/spec ở Phần A.** (Ghi chú: bảng điểm ngoài phó bản cho Kính Hồ `[5]` và 6 phái mới `[435..437]` trong spec thuộc Phần B — B2/B3 — nên không thêm vào `ModAcTacAcBa.PTS` trong đợt 1 này.)
