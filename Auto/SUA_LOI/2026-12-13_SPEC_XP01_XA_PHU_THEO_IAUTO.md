# SPEC XP-01: Xa phu chọn dòng cố định theo iAuto, bỏ bước "học", bỏ Lâu Lan

- Ngày: 2026-12-13 (Claude phân tích, agy code). **Sandy duyệt 13/12 18:23.**
- Mục changelog: **45k** (45l đã dành cho QB-12, PHU-01 lấy 45m)
- Nhánh gốc: main (94f6012 trở về sau)
- Phạm vi: chỉ `lua/gauto_adapter.lua` (+ 1 dòng changelog). Không đụng GUI, không đụng phần phù (phù là việc riêng, cần dò offset vật phẩm trong Core trước).

## 1. Hiện trạng (đã kiểm tra 13/12)

- Ô GUI "Dùng Xa phu (tốn tiền)" (`MainForm.cs:1250`, `_cboxQBXaPhu`, mặc định tắt) → `c.XaPhu` → `GAutoAdapter.Config.UseXaPhu` (`kl3d_auto_main.lua:40-41`, chỉ khi Q bang bật).
- Log 09/12, 12/12, 13/12: **0 lần** dùng Xa phu. Tính năng chưa từng chạy trong game.
- `XA_PHU_DEST` trống, nên `LearnXaPhu` (`gauto_adapter.lua:~1386`) nói chuyện NPC rồi dò tên map theo chuỗi con trong từng dòng để "học" cạnh `xp`. Lỗi:
  - (b) Không chờ hộp thoại sau khi nói chuyện (UseDichTram có chờ `talkAt` 8 s). Hộp mở chậm thì nói lại liên tục làm đóng hộp. Sau 3 lần thì `learned = {}`, lặng lẽ bỏ Xa phu cho thành đó.
  - (d) Dò chuỗi con trên mọi `KLMapGraph.Scenes`, dễ nhận nhầm map.

## 2. Dữ liệu thật trong game (ảnh Sandy 13/12)

Cả 3 Xa phu đều mở thẳng danh sách ở cấp 1, **không có menu con**. Nút: Nhận / Tiếp / Cự tuyệt.

| Thành | NPC | Dòng 1 | Dòng 2 | Dòng 3 | Dòng 4 | Dòng 5 | Dòng 6 |
|---|---|---|---|---|---|---|---|
| Lạc Dương | Xa Truyền Nghĩa | Tô Châu | Đại Lý | Lâu Lan | Nam Hải | Nam Chiêu | Trường Bạch Sơn |
| Tô Châu | Xa Truyền An (239,157) | Lạc Dương | Đại Lý | Lâu Lan | Nam Hải | Nam Chiêu | Trường Bạch Sơn |
| Đại Lý | Xa Truyền Chí (248,105) | Lạc Dương | Tô Châu | Lâu Lan | Nam Hải | Nam Chiêu | Trường Bạch Sơn |

**Sandy (13/12 15:45): Lâu Lan là điểm riêng của bản Kiếm Long, không phải lỗi. Xa phu KHÔNG BAO GIỜ bấm dòng Lâu Lan.**

Đối chiếu iAuto (`Class106.cs:14181-14247`, `Class531.cs:315-404`): iAuto chỉ đi Xa phu tới 3 vùng xa (opt 4 = vùng Nam Hải, 5 = vùng Nam Chiêu, 6 = vùng Trường Bạch Sơn), từ 3 thành chính, chọn dòng theo mã `(400956/400957/400958, opt)` rồi bấm "Đồng ý". Không có bước học, không kiểm tra tiền. Đi giữa 3 thành thì iAuto dùng đường khác (máy chủ), không dùng Xa phu.

## 3. Yêu cầu sửa

### 3.1 Bảng cố định thay cho bước học
```lua
-- Xa phu chi di 3 vung xa (theo iAuto). KHONG BAO GIO bam Lau Lan (Sandy 13/12).
GAutoAdapter.XA_PHU_LINES = { "Nam Hải", "Nam Chiêu", "Trường Bạch Sơn" }
GAutoAdapter.XA_PHU_SKIP  = { "Lâu Lan" }
```
- Lúc nạp (hoặc lần đầu cần), với mỗi tên trong `XA_PHU_LINES`, tìm scene trong `KLMapGraph.Scenes` có tên **bằng đúng** (so sau khi trim, không dấu cách thừa) → thêm cạnh `xp` từ scene 0/1/2 (Lạc Dương/Tô Châu/Đại Lý) tới scene đó, NPC theo bảng `XA_PHU` (dòng ~127). Không tìm thấy tên nào thì ghi 1 dòng log `Xa phu: khong tim thay map '<ten>' trong KLMapGraph` và bỏ dòng đó.
- **Không** thêm cạnh `xp` giữa 3 thành chính (đã có dịch trạm, rẻ hơn).
- Bỏ hẳn `LearnXaPhu` và trạng thái học (`XP_MO`, `learned`…). Giữ lại code cũ dưới dạng chú thích kèm ghi chú "bo theo XP-01 45k, thay bang XA_PHU_LINES" (quy tắc 12/12: không xoá thẳng phần liên quan chức năng).

### 3.2 Chọn dòng khi đi thật
- Trong `UseDichTram` (nhánh cạnh `xp`): chọn dòng có text sau khi trim **bằng đúng** tên map đích. Không dùng chuỗi con, không đếm vị trí dòng.
- Bất kỳ dòng nào chứa một tên trong `XA_PHU_SKIP` thì không bao giờ được bấm, kể cả khi khớp.
- Giữ nguyên phần chờ hộp thoại 8 s, `DoConfirm`, chờ đổi map 10 s, bấm 2 lần không đổi map thì `DtNext` (log "thieu tien? dang chien dau?") và bỏ cạnh như hiện tại.
- Lần đầu mở hộp Xa phu ở mỗi thành: ghi log 1 lần các dòng dạng `Xa phu <NPC>: dong i '<text>' script=<s> opt=<o>` (dùng `DtLogOptions` sẵn có). Mục đích: lưu mã thật để sau này có thể chuyển sang bấm theo mã như iAuto.

### 3.3 Khi nào dùng
- Giữ như hiện tại: chỉ khi ô "Dùng Xa phu" bật và đang chạy Q bang. Cạnh `xp` xếp sau cổng và dịch trạm (chi phí cao) như cũ.
- Không xuống ngựa khi nói chuyện Xa phu (quy tắc 06/12, khớp iAuto).

## 4. Kiểm tra

1. Lua 5.0.1: không `#`, `%`, `gmatch`; dùng `table.getn`, `string.gfind`. Kiểm tra tĩnh 0 lỗi.
2. Mock: hộp 6 dòng như bảng mục 2, đích "Nam Chiêu" → bấm dòng 5; đích "Lâu Lan" → không bấm gì, bỏ cạnh; đích "Nam Hải" khi có dòng giả "Nam Hải Cổ Đảo" → không khớp dòng giả.
3. Trong game (Sandy): bật ô Xa phu cho 1 nhân vật, chạy Q bang có điểm ở vùng Nam Hải/Nam Chiêu/Trường Bạch Sơn. Log cần thấy dòng `Xa phu ... script= opt=` và dòng bấm đúng tên rồi đổi map.
