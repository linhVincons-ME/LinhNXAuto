# Lộ trình Q Bang hội trong iAuto: thành bang ⇄ thành chính ⇄ map Q (REA, 05/12)

Nguồn: `D:\BáoCáo\LNAuto\LAuto\LAuto\src\iAuto\` (bản dịch ngược). Chỉ mô tả hành vi, không chép code.
Toạ độ, scene, tên NPC là của **TLBB** (client iAuto); sang Kiếm Long phải dò lại.
Tài liệu liên quan: `QBang_iAuto.md` (logic từng chữ), `THAY_DOI_VA_SUA_LOI.md` mục 29, 29b.

## 0. Kết luận chính (đọc trước)
- **iAuto không tự tính đường liên map trong máy.** Hàm đi đường chung `Class106.method_324` (`Class106.cs:26627`) gửi **toạ độ hiện tại + map hiện tại + đích** lên **máy chủ của iAuto** (`Class106.smethod_20`, `Class106.cs:26563`, địa chỉ mặc định `http://68.183.181.185/move.php` ở `_i/Properties/Settings.Designer.cs:184`, kèm email/mật khẩu/HWID tài khoản iAuto).
  Máy chủ trả về **1 bước kế tiếp** dạng chuỗi lệnh: `Move(x,y)`, `Talk(npc)`, `Click(chữ dòng hội thoại)`, `Fly(x,y)`, `DownRide`, `ResPet`. Mỗi nhịp iAuto làm 1 bước rồi hỏi lại.
  ⇒ Bảng lộ trình thật nằm trên máy chủ iAuto, **không có trong bản dịch ngược**; mình không lấy được và cũng không được dùng (máy chủ có bản quyền). Muốn đi đúng phải tự dò đường Kiếm Long.
- Tham số gửi máy chủ: `usexaphu` = ô **"Dùng Xa Phu Dịch Chuyển"** (`Setting.Designer.cs:286`, `Class226.Boolean_139`), `usetelepot` = có cho dùng dịch chuyển không, `mapsize`.
- Chỉ vài map đặc biệt (`Class527.Dictionary_0`, `Class527.cs:649`) iAuto mới nhờ auto-path liên map của game: `AutoRunToTargetEx(x,y,scene)` (`Class106.method_325`, `Class106.cs:27304`).

## 1. Vào / ra thành bang
### 1.1 Vào thành bang (`Class106.method_387`, `Class106.cs:31162`)
1. Chọn **NPC bang của thành chính** theo map đang đứng:
   | Đang ở | NPC (TLBB) | Toạ độ | Nguồn |
   |---|---|---|---|
   | Lạc Dương (scene 0) | Phạm Thuần Nhân | (237,236) | `Class576.class530_16` (`Class576.cs:180`) |
   | Đại Lý (scene 2) | Phạm Thuần Lễ | (179,121) | `Class572.class530_34` (`Class572.cs:426`) |
   | scene 246 | Phạm Thuần Hựu | (191,130) | `Class577.class530_3` (`Class577.cs:50`) |
   | **mọi map khác** | NPC bang **Tô Châu** (scene 1) | (322,264) | `Class584.class530_48` (`Class584.cs:500`) |
   Một loại máy chủ khác (`Int32_5 == 2`) dùng bộ toạ độ riêng: Lạc Dương (140,95) Phạm Thuần Nhân, Tô Châu (224,184) Phạm Thuần Tuý, Đại Lý (182,118) "Bang Hội" (`Class106.cs:41819–41845`).
2. Gọi `method_110(NPC)` = `method_324(x, y, scene, …, tới nơi 3 ô, ngựa khi xa 20)` → đi theo các bước máy chủ trả (mục 2).
3. Tới nơi: hội thoại chưa mở thì nói NPC (theo id); mở rồi thì bấm dòng có `#{BHCS_090219_07}` hoặc chữ **"Vào thành"**.
4. Thành bang = scene **501–545** (`Class527.method_2`, `Class527.cs:1813`).

