# Brief agy 46o sửa 1: Sandy đổi yêu cầu

Đọc mục 6 cuối file SUA_LOI/2026-12-18_SPEC_46O_KINH_MACH_NGHICH_HANH.md (thay mục 2-4). Sửa lại phần vừa làm:

1. MainForm.cs:
   - GỠ hẳn ô `_cboxKMNH`, `_numKMNHKhi`, `_numKMNHMau`, nhãn, tooltip, field cấu hình theo nhân vật, đọc/ghi map, SwitchProfile của chúng (nhóm grpPet trở về như cũ).
   - Thêm `_mKMNH = new ToolStripMenuItem("Kinh Mạch Nghịch Hành (Tinh Túc)") { CheckOnClick = true }` (mặc định không tích), `ToolTipText` như mục 6, add vào mCfg ngay sau `_mAutoConfirmScene` (trước ToolStripSeparator). Khai báo cùng dòng các field menu. Thêm vào mảng `foreach (var mi in new[] { _mUseF1Skill, _mLightMode, _mAutoConfirmScene, _mShowLog })` để đánh dấu dirty; lưu `menu.kmnh=` cạnh `menu.confirm=`; đọc lại `menu.kmnh` cạnh `menu.confirm`.
   - Tick: thay điều kiện `cfg.KMNH` bằng `_mKMNH.Checked`, truyền hằng `KMNH_KHI = 70`, `KMNH_MAU = 70` (const trong lớp). Log như cũ, bỏ các thông báo liên quan Thủy Độn tự bật / thiếu 446. Kết quả "KMNH_CHUA_TINH_TUC" hoặc rỗng thì không log.
2. kl3d_ui_helpers.lua `KL3DUI.KMNHStep`:
   - BỎ HẲN mọi chỗ bấm 446 / học icon / tdUntil / THIEU_446. Không gọi FindAndCastSkill với 446 trong bất cứ trường hợp nào.
   - Chưa học 447: trả "" (im lặng), cache 60 s rồi kiểm lại (không đặt off vĩnh viễn).
   - Nhận biết Thủy Độn bằng GAutoAdapter.BuffList() theo mục 6. Lần đầu đọc được buff mỗi phiên: trả 1 lần "KMNH_BUFF|<icon>|<tip 40 ký tự>;..." để GUI log.
   - Đọc được buff và CÓ Thủy Độn: bấm 447 (Ready 1500). Không đọc được buff hoặc không thấy chữ: vẫn thử 447 với chặn 2 lần khí không tăng -> nghỉ 30 s. Trả "KMNH_KHI_KHONG_TANG" tối đa 1 lần / 10 phút (các lần khác trả "").
3. THAY_DOI_VA_SUA_LOI.md mục 46o: cập nhật mô tả theo thay đổi (menu Thiết lập, không bấm 446, ngưỡng cố định 70/70).
Lua 5.0.1, C# .NET 4.0 như brief trước. KHÔNG chạy lệnh terminal. Báo cáo vào .ai/briefs/KMNH_46o_bao_cao_sua1.md.
