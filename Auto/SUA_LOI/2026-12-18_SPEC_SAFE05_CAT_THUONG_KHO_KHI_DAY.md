# SPEC SAFE-05: Cất đồ vào thương khố khi đầy túi (2 bước: dò trước, code sau)

- Ngày: 2026-12-18. Người yêu cầu: Sandy ("Theo đề xuất", 18/12). Phân tích: Claude. Người code: agy.
- Mục changelog đề xuất: **46e** (đặt tạm).
- Nguồn đối chiếu: iAuto `Class106.cs:33780` (`method_451` Cất đồ), `Class527.cs:1361` (NPC thương khố theo thành), `Class576/572/577.cs`; dữ liệu game `REA/KiemLong/kl3d_strings.json`.

## 1. Hiện trạng
- Mình đã có "Đầy thùng về thành" / "Đầy - ngưng" (biến `goHomeBagFull` trong `TickAccount`) nhưng về thành rồi chỉ bán hoặc dừng, không cất.
- Game Kiếm Long có đủ phần thương khố: lớp `BankTable` (Lua) với `SaveMoneyToBank`, `GetMoneyFromBank`, `GetBankMoney`, `Bank::EnumItem`; gói `CGBankAddItem`, `CGBankRemoveItem`, `CGBankAcquireList`, `CGBankClose`; thông báo `GCBankAddItemHandler_Info_Item_Save_To_Bank_Ok`.
- Lua của game **không** có hàm cất từng món. Trong client TLBB gốc, khi cửa sổ thương khố đang mở, dùng (DoAction) một món trong túi thì C++ tự gửi `CGBankAddItem`.
- iAuto cất đồ: đi tới NPC thương khố của thành, nói chuyện, bấm dòng mở thương khố, rồi với mỗi món trong danh sách "Cất" gửi **gói tin byte thô**. Cách gửi này trái CLAUDE.md mục 2: **không chép**, chỉ lấy lộ trình và NPC.

NPC thương khố theo iAuto (bản private TLBB; scene Kiếm Long trùng TLBB nhưng **phải kiểm chứng trong game**):

| Thành (scene) | NPC | Toạ độ |
|---|---|---|
| Lạc Dương (0) | Vệ tiên sinh | 347,248 |
| Đại Lý (2) | Hầu bàn Chu | 203,177 |
| scene 246 | Hầu bàn Tống | 207,122 |

## 2. Bước 1: dò (agy làm trước, chưa thêm tính năng)
- [ ] Hàm chẩn đoán `KL3DUI.DiagBank()` (log, comment kèm cách bật lại theo quy tắc 12/12): tìm instance của `BankTable` (theo mẫu `XxxTable` lớp / `Xxx` instance như `City`), liệt kê hàm có thật; đọc `Bank_Env` có tồn tại không; khi Sandy đứng cạnh NPC thương khố và mở hộp thoại, log các dòng `DataPool:GetNPCEventList_Item` (text, script, option).
- [ ] Sandy mở thương khố bằng tay, Auto thử `DoAction` 1 món rẻ trong túi qua đường dùng vật phẩm đã tự hiệu chỉnh sẵn (Packet_Env). Log: số món trong túi trước/sau, có thông báo `Save_To_Bank_Ok` không.
- [ ] Ghi kết quả vào `SUA_LOI/<ngày>_PHANTICH_SAFE05_KET_QUA_DO_THUONG_KHO.md`. **Dừng ở đây, chờ Claude đọc log ra bước 2.**

## 3. Bước 2: tính năng (chỉ làm khi bước 1 thành công)
- [ ] Tab Vật phẩm, thêm vào cuối nhóm: `Cất thương khố khi đầy` + nút `DS` (danh sách tên món cần cất, cú pháp như DS bán).
- [ ] Khi túi đầy và ô bật: chạy trước nhánh bán/dừng hiện có. Đi tới NPC thương khố thành gần nhất (GoToMap sẵn có), mở thương khố theo dòng script đã dò, cất các món trong DS, đóng thương khố (`CGBankClose` qua đường game tự gọi khi đóng cửa sổ), rồi quay lại việc đang làm.
- [ ] Ưu tiên Core: nếu dò được hàm C++ xử lý dùng món khi thương khố mở (RTTI `CActionItem`/mẫu byte, có kiểm tra, sai thì tự tắt) thì gọi qua Core; nếu không thì dùng đường Packet_Env và ghi rõ lý do trong changelog (CLAUDE.md mục 1).
- [ ] Thương khố đầy (game báo `Failed to store item in the bank.`) → ghi log, chuyển sang nhánh bán/dừng như cũ, không lặp.
- [ ] Không cất tiền, không lấy đồ ra (để bản sau).

## 4. Kiểm tra
- [ ] Bước 1: có file kết quả dò.
- [ ] Bước 2: túi đầy khi Q bang nguyên liệu → cất đúng các món trong DS, Q bang chạy tiếp; thương khố đầy → log và về nhánh cũ.
