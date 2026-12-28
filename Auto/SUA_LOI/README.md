# SUA_LOI – Lưu trữ đặc tả, review và phân tích sửa lỗi

## Mục đích

Mọi file đặc tả, review và phân tích sửa lỗi mà Claude viết cho agy đều lưu ở thư mục này.
Gom một chỗ để sau này xem lại và phân tích các đợt chỉnh sửa: lỗi gì, ai đề xuất, agy sửa ra sao, review lần mấy.
Không để file sửa lỗi ở thư mục gốc `Auto/`.

## Quy tắc đặt tên

`yyyy-MM-dd_LOAI_TEN.md`

- `yyyy-MM-dd`: ngày viết file (giờ máy).
- `LOAI`:
  - `SPEC`: đặc tả để agy code.
  - `REVIEW`: kết quả review code agy đã làm.
  - `PHANTICH`: phân tích lỗi (log, nguyên nhân) trước khi ra đặc tả.
- `TEN`: tên ngắn, viết HOA, không dấu, nối bằng `_`.

Mỗi file phải ghi rõ mục changelog liên quan trong `THAY_DOI_VA_SUA_LOI.md` (ví dụ `44y`).
Khi thêm file mới, thêm 1 dòng vào bảng mục lục bên dưới.

## Mục lục

