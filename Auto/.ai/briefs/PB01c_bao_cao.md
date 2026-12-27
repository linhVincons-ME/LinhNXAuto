# Báo cáo PB-01 Đợt 3 (`PB01c_tu_choi_boss`)

- Ngày: 26/12/2026
- Phạm vi: Phần C của `SUA_LOI/2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md` (dừng khi NPC từ chối, Kỳ Cuộc nhiều lượt & boss & ra Tế Thánh, boss Ác Tặc/Ác Bá, xuống ngựa trước khi đánh, hàng đợi tin hệ thống Ác Bá). Không làm nguồn khung chat (C6) và tổ đội (Phần D). Không chạy lệnh terminal, không git, không đụng thư mục khác, `bin/`, `Release/`, `.ini`.

## 1. Các file đã sửa

1. `lua/modules/kl_quest.lua`
2. `lua/kl3d_ui_helpers.lua`
3. `lua/modules/mod_ky_cuoc.lua`
4. `lua/modules/mod_tuc_cau.lua`
5. `lua/modules/mod_ac_tac_ac_ba.lua`
6. `src/KL3DAuto.Gui/MainForm.cs`
7. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`
8. `SUA_LOI/README.md`

## 2. Kết quả từng mục theo brief

### C1. NPC từ chối (cả bốn phó bản)
- **`lua/modules/kl_quest.lua`:**
  - `KLQuest.InstMark(st, nowMs, kind)` lưu thêm `st.markSysMsg = ui._lastSysMsg or false` để phân biệt câu hệ thống mới theo tham chiếu bảng.
  - Thêm `KLQuest.InstRefused(st, codes)`: kiểm tra văn bản hội thoại đang mở (`OptionsText()`) và câu hệ thống mới (`ui._lastSysMsg ~= st.markSysMsg`) theo 2 cách: chuỗi thô chứa mã, hoặc chứa bản dịch `GetDictionaryString(mã)` gọi qua `pcall`, đã bỏ mã màu `#cXXXXXX` / `#X`, bỏ qua khi rỗng, trùng mã hoặc ngắn hơn 8 ký tự.
- **4 phó bản (`mod_ky_cuoc.lua`, `mod_tuc_cau.lua`, `mod_ac_tac_ac_ba.lua`):**
  - Mã từ chối: Kỳ Cuộc & Túc Cầu `FBJR_091019_13` (`KC_DUNG_HET_LUOT` / `TC_DUNG_HET_LUOT`), Ác Bá `FBJR_091019_12` (`ATAB_DUNG_AB_HET_LUOT`), Ác Tặc tiền tố `FZXX_170414_2` (`ATAB_DUNG_AT_HET_LUOT`).
  - Kiểm tra ngay khi mở bảng, giữa các bước hàng đợi bấm và suốt thời gian chờ vào; gặp thì ghi nguyên văn, đóng bảng, xoá state việc đó và dừng.
  - Dự phòng 5 lần bấm liền không vào được -> `*_DUNG_*CHUA_VAO_DUOC`, ghi nguyên văn trả lời lần cuối; vào được thì đặt bộ đếm về 0; không có dòng vào cũng tính 1 lần.
  - Kỳ Cuộc & Túc Cầu: bỏ dừng ngay lần đầu, thử lại cách nhau ≥ 3 s (`*_CHO_THU_LAI`).
  - Ác Tặc & Ác Bá: đếm theo NPC khác nhau, bỏ qua `sid` đã bấm không vào (`st.atBad`, `st.abBad`, dùng chung `FindNpcSkipBad`); `StopAt` / `StopAb` chỉ xoá state việc mình, tự đặt `EnabledAcTac = false` / `EnabledAcBa = false`, giữ nguyên toàn bộ state của việc kia để chạy tiếp ngay nhịp sau.
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Thêm nhánh `ATAB_DUNG_AT` và `ATAB_DUNG_AB` cạnh `KC_DUNG` / `TC_DUNG`: gọi `StopQuestBox` đúng ô (`_cboxAcTac` / `_cboxAcBa`), `luaOff` đúng cờ (`ModAcTacAcBa.Config.EnabledAcTac = false` / `EnabledAcBa = false`), và `ReportError` khi `ShouldReportModuleStop(st)`.

### C2. Kỳ Cuộc (`lua/modules/mod_ky_cuoc.lua`)
- Ra ngoài phó bản không dừng: ghi `"xong lượt N"`, xoá state (giữ `turns`), trả `KC_XONG_LUOT_N` rồi quay lại NPC đi lượt nữa.
- Boss chỉ là quái tên chứa `"viễn cổ kỳ hồn"` có `hp == 0`; đã xoá các từ dự phòng, `C.BossKeys`, `AllBossKeys`, `IsMobDead` theo `flag`, và luật khuất trong 15 ô.
- Ra Tế Thánh: sau 20 s tới `(40,40)` mở bảng Tế Thánh trước (không gửi `44000/0` khi bảng chưa mở), bấm dòng `script == 44000 and opt == 0`; không thấy trong danh sách thì gọi `QuestFrameOptionClicked(-1, 44000, 0)` khi bảng đang mở, rồi mới rơi về tìm chữ `rời`/`ra`/`về`. Tối đa 5 lần như cũ.
- Tương thích `mod_chinh_tuyen.lua`: khi ra ngoài, `ModKyCuoc.Step(nowMs, true)` trả `KC_XONG_LUOT_N` ngay nhịp đó (không bấm NPC luôn), nhịp sau `ModChinhTuyen.Step` đọc lại sổ Q thấy `m.done == true` thì đi trả Q, không vào lượt nữa.

