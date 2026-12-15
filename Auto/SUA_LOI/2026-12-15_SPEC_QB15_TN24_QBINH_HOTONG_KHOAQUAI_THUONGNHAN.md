# SPEC 15/12: QB-15 (Q Binh, hộ tống, khoá quái theo Q, Q Trường, Q mua đồ) + TN-24 (Thương nhân)

Người viết: Claude (chỉ phân tích). Người code: agy. Mục changelog: 45u (QB-15), 45v (TN-24).
Nguồn: log ZzHàSữazZ 14/12, ảnh Q Binh của NiêmHoaChỉ, SUA_LOI/2026-12-15_PHANTICH_IAUTO_TN_QBANG_SO_SANH.md, server TLBB gốc.
Ràng buộc chung: Lua 5.0.1 (không #, %, gmatch, ...), chữ VISCII qua U().ToGame, ưu tiên hàm Core, không xoá log chẩn đoán (chuyển thành chú thích).

## Quyết định của Sandy (15/12 14:18)
- Q Binh, hộ tống, khoá quái theo Q: ĐỒNG Ý theo phương án dưới.
- Thương nhân: chờ gạo MÃI như iAuto; chờ giá MÃI, KHÔNG bán lỗ như iAuto.
- Q mua đồ mà không ai bán: DỪNG và báo, không tự huỷ Q.
- Q Trường: lỗi code, nhân vật không đánh, đứng yên ở cửa map (phó bản phái).
- Yêu cầu cũ vẫn giữ: bán hết hàng rồi mới hoàn trả ngân phiếu (server xoá hàng thương nhân còn trong túi khi nhận phiếu mới).

## A. QB-15a Q Binh 600031 Tuần La (mod_q_bang.lua, QuocPhong ~dòng 2075)
Lỗi: (1) BagFind chỉ tìm ngăn Đạo cụ, lệnh ở ngăn Nhiệm vụ => Stop("THIEU_TUAN_LA_LENH"). (2) Stop không được GUI nhận là dừng (không log, không bỏ tích) - mã trả về phải bắt đầu QB_DUNG. (3) Cửa sổ sau khi dùng lệnh là cửa sổ nhiệm vụ (Nhận/Tiếp/Cự tuyệt, "...vị trí [49,91] đi tìm gián điệp"), Options() có thể không đọc được. (4) Tới điểm phải bấm thêm dòng/nút để gián điệp hiện; Auto chưa bấm.
Sửa: tìm lệnh ở cả ngăn Nhiệm vụ (dùng chung hàm quét toàn túi đã sửa cho BTD). Đọc toạ độ: ưu tiên biến Q (GetPlayerMission_Variable) nếu có; không thì đọc chữ cửa sổ nhiệm vụ (Options() trước, rồi hàm đọc chữ cửa sổ Quest/MissionInfo); log chữ đọc được lần đầu. Tới điểm (trong thành bang): dùng lệnh lại, bấm nút Tiếp/Nhận hoặc dòng có "gián điệp"/"bắt", log mọi dòng/nút lần đầu. Đánh đúng gián điệp (tên chứa "gián điệp" hoặc #R..#W) bằng Fight khoá tên (mục C). Mọi chỗ dừng trả QB_DUNG_<LY_DO>.

## B. QB-15b Hộ tống trong phó bản (Phát Triển 600009 "Hộ tống #RThố Mê Thất đến gần Dương Lâm")
Log 14/12 23:05-23:16: coi như Q đánh quái, LENBAI về điểm vào (35,57) không tới được => "Ket tai" 23 lần ~9 phút; xong Q báo oan KHONG_RA_DUOC_PHO_BAN dù 1 s sau game đã đưa ra.
Sửa (theo iAuto: chạy theo và bấm con thú): nhận dạng memo bắt đầu "Hộ tống" + #R<tên>#W. Trong phó bản tìm NPC trùng tên (KL3D_ListNpcs); chưa thấy thì đi tuần các điểm (bộ 5 điểm, scale theo kích thước map), KHÔNG chạy về điểm vào. Thấy: tới ≤3 ô, bấm/nói 1 lần (bấm dòng loại 10/1), đi theo giữ ≤5 ô, chỉ đánh khi có quái quanh con thú ≤10 ô. Q XONG: tìm NPC đích (tên sau "đến gần", vd Dương Lâm) nói 1 lần; hội thoại có "Nhiệm vụ hoàn thành" => chờ chuyển cảnh tối đa 15 s. Áp dụng chung: mọi nhánh KHONG_RA_DUOC_PHO_BAN phải kiểm tra scene đã đổi/không còn trong phó bản trước khi dừng.

## C. QB-15c Chỉ đánh quái của Q (mọi module Q: Q bang, Q12, BTD...)
Hiện: Q không cần tích "Đánh quái" (đúng ý Sandy) nhưng FightStep bật AutoHit => đánh con gần nhất.
Sửa: Fight(aim) nhận aim.mob (tên từ #R..#W memo / gián điệp / quái BTD) => truyền targetName vào KL3DUI.FightStep để chỉ nhắm quái khớp tên; quái khác đánh mình vẫn được đánh trả nhưng không chủ động nhắm. Không có tên (phó bản dọn sạch: Công địa, Khoáng trường, Công Trình, đợt quái Khuếch Trương) => đánh hết như cũ. Có tên mà 60 s không thấy con khớp trong bán kính => log 1 lần, tạm bỏ khoá tên. Không phụ thuộc ô "Đánh quái" tab Tổng hợp; giữ điều kiện xoay skill (_DANH_TRAIN + "Dùng skill đánh quái").

## D. QB-15d Q Trường (Khuếch Trương) đứng yên ở cửa map phó bản phái, không đánh
Chưa có log; nghi ngờ từ code (InstanceFight nhánh isKT ~2390-2640): PB_POINT.KhuyechTruong là toạ độ 64x64, chỉ nhánh NO_PATROL mới scale theo P.mapW/mapH => điểm lệch/không tới được; AwayFromDoor + rad=8 => quái gần cửa/ngoài 8 ô không đánh; SPECIAL 142-150 detu=true và nhánh escortNpc có thể giữ đứng PB_DETU_DI/PB_HOTONG_CHO khi đệ tử gần cửa.
Sửa: scale điểm tuần tra KT theo kích thước map cho mọi phó bản KT. Có quái (không đệ tử, không pet) trong 30 ô mà không ở trạng thái đánh => đánh con gần nhất. Log chẩn đoán mỗi 10 s trong phó bản KT: trạng thái, vị trí, cửa (P.x,P.y), số quái 15/30/60 ô, có đệ tử không, scale, kích thước map. Dừng QB_DUNG_KT_DUNG_YEN nếu 3 phút vị trí không đổi và không đánh.

## E. QB-15e Q bang mua đồ ("Tìm ..." của Thương Nghiệp / Phát Triển / Khuếch Trương)
Hiện: đã đọc tên + toạ độ người bán trong memo (Chúc Tam Niệm, Hà Sinh Tài), chưa thử trong game.
Lỗi: (1) memo có người bán + toạ độ nhưng không có chữ "mua" => đứng yên; (2) có tên người bán không toạ độ => đi nhầm Tôn Tiến Bảo; (3) ghi "đã mua" ngay khi gửi lệnh, không xem túi => mua lặp (mô phỏng 113 lệnh/15 phút); (4) không có món => lật trang mãi tới quá 15 phút, dừng cả Q bang không rõ lý do.
Sửa: có đủ món trong túi (mọi ngăn) => đi trả luôn. Memo ghi người bán (có/không toạ độ, có/không chữ "mua") => luôn tới người đó (không toạ độ: tìm theo tên NPC trong map ghi trong memo); chỉ tới Tôn Tiến Bảo khi memo không ghi ai. Chỉ tính đã mua khi số món trong túi tăng; tối đa 3 lần/món; mua đủ số lượng trong 1 lần ghé. Lật đủ trang 1 lượt không thấy => DỪNG QB_DUNG_KHONG_AI_BAN <tên món> (Sandy chọn dừng và báo). Hết tiền/túi đầy => QB_DUNG_HET_TIEN / QB_DUNG_TUI_DAY.

## F. TN-24 Thương nhân (mod_thuong_nhan.lua)
Lỗi: (1) Bước 3 (trả phiếu) chạy TRƯỚC bước 4 (bán): về thành mình phiếu đủ là trả ngay ("tra phieu day truoc ban") => hàng sót mất khi nhận phiếu mới. (2) Hết gạo => PickBuy sang "tiền lẻ" mua món bất kỳ (rau) tới hết tiền. (3) Rau là "đồ mua thêm": chỉ bán khi > x3 hoặc đã bán được 1 món chính; cả túi rau => không bao giờ bán.
Sửa theo iAuto + Sandy:
1. Bán hết rồi mới trả phiếu: bỏ nhánh trả trước khi bán; chỉ khi GoodsInBag() rỗng mới được trả (cả canSubmitFull và canSubmitFallback). Còn hàng chưa đạt giá => chờ giá, KHÔNG trả.
2. Hết gạo: chờ mãi như iAuto. Còn tiền đủ mua 1 món chính mà shop hết hàng chính => đứng tại NPC, mỗi 60 s đóng/mở lại shop, log mỗi 5 phút "chờ hàng chính". KHÔNG mua món khác (bỏ bước tiền lẻ khi lý do "het hang chinh"). Tiền lẻ chỉ còn dùng khi tiền < giá món chính rẻ nhất.
3. Bán như iAuto, không bán lỗ: mọi món (chính/mua thêm, kể cả rau) bán khi sell/buy > C.SellRatio (3.0); có lãi chưa đạt => chờ giá mãi (mở lại shop mỗi 60 s); không lãi => mang theo, không bán. Bỏ luật "bán kèm lỗ" của TN-23 (Sandy 15/12 thay quyết định 13/12).
4. Về thành mình còn món chưa đạt giá => chờ tại thành mình, không trả phiếu; log mỗi 5 phút "còn <món> chưa đạt giá, chưa trả phiếu".
5. Chuyến cuối: chỉ mua vừa đủ để đạt mức đầy phiếu (7 lượt trong log đều trả đúng 350000/350000).
6. Mock test thêm: (a) về nhà phiếu đủ + còn hàng có lãi => bán trước rồi trả; (b) gạo hết => chờ, không mua rau; (c) cả túi rau x2 => chờ giá, không bán; (d) rau x3.5 => bán; (e) chuyến cuối mua vừa đủ.

## Kiểm thử chung
luac 5.0.1 toàn bộ lua/, mock test cũ + ca mới. Không đụng bin/KL3DAuto.ini, bin/KL3DAuto.accounts; không commit khi Sandy chưa bảo. Changelog 45u, 45v + dòng mục lục README.