### 1.2 Ra khỏi thành bang
- **Không có hàm riêng.** Khi đang ở thành bang (501–545) mà đích ở map khác, `method_324` gửi lên máy chủ như mọi chỗ khác; máy chủ trả bước ra (đi tới NPC/cổng của thành bang, `Talk`/`Click`).
- Nếu túi có **vật phẩm dịch chuyển** ghi đúng map đích ("dinhviphu" Định Vị Phù, "thodonchau" Thổ Độn Châu, "dialinhchau" Địa Linh Châu, "tholinhchau", "lightdustcapsule") thì **xuống ngựa và dùng luôn** (`Class106.method_404`, `Class106.cs:31520`; dùng ở `:26745–26757`). Ở một máy chủ riêng (14.225.202.84), đang ở thành bang có Định Vị Phù cho map 0/1/2 thì dùng để về thành chính.

## 2. Từ thành chính tới map Q (`Class106.method_324`, `Class106.cs:26627–27300`)
Thứ tự kiểm tra mỗi nhịp:
1. Đã tới (≤ ngưỡng, mặc định 3 ô; Q dùng 8 ô) → xong.
2. Map đích khác map hiện tại:
   - Có vật phẩm dịch chuyển đúng map đích → xuống ngựa, dùng vật phẩm.
   - Chưa cưỡi + có thú cưỡi + không ở map cấm cưỡi → **gọi ngựa rồi thoát nhịp** (không chạy lúc niệm) (`:26758`).
   - Đang theo sau người khác → `Player:StopFollow()` (`method_120`).
   - Map thuộc danh sách đặc biệt → `AutoRunToTargetEx(x,y,scene)` của game.
   - Còn lại → hỏi máy chủ lộ trình (`smethod_20`).
3. Cùng map: một số map có **dãy điểm trung gian viết sẵn** (vd. map `Class513.Int32_0`: "218,81 → 203,89 (fly) → 206,88 → …"; map `Class513.Int32_145`: 11 điểm có `fly`) — chọn điểm gần mình nhất rồi đi điểm kế tiếp (`:26766–26900`). Không thì gửi máy chủ hoặc `AutoRunToTarget(x,y)`.
4. Thực thi bước trả về (`:27012–27300`):
   - `Move(x,y)`: tra **bảng sửa toạ độ** người dùng (`Settings/Point` trong file cấu hình: "x,y" kẹt → "x2,y2", log "Fix: …"); vài điểm sửa cứng (vd. scene 40: (160,295) → (159,287); (304,149) → (288,151)). Xa > ngưỡng mà chưa cưỡi → gọi ngựa, thoát. Rồi `AutoRunToTarget(x,y)`.
   - `DownRide` → xuống ngựa (gỡ buff "Ride"/"ThaiIcons", `method_366`, `:30731`).
   - `Talk(-1)` → nói NPC gần nhất; `Talk(tên)` → nói NPC theo tên/id.
   - `Click(chữ)` → bấm dòng hội thoại chứa chữ (vd. dòng xa phu "Đi Tô Châu").
   - `Fly(x,y)` → xuống ngựa rồi nhảy khinh công tới (x,y).
- **Kẹt**: iAuto không có bộ phát hiện "đứng yên N giây" trong đường đi; nó dựa vào máy chủ trả bước mới mỗi nhịp + bảng sửa toạ độ + điểm trung gian viết sẵn.

## 3. Từng chữ: nhận Q ở đâu, đi đâu, trả ở đâu
Khung chung cả 8 chữ (`Class106.method_7..14`, `Class106.cs:1531–3409`):
- **Nhận/trả Q**: chưa ở thành bang → `method_387` (mục 1.1). Ở thành bang → `method_108("x,y", 3 ô)` chạy tới toạ độ chữ, nói NPC thật gần toạ độ nhất, chu trình trả/nhận (xem `QBang_iAuto.md` 3.2).
- **Đi làm Q**: đọc `{_INFOAIM x,y,scene}` trong mô tả Q → `method_111(x, y, scene, …, tới nơi **8 ô**, ngựa khi xa 20)` = `method_324` ở mục 2. Không có INFOAIM (dạng Tìm/Hộ tống/Hà Sinh Tài) thì về NPC chữ trong thành bang, hoặc tới điểm cố định (Thương hội "65,40,224", Hà Sinh Tài "95,152,0").
- **Tới nơi**: xuống ngựa (`method_366`) trước khi đánh (`method_292`) hoặc nói NPC.
- **Xong Q** (biến 0 = 1) → về thành bang lại bằng `method_387`.

