# ITEM-02: Nhặt, hủy, bán an toàn và vòng về thành

- Ngày: 28/12/2026. Sandy duyệt đợt 1 và đợt 2 của [báo cáo so sánh](2026-12-26_PHANTICH_TINH_NANG_THIEU_SO_IAUTO_GAUTO.md) và yêu cầu sửa code.
- Nền: nhánh `test/kt01-kiem-thu-va-don-code` (9efdf44, đã có ITEM-01) cộng HEAL-01.
- Claude viết đặc tả, testcase và duyệt. agy viết code.
- Đã xong từ trước, không làm lại: A2, A4 (phần thuốc), A5, R8 (ITEM-01).
- Nguyên tắc: **không chắc thì giữ món đồ lại**; chỉ viết lại hành vi, không chép code của auto khác.

## 1. Bằng chứng dùng để thiết kế
| Điều cần biết | Nguồn | Mức chắc |
|---|---|---|
| Hà Sinh Tài (95,152) Lạc Dương và Chúc Tam Niệm (237,168) Tô Châu là NPC cửa hàng | Log Q bang thật, đã mua được đồ | Chắc |
| Lâm Kim Long (212,156) Lạc Dương là tiệm vũ khí | Chữ trong nhiệm vụ của game | Có NPC; **chưa biết có sửa đồ không** |
| `KL3D_ShopSell`, `KL3D_ShopBuy` | Core, đang dùng ở Thương nhân và Q bang | Chắc |
| `lootitem`, `GetEquipDur`, `RepairAll`, `SendReliveMessage_Relive` | Có tên trong `KL3DClient.exe` | Có hàm; **chưa thử trong game** |
| `IsNpcShopOpen` là hàm của đối tượng, không phải hàm toàn cục | KT-01 (N3) | Phải gọi qua `KL3DUI.Fn` |

## 2. `lua/kl3d_ui_helpers.lua`

### 2.1. Luật tên món (A3)
Đặt ngay sau `KL3DUI.MatchAny = MatchAny`. `MatchAny` giữ nguyên.
- `KL3DUI.ItemRules(csv)`: tách bằng `CsvTokens`. Token có dấu `*`: bỏ mọi dấu `*`, `Trim`, thành luật "chứa"; còn rỗng thì bỏ luật. Token không có `*`: luật "đúng tên". Trả mảng `{ t = chuỗi, part = true|false }`.
- `KL3DUI.RuleHit(nameLower, rules)`: `Trim` tên; tên rỗng thì `false`; đúng tên so bằng `==`; luật "chứa" dùng `string.find(..., 1, true)`.
- Dùng cho: danh sách Hủy, Bán, "Nhặt hết trừ", "Không bao giờ hủy/bán". Danh sách "Theo danh sách" (chỉ nhặt) vẫn dùng `MatchAny` vì khớp rộng ở đó nghĩa là giữ nhiều hơn.

### 2.2. `KL3DUI.InDungeon()` (B17)
Trả `true` khi đang ở phó bản, theo thứ tự:
1. `ModQ12.IsQ3Map(KL3DUI)` trả `true` (kiểm tra có hàm, bọc `pcall`), hoặc `KL3DUI.IsInstScene()`: `true`.
2. `sc = KL3DUI.GetScene()`; `sc < 0`, `sc == 77` (Địa Phủ), thành bang (205-312, 597-704, `ModQBang.CITY_SCENES[sc]`): `false`.
3. Không có `KLMapGraph.Scenes`: `false`.
4. `KLMapGraph.Scenes[sc]` không có: `true`.
5. Có, nhưng tên map hiện tại khác tên của `GetCurrentSceneNameById(sc)` (so như R6-1 trong `IsFixedSceneForCorePos`: `GL`, bỏ số và khoảng trắng cuối, chỉ so khi cả hai khác rỗng): `true`. Tách phép so này thành một hàm cục bộ dùng chung cho cả hai nơi.
6. Còn lại `false`.

