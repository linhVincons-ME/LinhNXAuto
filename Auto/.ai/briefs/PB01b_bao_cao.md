# Báo cáo PB-01 Đợt 2 (`PB01b_gio_map_uu_tien`)

- Ngày: 26/12/2026
- Phạm vi: Phần B (bỏ giờ, chọn map Ác Tặc, 6 phái Ác Bá mới, ưu tiên phó bản & ngoại lệ an toàn). Không làm Phần C, D. Không chạy lệnh terminal, không chạy git, không đụng `bin/`, `Release/`, file `.ini` hay thư mục ngoài worktree.

## 1. Các file đã sửa

1. `lua/modules/mod_ac_tac_ac_ba.lua`
2. `src/KL3DAuto.Gui/MainForm.cs`
3. `lua/modules/kl_quest.lua`
4. `lua/modules/mod_thuong_nhan.lua`
5. `lua/kl3d_auto_main.lua`
6. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

## 2. Kết quả từng mục theo brief

### B1. Bỏ giờ (`lua/modules/mod_ac_tac_ac_ba.lua`, `src/KL3DAuto.Gui/MainForm.cs`)
- **Đạt:**
  - `ModAcTacAcBa.ShouldRunNow()`: chỉ kiểm tra `cfg.EnabledAcTac == true` hoặc `cfg.EnabledAcBa == true`.
  - `ModAcTacAcBa.Step(nowMs, force)`: không xét giờ; ngoài phó bản có `enAT` thì chạy `StepAcTacOutside`, không thì có `enAB` chạy `StepAcBaOutside`.
  - Đã xoá `IsAcTacTime`, `IsAcBaTime`, `LogWaitOnce`, `GetNowHM`, `AC_TAC_HOURS`, `AC_BA_HOURS` và trạng thái `ATAB_AT_CHO_GIO` / `ATAB_AB_CHO_GIO`.
  - Đổi `ModAcTacAcBa.VER = "PB-01b (26/12)"`.
  - `MainForm.cs`: xoá `"ATAB_AT_CHO_GIO"`, `"ATAB_AB_CHO_GIO"` khỏi `IdleWhitelistPrefixes`; cập nhật tooltip `_cboxAcTac` và `_cboxAcBa` nhắc giờ mở của game và ghi rõ Auto không xét giờ, tích là chạy.

### B2. Ô chọn map Ác Tặc (`src/KL3DAuto.Gui/MainForm.cs`, `lua/modules/mod_ac_tac_ac_ba.lua`)
- **Đạt:**
  - `MainForm.cs`:
    - Thêm `private ComboBox _cboAcTacMap;`, `AcTacMapItems`, `AcTacMapIds` (`Ngẫu nhiên=0`, `Vô Lượng Sơn=6`, `Kính Hồ=5`, `Kiếm Các=7`, `Thái Hồ=4`, `Tung Sơn=3`, `Đôn Hoàng=8`), `AcTacMapFromName` (tên lạ trả `0`).
    - Thêm `_cboAcTacMap` vào **CUỐI** `p2.Controls.AddRange(new Control[] { _cboxAcTac, _cboxAcBa, _cboAcBaPhai, _cboAcTacMap })`. Đã kiểm tra `BuildLegacyKeyMaps` / `CollectLegacy`: duyệt theo thứ tự child index nên chỉ số 0/1/2 của `_cboxAcTac`, `_cboxAcBa`, `_cboAcBaPhai` giữ nguyên, không lệch khoá `.ini` kiểu cũ; `BuildControlKeyIndex` tự đăng ký khoá `ui.cboAcTacMap`.
    - Bố cục hàng 2 (rộng 420): Ác Tặc x=24; `_cboAcTacMap` x=86 rộng 98; Ác Bá x=192; `_cboAcBaPhai` x=250 rộng 140. Không đè nhau.
    - Thêm `AcTacMap` vào `AccountRuntimeConfig`, đọc ở cả `ReadConfigFromUi` và `ReadConfigFromDict`, truyền vào Lua `c.AtMap = {38}` trong `BuildModuleConfigLua`.
  - `mod_ac_tac_ac_ba.lua`:
    - `C.AtMap` mặc định `0`. Khi `C.AtMap` đổi (`st.atMapCfg ~= pickMap`), xoá `st.atMap`, điểm ngẫu nhiên (`st.rndX/Y/At`) và trạng thái NPC đang nhắm (`st.clickQ`, `st.npcWaitUntil`, `st.npcWaitLog`). `> 0` đi đúng map đó; `0` bốc trong `AC_TAC_MAPS` (`3/4/6/7/8`, không có Kính Hồ).
    - Đặt 7 bảng điểm ngoài phó bản mới (`[5]` Kính Hồ và 6 phái mới `435`, `521`, `197`, `720`, `318`, `437`, chép đúng từng số theo spec) trong `ModAcTacAcBa.PTS_PB`; `StepRandomPoint` tra `ModAcTacAcBa.PTS_PB[map] or ModAcTacAcBa.PTS[map]`; giữ nguyên `ModAcTacAcBa.PTS` để không đổi hành vi `mod_su_mon.lua:2900`.

