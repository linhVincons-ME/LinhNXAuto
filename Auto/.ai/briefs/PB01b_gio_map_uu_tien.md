# Brief PB-01 Đợt 2: bỏ giờ, chọn map, phái mới, ưu tiên (phần B của spec)

Làm tiếp trên code đợt 1 đang có trong worktree này. Đọc `CLAUDE.md`, Phần B và "Bảng điểm bổ sung" của `SUA_LOI/2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md`. CHỈ làm Phần B, KHÔNG làm C, D. Không chạy lệnh terminal, không git, không đụng thư mục khác, không đụng `bin/`, `Release/`, file .ini. Chỗ sai/không rõ thì ghi báo cáo, không tự đoán. Lua 5.0.1 như đợt 1 (không `#`, `%`, `gmatch`, `s:method()`, `...`, dấu `\`, biến `L`). Giữ BOM và kiểu xuống dòng.

## B1. Bỏ giờ (`lua/modules/mod_ac_tac_ac_ba.lua`)
- `ShouldRunNow` = có tích Ác Tặc hoặc Ác Bá. `Step` không xét giờ: có Ác Tặc thì làm Ác Tặc, không thì Ác Bá. Xoá `IsAcTacTime`, `IsAcBaTime`, `LogWaitOnce`, `GetNowHM`, bảng giờ và trạng thái `ATAB_*_CHO_GIO`.
- `MainForm.cs`: xoá 2 tiền tố `ATAB_AT_CHO_GIO`, `ATAB_AB_CHO_GIO` khỏi `IdleWhitelistPrefixes`. Tooltip có thể nhắc giờ mở của game nhưng ghi rõ Auto không xét giờ.

## B2. Ô chọn map Ác Tặc (`src/KL3DAuto.Gui/MainForm.cs`)
- `private ComboBox _cboAcTacMap;` Mục: `Ngẫu nhiên`=0, `Vô Lượng Sơn`=6, `Kính Hồ`=5, `Kiếm Các`=7, `Thái Hồ`=4, `Tung Sơn`=3, `Đôn Hoàng`=8. Làm y cách `_cboAcBaPhai` (mảng tên + mảng số + hàm FromName; tên lạ thì 0).
- Thêm vào CUỐI `p2.Controls.AddRange` (không lệch thứ tự ô của .ini kiểu cũ). Đọc `BuildLegacyKeyMaps` để chắc ô mới không làm lệch khoá cũ.
- Bố cục hàng 2 (rộng 420): Ác Tặc x=24; combo map x=86 rộng 98; Ác Bá x=192; combo phái x=250 rộng 140. Không ô nào đè nhau.
- Thêm `AcTacMap` vào `AccountRuntimeConfig`, đọc ở CẢ HAI chỗ (nhân vật đang chọn và từ Settings), truyền vào Lua: `c.AtMap = <số>`.
- Lua: `C.AtMap` mặc định 0. >0 thì đi đúng map đó; 0 thì bốc trong `AC_TAC_MAPS` (3/4/6/7/8, không có Kính Hồ). `C.AtMap` đổi thì xoá `st.atMap`, điểm ngẫu nhiên, NPC đang nhắm.
- Thêm `PTS[5]` và 6 phái mới (435, 521, 197, 720, 318, 437) theo spec, chép đúng từng số. `mod_su_mon.lua:2900` lấy `ModAcTacAcBa.PTS[targetMap]` làm điểm dự phòng, nên thêm vào `PTS` sẽ làm Sư Môn đổi hành vi. Để 7 bảng điểm mới trong bảng riêng `ModAcTacAcBa.PTS_PB`; module này tra `PTS_PB[map] or PTS[map]`; `PTS` cũ giữ nguyên.

## B3. Phái Ác Bá
Thêm vào CUỐI `AcBaPhaiItems` / `AcBaPhaiMap`: Mộ Dung 435, Đường Môn 521, Quỷ Cốc 197, Đào Hoa Đảo 720, Vạn Kiếm Cốc 318, Ác Nhân Cốc 437.

## B4. Ưu tiên (`lua/kl3d_auto_main.lua`)
Phó bản đang tích chạy trước MỌI việc khác, kể cả Q bang và Thương nhân. Thứ tự: Ác Tặc/Ác Bá, Kỳ Cuộc, Túc Cầu. Đang ở trong phó bản của việc nào trong bốn việc này (`InstPeek` đúng và việc đó đang tích) thì việc đó chạy trước.
- Viết hàm `KL3DAuto.PickDungeon(nowMs)` trả "ATAB" | "KC" | "TC" | nil. Nhánh phó bản đứng đầu chuỗi `if/elseif`; bỏ các nhánh KC/TC/ATAB cũ ở giữa và cuối. Cấu hình GAutoAdapter của nhánh giữ như nhánh cũ (UseRunFast, RideDist, UseKLGraph, UseDichTram).
- Đợi (trả nil để việc cũ chạy tiếp) khi:
  a. Có tích một trong: Q bang, Sư Môn, Q1/Q2/Q3, Tàng Bảo Đồ, Linh Thú, Cầu Phúc, Lv28-40; VÀ đang ở map không phải map thật (`KLQuest.IsRealMap(scene) == false`); VÀ không phải phó bản của ta. `IsRealMap` trả nil (đang nạp map) thì giữ quyết định của nhịp trước.
  b. Thương nhân đang tích VÀ đang cầm ngân phiếu (= đang áp tải). Thêm `ModThuongNhan.DangCamPhieu(nowMs)` gọi `FindNote`, nhớ kết quả 1 s (xử lý đồng hồ lùi). Chỉ gọi khi có tích cả phó bản và Thương nhân.
- QUAN TRỌNG: `InstPeek(st, kind)` hiện truyền `nowMs = nil` nên không nhận cách "vừa bấm trong 15 s". Nhịp đầu sau khi vào phó bản tên lạ, `PickDungeon` sẽ tưởng đó là phó bản của việc khác và nhường lượt mãi. Thêm tham số thứ 3 `nowMs` cho `InstPeek`, và `PickDungeon` phải truyền vào. Khi tên map rỗng (đang nạp) thì không được mất lượt.
- Log 1 lần khi bắt đầu đợi (lý do) và 1 lần khi phó bản nhận lượt.
- KHÔNG tích phó bản nào thì chuỗi cũ phải chạy y như trước: không gọi thêm hàm, không đổi Config, không đổi trạng thái trả về.
- Sửa dòng chú thích thứ tự ưu tiên ở đầu file. `MainForm.cs` chỗ `modeText`: đưa phó bản (AT/AB, "Kỳ Cuộc", "Túc Cầu") lên trước T.Nhân cho khớp thứ tự.
- Đồng hồ 15 phút của Q bang (`st.memoAt` trong `mod_q_bang.lua` ~5782) không được tính thời gian phó bản chen vào, nếu không Q bang sẽ báo "kẹt quá 15 phút" ngay khi nhận lại lượt. Trong `kl3d_auto_main.lua`: khi phó bản trả lượt cho Q bang, cộng thời gian đã chen vào `ModQBang.State.memoAt` (chỉ khi có giá trị). Không sửa `mod_q_bang.lua`. Module khác có đồng hồ tương tự (Sư Môn, Q12, Tàng Bảo Đồ) thì chỉ liệt kê trong báo cáo.

## Changelog và báo cáo
Bổ sung đợt 2 vào mục `## PB-01` đã có. Đổi `VER` module Ác Tặc/Ác Bá thành `PB-01b (26/12)`. Báo cáo: `.ai/briefs/PB01b_bao_cao.md`.
