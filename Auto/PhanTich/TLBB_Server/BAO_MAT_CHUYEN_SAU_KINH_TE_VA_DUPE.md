# Kiểm toán Chuyên sâu Bảo mật Kinh tế & Chống Nhân bản Vật phẩm (Server TLBB)

> Tài liệu kiểm toán phòng thủ dành cho người vận hành server (dựa trên dữ liệu quét tĩnh tại `security_audit_raw.json`). Không chứa mã khai thác.

---

## 1. Bề mặt tấn công từ `AllowableScriptFunc.txt` (Client -> Server `XSCRIPT`)
- Tệp `Server\Config\AllowableScriptFunc.txt` đang mở **`199` hàm Lua** cho phép Client gọi trực tiếp thông qua gói tin `XSCRIPT`.
- Qua phân tích tĩnh, **`58 / 199` hàm** có liên quan trực tiếp đến tiền tệ / vật phẩm (`AddMoney`, `YuanBao`, `ZengDian`, `MenpaiPoint`, `AddItem`):
  - **Nhóm KNB & Điểm tặng**: `888899` (`eprize.lua::BuyYuanbao`), `181000` (`oqianzhuang_yuanbao.lua::BuyYuanbao`), `181003` (`oqianzhuang_suishenyuanbao.lua::OnDefaultEvent`).
  - **Nhóm Điểm Môn Phái**: `229009` (`event_exchangeitembymenpaipoint.lua::ExchangeItemBymenpaipointFn`) cùng `34` script có thao tác `MenpaiPoint`.
  - **Nhóm Vàng & Giao dịch**: `311010` (`ecaoyun.lua::OnTrade`, `OnHaggleUp`, `OnHaggleDown`, `OnAcceptMission`), `311100` (`equiz.lua::AnswerQuestion`), `212104` / `212112`.
  - **Nhóm Vật phẩm / Khắc ngọc / Nhiệm vụ liên hoàn**: `800117` (`GemCarve.lua::OnGemCarve`), `229022` (`event_renwulian.lua`), `801016` (`imperial_examinations.lua`).
- **Rủi ro chung**: Phần lớn các hàm trong danh sách này không kiểm tra khoảng cách tới NPC (`has_dist_check = false`) và không kiểm tra trạng thái hợp lệ của giao diện (UI state), cho phép gửi yêu cầu từ bất kỳ bản đồ nào nếu máy chủ không kiểm tra phía server.

---

## 2. Phân tích từng nhóm rủi ro kinh tế & Double Item

### A. Lỗi nhân bản vật phẩm (Double Item) & Đổi đồ không mất nguyên liệu
1. **Sai thứ tự "Cộng trước — Trừ sau" (Critical)**
   - Bằng chứng trực tiếp tại `Public\Data\Script\myNew\event\ExchangeHuaYuanQa.lua`:
     - Dòng `125` gọi `LuaFnTryRecieveItem(...)` rồi dòng `128` mới gọi `LuaFnDelAvailableItem(...)`.
     - Dòng `172` gọi `LuaFnTryRecieveItem(...)` rồi dòng `178` mới gọi `LuaFnDelAvailableItem(...)`.
   - **Tác động**: Nếu việc xóa vật phẩm thất bại (vật phẩm đang bị khóa, đang đặt trên sạp/giao dịch, hoặc số lượng không đủ), người chơi vẫn đã nhận được phần thưởng.
   - **Cách vá chuẩn**: Luôn thực hiện theo thứ tự **Kiểm tra ô trống túi (`GetPropertyBagSpace`) -> Trừ nguyên liệu trước (`if LuaFnDelAvailableItem(...) ~= 1 then return end`) -> Sau đó mới gọi `TryRecieveItem`**.

