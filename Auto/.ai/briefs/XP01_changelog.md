### 45k. [XP-01] Xa phu chọn dòng cố định theo iAuto, bỏ bước "học", không bấm Lâu Lan (`SUA_LOI/2026-12-13_SPEC_XP01_XA_PHU_THEO_IAUTO.md`, 13/12/2026)
- **Nguyên nhân:** `XA_PHU_DEST` trống nên `LearnXaPhu` phải nói chuyện NPC rồi dò tên map theo chuỗi con trên toàn bộ `KLMapGraph.Scenes` để "học" cạnh `xp`. Bước học không chờ hộp thoại (dễ nói lặp làm đóng hộp rồi lặng lẽ bỏ Xa phu sau 3 lần), dò chuỗi con dễ nhận nhầm map, và có nguy cơ bấm nhầm dòng **Lâu Lan** (điểm riêng bản Kiếm Long, Sandy yêu cầu không bao giờ bấm).
- **Sửa (`lua/gauto_adapter.lua`):**
  - **Hằng số & trạng thái (`XA_PHU_LINES`, `XA_PHU_SKIP`, `_xp`):** thêm `GAutoAdapter.XA_PHU_LINES = { "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }` và `GAutoAdapter.XA_PHU_SKIP = { "Lâu Lan" }` cạnh bảng `XA_PHU`; giữ `_xp` với `logged` (ghi log 1 lần/thành) và `missLogged` (ghi log 1 lần/tên map không thấy), chú thích bỏ dòng khởi tạo `_xp.learned` cũ.
  - **Tiện ích & log (`XpTrim`, `XpIsMainCity`, `XpIsSkipUtf8`, `XpIsSkipText`, `DtLogOptions`):** thêm hàm trim, kiểm tra 3 thành chính (`0/1/2`) và kiểm tra danh sách bỏ qua `XA_PHU_SKIP`; mở rộng `DtLogOptions(tag, perLine, optsArg)` giữ nguyên hành vi cũ khi gọi 1 tham số và hỗ trợ in từng dòng dạng `Xa phu <NPC>: dong <i> '<text>' script=<s> opt=<o>` khi `perLine = true`.
  - **`GAutoAdapter.XaPhuDest(city)`:** bỏ đọc `_xp.learned` (chú thích lại), tìm scene trong `KLMapGraph.Scenes` có tên **bằng đúng** (sau trim) từng tên trong `XA_PHU_LINES`; bỏ qua 3 thành chính (`0/1/2`) và các tên trong `XA_PHU_SKIP`; không tìm thấy tên nào thì log 1 lần `"Xa phu: khong tim thay map '<ten>' trong KLMapGraph"`. Vẫn cộng `XA_PHU_DEST[city]` điền tay (nếu có) nhưng cũng loại 3 thành chính và `XA_PHU_SKIP`. Cạnh `xp` trong `GetEdges` dùng trực tiếp `XaPhuDest` mới (giữ thứ tự sau cổng và dịch trạm).
  - **Bỏ bước học (`MoveTo`, `LearnXaPhu`):** chú thích toàn bộ hàm `GAutoAdapter.LearnXaPhu` và đoạn gọi trong `GAutoAdapter.MoveTo` kèm ghi chú `-- bo theo XP-01 45k, thay bang XA_PHU_LINES`.
  - **`GAutoAdapter.UseDichTram(hop, p, nowMs)` (nhánh `hop.gatetype == "xp"`):**
    - Lần đầu mở hộp Xa phu ở mỗi thành (khi có dòng): ghi log 1 lần từng dòng qua `DtLogOptions("Xa phu " .. GN(c.name), true, opts)`.
    - Chọn dòng có text sau khi trim **bằng đúng** tên map đích (`DtLow(XpTrim(o.text)) == DtLow(XpTrim(GN(rawDest)))`); mọi dòng chứa tên trong `XA_PHU_SKIP` không bao giờ được bấm kể cả khi khớp; không dò chuỗi con, không chọn theo vị trí, không bấm menu con `DT_MENU_KEYS`.
    - Giữ nguyên không xuống ngựa khi nói chuyện, chờ hộp thoại 8 s, `DoConfirm`, chờ đổi map 10 s, 2 lần không đổi map → `DtNext` và bỏ cạnh như cũ.
