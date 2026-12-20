# SPEC 46y (SM-03): Q Sư Môn yêu cầu tới môn phái khác nhưng Auto chạy trong map phái mình

- Ngày: 2026-12-20. Yêu cầu Sandy 12:04: "Q môn phái hiện tại chưa chính xác, như những q này là yêu cầu tới môn phái, nhưng acc lại cứ chạy trong map của đúng môn phái nhân vật => sai, rà lại fix code và những q khác tương đương."
- Phân tích: Claude (chỉ đọc). Code: agy. Mã changelog 46y (46w = GHOST-01, 46x = Q3).

## 1. Bằng chứng (log `bin/logs/Auto_2026-12-20.log`, ZzHàNhizZ, phái Tinh Túc scene 16)
| Giờ | Q | Memo (rút gọn) | Auto làm |
|---|---|---|---|
| 10:07:15 | loại 4 (phó bản) | `Các hạ đi tìm #YMộ Dung Thùy#W ở phái #GMộ Dung#W #{_INFOAIM69, 109, 284, Mộ Dung Thùy}` → dẫn đi Thủy các phó bổn | Nói NPC phó bản **Tinh Túc** (128,78, script 227901) → không có dòng → hủy Q, chờ 15 phút |
| 11:54:53 | loại 6 (thu thập 5 món) | `tìm 5 ... Khôi Giáp Thất Lạc (40004508) ... tại#Y Mộ Dung#W` | "thu thap ... tai map 16" → nhặt 10 phút ở **Tinh Túc**, mọi điểm sai mã |

## 2. Nguyên nhân (file:dòng)
1. **Loại 4 luôn dùng phó bản phái mình** — `lua/modules/mod_su_mon.lua:1863-1867` (`Work`, nhánh `qType == 4`): gọi `WorkFuBen(sect, …, sect, info.fb…)`, bỏ qua `_INFOAIM` trong memo. Kiếm Long giao loại 4 sang phái khác.
2. **Loại 6 chỉ dò tên map trong scene 9..17** — `mod_su_mon.lua:1274-1316` (`ResolveGatherMap`): tên sau "tại #Y…#W" chỉ so với 9 phái TLBB gốc. "Mộ Dung" (Kiếm Long thêm, client scene **199 "Mộ Dung Sơn Trang"**, `lua/kl_map_graph.lua:76`) không khớp → rơi về `sect` (16).
3. **Tuần tra loại 6 dùng vùng của phái mình khi map đích không có bảng vùng** — `mod_su_mon.lua:1771` (`SECT_BY_SC[targetMap] or info`).
4. **Số scene trong `_INFOAIM` là id server, không phải id client** với phái Kiếm Long thêm: memo ghi `284`, client là `199` (`284` không có trong `KLMapGraph.Known`). Giống Q3: server scene 48 ↔ client 80. 9 phái gốc (9..17) trùng id nên trước giờ không lộ.
5. **`_INFOAIM` có khoảng trắng sau dấu phẩy** (`_INFOAIM69, 109, 284, …`) → mẫu `"_INFOAIM(%-?%d+),(%-?%d+),(%-?%d+)"` ở `lua/modules/kl_quest.lua:86` (`ParseAim`) và `:96` (`AllAims`) **không khớp** → coi như memo không có điểm.
6. Quay về sau phó bản: `WorkFuBen` (`mod_su_mon.lua:1068`) chỉ chấp nhận `ui.GetScene() == sect`; phó bản phái khác trả về map phái đó → sau 20 s `Stop("FB_KHONG_VE_MAP_PHAI")`.

Q tương đương bị cùng lỗi khi điểm nằm ở phái Kiếm Long thêm: loại 1 (mua), 2 (đưa thư), 7 (khai quang), 8 (phó bản phái khác), 9 (diệt quái) — đều đi theo `aim.scene` thô (id server) → đích sai/không tới được. Loại 3 (dùng vật tại vùng phái mình) và 5 (Huyền Vũ Đảo) không đổi.

## 3. Sửa

### 3.1 `lua/modules/kl_quest.lua` (chỉ 2 mẫu)
- `ParseAim` và `AllAims`: cho phép khoảng trắng: `"_INFOAIM%s*(%-?%d+)%s*,%s*(%-?%d+)%s*,%s*(%-?%d+)"`. Phần lấy tên trong `AllAims` dò dấu `,` ngay sau số thứ 3: bỏ qua khoảng trắng trước dấu `,` (dùng `string.find(s, "^%s*,", i2 + 1)`). Không đổi gì khác trong file.

