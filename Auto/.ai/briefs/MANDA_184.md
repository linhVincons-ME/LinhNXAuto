# Điền số map Mạn Đà = 184
CHỈ sửa 3 file bản sao trong `.ai/manda/` (KHÔNG đụng `.ai/manda/goc/`, `lua/` hay `SUA_LOI/`). Không chạy lệnh terminal. Giữ nguyên mã hoá UTF-8 và kiểu xuống dòng hiện có, không định dạng lại dòng khác.

1. `.ai/manda/gauto_adapter.lua`, bảng `GAutoAdapter.MON_PHAI`: thay đúng dòng chú thích `-- Mạn Đà (dtOpt = 9, NPC U Thảo): chưa rõ scene ...` bằng:
   `    [184] = { x = 143, y = 159, name = "U Thảo",           short = "Mạn Đà",       dtOpt = 9 },`
2. `.ai/manda/kl_map_graph.lua`:
   - bảng `KLMapGraph.Scenes`: `[184] = "Lôi đài",` -> `[184] = "Mạn Đà Sơn Trang",` (chỉ dòng 184; các "Lôi đài" 187, 190, 191, 192 giữ nguyên)
   - thay đúng dòng chú thích `-- Mạn Đà (U Thảo): chưa rõ scene ...` bằng: `    { 184, 143, 159, "U Thảo" },`
   - KHÔNG đụng dòng `{ 184, 98, 159, 11, "Bối cảnh: Quang Minh Điện" }`.
3. `.ai/manda/THAY_DOI_VA_SUA_LOI.md`: trong mục `## 47h.`, chèn 1 dòng ngay trước dòng `- Chưa thử trong game.` của mục đó:
   `- Mạn Đà = map 184 (Lấy tọa độ 28/12), NPC U Thảo (143,159), mã dòng 990010/9.`
Không đổi gì khác. Không rõ thì dừng và hỏi.
