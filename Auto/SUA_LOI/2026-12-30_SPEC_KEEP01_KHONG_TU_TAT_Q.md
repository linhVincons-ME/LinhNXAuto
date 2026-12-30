# SPEC KEEP-01: Auto không tự tắt Q bang / Sư Môn (30/12/2026)

Trạng thái: agy viết trong bản sao `D:\DevV2\Auto_Free\wt_keep01`, chưa đưa vào bản đang chạy, chưa thử trong game.

Luật: chỉ được bỏ tick Q bang/Sư Môn khi (a) game báo hết lượt, (b) đủ vòng người dùng đặt, (c) chết thật, (d) việc chỉ người dùng làm được. Còn lại: đứng yên, thử lại, không giới hạn.

1. ChoThuLai(why, nowMs) cho mỗi module: tắt tự đánh, dừng đi, xoá hàng đợi, đóng hộp NPC, GAutoAdapter.QuenKet(), LogLoi("QB_THU_LAI"/"SM_THU_LAI", lý do + map + toạ độ). Chờ 60 s, 120 s, rồi 300 s mãi. Trạng thái QB_CHO_THU_LAI_<n>_<s>s / SM_CHO_THU_LAI_<n>_<s>s, không chứa KET_LO_TRINH, KET_CUNG, DUNG. Hết chờ thì xoá cờ kẹt/tries và làm lại. n về 0 khi nhận/trả được Q. GUI: n>=3 báo động 1 lần, không bỏ tick; đưa 2 tiền tố vào danh sách không tính đứng im/kẹt lặp (MainForm ~8380). Trong phó bản còn quái đánh mình thì đánh tiếp rồi thử ra lại.
2. mod_q_bang.lua đổi sang ChoThuLai: KET_CUNG, KET_LO_TRINH, KHONG_RA_DUOC_THANH_BANG, KHONG_VAO_DUOC_THANH_BANG, KHONG_RA_DUOC_PHO_BAN (các Stop ~5397, 5512-5520, 5591, 5613, 5626).
3. Lỗi một chữ chỉ cho chữ đó nghỉ 10 phút rồi làm chữ khác, có LogLoi: noGiver (phải hụt 3 lần liên tiếp cách >=2 s), DU_MON_MA_KHONG_TRA_DUOC, MUA_KHONG_TANG_TUI, KHONG_MO_DUOC_SHOP, THIEU_TUAN_LA_LENH, TUAN_LA_*, CAN_MUA_NPC, TIM_MUA_THUONG_HOI_LAM_TAY, TUI_DAY. Chỉ dừng hẳn khi mọi chữ được chọn đều hết lượt hoặc cần người dùng (TUI_DAY, CAN_MUA_NPC, TIM_MUA_THUONG_HOI_LAM_TAY, THIEU_TUAN_LA_LENH) và không chữ nào chỉ nghỉ/kẹt tạm.
4. st.stuck lưu giờ + số lần, thử lại sau 10 phút; TAT_CA_CHU_KET_HOAC_HET_LUOT chỉ khi chữ kẹt đã thử lại đủ 3 lần và chữ khác hết lượt; đang chờ thì trả QB_CHO_THU_LAI_*. Trần 30 phút áp dụng cả ngoài map khi máu quái giảm trong 30 s gần nhất hoặc memo đổi tiến độ. Sang ngày xoá out, outLyDo, stuck, rest. "không có nghiên cứu" xử lý như "không có xây dựng" (lý do NGHIEN_CUU_BANG_KHONG_CO).
5. PbSwitchReason: kiểm tra máu không giảm 4 s (d) phải chạy TRƯỚC c2; c2 không nhận được con của game thì bấm lại cách >=1500 ms; log 1 lần/đợt mục tiêu của game và vì sao không nhận.
6. Chết: HP<=0 liên tục >=3 s (KL3DAuto.Step và GUI ~MainForm.cs 6392) mới QB_DUNG_CHET; trước đó trả DEAD_CHO_XAC_NHAN. Sandy chốt 30/12: chết thì vẫn tắt, KHÔNG làm hồi sinh.
7. mod_su_mon.lua đổi sang ChoThuLai: KET_CUNG, KHONG_NHAN_DUOC, KHONG_THAY_DONG_Q, KHONG_THAY_DONG_TRA, TRA_Q_KHONG_XONG, KET_PHO_BAN, FB_KHONG_RA, FB_KHONG_VE_MAP_PHAI; KHONG_RO_MAP và KHONG_RO_MON_PHAI thử 5 lần mới dừng. HET_LUOT_NGAY: lần đầu thấy "60 lần" ghi nguyên văn, chờ 60 s, hỏi lại, thấy lần 2 mới dừng và ghi 60 ra file; chỉ nhận hộp thoại NPC giao Q hoặc tin hệ thống sau lần bấm nhận gần nhất. Đếm vòng khi Q vắng >=2 lần đọc cách >=1 s, đọc không lỗi. AbandonOrStop khi ô Hủy tắt: chỉ dừng với TIM_VAT_TAT_TU_MUA, TIM_VAT_THIEU_TIEN, NHIEM_VU_KHO và lý do cần đặt đồ/pet tay; còn lại chờ 300 s.
8. CanhKetDuong (kl3d_auto_main.lua ~345-390): SM_ không dừng, gọi ChoThuLai của Sư Môn. Mốc bị xoá sau 15 s không kẹt làm lặp mãi (sau QuenKet cần ~19 s mới kẹt lại): nâng 45 s và giữ daThu khi vẫn quanh chỗ cũ; module khác vẫn dừng như cũ.
9. Kẹt cổng (log nhà 28/12 05:51, map 30 (34,50) đứng ngay cổng không đổi map): trước khi thử lại lùi 5-8 ô rồi bước lại; không gọi đường game với đích (0,0) (gauto_adapter.lua ~2804).
10. Hộ tống Phát Triển 600009 scene 65 (29/12 12:32): điểm tuần tra (64,64) không tới được; điểm kẹt 2 lần thì bỏ sang điểm kế, tuần tra tiếp tới khi thấy NPC đích, không Stop.
11. TryExitFbPortal (mod_su_mon.lua ~1926) từng đứng im 31 phút: quá 60 s thì lùi 5-8 ô vào lại, quá 180 s thì ChoThuLai.
12. Hẹn đóng game khi xong ngày (MainForm.cs ~7481 đặt, ~6691 đóng): trước khi đóng kiểm tra lại, có module nào đang bật thì huỷ hẹn, ghi log.
13. Ghi log mỗi lần ô module được tick/bỏ tick: nhân vật, module, nguồn (người dùng hay Auto + lý do).
14. Thương nhân TN_DUNG_NHAN_PHIEU_THAT_BAI, TN_DUNG_CO_THE_HET_LUOT khi chưa đủ 8/8: thử lại 60/120/300 s, tối đa 5 lần mới dừng, ghi nguyên văn hộp thoại NPC.
15. DUNG_VP_HUT: chỉ thêm log toạ độ, ngựa, act, id vật phẩm.

## Test

Thêm test cho từng mục trên (có thử lại, lần 2 thành công thì n về 0; hết lượt/đủ vòng/chết 3 s vẫn dừng; HP=0 1 s không dừng; "60 lần" 1 lần không dừng và không ghi file; đọc lỗi 1 nhịp không cộng vòng; qua ngày chạy lại). Sửa `t_logic02.lua` M3 cho SM_. Bộ test: `python -I tests\run_tests.py`.

Giữ nguyên phần TT-02 trong mod_su_mon.lua: gửi lựa chọn qua Core, log "Core EventSend hoạt động", hộp thoại đóng không tính là thành công.