| Chữ | NPC giao (TLBB, trong thành bang) | Đi đâu khi làm |
|---|---|---|
| Xây Dựng (Nha) | gần (100,55) | INFOAIM (nói NPC `#R..#W` / đánh), Hà Sinh Tài (95,152) Lạc Dương |
| Nghiên Cứu (Nha) | gần (100,55) | INFOAIM; Thương hội (65,40) scene 224; điểm ",501" trong thành |
| Khuếch Trương (Trường) | gần (148,96) | INFOAIM; phó bản 142–150, 154 |
| Thương Nghiệp (Mộc Dịch) | (46,91) | INFOAIM; Hà Sinh Tài; phó bản 124 |
| Công Trình (Công) | gần (66,55) | INFOAIM; Thương hội; phó bản 125 |
| Kỹ Thuật (Thư) | gần (74,93) | INFOAIM; Thương hội; phó bản 127 |
| Phát Triển (Lật) | gần (129,99) | INFOAIM; Thương hội; phó bản 126 |
| Quốc Phòng (Binh) | điểm cố định `Class569.class530_18` | 600031: toạ độ từ Tuần La Lệnh trong **scene 501** (thành bang); 600032/33/34: INFOAIM; phó bản 133–141, 155 |

### 3.1 Ví dụ: Xây Dựng "Sơn Việt Tư Tế [120,71]" (Mai Lĩnh Sơn Hoa Viên) — iAuto làm gì
Mô tả Q có `{_INFOAIM120,71,33}` (scene 33). Nhánh INFOAIM của `method_10` (`Class106.cs:2341–2380`):
1. Đang ở thành bang (501–545) → `method_111(120,71,33, 8 ô)`.
2. `method_324`: khác map → gọi ngựa (nếu chưa cưỡi) → hỏi máy chủ iAuto lộ trình từ thành bang tới (120,71) scene 33. Máy chủ trả từng bước: đi tới NPC ra thành → `Talk`/`Click` ra thành chính → đi tới xa phu hoặc cổng → … → `Move(…)` trong Mai Lĩnh. (Các bước cụ thể nằm trên máy chủ, không xem được.)
3. Tới trong 8 ô quanh (120,71):
   - Có **NPC (không phải quái)** đứng đó → nói, bấm tên Q, dòng loại 1, bấm hết.
   - Không có → **xuống ngựa** (`method_366`), đánh quanh điểm (`method_292`).
   - Túi có vật phẩm Q `TaskTools7_10` → dùng.
4. Mỗi nhịp đọc lại sổ: Q biến 0 = 1 (đủ "Hoàng Lê Mộc 1/1") → `Done` → `method_387` về thành bang → tới (100,55) → trả/nhận Q.

## 4. Ngựa và kẹt
| Việc | iAuto |
|---|---|
| Lên ngựa | `method_365` (`:30693`): chưa cưỡi, có thú cưỡi, đã chạy ≥ 5 s, cách lần gọi trước > 10 s → dùng kỹ năng 21. Gọi khi khác map hoặc xa > 20 ô (Q bang); khi gọi thì **không ra lệnh chạy** trong nhịp đó |
| Xuống ngựa | `method_366` (`:30731`): gỡ buff có biểu tượng "Ride"/"ThaiIcons" bằng `Player:DispelBuffByIndex`. Gọi trước khi đánh, nói NPC, dùng vật phẩm dịch chuyển, `Fly` |
| Kẹt | không đếm đứng yên; dựa vào máy chủ lộ trình + bảng sửa toạ độ `Settings/Point` + dãy điểm trung gian viết sẵn cho vài map |

