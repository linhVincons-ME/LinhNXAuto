# Brief KEY-01 cho agy

Đọc `SUA_LOI/2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md` (toàn bộ) và `CLAUDE.md`, rồi viết code đúng spec.

CHỈ sửa 3 file trong bản sao:
- `.ai/key01/src/KL3DAuto.Core/dllmain.cpp`
- `.ai/key01/lua/kl3d_ui_helpers.lua`
- `.ai/key01/src/KL3DAuto.Gui/MainForm.cs` (và `AccountContext.cs` cùng thư mục nếu cần thêm trường)

Không sửa `lua/`, `src/`, `bin/` ở thư mục gốc hay thư mục `wt_*`. Không chạy, tắt Auto hay game. Không commit, push. Không build vào `bin/` gốc.
Giữ bảng mã, BOM và kiểu xuống dòng của từng file. Lua 5.0.1: không dùng `#`, `%`, `...`, `s:method()`, dấu gạch chéo ngược trong chuỗi, biến tên `L` theo sau là `[`; dùng `table.getn`, `math.mod`.
Dùng lại hàm sẵn có (ObjMgr, WalkMap, VisitFindKeyByObj, ReadObjNameSafe, SafeReadDword, FightLog, Ready/Mark). Không sửa phần không liên quan.
Chỗ spec không rõ: chọn hướng không đánh, ghi vào báo cáo.
Xong thì ghi `.ai/briefs/KEY01_bao_cao.md`: đã sửa gì (file:dòng), điểm chưa chắc, điều chưa kiểm.