| File | Loại | Mục changelog | Mô tả |
|---|---|---|---|
| [2026-12-10_REVIEW_CHO_AGY.md](2026-12-10_REVIEW_CHO_AGY.md) | REVIEW | 44a–44g (L1–L7) | Rà soát code bản trên máy E:, các mục 42j → 43z |
| [2026-12-11_REVIEW_LAN2_CHO_AGY.md](2026-12-11_REVIEW_LAN2_CHO_AGY.md) | REVIEW | 44a–44g | Review lần 2 các thay đổi agy làm theo REVIEW_CHO_AGY |
| [2026-12-11_SPEC_POPUP_HUONG_NAO.md](2026-12-11_SPEC_POPUP_HUONG_NAO.md) | SPEC | 44l | Nút "Hướng nào?" mở pop-up ghi rõ lộ trình chi tiết |
| [2026-12-11_SPEC_TN_MO_SHOP_THANH_BAN.md](2026-12-11_SPEC_TN_MO_SHOP_THANH_BAN.md) | SPEC | 44m (TN-20) | Thương nhân tới thành bạn 279 không mở được shop |
| [2026-12-11_SPEC_KET_CUNG_CUNG_MAP.md](2026-12-11_SPEC_KET_CUNG_CUNG_MAP.md) | SPEC | 44x (MV-02) | Hà Nhi "đi đi lại" mãi ở Võ Đương, chống kẹt cứng cùng map |
| [2026-12-11_SPEC_RESET_BO_NHO_TAM.md](2026-12-11_SPEC_RESET_BO_NHO_TAM.md) | SPEC | 44y (MEM-01) | Dọn bộ nhớ tạm khi Bắt đầu/Dừng + chống "đứng cạnh NPC vẫn chạy đi chạy về" |
| [2026-12-11_SPEC_AN_GAME_Q_BANG.md](2026-12-11_SPEC_AN_GAME_Q_BANG.md) | SPEC | 44z (HIDE-01 / QB-05) | Q bang chậm/treo khi ẩn game + Ngũ Thần Động không tìm đệ tử |
| [2026-12-11_REVIEW_LAN3_CHO_AGY.md](2026-12-11_REVIEW_LAN3_CHO_AGY.md) | REVIEW | 44x, 44y, 44z | Review lần 3 các mục 44x/44y/44z |
| [2026-12-11_SPEC_MAP12_TOA_DO_DONG_BANG.md](2026-12-11_SPEC_MAP12_TOA_DO_DONG_BANG.md) | SPEC | 45a (MV-03, agy đặt) | Bản đồ môn phái: toạ độ Auto lệch tỉ lệ X/Y, đứng cạnh NPC dịch chuyển mà không bấm được |
| [2026-12-11_REVIEW_LAN4_45A.md](2026-12-11_REVIEW_LAN4_45A.md) | REVIEW | 45a (MV-03) | Review 45a: vị trí Core, nói chuyện NPC dịch trạm khi kẹt, VE_GATE trước khi dừng |
| [2026-12-11_SPEC_BUFF_NGA_MY_KHONG_HOI.md](2026-12-11_SPEC_BUFF_NGA_MY_KHONG_HOI.md) | SPEC | 45b (NM-03) | Tiểu Linh Nga My không buff máu: chế độ Tự động không có chiêu dùng được, Xung Hư Dưỡng Khí không bấm được; loại Hồi Thiên Thuật; log danh sách chiêu |
| [2026-12-12_SPEC_TN_MO_LAI_SHOP_KHI_DOI_NOI_DUNG.md](2026-12-12_SPEC_TN_MO_LAI_SHOP_KHI_DOI_NOI_DUNG.md) | SPEC | 45c (TN-22) | Thương nhân: game báo nội dung thay đổi thì nói chuyện lại NPC, mở lại cửa hàng rồi mua tiếp (theo iAuto method_474) |
| [2026-12-12_SPEC_KK02_KET_THU_THAP_VA_BI_DANH_TREN_NGUA.md](2026-12-12_SPEC_KK02_KET_THU_THAP_VA_BI_DANH_TREN_NGUA.md) | SPEC | 45d (KK-02) | Đào khoáng: kẹt trạng thái thu thập (act=8) quá 20 s và bị đánh trên ngựa không đi được, thêm bước ngắt và tự vệ |
| [2026-12-12_SPEC_QB06_CHO_SAU_KHI_HUY_Q.md](2026-12-12_SPEC_QB06_CHO_SAU_KHI_HUY_Q.md) | SPEC | 45e (QB-06) | Q bang: hủy Q xong game ẩn dòng nhận Q vài phút, Auto tưởng hết lượt và dừng HET_LUOT; chờ rồi nhận lại, chống hủy lặp, lý do dừng Xây Dựng |
| [2026-12-12_SPEC_QB09_BAM_NHAM_TIN_TUC_BANG.md](2026-12-12_SPEC_QB09_BAM_NHAM_TIN_TUC_BANG.md) | SPEC | 45f (QB-09) | Q bang bấm mù dòng chức năng bang ở NPC giao Q => game tự mở "Tin tức tỉ mỉ Bang Hội"; chỉ bấm dòng Q, chặn script 805xxx và chữ `#{` |
| [2026-12-12_PHANTICH_DON_CODE_THUA.md](2026-12-12_PHANTICH_DON_CODE_THUA.md) | PHANTICH | 45g (CLEAN-01, đề xuất) | Danh sách hàm thừa, code/log chẩn đoán, file cũ; chờ Sandy duyệt trước khi giao agy |
| [2026-12-12_SPEC_CLEAN01_DON_CODE_THUA.md](2026-12-12_SPEC_CLEAN01_DON_CODE_THUA.md) | SPEC | 45g (CLEAN-01) | Xoá 15 hàm/biến thừa, gỡ bộ chẩn đoán khỏi nút Hồi phục, xoá DiagQuestApi, comment log chẩn đoán C1/C4 |
| [2026-12-13_SPEC_QB10_HE_SO_PHO_BAN_KHOANG_TRUONG.md](2026-12-13_SPEC_QB10_HE_SO_PHO_BAN_KHOANG_TRUONG.md) | SPEC | 45h (QB-10) | Phó bản Khoáng trường (Q Công Trình giết cướp): đoán hệ số toạ độ 1.66 thay vì 5 rồi khoá, nhân vật đứng đúng điểm vẫn tưởng chưa tới nên chạy qua lại không đánh; đoán hệ số theo toạ độ Core, thêm tên map, mở khoá học lại khi kẹt |
| [2026-12-13_SPEC_QB11_BAM_NHAM_NPC_KHI_DANH_QUAI.md](2026-12-13_SPEC_QB11_BAM_NHAM_NPC_KHI_DANH_QUAI.md) | SPEC | 45i (QB-11) | Q bang đánh quái bấm nhầm NPC thân thiện (Lương A Bà, Thạch Lâm): lọc theo tên quái trong Q + tự loại NPC bấm nhầm |
| [2026-12-13_SPEC_TN23_DO_MUA_THEM_BAN_KEM.md](2026-12-13_SPEC_TN23_DO_MUA_THEM_BAN_KEM.md) | SPEC | 45j (TN-23) | Thương nhân: ngưỡng tiền lẻ tính theo shop (không viết cứng 9450/4900), đánh dấu đồ mua thêm và bán kèm khi hàng chính đạt x3 (kể cả lỗ), trả phiếu khi đầy trước/sau khi bán có xác nhận 5 lần |
| [2026-12-13_REVIEW_TN23.md](2026-12-13_REVIEW_TN23.md) | REVIEW | 45j (TN-23) | Check test TN-23: cú pháp trên Lua 5.0.1 của game, mock harness 47/47 ca (ngưỡng theo shop, tiền lẻ, đánh dấu và bán kèm đồ mua thêm, trả/nhận phiếu có xác nhận), build |
| [2026-12-13_SPEC_QB12_TANG_TOC_DANH_PHO_BAN.md](2026-12-13_SPEC_QB12_TANG_TOC_DANH_PHO_BAN.md) | SPEC | 45l (QB-12) | Q bang phó bản: đổi mục tiêu ngay khi quái chết thay vì 2 s, lọc tên quái, nhặt đồ không chặn đánh, Công Trình đứng chờ quái |
| [2026-12-13_SPEC_XP01_XA_PHU_THEO_IAUTO.md](2026-12-13_SPEC_XP01_XA_PHU_THEO_IAUTO.md) | SPEC | 45k (XP-01) | Xa phu chưa từng chạy: bỏ bước học, chọn dòng bằng đúng tên Nam Hải/Nam Chiêu/Trường Bạch Sơn theo iAuto, không bao giờ bấm Lâu Lan |
| [2026-12-13_SPEC_PHU01_DINH_VI_PHU_DOC_TU_VAT_PHAM.md](2026-12-13_SPEC_PHU01_DINH_VI_PHU_DOC_TU_VAT_PHAM.md) | SPEC | 45m (PHU-01) | Ô "Dùng phù" là ô chết; Core đọc map/X/Y/số lần từ extra của Định Vị Phù như iAuto; dùng cho Q bang + Tàng Bảo Đồ |
| [2026-12-14_SPEC_QB13_MUA_DO_Q_DUNG_THANH.md](2026-12-14_SPEC_QB13_MUA_DO_Q_DUNG_THANH.md) | SPEC | 45n (QB-13) | Q bang "Tìm/mua" không INFOAIM luôn vào Tiền Trang Lạc Dương: đọc thêm mô tả Q, tìm điểm mua theo thành/NPC, sửa Khuếch Trương thiếu `not aim`, dừng khi Tiền Trang không có món |
| [2026-12-14_PHANTICH_IAUTO_Q123_TO_CHAU.md](2026-12-14_PHANTICH_IAUTO_Q123_TO_CHAU.md) | PHANTICH | (chưa) | iAuto nhận/trả Q1, Q2, Q3 Tô Châu: NPC, script 50100/50101/50102, chuỗi trả → nhận → vào phó bản; so với mod_q12_to_chau.lua |
| [2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md](2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md) | SPEC | 45s (Q12-02) | Q1/Q2/Q3 Tô Châu bản private: chỉ tự nhận/tự trả Q (2 ô tích), kiểm tra trạng thái sổ Q trước và sau, không vào phó bản/đánh/kéo Q |
| [2026-12-15_REVIEW_REA_SERVER_TLBB_VA_V100077.md](2026-12-15_REVIEW_REA_SERVER_TLBB_VA_V100077.md) | REVIEW | (đề xuất PROC-01, Q12-03, BTD-2a, QB-14, RVA-01, REA-02) | Đối chiếu REA server TLBB gốc với log game KL: script ID khớp; Q Tô Châu đúng là 050100–102 (không phải Tân Tam Hoàn); BTD 30000000/40004000 bị đảo; review RVA v100077 và code agy chưa commit sáng 15/12 |
| [2026-12-15_SPEC_PROC01_GOP_CHANGELOG_VA_PHAN_TICH_SUA_15_12.md](2026-12-15_SPEC_PROC01_GOP_CHANGELOG_VA_PHAN_TICH_SUA_15_12.md) | SPEC | 45o (PROC-01, RVA-01) | Phân tích từng chỗ agy sửa sáng 15/12 (commit 80bbd69); gộp changelog "21" vào 45o, RVA gợi ý trong GlobalSlot, build lại Core, không commit ini |
| [2026-12-15_SPEC_Q12_03_TO_CHAU_ID_SERVER_SO_VONG.md](2026-12-15_SPEC_Q12_03_TO_CHAU_ID_SERVER_SO_VONG.md) | SPEC | 45p (Q12-03) | Q Tô Châu theo ID server 50100–50102, Q2 Hoa Kiếm Vũ, chỉ giữ 1 Q, sửa hết lượt sai khi đang giữ Q khác, ô số vòng mặc định 5 |
| [2026-12-15_SPEC_BTD03_Q_TRUNG_HUNG_NGO_GIOI_TO_CHAU.md](2026-12-15_SPEC_BTD03_Q_TRUNG_HUNG_NGO_GIOI_TO_CHAU.md) | SPEC | 45q (BTD-3) | Q Trừng hung đả đồ ở Ngô Giới Tô Châu (229020): nhận, đọc điểm từ biến Q, dùng Trừng ác lệnh, giết, nhặt Bảo tàng đồ, trả; mở bản đồ đọc toạ độ qua Core |
| [2026-12-15_SPEC_QB14_LOC_DONG_Q_BANG_THEO_SCRIPT_ID.md](2026-12-15_SPEC_QB14_LOC_DONG_Q_BANG_THEO_SCRIPT_ID.md) | SPEC | 45r (QB-14) | Q bang chỉ nhận dòng 600xxx đúng nhánh, chặn 600045–600049, phân loại Q con theo script id |
| [2026-12-15_PHANTICH_BAOMAT_SERVER_TAI_NGUYEN_VA_1HIT.md](2026-12-15_PHANTICH_BAOMAT_SERVER_TAI_NGUYEN_VA_1HIT.md) | PHANTICH | (không, server) | Bảo mật server TLBB gốc (phòng thủ): hook DLL/buff dame không 1-hit được vì server tính sát thương; 4 đường vòng phải khoá; lỗi tài nguyên mới (830001 nhuộm free, cộng trước trừ sau, 229022 tin needPoint client) + checklist vá trước khi thương mại hóa |
| [2026-12-15_SPEC_UI01_GON_TAB_NHIEM_VU.md](2026-12-15_SPEC_UI01_GON_TAB_NHIEM_VU.md) | SPEC | 45t (UI-01) | Tab Nhiệm vụ: ẩn Trừng Ác (gộp vào Tàng Bảo Đồ), ẩn Xây Dựng (nằm trong Q bang), Lv28-40 thành "Q Tân Thủ" khoá màu vàng, bỏ chữ demo ở Tàng Bảo Đồ và Q Bang hội |
| [2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md](2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md) | SPEC | 45u (QB-15), 45v (TN-24) | Q Binh, hộ tống, khoá quái theo Q, Q Trường, Q mua đồ; Thương nhân chờ gạo/chờ giá, bán hết rồi mới trả phiếu |
| [2026-12-15_SPEC_QB15_TN24_BO_SUNG.md](2026-12-15_SPEC_QB15_TN24_BO_SUNG.md) | SPEC | 45u (QB-15), 45v (TN-24) | Bổ sung cho spec trên theo log 15/12 (Q Trường: đệ tử chưa chạy) và script server gốc |
| [2026-12-15_PHANTICH_IAUTO_TN_QBANG_SO_SANH.md](2026-12-15_PHANTICH_IAUTO_TN_QBANG_SO_SANH.md) | PHANTICH | 45u, 45v | So sánh iAuto với bản mình: Thương nhân, Q bang, đánh quái, người bán ghi trong Q |
| [2026-12-15_SPEC_QB16_Q_BANG_TU_DONG.md](2026-12-15_SPEC_QB16_Q_BANG_TU_DONG.md) | SPEC | 45w (QB-16) | Q bang tự đóng: Q đòi nợ bị coi là mua đồ, tích lại bị tắt ngay, báo hết lượt sai, sót quái phó bản, kẹt 15 phút |
| [2026-12-15_SPEC_BTD04_TU_NGAT.md](2026-12-15_SPEC_BTD04_TU_NGAT.md) | SPEC | 45x (BTD-4) | Tàng Bảo Đồ tự ngắt: báo hết tiền sai khi chuyển map, tìm quái tới 20 phút, huỷ Q rồi nhận lại |
| [2026-12-16_PHANTICH_DANH_SACH_Q_BANG_THEO_LOAI.md](2026-12-16_PHANTICH_DANH_SACH_Q_BANG_THEO_LOAI.md) | PHANTICH | Sandy đã chốt, xem QB-17 | Danh sách đầy đủ Q bang theo 8 chữ; Q "Tìm món" cần hái / đào / trồng / nấu đang bị đưa đi mua nên Auto tự dừng |
| [2026-12-16_SPEC_QB17_Q_NGUYEN_LIEU.md](2026-12-16_SPEC_QB17_Q_NGUYEN_LIEU.md) | SPEC | 45y (QB-17) | Q bang nguyên liệu: giữ Q khi thiếu món rồi làm chữ khác, tuỳ chọn tự hái / đào, thử đáp án Q câu thơ tới khi đúng |
| [2026-12-17_REVIEW_THOI_TRANG_3D_VA_QB18.md](2026-12-17_REVIEW_THOI_TRANG_3D_VA_QB18.md) | REVIEW | 46b | Review phần sửa 17/12: Thời trang 3D (RVA ghi cứng, chụp hàng loạt chạy song song) + 45z hộ tống vẫn dừng (tên NPC dính chữ, lọc pet không chạy) |
| [2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md](2026-12-18_PHANTICH_IAUTO_MENU_VA_TAB.md) | PHANTICH | — | Toàn bộ 7 menu, 7 tab, 3 tab dưới của iAuto |
| [2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md](2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md) | PHANTICH | — | So sánh 12 nhóm iAuto / KiemLongAuto, đề xuất làm / để sau / không làm |
| [2026-12-18_SPEC_SAFE01_BAO_DONG_VA_DUNG_IM.md](2026-12-18_SPEC_SAFE01_BAO_DONG_VA_DUNG_IM.md) | SPEC | 46c (tạm) | Báo động mất kết nối / tử vong / đứng im N phút, hành động khi đứng im |
| [2026-12-18_SPEC_SAFE02_TIEP_TUC_AUTO_SAU_KHI_DANG_NHAP_LAI.md](2026-12-18_SPEC_SAFE02_TIEP_TUC_AUTO_SAU_KHI_DANG_NHAP_LAI.md) | SPEC | 46d (tạm) | Tự chạy tiếp auto sau khi G-Login đăng nhập lại do rớt (Sandy đã duyệt 18/12, ô mặc định tắt) |
| [2026-12-18_SPEC_SAFE05_CAT_THUONG_KHO_KHI_DAY.md](2026-12-18_SPEC_SAFE05_CAT_THUONG_KHO_KHI_DAY.md) | SPEC | 46e (tạm) | Cất đồ vào thương khố khi đầy túi: dò trước, code sau |
| [2026-12-18_REVIEW_SAFE01_02_05.md](2026-12-18_REVIEW_SAFE01_02_05.md) | REVIEW | 46c, 46d, 46e | Review của Claude cho SAFE-01, SAFE-02, SAFE-05 bước 1 |
| [2026-12-18_REVIEW_LAN2_SAFE01_02_05.md](2026-12-18_REVIEW_LAN2_SAFE01_02_05.md) | REVIEW | 46f | Review lần 2 (luac 5.0.3): 5 lỗi R1–R5 giao agy sửa |
| [2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md](2026-12-18_SPEC_FIGHT01_UU_TIEN_BO_QUA_QUAI_VA_GO01_MENU_GO.md) | SPEC | 46g, 46h | Danh sách quái Ưu tiên / Bỏ qua khi Đánh quái; menu Go tự khai điểm đến |
| [2026-12-18_REVIEW_LAN3_46F_46G_46H.md](2026-12-18_REVIEW_LAN3_46F_46G_46H.md) | REVIEW | 46i | Review lần 3: 46f đạt, 46h đạt qua đọc code; FIGHT-01 có 2 lỗi G1 (có thể nhắm pet) và G2 (Ưu tiên không theo thứ tự) giao agy sửa ở 46i, đã kiểm bằng giả lập |
| [2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md](2026-12-18_SPEC_MENU01_CHUOT_PHAI_DANH_SACH_NHAN_VAT.md) | SPEC | 46k (MENU-01) | Menu chuột phải trên danh sách nhân vật: hiện/ẩn game, đưa ra giữa, lên/xuống ngựa, xuất/thu pet, mời đội, thoát + đăng nhập lại (Sandy duyệt 18/12 16:14) |
| [2026-12-18_REVIEW_MENU01.md](2026-12-18_REVIEW_MENU01.md) | REVIEW | 46k (MENU-01) | Review menu chuột phải: tên hàm thật, biên dịch Lua, giả lập 6 ca MenuMount, build 0 lỗi, hàm đồng ý mời đội Player:AgreeJoinTeam |
| [2026-12-18_REVIEW_46L_MOI_DOI.md](2026-12-18_REVIEW_46L_MOI_DOI.md) | REVIEW | 46l (TEAM) | Mời đội lỗi "không có InviteTeam": hàm thật là Friend:InviteTeam(tên) / Target:SendTeamRequest (dò bằng Ghidra trên exe hiện tại), sửa menu chuột phải, nút Mời đội, tự mời acc cùng máy |
| [2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md](2026-12-18_REVIEW_46M_TU_DONG_Y_DOI.md) | REVIEW | 46m (TEAM) | Tự đồng ý lời mời đội từ acc trong Auto: Player:AgreeJoinTeam(số thứ tự lời mời), tên người mời từ DataPool:GetInviteTeamMemberInfo(i, 0); ô mới mặc định bật |
| [2026-12-18_PHANTICH_KINH_MACH_NGHICH_HANH.md](2026-12-18_PHANTICH_KINH_MACH_NGHICH_HANH.md) | PHANTICH | KMNH | Ô Kinh Mạch Nghịch Hành = kỹ năng Tinh Túc 447 (đổi máu lấy khí, cần Thủy Độn); đề xuất ô tự dùng theo ngưỡng khí/máu, chờ Sandy duyệt |
| [2026-12-18_SPEC_46N_Q3_TU_RA_MAP.md](2026-12-18_SPEC_46N_Q3_TU_RA_MAP.md) | SPEC | 46n (Q12) | Q3 Tô Châu: Q xong trong phó bản (scene 80) thì nhặt bọc (≤20 s) rồi chạy vào cổng ra (10,21) về Tô Châu, trả/nhận Q tiếp; kẹt 3 lần / 2 phút thì dừng |
| [2026-12-18_SPEC_46O_KINH_MACH_NGHICH_HANH.md](2026-12-18_SPEC_46O_KINH_MACH_NGHICH_HANH.md) | SPEC | 46o (KMNH) | Mục tick menu Thiết lập "Kinh Mạch Nghịch Hành (Tinh Túc)": dùng 447 khi khí < 70% và máu > 70%, chỉ có tác dụng với Tinh Túc đang Thủy Độn, không bao giờ bấm 446 |
| [2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md](2026-12-19_SPEC_SM02_Q_SU_MON_BAN_CHINH_THUC.md) | SPEC | 46p (SM-02) | Q Sư Môn bản chính thức đối chiếu iAuto + script server gốc (9 loại Q, bảng SECT 9 phái, hủy/chờ 15 phút, Core EventRequest/MissionAbandon/ShopBuy, 4 ô GUI mới) |
| [2026-12-19_SPEC_GHOST01_HIEN_THANH_QUAI_TU_DOI_CANH.md](2026-12-19_SPEC_GHOST01_HIEN_THANH_QUAI_TU_DOI_CANH.md) | SPEC | 46w (GHOST-01) | Nhân vật hiện thành quái (lỗi game, MySelf mang tên/level quái): không đổi hồ sơ khi cùng PID không qua màn chọn NV, tạm dừng module + buff Nga My, tự qua cổng sang map kề, đọc lại map 2 lần rồi đào tiếp; quá 3 phút báo động; Core KL3D_SelfIds chẩn đoán |
| [2026-12-19_SPEC_Q3_46X_DUYET_RA_PHO_BAN_SAU_BOSS.md](2026-12-19_SPEC_Q3_46X_DUYET_RA_PHO_BAN_SAU_BOSS.md) | SPEC | 46x (Q12) | Q3 Tô Châu: bước 12 GUI hết bấm DoConfirm mù trong phó bản; chỉ duyệt ra khi Q3 xong + nhặt bọc (3–20 s) hoặc đội viên đã ra trước (IsTeamMemberInScene), ngược lại đóng khung MessageBox và log lý do |
| [2026-12-20_SPEC_SM03_46Y_Q_SU_MON_PHAI_KHAC.md](2026-12-20_SPEC_SM03_46Y_Q_SU_MON_PHAI_KHAC.md) | SPEC | 46y (SM-03) | Q Sư Môn ở phái khác (Mộ Dung 199): loại 4 theo _INFOAIM thay vì phó bản phái mình, loại 6 dò tên map mọi scene, đổi id scene server→client (284→199), _INFOAIM có khoảng trắng, tuần tra không dùng vùng phái mình |
| [2026-12-20_SPEC_KC01_TC01_KY_CUOC_TUC_CAU.md](2026-12-20_SPEC_KC01_TC01_KY_CUOC_TUC_CAU.md) | SPEC | 46z (KC-01/TC-01) | Kỳ Cuộc bản chính thức + Q Túc Cầu mới theo iAuto: đánh + rảnh 20 s đi ±40 ô, Kỳ Cuộc boss chết 20 s tới Tế Thánh, Túc Cầu Vu Thiên Thiên TC (187,147) "Hoành Tảo Mẫu Đơn Uyển", về (37,31); ô GUI Túc Cầu, bỏ "(demo)" Kỳ Cuộc |
| [2026-12-20_SPEC_47A_Y_CHANG_IAUTO_KC_TC_ATAB.md](2026-12-20_SPEC_47A_Y_CHANG_IAUTO_KC_TC_ATAB.md) | SPEC | 47a | Kỳ Cuộc / Túc Cầu / Ác Tặc / Ác Bá y chang iAuto: phân tích từng bước iAuto (script/opt, toạ độ, [MAP], thời gian chờ), bảng so sánh với Auto, câu hỏi cho Sandy |
| [2026-12-20_PHANTICH_SM04_RA_SOAT_Q_SU_MON.md](2026-12-20_PHANTICH_SM04_RA_SOAT_Q_SU_MON.md) | PHANTICH | SM-04 | Rà soát Q Sư Môn so với iAuto/GAuto/log thật: số map trong sổ Q là số server (GAuto MapIDforLUA), Huyền Vũ Đảo = 39 không phải 112, loại 3 theo memo, loại 2 kiểm món, loại 4 dòng 8898; câu hỏi cho Sandy |
| [2026-12-20_SPEC_47B_TAB_NHIEM_VU_VA_AC_BA_PHAI.md](2026-12-20_SPEC_47B_TAB_NHIEM_VU_VA_AC_BA_PHAI.md) | SPEC | 47b | Sắp xếp tab Nhiệm vụ (trắng → demo → vàng), Bắt thú/Cầu Phúc vàng, SM mặc định 60 vòng, ô chọn phái Ác Bá, boss Kỳ Cuộc Viễn Cổ Kỳ Hồn |
| [2026-12-20_SPEC_SM05_SUA_A_B_C_Q_SU_MON.md](2026-12-20_SPEC_SM05_SUA_A_B_C_Q_SU_MON.md) | SPEC | 47c (SM-05) | Sư Môn: số map server→client (74 map GAuto, Huyền Vũ Đảo 39), loại 3 theo phái trong chữ Q (Thời Quang Cơ = món Tiêu Dao 40003026), loại 2 nhặt món trước khi đưa (ItemNV Mộ Dung/Đường Môn 803-835) |
| [2026-12-20_SPEC_SM06_SUA_D_I_Q_SU_MON.md](2026-12-20_SPEC_SM06_SUA_D_I_Q_SU_MON.md) | SPEC | 47d (SM-06) | Sư Môn D–I: phó bản dòng 8898/888 + tên NPC, Q khó nhờ trợ giúp như iAuto, lưu số vòng theo nhân vật ra file, SM_TT_ miễn kiểm đứng yên |
| [2026-12-20_REVIEW_TONG_46X_47B.md](2026-12-20_REVIEW_TONG_46X_47B.md) | REVIEW | 46x-2..47d | Rà tổng thay đổi chưa commit: 3 lỗi chắc chắn (cổng Q3 chặn nhầm, ATAB không chen giờ, ATAB chờ giờ bị báo đứng im), 4 nên sửa, danh sách chờ test |
| [2026-12-20_SPEC_47F_SM_PHO_BAN_CHIET_MAI_PHONG.md](2026-12-20_SPEC_47F_SM_PHO_BAN_CHIET_MAI_PHONG.md) | SPEC | 47f | Sư Môn phó bản phái khác (Chiết Mai Phong): bấm 2 cấp như iAuto, chờ vào 30 s, đánh trong phó bản, hủy Q phó bản để ra |
| [2026-12-20_SPEC_47G_SM_DUA_DO_VA_CHO_15_PHUT.md](2026-12-20_SPEC_47G_SM_DUA_DO_VA_CHO_15_PHUT.md) | SPEC | 47g | Sư Môn loại 2 bấm dòng qua hộp thoại như iAuto (không gửi nhầm NPC), log sau 1 s; chờ 15 phút vẫn đi về NPC liên tục |
| [2026-12-21_REVIEW_RA_SOAT_CODE_21_12.md](2026-12-21_REVIEW_RA_SOAT_CODE_21_12.md) | REVIEW | GĐ1-3, SM-11 | Rà code chưa commit 21/12: Chế Dược không bao giờ chạy, theo Key không thấy người chơi (FindNpc chỉ NPC), tự thoát game kill sớm, đổi pet có thể mất pet; vi phạm DLL-first, thiếu changelog, PhanTich/ sai chỗ; .ini mất 3 nhân vật |
| [2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md](2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md) | SPEC | FIX-21a/b/c | Core tìm người chơi + lò chế; Chế Dược thành module có list như Trồng trọt (289 công thức, tự đi tới lò luyện đan); sửa A3-A5, B1-B6, C1/C2/C7/C9 của review 21/12 |
| [2026-12-25_SPEC_FIX22_8_LOI_LOG_22_24_12.md](2026-12-25_SPEC_FIX22_8_LOI_LOG_22_24_12.md) | SPEC | FIX-22 | 8 lỗi tái diễn log 22–24/12: ra Thành Bang, 15 phút Kỹ Thuật, TT_DUNG/TN_DUNG, BTĐ 229020, xuống ngựa, dịch trạm, hộ tống KT |
| [2026-12-25_REVIEW_FIX22.md](2026-12-25_REVIEW_FIX22.md) | REVIEW | FIX-22 | Review + kết quả giả lập 8 lỗi log 22–24/12; chưa thử trong game |
| [2026-12-25_SPEC_FIX23_Q123_BO_TICH_KHI_DU_VONG.md](2026-12-25_SPEC_FIX23_Q123_BO_TICH_KHI_DU_VONG.md) | SPEC | FIX-23 | Q1/Q2/Q3 Tô Châu: bỏ tích từng ô khi trả đủ số vòng, đếm lúc trả, không nhận nhầm Q |
| [2026-12-25_SPEC_SM13_DOT_DUOC_MINH_GIAO.md](2026-12-25_SPEC_SM13_DOT_DUOC_MINH_GIAO.md) | SPEC | SM-13 | Q đốt đuốc Minh Giáo: kẹt ở Nhuệ kim kỳ (50,148) do bản trước SM-11 đòi cách ≤ 3 ô; đề xuất đứng yên trong vùng thì dùng món luôn. Đã sửa, chưa thử trong game |
| [2026-12-26_PHANTICH_PHO_BAN_KY_CUOC_AC_TAC_AC_BA.md](2026-12-26_PHANTICH_PHO_BAN_KY_CUOC_AC_TAC_AC_BA.md) | PHANTICH | 46z, 47a, 47b, 47e | Rà quy trình Kỳ Cuộc, Ác Tặc, Ác Bá so với iAuto/GAuto/TLBB: 22 vấn đề (số map động, hệ số toạ độ, thiếu điều kiện dừng, tổ đội); 17 câu hỏi đã trả lời bằng iAuto; chưa sửa code |
| [2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md](2026-12-26_SPEC_PB01_PHO_BAN_THEO_IAUTO.md) | SPEC | PB-01 | Kỳ Cuộc, Ác Tặc, Ác Bá theo đúng iAuto: bỏ giờ, chọn map Ác Tặc, đủ 15 phái Ác Bá, dừng khi NPC từ chối, boss, theo đội trưởng; đã code A–C, chưa thử trong game |
| [2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md](2026-12-26_SPEC_LOG01_GOM_LOG_LOI.md) | SPEC | LOG-01 | Gom log lỗi nhiều máy: thư mục LOG_LOI, file lỗi riêng, lý do game văng, nút đóng gói zip, script gom; Sandy đã chốt, đã check chéo (bản 2) |
| [2026-12-26_SPEC_GHOST02_THU_GHOST_MENU.md](2026-12-26_SPEC_GHOST02_THU_GHOST_MENU.md) | SPEC | GHOST-02 | Mục "Thử GHOST" ở menu chuột phải: giả lập tên quái GHOST_TEST qua đúng đường GHOST-01, đổi cảnh rồi 20 s sau giả lập hết lỗi; không đếm lần/ngày, không báo động |
| [2026-12-26_PHANTICH_TINH_NANG_THIEU_SO_IAUTO_GAUTO.md](2026-12-26_PHANTICH_TINH_NANG_THIEU_SO_IAUTO_GAUTO.md) | PHANTICH | — | Rà lại iAuto, GAuto so với LinhNXAuto (tiện ích, vật phẩm): 5 nguy cơ mất đồ, tính năng còn thiếu, 5 đợt đề xuất; đã kiểm tra chéo với agy, chờ Sandy duyệt |
| [2026-12-27_SPEC_Q3_01_TU_RA_PHO_BAN.md](2026-12-27_SPEC_Q3_01_TU_RA_PHO_BAN.md) | SPEC | Q3-01 | Q3 Tô Châu: giết Sơn Trại Đại Vương, nhặt đồ rồi tự ra cổng; bảng rời phụ bản hiện lúc khác thì Huỷ |
| [2026-12-27_SPEC_FIX27_LOI_TRONG_NGAY.md](2026-12-27_SPEC_FIX27_LOI_TRONG_NGAY.md) | SPEC | 47j | Lỗi ngày 27/12: Thương nhân đếm thiếu lượt, tự đăng nhập khi đang cập nhật, báo động nhầm, log mua hụt và Trừng ác lệnh |
| [2026-12-27_SPEC_QB19_KHOA_HE_SO_TOA_DO.md](2026-12-27_SPEC_QB19_KHOA_HE_SO_TOA_DO.md) | SPEC | 47k | Phó bản Q bang: kẹt đường không còn làm đổi sai hệ số toạ độ (đối chiếu Core), bỏ sớm điểm tuần tra bị đẩy khỏi cửa |
| [2026-12-27_PHANTICH_KEY_VA_RA_SOAT_TINH_NANG.md](2026-12-27_PHANTICH_KEY_VA_RA_SOAT_TINH_NANG.md) | PHANTICH | KEY-01 | Đánh theo Key so với iAuto/GAuto; rà toàn bộ tính năng: 16 điểm mới (N1-N16), nhiều hàm gọi sai đối tượng nên không chạy; chưa thử trong game |
| [2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md](2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md) | SPEC | KEY-01 | Key = đội trưởng tổ đội: Core đọc mục tiêu đội trưởng, chọn cùng mục tiêu, tắt AutoHit; Sandy đã duyệt, agy viết trên bản sao .ai/key01 |
| [2026-12-27_SPEC_KT01_KIEM_THU_TOAN_BO.md](2026-12-27_SPEC_KT01_KIEM_THU_TOAN_BO.md) | SPEC | KT-01 | Đặc tả kiểm thử toàn bộ Auto (Core, Gui, Bridge, Lua), lấy iAuto và GAuto làm chuẩn; cách chạy `Run_Test.bat` |
| [2026-12-27_SPEC_KT01_DANH_SACH_TESTCASE.md](2026-12-27_SPEC_KT01_DANH_SACH_TESTCASE.md) | SPEC | KT-01 | Danh sách từng testcase kèm kết quả lần chạy gần nhất (tự sinh) |
| [2026-12-27_REVIEW_KT01_TOAN_BO_AUTO.md](2026-12-27_REVIEW_KT01_TOAN_BO_AUTO.md) | REVIEW | KT-01 | Review toàn bộ mã: 14 lỗi R1-R13, kết quả test trước và sau khi dọn, độ phủ, thứ tự sửa |
| [2026-12-27_SPEC_CLEAN02_BO_CODE_THUA.md](2026-12-27_SPEC_CLEAN02_BO_CODE_THUA.md) | SPEC | CLEAN-02 | Bỏ hàm và biến không còn dùng trong Lua, Gui, Core; không đổi hành vi |
| [2026-12-28_SPEC_ITEM01_CHAN_MAT_DO.md](2026-12-28_SPEC_ITEM01_CHAN_MAT_DO.md) | SPEC | ITEM-01 | Chặn 4 lỗi dễ mất đồ: ăn thuốc theo mã, không dùng đồ khi mở cửa hàng, chỉ huỷ trang bị thật, chưa đọc được tên thì không vứt |
| [2026-12-28_SPEC_HEAL01_KHONG_UONG_THUOC_KHI_CUOI_NGUA.md](2026-12-28_SPEC_HEAL01_KHONG_UONG_THUOC_KHI_CUOI_NGUA.md) | SPEC | HEAL-01 | Cưỡi ngựa thì không bấm thuốc, không đổi cách bấm; xuống ngựa máu còn thấp thì uống ngay |
| [2026-12-28_SPEC_TN27_GOP_TN26_VA_MAP_MOI.md](2026-12-28_SPEC_TN27_GOP_TN26_VA_MAP_MOI.md) | SPEC | TN-27 | Gộp TN-26 (chống bán hớ, trả phiếu sớm) với FIX-27, map Mạn Đà 184 và Đường Môn 495 |
| [2026-12-28_SPEC_LOG02_BO_SUNG_FILE_LOI.md](2026-12-28_SPEC_LOG02_BO_SUNG_FILE_LOI.md) | SPEC | LOG-02 | File lỗi ghi cả lỗi lặp lại |
| [2026-12-28_SPEC_KD4_KET_KHI_HAI_DUOC.md](2026-12-28_SPEC_KD4_KET_KHI_HAI_DUOC.md) | SPEC | KD-4 | Hái dược kẹt ở Nhạn Nam |
| [2026-12-28_SPEC_LOGIC01_SUA_LOI_LOGIC.md](2026-12-28_SPEC_LOGIC01_SUA_LOI_LOGIC.md) | SPEC | LOGIC-01 | 17 lỗi logic khi rà toàn bộ Auto |
| [2026-12-28_SPEC_LOGIC02_DUNG_IM_VA_LAP_VO_HAN.md](2026-12-28_SPEC_LOGIC02_DUNG_IM_VA_LAP_VO_HAN.md) | SPEC | LOGIC-02 | Đứng im hoặc lặp vô hạn khi kẹt đường, bản đồ đọc hỏng |
| [2026-12-28_SPEC_ITEM02_NHAT_HUY_BAN_VA_VE_THANH.md](2026-12-28_SPEC_ITEM02_NHAT_HUY_BAN_VA_VE_THANH.md) | SPEC | ITEM-02 | Nhặt đúng món, hủy và bán đúng tên, vòng về thành: trị liệu, bán, sửa, mua rồi quay lại bãi |
| [2026-12-28_SPEC_NM04_BUFF_NGA_MY_KHI_LAM_VIEC.md](2026-12-28_SPEC_NM04_BUFF_NGA_MY_KHI_LAM_VIEC.md) | SPEC | NM-04 | Buff Nga My không lên khi đào khoáng, hái dược, làm Q; rà từng ô |
| [2026-12-28_PHANTICH_SKILL_DANH_QUAI_VA_SKILL_BUFF.md](2026-12-28_PHANTICH_SKILL_DANH_QUAI_VA_SKILL_BUFF.md) | PHANTICH | chưa có | Skill đánh quái lẫn chiêu tân thủ/buff, buff hỗ trợ không chạy; đối chiếu iAuto, GAuto và đề xuất, chưa code |
| [2026-12-28_SPEC_BUFF01_TU_THEO_THOI_GIAN_VA_THE_KHONG_HAN.md](2026-12-28_SPEC_BUFF01_TU_THEO_THOI_GIAN_VA_THE_KHONG_HAN.md) | SPEC | chưa có | Buff tự theo thời gian ghi trong mô tả chiêu, giữ thế không hạn (2 chiêu mỗi phái), đã code, chưa thử trong game |
| [2026-12-28_SPEC_Q3_02_BO_DAU_SAI_THEO_LOCALE.md](2026-12-28_SPEC_Q3_02_BO_DAU_SAI_THEO_LOCALE.md) | SPEC | Q3-02 | Hàm bỏ dấu sai khi game đặt bảng mã 1252, Auto không nhận ra map Q3; bỏ `string.lower` trong `GL()`, chạy test ở cả locale 1252 và C |
| [2026-12-28_SPEC_FIT07_DO_HAM_THU_DO_BANG_MAU_BYTE.md](2026-12-28_SPEC_FIT07_DO_HAM_THU_DO_BANG_MAU_BYTE.md) | SPEC | FIT-07 | Mặc thử 3D tự tắt sau cập nhật 27/12 (`SIG_SAI:0AD940`): dò hàm đồng bộ, 3 setter, `RestoreShopFitting` và offset avatar bằng mẫu byte; `PreviewOutfitSelfSafe` cho phép `visId = -1` |
| [2026-12-28_SPEC_FIT08_DANH_DAU_BO_KHONG_CO_HINH.md](2026-12-28_SPEC_FIT08_DANH_DAU_BO_KHONG_CO_HINH.md) | SPEC | FIT-08 | Đánh dấu bộ thời trang không có hình 3D bằng bảng 0x13D/0x12D của game; chặn mặc thử và bỏ qua giới tính không có hình khi chụp |
