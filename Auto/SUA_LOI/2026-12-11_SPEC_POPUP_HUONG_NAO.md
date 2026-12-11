# Đặc tả cho agy: nút "Hướng nào?" mở pop-up ghi rõ lộ trình chi tiết (11/12/2026)

Yêu cầu (Sandy, 00:10): bấm "Hướng nào?" ở tab Thương nhân thì hiện một cửa sổ ghi rõ từng bước của lộ trình.

## Hiện trạng
- `MainForm.cs` dòng ~866–873 (`btnHuong.Click`) gọi `GAutoAdapter.DescribePath(home, friend)` rồi chỉ `AppendLog` 1 dòng gộp kiểu `"A(x,y)->B | B(x,y)->C"`. Đọc rất khó.
- `gauto_adapter.lua`, `GAutoAdapter.DescribePath` (khoảng dòng 1310) có 2 thiếu sót:
  - Chỉ trả `mapname(x,y)->tomapname`, không có loại cổng (đi bộ / NPC / cổng ra thành bang) và không có tên NPC.
  - **Sai lộ trình thật khi Thương nhân chưa bật:** `FindPathBetweenMaps` gọi `GAutoAdapter.IsTrader()` (dòng 160, = `ModThuongNhan.Config.Enabled`) để chặn NPC truyền tống. Bấm "Hướng nào?" lúc chưa chạy thì Auto tính đường có NPC truyền tống, khác đường Thương nhân sẽ đi.

## Phần Lua (`lua/gauto_adapter.lua`, không cần build, Auto tự nạp lại)
1. Thêm cờ ép chế độ Thương nhân:
   - Ngay đầu `GAutoAdapter.IsTrader()`: `if GAutoAdapter._forceTrader then return true end`.
2. Thêm hàm mới, giữ nguyên `DescribePath` cũ cho chỗ khác dùng: `GAutoAdapter.DescribePathEx(fromId, toId, asTrader)`.
   - Lưu `old = GAutoAdapter._forceTrader`, đặt `GAutoAdapter._forceTrader = asTrader and true or nil`, gọi `FindPathBetweenMaps` trong `pcall`, rồi trả lại `_forceTrader = old` (kể cả khi lỗi).
   - Trả về chuỗi, mỗi dòng 1 bước, ngăn dòng bằng `string.char(10)` (luật dự án: không dùng `\` trong chuỗi).
   - Mỗi dòng có 9 trường cách nhau bằng `|`: `stt|mapid|mapname|kieu|ghichu|x|y|tomapid|tomapname`.
   - `kieu` lấy theo `e.gatetype`:

     | `e.gatetype` | `kieu` |
     |---|---|
     | `kl` | `Đi bộ qua cổng` |
     | `npc` | `NPC truyền tống` |
     | `dt` | `Dịch trạm` |
     | `mp` | `NPC môn phái` |
     | `xp` | `Xa phu` |
     | khác | `tostring(e.gatetype)` |

   - `ghichu` = `e.label` nếu có, ví dụ "Cong ra thanh bang". Với `npc` thì thêm tên NPC nếu cạnh có, ví dụ `e.npcname`. agy kiểm tra trường thật trong `GAutoSpecs.AutoPaths`.
   - Bỏ ký tự `|` và xuống dòng khỏi tên map / ghi chú (`string.gsub`). Đổi chữ UTF-8 sang mã game bằng `KL3DUI.ToGame`, giống cách `GAutoAdapter.Log` đang in "Lo trinh" ra đúng font. Kiểm tra lại cách GUI giải mã `QueryLua`.
   - Trường hợp đặc biệt:
     - không có đường: trả `NO_PATH`;
     - đang ở map đích: trả `SAME`;
     - mã map âm: trả `BAD`.
3. Lua 5.0.1: dùng `table.getn`, `string.format`; không dùng `#`, `%`, `...`.

## Phần GUI (`src/KL3DAuto.Gui/MainForm.cs`, cần build lại)
Thay thân `btnHuong.Click`:
1. Giữ kiểm tra `acc == null || !EnsureAutoLuaLoaded(acc)` như cũ.
2. Gọi 2 lần `QueryLua("__KL3D_OUT = GAutoAdapter.DescribePathEx(home, friend, true)")` và `(friend, home, true)`.
   - Nếu `GetSceneID()` hiện tại khác cả home lẫn friend, gọi thêm lần thứ 3 từ map đang đứng tới thành bắt đầu theo chiều hiện tại (ĐI thì về home, VỀ thì về friend). Lấy chiều từ `ModThuongNhan.GuiInfo()`.
3. Hiện một `Form` riêng, không dùng `MessageBox`, để còn sao chép được:
   - Tiêu đề: `Lộ trình Thương nhân - <tên nhân vật>`. Kích thước khoảng 640x420, `FormBorderStyle.FixedDialog`, `StartPosition.CenterParent`.
   - Dòng đầu (Label): `Thành mình: <id> → Thành bạn: <id>`, kèm dòng ghi "Chế độ Thương nhân: không dùng dịch trạm / NPC truyền tống (trừ cổng thành bang)".
   - `TabControl` 2 hoặc 3 tab: **Chiều ĐI**, **Chiều VỀ**, và **Từ chỗ đang đứng** nếu có.
   - Mỗi tab có `ListView` (`View.Details`, `FullRowSelect`) với các cột: `Bước | Đang ở map | Cách đi | Tọa độ cổng/NPC | Sang map | Ghi chú`.
   - Dưới bảng: `Tổng: N bước`.
   - Khi nhận `NO_PATH`, `SAME` hoặc `BAD`, hiện 1 dòng chữ rõ ràng: "Không có đường đi giữa 2 map này", "Đang ở map đích" hoặc "Chưa nhập ID thành bang".
   - 2 nút: **Sao chép** (chép toàn bộ lộ trình dạng chữ, mỗi bước 1 dòng, vào `Clipboard`) và **Đóng**.
4. Vẫn `AppendLog` 1 dòng tóm tắt như cũ (`Đường đi ĐI: N bước, VỀ: M bước`) để log còn dấu vết.
5. Không thêm ô cấu hình mới vào tab, nên không ảnh hưởng thứ tự `.ini`.

## Kiểm tra sau khi làm
- `luac -p` và quét luật Lua 5.0; `Build_Auto.bat` chạy sau khi tắt Auto, 0 lỗi.
- Trong game:
  - Với home 295, friend 279: tab ĐI phải khớp dòng log "Lo trinh" lúc 23:22:00, là `295(100,157)->18 | 18(264,286)->0 | 0(159,287)->3 | 3(286,247)->4 | 4(215,281)->1 | 1(182,287)->30 | 30(261,231)->279` (7 bước).
  - Bấm khi Thương nhân đang tắt cũng phải ra đúng 7 bước đó.
- Ghi mục mới vào `THAY_DOI_VA_SUA_LOI.md`.
