# BRIEF cho agy: SAFE-02 Tự chạy tiếp auto sau khi G-Login đăng nhập lại — changelog 46d

Spec (Sandy ĐÃ DUYỆT 18/12: ô riêng trong profile G-Login, mặc định tắt): `SUA_LOI/2026-12-18_SPEC_SAFE02_TIEP_TUC_AUTO_SAU_KHI_DANG_NHAP_LAI.md`. Đọc hết spec và `CLAUDE.md` trước.

## Được sửa
- `src/KL3DAuto.Gui/GLogin.cs` (lớp profile + `LoginProfileStore` đọc/ghi, `LoginProfileEditForm` thêm ô ngay dưới `_chkRelog`, `TickPlaying` / `EnterPlaying` / `GLoginPauseRow`), và `src/KL3DAuto.Gui/MainForm.cs` chỉ nếu bắt buộc để tích lại dòng.
- CHỈ ĐỌC các `lua/modules/*.lua` để trả lời mục cuối spec (module nào đọc lại lượt trong ngày từ file/ini khi khởi động lại). Không thêm cơ chế lưu mới.
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: thêm mục `### 46d. [SAFE-02] ...` ở CUỐI file (sau 46c), có danh sách module mất tiến độ khi game tắt hẳn.

## Bắt buộc
- KHÔNG đổi định dạng mật khẩu DPAPI (`PassEnc`, `Protect`/`Unprotect`) trong `bin\KL3DAuto.accounts`. Trường mới thêm vào cuối bản ghi; file .accounts cũ không có trường mới phải đọc được, mặc định `false`; ghi lại không làm hỏng profile cũ.
- Chỉ áp dụng khi vào game do đăng nhập lại (`r.Relogs > 0`) VÀ trước khi rớt dòng đang chạy (`IsAutoEnabled`, nhớ theo tên nhân vật). Lần đăng nhập đầu giữ Tạm dừng như cũ. Chờ `HasLoadedSavedProfile` + `IsCoreInjected` rồi thêm 10 s mới tích lại.
- Log đúng câu trong spec. Không MessageBox. Giữ nguyên toàn bộ phần SAFE-01 (46c) vừa thêm.
- KHÔNG chạy lệnh terminal; chỉ đọc/tìm/sửa file. Claude sẽ tự build.
- Chỗ spec không khớp code thì ghi vào "CÂU HỎI CHO CLAUDE".

## Sửa phụ cho SAFE-01 (46c) — trả lời câu hỏi 3 của agy
Trong `MainForm.cs` `IsIdleWhitelisted`: tiền tố `TT_DOI_` chỉ được coi là chờ hợp lệ khi trạng thái KHÔNG chứa `+` (khi có `+` là Khai khoáng/Hái dược chạy kèm, phần sau `+` vẫn phải giám sát đứng im). Thêm 1 dòng ghi chú vào cuối mục 46c trong changelog. Câu hỏi 1 và 2: giữ như agy đã làm.

## Cuối cùng
Tạo `.ai/briefs/SAFE02_bao_cao.md`: tóm tắt thay đổi (file, hàm, dòng) + kết quả kiểm tra module Lua + mục "CÂU HỎI CHO CLAUDE".
