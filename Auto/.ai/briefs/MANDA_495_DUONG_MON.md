# Sửa số map Đường Môn 521 -> 495 (theo nút "Lấy tọa độ": `495 - Đường Gia Bảo`)
CHỈ sửa các file bản sao trong `.ai/manda/` nêu dưới đây (KHÔNG đụng `.ai/manda/goc/`, `lua/`, `SUA_LOI/`). Không chạy lệnh terminal. Giữ mã hoá UTF-8, kiểu xuống dòng; không định dạng lại dòng khác. Toạ độ và tên NPC giữ nguyên.

1. `.ai/manda/gauto_adapter.lua`: trong `GAutoAdapter.MON_PHAI`, khoá `[521]` -> `[495]`. KHÔNG đổi dòng `GAutoAdapter.KL_SECT[521] = nil`.
2. `.ai/manda/kl_map_graph.lua`: `[521] = "Đường Gia Bảo"` -> `[495] = "Đường Gia Bảo"`; `{ 521, 126, 68, "Đường Dư Thành" }` -> `{ 495, 126, 68, "Đường Dư Thành" }`.
3. `.ai/manda/modules/mod_su_mon.lua`: mọi số `521` (map Đường Môn) -> `495`: bảng NPC `[521]`, `sc = 521` (dòng 77, 255-257), chú thích `(sc 521)`, `[615] = 521`, hai dòng `SECT_NAME_SCENE["duong mon"]`, `["duong gia bao"]`. Riêng dòng `[495] = 521` đổi thành `[495] = 495`.
4. `.ai/manda/modules/kl_quest.lua` và `.ai/manda/modules/mod_ac_tac_ac_ba.lua`: `[11] = 521` -> `[11] = 495`, chú thích `11 Đường Môn(521)` -> `11 Đường Môn(495)`, và trong mod_ac_tac_ac_ba `{ map = 521, name = "Đường Môn"` -> `{ map = 495, name = "Đường Môn"`.
5. `.ai/manda/THAY_DOI_VA_SUA_LOI.md`, mục `## 47h.`: ngay sau dòng `- Mạn Đà = map 184 ...` thêm 1 dòng:
   `- Đường Môn: số map 521 -> 495 (Lấy tọa độ 28/12, "495 - Đường Gia Bảo"), NPC Đường Dư Thành (126,68) giữ nguyên; sửa thêm trong mod_su_mon.lua, kl_quest.lua, mod_ac_tac_ac_ba.lua.`
Không đổi gì khác. Không rõ thì dừng và hỏi.