### B3. Phái Ác Bá (`src/KL3DAuto.Gui/MainForm.cs`)
- **Đạt:**
  - Thêm vào **CUỐI** `AcBaPhaiItems` / `AcBaPhaiMap`: `Mộ Dung` (435), `Đường Môn` (521), `Quỷ Cốc` (197), `Đào Hoa Đảo` (720), `Vạn Kiếm Cốc` (318), `Ác Nhân Cốc` (437).

### B4. Ưu tiên (`lua/kl3d_auto_main.lua`, `lua/modules/kl_quest.lua`, `lua/modules/mod_thuong_nhan.lua`, `src/KL3DAuto.Gui/MainForm.cs`)
- **Đạt:**
  - `kl_quest.lua`: thêm tham số thứ 3 `nowMs` cho `KLQuest.InstPeek(st, kind, nowMs)` truyền vào `InstCheckCore(st, kind, nowMs, true)` để nhận cả trường hợp vừa bấm vào phó bản trong 15 s.
  - `mod_thuong_nhan.lua`: thêm `ModThuongNhan.DangCamPhieu(nowMs)` gọi `FindNote` trong `pcall`, nhớ kết quả 1000 ms (có xử lý đồng hồ lùi `nowMs < st._phieuCacheAt`).
  - `kl3d_auto_main.lua`:
    - Thêm `KL3DAuto.PickDungeon(nowMs)` trả `"ATAB"` | `"KC"` | `"TC"` | `nil` (kèm lý do ở giá trị trả về thứ 2).
    - Ưu tiên: đang trong phó bản của việc nào đang tích (`InstPeek` với `nowMs`) thì việc đó chạy trước; ngoài ra kiểm tra 2 ngoại lệ đợi:
      - (a) Có tích Q bang / Sư Môn / Q1-Q2-Q3 / Tàng Bảo Đồ / Linh Thú / Cầu Phúc / Lv28-40 và `KLQuest.IsRealMap(sc) == false` (không phải phó bản của ta) -> trả `nil`; nếu `IsRealMap(sc) == nil` (đang nạp map) thì giữ quyết định nhịp trước để không mất lượt.
      - (b) Thương nhân đang tích và `ModThuongNhan.DangCamPhieu(nowMs)` đúng -> trả `nil` (chỉ gọi khi có tích cả phó bản và Thương nhân).
    - Thứ tự chọn mặc định: `ATAB` > `KC` > `TC`. Đưa nhánh phó bản lên đầu chuỗi `if/elseif` với cấu hình `GAutoAdapter` giữ nguyên (`UseRunFast`, `RideDist`, `UseKLGraph`, `UseDichTram`), bỏ các nhánh KC/TC/ATAB cũ ở giữa và cuối.
    - Không tích phó bản nào thì bỏ qua `PickDungeon`, chuỗi cũ chạy y nguyên.
    - Log 1 lần khi bắt đầu đợi (kèm lý do) và 1 lần khi phó bản nhận lượt.
    - Cộng bù thời gian phó bản chen vào `ModQBang.State.memoAt` khi trả lượt cho Q bang (chỉ khi `memoAt ~= nil` và `dt > 0`). Không sửa `mod_q_bang.lua`.
    - Cập nhật dòng chú thích thứ tự ưu tiên đầu file.
  - `MainForm.cs`: cập nhật `modeText` đưa `(cfg.AcTac || cfg.AcBa) ? "AT/AB"`, `cfg.KyCuoc ? "Kỳ Cuộc"`, `cfg.TucCau ? "Túc Cầu"` lên trước `cfg.TNFullAuto ? "T.Nhân"`.

## 3. Liệt kê đồng hồ timeout ở các module nhiệm vụ khác có thể bị ảnh hưởng khi phó bản chen vào

*(Ghi chú thêm cho Q bang: `mod_q_bang.lua:5498-5500` vốn đã đặt lại `st.memoAt = nowMs` nếu không chạy quá 30 s; việc cộng bù `dt` trong `kl3d_auto_main.lua` bảo vệ thêm trường hợp chen <= 30 s.)*

