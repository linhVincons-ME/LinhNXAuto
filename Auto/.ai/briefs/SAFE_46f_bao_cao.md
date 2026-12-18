# Báo cáo mục 46f: sửa 5 lỗi review lần 2 (SAFE-01 / SAFE-05)

## Chi tiết từng bước (1–14)

### R1 + R5: hàm chung `KL3DUI.ExitToServer()` (`lua/kl3d_ui_helpers.lua`)
1. **Bước 1 — `KL3DUI.LuaDir`:**
   - File: `lua/kl3d_ui_helpers.lua`, dòng 13.
   - Đã thêm `KL3DUI.LuaDir = KL3DUI.LuaDir or nil`.
2. **Bước 2 — `KL3DUI.ExitToServer()`:**
   - File: `lua/kl3d_ui_helpers.lua`, hàm `KL3DUI.ExitToServer()` (dòng 1870–1929, đặt trước `KL3DUI.HandleDeath`).
   - Thử lần lượt (mọi lời gọi bọc `pcall`, chuẩn Lua 5.0.1):
     - (a) Tự nạp `KL3DUI.LuaDir .. "kl3d_glogin.lua"` bằng `io.open` + `f:read("*a")` + `loadstring` + `pcall` khi `KL3DLogin.BackToServer` chưa có.
     - (b) Gọi `KL3DLogin.BackToServer()` → nếu trả chuỗi bắt đầu bằng `"OK"` thì trả `"OK|KL3DLogin.BackToServer"`.
     - (c) Kiểm tra `GameProduceLogin ~= nil` và `type(GameProduceLogin.ExitToSelectServer) == "function"` (trong `pcall`) → gọi `GameProduceLogin:ExitToSelectServer()` → trả `"OK|GameProduceLogin:ExitToSelectServer"`.
     - (d) Gọi `ExitToSelectServer()` toàn cục → trả `"OK|ExitToSelectServer"`.
     - (e) Thất bại hết → trả `"LOI|" .. table.concat(errs, "; ")`.
   - Vừa gán `__KL3D_OUT` vừa `return __KL3D_OUT`.
3. **Bước 3 — `KL3DUI.HandleDeath` & nhánh đọc `"OUT"` phía C#:**
   - File: `lua/kl3d_ui_helpers.lua`, hàm `KL3DUI.HandleDeath` (dòng 1948–1957): nhánh `mode == 1` dùng `Ready("outgame", nowMs, 15000)` + `Mark("outgame", nowMs)` để gọi `KL3DUI.ExitToServer()` tối đa 1 lần / 15 s; gán `__KL3D_OUT = "OUT|" .. tostring(r or "")` khi có gọi và `"OUT|CHO"` khi đang chờ.
   - File: `src/KL3DAuto.Gui/MainForm.cs`, hàm `TickAccount` (dòng 4057–4063, 4076): đổi so sánh `ds == "OUT"` sang `ds.StartsWith("OUT")` ở cả log và `acc.IsDead`; ghi log chi tiết khi `ds.Contains("LOI")`, không spam log khi `ds == "OUT|CHO"`.

