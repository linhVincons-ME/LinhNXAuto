# Báo cáo SM-02h: Bảng mã điểm thu thập cố định (GrowPoint) cho Q Sư Môn loại 6

Ngày: 19/12/2026
Brief: `.ai/briefs/SM02h_bang_diem_thu_thap.md`
File đã sửa: `lua/modules/mod_su_mon.lua`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`

## Tóm tắt đã làm

### Sửa 1: Bảng cố định `ModSuMon.GATHER_GP`
- Thêm ngay dưới `ModSuMon.GatherType` / `ModSuMon.GatherBad` tại `lua/modules/mod_su_mon.lua:75-113`.
- Đủ 27 mục cho cả 9 phái (có chú thích tiếng Việt từng phái, riêng Nga My ghi chú 3 tên điểm `"Tiểu hoàng hầu"` / `"Tiểu hắc hầu"` / `"Tiểu bạch hầu"`).
- Đã đối chiếu từng `itemId` với `ModSuMon.SECT[mp].sj` trong cùng file — khớp 27/27:
  - Thiếu Lâm (`sc 9`): `40002125=93`, `40002126=94`, `40002127=95`
  - Cái Bang (`sc 10`): `40003008=574`, `40003009=575`, `40003010=576`
  - Minh Giáo (`sc 11`): `40003016=577`, `40003017=578`, `40003018=579`
  - Võ Đương (`sc 12`): `40003021=580`, `40003022=581`, `40003023=582`
  - Thiên Long (`sc 13`): `40003000=96`, `40003001=97`, `40003002=98`
  - Tiêu Dao (`sc 14`): `40003027=583`, `40003028=584`, `40003029=585`
  - Nga My (`sc 15`): `40003031=586`, `40003032=587`, `40003033=588`
  - Tinh Túc (`sc 16`): `40003035=589`, `40003036=590`, `40003037=591`
  - Thiên Sơn (`sc 17`): `40003042=592`, `40003043=593`, `40003044=594`

### Sửa 2: `WorkType6`, `ResolveGatherMap`, `RecordGatherMiss`
- `ResolveGatherMap(memo, sect, fallbackSc)` (`lua/modules/mod_su_mon.lua:1273-1315`): vẫn đọc `"tại ..."` trong `memo` như 46t; không đọc được tên map thì trả `fallbackSc` nếu `fallbackSc ~= nil`, không thì trả `sect`.
- `WorkType6` (`lua/modules/mod_su_mon.lua:1424-1660`):
  - Tra `local gp = (defId > 0) and ModSuMon.GATHER_GP[defId] or nil`.
  - Gọi `ResolveGatherMap(m.memo, sect, gp and gp.sc or nil)` — không rơi về phái mình khi có `gp`.
  - Chọn ứng viên: `local knownD0 = (gp and gp.gp) or ((defId > 0) and ModSuMon.GatherType[defId] or nil)` và `local badMap = (not gp and defId > 0) and ModSuMon.GatherBad[defId] or nil` — khi có `gp` chỉ chọn `R` có `t.d0 == gp.gp`, không thử loại khác; không có `gp` giữ đúng đường học 46t/46u.
  - Khi túi tăng trong phase `DEM`: thêm điều kiện `not gp` nên không ghi `ModSuMon.GatherType` và không log `"hoc ma"` khi đã có trong bảng.
- `RecordGatherMiss(qs, defId, pk)` (`lua/modules/mod_su_mon.lua:1388-1422`): thêm điều kiện `ModSuMon.GATHER_GP[defId] == nil` trước phần `gMiss` / `GatherBad`. Giữ nguyên `BumpGatherSidMiss` (bỏ `sid` hụt 3 lần) và nhánh bỏ `sid` sau 15 s.

### Sửa 3: Log 1 lần mỗi Q
- Dùng cờ `qs.gGpLogged` trong `WorkType6`:
  - Có `gp`: `"[SM] thu thap <itemId> dung bang GrowPoint: ma diem <gp> map <sc>"`
  - Không có `gp`: `"[SM] thu thap <itemId> khong co trong bang, tu hoc ma"`
- Đặt sau kiểm tra hoàn thành (`cnt >= 5 or m.done`) và ngay trước đoạn `qs.gTargetMap` / `qs.gInitLogged`.

### Sửa 4: Bỏ hẳn đường đánh quái Nga My cũ
- Đã đọc toàn bộ `lua/modules/mod_su_mon.lua` (1958 dòng ban đầu): `ModSuMon.NM_GATHER_MAP` chỉ xuất hiện ở khai báo cũ và trong `ExtractGatherMob`; `ExtractGatherMob` là `local function` và không có nơi nào gọi; không còn nhánh `sect == 15` hay từ khoá `"khỉ"` nào khác cho Q loại 6.
- Đã xoá `ModSuMon.NM_GATHER_MAP` và `ExtractGatherMob`. Không đụng `ModSuMon.SECT`, `ModSuMon.GIVER`, hay các loại Q khác.

### Sửa 5: Changelog
- Đã thêm mục `### 46v. [SM-02h] Q Sư Môn loại 6: bảng mã điểm thu thập cố định cho 9 phái (19/12/2026)` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` theo mẫu Nguyên nhân / Sửa / Kiểm tra, có ghi nguồn `GrowPoint.txt` server TLBB (`Public/Config`), cột 4 = 26, và log xác nhận `40003022 = 581`.

## Kiểm tra thủ công
- Lua 5.0.1: không dùng `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không backslash trong chuỗi; không thêm upvalue/local cấp file.
- Không chạy lệnh terminal, không commit theo đúng yêu cầu.

## CÂU HỎI CHO CLAUDE
- Không có vướng mắc về logic hay nội dung brief.
- Lưu ý nhỏ: do không được chạy lệnh terminal nên chưa rà toàn bộ repo bằng `grep` xem có file nào ngoài `mod_su_mon.lua` tham chiếu `ModSuMon.NM_GATHER_MAP` hay không (`ExtractGatherMob` là `local` nên chắc chắn chỉ trong file này). Đề nghị Claude chạy kiểm tra `luac`/LuaPlus 5.0.1, `grep NM_GATHER_MAP`, và thử lại trong game (gồm cả phái nhận Q loại 6 của phái khác và Nga My).
