# Báo cáo PB-01 Đợt 4 (`PB01d_bu_gio_tuc_cau`)

- Ngày: 26/12/2026
- Phạm vi: Brief `.ai/briefs/PB01d_bu_gio_tuc_cau.md` — bù giờ cho các module bị phó bản chen lượt và Túc Cầu đi nhiều lượt giống Kỳ Cuộc. Không chạy lệnh terminal, không git, không đụng thư mục khác, `bin/`, `Release/`, `.ini`. Không làm tổ đội, không làm đọc khung chat.

## 1. Các file đã sửa

1. `lua/modules/kl_quest.lua`
2. `lua/kl3d_auto_main.lua`
3. `lua/modules/mod_su_mon.lua`
4. `lua/modules/mod_tang_bao_do.lua`
5. `lua/modules/mod_q12_to_chau.lua`
6. `lua/modules/mod_cau_phuc.lua`
7. `lua/modules/mod_tuc_cau.lua`
8. `src/KL3DAuto.Gui/MainForm.cs`
9. `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

## 2. Kết quả từng mục theo brief

### 1. Bù giờ khi bị phó bản chen lượt
- **`lua/modules/kl_quest.lua`:**
  - Thêm `KLQuest.ShiftTimers(tbl, keys, dt, nowMs)`: với mỗi khoá trong `keys` có giá trị kiểu số trong `tbl`, cộng thêm `dt` và chặn trần `nowMs` (`min(v + dt, nowMs)`); bỏ qua nếu `tbl`/`keys` không phải bảng, `dt <= 0`, hoặc khoá/giá trị nil.
- **`lua/kl3d_auto_main.lua`:**
  - Giữ nguyên cộng bù `ModQBang.State.memoAt` khi trả lượt.
  - Thêm hàm cục bộ `CallBuGio(mod, name, dt, nowMs)` gọi `mod.BuGio(dt, nowMs)` qua `pcall`, nếu lỗi thì ghi log 1 lần theo tên module.
  - Trong nhánh `elseif KL3DAuto._pbStartAt ~= nil then` (chỉ chạy đúng lúc phó bản trả lượt và khi `dt > 0`; không tích phó bản thì `_pbStartAt` luôn nil nên không chạy), gọi `CallBuGio` cho các module đang tích: `ModSuMon`, `ModTangBaoDo`, `ModQ12` (`Q1`/`Q2`/`Q3`), `ModCauPhuc`.
- **`lua/modules/mod_su_mon.lua` (`ModSuMon.BuGio`):**
  - Bù `State`: `fbOutWaitAt`, `returnAt`, `acceptAt`.
  - Bù `State.qState`: `gatherLastIncAt`, `fbInAt`, `fbAbandonWait`, `fbWaitDone`, `vpNgoaiAt`, `khoAt`, `foundItemAt`.
  - Bù `qState.gTarget`: `progAt`, `moveAt`, `startAt`, `lostAt`, `lastAt`.
  - Bù `qState.gPatrol`: `at`.
  - Kiểm tra luồng `WorkFuBen`: khi đang có `qs.fbWaitDone ~= nil` và `KLQuest.IsRealMap(scene hiện tại) == true`, xoá `qs.fbWaitDone = nil` và `qs.fbFromSc = nil` (không tăng `qs.fbTries`). Đã kiểm tra luồng `WorkFuBen`: khi `qs.fbWaitDone` đã được gán thì hàng đợi `VAO_FB` đã kết thúc, `qs.fbIn`/`qs.fbAbandonWait`/`st.lastFbScene` đều chưa đặt, giữ `qs.fbScript` vô hại; xoá hai trường này là đủ để nhịp sau `WorkFuBen` quay lại NPC bấm vào phó bản từ đầu mà không nhận nhầm map đang đứng là phó bản.
- **`lua/modules/mod_tang_bao_do.lua` (`ModTangBaoDo.BuGio`):**
  - Bù `State`: `cmdUsedAt`, `cmdLastUseAt`, `summonedAt`, `doatBaoHpAt`, `lastDoatBaoAt`, `abandonSince`, `poorSince`, `huyTalkSince`.
  - Bù `State.pendingAccept.at`, `State.pendingReturn.at`.
  - Bù `State.dig`: `usedAt`, `noMobSince`.
- **`lua/modules/mod_q12_to_chau.lua` (`ModQ12.BuGio`):**
  - Bù `State.pending.at`.
  - Bù `State.q3pb`: `at`, `raAt`, `arriveAt`.
- **`lua/modules/mod_cau_phuc.lua` (`ModCauPhuc.BuGio` & `Step`):**
  - Bù `State.phaseAt`.
  - Nếu đang `st.phase == "CAU"` thì đặt `st.interrupted = true`; khi hết vòng, nếu chưa thấy quả cầu và không có vật phẩm nhưng `st.interrupted == true` thì không tăng `st.miss`, rồi xoá `st.interrupted = nil` (và cũng đặt `nil` khi mở pha `"CAU"` mới).

#### Danh sách KHÔNG bù và lưu ý giới hạn phía server
- **KHÔNG bù** (vì là hạn của server hoặc giờ thật; đã ghi chú thích ngay tại hàm `BuGio` của từng module và trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`):
  - **Sư Môn:** `wait15Until`, `wait15TryAt` (khung chờ 15 phút).
  - **Tàng Bảo Đồ:** `huyAt`, `huyLastTryAt` (chờ 960 s sau khi huỷ Q).
  - **Q12:** `wait30pUntil` (NPC báo chờ 30 phút), mọi mốc `os.time` (`ModQ12.Gate.bossDeadAt`, giờ tin hệ thống).