Các module khác chưa có cơ chế bỏ qua khoảng thời gian bị chen (chỉ liệt kê, không sửa trong đợt này):

1. **`lua/modules/mod_su_mon.lua`**
   - `qs.gatherLastIncAt` (dòng 2390, `GatherItems` loại 2 & 6): trần **20 phút** (`1200000` ms) -> `AbandonOrStop(..., "THU_THAP_QUA_20_PHUT")`. Nguy cơ cao nếu phó bản kéo dài >= 20 phút khi đang thu thập.
   - `qs.fbInAt` (dòng 1981, `WorkFuBen`): trần **10 phút** (`600000` ms) -> `AbandonOrStop(..., "FB_QUA_10_PHUT")`.
   - `qs.fbAbandonWait` (dòng 2027, **20 s** -> `Stop("FB_KHONG_RA")` / `Stop("FB_KHONG_VE_MAP_PHAI")`), `qs.fbWaitDone` (dòng 2081, **30 s** -> tăng `fbTries`), `qs.vpNgoaiAt` (dòng 1743, **20 s** -> `KHONG_VAO_DUOC_VUNG`), `qs.khoAt` (dòng 3067, **30 s** -> `NHIEM_VU_KHO`), `st.fbOutWaitAt` (dòng 3328, **20 s** -> `Stop("KET_PHO_BAN")`), và các mốc `qs.gTarget.*` (dòng 2652-2655, 2770-2773: 15 s / 30 s / 45 s đánh dấu điểm xấu 90 s).
2. **`lua/modules/mod_tang_bao_do.lua`**
   - `st.cmdUsedAt` / `st.summonedAt` / `st.doatBaoHpAt` so với `TIM_QUAI_MS` (**6 phút**, `360000` ms) và `TIM_QUAI_MAX_MS` (**20 phút**, `1200000` ms) (dòng 36-37, 1756-1767, `StepQNgoGioi`) -> `_StepAbandon`. Nguy cơ cao nếu phó bản chen >= 6 phút sau khi dùng Trừng ác lệnh.
   - `st.dig.usedAt` (dòng 849, 922, 943, `StepMoBanDo`): **2 phút** (`120000` ms) -> kết thúc pha đánh quái sau đào bản đồ.
   - `st.abandonSince` (dòng 1330, **60 s** -> `Stop("KHONG_HUY_DUOC_Q")`), `st.poorSince` (dòng 1568, **10 s** -> `Stop("HET_TIEN")`), `st.pendingAccept.at` / `st.pendingReturn.at` (dòng 1480, 1510, **5 s** -> tính 1 lần hụt).
3. **`lua/modules/mod_q12_to_chau.lua`**
   - `pb.raAt` (dòng 880, `StepQ3RaPhoBan`): **2 phút** (`120000` ms) -> `Stop("Q3_KHONG_RA_DUOC_PB")` (chỉ chạy ở scene 80).
   - `st.pending.at` (dòng 1018, 1068, `StepNhanTra`): **5 s** -> tính 1 lần thử lại nhận/trả.
4. **`lua/modules/mod_cau_phuc.lua`**
   - `st.phaseAt` (dòng 80, `ModCauPhuc.Step`): **60 s** (`60000` ms) -> kết thúc sớm vòng `"CAU"` và tăng `st.miss` (3 lần -> `Stop("KHONG_THAY_QUA_CAU")`).

## 4. Lưu ý / chưa kiểm chứng tự động

1. **Chưa build GUI (`KL3DAuto.Gui.exe`) và chưa chạy trình kiểm cú pháp Lua 5.0.1** do quy định không chạy lệnh terminal. Đã rà soát thủ công toàn bộ đoạn Lua sửa/thêm theo quy tắc Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `s:method()`, `...`, `\`, `L[...]`).
2. **Thứ tự nạp file Lua có sẵn trong `MainForm.cs:2551`:** `mod_ac_tac_ac_ba.lua` đang được nạp trước `kl_quest.lua` (từ các bản trước), trong khi `mod_ac_tac_ac_ba.lua` gán `local Q = KLQuest` và `local SECT_KEYS = (Q and Q.SECT_KEYS) or {}` ở đầu file. Điểm này nằm ngoài phạm vi Phần B nên không tự ý đổi thứ tự nạp; ghi nhận để kiểm tra khi nạp lần đầu trong game.
3. **Không phát hiện mâu thuẫn giữa brief và spec ở Phần B.**
