# GHOST-01 (46w): Nhân vật "hiện thành quái" → giữ cấu hình + tự đổi cảnh (19/12/2026)

Yêu cầu (Sandy, 19/12 22:50, chọn trên thẻ quyết định): "Giữ cấu hình + tự đổi cảnh" — Auto không đổi sang cấu hình mặc định, tạm dừng đào, tự đổi cảnh (qua cổng/dịch trạm) cho hết lỗi rồi đào tiếp.

Changelog: **46w** trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (sau 46v).

## 1. Bối cảnh (đã điều tra, chỉ đọc)

Đã gặp 3 lần, cả 3 lần đều trên ZzTiểuLinhzZ (Nga My), lúc đang treo đào khoáng (có lên/xuống ngựa):

| Log | Sự kiện |
|---|---|
| `bin/logs/Auto_2026-12-12.log:3792` 11:19:48 | `[PID 14160] Đổi nhân vật ZzTiểuLinhzZ -> Tần Gia Trại Lâu La` |
| `bin/logs/Auto_2026-12-12.log:3841` 11:49:50 | `[PID 7780] Đổi nhân vật ZzTiểuLinhzZ -> Tây Bắc Lang` (10 phút sau "Kỹ năng sống: đã Reset vòng tuần tra Khoáng/Dược") |
| `bin/logs/Auto_2026-12-19.log:14032` 22:30:21 | `[PID 3676] Đổi nhân vật ZzTiểuLinhzZ -> Thủy Quỷ Thích Khách` (12 s sau "Len ngua => OK", cùng giây với "Buff Nga My ... cho bản thân") |
| `bin/logs/Auto_2026-12-19.log:14221` 22:33:53 | Đổi ngược lại `-> ZzTiểuLinhzZ`, ngay sau đó Auto đọc map = Tây Hồ (30) dù nhân vật ở Long Tuyền (31) |

Tên đọc được là tên trong `MySelf → +0x11C → +0x8 → +0x8 (std::string)` (`src/KL3DAuto.Bridge/KL3DMemory.cs:556-569`; đã so vtable `CObject_PlayerMySelf`), tức **CharData của chính MySelf trong game** mang tên, level và mô hình của một quái gần đó. Chuyển cảnh thì hết. Core không ghi vào MySelf (chỉ đọc; phần Thời trang mới có từ 17/12, còn lỗi đã có từ 12/12). Giả thuyết: client nhận gói dữ liệu của quái rồi áp nhầm vào MySelf (trùng ObjID). Đây là **lỗi của game; Auto chỉ xử lý hậu quả**.

Hậu quả hiện tại: `MainForm.cs` (~4444-4456) thấy tên khác thì gọi `SwitchProfile` (~2974) → cất hồ sơ cũ, nạp cấu hình MẶC ĐỊNH, reset mọi module (KNS, Q bang, TBĐ, Thương nhân) → đào khoáng dừng hẳn và sinh file rác `bin/kl3d_tn_<tên quái>.txt`.

## 2. Nhận diện "giả đổi nhân vật" (C#, `MainForm.cs` + `AccountContext.cs`)

Thêm vào `AccountContext` (cuối class): `bool MySelfGapSinceName` (true khi có tick `PlayerMySelfPtr == 0` từ lần đọc tên hợp lệ gần nhất), `string GhostName`, `DateTime GhostSince = MinValue`, `bool GhostAlarmed`, `int GhostCountToday`, `string GhostCountDate`.

Trong vòng đọc snapshot (khu vực `acc.CharName = ...` ~4444):