### 2.3. `AutoLoot(mode, includeCsv, excludeCsv, range, nowMs, protectCsv, noDungeon)` (A1, B17)
- Các kiểm tra đầu hàm giữ nguyên. Thêm: `noDungeon == true and KL3DUI.InDungeon()` thì `__KL3D_OUT = ""`, `return`.
- `mode == 1` mà danh sách nhặt rỗng thì coi là `mode = 0`.
- **Bỏ** đoạn chụp ô trống lúc đầu.
- Bảng chưa mở: như cũ (`LootBoxStep`). Sau đó nếu `mode ~= 0` và bảng vẫn chưa mở thì `return`, **không** gọi `PickAll`. `mode == 0` giữ nguyên như cũ.
- `mode ~= 0` và bảng đang mở: gọi hàm cục bộ `LootFiltered(...)`:
  1. Đọc `EnumAction(i, "lootitem")`, i từ 0 tới 29 (bọc `pcall`; `nil` thì dừng), chỉ lấy món `ActionId > 0`: `{ act, name = GL(tên) }`.
  2. Không đọc được món nào: `PickAll()`, không hủy gì, ghi `Notify` một lần, `return`.
  3. Một món là "muốn" khi: tên rỗng; hoặc `mode 1` và `MatchAny(tên, nhặt)`; hoặc `mode 2` và không `RuleHit(tên, trừ)`; hoặc `RuleHit(tên, bảo vệ)`.
  4. Không có món nào "không muốn": `PickAll()`, `return`.
  5. Không còn món "muốn": đóng bảng `LootPacket_Env.this:Hide()` (`pcall`), đánh dấu bọc vừa mở `KL3DUI._boxTried[KL3DUI._boxLastSid] = { n = 99, at = nowMs, hold = 180000 }`, xóa trạng thái, `return`.
  6. Có cả hai loại và chưa `KL3DUI._lootSingleOff`: nhặt riêng tối đa 5 món "muốn" bằng `KL3DUI.ClickAction(act, "Do")` (đường của game: nút gắn món trong bọc, `DoAction` gửi gói nhặt một món). Lần gọi sau so số món "muốn": giảm thì tính lại từ đầu; không giảm 3 lần liền thì: túi còn ô trống → `KL3DUI._lootSingleOff = true`, `Notify` một lần "Nhặt từng món không được, chuyển sang nhặt hết rồi hủy đúng món trong bọc"; túi đầy → làm như bước 5.
  7. `_lootSingleOff`: chụp ô trống NGAY LÚC NÀY, lập `junk[tên] = số món không muốn cùng tên trong bọc`, đặt `KL3DUI._pendingLootFilter = { at = nowMs, empty = ..., junk = ... , protect = luật bảo vệ }`, rồi `PickAll()`.
- `LootBoxStep`: khi mở bọc ghi `KL3DUI._boxLastSid = best.sid`; thời gian quên bọc là `t.hold or 20000`.

### 2.4. `ApplyLootFilter(nowMs)`
Chỉ hủy khi mọi điều sau đúng: có `_pendingLootFilter`; `nowMs` là số và `0 <= nowMs - at <= 4000`; ô nằm trong `empty`; tên khác rỗng, `junk[tên] > 0`, không `RuleHit(tên, protect)`. Mỗi lần hủy giảm `junk[tên]` 1. Luôn xóa `_pendingLootFilter` khi vào hàm. `PackUpBag` khi sắp xếp thành công cũng xóa `_pendingLootFilter`.

### 2.5. `DiscardItems(listCsv, discardJunk, keepWeapon, protectCsv)`
- Danh sách dùng `ItemRules`/`RuleHit`. Món `RuleHit` bảo vệ thì không bao giờ hủy, kể cả đồ dỏm.
- Vẫn `return count`. `__KL3D_OUT = count` khi 0, còn lại `count .. "|" .. "Tên x số, Tên x số"` (tên qua `SafeStr`).

### 2.6. `SellItems(listCsv, protectCsv, maxN)` (B2)
- Kiểm tra cửa hàng mở tách thành `KL3DUI.NpcShopOpen()`: `true` khi `Fn("IsNpcShopOpen")` trả `true`/`1`; dùng lại ở 2.7, 2.8.
- Luật tên như 2.5. Tối đa `maxN` món mỗi lần gọi (mặc định 60).
- **Trước từng món** kiểm tra lại `NpcShopOpen()`; đã đóng thì dừng vòng.
- Bán bằng `KL3D_ShopSell(tostring(ô))`: kết quả bắt đầu "OK" là đã gửi. Chỉ khi không có hàm này, hoặc trả "OFF" hay "NO_SHOP", mới dùng `ActivateBagItem` như cũ. "ERR"/"BADARG": bỏ món đó.
- `__KL3D_OUT`: "NOSHOP", "0", hoặc `count .. "|" .. tên`.
- `BankStoreItems`: kiểm tra `Bank_Env` còn hiện trước từng món; đóng thì dừng vòng.