### C3. Ác Tặc trong phó bản (`lua/modules/kl_quest.lua`, `lua/modules/mod_ac_tac_ac_ba.lua`)
- `KLQuest.ListMobs(true)` lưu `KLQuest._mobTitleStatus` (`CORE_CU` hoặc trạng thái trả về thứ 2 của `KL3D_MobTitles`).
- Boss chết = quái có `title` khác rỗng và `hp == 0`, ghi tên + danh hiệu 1 lần.
- Từ lúc boss chết: 12 s vẫn đánh quái sống gần và nhặt đồ (`ATAB_AT_CHO_NHAT` khi không còn quái gần); sau 12 s gọi `GAutoAdapter.Ride(true, nowMs)` rồi đứng yên, tắt auto-train, không `MoveTo`, trạng thái `ATAB_AT_CHO_RA`.
- 40 s liền không thấy quái sống nào mà vẫn ở trong phó bản: xoá cờ boss (`st.bossDeadAt = nil`), đi điểm tiếp; `sid` xác boss cũ lưu trong `st.deadBossSids` nên không bị tính lại.
- Core cũ hoặc `TITLE_TAT`: ghi log 1 lần và đi tuần như cũ.

### C4. Ác Bá trong phó bản (`lua/modules/mod_ac_tac_ac_ba.lua`)
- Boss chết = quái tên chứa `"ác bá"` và `hp == 0`, chờ 15 s rồi lên ngựa đứng yên (`ATAB_AB_CHO_RA`), áp dụng cùng luật 40 s không quái sống và không tính lại xác cũ như C3. Hết quái thường mà boss chưa chết vẫn đi điểm tuần tra.

### C5. Xuống ngựa (`lua/modules/mod_ac_tac_ac_ba.lua`)
- Trong `FightNearInInst`, khi có quái gần và đang cưỡi ngựa thì tắt auto-train, gọi `GAutoAdapter.Ride(false, nowMs)` trước `FightStep`; nếu trả `"CASTING"` thì trả `"ATAB_" .. tag .. "_XUONG_NGUA"`.

### C6. Tin Ác Bá (`lua/kl3d_ui_helpers.lua`, `lua/modules/mod_ac_tac_ac_ba.lua`)
- Nguồn khung chat chưa dò: chưa làm (đã ghi rõ trong changelog).
- `HookSysMsg` bổ sung hàng `KL3DUI._sysMsgs` (tối đa 30 câu, mỗi câu có `seq` tăng dần), giữ nguyên `KL3DUI._lastSysMsg` (mỗi tin mới vẫn là một bảng mới).
- `CheckSysMsg` đọc hết câu mới theo `seq`, câu có `"giang hồ"` / `"tà đạo"` và tên phái thì thêm/làm mới vào đầu danh sách `st.abNews` (hạn 40 phút). Đi tin mới nhất trước (`st.abNews[1]`), đi xong một lượt trong phó bản phái đó thì bỏ tin phái đó sang tin sau; hết tin về phái mình `MySect()`; ô chọn phái trên GUI (`C.AbPhai > 0`) luôn thắng.

### Changelog, VER, chú thích, tooltip, README
- Đổi `VER` cả 3 module (`mod_ky_cuoc.lua`, `mod_tuc_cau.lua`, `mod_ac_tac_ac_ba.lua`) thành `"PB-01c (26/12)"`.
- Cập nhật chú thích đầu file cả 3 module và tooltip `_cboxKyCuoc`, `_cboxAcTac`, `_cboxAcBa` trong `MainForm.cs`.
- Cập nhật `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (bổ sung đợt 3 vào mục `## PB-01`, thêm dòng `Chưa làm: đọc khung chat (C6), tổ đội (phần D)`) và dòng PB-01 trong `SUA_LOI/README.md`.

## 3. Chỗ cần lưu ý / chưa kiểm chứng tự động

1. **Chưa build GUI (`KL3DAuto.Gui.exe`) và chưa chạy trình kiểm cú pháp Lua 5.0.1** do quy định không chạy lệnh terminal. Đã rà soát thủ công toàn bộ đoạn Lua sửa/thêm theo quy tắc Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, `\`, `L[...]`).
2. **Không phát hiện mâu thuẫn giữa brief và spec ở Phần C.**