### 3.2 `lua/modules/mod_su_mon.lua`
1. Bảng mới (gần `ModSuMon.SECT`):
   ```lua
   -- id scene server trong _INFOAIM -> id scene client (phái Kiếm Long thêm). Nguồn: log 20/12 (Mộ Dung Thùy 69,109 "284" = Mộ Dung Sơn Trang 199)
   ModSuMon.SERVER_SCENE = ModSuMon.SERVER_SCENE or { [284] = 199 }
   -- Tên phái (bỏ dấu, chữ thường) -> scene client, dùng khi memo ghi "ở phái #G…#W" / "tại #Y…#W"
   ModSuMon.SECT_NAME_SCENE = ModSuMon.SECT_NAME_SCENE or { ["mo dung"] = 199 }
   ```
2. `local function SceneByName(rawName)`: `want = FoldMapName(rawName)` (dời `VASCII`/`FoldMapName` lên trước nếu cần). Rỗng → nil. Thứ tự: (a) `ModSuMon.SECT_NAME_SCENE[want]`; (b) scene 9..17 tên (`Q.SceneName`) gập bằng `want`; (c) mọi `KLMapGraph.Scenes` gập bằng `want`; (d) như (b) rồi (c) nhưng chứa nhau (`string.find` 2 chiều). Không thấy → nil.
3. `local function MemoSectName(memo)`: tên giữa `"phái #G"` và `"#W"` (so chữ "phái" bằng `U().ToGame` + `U().GL` như `ResolveGatherMap`), nếu không có thì tên sau "tại" và `#Y` … `#W` (tái dùng phần dò trong `ResolveGatherMap`). Trả chuỗi thô hoặc nil.
4. `local function NormalizeScene(sc, memo, sect)`:
   - `sc == nil or sc < 0` → `sect`.
   - `KLMapGraph and KLMapGraph.Known and KLMapGraph.Known[sc]` → `sc`.
   - `ModSuMon.SERVER_SCENE[sc]` → giá trị đó.
   - `SceneByName(MemoSectName(memo))` có → giá trị đó; đồng thời **học**: `ModSuMon.SERVER_SCENE[sc] = kết quả` và log 1 lần `"[SM] map server " .. sc .. " = map " .. kq .. " (theo tên phái trong memo)"`.
   - Còn lại → `sc` và log 1 lần `"[SM] không rõ map server " .. sc .. ", memo: "` + memo.
5. `FilterAims(memo, sect)`: thay `if a.scene < 0 then a.scene = sect end` bằng `a.scene = NormalizeScene(a.scene, memo, sect)`.
6. `WorkType8` và `WorkType9`: sau `Q.ParseAim`, `aim.scene = NormalizeScene(aim.scene, m.memo, sect)` (bỏ các dòng `if aim.scene < 0 then …`). `WorkType8`: nếu `SECT_BY_SC[targetSc]` không có thì `fbScript = -1` (KHÔNG đoán phái gần nhất theo toạ độ nữa — xoá vòng `bestD`).
7. **Loại 4** (`Work`): đọc `aim = Q.ParseAim(m.memo)`; có `aim` thì chuẩn hoá scene; nếu `aim.scene ~= sect` → `return WorkType8(sect, m, list, nowMs)` (đi phái khác); ngược lại giữ nguyên nhánh cũ (phó bản phái mình). Log 1 lần khi chuyển: `"[SM] loại 4 ở phái khác: map " .. aim.scene .. " (" .. aim.x .. "," .. aim.y .. ")"`.
8. `WorkFuBen`:
   - Chọn dòng vào phó bản: giữ `o.t == 10 or o.script == fbScript`; thêm: khi `fbScript <= 0` thì cũng nhận dòng có chữ khoá `{ "khiêu chiến", "phó bản", "phó bổn", "tiến vào" }` (qua `Q.HasKey(o.text, …)`), không nhận dòng chỉ có `kind=text` / `script = -1`.
   - Về sau khi hủy Q phó bản: chấp nhận `ui.GetScene() == sect or ui.GetScene() == targetSc` (cả 2 chỗ trong nhánh `fbAbandonWait`).