### 2.7. Sửa đồ (B5)
- `KL3DUI.MinEquipDur()`: duyệt `EnumAction(i, "equip")`, i 0-20, món `ActionId > 0` có `GetEquipDur`. Giá trị `v`: `v < 0` hoặc không phải số thì bỏ; `v <= 1` thì phần trăm = `v * 100`; `1 < v <= 100` thì phần trăm = `v`; lớn hơn thì bỏ. Trả phần trăm nhỏ nhất, hoặc `-1` nếu không đọc được món nào.
- `KL3DUI.RepairAllNow()`: `NpcShop:RepairAll()`, dự phòng `KL3DUI.Fn("RepairAll")`; trả `true/false`. `AutoRepairAll` và `HealAndRepairAtCity` dùng hàm này và `NpcShopOpen()` thay cho `type(IsNpcShopOpen)` (N3).

### 2.8. `HealAndRepairAtCity(hpPct, mpPct, nowMs, nguong)` (N11)
Thêm `nguong` (mặc định 65) thay cho số 65 viết cứng. Phần còn lại giữ nguyên.

### 2.9. `HandleDeath(mode, releaseOn, releaseSec, nowMs, nhanHoiSinh)` (C10)
Khi đã chết và `nhanHoiSinh == true`, trước nhánh `mode == 1`: mỗi 3 giây (`Ready/Mark "nhanhs"`) gọi `Player:SendReliveMessage_Relive()` trong `pcall` nếu có hàm. Mỗi lần chết ghi `Notify` một lần. Chuỗi trả về không đổi.

### 2.10. `KL3DUI.NpcGanNhat()`
Yêu cầu `NpcShopOpen()`; không thì `__KL3D_OUT = "CHUA_MO_SHOP"`. Lấy NPC có tên gần người nhất trong `ListNpcs()`, cách tối đa 8 ô: `__KL3D_OUT = "OK|tên|x|y|map"` (x, y làm tròn). Không có: "KHONG_THAY".

## 3. Module mới `lua/modules/mod_ve_thanh.lua`
Bảng toàn cục `ModVeThanh`, có `Config`, `State`, `Reset()`, `Step(...)`. Nạp trong `EnsureAutoLuaLoaded` ngay trước `kl3d_auto_main.lua`.

`Config`: `DayTui, MuaThieu, SuaDo, TriLieu, Ban` (bool), `City` (0-2), `SuaPct`, `TriLieuPct`, `SellList`, `BuyList`, `Protect`, `NpcBan`, `NpcSua`, `NpcMua` (chuỗi `tên|x|y|map`, rỗng = mặc định), `RideDist`.

NPC mặc định theo thành: bán và mua: `[0]` Hà Sinh Tài (95,152), `[1]` Chúc Tam Niệm (237,168); sửa: `[0]` Lâm Kim Long (212,156). Thành không có thì dùng của Lạc Dương.

`Step(nowMs, danhQuai, moduleOn, banKinh)` đặt và trả `__KL3D_OUT`: rỗng khi không có việc, còn lại bắt đầu bằng `VT_`.

### 3.1. Khi nào bắt đầu
Không bắt đầu khi: chết, `InDungeon()`, `ModThuongNhan.Config.Enabled`, chưa đọc được map, hoặc lý do đó đang trong thời gian nghỉ `State.nghi[lý do]`.
- `DIA_PHU`: map 77 (có ít nhất một ô trong Config bật).
- `DAY_TUI`: `DayTui` và túi đầy (`BagUsage`).
- Ba lý do sau chỉ xét khi `danhQuai and not moduleOn` (không cắt ngang nhiệm vụ), 2 giây xét một lần:
  - `THIEU_DO`: `MuaThieu` và có món trong `BuyList` mà túi còn 0 (túi phải đọc được, `used > 0`).
  - `DO_HONG`: `SuaDo` và `0 <= MinEquipDur() < SuaPct`.
  - `MAU_THAP`: `TriLieu` và HP dưới `TriLieuPct` liên tục 5 giây.

