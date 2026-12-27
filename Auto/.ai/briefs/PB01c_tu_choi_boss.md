# Brief PB-01 Đợt 3: dừng khi bị từ chối, nhiều lượt, boss (phần C của spec)

Làm tiếp trên code đợt 1, 2 trong worktree này. Đọc `CLAUDE.md`, Phần C của `SUA_LOI/2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md`. CHỈ làm Phần C, KHÔNG làm D (tổ đội). Không chạy lệnh terminal, không git, không đụng thư mục khác, `bin/`, `Release/`, .ini. Chỗ sai/không rõ thì ghi báo cáo, không tự đoán. Lua 5.0.1 như các đợt trước. Giữ BOM và kiểu xuống dòng.

## C1. NPC từ chối (cả bốn phó bản)
- `kl_quest.lua`: `KLQuest.InstRefused(st, codes)`: tìm mã trong văn bản hội thoại đang mở và trong câu hệ thống MỚI kể từ lần bấm (`InstMark` nhớ tham chiếu bảng `KL3DUI._lastSysMsg`; bảng khác tham chiếu = câu mới). So 2 cách: chuỗi thô chứa mã; hoặc chứa bản dịch `GetDictionaryString(mã)` (hàm toàn cục của game, gọi qua pcall, bỏ mã màu `#...`, bỏ qua khi rỗng, trùng chính mã, hoặc ngắn hơn 8 ký tự).
- Mã: Kỳ Cuộc, Túc Cầu `FBJR_091019_13`; Ác Bá `FBJR_091019_12`; Ác Tặc `FZXX_170414_2` (tiền tố).
- Gặp thì ghi nguyên văn, đóng bảng, trả `KC_DUNG_HET_LUOT` / `TC_DUNG_HET_LUOT` / `ATAB_DUNG_AT_HET_LUOT` / `ATAB_DUNG_AB_HET_LUOT` và xoá state của việc đó. Kiểm suốt thời gian chờ vào và cả lúc vừa mở bảng.
- Dự phòng: 5 lần bấm liền không vào được thì dừng: `KC_DUNG_CHUA_VAO_DUOC`, `TC_DUNG_CHUA_VAO_DUOC`, `ATAB_DUNG_AT_CHUA_VAO_DUOC`, `ATAB_DUNG_AB_CHUA_VAO_DUOC`, ghi nguyên văn câu trả lời lần cuối. Vào được thì đếm về 0. Ác Tặc/Ác Bá đếm theo NPC khác nhau: NPC bấm rồi không vào thì bỏ qua sid đó (Ác Tặc chưa có, làm như `abBad`); Kỳ Cuộc/Túc Cầu chỉ có một NPC nên đếm số lần bấm, các lần cách nhau ≥ 3 s (hiện dừng ngay lần đầu, phải bỏ). NPC không có dòng vào cũng tính là 1 lần.
- Bỏ một việc không được đụng việc kia: Ác Tặc dừng thì Ác Bá chạy tiếp ngay nhịp sau, state của Ác Bá (tin phái, `abBad`) còn nguyên, và ngược lại. Module cũng tự đặt `EnabledAcTac`/`EnabledAcBa = false` tương ứng.
- `MainForm.cs`: thêm nhánh `ATAB_DUNG_AT` và `ATAB_DUNG_AB` cạnh `KC_DUNG`: `StopQuestBox` đúng ô, `luaOff` đúng cờ (như dòng ~7712), `ReportError` khi `ShouldReportModuleStop`.

## C2. Kỳ Cuộc
- Ra ngoài thì KHÔNG dừng: ghi "xong lượt N", xoá state (giữ số lượt), quay lại NPC đi lượt nữa.
- Boss chỉ là quái tên chứa "viễn cổ kỳ hồn" có hp == 0. Xoá các từ dự phòng, `C.BossKeys`, và luật "khuất trong 15 ô là chết".
- Ra: sau 20 s tới Tế Thánh, MỞ bảng, rồi bấm dòng script 44000 opt 0 (không thấy trong danh sách thì gọi `QuestFrameOptionClicked(-1, 44000, 0)` khi bảng đang mở, rồi mới tới tìm chữ rời/ra/về). Không gửi 44000/0 khi bảng chưa mở. Tối đa 5 lần như cũ.
- `mod_chinh_tuyen.lua` gọi `ModKyCuoc.Step(nowMs, true)` vẫn phải đúng: xong thì sổ Q báo done, không bấm vào lượt nữa.

## C3. Ác Tặc (trong phó bản)
- Boss chết = quái có `title` khác rỗng và hp == 0 (`ListMobs(true)`). Ghi tên + danh hiệu 1 lần.
- Từ lúc boss chết: 12 s vẫn nhặt đồ, còn quái sống gần thì vẫn đánh; sau đó `GAutoAdapter.Ride(true, nowMs)` rồi đứng yên (không MoveTo, tắt auto-train), trạng thái `ATAB_AT_CHO_RA`.
- 40 s liền không thấy quái sống nào mà vẫn ở trong: xoá cờ boss, đi điểm tiếp; xác boss cũ (sid đã ghi) không được tính lại.
- Không đọc được danh hiệu (Core cũ / `TITLE_TAT`) thì đi tuần như cũ, ghi log 1 lần.

## C4. Ác Bá
Boss chết = tên chứa "ác bá", hp == 0; chờ 15 s rồi như C3 (`ATAB_AB_CHO_RA`). Hết quái thường mà boss chưa chết thì vẫn đi điểm.

## C5. Xuống ngựa
Ác Tặc/Ác Bá có quái gần thì `Ride(false)` trước khi `FightStep`, như `WanderFight` (trả trạng thái xuống ngựa khi "CASTING").

## C6. Tin Ác Bá (chỉ phần dự phòng)
Nguồn khung chat CHƯA dò: không làm, ghi "chưa làm" trong changelog. Chỉ làm:
- `HookSysMsg` thêm hàng `KL3DUI._sysMsgs` (tối đa 30 câu, mỗi câu có số thứ tự tăng dần); `_lastSysMsg` giữ nguyên cách dùng cũ.
- `CheckSysMsg` đọc hết câu mới, câu có "giang hồ" (hoặc "tà đạo") và tên phái thì thêm phái vào danh sách tin (hạn 40 phút như cũ, trùng phái thì làm mới giờ). Đi tin mới nhất trước; đi xong một lượt ở phái đó thì bỏ tin đó, sang tin sau. Hết tin thì về phái mình. Ô chọn phái trên GUI > 0 vẫn thắng.

## Changelog và báo cáo
Bổ sung đợt 3 vào mục `## PB-01`, thêm dòng "Chưa làm: đọc khung chat (C6), tổ đội (phần D)". VER các module: `PB-01c (26/12)`. Sửa chú thích đầu file 3 module cho đúng hành vi mới, sửa tooltip Kỳ Cuộc/Ác Tặc/Ác Bá. Cập nhật dòng PB-01 trong `SUA_LOI/README.md` (đã code A-C, chưa thử trong game). Báo cáo: `.ai/briefs/PB01c_bao_cao.md`.
