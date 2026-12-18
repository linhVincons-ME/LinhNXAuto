# SPEC SAFE-02: Tiếp tục auto sau khi G-Login tự đăng nhập lại (Sandy ĐÃ DUYỆT 18/12)

- Ngày: 2026-12-18. Người yêu cầu: Sandy ("Theo đề xuất", 18/12). Phân tích: Claude. Người code: agy.
- Mục changelog đề xuất: **46d** (đặt tạm).
- Trạng thái: **Sandy đã duyệt 18/12 14:27**: thêm ô riêng trong profile G-Login, mặc định tắt. Quy tắc 06/12 vẫn giữ cho lần đăng nhập đầu.

## 1. Hiện trạng (đã kiểm tra code, sửa lại đề xuất ngày 18/12 sáng)
Phần "tự đăng nhập lại khi rớt" **đã có** trong `GLogin.cs` (06/12): tích riêng từng profile, rớt 30 s mới đăng nhập lại, tối đa 5 lần liền, chơi ổn 10 phút thì xoá đếm, sai mật khẩu / khoá / client cũ thì dừng hẳn (`TickPlaying`, `Fail`). Tương đương ô "Relog" của iAuto.
Chỗ còn thiếu so với iAuto: sau khi vào lại, `GLoginPauseRow` luôn để dòng ở **Tạm dừng** (`EnterPlaying` log "Auto để Tạm dừng, tích ô để chạy"), nên chạy qua đêm mà rớt mạng thì Q bang / thương nhân / BTĐ đứng tới sáng.

## 2. Yêu cầu
- [ ] Thêm ô trong form profile G-Login, ngay dưới ô tự đăng nhập lại: `Đăng nhập lại do rớt thì tự chạy tiếp auto` (mặc định **tắt**, lưu theo profile trong `bin\KL3DAuto.accounts`; không đổi định dạng mật khẩu DPAPI).
- [ ] Chỉ áp dụng cho lần vào game do **đăng nhập lại** (`r.Relogs > 0`). Lần đăng nhập đầu do Sandy bấm vẫn để Tạm dừng như quy tắc 06/12.
- [ ] Trước khi rớt, ghi nhớ trạng thái dòng (`IsAutoEnabled`) theo tên nhân vật. Khi vào lại đúng nhân vật đó, đã nạp hồ sơ (`HasLoadedSavedProfile`) và Core đã gắn (`IsCoreInjected`) thì chờ thêm 10 s rồi trả lại đúng trạng thái cũ (đang chạy thì tích lại dòng). Đang Tạm dừng trước khi rớt thì giữ Tạm dừng.
- [ ] Ghi log: `[<profile>] Đăng nhập lại xong, tự chạy tiếp auto (trước khi rớt đang chạy).`
- [ ] Module nhớ tiến độ trong bộ nhớ Lua của game (Q bang lượt, thương nhân đợt) sẽ mất nếu game bị tắt hẳn. agy kiểm tra từng module: khi khởi động lại có đọc lại lượt trong ngày từ file/ini không; module nào không có thì ghi rõ trong changelog, không tự thêm cơ chế lưu mới trong spec này.

## 3. Kiểm tra
- [ ] Đang chạy Q bang, rút mạng 40 s → G-Login đăng nhập lại → sau ~10 s dòng tự tích, Q bang chạy tiếp.
- [ ] Dòng đang Tạm dừng lúc rớt → vào lại vẫn Tạm dừng.
- [ ] Ô tắt → hành vi y như hiện nay.
