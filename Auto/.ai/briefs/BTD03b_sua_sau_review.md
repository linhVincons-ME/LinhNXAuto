# BRIEF cho agy: sửa 2 lỗi sau khi Claude review (BTD-3 mục 45q, Q12-03 mục 45p)

Thư mục gốc: `Auto/`. Chỉ sửa đúng 2 điểm dưới. Luật giữ nguyên như `.ai/briefs/BTD03_ngo_gioi.md` (Lua 5.0.1, không chạy lệnh terminal, không build, không commit, không đụng `bin/`).

## 1. `lua/modules/mod_tang_bao_do.lua`: không bao giờ thấy Trừng ác lệnh
- `FindBagItemByDefId` quét `0 .. ui.BagMax()-1`, mà `BagMax()` (`GetBaseBag_MaxNum`) chỉ trả 30 ô ngăn Đạo cụ.
- Vật phẩm nhiệm vụ 4000xxxx nằm ở ngăn Nhiệm vụ: log thật có Ngân phiếu 40002000 ở ô 116 và 118, ngăn trải 116..145 (changelog chính khoảng dòng 1638-1648). Vì vậy `mod_thuong_nhan.lua` có `TradeBagMax()` = tối thiểu 150.
- Hậu quả: nhận Q mất 1000 tiền rồi `Stop("KHONG_CO_LENH")`.
- Sửa: `FindBagItemByDefId` quét tối thiểu 150 ô (cùng cách với `TradeBagMax()`), log 1 lần số ô tìm thấy Trừng ác lệnh. Ô nhiệm vụ không được làm sai `IsBagFull` / `FindMapInBag` / `CountMaps`: giữ 3 hàm này như cũ.
- Server có thể phát lệnh chậm hơn sổ Q: không thấy lệnh thì thử lại tối đa 3 lần cách 1.5 s rồi mới `Stop("KHONG_CO_LENH")`.

## 2. `src/KL3DAuto.Gui/MainForm.cs`: chép cấu hình làm mất bộ đếm vòng trong ngày
- Chỗ chép cấu hình sang nhân vật khác gọi `ResetToDefaults(t)` (xoá sạch `Settings`) rồi bỏ qua `KeyQ12Dem`, nên `Q12Dem` của nhân vật đích về 0 và vượt giới hạn số vòng/ngày.
- Sửa: `ResetToDefaults` giữ lại giá trị `KeyQ12Dem` đang có của chính nhân vật đó.

## Changelog
Bổ sung 1 dòng vào mục 45q (điểm 1) và 1 dòng vào mục 45p (điểm 2).

## Cuối cùng
In danh sách hàm đã sửa và mục "CÂU HỎI CHO CLAUDE".
