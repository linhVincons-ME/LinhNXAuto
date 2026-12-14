# SPEC TN-23: đồ mua thêm (tiền lẻ) ngưỡng theo shop + bán kèm hàng chính

Ngày 13/12/2026 · Bản 45j · Trạng thái: SPEC, Sandy duyệt 13/12 11:19, giao agy · Nền: 2026-12-13_PHANTICH_TN_DO_MUA_THEM_HET_PHIEU.md · File sửa: lua\modules\mod_thuong_nhan.lua (TN-21c)

> Phần 1 (A–F) là bản spec gốc Sandy đã duyệt, giữ nguyên chữ. Phần 2 ("Đối chiếu code thật") do Claude bổ sung sau khi đọc `mod_thuong_nhan.lua` TN-21c (1397 dòng) và log thật: chỉ sửa chỗ spec gốc không khớp code, thêm điểm neo file:dòng và cách cài đặt cụ thể cho agy. **Không đổi quyết định của Sandy.** Chỗ nào phải diễn giải được đánh dấu **[DIỄN GIẢI]**. agy làm theo Phần 2 khi hai phần khác nhau.

---

## PHẦN 1 — SPEC GỐC (Sandy duyệt)

### Sandy đã chốt (13/12)
- Đồ mua thêm phải được đánh dấu rõ là đồ mua thêm, và bán cùng lúc hàng chính đạt max (x3). Không chờ món đó tự lên x3.
- Lý do ngưỡng khác nhau: thành bạn là shop lv2, hàng ở đó đắt hơn thành nhà. Ngưỡng 9450 ở thành bạn và 4900 ở thành nhà của iAuto xuất phát từ đây. Sau này nâng cấp (cả hai thành) thì các mức giá sẽ đổi, vì vậy không được viết cứng giá.

### A. Ngưỡng tiền lẻ tính theo shop đang mở (thay cho 9450/4900 viết cứng)
Mỗi lần mở shop đã quét đủ các ô (tprice, còn hàng). Từ lần quét đó tính:
- giaMin = giá thấp nhất trong các ô còn hàng của shop này (hiện nay: thành nhà 4900, thành bạn lv2 khoảng 7140–9450; tự đổi khi nâng cấp).
- giaChinhMin = giá thấp nhất trong các ô thuộc nhóm hàng chính (mục C).
Luồng mua ở mỗi shop:
1. Mua chính: như TN-21c, tới khi tiền phiếu < giaChinhMin, hoặc game báo đạt hạn mức, hoặc tay nải đầy.
2. Tiền lẻ: chỉ khi tiền phiếu < giaChinhMin và >= giaMin (bản tổng quát của "phiếu < 9450" iAuto). Ưu tiên món rẻ nhất của shop (mức giaMin), rồi mức giá kế tiếp (tổng quát của {4900,7140,9800}). Còn tiền thì vét bằng món đắt nhất có giá <= tiền còn lại, lặp tới khi không mua được.
3. Chiều Đi tự động không mua 4900 vì shop lv2 không có giá đó; không viết cứng "bỏ 4900".
4. Dự phòng: quét shop lỗi → dùng hằng số iAuto (nhà 4900, bạn 9450, ưu tiên {4900,7140,9800}), log "TN-23 dung nguong du phong".
5. Log mỗi shop: "TN-23 shop <map> giaMin=.. giaChinhMin=.. tien=..".

### B. Đánh dấu đồ mua thêm
- st.extra[def] = { qty = n, city = map, buyP = gia }, ghi ở bước 2 (tiền lẻ). Hàng mua ở bước 1 không ghi.
- Cùng một món vừa mua chính vừa mua thêm (vd 7140/9800 thuộc cả hai nhóm) gộp một ô trong túi: món đã mua chính trong chuyến này thì coi là hàng chính. Ở bước tiền lẻ ưu tiên món chưa có trong túi.
- Xoá st.extra khi bán xong món đó, hoặc khi nhận phiếu mới.
- Ghi st.extra xuống file trạng thái bin\kl3d_tn_*.txt giống st.origin để khởi động lại vẫn nhớ. Mất dấu → coi là hàng chính.

