# Brief agy 46o: Kinh Mạch Nghịch Hành

Đọc và làm ĐÚNG theo SUA_LOI/2026-12-18_SPEC_46O_KINH_MACH_NGHICH_HANH.md (mục 2, 3, 4). Chỉ sửa:
- lua/gauto_adapter.lua: thêm hàm public `GAutoAdapter.BuffList()` cạnh `GAutoAdapter.DispelRide`, dùng `BuffGuarded` + `BuffCount` + `BuffText` có sẵn, trả bảng `{ {tip=, icon=}, ... }`, hoặc nil nếu BuffGuarded trả nil (đọc buff bị tắt).
- lua/kl3d_ui_helpers.lua: hàm `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` đặt sau `KL3DUI.CastBuffKey`; trạng thái phiên trong `KL3DUI._kmnh`. Dùng `FindAndCastSkill(nil, defId, nil, nowMs)`, `Ready`/`Mark`, `KL3DUI.HpPct/MpPct/IsDead/IsMounted/NpcDialogOpen`, `GL`, `ToGame` sẵn có. Kiểm "đã học" bằng duyệt EnumAction(i,"skill") theo DefineID KHÔNG gọi DoAction (viết hàm local riêng, mẫu như FindAndCastSkill).
- src/KL3DAuto.Gui/MainForm.cs: GUI + cấu hình + tick như mục 4.
- SUA_LOI/THAY_DOI_VA_SUA_LOI.md: thêm mục 46o ở cuối.
Quy tắc: Lua 5.0.1 (không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi, biến L[); dùng table.getn, math.mod, string.find/sub. C# .NET 4.0 (không ?., $"", nameof). Không gửi gói, không đổi file khác, KHÔNG chạy lệnh terminal.
Báo cáo vào .ai/briefs/KMNH_46o_bao_cao.md: sửa gì, dòng nào, câu hỏi.