- **Lưu ý phía server:** Quái do Trừng ác lệnh / đào bản đồ gọi ra, quả cầu Cầu Phúc, và phó bản phái Sư Môn có thể bị server tự xoá/đóng khi hết giờ; Auto chỉ bù các giới hạn thời gian của chính mình, không biết quái/quả cầu còn hay không.

### 2. Túc Cầu nhiều lượt (`mod_tuc_cau.lua` & `MainForm.cs`)
- **`lua/modules/mod_tuc_cau.lua`:**
  - Khi `st.inside` mà đã ra khỏi phó bản: không gọi `Stop("XONG")`; tăng `turns = (st.turns or 0) + 1`, tắt auto-train (`KL3DUI.SetAutoTrain(false)`), gọi `ui.ClearInstScene()`, ghi log `"xong lượt N, quay lại Vu Thiên Thiên đi lượt nữa."`, đặt `ModTucCau.State = { turns = turns }`, trả `"TC_XONG_LUOT_" .. tostring(turns)` để nhịp sau quay lại Vu Thiên Thiên đi lượt tiếp.
  - Giữ nguyên `Stop` và mọi lý do dừng (`TC_DUNG_HET_LUOT`, `TC_DUNG_CHUA_VAO_DUOC`, `TC_DUNG_KHONG_RA_DUOC`, `TC_DUNG_KHONG_THAY_NPC_RA`).
  - Cập nhật chú thích đầu file và đổi `ModTucCau.VER = "PB-01d (26/12)"`.
- **`src/KL3DAuto.Gui/MainForm.cs`:**
  - Cập nhật tooltip `_cboxTucCau`: bỏ câu "hết giờ hệ thống tự đưa ra thì báo xong", đổi sang mô tả ra ngoài tự quay lại Vu Thiên Thiên đi lượt tiếp, chỉ dừng khi NPC từ chối (hết lượt) hoặc 5 lần liền không vào được.
  - **Kiểm tra phụ thuộc vào `TC_DUNG_XONG`:** đã rà toàn bộ `MainForm.cs`, `lua/kl3d_auto_main.lua`, `lua/modules/mod_chinh_tuyen.lua` và `lua/modules/mod_tuc_cau.lua` — không có chỗ nào phụ thuộc trực tiếp vào `TC_DUNG_XONG` (`MainForm.cs` chỉ bắt tiền tố `TC_DUNG` cho các lý do dừng còn lại).

### 3. Changelog
- Đã thêm mục **Đợt 4** vào `## PB-01` trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (kèm danh sách không bù và lưu ý server).

## 3. Chỗ cần lưu ý / chưa kiểm chứng tự động

1. **Chưa build GUI (`KL3DAuto.Gui.exe`) và chưa chạy trình kiểm cú pháp Lua 5.0.1** do quy định không chạy lệnh terminal. Đã rà soát thủ công toàn bộ đoạn Lua sửa/thêm theo quy tắc Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, `\`, `L[...]`).
2. **Không phát hiện chỗ sai hay mâu thuẫn trong brief.**
