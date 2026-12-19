# SM-02h: Q Sư Môn loại 6 dùng bảng mã điểm thu thập cố định (GrowPoint) cho cả 9 phái

Changelog: 46v (cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md). Chỉ sửa lua/modules/mod_su_mon.lua và changelog. Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), không backslash trong chuỗi. KHÔNG chạy lệnh terminal, không commit. Báo cáo: .ai/briefs/SM02h_bao_cao.md (có mục "CÂU HỎI CHO CLAUDE" nếu có gì không làm được theo brief).

## Lý do
Log 19/12 17:21: Auto học mã điểm thu thập (d0 của KL3D_ListTrippers) bằng cách thử từng loại, mất ~50 s; bảng học ModSuMon.GatherType chỉ nằm trong RAM nên nạp lại Auto là mất, lần sau lại thử từ đầu.
GrowPoint.txt của server TLBB (Public/Config, cột 4 = 26 là điểm Q sư môn) cho biết đúng mã điểm theo tên vật. Log đã xác nhận 40003022 Võ Đương Thủ Ô = d0 581, khớp file.
Q loại 6 có ở cả 9 phái, không riêng Tinh Túc; và KL có thể giao vật của phái khác (Tinh Túc nhận Võ Đương Thủ Ô).

## Sửa 1: bảng cố định
Thêm gần ModSuMon.GatherType (khoảng dòng 77):
ModSuMon.GATHER_GP = { [itemId] = { gp = <mã điểm d0>, sc = <map> }, ... } với đủ 27 dòng:
- Thiếu Lâm sc 9: 40002125=93, 40002126=94, 40002127=95
- Cái Bang sc 10: 40003008=574, 40003009=575, 40003010=576
- Minh Giáo sc 11: 40003016=577, 40003017=578, 40003018=579
- Võ Đương sc 12: 40003021=580, 40003022=581, 40003023=582
- Thiên Long sc 13: 40003000=96, 40003001=97, 40003002=98
- Tiêu Dao sc 14: 40003027=583, 40003028=584, 40003029=585
- Nga My sc 15: 40003031=586 (Trang sức bị mất, điểm "Tiểu hoàng hầu"), 40003032=587 (Tế phẩm bị mất, "Tiểu hắc hầu"), 40003033=588 (Châu báu bị mất, "Tiểu bạch hầu")
- Tinh Túc sc 16: 40003035=589, 40003036=590, 40003037=591
- Thiên Sơn sc 17: 40003042=592, 40003043=593, 40003044=594
Ghi chú tiếng Việt ngắn cho từng phái (comment Lua).

## Sửa 2: WorkType6
- local gp = (defId > 0) and ModSuMon.GATHER_GP[defId] or nil
- Map nhặt: vẫn đọc chữ "tại ..." trong memo như 46t (ResolveGatherMap). Nếu không đọc được tên map thì dùng gp.sc khi có gp; KHÔNG rơi về phái của mình khi có gp. Cách làm gợi ý: thêm tham số thứ 3 fallback cho ResolveGatherMap (memo, sect, fallbackSc) — return cuối dùng fallbackSc nếu có, không thì sect như cũ. Món không có trong bảng: giữ như cũ.
- Chọn ứng viên: nếu có gp thì knownD0 = gp.gp (chỉ chọn R có t.d0 == gp.gp, không thử loại khác). Không có gp thì giữ đúng cách học GatherType/GatherBad của 46t/46u làm dự phòng.
- Có gp thì KHÔNG ghi GatherBad cho món này (RecordGatherMiss bỏ phần gMiss/GatherBad khi defId có trong GATHER_GP; phần BumpGatherSidMiss / bỏ sid 15 s giữ nguyên). Cũng không cần ghi GatherType (có thể bỏ qua log "hoc ma" khi có gp).

## Sửa 3: log
Log đúng 1 lần mỗi Q (dùng cờ trong qs, ví dụ qs.gGpLogged):
- có gp: "[SM] thu thap <itemId> dung bang GrowPoint: ma diem <gp> map <sc>"
- không có: "[SM] thu thap <itemId> khong co trong bang, tu hoc ma"

## Sửa 4: Nga My
Bỏ hẳn đường đánh quái cũ: xoá ModSuMon.NM_GATHER_MAP và ExtractGatherMob (đang đánh dấu "không dùng từ 46t"), sau khi rà bằng tìm kiếm là không còn chỗ nào gọi. Nếu còn chỗ khác trong file đánh quái cho loại 6 Nga My (sect == 15 + khỉ) thì bỏ luôn, để loại 6 Nga My đi đúng WorkType6 nhặt điểm như các phái khác. Không đụng phần Q loại khác.

## Sửa 5: changelog
Thêm "### 46v. [SM-02h] Q Sư Môn loại 6: bảng mã điểm thu thập cố định cho 9 phái (19/12/2026)" cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md theo mẫu 46t/46u (Nguyên nhân / Sửa / Kiểm tra). Ghi nguồn: GrowPoint.txt server TLBB (Public/Config), cột 4 = 26 là điểm Q sư môn; log xác nhận 40003022 = 581.
