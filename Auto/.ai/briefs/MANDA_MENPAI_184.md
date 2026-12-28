CHỈ sửa 2 file bản sao dưới đây (KHÔNG đụng `lua/`, `.ai/manda/goc/`). Không chạy lệnh terminal. Giữ mã hoá UTF-8 và kiểu xuống dòng CRLF/LF hiện có của từng file, không định dạng lại dòng khác.
1. `.ai/manda/modules/kl_quest.lua`: trong `KLQuest.MENPAI_MAP`, `[12] = -1` -> `[12] = 184`; chú thích `12 Mạn Đà(-1: chưa rõ scene, chờ Sandy xác minh)` -> `12 Mạn Đà(184)`.
2. `.ai/manda/modules/mod_ac_tac_ac_ba.lua`: trong `ModAcTacAcBa.MENPAI_MAP`, `[12] = -1` -> `[12] = 184`; cùng chú thích `12 Mạn Đà(-1: ...)` -> `12 Mạn Đà(184)`; trong `SECT_KEYS`, dòng Mạn Đà `map = -1,` -> `map = 184,` và bỏ chú thích `-- chưa rõ scene, chờ Sandy xác minh` ở cuối dòng đó.
Không đổi gì khác.
