# BRIEF cho agy: QB-15c (đếm sai số lần trả Q)

CHỈ sửa `ModQBang._ReturnWithEnoughItems` trong `lua/modules/mod_q_bang.lua`, thêm 1 dòng (số 9) vào phần "Sửa sau soát" của mục 45u trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal. Lua 5.0.1.

Lỗi (mô phỏng được): `st.buyTurnInTries` tăng ở MỖI nhịp, kể cả khi `AtGiver` chỉ trả trạng thái đang chạy về thành bang (vd `VE_GATE_DI_MOVING`) và chưa xếp hàng đợi. Mua đủ đồ ở Tô Châu xong thì sau 3 nhịp đã dừng `DU_MON_MA_KHONG_TRA_DUOC`, chưa hề trả Q.

Sửa: chỉ tính 1 lần trả khi đã thật sự tới bước trả Q với NPC. Cách làm: tăng `st.buyTurnInTries` và ghi log "đi trả Q lần n" bên trong bước đầu tiên của `steps` (bước này chỉ chạy sau khi AtGiver đã nói chuyện được với NPC), bỏ chỗ tăng ở ngoài. Kể cả khi `SkipMainMenuIfNoQuest` trả "STOP" vẫn tính là 1 lần. Điều kiện `>= 3` thì Stop giữ ở đầu hàm. Log "đã đủ món, về trả Q" khi đang đi thì tối đa 1 lần mỗi 30 s.

Cuối cùng in đã sửa dòng nào, "CÂU HỎI CHO CLAUDE".
