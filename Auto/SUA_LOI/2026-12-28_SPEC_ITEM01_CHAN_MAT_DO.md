# ITEM-01: Chặn 4 lỗi dễ làm mất đồ (R8, A2, A4, A5)

- Ngày: 28/12/2026. Sandy duyệt viết đặc tả và giao agy sửa (28/12, 00:10).
- Nền: bản đã dọn CLEAN-02 trên `gop/fix27-key01-pb01` (e665498).
- Người viết đặc tả, sửa test và duyệt: Claude. Người sửa code: agy.
- Nguyên tắc: **không chắc thì giữ món đồ lại.** Thà không huỷ, không ăn, còn hơn mất đồ.
- Chỉ sửa **hai file**: `lua/kl3d_ui_helpers.lua` và `src/KL3DAuto.Gui/MainForm.cs` (chỉ mục 2.5).

## 1. Bằng chứng
| Mã | Hiện tại | Chuẩn so |
|---|---|---|
| R8 | `ApplyLootFilter`: tên món còn rỗng thì chế độ "theo danh sách" coi là ngoài danh sách và vứt | GAuto chờ có thông tin món rồi mới xét |
| A2 | `DiscardItems`: phẩm chất 0 là huỷ, không xem món có phải trang bị không | GAuto chỉ xét loại trang bị |
| A4 | `AutoEat`, `UseItemByName`: "dùng" món trong túi khi cửa hàng đang mở thì game **bán** món đó (chính `SellItems` bán bằng cách này); kho mở thì món bị cất | `SellItems`, `BankStoreItems` |
| A5 | `TryUseBagMedicine`: dò chữ "huyết", "kim đan"... trong cả tên lẫn mô tả | GAuto so theo mã món (`HPItem`, `MPItem`) |

Số liệu từ bảng `AllItem` của GAuto (TLBB.db, 27.926 món):
- 334 món không phải thuốc máu nhưng tên có từ khoá máu: Huyết Tinh Thạch, Bát Quái Kim Đan, Bí Kíp Huyết Tế, phối phương...
- Mã `30001000` là **Ngân Phiếu**, đang nằm trong dải thuốc máu.
- Dải `31000001-31000005` (máu) lẫn hai bình mana; dải `31000006-31000010` (mana) lẫn Ngân Đan Hồ Lô. Log thật cho thấy Ngân Đan Hồ Lô (HP) vẫn được ăn nhờ từ khoá "hồ lô", nên bỏ từ khoá thì **phải** sửa dải mã, nếu không nhân vật hết được hồi máu bằng món này.
- Cuốc Khai Khoáng `10102012`, Liềm Hái Thuốc `10102013`, Cần Câu `10100031`, Thái Công Điếu `10100032` có mã giống vũ khí; huỷ "đồ dỏm" có thể mất các món này.

## 2. Sửa

### 2.1. Hàm chung "đang mở cửa sổ làm món bị bán hoặc cất" (A4)
Thêm `function KL3DUI.ItemWindowOpen()` đặt ngay TRƯỚC `function KL3DUI.AutoEat`. Trả `true` khi một trong các điều kiện đúng, ngược lại `false`:
- `KL3DUI.Fn("IsNpcShopOpen")` có và gọi (trong `pcall`) trả `true` hoặc `1`;
- một trong các khung `"NpcShop_Env"`, `"Shop_Env"`, `"CityShop_Env"`, `"Bank_Env"` đang hiện: `_G[ten]` là bảng, có `.this`, và `env.this:IsVisible()` (trong `pcall`) trả đúng `true` hoặc `1`.

Lưu ý: KHÔNG dùng `KL3DUI.EnvVisible` ở đây. Hàm đó coi số `0` là đang hiện (Lua coi 0 là đúng); nếu game trả 0 thì nhân vật sẽ không bao giờ hồi máu.

- `AutoEat`: sau đoạn `VerifyUse` và sau khi đọc `hpPct, mpPct`, nếu `KL3DUI.ItemWindowOpen()` thì không dùng món nào (cả máu, mana, thú, kể cả `force`). Nếu `hpThresh > 0 and hpPct > 0 and hpPct < hpThresh` (hoặc điều kiện tương tự của mana) và `Ready("eatshop", nowMs, 60000)` thì `Mark("eatshop", nowMs)` và ghi `GAutoAdapter.Log` (kiểm tra tồn tại) câu "Cửa hàng hoặc thương khố đang mở: tạm không dùng thuốc để tránh bán nhầm". Cuối cùng `__KL3D_OUT = table.concat(out, ";")` rồi `return`.
- `UseItemByName`: sau khi kiểm tra chết và tên rỗng, nếu `KL3DUI.ItemWindowOpen()` thì `__KL3D_OUT = "SHOP_OPEN"` và `return "SHOP_OPEN"`.