Khi bắt đầu: nhớ `origin = { map, x, y }`, `SetAutoTrain(false)`, ghi log lý do.

### 3.2. Các bước
`DI_THANH` → `TRI_LIEU` → `BAN` → `SUA` → `MUA` → `VE_BAI` → xong. Bước nào không cần thì bỏ qua:
- `DI_THANH`: `GAutoAdapter.GoToMap(City)`. Đã ở một trong 3 thành thì coi như tới.
- `TRI_LIEU`: `TriLieu` và HP hoặc MP dưới 95. Gọi `HealAndRepairAtCity(hp, mp, now, 95)`; xong khi "FULL", "NOT_CITY", "NO_NPC_SKIP", hoặc đã "HEALED" được 2 giây.
- `BAN`: `Ban` và túi có món khớp `SellList` mà không khớp `Protect`. Mỗi 700 ms gọi `SellItems(..., 5)`. Số món khớp không giảm 3 lần liền thì ghi log và bỏ bước.
- `SUA`: `SuaDo` và `0 <= MinEquipDur() < 100`. Khi cửa hàng mở: gọi `RepairAllNow()`, chờ 2 giây, đo lại. Không tăng sau 2 lần thì ghi log "NPC này không sửa được hoặc không đủ tiền", bỏ bước.
- `MUA`: `BuyList` khác rỗng và có món thiếu so với số đặt. Cú pháp `Tên:Số`, số 1-200, thiếu số = 1. Mua đúng tên bằng `ModQBang._BuyBooth` (Core `KL3D_ShopBuy`), mỗi lần tối đa 99, chờ 1,5 giây rồi đếm lại; 3 lần không tăng hoặc NPC không bán thì ghi log, bỏ món đó. Túi đầy thì dừng bước.
- `VE_BAI`: chỉ khi `danhQuai and not moduleOn and not banKinh` (có bán kính thì `FightStep` tự lên bãi; có module thì module tự đi). `MoveTo(origin)`, sai số 5. Lý do `DIA_PHU` thì không quay về Địa Phủ.

Ở các bước có NPC: tới nơi (cách ≤ 4) → đang cưỡi thì xuống ngựa (`ToggleMount`, 2 giây một lần) → `NpcFind` + `NpcTalk` → hộp thoại mở thì bấm dòng có chữ "mua", "cửa hàng", "giao dịch", "thương điếm", "tạp hóa", "bán" (bước `SUA` thêm "sửa") → cửa hàng mở (`ModQBang._BoothOpen`). Từ lúc tới nơi quá 40 giây chưa mở được thì ghi log, bỏ bước. Hai bước liền nhau cùng một NPC thì giữ cửa hàng mở. Rời NPC hoặc kết thúc phải `ShopClose` + `NpcClose`.

### 3.3. Kết thúc và chống lặp
- `DAY_TUI` mà bán xong túi vẫn đầy: đứng ở thành, trả `VT_TUI_VAN_DAY`, log một lần, 5 giây xem lại; túi hết đầy thì sang `VE_BAI`.
- Lý do khác vẫn còn sau khi xong: nghỉ 10 phút mới xét lại đúng lý do đó.
- Cả vòng quá 20 phút, hoặc `nowMs` nhỏ hơn mốc đã lưu: hủy vòng, log, nghỉ 10 phút.
- Chỉ trong lúc `Step` gọi đi lại mới đặt `GAutoAdapter.Config`: `UseKLGraph = true`, `UseDichTram = true`, `RideDist = Config.RideDist`; ra khỏi `Step` trả lại giá trị cũ, kể cả khi lỗi (`pcall`).

## 4. GUI (`MainForm.cs`, `AccountContext.cs`)
Ô mới thêm vào CUỐI `grpVP` (tab Vật phẩm) và cuối `gDead`. Danh sách mới thêm vào `ListKeys`, `GetListField`, `SetListField`, đọc trong `ReadConfigFromDict`.