### C. Nhóm hàng chính
Giữ danh sách giá hiện có (IAUTO_BUY_PRICES), tách theo cấp shop: BUY_PRICES_LV1 (thành nhà), BUY_PRICES_LV2 (thành bạn), hằng số đầu file có chú thích. Cấp shop theo map: 295 là nhà, thành bạn là lv2. Món có giá không nằm trong bảng → log "TN-23 gia la <gia> tai <map>" và rơi xuống tầng HistSpread (tầng 2 trong PickBuy).

### D. Luật bán (SellGoods)
- Hàng chính sell/buy > 3: bán (như cũ).
- Hàng chính lãi nhưng < x3: waiting, chặn lượt (như cũ).
- Đồ mua thêm: không bao giờ gây waiting.
- Đồ mua thêm sell/buy > 3: bán ngay.
- Đồ mua thêm chưa tới x3: bán cùng lượt với hàng chính — khi trong lượt này có ít nhất 1 món chính bán được (x3) và không còn món chính nào đang chờ, bán hết đồ mua thêm, KỂ CẢ KHI LỖ (Sandy chốt).
- Log: "TN-23 ban kem do mua them <ten> sell=.. buy=..".
- Sandy: không xảy ra trường hợp túi chỉ còn đồ mua thêm; không cần nhánh riêng.

### E. Trả phiếu khi phiếu đầy (port đủ iAuto Class106 34800–34912)
Ở thành nhà, tại NPC thương nhân, thứ tự:
1. Chưa có phiếu → nhận phiếu (giữ logic hiện có).
2. Kiểm tra đầy TRƯỚC khi bán: tiền phiếu >= NoteNeedByLevel(cấp) → trả phiếu ngay, không bán, không mua. Log "TN-23 tra phieu day truoc ban cash=.. full=..". Giữ >= (iAuto dùng ==).
3. Bán (mục D).
4. Sau khi bán: đọc lại tiền phiếu; nếu >= full thì trả phiếu rồi nhận phiếu mới, tối đa 5 lần, nghỉ ~1333 ms mỗi lần, mỗi lần đọc lại túi xác nhận phiếu đã đổi (không bấm mù). Log "TN-23 tra/nhan lan i/5 ket qua ..".
5. 5 lần vẫn không đổi → log "TN-23 TRA_PHIEU_THAT_BAI" và dừng thương nhân với trạng thái rõ ràng, không lặp vô hạn.
6. Ở thành bạn không trả phiếu. Câu báo đạt ngưỡng/vượt ngưỡng/hạn mức cao nhất/ngân phiếu không đủ/tay nải đầy chỉ chuyển sang bước tiền lẻ (như Boolean_19 iAuto).
7. Giữ TN_TRA_PHIEU_MIN. Ghi chú rõ logic cũ vs TN-23.