### 2.2. Nhận thuốc theo mã (A5)
`TryUseBagMedicine` dùng chung cho máu, mana (`nameOnly == false`) và thú (`nameOnly == true`). **Đường của thú giữ nguyên hoàn toàn.** Với máu, mana:
- `defId > 0`: chỉ nhận khi có trong `specTbl` hoặc trong `ranges`. Không dò chữ.
- `defId <= 0` (không đọc được mã): chỉ nhận khi **tên đầy đủ** `GL(BagItemName(act, i))` bằng đúng một tên trong danh sách `keywords`. Không dùng mô tả, không khớp một phần.

Thay hai bảng từ khoá bằng tên đầy đủ (vẫn qua `K{...}`):
- `HP_KEYS`: "kim đan hồ lô", "ngân đan hồ lô", "thiên đan hồ lô", "hành huyết tán", "hoạt huyết tán", "kim sáng dược", "kim sang dược"
- `MP_KEYS`: "ngọc dịch bảo bình", "ngọc dịch tịnh bình", "tiên lộ tịnh bình", "hành khí tán", "hoàn linh đan"

Dải mã trong `AutoEat`:
- Máu: `{ 30001001, 30001999, 30003000, 30003999, 31000000, 31000001, 31000004, 31000006 }`
- Mana: `{ 30002000, 30002999, 30004000, 30004999, 31000002, 31000003, 31000007, 31000008 }`

### 2.3. Huỷ đồ dỏm chỉ với trang bị (A2)
Thêm hai hàm cục bộ ngay TRƯỚC `function KL3DUI.DiscardItems`. Với `sub = math.mod(math.floor(def / 1000), 100)`:
- `EquipKind(def)` trả `"VK"` (vũ khí), `"TB"` (trang bị khác) hoặc `nil`:
  - `nil` nếu `def < 10000000` hoặc `def > 10999999`, hoặc là công cụ `10100031`, `10100032`, `10102012`, `10102013`;
  - `"VK"` nếu `sub` từ 0 tới 8 hoặc 30 tới 36;
  - `"TB"` nếu `sub` là 10-15, 20-23, 40, 42-45, 50-53, 70-73;
  - còn lại `nil` (thời trang 24, thú cưỡi/túi/rương/đồ lẫn lộn 41, ám khí 55, võ hồn 56, long văn 57, lệnh bài 58).
- Trong `DiscardItems`, nhánh `discardJunk`: `local kind = EquipKind(BagItemDefId(act, i))`; chỉ xét phẩm chất khi `kind ~= nil` và tên `nameLower ~= ""`. `isWeapon = (kind == "VK") or MatchAny(nameLower, WEAPON_KEYS)`.
- Huỷ theo danh sách tên giữ nguyên.

### 2.4. Chưa đọc được tên thì không vứt (R8)
`ApplyLootFilter`: nếu `nm == ""` thì giữ món (`keep = true`), áp dụng cho cả hai chế độ.

### 2.5. Đồ dùng theo giờ không mất lượt (MainForm.cs, `RunTimedItems`)
Sau khi gọi `UseItemByName`, nếu `r == "SHOP_OPEN"` thì `acc.TimedItemLastUse.Remove(itemName);` để đóng cửa hàng xong là dùng ngay, không phải chờ cả chu kỳ. Không đổi gì khác.

## 3. Quy tắc Lua 5.0.1
Không dùng `#`, `%`, `gmatch`, `match`, `...`, `s:method()`, dấu gạch chéo ngược trong chuỗi; không đặt tên biến `L`. Giữ CRLF và UTF-8 không BOM. Không định dạng lại chỗ khác.

## 4. Testcase (Claude viết)
| Mã | Điều kiện | Mong đợi |
|---|---|---|
| LUA-ITEM-01 | Huyết Ngọc, Bát Quái Kim Đan 30504141, Ngân Phiếu 30001000 trong túi, máu 10% | Không ăn |
| LUA-ITEM-02 | Kim Đan 31000005, Ngân Đan 31000006 | Ăn khi thiếu máu, không ăn khi thiếu mana |
| LUA-ITEM-03 | Ngọc Dịch Bảo Bình 31000007, Tịnh Bình 31000002 | Ăn khi thiếu mana, không ăn khi thiếu máu |
| LUA-ITEM-04 | Không đọc được mã, tên "Kim Đan Hồ Lô" / "Bát Quái Kim Đan" | Ăn / không ăn |
| LUA-ITEM-05 | Lần lượt mở NpcShop, Shop, CityShop, Bank, `IsNpcShopOpen` | Không dùng thuốc máu, mana, thú, đồ theo giờ; đóng lại thì dùng |
| LUA-ITEM-06 | Phẩm chất 0: thuốc, Cuốc, Liềm, thời trang, thú cưỡi, không đọc được mã | Không huỷ |
| LUA-ITEM-07 | Phẩm chất 0: áo; vũ khí loại phiến có và không tích "Giữ VK" | Huỷ áo; giữ / huỷ phiến |
| LUA-ITEM-08 | Nhặt theo danh sách, tên rỗng | Không vứt |

## 5. Ngoài phạm vi
A1 (lọc nhặt có thể vứt món đến từ nguồn khác bọc), A3 (khớp một phần tên), cửa sổ giao dịch và sạp (chưa biết tên cửa sổ trong bản game này). Cần đặc tả riêng.