9. **Loại 6**:
   - `ResolveGatherMap`: thay 2 vòng `for sc = 9, 17` bằng `SceneByName(rawMap)`. Không thấy thì giữ `fallbackSc` / `sect` như cũ nhưng log 1 lần `"[SM] thu thap: khong ro map '" .. rawMap .. "', tam dung map phai minh"`.
   - Đi tới map đích không có `SECT_BY_SC` (vd 199): đích di chuyển = điểm cổng vào map đó lấy từ `KLMapGraph.Gates` (cổng có `tới scene == targetMap`, dùng toạ độ của cổng **ở map đích theo chiều ngược lại** nếu có: cổng `{targetMap, x, y, …}` thì lấy (x, y) lệch 6 ô về phía tâm (100,100)); không có thì (100,100). Chỉ cần vào được map: code đã dừng chạy khi `curSc == targetMap`.
   - Tuần tra khi map đích không có bảng vùng: **không** dùng vùng phái mình. Lần đầu vào map lưu `qs.gEntryX/Y` = vị trí lúc vào; vùng tuần tra = 4 ô vuông 30x30 quanh điểm đó (trái-trên, phải-trên, trái-dưới, phải-dưới, kẹp toạ độ ≥ 5). Log 1 lần `"[SM] map " .. targetMap .. " khong co bang vung, tuan tra quanh diem vao (x,y)"`.
10. Không đổi: nhận/trả Q ở NPC phái mình, loại 3, loại 5, GUI, Core.

## 4. Kiểm tra
1. Lua 5.0.1 (CLAUDE.md). Nạp thử trong game: dòng "Đã nạp AutoLua" sạch lỗi.
2. Giả lập tay: `ParseAim("#{_INFOAIM69, 109, 284, Mộ Dung Thùy}")` → x=69,y=109,scene=284; `AllAims` → name "Mộ Dung Thùy". `NormalizeScene(284, memo loại 4)` → 199. `ResolveGatherMap(memo loại 6)` → 199. Memo cũ `_INFOAIM91,44,17,Mai Kiếm` → 17 (không đổi).
3. Sandy thử: nhận Q đến khi gặp Q ở phái khác (Mộ Dung): Auto phải chạy sang Mộ Dung Sơn Trang (199) qua cổng Kính Hồ (5: 50,142); loại 4 nói Mộ Dung Thùy (69,109) và vào Thủy các; loại 6 nhặt Khôi Giáp Thất Lạc ở 199. Gửi log có "[SM]" và "nói NPC phó bản".

## 5. Rủi ro
- Chỉ biết 1 cặp id server→client (284→199). Phái Kiếm Long khác (nếu có) được học theo tên phái trong memo; tên không khớp thì log "không rõ map server" để bổ sung bảng.
- Dòng vào phó bản Thủy các chưa biết loại/script: chữ khoá ở 3.2.8; hụt 2 lần thì hủy Q như cũ, log các dòng để bổ sung.
- Điểm thu thập ở 199 chưa có trong bảng GrowPoint: dùng cơ chế tự học mã (đã có).

## 6. 46y-2: Dịch trạm đi thẳng phái → phái và thành → phái Kiếm Long (Sandy 12:15, kèm ảnh)
Ảnh Sandy: Lý Thừa Phong (Tô Châu) có dòng `Quay về môn phái` (990010/1000), `Thành Thị - …` (990010/1001..1016), `Đi đến các môn phái` (990010/1011) → danh sách con có thanh cuộn: `Môn Phái - Thiên Long / Nga Mi / Võ Đương / Minh Giáo / Cái Bang / Mạn Đà / Đường Môn / Mộ Dung / Côn Luân / Vạn Kiếm Cốc / Ác Nhân Cốc …`. NPC dịch trạm ở **từng môn phái** (bảng `GAutoAdapter.MON_PHAI`, vd Thiên Lang Tử 16: 99,150) cũng có `Đi đến các môn phái`. Hiện đồ thị chỉ có thành↔phái (9 phái gốc) và phái→thành; log 12:09 đi Tinh Túc → Tô Châu → Kính Hồ → Mộ Dung (3 bước) thay vì 1 bước.

Mã dòng đã biết (changelog 43l, 46r): 9 phái gốc `990010/<opt>`: Tinh Túc 0, Tiêu Diêu 1, Thiếu Lâm 2, Thiên Sơn 3, Thiên Long 4, Nga Mi 5, Võ Đương 6, Minh Giáo 7, Cái Bang 8. Phái Kiếm Long thêm: chưa biết opt → khớp theo tên dòng.