1. Nếu `snap.PlayerMySelfPtr == IntPtr.Zero` → `acc.MySelfGapSinceName = true` (đăng xuất / màn chọn nhân vật / đang vào game). Đọc được tên hợp lệ (không bắt đầu bằng "(") trùng `ProfileCharName` → `MySelfGapSinceName = false`.
2. **Điều kiện giả đổi nhân vật** (tất cả phải đúng): `acc.HasLoadedSavedProfile`, `acc.ProfileCharName` hợp lệ, tên mới hợp lệ và khác `ProfileCharName`, `!acc.MySelfGapSinceName` (cùng PID, không có lúc MySelf rỗng giữa hai lần đọc). Đổi nhân vật thật luôn đi qua màn chọn nhân vật nên luôn có khoảng MySelf rỗng → không bị nhận nhầm.
3. Khi đúng điều kiện → **không gọi `SwitchProfile`**. Thay vào đó:
   - Lần đầu (`GhostSince == MinValue`): `GhostSince = now`, `GhostName = tên mới`, tăng `GhostCountToday` (reset khi sang ngày), log
     `[GHOST] Hiện thành quái: <tên cũ> -> <tên quái>, map <scene>, toạ độ (<x>,<y>), lần thứ <n> trong ngày` (scene/toạ độ lấy qua `QueryLua` như các chỗ khác đang làm; lỗi thì ghi "?").
   - Gửi Lua: `if KL3DAuto and KL3DAuto.GhostBegin then pcall(KL3DAuto.GhostBegin, "<tên cũ>") end` (tên đi qua đường mã hoá chuỗi Lua sẵn có, không chứa `\`).
   - Giữ nguyên `acc.Settings`, `ModuleStatus`, trạng thái module; giữ `acc.CharName = acc.ProfileCharName` (để mọi chỗ khác dùng tên như ghép đội, báo động, hồ sơ vẫn thấy tên thật). Cột trạng thái hiển thị `GHOST: <tên quái>`.
   - Không tạo hồ sơ mới cho tên quái, không `RememberProfile` tên quái.
4. **Hết lỗi**: đang `GhostSince != MinValue` mà đọc lại được đúng `ProfileCharName` → log `[GHOST] Hết hiện thành quái sau <giây> s (<tên quái>)`, gửi Lua `KL3DAuto.GhostEnd()`, reset `GhostSince/GhostName/GhostAlarmed`.
5. **Quá 3 phút** (`now - GhostSince >= 180 s`, chưa `GhostAlarmed`): `RaiseAlarm(acc, cfg, "Nhân vật hiện thành quái (" + GhostName + ") quá 3 phút, đã đứng im")` (SAFE-01), gửi Lua `KL3DAuto.GhostStop()`. Vẫn chờ tên trở lại để tự tiếp tục.
6. Ô "Báo động đứng im" (idle) không được báo trong lúc `GhostSince != MinValue` (đang cố ý dừng).

## 3. Xử lý trong game (Lua)

### 3.1 `lua/kl3d_auto_main.lua`

Thêm bảng trạng thái `KL3DAuto.Ghost = { on=false, phase="", origScene=-1, origX=0, origY=0, since=0, target=-1, sceneAt=0, resumeAt=0, readN=0, lastScene=-1 }` và các hàm:

- `KL3DAuto.GhostBegin(oldName)`: nếu đang `on` thì bỏ qua. Ghi `origScene` (`GetSceneID()`), toạ độ (`KL3DUI.GetPos` hoặc hàm toạ độ đang dùng), `since = Ghost.now or 0`, `phase = "DOI_CANH"`. Gọi `KL3DUI.SetAutoTrain(false)` (pcall). Log qua `GAutoAdapter.Log("[GHOST] Bat dau: tam dung module, doi canh de het loi")`.
- `KL3DAuto.GhostEnd()`: `phase = "CHO_DOC_LAI"`, `resumeAt = now + 2000`, `readN = 0`. Không đi đâu thêm.
- `KL3DAuto.GhostStop()`: `phase = "DUNG"`; gọi hàm dừng di chuyển đang có (`GAutoAdapter.StopMove` hoặc tương đương nếu có, pcall).
- Đầu `KL3DAuto.Step(nowMs)`, **ngay sau** khối kiểm tra chết: nếu `KL3DAuto.Ghost.on` thì `__KL3D_OUT = KL3DAuto.GhostStep(nowMs)` và `return __KL3D_OUT` (không chạy module nào).

`KL3DAuto.GhostStep(nowMs)` (Lua 5.0):

- `DOI_CANH`: đặt cấu hình đi đường giống nhánh Kỹ năng sống (`UseKLGraph = true`, `UseDichTram = true`, `RideDist` như KNS). Nếu `target < 0`: duyệt `GAutoAdapter.GetEdges()`, lấy cạnh có `mapid == scene hiện tại` và cổng (`gateposx/gateposy`) gần nhân vật nhất (`KL3DUI.Dist` / `U().Dist`), `target = edge.tomapid`; không có cạnh → `phase = "DUNG"`, trả `GHOST_KHONG_DUONG`. Có `target` thì gọi `GAutoAdapter.GoToMap(target, nowMs)` mỗi tick; khi `GetSceneID() ~= origScene` → `phase = "DA_DOI"`, `sceneAt = nowMs`. Trả `GHOST_DOI_CANH`.
- `DA_DOI`: đứng yên chờ GUI báo `GhostEnd`. Nếu sau 15 s ở cảnh mới tên vẫn chưa về (GUI chưa gọi `GhostEnd`) → quay về `origScene` bằng `GAutoAdapter.GoToMap(origScene, nowMs)` (lại là một lần đổi cảnh), đến nơi thì về `DA_DOI` với `origScene` = cảnh vừa rời (đổi qua lại tối đa 3 lần; quá 3 lần → `DUNG`). Trả `GHOST_CHO`.
- `CHO_DOC_LAI` (sau `GhostEnd`): khi `nowMs >= resumeAt` đọc `GetSceneID()` + toạ độ; lần 1 ghi `lastScene`, `readN = 1`, `resumeAt = nowMs + 2000`; lần 2 nếu trùng `lastScene` → `on = false`, log `[GHOST] Doc lai map <scene> 2 lan khop - tiep tuc module`, xoá `GAutoAdapter._mv.lastCmd` để module gửi lại lệnh đi; không khớp → đọc lại thêm (về `readN = 0`). Trả `GHOST_DOC_LAI`. **Không tự quay về map cũ**: module (Kỹ năng sống…) tự tìm đường về chỗ đào như hiện tại (log 22:33:53 cho thấy KNS tự đi Tây Hồ → Long Tuyền).
- `DUNG`: không gửi lệnh gì; trả `GHOST_DUNG`. Vẫn chờ `GhostEnd` để tiếp tục.

### 3.2 `lua/kl3d_ui_helpers.lua`

- Đầu `KL3DUI.RunNgaMyBuff` (~1719): `if KL3DAuto and KL3DAuto.Ghost and KL3DAuto.Ghost.on then return end` (tạm tắt buff tự thân/tổ đội/pet trong lúc lỗi; không gọi `SelectMyselfAsTarget`).
- Thêm comment cạnh dòng `SelectMyselfAsTarget` (~1744): "GHOST-01: nghi có liên quan lỗi hiện thành quái (19/12 22:30:21 trùng giây) - thử tắt ô buff bản thân để kiểm tra".

## 4. Chẩn đoán (Core chỉ đọc, `src/KL3DAuto.Core/dllmain.cpp`)

Thêm `KL3D_SelfIds()` → chuỗi `"cid|sid|ptr"` của MySelf: lấy `me = *(ObjMgr()+OFF_OM_MYSELF)`, tìm khoá trong bảng client (`WalkServerMap`, +0x58) và bảng server (`WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj, ...)`, +0x60) bằng `SvrIdCtx` sẵn có; không thấy thì `-1`. Bọc `__try/__except`, không ghi bộ nhớ, đăng ký trong khối `RegisterOne` (cuối danh sách).

GUI gọi `QueryLua("if KL3D_SelfIds then __KL3D_OUT = KL3D_SelfIds() end")` ngay lúc log `[GHOST] Hiện thành quái` và lúc `[GHOST] Hết ...`, ghi thêm `ids=<chuỗi>` vào cùng dòng log. Đồng thời lúc bắt đầu ghost, ghi thêm dòng log danh sách quái gần (`KL3D_ListMobs`, cắt 300 ký tự) để xem có quái trùng tên/trùng sid với MySelf không. Mục đích: xác nhận giả thuyết trùng ObjID.

## 5. Ràng buộc

- Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`; không biến tên `L` theo sau `[`; chuỗi không chứa `\` (dùng `string.char(92)`); dùng `table.getn`.
- Core chỉ đọc; không ghi vào MySelf, không gửi gói mới.
- Không thêm ô GUI (không cần cấu hình). Không đổi thứ tự ô .ini.
- Không commit/push.
- Ghi changelog **46w** vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.

## 6. Kiểm tra

1. Biên dịch `Build_Auto.bat` (có đổi C# + Core).
2. Lua: nạp lại trong game, xem log có "Đã nạp AutoLua (dữ liệu GAuto + module)" và không lỗi; kiểm tra `loadstring` các file đã sửa.
3. Giả lập (không cần chờ lỗi thật): gọi `KL3DAuto.GhostBegin("x")` từ menu Lua → nhân vật dừng module, đi tới cổng gần nhất, sang map kề; gọi `KL3DAuto.GhostEnd()` → đọc lại map 2 lần rồi KNS tự đi về chỗ đào.
4. Đổi nhân vật thật (thoát ra màn chọn nhân vật, vào nhân vật khác) vẫn `SwitchProfile` như cũ.
5. Thử nghiệm phụ: treo đào trên ZzTiểuLinhzZ với ô "Buff Nga My cho bản thân" tắt, theo dõi có còn lỗi không.