| Ô / nút | Biến, khóa | Mặc định |
|---|---|---|
| Nút "+" Mua đồ (có sẵn): mở danh sách `Tên:Số`, bỏ chữ "chưa hỗ trợ" và màu chờ | `list.buy` | rỗng |
| Không nhặt trong phó bản | `_cboxKhongNhatPB` | tắt |
| Về thành khi hết đồ trong DS Mua | `_cboxVeThieuDo` | tắt |
| Về sửa khi độ bền < N % | `_cboxVeSuaDo`, `_numVeSuaPct` (1-99) | tắt, 20 |
| Về trị liệu khi máu < N % | `_cboxVeTriLieu`, `_numVeTriLieuPct` (1-90) | tắt, 30 |
| Nút "Không hủy/bán" | `list.protect` | rỗng |
| Ba nút "NPC bán", "NPC sửa", "NPC mua" | `list.npcBan`, `list.npcSua`, `list.npcMua` | rỗng |
| Nhận hồi sinh (trong `gDead`), chú thích "có thể tốn món hồi sinh trong túi" | `_cboxNhanHoiSinh` | tắt |

- Nút NPC: đang mở cửa hàng NPC thì bấm để nhớ NPC đó cho nhân vật đang chọn (`NpcGanNhat`); "CHUA_MO_SHOP" thì hỏi có xóa NPC đã nhớ không. Chuỗi tên đổi mã như các nút lấy NPC của Trồng trọt.
- Các hộp sửa danh sách Hủy, Bán, Nhặt hết trừ, Không hủy/bán ghi rõ trong tiêu đề: "đúng tên; thêm * để khớp một phần".
- `ProtectCsv(cfg)` = `list.protect` + tên trong `list.buy` + tên trong `list.timedItems` (bỏ phần sau dấu `:`). Truyền vào `AutoLoot`, `DiscardItems`, `SellItems`, `ModVeThanh.Config.Protect`.
- `ApplyLootFilter` truyền `now`. `HandleDeath` truyền thêm ô Nhận hồi sinh.
- Kết quả `DiscardItems` và `SellItems` dạng `số|tên`: tự động thì ghi log khi số > 0; hai nút bấm tay hiện số và tên.
- Cấu hình `ModVeThanh` đẩy qua `BuildModuleConfigLua` (`if ModVeThanh then ... end`). `RideDist` = ngưỡng ngựa nếu ô ngựa bật, không thì 0.
- `AccountContext.VeThanhStatus` (rỗng = không có việc), xóa trong `ResetLuaState`.
- `TickAccount`: bỏ `goHomeBagFull` và đoạn `GoToMap` cũ. Thay bằng: `vtOn` = một trong bốn ô (Đầy thùng về thành, ba ô Về...) bật, không ghost, không triệu tập. `vtOn` thì tính vào `needAutoLua`; mỗi 3 nhịp gọi `ModVeThanh.Step`; kết quả bắt đầu `VT_` thì lưu, khác thì để rỗng; sau đó lấy `PopLog` như chỗ module. `vtOn` tắt mà đang có việc thì gọi `ModVeThanh.Reset()` và xóa trạng thái. Lỗi Lua thì ghi log, trạng thái rỗng.
- `VeThanhStatus` khác rỗng: `StopFightIfNeeded`, không chạy module, không `FightStep`, không `AutoLoot`, không `SellItems` tự động, không `AutoBuyZengDian`, không Theo sau; cột trạng thái hiện "Về thành: ..." theo bước.
- Dòng log "Túi đầy => về thành" không ghi cứng Lạc Dương nữa.

## 5. Quy tắc
Lua 5.0.1: không `#`, `%` (toán tử), `gmatch`, `match`, `...`, `s:method()` trên chuỗi, không dấu gạch chéo ngược trong chuỗi, không biến tên `L`. Giữ CRLF, UTF-8 (file .cs có BOM như cũ, .lua không BOM). Không định dạng lại chỗ khác. C# 5 (csc Framework v4). Không để lại hàm hay biến thừa.

## 6. Vì sao dùng Lua
Bán, mua đi qua gói của game trong Core. Phần còn lại (đọc bọc, độ bền, sửa đồ, hồi sinh) là gọi hàm do chính game cung cấp trên luồng game; Core chưa có hàm tương ứng và không cần dò địa chỉ mới.

## 7. Cần thử trong game
1. Nhặt riêng từng món trong bọc. 2. Lâm Kim Long có sửa đồ không. 3. `GetEquipDur` trả tỉ lệ hay phần trăm. 4. Nhận hồi sinh có tốn đồ không. 5. Bán ở Hà Sinh Tài.
