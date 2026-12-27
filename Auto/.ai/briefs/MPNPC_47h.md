# Sửa tên/toạ độ NPC dịch chuyển phái mới
CHỈ sửa 3 file bản sao trong `.ai/mpnpc/` (KHÔNG đụng `lua/` hay `SUA_LOI/`). Không chạy lệnh terminal. Giữ UTF-8 không BOM như hiện có, xuống dòng CRLF, không định dạng lại dòng khác.

1. `.ai/mpnpc/gauto_adapter.lua` (dòng 157-164):
   - [435]: name "Đặng Vân Nhân" -> "Đặng Vạn Nhận" (x = 27, y = 137 giữ nguyên)
   - [318] Cẩn Hành: y 83 -> 86 (x = 60)
   - [437] Tôn Tam Bá: x 123 -> 120 (y = 150)
   - [438] Lục Song Song: x 93 -> 96, y 43 -> 44
2. `.ai/mpnpc/kl_map_graph.lua` (dòng 227-231): cùng các giá trị:
   { 318, 60, 86, "Cẩn Hành" }, { 435, 27, 137, "Đặng Vạn Nhận" }, { 437, 120, 150, "Tôn Tam Bá" }, { 438, 96, 44, "Lục Song Song" }
3. `.ai/mpnpc/THAY_DOI_VA_SUA_LOI.md`: CHỈ nối thêm ở CUỐI file một mục ngắn, tiêu đề đúng như sau:
   `## 47h. [MP-NPC] Sửa tên/toạ độ NPC dịch chuyển phái mới theo dữ liệu Tiên nhân chỉ lộ (26/12/2026)`
   Nội dung: 4 thay đổi cũ -> mới ở trên, 2 file đã sửa (`lua/gauto_adapter.lua`, `lua/kl_map_graph.lua`), nguồn `bin/kl_map_graph_raw.txt` dòng 1961, 2462, 2472, 2494; ghi rõ chưa thử trong game.
Không đổi gì khác. Không rõ thì dừng và hỏi.
