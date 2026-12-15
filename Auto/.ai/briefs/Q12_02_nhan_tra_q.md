# BRIEF cho agy: Q12-02 Q1/Q2/Q3 Tô Châu chỉ nhận/trả Q (changelog 45o)

Sandy đã duyệt spec (14/12 16:22). Làm ĐÚNG theo spec `SUA_LOI/2026-12-14_SPEC_Q12_02_CHI_NHAN_TRA_Q_TO_CHAU.md`, đọc hết trước khi sửa. Tham khảo thêm `SUA_LOI/2026-12-14_PHANTICH_IAUTO_Q123_TO_CHAU.md`.
(45n đã giữ cho QB-13, chưa code.)

## Chỉ được sửa
- `lua/modules/mod_q12_to_chau.lua`
- `src/KL3DAuto.Gui/MainForm.cs`: chỉ phần ô Q1/Q2 Tô Châu (khoảng dòng 996, 1029-1030, 4041-4044, 4175) và phần lưu/đọc cấu hình tương ứng.
- Tạo mới `.ai/briefs/Q12_02_changelog.md` chứa mục `### 45o. [Q12-02] ...` (viết theo kiểu mục 45i/45j: nguyên nhân, sửa gì theo hàm, cách kiểm tra).
- KHÔNG sửa `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, `SUA_LOI/README.md`, `lua/modules/kl_quest.lua`, `lua/modules/mod_q_bang.lua`, `lua/kl3d_ui_helpers.lua`. Claude sẽ tự chèn changelog. Nếu BẮT BUỘC phải sửa file khác thì dừng lại và ghi vào "CÂU HỎI CHO CLAUDE".

## Quy tắc
- Lua 5.0.1: không `#`, toán tử `%`, `gmatch`/`match`, `...` kiểu 5.1, `s:method()`. Dùng `table.getn`, `string.gfind`, `math.mod`.
- Giữ vòng demo cũ (vào phó bản, đánh, theo điểm Q) dưới `C.CheDo == "DEMO"`, KHÔNG xoá. Mặc định `C.CheDo = "NHAN_TRA"`.
- Ô GUI mới thêm vào CUỐI nhóm cha (theo CLAUDE.md), cấu hình riêng từng nhân vật. Mặc định "Tự nhận Q" và "Tự trả Q" đều BẬT, Q1/Q2/Q3 đều TẮT.
- Không chạy lệnh terminal, không build, không commit. Chỉ đọc, tìm và sửa file. Auto tự nạp lại lua khi file đổi, nên phải sửa trọn vẹn trong một lần ghi và rà kỹ cú pháp trước khi lưu.
- Dùng lại các hàm của `KLQuest` (ReadMissions, Snapshot, NewMission, ById, TalkAt, ClickQuest, ClickWhere, Call, Queue/RunQueue, OptionsText, InScene).

## Điểm cần làm (chi tiết trong spec mục 4)
1. B0: đang trong phó bản hoặc không ở Tô Châu (scene 1) thì không làm gì, KHÔNG bật auto đánh.
2. B1: kiểm tra trạng thái sổ Q của từng Q đang tích: KHONG_CO / DANG_LAM / XONG / THAT_BAI. Học id Q ở lần nhận đầu (`ModQ12.IDS`). Ghi log khi trạng thái đổi.
3. B2 trả Q (XONG + có tích Trả): nói NPC → bấm dòng tên Q → Continue(1) → Complete(0) → đóng. Trong 5 s phải thấy Q đã trả, không thì thử lại tối đa 2 lần rồi Stop.
4. B3 nhận Q (KHONG_CO + có tích Nhận): Snapshot → nói NPC → bấm dòng theo script 50100 (Q1) / 50101 (Q2) / 50102 (Q3), không có script đó thì theo chữ → Accept → đóng. KHÔNG bấm dòng loại 10 / "vào". Trong 5 s phải có Q mới; không có thì đánh dấu hết lượt Q đó, log lời NPC. Hết lượt cả 3 Q thì Stop("Q12_HET_LUOT").
5. NPC: Q1 và Q3 là Tiền Hoành Vũ (62,162). Q2 là Hoa Kiếm Vũ hoặc Hoa Kiếm Ảnh (251,108). Khớp tên không dấu hoặc NPC đứng trong 3 ô quanh toạ độ. Lần đầu nói với mỗi NPC thì log mọi dòng (kind/script/opt/chữ).
6. GUI: 3 ô Q1/Q2/Q3, cộng 2 ô "Tự nhận Q" và "Tự trả Q". Đẩy `ModQ12.Config.Q1/Q2/Q3/Nhan/Tra/CheDo` xuống game. StopQuestBox thêm Q3.

## Cuối cùng
Ở cuối `.ai/briefs/Q12_02_changelog.md`, dưới tiêu đề `## BÁO CÁO AGY`, ghi tóm tắt các thay đổi (hàm và dòng) và mục "CÂU HỎI CHO CLAUDE" (nếu có).