- **Kiểm tra:** Đã rà soát thủ công toàn bộ đoạn sửa theo chuẩn Lua 5.0.1 (không `#`, không toán tử `%`, không `gmatch`/`match`, không `select('#')`/`...`, không `s:method()`, dùng `table.getn`/`string.gsub`/`string.find`/`string.len`, khớp đủ `function`/`if`/`for`/`end`). Chưa chạy lệnh terminal theo yêu cầu; chờ kiểm tra mock (6 dòng như spec: đích "Nam Chiêu" bấm dòng 5, đích "Lâu Lan" không bấm và bỏ cạnh, đích "Nam Hải" không khớp "Nam Hải Cổ Đảo") và kiểm tra trong game thật (bật ô Xa phu, chạy Q bang đi vùng Nam Hải/Nam Chiêu/Trường Bạch Sơn).

## BÁO CÁO AGY

### Các thay đổi đã thực hiện
- `lua/gauto_adapter.lua`:
  - Dòng 125–135: thêm `GAutoAdapter.XA_PHU_LINES` (`{ "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }`) và `GAutoAdapter.XA_PHU_SKIP` (`{ "Lâu Lan" }`) cạnh `GAutoAdapter.XA_PHU`.
  - Dòng 149–152: chú thích dòng khởi tạo `GAutoAdapter._xp` cũ (`learned`, `lines`), đổi sang khởi tạo `logged` và `missLogged`.
  - Dòng 1076–1083 (`GAutoAdapter.MoveTo`): chú thích đoạn gọi `GAutoAdapter.LearnXaPhu` kèm `-- bo theo XP-01 45k, thay bang XA_PHU_LINES`.
  - Dòng 1206–1254: thêm các hàm cục bộ `XpTrim`, `XpIsMainCity`, `XpIsSkipUtf8`, `XpIsSkipText`; mở rộng `DtLogOptions(tag, perLine, optsArg)` để ghi log dạng `Xa phu <NPC>: dong <i> '<text>' script=<s> opt=<o>`.
  - Dòng 1370–1451 (`GAutoAdapter.UseDichTram`): tách riêng nhánh `hop.gatetype == "xp"` — log các dòng 1 lần mỗi thành qua `DtLogOptions`, so khớp bằng đúng tên map đích sau trim, chặn tuyệt đối `XA_PHU_SKIP`, không bấm menu con `DT_MENU_KEYS`, giữ nguyên cơ chế chờ 8 s / `DoConfirm` / chờ đổi map 10 s / `DtNext` / không xuống ngựa.
  - Dòng 1453–1487 (`GAutoAdapter.XaPhuDest`): viết lại theo `XA_PHU_LINES` (khớp đúng tên sau trim trong `KLMapGraph.Scenes`, log 1 lần khi thiếu map), giữ `XA_PHU_DEST` điền tay, luôn loại 3 thành chính (`0/1/2`) và `XA_PHU_SKIP`; chú thích lại dòng đọc `_xp.learned`.
  - Dòng 1489–1535 (`GAutoAdapter.LearnXaPhu`): chú thích lại toàn bộ hàm kèm `-- bo theo XP-01 45k, thay bang XA_PHU_LINES`.
- `.ai/briefs/XP01_changelog.md`: tạo mới mục changelog `45k` và báo cáo này (không chạm các file bị khoá theo brief).

### CÂU HỎI CHO CLAUDE
- Không có (mọi yêu cầu trong spec đã xử lý trọn vẹn trong `lua/gauto_adapter.lua`, không cần sửa file khác).
