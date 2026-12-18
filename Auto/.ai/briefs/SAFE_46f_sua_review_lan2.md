# Brief cho agy: mục 46f, sửa 5 lỗi review lần 2 (SAFE-01 / SAFE-05)

Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-18_REVIEW_LAN2_SAFE01_02_05.md` (mục 2 và 4).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Không sửa ngoài các chỗ dưới đây. Có gì không rõ hoặc thấy sai, ghi vào mục "CÂU HỎI CHO CLAUDE" trong báo cáo, không tự xử lý ngoài brief.

Lua phải chạy được trên **Lua 5.0.1** (xem CLAUDE.md mục 4; chuỗi Lua không viết dấu `\`, dùng `string.char(92)`): KHÔNG dùng `#`, toán tử `%`, `string.gmatch`, `string.match`, `...` kiểu 5.1, `s:method()` trên chuỗi, `goto`. Dùng `table.getn`, `math.mod`, `string.find`, `string.sub`, `string.lower(...)`. Mọi lời gọi hàm game bọc `pcall`.

## R1 + R5: hàm chung `KL3DUI.ExitToServer()` (file `lua/kl3d_ui_helpers.lua`)

1. Thêm `KL3DUI.LuaDir = KL3DUI.LuaDir or nil` (thư mục chứa `kl3d_glogin.lua`, kết thúc bằng `\`).
2. Thêm hàm toàn cục `function KL3DUI.ExitToServer()` (đặt trước `KL3DUI.HandleDeath`), thử lần lượt, dừng ở cách đầu tiên thành công:
   a. Nếu `KL3DLogin` là nil hoặc `KL3DLogin.BackToServer` không phải hàm, và `KL3DUI.LuaDir` có giá trị: nạp `KL3DUI.LuaDir .. "kl3d_glogin.lua"` bằng `io.open` + đọc hết + `loadstring` + `pcall` (KHÔNG dùng `dofile` / `loadfile`, chúng hỏng trong game). Lỗi thì bỏ qua, sang bước sau.
   b. Nếu `KL3DLogin.BackToServer` là hàm: `pcall` gọi; kết quả là chuỗi bắt đầu bằng `"OK"` thì trả `"OK|KL3DLogin.BackToServer"`.
   c. Nếu `GameProduceLogin ~= nil` và `type(GameProduceLogin.ExitToSelectServer) == "function"` (đọc trong `pcall`): `pcall(function() GameProduceLogin:ExitToSelectServer() end)`; ok thì trả `"OK|GameProduceLogin:ExitToSelectServer"`.
   d. Nếu `type(ExitToSelectServer) == "function"` (toàn cục): `pcall(ExitToSelectServer)`; ok thì trả `"OK|ExitToSelectServer"`.
   e. Không cách nào chạy: trả `"LOI|" .. <lý do ngắn gộp các bước, ví dụ "khong co KL3DLogin; GameProduceLogin nil; ExitToSelectServer nil">`.
   Hàm vừa `return` chuỗi kết quả vừa gán `__KL3D_OUT` = chuỗi đó.
3. `KL3DUI.HandleDeath` nhánh `mode == 1` (dòng ~1881): thay dòng gọi `ExitToSelectServer` toàn cục bằng gọi `KL3DUI.ExitToServer()`, nhưng **chỉ gọi tối đa 1 lần / 15 giây** (dùng sẵn `Ready("outgame", nowMs, 15000)` + `Mark("outgame", nowMs)` như nhánh relive). Gán `__KL3D_OUT = "OUT|" .. <kết quả ExitToServer>` khi có gọi, `"OUT|CHO"` khi đang chờ 15 s. Kiểm tra trong `MainForm.cs` chỗ đọc kết quả `HandleDeath` (tìm `"OUT"`): nếu C# so sánh bằng `== "OUT"` thì sửa thành `StartsWith("OUT")` để không đổi hành vi; ghi log C# kết quả ExitToServer khi chuỗi chứa `LOI`.

## C#: nạp đường dẫn Lua + dùng hàm chung (file `src/KL3DAuto.Gui/MainForm.cs`)

4. Trong `EnsureUiHelpersLoaded`, cạnh chỗ gán `KL3DUI.DumpDir`, gán thêm `KL3DUI.LuaDir = <luaDir có dấu \ cuối>` (dùng `LuaStr`).
5. `HandleIdleAction` nhánh 2 = Thoát game: thay lệnh `QueryLua("__KL3D_OUT = (type(ExitToSelectServer)...")` bằng `QueryLua("KL3DUI.ExitToServer()")` (bọc `if KL3DUI and KL3DUI.ExitToServer then ... else __KL3D_OUT = 'LOI|chua nap KL3DUI' end`). Thành công khi kết quả bắt đầu bằng `"OK"`. Log: `[BÁO ĐỘNG][<tên>] Thoát game do đứng im: <kết quả>`.
6. **Kiểm tra thoát thật**: thêm trường `DateTime IdleExitRequestedAt` vào `AccountContext` (`AccountContext.cs`, mặc định `DateTime.MinValue`). Khi ExitToServer trả OK thì đặt = `DateTime.Now`. Trong `TickAccount`, ở chỗ nhân vật vẫn đang trong game (trước `CheckIdleAlarm`), nếu `IdleExitRequestedAt != MinValue` và đã quá **30 giây** mà vẫn trong game → mới `Process.Kill` (giữ nguyên khối try/catch đang có, log ghi rõ "ExitToServer báo OK nhưng sau 30 s vẫn trong game -> Process.Kill"), rồi đặt lại `MinValue`. Khi nhân vật ra màn đăng nhập / mất PID thì đặt lại `MinValue`. Nếu ExitToServer trả LOI thì `Process.Kill` ngay như hiện tại (bước cuối).

## R2: giới hạn 2 lần thoát do đứng im / nhân vật / ngày (`MainForm.cs`)

7. Thêm `private readonly Dictionary<string, KeyValuePair<DateTime, int>> _idleExitCount` (khoá = tên nhân vật `AlarmCharName(acc)`, giá trị = (ngày `DateTime.Today`, số lần)). Sang ngày khác thì coi như 0.
8. Trong `HandleIdleAction` nhánh 2, **sau** kiểm tra `canRelog` và **trước** khi thoát: đọc số lần hôm nay. Nếu đã `>= 2` → gọi `RaiseAlarm(acc, cfg, "KẸT LẶP: đã thoát do đứng im 2 lần hôm nay, dừng module")` rồi `StopActiveModulesForIdle(acc, cfg, "SAFE_KET_LAP")` và `return`. Ngược lại tăng đếm +1 (chỉ tăng khi thật sự đi thoát) rồi thoát như bước 5.
9. KHÔNG đổi logic `Relogs` / xoá đếm trong `GLogin.cs`.

## R3: chọn món an toàn khi dò thương khố (`lua/kl3d_ui_helpers.lua`, `DiagPickCheapestBagItem` dòng ~2800)

10. Bỏ hẳn biến và phương án `firstUnlocked`; chỉ trả `bestPriced` (món có giá > 0, rẻ nhất).
11. Loại trừ thêm (bỏ qua món):
    - defId (đọc bằng `BagItemDefId(act, i)`, KHÔNG phải `ActionId` vì đó là id động) thuộc bảng `KL3DUI.DIAG_BANK_EXCLUDE_DEF = { [40002000]=true, [30000000]=true, [40004413]=true }` (Ngân phiếu thương nhân, Bảo tàng đồ, Tuần La của Q bang).
    - Đồ nhiệm vụ: tên rỗng; hoặc tên trùng món Q bang đang cần mua/giữ (tìm trong `lua/modules/mod_q_bang.lua` trường trạng thái chứa tên món đang cần, ví dụ `want` / `th.want`, đọc qua `ModQBang.State` nếu có, bọc `pcall`, không có thì bỏ qua bước này); hoặc tên chứa (so `string.lower`) `"nhiệm vụ"`, `"lệnh bài"`, `"ngân phiếu"`, `"bảo tàng đồ"`, `"tàng bảo đồ"`.
12. Chỗ gọi (dòng ~2946): khi `pick == nil` ghi `"   KHONG DoAction: khong co mon re an toan"` thay cho câu hiện tại.

## R4: cờ tắt quét `_G` (DiagBank mục 1c, dòng ~2869)

13. Thêm `if KL3DUI.DIAG_BANK_SCAN_G == nil then KL3DUI.DIAG_BANK_SCAN_G = true end` cạnh `KL3DUI.DIAG_BANK_ENABLED`. Bọc vòng `pairs(_G)` của mục 1c trong `if KL3DUI.DIAG_BANK_SCAN_G then ... end`; khi tắt ghi `add("1c. _G *bank*: bo qua (KL3DUI.DIAG_BANK_SCAN_G = false)")`. (Còn một `pairs(_G)` khác ở dòng ~2557: KHÔNG đụng.)

## Changelog

14. Thêm mục `### 46f. [SAFE-01/05 sửa review lần 2] ...` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (sau 46e): nguồn `SUA_LOI/2026-12-18_REVIEW_LAN2_SAFE01_02_05.md`, liệt kê R1–R5, file/hàm đã sửa, cách kiểm tra. Tick các ô `- [ ]` ở mục 4 của file review thành `- [x]` cho phần đã làm (trừ dòng biên dịch Lua).

## Báo cáo

Ghi `.ai/briefs/SAFE_46f_bao_cao.md`: từng bước 1–14 sửa ở file/hàm/dòng nào, chỗ nào chưa làm được và vì sao, cuối cùng mục "CÂU HỎI CHO CLAUDE".
