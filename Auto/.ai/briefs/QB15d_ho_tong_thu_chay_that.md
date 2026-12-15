# BRIEF cho agy: QB-15d (2 lỗi lộ khi chạy thật Q 600009, 15/12 15:15)

CHỈ sửa `lua/modules/mod_q_bang.lua`; thêm dòng số 10, 11 vào "Sửa sau soát" của mục 45u trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal. Lua 5.0.1. Sửa thật gọn.

1. `ModQBang._ParseHoTongMemo`: memo thật là `Hộ tống #RÁp Tử Mê Thất đến gần TiếtNguyệt Nhi .` (KHÔNG có `#W` sau tên thú) nên petName rỗng, Auto không bao giờ tìm thấy thú. Sửa: tên thú = đoạn sau `#R` tới `#W` HOẶC tới chữ "đến gần", lấy chỗ đến trước; bỏ mã màu `#x` và khoảng trắng hai đầu. Không có `#R` thì lấy đoạn giữa "hộ tống" và "đến gần". Dùng vị trí tìm được trên `lowRaw` để cắt `raw` như đoạn "đến gần" đang làm.
2. Hệ số toạ độ phó bản trong `InstanceFight`: phó bản "Mục trường" 128x128 có fx = fy = 2.50 nhưng danh sách ứng viên chỉ có 1, 1.66, 5, 8 nên đoán nhầm 5 (server cửa vào (70,113), Auto ra (34,56); đi tuần bị kẹt). Quy luật: hệ số = 320 / bề rộng map (64 -> 5, 128 -> 2.5, 192 -> 1.66, 320 -> 1). Thêm 2.5 vào CẢ HAI danh sách, giữ thứ tự tăng dần: `{ 1, 1.66, 2.5, 5, 8 }` (khớp Core) và `{ 1.66, 2.5, 5, 8 }` (đoán theo kích thước). Nếu chỗ khác trong tệp có cùng danh sách thì thêm luôn. Không đổi gì khác.

Cuối cùng in đã sửa dòng nào, "CÂU HỎI CHO CLAUDE".
