# PHÂN TÍCH: ô "Kinh Mạch Nghịch Hành" (KMNH) và cách áp dụng cho LinhNXAuto

- Ngày: 2026-12-18. Hỏi: Sandy 16:56. Phân tích: Claude (chỉ đọc, chưa code, chờ duyệt).

## 1. KMNH là gì
Không phải nhiệm vụ: đó là **kỹ năng phái Tinh Túc**, DefineID **447** (nguồn: `SkillTemplate_V1.txt` / `SkillData_V1.txt` server TLBB cùng gốc; danh sách kỹ năng trong `bin/KL3DAuto.ini` của Kiếm Long cũng có `S:447 Kinh Mạch Nghịch Hành`, cạnh 446 Thủy Độn, 448 Ngọc Toái Côn Cương...).

| Mục | Nội dung |
|---|---|
| Tác dụng | Đổi máu lấy khí: cấp 1 mất 40 máu được 100 khí, cấp 2 mất 80 được 200..., "giải thoát nhanh" (dùng như công cụ nhanh) |
| Điều kiện | **Chỉ dùng được khi đang ở trạng thái Thủy Độn** (kỹ năng 446, tư thế biến hình của Tinh Túc) |
| Hồi chiêu | khoảng 1,2 s (cột 1200 trong SkillData) |

## 2. Hiện trạng
- **LinhNXAuto (KiemLongAuto)**: không có ô KMNH trên tab nào, không có code riêng. Người dùng chỉ có thể tự thêm `S:447` vào danh sách chiêu đánh, khi đó auto tung nó như chiêu đánh, không theo máu/khí, và tung trượt khi không ở Thủy Độn.
- **iAuto**: không có tùy chọn KMNH (tìm toàn bộ mã nguồn, resx: không thấy).
- **GAuto** (bản crack, chỉ có chuỗi): có cài đặt `optKinhMachNghichHanh` = "Dùng KMNH hay không", nằm cạnh "Kéo đội phụ bản" và "Sử dụng F1". Phần logic nằm trong .NET bị làm rối, máy không có trình dịch ngược .NET nên chưa đọc được; quy tắc dự án cũng không cho chép code crack, chỉ viết lại hành vi.

## 3. Đề xuất cho LinhNXAuto (chờ Sandy duyệt)
1. Ô mới **"Kinh Mạch Nghịch Hành (Tinh Túc)"** + 2 ô số **"khí < X %"** (mặc định 40) và **"máu > Y %"** (mặc định 60), đặt CUỐI nhóm Hồi phục HP/MP, lưu theo từng nhân vật, mặc định TẮT.
2. Lua mới `KL3DUI.KMNHStep(mpBelow, hpAbove, nowMs)` trong `kl3d_ui_helpers.lua`, gọi ở cùng chỗ GUI đang gọi hồi khí:
   - bỏ qua khi chết, đang mở hội thoại NPC / cửa hàng, chưa học 447;
   - khi `MpPct() < X` và `HpPct() > Y` và đã qua 2 s từ lần trước: `KL3DUI.CastSkillKey("S:447")` (dùng hành động kỹ năng của chính game, giống bấm chuột, không gửi gói);
   - 2 lần liền tung mà khí không tăng: coi như chưa ở Thủy Độn, nghỉ 30 s, log 1 lần "[KMNH][tên] cần trạng thái Thủy Độn".
   - KMNH chạy TRƯỚC uống bình khí, để đỡ tốn bình.
3. Không tự bật Thủy Độn (446) ở bước đầu: đó là đổi tư thế chiến đấu, bật/tắt nhầm sẽ đổi chiêu đánh. Nếu Sandy muốn, làm bước 2: nếu không ở Thủy Độn thì tung 446 một lần (cần biết cách đọc trạng thái, xem mục 4).

## 4. Cần Sandy
- Nhân vật dùng có phải Tinh Túc, và có luôn đứng ở Thủy Độn khi đánh không?
- Ngưỡng mặc định khí/máu bao nhiêu?
- Có muốn auto tự bật Thủy Độn khi chưa bật không? Nếu có: bật Thủy Độn rồi gửi log danh sách buff (dòng `[Buff]` sẽ thêm khi làm) để lấy mã trạng thái.

## 5. Rủi ro
- Tung khi máu thấp sẽ tự làm mất máu: có ngưỡng máu > Y % chặn.
- Trong phó bản/PK đổi máu lấy khí có thể nguy hiểm: ô mặc định tắt.
