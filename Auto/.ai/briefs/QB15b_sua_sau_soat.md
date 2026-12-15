# BRIEF cho agy: QB-15b (sửa sau soát QB-15)

CHỈ sửa `lua/modules/mod_q_bang.lua` và bổ sung các dòng tương ứng vào mục 45u trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal, không đụng tệp khác. Lua 5.0.1 (không `#`, `%`, `...`, gmatch/match, không `\` trong chuỗi). Không thêm `local` ở cấp tệp nếu không cần (gắn vào `ModQBang._xxx`).

1. LỖI CÚ PHÁP, cả module không nạp được: dòng ~2156 trong `_ReturnWithEnoughItems`: `if not hit then ClickKindQ(2, chu) or ClickKindQ(3, chu) or ... end` là biểu thức đứng một mình, Lua không cho. Viết bằng if lồng nhau. Rà lại toàn bộ đoạn mình thêm xem còn câu nào kiểu này.

2. Q Binh, đứng sẵn <= 5 ô khi dùng lệnh lần đầu (để đọc toạ độ): server xoá lệnh và sinh người ngay. Hiện tại nhịp sau `slot` = nil nên dừng nhầm `THIEU_TUAN_LA_LENH`, và `st.qpBeforeSids` = nil nên có thể nhận nhầm người đứng gần làm gián điệp.
   - Chụp `st.qpBeforeSids` NGAY TRƯỚC mỗi lần dùng lệnh, kể cả lần đọc toạ độ.
   - Kiểm dòng 300024/1 TRƯỚC khi kiểm `not slot`. Vừa dùng lệnh (`st.tllAt` trong 5 s) mà lệnh biến mất thì chờ, không dừng thiếu lệnh.
   - `_FindNewSpyNear`: `beforeSids` nil thì trả nil.

3. Q Binh, đọc toạ độ: sau khi dùng lệnh, chờ tối đa 2500 ms cho chữ hiện rồi mới đóng hộp thoại (hiện chỉ 1 nhịp). Dùng lệnh quá 10 lần vẫn không đọc được => `Stop("TUAN_LA_KHONG_DOC_DUOC_TOA_DO")`. Biến đếm xoá trong `_ResetQpState`.

4. Q Trường 600026: hộp thoại mở nhưng danh sách dòng còn RỖNG thì chờ tối đa 2000 ms, chưa tính là sai dòng. Nói lại sau khi sai dòng phải cách ít nhất 2000 ms (hiện xoá `st.detuAt` nên lặp ngay, 10 lần hết trong vài giây). Khi đệ tử đã chạy (`P.detuMoved` chuyển true) thì đặt `P.detuRetry = 0`.

5. Mua đồ, khớp tên: trong `BuyAtAim` chỉ mua món có tên TRÙNG HOÀN TOÀN với `want` (cắt khoảng trắng hai đầu). Bỏ hai nhánh `string.find` gần đúng: chúng có thể mua nhầm món khác tới 3 lần vì hàm đếm túi dùng tên trùng hoàn toàn.

6. Mua đồ, vừa mua xong: ở `BuyAtAim` và `Tim`, kiểm "vừa mua trong 4 s => CHO_CAP_NHAT_Q" phải đứng TRƯỚC nhánh `have >= needQty` để server kịp báo XONG, không đi trả sớm.

7. Giữ đường Hà Sinh Tài cũ: `_ParseBuySeller` trả nil khi Q không có "tìm"/"mua", nên mất 2 nhánh cũ. Khôi phục: `H.ThuongNghiep` có "95,152" trong memo => `BuyAtAim` với Hà Sinh Tài; các chữ trước đây có `BuyHST` ở cuối hàm => trước `return "KHONG_RO_DANG"` (và trước `UseTool` cuối của Nghiên Cứu) nếu low có "hà sinh tài" thì `BuyAtAim` với Hà Sinh Tài.

8. Khi đổi Q (chỗ `m.memo ~= st.lastMemo`): xoá thêm `st.retaliateStart` (đang xoá nhầm tên `st.retaliateUntil`).

Không đổi gì khác. Cuối cùng in: đã sửa từng mục ở dòng nào, "CÂU HỎI CHO CLAUDE".
