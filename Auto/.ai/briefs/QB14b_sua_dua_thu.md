# BRIEF cho agy: QB-14 sửa nhánh DUA_THU (mục 45r) sau khi Claude review

Thư mục gốc: `Auto/`. Chỉ sửa đúng 1 điểm trong `lua/modules/mod_q_bang.lua`, luật như `.ai/briefs/QB14_loc_dong_script_id.md` (không chạy lệnh terminal, không build, không commit).

- `H.KhuyechTruong`, nhánh `m.sub == "DUA_THU" and aim`: đang xét `KT_TALK_SCENES[aim.scene]` trước và gọi `TalkR(..., { 10 }, true)` (không bấm tên Q, không bấm loại 1).
- Log thật 12/12: memo 600024 là "Lấy thư kết giao đưa cho ...". Đường cũ khớp `StartsAny(low, { "lấy", "sau đó" })` TRƯỚC `KT_TALK_SCENES`, tức là `TalkR(chu, memo, aim, nowMs)` cho mọi map. Nhánh mới đổi hành vi khi người nhận ở map môn phái (scene 9..17...).
- Sửa: nhánh DUA_THU luôn `return TalkR(chu, memo, aim, nowMs)`, bỏ dòng xét `KT_TALK_SCENES` trong nhánh này. Không đổi gì khác.
- Thêm 1 dòng vào mục 45r của `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

In hàm đã sửa và mục "CÂU HỎI CHO CLAUDE".
