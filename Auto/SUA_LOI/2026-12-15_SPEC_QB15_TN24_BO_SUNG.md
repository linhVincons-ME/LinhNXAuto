# BỔ SUNG cho SPEC QB-15 + TN-24 (15/12, sau khi đọc log thật hôm nay và script server gốc)

Người viết: Claude. Chỗ nào khác `2026-12-15_SPEC_QB15_TN24_QBINH_HOTONG_KHOAQUAI_THUONGNHAN.md` thì làm theo tệp này. Mục khác giữ nguyên như spec.

## A+ (Q Binh 600031)
Theo server gốc `pc_xunluoling.lua` (300024):
- Tuần La Lệnh = def `40004413`. Tìm theo def (Core `KL3D_BagItemParam(ô)` ô 0..254 => "OK|def|p0|p1", dự phòng `U().BagItemDefId`), rồi theo tên. Quét quá `BagMax()` phải an toàn: bỏ qua ô rỗng/lỗi, không gọi hàm UI với ô mà Core báo EMPTY.
- Dùng lệnh cách điểm > 5 ô: hộp thoại ghi "... vị trí [49,91] đi tìm gián điệp.". Dùng lệnh trong 5 ô: server XOÁ lệnh, sinh 1 người ở điểm đó và hiện dòng loại 10 script 300024 opt 1 ("Hoài nghi ngươi là gián tế, bắt lại!"). Phải bấm dòng này thì người đó mới thành địch. Không được đóng hộp thoại trước khi bấm.
- Người sinh ra mang TÊN NGẪU NHIÊN, không có chữ "gián điệp". Nhận ra bằng sid mới: chụp danh sách sid trước khi dùng lệnh lần 2, sau khi dùng tìm sid mới cách điểm <= 6 ô. Lưu sid + tên vào `st.qpSpy`, chỉ đánh đúng sid đó (khoá theo sid, không theo tên).
- Sau khi lệnh biến mất thì không được dừng "thiếu lệnh" nếu đã có `st.qpUsedAt`. Mất dấu người đó 60 s mà Q chưa xong => `Stop("TUAN_LA_MAT_GIAN_DIEP")`.
- Dòng 300024/1 chưa hiện trong 5 s: dùng lệnh lại nếu còn trong túi, tối đa 3 lần, rồi `Stop("TUAN_LA_KHONG_BAM_DUOC_DONG_BAT")`.
- Chuẩn hoá mã dừng: trong `ModQBang.Step`, nếu chuỗi chứa "QB_DUNG_" không ở đầu thì cắt lấy từ "QB_DUNG_" trở đi.

## B+ (600009)
Server: bấm con thú (chọn mục tiêu) là nó bắt đầu chạy, không có dòng phải bấm. Nếu 8 s sau khi bấm mà con thú chưa rời chỗ cũ quá 2 ô thì bấm lại. Ra khỏi phó bản khi chưa xong = Q thất bại, nên không được tự rời.

## C+ (khoá quái theo Q)
- CHỈ làm trong `Fight` nhánh không phải `aim.pb` (đánh ngoài map). Nhánh `aim.pb` đã có lọc tên + dự phòng 10 s: GIỮ NGUYÊN.
- `aim.name` chỉ được coi là tên quái khi INFOAIM có tên "-1" (VD `#RTông Hùng#W #{_INFOAIM..,..,..,-1}`); INFOAIM có tên người thật là NPC, không khoá.
- KHÔNG gọi `FightStep(targetName)` sẵn có: nhánh đó không bật AutoHit. Làm ngay trong `Fight`: có quái khớp tên trong bán kính => đánh như cũ và nhắm đúng con đó; mỗi >= 600 ms so `KL3D_MainTargetNpc()` (dạng "sid|..."), nếu game đang nhắm con không khớp tên mà có con khớp còn sống thì bấm lại con khớp. Không có con khớp trong bán kính => tắt AutoHit, đứng/đi trong bãi, trả "DANH_TIM_QUAI_Q"; nhưng nếu HP mình giảm trong 3 s gần nhất thì cho đánh trả (bật AutoHit) tối đa 5 s.
- 60 s không có con khớp => log 1 lần, bỏ khoá 60 s rồi khoá lại.
- Chuỗi trả về khi đang đánh vẫn phải chứa "DANH_TRAIN" (điều kiện xoay skill).
- `mod_q12_to_chau.lua`, `mod_tang_bao_do.lua`: không sửa. Q12 chỉ nhận/trả Q; BTD đã chỉ đánh con mới sinh.

