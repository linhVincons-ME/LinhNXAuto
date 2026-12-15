# BRIEF cho agy: Q12-02c, khoá tên Q cho Q1/Q2/Q3 Tô Châu

Trong `lua/modules/mod_q12_to_chau.lua` (Q12-02, mục 45o):

1. Bỏ "liên hoàn" khỏi `qKeys` của cả Q1, Q2, Q3 (`ModQ12.NPC`). Từ này chung cho cả 3 Q nên khi chưa học được id, Q1 và Q3 (cùng NPC) sẽ khớp cùng 1 Q trong sổ.
2. Trong `FindMissionFor`: nếu chưa có id, một Q trong sổ khớp từ khoá của hơn 1 ô Q đang tích thì KHÔNG gán cho ô nào, ghi log 1 lần `Q12: Q <tên> khớp nhiều ô, chờ học id`.
3. Học id thêm ở lúc trả: khi B2 trả thành công mà `ModQ12.IDS[q]` chưa có, gán `ModQ12.IDS[q] = p.misId` (nếu > 0).
4. Chẩn đoán: lần đầu `StepNhanTra` chạy ở Tô Châu (mỗi lần nạp lua), ghi log 1 dòng toàn bộ sổ Q: `Q12 so Q: id:tên:XONG/-` cho mọi Q, để biết tên thật của Q1/Q2/Q3 trong Kiếm Long.

## Quy tắc
- Chỉ sửa file `lua/modules/mod_q12_to_chau.lua`. Không sửa file nào khác (trừ dòng changelog bên dưới).
- Giữ Lua 5.0.1: không `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()`. Rà cú pháp trước khi lưu (Auto tự nạp lại lua khi file đổi, phải sửa trọn vẹn trong một lần ghi).
- Không chạy lệnh terminal, không build, không commit. Chỉ đọc, tìm và sửa file.
- Nếu BẮT BUỘC phải sửa file khác thì dừng lại và ghi vào "CÂU HỎI CHO CLAUDE".

## Cuối cùng
Ghi thêm vào cuối `.ai/briefs/Q12_02_changelog.md`, trong mục `## BÁO CÁO AGY`, 1 dòng `[Q12-02c]` tóm tắt thay đổi (và "CÂU HỎI CHO CLAUDE" nếu có).