### C#: nạp đường dẫn Lua + dùng hàm chung (`MainForm.cs`, `AccountContext.cs`)
4. **Bước 4 — Gán `KL3DUI.LuaDir`:**
   - File: `src/KL3DAuto.Gui/MainForm.cs`, hàm `EnsureUiHelpersLoaded` (dòng 1923–1929): cạnh `KL3DUI.DumpDir`, gán thêm `KL3DUI.LuaDir` với đường dẫn `luaDir` có dấu `\` cuối qua `LuaStr`.
5. **Bước 5 — `HandleIdleAction` nhánh 2 gọi `KL3DUI.ExitToServer()`:**
   - File: `src/KL3DAuto.Gui/MainForm.cs`, hàm `HandleIdleAction` (dòng 5384–5404): gọi `QueryLua("if KL3DUI and KL3DUI.ExitToServer then KL3DUI.ExitToServer() else __KL3D_OUT = 'LOI|chua nap KL3DUI' end")`, kiểm tra thành công bằng `exitRes.StartsWith("OK")`, ghi log `[BÁO ĐỘNG][<tên>] Thoát game do đứng im: <kết quả>`.
6. **Bước 6 — Kiểm tra thoát thật sau 30 giây:**
   - File: `src/KL3DAuto.Gui/AccountContext.cs`, dòng 84: thêm `public DateTime IdleExitRequestedAt = DateTime.MinValue;`.
   - File: `src/KL3DAuto.Gui/MainForm.cs`:
     - `HandleIdleAction` (dòng 5400–5404): đặt `acc.IdleExitRequestedAt = DateTime.Now;` khi `ExitToServer` trả `OK`; nếu trả `LOI` thì `Process.Kill` ngay (dòng 5405–5416).
     - `TickAccount` (dòng 4337–4354, ngay trước `CheckIdleAlarm`): nếu `IdleExitRequestedAt != DateTime.MinValue` và quá 30 s vẫn trong game thì đặt lại `MinValue`, gọi `Process.Kill` (giữ try/catch) và ghi log `"ExitToServer báo OK nhưng sau 30 s vẫn trong game -> Process.Kill"`.
     - Đặt lại `IdleExitRequestedAt = DateTime.MinValue` khi ra màn đăng nhập / mất PID: `TickAccount` (dòng 4017), `NotifyDisconnected` (dòng 5278), `TickCore` (dòng 3746).

### R2: giới hạn 2 lần thoát do đứng im / nhân vật / ngày (`MainForm.cs`)
7. **Bước 7 — Từ điển đếm theo nhân vật và ngày:**
   - File: `src/KL3DAuto.Gui/MainForm.cs`, dòng 5113: thêm `private readonly Dictionary<string, KeyValuePair<DateTime, int>> _idleExitCount = new Dictionary<string, KeyValuePair<DateTime, int>>();`.
8. **Bước 8 — Kiểm tra giới hạn trong `HandleIdleAction`:**
   - File: `src/KL3DAuto.Gui/MainForm.cs`, hàm `HandleIdleAction` (dòng 5369–5381): sau kiểm tra `canRelog` và trước khi thoát, đọc số lần theo `AlarmCharName(acc)` và `DateTime.Today` (sang ngày khác coi như 0). Nếu `>= 2` → gọi `RaiseAlarm(acc, cfg, "KẸT LẶP: đã thoát do đứng im 2 lần hôm nay, dừng module")`, `StopActiveModulesForIdle(acc, cfg, "SAFE_KET_LAP")` và `return`. Ngược lại tăng đếm +1 rồi tiến hành thoát.
9. **Bước 9 — Không sửa `GLogin.cs`:**
   - Đã giữ nguyên `GLogin.cs`, không đổi logic `Relogs` hay xoá đếm.

### R3: chọn món an toàn khi dò thương khố (`lua/kl3d_ui_helpers.lua`)
10. **Bước 10 — Bỏ `firstUnlocked`:**
    - File: `lua/kl3d_ui_helpers.lua`, hàm `DiagPickCheapestBagItem` (dòng 2920–2945): bỏ hẳn biến và phương án `firstUnlocked`, chỉ trả `bestPriced` (món có giá > 0, rẻ nhất).
11. **Bước 11 — Loại trừ defId & đồ nhiệm vụ / Q bang:**
    - File: `lua/kl3d_ui_helpers.lua`:
      - Dòng 2808–2814: thêm `KL3DUI.DIAG_BANK_EXCLUDE_DEF = { [40002000]=true, [30000000]=true, [40004413]=true }`, danh sách từ khoá loại trừ `"nhiệm vụ"`, `"lệnh bài"`, `"ngân phiếu"`, `"bảo tàng đồ"`, `"tàng bảo đồ"` (so cả VISCII qua `GL`/`K` và `string.lower`).
      - Hàm `DiagCollectQBangWants()` (dòng 2880–2899): đọc món Q bang đang cần/giữ từ `ModQBang.State.thieu[*].want` và `ModQBang.State.buyThieu.want` (bọc `pcall`, không có thì bỏ qua).
      - Hàm `DiagIsExcludedBagItem(act, i, name, qbWants)` (dòng 2901–2918): kiểm tra `BagItemDefId(act, i)` (không dùng `ActionId`), tên rỗng, trùng món Q bang, hoặc chứa từ khoá loại trừ.
12. **Bước 12 — Thông báo khi không có món an toàn:**
    - File: `lua/kl3d_ui_helpers.lua`, hàm `KL3DUI.DiagBank` (dòng 3071–3072): đổi thành `add("   KHONG DoAction: khong co mon re an toan")`.

### R4: cờ tắt quét `_G` (`lua/kl3d_ui_helpers.lua`)
13. **Bước 13 — `KL3DUI.DIAG_BANK_SCAN_G`:**
    - File: `lua/kl3d_ui_helpers.lua`:
      - Dòng 2807: thêm `if KL3DUI.DIAG_BANK_SCAN_G == nil then KL3DUI.DIAG_BANK_SCAN_G = true end` cạnh `KL3DUI.DIAG_BANK_ENABLED`.
      - Hàm `KL3DUI.DiagBank` mục 1c (dòng 2990–3004): bọc vòng `pairs(_G)` trong `if KL3DUI.DIAG_BANK_SCAN_G then ... else add("1c. _G *bank*: bo qua (KL3DUI.DIAG_BANK_SCAN_G = false)") end`.
      - Không đụng vòng `pairs(_G)` của `AutoBuyZengDian` ở dòng ~2620.

### Changelog & Review checklist
14. **Bước 14:**
    - File: `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (dòng 2730–2752): đã thêm mục `### 46f. [SAFE-01/05 sửa review lần 2] ...`.
    - File: `SUA_LOI/2026-12-18_REVIEW_LAN2_SAFE01_02_05.md` (dòng 36–40): đã tick `- [x]` cho 4 dòng R1+R5, R2, R3, R4; để trống `- [ ]` dòng build & biên dịch Lua (`luac 5.0.3`).

