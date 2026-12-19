# Brief agy 46p (số tạm): SM-02 Q Sư Môn bản chính thức

Đọc trước: `CLAUDE.md`, rồi làm ĐÚNG theo `SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md` (mục 4, 5, 6). Mục 2-3 là lý do, đọc để hiểu.

Chỉ sửa:
- `lua/modules/mod_su_mon.lua`: viết lại theo mục 4.2-4.5, dán bảng `ModSuMon.SECT` mục 6. Giữ `ModSuMon.Config/State/Mem/Step/Reset/VER` (VER = "SM-02 (19/12)"), giữ bảng `GIVER`, tiền tố trạng thái `SM_`, `Stop()` trả `SM_DUNG_<lý do>`.
- `lua/modules/kl_quest.lua`: thêm `v1,v2,v5,v6,v7` vào `KLQuest.ReadMissions` (đọc `DataPool:GetPlayerMission_Variable(i,n)` trong pcall, mặc định -1; giữ nguyên các trường cũ), thêm `KLQuest.AllAims(memo)` (dùng `string.find` lặp với vị trí bắt đầu, KHÔNG gmatch).
- `lua/modules/mod_q_bang.lua`: CHỈ thêm bí danh công khai ngay sau định nghĩa: `ModQBang._BuyBooth = BuyBooth`, `ModQBang._BoothOpen = BoothOpen`. Không đổi gì khác.
- `src/KL3DAuto.Gui/MainForm.cs`: mục 4.6 (theo mẫu ô BTĐ dòng ~1090-1096 và Q12 `_numQ12SoVong`: khai báo trường, AddRange CUỐI nhóm cha, tooltip, `AccountRuntimeConfig`, dựng cfg từ UI và từ hồ sơ với mặc định, đẩy xuống Lua ở chỗ `if ModSuMon then ...` dòng ~5120, xử lý `SM_DUNG_HET_LUOT_NGAY` / `SM_DUNG_DU_VONG` là xong ngày).
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `### 46p. [SM-02] Q Sư Môn bản chính thức (SUA_LOI/2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md, 19/12/2026)` ở cuối, liệt kê thay đổi và các điểm CHƯA xác nhận trong game (mục 7).
- `SUA_LOI/README.md`: thêm 1 dòng mục lục cho file spec SM02.

Quy tắc: Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, backslash trong chuỗi, biến `L[`); dùng `table.getn`, `math.mod`, `string.find/sub/gsub`. Chữ tiếng Việt trong file Lua là UTF-8, đổi sang mã game bằng `KL3DUI.ToGame` / so bằng `KLQuest.HasKey` như code cũ. C# .NET 4.0 (không `?.`, `$"..."`, `nameof`). Không gửi gói tự dựng, không sửa Core, không đụng `bin/`, KHÔNG chạy lệnh terminal, KHÔNG commit.

Báo cáo vào `.ai/briefs/SM02_bao_cao.md`: từng mục spec đã làm ở file + dòng nào, chỗ nào làm khác spec và vì sao, "CÂU HỎI CHO CLAUDE".
