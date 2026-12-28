CHỈ sửa file bản sao `.ai/manda/modules/mod_su_mon.lua` (KHÔNG đụng `lua/`, `.ai/manda/goc/`). Không chạy lệnh terminal. Giữ mã hoá UTF-8 và kiểu xuống dòng hiện có, không định dạng lại dòng khác.
1. Dòng `[12] = { sc = -1,  script = 229015, ...` -> `sc = 184, `; chú thích cuối dòng `-- Mạn Đà: chưa rõ scene, chờ Sandy xác minh` -> `-- Mạn Đà`.
2. `ModSuMon.SECT_NAME_SCENE["man da"] = nil -- ...` -> `ModSuMon.SECT_NAME_SCENE["man da"] = 184`; dòng `["man da son trang"]` tương tự = 184 (bỏ chú thích cuối 2 dòng này).
KHÔNG thêm NPC Mạn Đà vào bảng GIVER, giữ nguyên chú thích Vương An Ca và dòng [592]. Không đổi gì khác.