2. **Bỏ qua giá trị trả về của `LuaFnDelAvailableItem` trên diện rộng (High)**
   - Kết quả quét toàn bộ `Public\Data\Script\`: phát hiện **`494` dòng gọi `LuaFnDelAvailableItem(...)` như một câu lệnh độc lập không kiểm tra kết quả trả về** (chi tiết trong `security_audit_raw.json`).
   - **Cách vá chuẩn**: Bọc toàn bộ lệnh trừ vật phẩm vào điều kiện kiểm tra kết quả trả về (`~= 1` thì hủy bỏ giao dịch/phần thưởng và ghi log cảnh báo).

3. **Rủi ro Rollback & Dupe qua `ShareMemory` (`ShareMemInfo.ini`) (Critical)**
   - `SMUInterval=1200000000` (~13.8 ngày) và `DATAInterval=900000000` (~10.4 ngày).
   - **Tác động**: Khi một nhân vật giao dịch/gửi thư vật phẩm sang nhân vật khác rồi tiến trình map bị crash trước khi ShareMemory đồng bộ xuống MySQL, một bên có thể đã lưu trạng thái mới còn bên kia bị rollback về trạng thái cũ -> sinh ra vật phẩm nhân đôi (dupe).
   - **Cách vá chuẩn**: Giảm chu kỳ flush ShareMemory về mức an toàn (vài phút), bật audit log giao dịch/mail và không tắt đột ngột tiến trình `Server` trước khi `ShareMemory` lưu xong.

### B. Lỗi Kim Nguyên Bảo (KNB), Điểm Tặng & Vàng
1. **NPC Test phát KNB/Điểm tặng/Vàng miễn phí (`myNew\obj\TestNPC.lua`, `970030`)**:
   - Có sẵn nhánh gọi `YuanBao(..., 500000)`, `ZengDian(..., 500000)`, `AddMoney(..., 50000000)`. Dù đang comment trong `Script.dat`, cần xóa hẳn file khỏi server vận hành.
2. **Tràn ngưỡng giới hạn tiêu KNB/ngày (`Server\Config\ConfigInfo.ini`)**:
   - `MaxDayCostYuanBao=4000000000` vượt ngưỡng tối đa `16777215` (`0xFFFFFF`) do chính chú thích trong file quy định. Cần chỉnh về `<= 16777215`.
3. **Phát thưởng theo sự kiện (`myNew\event\TOPChampion.lua`, `999997` & `GiftCode.lua`, `999998`)**:
   - `TOPChampion.lua` phát cùng lúc `AddMoney`, `YuanBao`, `ZengDian`, `TryRecieveItem`. Cần đảm bảo cờ `SetMissionFlag` được kiểm tra và đánh dấu **trước** khi gọi bất kỳ hàm cộng tiền/KNB nào (tránh lỗi race condition khi gửi 2 yêu cầu liên tiếp).
   - `GiftCode.lua` dùng `remove("./Var/GiftCode/" .. card)` cần kiểm tra nghiêm ngặt `card` chỉ gồm ký tự `[A-Za-z0-9]` (đúng 18 ký tự) và kiểm tra kết quả xóa file trước khi phát thưởng.

### C. Lỗi Điểm Môn Phái (`MenpaiPoint`)
- Toàn bộ server có **`34` script** thao tác `MenpaiPoint`, trong đó `229009` (`event_exchangeitembymenpaipoint.lua::ExchangeItemBymenpaipointFn`) được mở trực tiếp qua `AllowableScriptFunc.txt`.
- **Điểm cần rà soát khi vận hành**:
  - Kiểm tra tham số đầu vào (chỉ số vật phẩm, số lượng) phải là số nguyên dương nằm trong phạm vi bảng hợp lệ (chặn số âm, số `0`, hoặc số quá lớn gây tràn tích `cost * qty`).
  - Trừ điểm môn phái (`SetHumanMenpaiPoint` sau khi xác nhận `cur >= cost`) **trước** khi gọi `TryRecieveItem`.

---

## 3. Checklist khắc phục ưu tiên trước khi mở Server vận hành
1. Xóa `GMList.ini` mặc định (`54` GUID) và xóa file `TestNPC.lua`.
2. Đổi toàn bộ mật khẩu DB (`LoginInfo.ini`, `ShareMemInfo.ini`, `Billing\config.ini`), không dùng `root`.
3. Tắt `777777=\debug_hook.lua` trong `Script.dat`.
4. Chỉnh `MaxDayCostYuanBao <= 16777215` trong `ConfigInfo.ini` và giảm `SMUInterval`/`DATAInterval` trong `ShareMemInfo.ini`.
5. Vá thứ tự Trừ trước -> Cộng sau trong `ExchangeHuaYuanQa.lua`, kiểm tra input `[A-Za-z0-9]` trong `GiftCode.lua`, và rà soát toàn bộ `58` hàm kinh tế trong `AllowableScriptFunc.txt`.
6. Chặn tuyệt đối các cổng nội bộ (`3306`, `777`, `8880`, `12680`) trên firewall ngoài.