Sửa **chỉ** `lua/gauto_adapter.lua`:
1. Bảng mới sau `MON_PHAI`: `GAutoAdapter.KL_SECT = GAutoAdapter.KL_SECT or { [199] = { short = "Mộ Dung" } }` — phái Kiếm Long thêm đã biết scene client (chưa biết toạ độ NPC dịch trạm ở đó nên chỉ làm **đích**, không làm điểm xuất phát). Ghi chú: Đường Môn / Mạn Đà / Côn Luân / Vạn Kiếm Cốc / Ác Nhân Cốc chưa có scene trong sơ đồ → chưa thêm.
2. `GetEdges`, trong khối `if useDT then` thứ hai, sau vòng `MON_PHAI` hiện có, thêm:
   - **Phái → phái** (9 phái gốc): với mỗi `sc` và `sc2` khác nhau trong `MON_PHAI`, nếu không `_dt.bad["mp"..sc..">"..sc2]`: cạnh `gatetype = "mp"`, `mapid = sc`, `gateposx/y = MON_PHAI[sc].x/y`, `cands = { MON_PHAI[sc] }`, `tomapid = sc2`, `destName = MON_PHAI[sc2].short`, `dtOpt = MON_PHAI[sc2].dtOpt`, `menu = "các môn phái"`, `label = "NPC mon phai -> mon phai"`.
   - **Thành → phái KL** và **phái → phái KL**: với mỗi `t, ks` trong `KL_SECT`: mỗi thành `b` trong `DICH_TRAM` (khóa `"mp"..b..">"..t`, `cands = DICH_TRAM[b]`) và mỗi `sc` trong `MON_PHAI` (khóa `"mp"..sc..">"..t`, `cands = { MON_PHAI[sc] }`): cạnh như trên với `destName = ks.short`, **không** `dtOpt`, `menu = "các môn phái"`, `label = "Dich tram -> mon phai KL"`.
   - Các cạnh này đặt SAU cạnh cổng/dịch trạm cũ (BFS vẫn chọn vì ít bước hơn).
3. `UseDichTram`, phần chọn dòng theo tên (`want`): khi `hop.menu` có (đích là môn phái) thì dùng danh sách cấm **không có** `"môn phái"` (hiện `DT_NEVER_KEYS` chứa "môn phái" làm hỏng dòng `Môn Phái - Mộ Dung`). Đặt `local DT_NEVER_SECT_KEYS = { "thiết tượng", "cửu châu", "rời khỏi", "hủy", "thôi", "kết thúc" }` và chọn bảng theo `hop.menu`. So tên: `want` = `DtLow(ToGame(destName))`, dòng phải chứa `want`; ưu tiên dòng ngắn nhất (giữ như cũ).
4. Log mã dòng 1 lần: lần đầu thấy hộp dịch trạm có dòng bắt đầu bằng "Môn Phái - " (sau khi mở menu "các môn phái"), gọi `DtLogOptions("Dich tram: danh sach mon phai (" .. GN(c.name) .. ")", true, opts)` (mỗi dòng 1 log kèm script/opt); cờ `GAutoAdapter._dt.sectListLogged` (một lần mỗi lần nạp).
5. Học opt: khi bấm được dòng của cạnh `KL_SECT` (không có `dtOpt`) thì ghi `GAutoAdapter.KL_SECT[t].opt = pick.opt` và log `"Dich tram: hoc ma mon phai " .. GN(short) .. " = 990010/" .. opt`; lần sau dùng như `dtOpt` (gán `dtOpt = ks.opt` khi tạo cạnh nếu đã có).
6. Không đổi chỗ khác. Hỏng (không có dòng) thì cơ chế `DtNext` / `_dt.bad` hiện có bỏ cạnh và đi cổng như cũ.

Kiểm tra: lộ trình từ Tinh Túc tới 199 phải còn 1 bước `16(99,150)->199` qua Thiên Lang Tử: log "mo menu 'Đi đến các môn phái'", danh sách môn phái (mỗi dòng có script/opt), "bam dong 'Môn Phái - Mộ Dung'", "Doi map: 16 -> 199". Từ thành tới Mộ Dung cũng 1 bước qua dịch trạm thành.

## 7. 46y-3: Môn phái Mộ Dung là map 435, không phải 199 (log 12:27)
Log 12:27:18: danh sách dịch trạm Lý Thừa Phong: Tinh Túc 0, Tiêu Diêu 1, Thiếu Lâm 2, Thiên Sơn 3, Thiên Long 4, Nga Mi 5, Võ Đương 6, Minh Giáo 7, Cái Bang 8, **Mạn Đà 9, Đường Môn 10, Mộ Dung 11, Côn Luân 17, Vạn Kiếm Cốc 14, Ác Nhân Cốc 15** (script 990010). Bấm "Môn Phái - Mộ Dung" → `Doi map: 1 -> 435` ("Mộ Dung Sơn Trang 2" trong dữ liệu GAuto) — đó là map môn phái. 199 "Mộ Dung Sơn Trang" là map dã ngoại khác → Auto lại tìm đường rời 435 đi 199 và kẹt ở (45,228).