## D+ (Q Trường) - ĐÃ CÓ LOG, nguyên nhân thật
Log 15/12 ZzTiểuLinhzZ, Cái Bang Tửu Diếu (scene 42, 64x64), vào 13:57:17, dừng 14:11:34 `QUA_15_PHUT`:
- 13:58:47 nói với đệ tử (16,44) xong thì code đặt `P.detuTalkAt` và báo "bắt đầu hộ tống" NGAY, không xem hộp thoại có mở và dòng có được bấm không.
- Đệ tử đứng nguyên (16,44) suốt 13 phút, nhân vật đứng cạnh trả `PB_HOTONG_CHO`, không nói lại, không đánh.
- 14 lần vào khác trong log 12-15/12 đều xong; bộ điểm tuần tra vẫn tới được. Cả 9 phó bản phái của server gốc đều 64x64, nên đổi tỉ lệ điểm gần như không có tác dụng (vẫn làm, hệ số = 1 khi 64x64).
Server 600026: nói với đệ tử => hiện dòng loại 10 script 600026 opt 2; bấm dòng đó đệ tử mới chạy. Bấm lại khi đã chạy thì server bỏ qua (an toàn).
Sửa:
1. Tách 2 trạng thái: `P.detuAskAt` (đã gọi nói) và `P.detuTalkAt` (đã bấm đúng dòng 600026/2, hoặc dòng loại 10 đầu tiên khi script là 600026). Chỉ `P.detuTalkAt` mới vào chế độ hộ tống. Hộp thoại mở ra mà không có dòng đó thì log các dòng, đóng, nói lại.
2. Log kết quả `NpcTalk` (okt, why) mỗi lần nói.
3. Đã vào hộ tống nhưng đệ tử chưa rời chỗ lúc bấm quá 2 ô sau 8 s => log "đệ tử chưa chạy, nói lại lần n", xoá `P.detuTalkAt`, nói lại. Đã từng chạy rồi mà đứng lại > 20 s, quanh đó không có quái => cũng nói lại.
4. Trước khi nói lại: tắt AutoHit, tới <= 3 ô, đóng hộp thoại cũ.
5. Nói lại quá 10 lần vẫn không chạy => `Stop("KT_DE_TU_KHONG_CHAY")`.
6. "Có quái trong 30 ô thì đánh" chỉ áp dụng khi CHƯA hộ tống. Đang hộ tống thì chỉ đánh quái quanh đệ tử như hiện có, không bỏ đệ tử chạy xa.
7. `KT_DUNG_YEN` (3 phút): tính cả khi `PB_HOTONG_CHO`; đang đánh (mục tiêu mất máu) thì không tính.
600025 (chỉ điểm nhiều đệ tử) đang chạy tốt: không đổi cách nói.