### F. Check test (Claude, sau khi agy code)
- Syntax check, ràng buộc Lua 5.0 (không #, %, string.gmatch kiểu 5.1).
- Review diff theo A–E đối chiếu iAuto Class106 34680–34912.
- Mock harness cho các ca: shop lv1 (có 4900) & lv2 (không 4900) tính đúng giaMin/giaChinhMin, chiều Đi không mua 4900; tiền lẻ mua rẻ nhất trước, vét tới khi hết, st.extra đúng; món vừa chính vừa thêm → chính; bán: chính x3 + thêm lỗ/lãi nhẹ → bán hết cùng lượt; chính lãi <x3 → chờ, thêm không bán; thêm không bao giờ gây chờ; khởi động lại đọc lại st.extra; trả phiếu: đầy trước bán, đầy sau bán, thất bại 5 lần, thành bạn không trả; quét shop lỗi → dự phòng.
- Build_Auto.bat không lỗi. Kết quả vào file REVIEW trong SUA_LOI. Test trong game do Sandy chạy theo log "TN-23 ...".

---

## PHẦN 2 — ĐỐI CHIẾU CODE THẬT + HƯỚNG DẪN CÀI ĐẶT CHO agy

### 2.0 Sửa sai so với spec gốc (dữ liệu thật)
| # | Spec gốc | Thực tế (đã kiểm) | Cách làm |
|---|---|---|---|
| S1 | "Cấp shop theo map: 295 là nhà" | Log `bin\logs`: map **297** bán Lương Thực 4900 (thành nhà, Q bang NPC cũng ở 297, log "Chiều VỀ thành 297"); map **295** bán Lương Thực 9450 (thành bạn lv2). | **Không viết cứng map.** LV1 khi `scene == C.HomeCityMapId`, LV2 khi `scene == C.FriendCityMapId`. |
| S2 | giaMin "thành nhà 4900, thành bạn 7140–9450" | Hiệu buôn thật: `297 => Lương Thực=4900, Sơ Thái=6250, Chỉ Trương=4080`; `295 => Lương Thực=9450, Sơ Thái=5100, Chỉ Trương=3600`. | Công thức A vẫn đúng: nhà giaMin=4080, giaChinhMin=4900; bạn giaMin=3600, giaChinhMin=9450. Không viết cứng. Chính món "Sơ Thái 5100" mua thêm ở thành bạn (log "mua Sơ Thái giá 5100") là đồ mua thêm làm nhân vật đứng chờ. |
| S3 | "nghỉ ~1333 ms", "tối đa 5 lần" | `ModThuongNhan.Step(nowMs)` chạy theo tick (~600 ms, `Every("trade", nowMs, 600)` dòng 1271), **không được Sleep**. | Cài thành máy trạng thái theo `nowMs` (mục 2.6). |
| S4 | D "bán cùng lượt khi có món chính bán được" | Mỗi tick SellGoods chỉ bán 1 vòng rồi `return "TN_BAN"` (dòng 1281-1285); tick sau món chính đã hết nên không còn "trong lượt này". Sau bước mua, tick sau SellGoods lại chạy → sẽ bán lỗ luôn đồ mua thêm **vừa mua tại chính thành này**. | Cờ `st.mainSoldHere` sống suốt lượt shop; **chỉ bán kèm đồ mua thêm có `extra.city ~= scene`** (mục 2.4). |
| S5 | E.2 "trả phiếu ngay" | `canSubmitFull` (dòng 1164) đòi `table.getn(goodsInBag) == 0`. Nếu còn hàng không lãi trong túi: bán = 0 → dòng 1307-1314 trả `TN_DU_PHIEU_TRA` → tick sau `canSubmitFull` sai vì còn hàng → mở shop → lại `TN_DU_PHIEU_TRA` → **lặp vô hạn** (lỗi có sẵn của TN-21c). Ngoài ra dòng 1169-1180 đếm lượt ngay khi `TalkOption` trả true (bấm mù). | E.2 bỏ điều kiện "túi rỗng" (iAuto Class179 34839 cũng không xét túi); mọi lần trả đi qua 1 hàm có xác nhận (mục 2.6). |
| S6 | E.4 "trả rồi nhận phiếu mới" | Nhận phiếu đã có ở bước 1 (dòng 1105-1131) và tôn trọng `C.TuNhanPhieu` + giới hạn lượt (dòng 1067-1073 kiểm trước). | **[DIỄN GIẢI]** Hàm trả phiếu chỉ trả + xác nhận; nhận phiếu mới để bước 1 làm ở tick sau (không nhận khi đã đủ lượt / không tích Tự nhận phiếu). Thêm xác nhận + log cho bước nhận. |
| S7 | B "Xoá st.extra khi nhận phiếu mới" | Ca E.2: trả phiếu khi túi còn hàng mang từ thành bạn (có đồ mua thêm) → nhận phiếu mới → bán ở thành nhà. Xoá hết sẽ mất dấu đồ mua thêm còn trong túi. | **[DIỄN GIẢI]** Khi nhận phiếu mới: xoá các `st.extra[def]` mà **def không còn trong túi**. Món còn trong túi giữ dấu. |
| S8 | A.2 thứ tự "rẻ nhất → mức kế → vét đắt nhất" | Mỗi tick chỉ mua 1 lần (PickBuy → BuyGoods → `pendingBuy`, dòng 1352-1365). | **[DIỄN GIẢI]** mục 2.3. |
| S9 | — | `C.BuyMode == 1` (Theo chỉ định, dòng 867-874) chỉ mua 1 món đã chọn. | **[DIỄN GIẢI]** TN-23 phần mua (A, B tầng tiền lẻ) chỉ áp dụng `C.BuyMode == 0`. BuyMode 1 giữ nguyên TN-21c (không mua thêm → không có đồ mua thêm). Phần bán D và trả phiếu E áp dụng cả hai mode. |

### 2.1 Hằng số và trạng thái mới (đầu file, sau dòng 50)
- `ModThuongNhan.TN_VER = "TN-23 do mua them + tra phieu (13/12)"` (dòng 43).
- Thay `IAUTO_BUY_PRICES` (dòng 858-863, khai báo ở 859) bằng:
  - `BUY_PRICES_LV1` = bảng iAuto Back/thành nhà (Class106.cs:34885): `4900,14700,21420,28350,7140,9450,7350,17010,14175,12250,17850,23625,9800,14280,18900`.
  - `BUY_PRICES_LV2` = bảng iAuto Go/thành bạn (Class106.cs:34701): như trên **không có 4900**.
  - Chú thích: "Bảng giá nhóm hàng chính theo cấp shop (iAuto). Nâng cấp shop thì sửa bảng; giá ngoài bảng log 'TN-23 gia la'".
  - `LE_FALLBACK = { home = 4900, friend = 9450, prio = { 4900, 7140, 9800 } }` (A.4).
  - `LE_MSG_KEYS = { "đạt ngưỡng", "vượt ngưỡng", "hạn mức cao nhất", "ngân phiếu không đủ", "tay nải đã đầy", "túi đã đầy" }` (UTF-8; so bằng `U().HasRecentSysMsg(k, 5)` như dòng 1264).
- State mới: `st.extra = {}` (def → {qty, city, buyP}), `st.mainBought = {}` (def → true, hàng chính mua trong lượt shop hiện tại), `st.mainSoldHere`, `st.leMode` (đang ở bước tiền lẻ), `st.leStage`, `st.shopTh` (ngưỡng đã tính cho shop hiện tại: {scene, giaMin, giaChinhMin, fallback}), `st.tra` (máy trạng thái trả phiếu), `st.traFailStop`.
- `NewState()` (dòng 69-72): thêm `extra = {}`.
- `ResetSellState(st)` (dòng 91-103): thêm `st.mainSoldHere = nil; st.mainBought = {}; st.leMode = nil; st.leStage = nil; st.shopTh = nil`. **Không** xoá `st.extra` ở đây (đồ mua thêm phải sống qua đổi chiều).
- `ResetTam/StartGo/StartBack` (dòng 106-165): thêm `st.tra = nil; st.traFailStop = nil`.

### 2.2 A — tính ngưỡng theo shop (hàm mới `ShopThresholds(items, scene)`)
- Gọi trong `BuyGoods` (dòng 902) sau `local items = ShopItems()`; cache vào `st.shopTh` theo `scene` (tính lại khi `st.shopTh == nil` hoặc `st.shopTh.scene ~= scene`, hoặc sau `ReopenShop`, dòng 1240-1261 — thêm `st.shopTh = nil` ở đó).
- `items` có sẵn `price` (tprice qua `CityPrice`, dòng 591-598) và `amount` (tồn kho từ `City:EnumCityShop`, dòng 521-530/614). "Còn hàng" = `it.amount > 0 and it.price > 0`.
- `lvTbl = (scene == C.HomeCityMapId) and BUY_PRICES_LV1 or BUY_PRICES_LV2`.
- `giaMin` = min price các ô còn hàng; `giaChinhMin` = min price các ô còn hàng có `lvTbl[price]`; `nil` nếu không có.
- Mỗi ô còn hàng có giá không thuộc `lvTbl`: log 1 lần/ shop `"TN-23 gia la <gia> tai <map>"`.
- Dự phòng (A.4) khi `items` rỗng hoặc mọi giá <= 1: `giaChinhMin = (scene == home) and 4900 or 9450`, `giaMin = 4900`, `fallback = true`, log `"TN-23 dung nguong du phong"`. Khi fallback, tầng tiền lẻ ưu tiên giá trong `LE_FALLBACK.prio`.
- Log 1 lần mỗi lần tính: `string.format("TN-23 shop %d giaMin=%s giaChinhMin=%s tien=%s", scene, tostring(giaMin), tostring(giaChinhMin), tostring(cash))`.

### 2.3 A + B — PickBuy (dòng 865-900) thành 2 bước, BuyMode 0
Thứ tự trong một tick (vẫn trả về 1 món / tick như cũ, thêm cờ `isExtra`):
1. **Bước 1 mua chính** khi `not st.leMode`: tầng 1 = món còn hàng, `price <= cap`, `lvTbl[price]`, chọn giá cao nhất (giữ cách TN-21c). Tầng 2 = HistSpread > 0 (dòng 652-657) chỉ xét món **không** thuộc `lvTbl`. Có món → `isExtra = false`.
2. Chuyển sang tiền lẻ (`st.leMode = true`, log `"TN-23 sang buoc tien le (<ly do>) tien=.."`) khi bước 1 không có món, hoặc `cash < giaChinhMin`, hoặc `giaChinhMin == nil` (hàng chính hết), hoặc `U().HasRecentSysMsg` khớp một key trong `LE_MSG_KEYS` (E.6). Bỏ tầng 3 cũ "vét tiền lẻ" khỏi bước 1 — nó trở thành bước 2.
3. **Bước 2 tiền lẻ** chỉ khi `cash >= giaMin` (dùng `cap = min(cash, st.maxAfford)` như dòng 879-881). **[DIỄN GIẢI A.2]** theo `st.leStage`:
   - stage 0: mức giá thấp nhất (`giaMin`) còn hàng và `<= cap`; trong cùng mức ưu tiên def **chưa có trong túi** (B) → mua 1 lần, sang stage 1.
   - stage 1: mức giá kế tiếp (giá phân biệt nhỏ thứ hai) còn hàng và `<= cap`, cũng ưu tiên def chưa có trong túi → mua 1 lần (không có/không đủ tiền thì bỏ qua), sang stage 2.
   - stage 2 (lặp): món đắt nhất còn hàng có `price <= cap` → mua; lặp mỗi tick tới khi không còn món nào.
   - Fallback (A.4): stage 0/1 dùng thứ tự `LE_FALLBACK.prio`.
   - Món trả về ở bước 2 có `isExtra = true`.
4. Trong `st.pendingBuy` (dòng 1355-1364) thêm `extra = it.isExtra`. Ở chỗ xác nhận mua thật (dòng 1329-1338): nếu `pb.extra` và `not st.mainBought[pb.def]` → `st.extra[pb.def] = { qty = (cũ.qty or 0) + 1, city = pb.here, buyP = pb.price }`, log `"TN-23 danh dau do mua them <ten> gia <p> tai <map>"`, `SaveState()`; nếu `not pb.extra` → `st.mainBought[pb.def] = true` và nếu `st.extra[pb.def]` đang có với `city == pb.here` thì xoá (món vừa chính vừa thêm → chính, B). Nếu `pb.extra` mà `st.mainBought[pb.def]` → không đánh dấu (B).
5. Mua hụt ở bước 2 (dòng 1339-1351): giữ cơ chế `maxAfford = price - 1`; `noGain >= 2` thì kết thúc như cũ (Bước C, dòng 1370-1395).
6. Chiều Đi (thành nhà → mua tại nhà) và chiều Về (mua tại thành bạn) dùng cùng hàm; thành bạn tự không có 4900 vì `BUY_PRICES_LV2` không chứa 4900 (A.3).

### 2.4 D — SellGoods (dòng 720-850)
- Đầu hàm: dọn `st.extra`: def nào không còn trong `bagGoods` → xoá (B "bán xong"), `SaveState()` nếu có thay đổi.
- Hàm phân loại `IsExtra(def, here)`: `st.extra[def] ~= nil`. Mất dấu → hàng chính.
- Vòng 1 (thay vòng dòng 784-854, nhánh có `buyP/sellP` dòng 786-832):
  - Hàng chính `ratio > ratioNeed` → bán như cũ (giữ toàn bộ logic sellTry/sellSwitch/sellStuck), đặt `st.mainSoldHere = true`.
  - Hàng chính `sellP > buyP` mà chưa đạt → `waiting = true` (như cũ). Đặt biến cục bộ `mainWaiting = true`.
  - Đồ mua thêm `ratio > ratioNeed` → bán ngay (dùng cùng `SellOne` + sellTry), log `"TN-23 ban do mua them dat max <ten> sell=.. buy=.."`.
  - Đồ mua thêm chưa đạt → **không bao giờ** đặt `waiting`; đưa vào danh sách `kem` nếu `st.extra[def].city ~= here` (S4).
- Sau vòng 1: nếu `st.mainSoldHere and not mainWaiting` → bán hết các món trong `kem` (cùng cơ chế SellOne/sellTry), log mỗi món `string.format("TN-23 ban kem do mua them %s sell=%d buy=%d", ...)`, `sold = sold + 1`.
- Nhánh không có `KL3D_BagItemParam` (dòng 833-853, theo origin): giữ nguyên, nhưng đồ mua thêm không bao giờ gây chờ (nhánh này vốn không chờ).
- `HasMaxPriceGoods()` (dòng 666-677): giữ nguyên (đồ mua thêm đạt x3 cũng tính).
- `st.mainSoldHere` reset trong `ResetSellState` (đổi chiều / mở lượt shop mới).

### 2.5 E.6 — câu báo hạn mức
Chỉ ảnh hưởng mua: đặt `st.leMode = true` (mục 2.3 bước 2). Không trả phiếu ở thành bạn (hàm trả phiếu chỉ gọi khi `scene == home`).

### 2.6 E — trả phiếu có xác nhận (hàm mới `TraPhieu(nowMs, cash, fullNeed, why)`)
Thay khối dòng 1161-1183. Thứ tự trong `Step` tại thành nhà (sau bước 1 nhận phiếu, sau `GoNpc` tới NPC):
1. Bước 1 nhận phiếu (dòng 1105-1131): giữ. Thêm: sau khi chọn dòng nhận, tick sau nếu `FindNote()` có phiếu → log `"TN-23 nhan phieu moi cash=.."` và dọn `st.extra` theo S7. Đếm số lần chọn nhận mà vẫn chưa có phiếu: > 5 lần liên tiếp → log `"TN-23 NHAN_PHIEU_THAT_BAI"`, trả `"TN_NHAN_PHIEU_THAT_BAI"` và dừng như `shopStoppedScene` (dòng 1080-1090).
2. `st.traFailStop` → trả `"TN_TRA_PHIEU_THAT_BAI"` mỗi tick (đặt ngay đầu Step cạnh dòng 1080-1098); xoá bởi `ResetTam/StartGo/StartBack`.
3. **E.2 đầy trước bán:** `scene == home and cash and fullNeed and cash >= fullNeed` (**bỏ** điều kiện `st.mode == "BACK"` và `goods == 0`; iAuto kiểm ở nhánh Back = thành nhà) → đóng shop nếu mở, log 1 lần `"TN-23 tra phieu day truoc ban cash=.. full=.."`, gọi `TraPhieu`.
4. **TN_TRA_PHIEU_MIN giữ:** `canSubmitFallback` (dòng 1165) giữ điều kiện cũ, nhưng cũng gọi `TraPhieu` (có xác nhận) thay vì bấm mù.
5. Bán (2.4), rồi **E.4 đầy sau bán:** thay khối dòng 1307-1315: sau khi bán xong (không bán thêm, không chờ) ở thành nhà, đọc lại `NoteMoney`; `cash >= fullNeed` → đóng shop, log `"TN-23 tra phieu day sau ban cash=.. full=.."`, gọi `TraPhieu` (bỏ điều kiện `st.mode == "BACK"`).
- `TraPhieu` = máy trạng thái `st.tra = { lan = i, at = ms, cash0 = cash }`:
  - Nếu chưa có `st.tra` hoặc đã qua `>= 1333` ms từ `st.tra.at`: kiểm tra kết quả lần trước (nếu có): **thành công** khi `FindNote()` không còn phiếu, hoặc tiền phiếu mới `< st.tra.cash0` (phiếu đã đổi). Thành công → đếm lượt (giữ nguyên các dòng 1170-1179: doneTurns/sessionTurns/todayTurns, buyFloor, tradedAt, shopEmptyAt, forceSubmit, mode="GO", ResetSellState), log `"TN-23 tra/nhan lan i/5 ket qua OK cash=.. full=.."` và `"Thương nhân: hoàn trả phiếu ..."` như cũ, `st.tra = nil`, `SaveState()`.
  - Chưa thành công: nếu `lan >= 5` → log `"TN-23 TRA_PHIEU_THAT_BAI cash=.. full=.."`, `st.traFailStop = true`, `st.tra = nil`, `SaveState()`, trả `"TN_TRA_PHIEU_THAT_BAI"`. Ngược lại `lan = lan + 1`, `TalkOption(OPTS_TRA, KEY_TRA, nowMs)` + `DoConfirm` nếu có, log `"TN-23 tra/nhan lan i/5 ket qua <da bam / khong bam duoc dong tra>"`, `st.tra.at = nowMs`.
  - Trong lúc chờ 1333 ms: trả `"TN_TRA_PHIEU_CHO"`.
- Nhận phiếu mới để bước 1 làm ở tick sau (S6).
- Ghi chú cũ vs TN-23 thành comment tại chỗ: cũ = chỉ trả khi túi rỗng, bấm mù, đếm lượt ngay; TN-23 = trả cả trước khi bán, xác nhận 5 lần, dừng rõ ràng.

### 2.7 B — lưu file trạng thái
- `SaveState` (dòng 345-377): thêm dòng `extra=def:qty:city:buyP,def:qty:city:buyP` (giống `origin=` dòng 361-365).
- `LoadState` (dòng 379-431): đọc `k == "extra"` bằng `string.gfind(v, "(%d+):(%d+):(%d+):(%d+)")` (Lua 5.0, giống dòng 407) vào `st.extra`. Hỏng/thiếu → `st.extra = {}` (mất dấu → hàng chính).

### 2.8 Để test được (bắt buộc)
- Xuất các hàm thuần cho harness: `ModThuongNhan._T = { ShopThresholds = ShopThresholds, PickBuy = PickBuy, SellGoods = SellGoods, TraPhieu = TraPhieu, SaveState = SaveState, LoadState = LoadState, BUY_PRICES_LV1 = BUY_PRICES_LV1, BUY_PRICES_LV2 = BUY_PRICES_LV2 }` ở cuối file. Không đổi hành vi.
- Mọi hàm mới chỉ gọi game qua `U()`, `KL3D_*`, `City`, `Player` như code hiện có (để harness thay thế được).

### 2.9 Ràng buộc
- Lua 5.0.1: không `#`, không toán tử `%`, không `string.gmatch`/`string.match`, không `...`, không `s:method()` trên chuỗi, không biến `L[`, chuỗi không chứa `\` (dùng `string.char(92)`), dùng `table.getn`, `string.gfind`, `math.mod`.
- Giữ log chẩn đoán cũ (comment lại, không xoá). Không sửa C#/C++. Ghi mục `45j [TN-23]` (45i là QB-11 của phiên khác; chỉ CHÈN thêm mục của mình vào cuối file, đọc lại file ngay trước khi sửa, không viết lại cả file) vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không chạy lệnh terminal, không commit.
- Không rõ / không làm được theo spec → ghi vào mục "CÂU HỎI CHO CLAUDE" trong câu trả lời, không tự ý làm khác.

---

## PHẦN 3 — Sửa sau check test lần 1 (Claude, 13/12)
Check test lần 1 chạy harness trên chính Lua 5.0.1 của game (LuaPlus.dll): 43/45 ca qua. agy sửa đúng 2 điểm dưới, không đụng phần khác:

**F1 (bắt buộc, ca E10): đếm nhầm lần thử khi chưa bấm được dòng.** `TraPhieu` tăng `st.tra.lan` cả khi `TalkOption(OPTS_TRA, ...)` trả `false` (hội thoại vừa mở, lựa chọn chưa hiện). Harness: 5 lần đầu không hiện lựa chọn → `TN_TRA_PHIEU_THAT_BAI` sau ~7 s mà **chưa bấm trả lần nào** → dừng oan.
- Sửa: chỉ lần **đã bấm được** (`clicked == true`) mới tính vào 5 lần. Lần không bấm được: thử lại sau >= 1333 ms, đếm riêng `st.tra.miss`; `miss >= 10` → log `"TN-23 TRA_PHIEU_THAT_BAI (khong bam duoc dong tra)"`, `st.traFailStop = true`. Bước kiểm tra kết quả (phiếu mất / tiền giảm) vẫn chạy trước mỗi lần thử như hiện tại.
- Bước 1 nhận phiếu: cùng cách — `st.nhanTry` chỉ tăng khi lần trước **bấm được** dòng nhận; lần không bấm được đếm riêng, `>= 10` → `"TN-23 NHAN_PHIEU_THAT_BAI (khong bam duoc dong nhan)"` và dừng như hiện tại.

**F2 (ca E5): log "sau ban" không bao giờ xuất hiện.** Sau khi bán, `Step` trả `"TN_BAN"`; tick sau khối E.2 (trước khi mở shop) bắt được phiếu đầy và log `"tra phieu day truoc ban"`, nên nhánh E.4 hầu như không chạy. Hành vi trả đúng, chỉ sai nhãn log Sandy dùng để kiểm trong game.
- Sửa: thêm `st.soldHomeVisit = true` khi `SellGoods` trả `sold > 0` lúc `scene == home`. Trong khối E.2: nếu `st.soldHomeVisit` thì log `"TN-23 tra phieu day sau ban cash=.. full=.."` và `why = "sau_ban"`, ngược lại giữ `"truoc ban"`. Xoá `st.soldHomeVisit` trong `ResetSellState` và khi `TraPhieu` thành công.

Cập nhật mục `45j [TN-23]` trong `THAY_DOI_VA_SUA_LOI.md` (đọc lại file ngay trước khi sửa, chỉ sửa mục 45j, không đụng mục 45i QB-11).
