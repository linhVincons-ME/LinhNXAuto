# SPEC CLEAN-01: Dọn code debug và hàm thừa (mục changelog 45g)

Ngày: 12/12/2026. Người viết: Claude. Người làm: agy. Sandy đã duyệt lúc 22:31 (UTC+7).
Phân tích gốc: `SUA_LOI/2026-12-12_PHANTICH_DON_CODE_THUA.md`.

**Mục tiêu:** xoá code không còn ai gọi và đồ chẩn đoán cũ. **KHÔNG được đổi bất kỳ chức năng nào.**
Số dòng ghi theo bản hiện tại trên máy E: (Version Lua "45d"). Luôn dò theo đoạn chữ mốc, đừng chỉ tin số dòng.

## Quy tắc chung cho agy
1. Trước khi xoá một hàm, grep lại tên hàm trong `lua/` và `src/` (cả chuỗi Lua trong C#). Nếu thấy chỗ gọi mà spec
   không nhắc, **DỪNG lại, không xoá**, báo Claude.
2. Lua 5.0.1: không `#`, `%`, `gmatch`, `...`, `s:method()`. Không để lại `end` thừa/thiếu.
3. Không sửa format, không đổi tên, không "tiện tay" refactor chỗ khác.
4. Ghi mục **45g (CLEAN-01)** vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, liệt kê từng mục đã làm.
5. Đổi `KL3DUI.Version` (kl3d_ui_helpers.lua:12) thành `"45g / CLEAN-01 don code thua (12/12)"`.
6. **Không commit/push** khi Sandy chưa bảo.

## Phần 1. Xoá hàm/biến không ai gọi (nhóm A)

| # | File | Xoá | Mốc |
|---|---|---|---|
| A1 | lua/kl3d_auto_main.lua ~122-247 | Cả khối chú thích `-- Dò dữ liệu đi liên map của game (05/12...` và hàm `KL3DAuto.MapProbe()` tới `end` ngay trước dòng `-- Đọc toàn bộ dữ liệu "Tiên nhân chỉ lộ"` | **GIỮ** `KL3DAuto.MapGraphDump` và khối `if KL3DAuto.DumpMapGraphNow then` |
| A2 | lua/kl3d_ui_helpers.lua:500-503 | `function KL3DUI.MapToRaw(x, y)` ... `end` | Giữ `RawToMap` ngay trên |
| A3 | lua/gauto_adapter.lua:219-231 | `function GAutoAdapter.HasBuff(key)` ... `end` | Giữ `BuffGuarded/BuffCount/BuffText/DispelRide` |
| A4 | lua/gauto_adapter.lua:690-700 | `function GAutoAdapter.AddPointOverride(...)` ... `end` | **GIỮ** `POINT_OVERRIDES`, `ResolvePointOverride` |
| A5 | lua/gauto_adapter.lua:1783-1793 | Dòng `--- Mô tả đường đi giữa 2 bản đồ (nút "Hướng nào?")` + `function GAutoAdapter.DescribePath(...)` ... `end` | **GIỮ** `DescribePathEx` |
| A6 | lua/modules/mod_thuong_nhan.lua:167 | `function ModThuongNhan.GoHome() ModThuongNhan.StartBack() end` | Giữ `StartBack` |
| A7 | lua/modules/mod_thuong_nhan.lua:952-955 | `local function NearNpc()` ... `end` | Giữ `GoNpc` ngay dưới |
| A8 | lua/modules/mod_ky_nang_song.lua:1376-1381 | Dòng chú thích `-- NPC kế tiếp theo kiểu xen kẽ...` + `local function NextNpc(idx)` ... `end` | Giữ `HasNpc`, `GetNpcCfg` |
| A9 | lua/modules/kl_quest.lua:75-83 | Dòng `--- Hủy 1 nhiệm vụ...` + `function KLQuest.Abandon(m)` ... `end` | Giữ `KLQuest.ById`, `KLQuest.ParseAim`; giữ `local function Abandon` trong mod_q_bang |
| A10 | src/KL3DAuto.Bridge/KL3DMemory.cs:54-55 | `[DllImport ...] private static extern IntPtr FindWindow(...)` (2 dòng) | Giữ `FindWindowEx` |
| A11 | src/KL3DAuto.Bridge/KL3DMemory.cs:431-441 | `/// <summary> Gửi phím ...` + `public void SendKey(int virtualKey) {...}` | Sau khi xoá, nếu `MapVirtualKey`, `WM_KEYDOWN`, `WM_KEYUP` không còn ai dùng thì xoá luôn khai báo của chúng; nếu `PostMessage` còn dùng chỗ khác thì giữ |
| A12 | src/KL3DAuto.Bridge/KL3DMemory.cs:36-39 | `RVA_SCENE_MANAGER`, `RVA_SCRIPT_SYSTEM`, `RVA_WORLD_MANAGER`, `RVA_MAIN_HWND` | **GIỮ** `RVA_OBJECT_MANAGER` |
| A13 | src/KL3DAuto.Gui/GLogin.cs:92-97 | `public string ProfileNameForPid(int pid) {...}` | Giữ `StatusForPid` |
| A14 | src/KL3DAuto.Gui/MainForm.cs:2849-2859 | `private int ParseSelectedMapId() {...}` | Giữ `ParseMapComboId` |
| A15 | src/KL3DAuto.Gui/MainForm.cs:117 và 1173 | Khai báo `private GroupBox _grpQBChu;` và dòng `_grpQBChu = grp;` | Không xoá biến `grp` |

Không xoá: các override Encoding ở KL3DMemory.cs:768-789.

## Phần 2. Gỡ bộ chẩn đoán khỏi nút "Hồi phục" (B3)

**MainForm.cs `TriggerManualHeal()` (~2985-3013):** giữ phần ăn thuốc tới dòng
`AppendLog(string.IsNullOrEmpty(used) ? "Chưa thấy thuốc hồi phục phù hợp." : "Đã dùng hồi phục: " + used);`.
Xoá từ `uint oldTimeout = acc.Mem.LuaTimeoutMs;` tới hết `AppendLog("Chẩn đoán: " + bag);`.

**lua/kl3d_ui_helpers.lua**, xoá:
- `local function ActPriceOf(a)` (~1092-1096), chỉ DebugTN dùng.
- Dòng chú thích `-- Chẩn đoán sâu cho Thương nhân...`, `local TN_PAT = {...}`, `local function MatchPat(k)` (~1098-1103).
- `function KL3DUI.DebugTN()` (~1104-1239).
- `function KL3DUI.DiagPartial()` (~1241-1246).
- Dòng `-- Chẩn đoán NPC, hội thoại...` + `function KL3DUI.DebugNpc()` (~1248-1295).
- `function KL3DUI.DebugBagSummary()` (~1297-1390), dừng trước khối `-- Tự ăn máu / mana / máu pet`.
- `local function GuardBegin()` và `local function GuardEnd()` (~1040-1068): sau khi xoá trên, chỉ 2 hàm debug gọi chúng.
- Trong `GuardCall`: bỏ 2 dòng `if G_sf then G_sf:write(...)` (B: và X:). Đổi `local G_bad, G_sf = nil, nil` thành `local G_bad = nil`.
- Sửa chú thích trên `local G_bad` (dòng ~1023-1026) cho khớp: "Danh sách hàm gây sập lệnh đọc từ kl3d_hong.txt; GuardCall bỏ qua các hàm này."

**GIỮ NGUYÊN:** `GuardDir`, `GuardLoadBad`, `GuardCall`, `CallAll` (mod_thuong_nhan.lua:592-604 và kl3d_ui_helpers ~2410 còn dùng),
`ScanButtons`, `FindActionButtons`, `IsActionButton`, `SafeStr`, `BagItemName`, `BagItemDefId`, `KL3DUI._fnOwner`.

## Phần 3. Xoá DiagQuestApi (B4)

lua/modules/mod_q_bang.lua:
- Xoá `local function DiagQuestApi()` ... `end` (~908-924).
- Xoá dòng gọi `DiagQuestApi()` trong `TurnIn` (~938).
- Trong khối chú thích trên (~904) xoá dòng `-- Lần đầu ghi tên các hàm Quest* / Mission* ...`.

## Phần 4. Log chẩn đoán: CHUYỂN THÀNH CHÚ THÍCH, KHÔNG XOÁ (Sandy: "giữ lại, đưa vào comment, note thật rõ")

Mỗi khối được comment phải có dòng mở đầu theo mẫu:
```
-- [LOG CHAN DOAN - TAT 12/12, CLEAN-01] <log này để làm gì>. Bật lại: bỏ "-- " ở các dòng bên dưới.
```

| # | Vị trí | Comment |
|---|---|---|
| C1 | mod_thuong_nhan.lua:251-255 trong `BagItemParam` | 5 dòng `if not ModThuongNhan._rawParamLog ...` tới `end` (log `Thuong nhan [DIAG] KL3D_BagItemParam`). Note: "ghi giá trị thô defId/param0/param1 Core trả về cho từng ô, dùng khi giá/tiền phiếu đọc sai". |
| C4 | kl3d_ui_helpers.lua:570-574 trong `KL3DUI.GetPos` | Khối `if sc >= 0 and not KL3DUI._posCmpLogged[sc] ...` tới `end` (log `Map N: GetPos cu / Core`). Note: "so toạ độ cũ với toạ độ Core mỗi map 1 lần, dùng khi toạ độ lệch (45a/MV-03)". Giữ dòng 505 và dòng reset ~2945 (vô hại, để bật lại được ngay). |

Các log khác (C2, C3, C5, C6, C7) **chưa đụng**, chờ Sandy chốt.

## Phần 5. File (Claude tự làm sau khi agy xong, KHÔNG phải việc của agy)
Xoá: `_backup_truoc_khi_sua/`, `bin/KL3DAuto.Gui.cu25876.exe`, `bin/KL3DAuto.ini.bak`, `bin/kl3d_dump_*.luac` (4 file),
`bin/kl3d_buoc.txt`. Giữ `bin/kl3d_hong.txt` (danh sách hàm gây sập mà GuardCall/CallAll đang đọc, KL3DUI.DumpDir = thư mục bin), `bin/*.prev.*`, `bin/kl_map_graph_raw.txt`, `bin/ExtractKLR1.exe`, log.

## Kiểm tra (Claude làm)
1. grep lại mọi tên đã xoá trong lua/ + src/: phải 0 kết quả (trừ chú thích changelog).
2. Biên dịch Lua 5.0 từng file (luac 5.0 hoặc loadstring trong game).
3. `Build_Auto.bat` build 3 project không lỗi, không cảnh báo mới.
4. Chạy thử: nút Hồi phục ăn thuốc vẫn chạy, Q bang/Thương nhân/Khai khoáng khởi động bình thường.