## E+ (Q mua đồ)
- Người bán chỉ lấy từ đoạn có dạng "đến chỗ ... #R<tên>#W" hoặc tên thuộc bảng người bán đã biết (Hà Sinh Tài (95,152) map 0; Chúc Tam Niệm (237,168) map 1). Tên sau "giao cho / giao trả cho" là người NHẬN, không phải người bán. Memo thật: "Tìm #YNgân Khoáng Thạch#W(Có thể đến chỗ #GLạc Dương Thành-Tiệm Cầm Đồ-#RHà Sinh Tài#W#{_INFOAIM..} để mua), giao cho Mã Ứng Hùng (65,55)...".
- Có INFOAIM nhưng không có chữ "mua" và không thuộc 2 trường hợp trên => giữ nguyên nhánh cũ (Nghiên Cứu/Xây Dựng có Q "Tìm ..." là đi đánh).
- Có tên người bán lạ, không toạ độ: tìm bằng `NpcAnywhere` ở map đang đứng; không thấy => `Stop("KHONG_BIET_CHO_NGUOI_BAN <tên>")`.
- Số lượng: "Tìm  2  cái #Y..." => 2; không ghi => 1. Đếm món theo TÊN TRÙNG KHỚP HOÀN TOÀN, cộng số chồng (`U().ItemNum`), ở mọi ngăn.
- Có đủ món mà Q chưa "XONG": đi trả bằng đường trả Q sẵn có của chữ đó. Trả 3 lần không được => `Stop("DU_MON_MA_KHONG_TRA_DUOC <món>")`, KHÔNG mua thêm.
- "Lật đủ trang không thấy" chỉ tính khi thật sự đã đọc được hàng ở ít nhất 1 trang. Không mở được shop / không đọc được hàng => lỗi khác: thử lại 3 lượt rồi `Stop("KHONG_MO_DUOC_SHOP")`.
- Q dạng "Đáp đúng" cũng đi qua `Tim`: giữ như cũ, không tính số món.
- Giữ ô "Hủy Q Bang Nguyên Liệu" và `C.TuMua` như cũ.

## F+ (Thương nhân)
1. Tránh chờ vô ích: hàng MUA Ở THÀNH MÌNH không bao giờ có lãi ở thành mình. Về thành mình, phiếu đã đầy mà trong túi còn loại này => không mua gì thêm, đi lại thành bạn để bán, rồi quay về trả. Hàng mua ở thành bạn chưa đạt giá hoặc chưa lãi => chờ tại thành mình (không trả phiếu). Cần xác định bằng `st.origin[def]`, không có thì bằng `st.cityGoods`.
2. Phiếu CHƯA đầy: món không lãi thì mang theo, vẫn mua tiếp và chạy chuyến như iAuto (không đứng chờ món không lãi).
3. Hết hàng chính phải chờ ở CẢ hai lý do "het hang chinh" và "khong co hang chinh" khi tiền >= giá món chính rẻ nhất trong `BUY_PRICES_LV1/LV2` của thành đó (tính theo giá trong bảng, kể cả món đã hết hàng). Tầng 2 theo `HistSpread` không được chọn rau thay gạo khi đang chờ. Chỉ khi shop không có bất kỳ giá nào trong bảng (kể cả món hết hàng) thì giữ cách cũ và log "gia la".
4. Mở lại shop khi chờ KHÔNG tính vào giới hạn 10 lần của `ReopenShop`, và phải xoá `st.maxAfford`, `st.shopTh`, `st.leMode`, `st.leStage`, `st.noGain` để gạo có lại là mua ngay. Trả trạng thái "TN_CHO_HANG_CHINH". Không đổi chiều khi đang chờ.
5. "Vừa đủ để đầy phiếu" chỉ áp dụng ở thành bạn (chuyến về): dừng mua khi tiền còn lại + tổng (giá mua x C.SellRatio) của hàng đang cầm mua ở thành bạn >= fullNeed. Tiền ở phiếu đã đủ fullNeed và túi không có hàng => không mua, về trả luôn.
6. Đang chờ mà bấm tắt rồi bật Auto thì trạng thái vẫn đúng, không trả phiếu khi còn hàng.
7. `canSubmitFallback` cũng chỉ khi túi rỗng. Khi còn hàng bị kẹt không bán được (`sellStuck`) vẫn dừng như cũ, không trả phiếu.
