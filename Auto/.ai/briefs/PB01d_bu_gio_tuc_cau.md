# Brief PB-01 Đợt 4: bù giờ cho việc bị phó bản chen, Túc Cầu nhiều lượt

Làm tiếp trên code trong worktree này. Đọc `CLAUDE.md`. Không chạy lệnh terminal, không git, không đụng thư mục khác, `bin/`, `Release/`, .ini. Lua 5.0.1 (không `#`, `%`, `gmatch`, `s:method()`, `...`, dấu `\`, biến `L`). Giữ BOM và kiểu xuống dòng. Chỗ sai/không rõ thì ghi báo cáo, không tự đoán. KHÔNG làm tổ đội, KHÔNG làm đọc khung chat.

## 1. Bù giờ
`lua/kl3d_auto_main.lua` đã tính `dt` lúc phó bản trả lượt và cộng vào `ModQBang.State.memoAt`. Giữ nguyên phần Q bang. Thêm: với mỗi module Sư Môn, Tàng Bảo Đồ, Q12 (Q1/Q2/Q3), Cầu Phúc đang tích và có hàm `BuGio`, gọi `ModX.BuGio(dt, nowMs)` qua `pcall` (lỗi thì log 1 lần). Chỉ gọi đúng lúc trả lượt, chỉ khi `dt > 0`. Không tích phó bản thì không chạy đoạn này.

Hàm chung trong `kl_quest.lua`: `KLQuest.ShiftTimers(tbl, keys, dt, nowMs)`: mỗi khoá có giá trị số thì `giá trị = min(giá trị + dt, nowMs)`; bảng nil hoặc khoá nil thì bỏ qua.

Mỗi module tự viết `BuGio`, danh sách khoá ghi RÕ từng tên, không quét mọi trường:
- `mod_su_mon.lua`: `State`: `fbOutWaitAt`, `returnAt`, `acceptAt`. `State.qState`: `gatherLastIncAt`, `fbInAt`, `fbAbandonWait`, `fbWaitDone`, `vpNgoaiAt`, `khoAt`, `foundItemAt`. `qState.gTarget`: `progAt`, `moveAt`, `startAt`, `lostAt`, `lastAt` (`nearMs` cộng dồn theo `lastAt`). `qState.gPatrol`: `at`.
  Thêm: nếu lúc trả lượt đang có `qs.fbWaitDone` (vừa bấm vào phó bản phái, chưa vào) và `KLQuest.IsRealMap(scene hiện tại) == true` thì lần bấm đó coi như bỏ: xoá `fbWaitDone` và `fbFromSc` để bấm lại từ đầu, KHÔNG tăng `fbTries`. Lý do: `scNow ~= qs.fbFromSc` (quanh dòng 2067) sẽ tưởng map đang đứng (ví dụ Lạc Dương) là phó bản. Đọc luồng WorkFuBen để chắc xoá hai trường này là đủ; không đủ thì ghi rõ và xoá đúng trường cần xoá.
- `mod_tang_bao_do.lua`: `State`: `cmdUsedAt`, `cmdLastUseAt`, `summonedAt`, `doatBaoHpAt`, `lastDoatBaoAt`, `abandonSince`, `poorSince`, `huyTalkSince`. `State.pendingAccept.at`, `State.pendingReturn.at`. `State.dig`: `usedAt`, `noMobSince`.
- `mod_q12_to_chau.lua`: `State.pending.at`; `State.q3pb`: `at`, `raAt`, `arriveAt`.
- `mod_cau_phuc.lua`: `phaseAt`; và nếu đang `phase == "CAU"` thì đánh dấu vòng này bị chen: hết vòng không tăng `miss` (nhân vật đã rời chỗ quả cầu). Xoá dấu khi hết vòng.

KHÔNG bù, vì là hạn của server hoặc giờ thật; ghi chú thích ngay tại `BuGio` và liệt kê trong báo cáo + changelog:
- Sư Môn: `wait15Until`, `wait15TryAt` (khung 15 phút).
- Tàng Bảo Đồ: `huyAt`, `huyLastTryAt` (chờ 960 s sau khi huỷ Q).
- Q12: `wait30pUntil` (NPC báo chờ 30 phút), mọi mốc `os.time` (`bossDeadAt`, giờ tin hệ thống).
- Quái do Trừng ác lệnh / đào bản đồ gọi ra, quả cầu Cầu Phúc, phó bản phái Sư Môn: server có thể tự xoá khi hết giờ; Auto chỉ bù giới hạn của chính mình, không biết quái/quả cầu còn hay không. Ghi rõ điều này.

## 2. Túc Cầu nhiều lượt (`mod_tuc_cau.lua`)
Làm giống Kỳ Cuộc: ra khỏi phó bản thì KHÔNG dừng; ghi "xong lượt N", tắt auto-train, `ClearInstScene`, `State = { turns = N }`, trả `TC_XONG_LUOT_N`, nhịp sau quay lại Vu Thiên Thiên đi lượt nữa. Chỉ dừng khi NPC từ chối (`TC_DUNG_HET_LUOT`) hoặc 5 lần liền không vào được (`TC_DUNG_CHUA_VAO_DUOC`), hai luật này đã có. `Stop` và các lý do dừng khác giữ nguyên. Sửa chú thích đầu file, `VER` = `PB-01d (26/12)`.
`MainForm.cs`: sửa tooltip `_cboxTucCau` (đang nói "hết giờ hệ thống tự đưa ra thì báo xong"). Kiểm có chỗ nào khác dựa vào `TC_DUNG_XONG` không.

## Changelog và báo cáo
Thêm "Đợt 4" vào mục `## PB-01`. Báo cáo `.ai/briefs/PB01d_bao_cao.md`.