## Chỗ chưa làm được và lý do
- **Build C# (`Build_Auto.bat`) và biên dịch kiểm tra Lua (`luac 5.0.3`)**: chưa chạy do brief yêu cầu không chạy lệnh terminal (chỉ đọc/tìm/sửa file). Đã tự rà soát thủ công cú pháp Lua 5.0.1 và C# .NET 4.0.

## CÂU HỎI CHO CLAUDE
1. Ở bước 6 (`TickAccount` kiểm tra thoát thật sau 30 s): hiện khối kiểm tra đặt ngay trước `CheckIdleAlarm` (cuối `TickAccount`, đúng như brief). Lưu ý nếu trong vòng 30 s chờ thoát mà nhân vật bị chết (`acc.IsDead`) hoặc dòng bị bỏ tích (`!acc.IsAutoEnabled`), `TickAccount` sẽ `return` sớm trước khi tới khối 30 s này. Trường hợp đó có cần đặt khối kiểm tra 30 s lên trên đoạn `if (!acc.IsAutoEnabled)` không, hay giữ nguyên vị trí hiện tại?
2. Ở bước 11 (R3): tên vật phẩm trong Kiếm Long dùng bảng mã VISCII nên `string.lower(name)` không hạ dấu tiếng Việt và không khớp trực tiếp chuỗi UTF-8; hiện đã so **cả hai** (`GL(name)` với `K(...)` cho VISCII thật trong game, và `string.lower(name)` với chuỗi UTF-8 cho môi trường test). Xác nhận cách làm này ổn.
