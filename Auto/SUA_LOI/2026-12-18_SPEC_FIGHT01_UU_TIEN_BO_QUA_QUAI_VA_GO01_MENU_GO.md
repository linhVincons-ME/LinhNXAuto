# SPEC FIGHT-01 (Ưu tiên / Bỏ qua quái) + GO-01 (menu Go tự khai điểm đến)

- Ngày: 18/12/2026. Người viết: Claude. Người sửa: agy. Changelog: **46g** (FIGHT-01), **46h** (GO-01).
- Nguồn: `SUA_LOI/2026-12-18_PHANTICH_SO_SANH_IAUTO_KIEMLONG.md` (mục Config "Ưu Tiên / Bỏ Qua", mục đi lại "menu Go"). Sandy chọn làm nhóm này sau khi sửa xong 46f (thẻ quyết định 18/12 14:56).
- Không cần dò game mới: dùng hàm Core đã có `KL3D_ListMobs`, `KL3D_MainTargetNpc` (dllmain.cpp, QB-12) và `Player:TalkToNpc` (cách nhắm quái đang dùng ở chế độ ->Tên), `GAutoAdapter.MoveTo` / `GoToMap`.

## FIGHT-01: danh sách quái Ưu tiên / Bỏ qua khi Đánh quái

### Hành vi
- Áp dụng cho **Đánh quái của tab Tổng hợp** (`KL3DUI.FightStep`), cả chế độ Tự do và ->Tên. Không đụng phần đánh của module (Q bang, BTĐ, ...) vì chúng có bộ lọc riêng.
- Mỗi nhân vật 2 danh sách tên (mỗi dòng một tên, so khớp **chứa chuỗi, không phân biệt hoa thường**, theo cách `KL3DUI.GL` đang dùng):
  - **Ưu tiên**: trong phạm vi `Tâm đánh` có quái khớp danh sách thì nhắm nó trước (gần nhất trong các con khớp).
  - **Bỏ qua**: không bao giờ nhắm; nếu mục tiêu chính của game (`KL3D_MainTargetNpc`) là quái bỏ qua thì đổi sang quái khác.
- Chế độ Tự do (auto-train của game), mỗi lần `FightStep` (khoảng 1 s):
  1. Đọc `KL3D_ListMobs` (bỏ quái chết: `flag ~= 0` hoặc `hp == 0`), lọc trong phạm vi `Tâm đánh` quanh nhân vật, bỏ quái thuộc Bỏ qua.
  2. Có quái Ưu tiên và mục tiêu chính hiện tại không phải quái Ưu tiên → `Player:TalkToNpc(sid)` con Ưu tiên gần nhất (tối đa 1 lần / 1,5 s, khoá `Ready("prio", ...)`), auto-train của game vẫn bật.
  3. Mục tiêu chính là quái Bỏ qua → nhắm con không-bỏ-qua gần nhất (cũng 1 lần / 1,5 s); không còn con nào thì `SetAutoTrain(false)` và trả `TIM_QUAI` (đứng chờ, không đánh quái bỏ qua).
  4. Không có `KL3D_ListMobs` (Core cũ) → bỏ qua tính năng, ghi 1 lần log `FIGHT-01: Core chua co KL3D_ListMobs, bo qua Uu tien/Bo qua`, đánh như cũ.
- Chế độ ->Tên: giữ như cũ, chỉ thêm: con tìm được mà thuộc Bỏ qua thì coi như không thấy.
- Cả 2 danh sách rỗng → hành vi **giống hệt** hiện tại (không đọc ListMobs, không đổi mục tiêu).

