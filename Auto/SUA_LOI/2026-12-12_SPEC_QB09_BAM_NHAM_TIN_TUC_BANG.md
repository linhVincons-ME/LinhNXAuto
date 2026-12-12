# SPEC cho agy: Q bang bấm nhầm dòng chức năng bang ở NPC giao Q (tự mở "Tin tức tỉ mỉ Bang Hội")
Claude phân tích 12/12 09:1x (giờ VN). Sandy duyệt viết spec 09:14. agy code. Changelog mục mới **45e (QB-9)**.
Lua 5.0.1 (không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`; không `L[`; chuỗi không có `\`). Mọi bấm vẫn qua hàm game `QuestFrameOptionClicked` (KL3DUI.NpcClick), không thêm gói tin.

## Hiện tượng
Thi thoảng game tự mở cửa sổ "Tin tức tỉ mỉ Bang Hội" (bang AKASUKI, thành langda/Tây Hồ = bang + thành của chính nhân vật).
Cửa sổ có nút "Thoát" (nghi là rời bang) => nguy hiểm nếu có ai/bước nào bấm nhầm.

## Nguyên nhân (đã kiểm)
- Core DLL / Lua không gọi hàm bang (`AskGuildDetailInfo`, `ToggleGuildDetailInfo`...), không gửi phím (`KL3DMemory.SendKey` không ai gọi).
  => cửa sổ là server trả về sau một cú bấm dòng hội thoại NPC.
- `lua/modules/mod_q_bang.lua` bấm mù ở NPC giao Q (Trịnh Vô Danh 100,55; Đông Phù Dung 148,96; Mộc Dịch; ...):
  - `ClickAll()` (dòng 311) bấm MỌI dòng; `ClickKind(1)` / `ClickAllKind(1|3)` bấm theo loại; `ClickName()` khớp từ khoá ngắn
    (`"ây dựng"`, `"nghiên cứu"`, `"công trình"`...) => trúng dòng chức năng như "Xây dựng hiện tại", "Nghiên cứu", "Phương pháp chế tạo công trình".
  - `SafeOpt()` chỉ chặn vài chữ ("thành thị", "rời bang"...). Dòng hiện dạng mã `#{BHSJ_081014_05}`, `#{BHCS_...}` lọt qua hết.
- Bằng chứng log `bin/logs/Auto_2026-12-11.log` 23:49:12–23:50:41 (Hà Nhi, Trịnh Vô Danh):
  "sau khi bam dong Q Xây Dựng" => game trả "Trong bang hình như không có xây dựng cái gì."; Q Nghiên Cứu => "...không có nghiên cứu cái gì."
  = đúng 2 ô "Xây dựng hiện tại" / "Nghiên cứu" của cửa sổ tin tức bang => Auto đã bấm vào dòng xem thông tin bang.
- Menu Đông Phù Dung (log 12/12 00:09–00:15): dòng Q là `3:600024..600027/-1:Nhiệm vụ khuếch trương`; các dòng còn lại là chức năng bang
  (`6:600046/4:#{BHSJ_081014_05}`, `11:805013/1..2`, `7:805013/3`, `6:805013/4..6` "Tạo đại cờ", "Tu luyện phòng ngự", "Xây dựng tháp kiếm cao cấp").
  `GiverAll(... "HO_TONG_DE_TU", true)` chạy `ClickName → ClickKind(1) → ClickAll` => khi hộp còn ở menu chính là bấm hết các dòng này.
- "Thi thoảng" vì: có dòng Q thì ClickName bấm đúng, hộp chuyển trang Q, các bước sau vô hại. Không có dòng Q (hết lượt, đọc sổ sai, hộp chưa đổi trang
  sau 1 s) thì các bước mù rơi vào menu chính.

## Sửa

### Q1. Bộ lọc dòng "an toàn ở NPC giao Q" (thay SafeOpt cho NPC giao Q)
Thêm hàm `IsQuestLine(o, chu)` dùng chung. Một dòng chỉ được bấm ở NPC giao Q khi thoả MỘT trong:
1. `o.script` nằm trong dải script Q bang **600000–600999** (log: 600024..600027, 600025 "Vào trường" loại 10, 600036 Xây dựng nhiệm vụ);
2. chữ của dòng (GL) có `"nhiệm vụ"` VÀ khớp `chu.keys` (hoặc `chu.ms`);
3. dòng loại 10 (`Vào trường`/vào phó bản Q) khi đang làm Q Khuếch Trương.
Và KHÔNG bao giờ bấm khi:
- `o.script` là script chức năng thành/bang: **805009** (Trịnh Vô Danh), **805013** (Đông Phù Dung), **805012** (thương nhân), 181000 (tiền trang),
  18032 (cổng thành) — trừ đúng các chỗ đã có mã riêng (ExitCity dùng 805009/11/27/28/29, Tôn Tiến Bảo dùng 181000/4) giữ nguyên;
- chữ dòng bắt đầu bằng `#{` (mã chuỗi chưa dịch) mà script không thuộc dải 600000–600999;
- chữ có "thông tin", "tin tức", "hiện tại", "phương pháp", "giới thiệu", "tạo đại cờ", "tu luyện", "tháp", "thăng cấp", "rời", "giải tán", "thoát"
  (thêm vào danh sách chặn của SafeOpt hiện có).
600046/4 (`#{BHSJ_081014_05}`): script 600046 nằm trong dải 600xxx nhưng lựa chọn 4 không phải dòng Q (log: luôn có ở menu chính, loại 6).
=> Quy tắc 1 chỉ nhận khi `o.opt == -1` HOẶC loại dòng `o.t` là 3/10 (đúng dạng dòng Q trong log). Ghi rõ trong chú thích.

### Q2. Thay các chỗ bấm mù ở NPC giao Q
Trong `mod_q_bang.lua`, ở các luồng đang đứng tại NPC giao Q (`Cycle`, `TurnIn`, `GiverAll`, nhánh None dòng ~1503):
- `ClickName(chu)`: bỏ 2 nhánh dự phòng không có "nhiệm vụ"; chỉ bấm dòng thoả `IsQuestLine`.
- `ClickKind(1)`, `ClickKind(2)`, `ClickKind(3)`, `ClickAllKind(1|3)`, `ClickAll()` khi hộp đang là của NPC giao Q: đổi thành bản có lọc
  (`ClickKindQ(k, chu)`, `ClickAllQ(chu)`) = chỉ bấm dòng vừa thoả loại k vừa thoả `IsQuestLine` HOẶC dòng thuộc trang Q
  (trang Q = hộp không còn dòng script 805xxx nào; khi đó giữ cách cũ vì các dòng trang Q là Tiếp/Hoàn thành/Nhận).
- Cách nhận biết "đang ở menu chính của NPC giao Q": trong `Options()` còn ít nhất 1 dòng script 805009/805013/805012 hoặc dòng loại 6/7/11.
  Đang ở menu chính mà không có dòng Q nào => KHÔNG bấm gì, log 1 lần (Q3), đóng hộp, để `CountMiss` xử lý như nhận hụt.
- Các chỗ `ClickAll()` ở phó bản / NPC điểm (dòng ~1103, ~1560, ~1828) không phải NPC giao Q trong thành: vẫn thêm chặn script 805xxx và chữ `#{` để an toàn,
  còn lại giữ nguyên.

### Q3. Log để dò (mỗi NPC 1 lần / phiên)
- Lần đầu mở hộp của mỗi NPC giao Q trong phiên: `LogOptions("menu NPC giao Q " .. chu.npc)` (đủ i:t:script/opt:chữ).
- Khi bỏ qua vì không có dòng Q: `Log("Q bang: " .. chu.ten .. " - menu chính không có dòng Q, không bấm thử, đóng hộp.")`.
- Khi một dòng bị chặn bởi Q1 mà trước đây sẽ bị bấm: log 1 lần `"Q bang: chặn bấm dòng chức năng bang: <script>/<opt>:<chữ>"`.

### Q4. Đóng cửa sổ tin tức bang nếu đã lỡ mở (phòng hờ)
- Trong vòng Step của Q bang: nếu khung tin tức bang đang hiện thì ẩn bằng `this:Hide()` của khung, KHÔNG bấm nút nào trong khung (nhất là "Thoát").
- Tên khung: dò trong `_G` các bảng `*_Env` có "Guild" + "Detail"/"Info" (ví dụ dự kiến `GuildDetailInfo_Env`, chưa xác nhận) bằng `EnvVisible` sẵn có trong
  kl3d_ui_helpers. Không tìm thấy thì bỏ qua Q4 (Q1–Q3 là phần chính). Log tên khung tìm được 1 lần.

## Không làm
- Không đổi luồng ExitCity / Tôn Tiến Bảo / dịch trạm (đã bấm theo script/opt cụ thể).
- Không gọi hàm bang của game, không gửi gói tin mới.

## Kiểm thử
1. `luac -p` + quét luật Lua 5.0.1; nạp trong game (io.open + loadstring) không lỗi.
2. Chạy Q bang 2 nhân vật (Hà Nhi, Tiểu Linh) ≥ 1 giờ: không còn cửa sổ "Tin tức tỉ mỉ Bang Hội"; log không còn câu
   "Trong bang hình như không có xây dựng/nghiên cứu cái gì".
3. Nhận/trả Q Xây Dựng, Nghiên Cứu, Khuếch Trương, Thương Nghiệp vẫn chạy như cũ (log "bam dong ten Q: co", vào trường Khuếch Trương bằng dòng loại 10).
4. Khi hết lượt Q: log "menu chính không có dòng Q, không bấm thử, đóng hộp", chữ đó bị tính hụt và chuyển chữ sau, không bấm dòng chức năng.
5. Gửi Claude log menu NPC giao Q (Q3) để review lần sau.
