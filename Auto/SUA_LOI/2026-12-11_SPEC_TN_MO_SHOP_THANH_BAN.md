# Đặc tả cho agy: Thương nhân tới thành bạn 279 không mở được shop (11/12/2026 00:16)

## Lộ trình thực tế đã chạy (log `bin\logs\Auto_2026-12-11.log`, ZzHàNhizZ)
| Giờ | Bước | Kết quả |
|---|---|---|
| 00:07:09 | Lĩnh phiếu ở 295 | OK. Phiếu ở slot 117, tiền 30000, mức tối thiểu 150000, full 350000 |
| 00:07:11–15 | Mở hiệu buôn 295, mua 5 Lương Thực giá 7140 | OK |
| 00:07:16–00:15:03 | Đi 295→18→0→3→4→1→30→279 (7 bước, đúng lộ trình) | OK |
| 00:15:50 → 00:16:54… | Ở 279 tại (148,58), cạnh Tiền Vi Nhất | **Lỗi:** `[DIAG] Khong mo duoc shop`, lặp lại mỗi 16 s |

Hộp thoại ở 279 có 2 dòng: `0:text` ("Vùng tài chính trọng yếu của bổn bang…", lời dành cho người ngoài bang) và `1:id/805012/5 = Cửa hàng thương nhân`. Auto bấm đúng dòng (`ChooseOption` → `NpcClick(1, 805012, 5)`) nhưng `ShopOpen()` vẫn trả false.

## Nguyên nhân nghi ngờ (chưa xác nhận được trong game)
`mod_thuong_nhan.lua` dòng 483–497, `ShopOpen()`: khi `CityShop_Env` tồn tại thì **chỉ** trả `CityShop_Env.this:IsVisible()`, không xem khung nào khác.
- Ở thành mình, "Cửa hàng thương nhân" mở **Hiệu buôn thành thị** (`CityShop_Env`). Log 00:07:11 xác nhận.
- Ở thành **bạn**, NPC chào kiểu người ngoài bang. Rất có thể shop mở bằng khung khác (`NpcShop_Env` / `Shop_Env`, tức `IsNpcShopOpen() == true`) hoặc không mở do server từ chối.
- Nếu là khung khác: `ShopOpen()` vẫn báo false, nên `TalkOption` cứ 2,5 s lại mở lại hội thoại (`OpenDialog` → `NpcTalk`), và tới giây thứ 15 thì `NpcClose`. Đây đúng là vòng lặp trong log, và khớp ảnh chụp: hội thoại luôn mở, không thấy shop.

## Sửa

### 1. Chẩn đoán trước, bắt buộc, chỉ là log
Trong `Step` ngay sau khi `TalkOption(OPTS_SHOP, …)` trả true, khoảng dòng 990: chờ 1,5 s (dùng `st.shopClickAt`) rồi ghi 1 lần mỗi thành vào log:
- giá trị trả về của `NpcClick`;
- `EnvVisible` của `CityShop_Env`, `NpcShop_Env`, `Shop_Env`, `Quest_Env`;
- `IsNpcShopOpen()`;
- `CityShopEntry(1)` / `EnumAction(0, "boothitem")` có trả item không;
- `Player:IsMounted` (hoặc `KL3DUI.IsMounted()`);
- dòng thông báo hệ thống cuối cùng, nếu đọc được (`KL3DUI` có hàm đọc chat thì dùng).

### 2. `ShopOpen()` xem đủ các khung
Shop coi là mở nếu **bất kỳ** điều kiện nào sau đây đúng:
- `CityShop_Env` hiện;
- `NpcShop_Env` hiện;
- `Shop_Env` hiện;
- `IsNpcShopOpen()` đúng.

Trả thêm loại khung (`"city"` / `"npc"`) để `ShopItems()` và `SellGoods()` chọn đúng nhánh:
- `ShopItems()` đã có nhánh `boothitem` (dòng ~560) cho shop NPC thường.
- `SellOne` có `KL3D_ShopSell`, vốn trả `NO_SHOP` ở hiệu buôn thành thị. Ở shop NPC thường thì nó dùng được.

### 3. Không bấm lại khi vừa bấm
Sau khi bấm dòng shop, không gọi lại `TalkOption` trong 4 s. Hiện code bấm lại mỗi 2,5 s, và có thể chính việc mở lại hội thoại làm đóng shop vừa mở.

### 4. Giới hạn số vòng thử
Nếu sau **3 vòng** (khoảng 45 s) vẫn không mở được shop ở thành bạn, ghi log rõ "Thương nhân: thành bạn <id> không mở được cửa hàng" kèm kết quả chẩn đoán ở bước 1, rồi dừng Thương nhân (`TN_KHONG_MO_SHOP_DUNG`). Không lặp vô hạn (quy tắc của Sandy: kẹt thì dừng).

### 5. Ghi mục mới vào `THAY_DOI_VA_SUA_LOI.md`, nâng `TN_VER` lên TN-20

## Việc Sandy cần thử để chốt nguyên nhân (1 phút)
Đứng ở 279 cạnh Tiền Vi Nhất, tạm dừng Auto, rồi tự bấm "Cửa hàng thương nhân" bằng chuột:
- **Mở ra cửa sổ shop:** ghi lại tên/kiểu cửa sổ (giống hiệu buôn ở thành mình hay giống shop NPC thường). Nguyên nhân khi đó là `ShopOpen()` nhận sai khung, sửa theo mục 2–3.
- **Không mở, game báo chữ gì đó:** ghi lại câu báo. Khi đó server từ chối: kiểm tra điều kiện của game (bang bạn có mở thương hội, có giới hạn giờ, cần quan hệ đồng minh…), có thể phải đổi thành bạn.

## Cập nhật 00:20: Sandy tự bấm bằng tay cũng không có gì xảy ra
- Không do Auto nhận sai cửa sổ: **game/server không mở shop ở thành 279 cho nhân vật này**. NPC chào kiểu người ngoài bang ("không tiện tiếp đón").
- Ưu tiên của agy:
  - Làm mục 1 (chẩn đoán) và mục 4 (dừng sau 3 vòng, báo rõ "thành bạn <id> không mở cửa hàng cho mình, hãy đổi thành bạn").
  - Mục 3 (không bấm lại trong 4 s) vẫn nên làm.
  - Mục 2 giữ ở mức phòng hờ, không bắt buộc.
- Khi dừng vì lý do này: đã có hàng trong túi thì giữ chiều ĐI, để Sandy đổi ID thành bạn rồi bấm ĐI là chạy sang thành mới bán. Không tự quay về.