Sửa (giá trị phải **gán đè** sau dòng `X = X or {...}`, vì bảng cũ còn trong bộ nhớ khi nạp lại):
1. `lua/gauto_adapter.lua`: sau dòng khai báo `GAutoAdapter.KL_SECT`: `GAutoAdapter.KL_SECT[199] = nil` và `GAutoAdapter.KL_SECT[435] = { short = "Mộ Dung", opt = 11 }`. Thêm ghi chú mã các phái KL khác (Mạn Đà 9, Đường Môn 10, Côn Luân 17, Vạn Kiếm Cốc 14, Ác Nhân Cốc 15) — chưa biết map đích nên chưa thêm cạnh.
2. `lua/modules/mod_su_mon.lua`: sau 2 dòng khai báo bảng: `ModSuMon.SERVER_SCENE[284] = 435` và `ModSuMon.SECT_NAME_SCENE["mo dung"] = 435`; sửa chú thích nguồn (284 = map phái Mộ Dung 435, theo dịch trạm 12:27).
3. Không đổi gì khác.

## 8. 46y-4: số map phái Kiếm Long + chống đứng im khi chạy tới điểm thu thập (Sandy 12:42 "Doi map")
Log hôm nay chưa có lượt "Doi map" nào tới phái KL khác. Số map lấy từ dữ liệu GAuto (`lua/gauto_specs_data.lua:528`, `:921`): **Đường Môn = 521 "Đường Gia Bảo"** (dịch trạm Đại Lý 1012 → 521, điểm khinh công "Đường Môn" map 521). Mạn Đà, Côn Luân, Vạn Kiếm Cốc, Ác Nhân Cốc: không có trong sơ đồ / dữ liệu GAuto (Côn Lôn Sơn 433 là map dã ngoại, không chắc là phái) → chưa thêm, chờ log "Doi map" thật.

Log 12:39:04: `[BÁO ĐỘNG][ZzHàNhizZ] ĐỨNG IM 10 phút tại Mộ Dung Sơn Trang (43,287), trạng thái SM_TT_TOI` — loại 6 chạy tới điểm thu thập (25..30, 124..172) bằng `AutoRunToTarget` (`mod_su_mon.lua` khối `if bestD > 2.5`, ~dòng 1785-1793) không có phát hiện kẹt → đứng im mãi.

Sửa:
1. `lua/gauto_adapter.lua`: sau dòng `KL_SECT[435]`: `GAutoAdapter.KL_SECT[521] = { short = "Đường Môn", opt = 10 }`.
2. `lua/modules/mod_su_mon.lua`:
   - Sau các dòng gán đè: `ModSuMon.SECT_NAME_SCENE["duong mon"] = 521`, `ModSuMon.SECT_NAME_SCENE["duong gia bao"] = 521`.
   - Khối chạy tới điểm (`bestD > 2.5`) của loại 6: theo dõi tiến độ trong `qs.gTarget`: `bestD0` (khoảng cách nhỏ nhất đã đạt), `progAt` (lúc `bestD` giảm ≥ 1 ô so với `bestD0`), `startAt`. Khi đổi điểm: log 1 lần `"[SM] toi diem sid=" .. sid .. " (x,y) tu (px,py) d=" .. d`.
     - Chưa có tiến độ ≥ 8 s → đặt `qs.gTarget.useMove = true`: từ đó dùng `GAutoAdapter.MoveTo(best.x, best.y, targetMap, nowMs, 2)` (có thoát kẹt/đi vòng) thay cho `AutoRunToTarget`; log 1 lần `"[SM] AutoRunToTarget khong di chuyen 8 s, doi sang MoveTo"`.
     - Chưa có tiến độ ≥ 45 s (tính cả khi đã đổi MoveTo) → `qs.gBadSid[sid] = true`, `qs.gTarget = nil`, log `"[SM] bo diem sid=" .. sid .. " (khong toi duoc 45 s, dang o (px,py), diem (x,y))"`, trả `"SM_TT_TIM"`.
     - `MoveTo` trả `"KET_CUNG"` → bỏ điểm như trên.
3. Không đổi chỗ khác.