## 5. So với LinhNXAuto (QB-5)
| Việc | iAuto | LinhNXAuto |
|---|---|---|
| Đường liên map | máy chủ iAuto trả từng bước (có dữ liệu đúng cho client đó) | dữ liệu cổng GAuto (TLBB) tìm BFS trong máy; vd. Lạc Dương → xa phu (235,322) → Tô Châu → Tây Hồ → Võ Di → Mai Lĩnh. Cổng/xa phu sai với Kiếm Long thì kẹt |
| Vào thành bang | NPC bang theo thành đang đứng, mặc định Tô Châu (322,264) | `ModQBang.GATE` theo map, mặc định về Lạc Dương (scene 0) |
| Ra thành bang | máy chủ trả bước / vật phẩm dịch chuyển | MoveTo sang map đích (dữ liệu GAuto không có cổng ra của thành bang Kiếm Long) |
| Vật phẩm dịch chuyển | dùng nếu ghi đúng map | chưa có |
| Ngựa | khác map / xa > 20 ô | khác map / xa > ô "Ngựa khi xa" (25) |
| Kẹt | bảng sửa toạ độ + điểm trung gian | đứng yên 4,5 s → đi vòng 2 lần → lần 4 dừng Q bang, log `KET_LO_TRINH` |
| Tới điểm Q | 8 ô | 8 ô (TalkAt) / bán kính đánh |

## 6. Việc cần làm cho Kiếm Long (đề xuất)
1. Sandy chạy tay 1 lần mỗi đường hay dùng, mình ghi lại thành bảng lộ trình riêng của Kiếm Long (thay cho máy chủ iAuto):
   - Thành bang → thành chính: NPC + dòng bấm.
   - Thành chính → các map Q (Mai Lĩnh, …): xa phu/cổng, toạ độ, dòng bấm.
   - Thành chính → thành bang: NPC bang ở Lạc Dương/Tô Châu/Đại Lý (toạ độ Kiếm Long).
2. Thêm bảng "sửa toạ độ kẹt" như `Settings/Point` của iAuto, lấy từ log `Ket tai (x,y) map …`.
3. Dùng vật phẩm dịch chuyển nếu Kiếm Long có (Định Vị Phù / Thổ Độn Châu …).
4. Ưu tiên quy tắc dự án: tìm hàm auto-path liên map của game trong Core (nếu Kiếm Long có tương đương `AutoRunToTargetEx`).

## 7. Sơ đồ map: iAuto có gì, Kiếm Long có gì (05/12, Sandy 14:08)
Đã tìm trong mã dịch ngược **và** tài nguyên nhúng của iAuto (`src\iAuto\Res_369A2264.resx`: tách ra `go`, `INI`, `Missions`, `System`). Không gọi máy chủ iAuto.