### GUI
- Nút `Ưu tiên/Bỏ qua...` trên tab Tổng hợp (đặt chỗ trống gần hàng `Tự do / ->Tên`, thêm vào **cuối** `tab.Controls` để không lệch chỉ số ô .ini cũ). Bấm mở hộp thoại nhỏ: 2 ô nhiều dòng `Ưu tiên` và `Bỏ qua`, nút `Lưu` / `Huỷ`.
- Lưu theo nhân vật trong `acc.Settings` với khoá `list.mobPriority` và `list.mobIgnore` (cùng kiểu `list.attackSkills`), ngăn bởi `|` khi gửi sang Lua. Chú thích nút ghi số dòng, ví dụ `Ưu tiên 2 / Bỏ qua 1`.
- Truyền sang Lua: thêm 2 tham số cuối cho `KL3DUI.FightStep(..., onlyPet, prioCsv, ignoreCsv)` (tham số thiếu = rỗng, nên bản Lua mới vẫn chạy với GUI cũ và ngược lại).

### Log
- Khi đổi mục tiêu: `[<tên>] Ưu tiên: nhắm <tên quái>` / `[<tên>] Bỏ qua <tên quái>, đổi sang <tên quái khác>`; mỗi loại tối đa 1 dòng / 10 s (đặt cờ trong Lua `KL3DUI._fightLog`, C# đọc rồi xoá như `ModKyNangSong._evLog`).

### Kiểm tra
- 2 danh sách rỗng: đánh như cũ (so log trạng thái TRAIN / TIM_QUAI).
- Ưu tiên 1 tên có ở bãi: nhân vật bỏ con đang đánh dở để sang con Ưu tiên khi nó vào Tâm đánh.
- Bỏ qua tên của con game tự nhắm: nhân vật đổi sang con khác trong ≤ 2 s; bãi chỉ còn quái bỏ qua: đứng chờ, trạng thái TIM_QUAI.

## GO-01: menu Go (điểm đến người dùng tự khai)

### Hành vi
- Menu chính thêm mục **`Go`** ở **cuối** (sau `Help`).
- File `bin\KL3DAuto.Go.txt` (UTF-8), mỗi dòng `Tên hiển thị|mapId|x|y`; dòng trống hoặc bắt đầu `#` bỏ qua; dòng sai định dạng bỏ qua và ghi log 1 lần. Chưa có file thì tạo file mẫu chỉ có dòng chú thích hướng dẫn.
- Mỗi lần mở menu Go (sự kiện `DropDownOpening`) đọc lại file và dựng danh sách:
  - Các điểm đến (tên + `(map x,y)`).
  - Gạch ngăn, `Thêm vị trí hiện tại...` (hỏi tên, ghi thêm dòng với map/x/y hiện tại của nhân vật đang chọn), `Sửa danh sách...` (mở file bằng Notepad), `Dừng đi` (huỷ chuyến đang đi của nhân vật đang chọn).
- Bấm một điểm đến: áp dụng cho **nhân vật đang chọn** trong danh sách. Chỉ chạy khi nhân vật đó đang **Tạm dừng** (để không giành điều khiển với module); đang chạy auto thì ghi log `GO: hãy Tạm dừng nhân vật trước khi đi` và không làm gì.
- Đang đi: mỗi khoảng 1 s gọi `GAutoAdapter.MoveTo(x, y, mapId, nowMs)` (đã tự lo đổi map qua cổng / trạm); trả `ARRIVED` → log `GO: đã tới <tên>` và xoá chuyến. Quá **10 phút** → log `GO: quá 10 phút chưa tới <tên>, dừng` và xoá chuyến. Chết, mất kết nối, bật lại auto, đổi nhân vật → xoá chuyến (log 1 dòng).
- Trạng thái dòng nhân vật hiện `Go: <tên>` khi đang đi.

### Kiểm tra
- File không tồn tại → tạo mẫu, menu chỉ có 4 mục chức năng.
- Dòng sai (`abc|x|1|2`) bị bỏ qua, có 1 dòng log.
- Đi trong cùng map và sang map khác có cổng: tới nơi, log `đã tới`. Bấm `Dừng đi` giữa đường: dừng ngay.
- Đang chạy auto: không đi, có log nhắc Tạm dừng.