### 7.1 iAuto: KHÔNG có sơ đồ map / đồ thị cổng trong máy
| Thứ tìm được | Nội dung | Có phải lộ trình liên map? |
|---|---|---|
| `go` → file `iAuto.Go.json` (menu "Go") | Danh sách **điểm đến đánh dấu sẵn** "x,y,scene" (bãi train, Boss, Cổ Mộ, Hoàng Long Động…). Chọn 1 mục thì gọi `method_324` | Không: chỉ là đích, đường đi vẫn hỏi máy chủ |
| `INI` → `-iAuto.ini` mặc định, mục `[MAP]` | Mỗi scene 1 dãy điểm "x,y-x,y-…" (vd. `13=105,108-130,117-…`): **điểm tuần tra trong 1 map** để đánh quái/hái, sửa được ở tab AutoMap (`AutoMap.cs`, `Class106.smethod_25`) | Không: trong 1 map |
| `INI` mục `[Point]` | `scene=x,y,scene` — điểm dừng chạy thương nhân theo máy chủ (`GUI.cs:1715`) | Không |
| `Settings/Point` (file cấu hình người dùng) | Bảng sửa toạ độ kẹt "x,y=x2,y2", mặc định rỗng | Không, chỉ đổi 1 điểm |
| Dãy điểm trung gian cứng trong `method_324` | 2–3 map có 6–11 điểm (có "fly") | Trong 1 map |
| Toạ độ NPC bang 3 thành chính, danh sách vật phẩm dịch chuyển (mục 1) | | Một phần (vào thành bang) |
| `Missions` (5,3 MB JSON) | CSDL 1677 nhiệm vụ TLBB (tên, mục tiêu, `_INFOAIM`), dựng từ dữ liệu TLBB offline; `sceneCount 705` | Không có cổng; dữ liệu TLBB |
| `src_Clean\…\PathfindingService.cs` | Bản viết lại (không phải iAuto gốc): gọi `AutoRunToTargetEx(x,y,map)` + kẹt 4 s → `Jump()` | Dựa vào hàm game |
| Bộ nhớ đệm kết quả move.php | **Không có**: `smethod_20` đọc kết quả rồi dùng ngay, không ghi file | — |
⇒ Đồ thị map của iAuto chỉ có trên máy chủ. Không tái dùng được ngoài: toạ độ NPC bang (đã có trong `ModQBang.GATE`), danh sách vật phẩm dịch chuyển, cách chống kẹt bằng bảng sửa điểm. Toạ độ đều là TLBB.

### 7.2 Kiếm Long (thư mục game `D:\AI\KiemLong3DFULL`)
- Dữ liệu ở gói `_Data_\*.axp` (đầu `AXPK`, tên file băm, nội dung mã hoá KLR1). Trong exe có tên bảng **`SceneDefineEx.txt`**, **`ScenePosDefine.txt`**, `SceneAttr.txt` (trong `Config.axp`). Đây là bảng scene/điểm của chính game — nguồn tốt nhất để dựng sơ đồ map.
- Đã có công cụ giải mã thử `tools\ExtractKLR1.cpp` (gọi hàm giải mã của `Main.dll`, toạ độ khối viết cứng cho CommonItem/EquipBase). Muốn lấy `ScenePosDefine`/`SceneDefineEx` cần đọc bảng chỉ mục AXP để tìm khối — chưa làm.
- Trong game có lớp **`CTripperObject_Transport`** (vật cổng dịch chuyển đứng trong scene), `CGObjTeleport`, `PathFinder/PathFinderImpl` (tìm đường **trong 1 map**). Core đã duyệt được bảng đối tượng (`WalkServerMap`, dùng cho bọc tài nguyên) ⇒ có thể liệt kê **cổng trong map đang đứng** (toạ độ) bằng RTTI như `KL3D_ListTrippers`.
- Hàm Lua của game: chỉ có `AutoRunToTarget` (`Lua_AutoRuntoTarget`) và `SetAutoRunTargetNPCName`. **Không có `AutoRunToTargetEx`** (hàm liên map iAuto dùng). Chưa xác minh `AutoRunToTarget(x,y,scene)` có tự đi liên map không — log 11:35 cho thấy nhờ nó khi khác map thì "chạy map linh tinh".

### 7.3 Đề xuất nguồn dựng sơ đồ map cho LinhNXAuto
1. **Giải mã `ScenePosDefine.txt` + `SceneDefineEx.txt`** từ `Config.axp` (mở rộng `ExtractKLR1`: đọc chỉ mục AXP, tìm theo tên băm) → bảng scene id/tên/điểm. Chỉ đọc file của game trên máy, không đụng tiến trình.
2. **Core liệt kê cổng trong map hiện tại** (`CTripperObject_Transport`, RTTI) → ghi toạ độ cổng + map đến khi nhân vật đi qua (tự học cổng, ghi vào file sơ đồ của Auto).
3. **Ghi tay một lần** các đoạn NPC dịch chuyển (xa phu, NPC bang, ra thành bang) vì đi bằng hội thoại: NPC, toạ độ, dòng bấm.
4. Gộp 1–3 thành bảng cổng Kiếm Long thay cho dữ liệu GAuto (TLBB), BFS như hiện tại.
