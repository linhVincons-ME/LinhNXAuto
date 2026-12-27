# Báo cáo triển khai KEY-01: Đánh theo đội trưởng

Thực hiện theo `.ai/briefs/KEY01_danh_theo_doi_truong.md` và `SUA_LOI/2026-12-27_SPEC_KEY01_DANH_THEO_DOI_TRUONG.md` (chỉ sửa trong bản sao `.ai/key01/`, không đụng `lua/`, `src/`, `bin/` gốc hay `wt_*`, không chạy/tắt Auto hoặc game, không commit/push).

## 1. Đã sửa gì (file:dòng)

### `.ai/key01/src/KL3DAuto.Core/dllmain.cpp` (UTF8-BOM, CRLF)
- `2416-2585`: Dò 1 lần 4 mẫu byte `M1` (66 byte, khớp đúng 1), `M2` (27 byte, khớp 1..4), `M3` (40 byte, khớp đúng 1), `M4` (30 byte, khớp đúng 1) trong section thực thi (`KeyScanExecPattern`, `KeyInitSafe`, `KeyInit`). Kiểm tra mọi offset đọc ra nằm trong `0..0x2000`, lấy vtable `g_vtNpc`/`g_vtPlayer` qua `NpcInit()`/`PlayerInit()`. Không khớp thì trả `TAT:<mẫu>`.
- `2587-2785`: Hàm `KL3D_KeyTarget(tenDuPhong)` (`KeyTargetSafe`, `Lua_KL3D_KeyTarget`) chỉ đọc, bọc `__try/__except` (lỗi SEH trả `TAT` cho lần gọi đó, không khoá vĩnh viễn):
  - Kiểm `ResolveGlobal(&g_gsObjMgr) == g_keyOmVar`.
  - Đọc tổ đội tại `*(DataPool) + g_keyOffTeam` (chỉ nhận `teamType == 1`, bỏ qua raid kiểu 2), so GUID đội trưởng với GUID mình (gọi ô ảo `M1` trên `MySelf`), duyệt mảng thành viên `+0x10..+0x14` (chỉ nhận 1..6 phần tử), đọc `sidKey`, `mapKey`, tên (tối đa 30 byte, thay `|` bằng dấu cách), tra `OFF_OM_CLIENT_MAP` (+0x60) kiểm vtable `g_vtPlayer`.
  - Không có đội: dùng `tenDuPhong`, tìm chính xác theo tên qua `WalkServerMap` (`VisitKeyPlayerExact`) và đổi sang server ID qua `WalkMap(OFF_OM_CLIENT_MAP, VisitFindKeyByObj)`.
  - Đọc `x, y, act (+0x148), seq, sidMT`, tra mục tiêu trong `+0x60`, xác định `chet` (`+0x148 == 9` hoặc không thấy) và `dich` (vtable `g_vtNpc` và `M4` trả 0), đọc `sidMinhChon` từ `OM+0xA8` (có kiểm `GET_MAIN_TARGET_CODE`).
  - Trả 2 giá trị: chuỗi 14 trường ngăn bởi `|` và trạng thái dò.
- `2787-2874`: Hàm `KL3D_SelectTarget(sid)` (`SelectTargetSafe`, `Lua_KL3D_SelectTarget`), bọc `__try/__except`:
  - Kiểm `OM == g_keyOmVar`, kiểm ô ảo `+0x50` (`vt[20]`): 19 byte đầu khớp prolog SEH, trong `0x60` byte đầu có `83 FA FF` và `FF 50 44`, trong `0x900` byte đầu có `C2 0C 00`.
  - Kiểm đối tượng trong `+0x60`: có tồn tại (`KHONG_CO`), vtable `g_vtNpc`, chưa chết (`CHET`), `M4` là địch (`KHONG_DICH`).
  - Gọi `thiscall(sid, 0, 1)`, đọc lại `OM+0xA8` xác nhận đúng đối tượng mới trả `OK`, ngược lại `HUT`.
- `2887-2888`: Đăng ký `KL3D_KeyTarget` và `KL3D_SelectTarget` trong `RegisterTripperFunctions`.

### `.ai/key01/lua/kl3d_ui_helpers.lua` (UTF-8 NO-BOM, CRLF)
- `2110-2113` (`KL3DUI.AutoLoot`) và `2142` (`KL3DUI.LootBoxStep`): Chặn nhặt khi `nowMs < KL3DUI._keyNoLootUntil` (theo mẫu `_qbNoLootUntil`, đặt trước khi tạo `_pendingLootFilter`).
- `2400-2435`: Thêm `SplitPipeExact` (giữ trường rỗng giữa `||`), `KeyResetState`, `KeyCallAutoHitOff` (gọi thẳng `AutoHit(0)` khi vào chế độ và lặp mỗi 3 giây).
- `2439-2671`: Triển khai `KL3DUI.KeyStep(nowMs, tamDanh, onlyPet, tenDuPhong, cungMay, mapK, xK, yK)` đúng H1–H8:
  - H8 (Core cũ chưa có `KL3D_KeyTarget` hoặc trả `TAT`): log 1 lần, trả `nil` về 1:1.
  - H1 (`LA_KEY`, `KHONG_KEY`): xoá trạng thái Key, trả `nil` về 1:1.
  - H2–H7: gọi thẳng `AutoHit(0)`, ghi `KL3DUI._keyName = tenKey`.
  - H6a/H6b (`KHONG_THAY`): nếu `cungMay` và có `mapK/xK/yK` hợp lệ thì `GAutoAdapter.MoveTo` trả `KEY_DI_TOI`, ngược lại đứng chờ trả `KEY_XA`.
  - Theo dõi `KL3DUI._key = { key, sid, at, seq, map, miss }`: reset khi đổi Key, đổi map hoặc `nowMs < st.at`; đòn mới khi `act == 7` hoặc `seq` đổi của cùng Key (lần đầu chỉ nhớ `seq`); mục tiêu mới không địch thì xoá `st.sid`; hết hạn > 5000 ms hoặc `sidMT ~= st.sid` hoặc `chet == 1` thì xoá `st.sid`.
  - H4/H7 (`not st.sid`): nếu đang nhặt (`_lootBusyUntil`) trả `NHAT` và không kéo về Key; ngược lại nếu xa > `max(8, tamDanh)` chạy tới Key (`THEO_KEY`), không thì `KEY_CHO`.
  - Khi `st.sid` còn hiệu lực: đặt `KL3DUI._keyNoLootUntil = nowMs + 2000`; nếu xa > `max(8, tamDanh)` trả `THEO_KEY` (H5); nếu đã chọn đúng trả `TRAIN`; nếu chưa chọn thì chọn cách tối thiểu 400 ms qua `KL3D_SelectTarget` (dự phòng `SetMainTargetFromList` khi `OFF` kèm đọc lại xác nhận); không `onlyPet` thì gọi `SetMainTargetFromList(sid, true, true)` sau khi chọn `OK`; chọn hụt 3 lần liền log 10s/lần và trả `KEY_CHO`.
- `2673-2702` (`KL3DUI.FightStep`): Thêm 5 tham số cuối `keyOn, cungMay, mapK, xK, yK`; chỉ gọi `KeyStep` khi `keyOn` bật (thay khối Key cũ). Module gọi `FightStep` kiểu cũ (thiếu `keyOn`) chạy y như cũ.

### `.ai/key01/src/KL3DAuto.Gui/AccountContext.cs` (UTF8-BOM, CRLF)
- `131-133`: Thêm `KeyStatus`, `KeyTargetName`.
- `172-173`: Xoá `KeyStatus`, `KeyTargetName` trong `ResetLuaState()`.

### `.ai/key01/src/KL3DAuto.Gui/MainForm.cs` (UTF8-BOM, CRLF)
- `723`: Cập nhật tooltip `_rdioKey` đúng nguyên văn spec.
- `5973-5985`: Cập nhật cột trạng thái khi bật `DanhQuai` + `DanhTheoKey`: `TRAIN` -> `"Theo Key: <tên>"`, `KEY_CHO` -> `"Chờ Key đánh"`, `THEO_KEY`/`KEY_DI_TOI` -> `"Chạy tới Key"`, `KEY_XA` -> `"Key ở xa"`; rời chế độ Key trở về chữ cũ.
- `6595-6665`:
  - Nhịp gọi `FightStep`: radio Key gọi mỗi 2 nhịp (`_tickCount % 2 == 0`), radio khác giữ `% 5 == 2`.
  - Bỏ log `"chưa đặt Key"` khi đang có đội; chỉ truyền `FindGroupLeaderName` làm `tenDuPhong`.
  - So `KeyTargetName` (hoặc `keyLeader`) với `_accounts` (acc khác đang trong game, có `LastSceneId/LastPosX/LastPosY` hợp lệ) để truyền `cungMay, mapK, xK, yK`; đọc lại `KL3DUI._keyName` cùng lượt gọi `QueryLua`.
  - Xả `KL3DUI._fightLog` cả khi `cfg.DanhTheoKey` bật mà `keyLeader` rỗng.
- `6848-6849` (`StopFightIfNeeded`): Xoá `KeyStatus`, `KeyTargetName`.
- `7665-7666`, `7896`, `7928`: Thêm `KEY_CHO`, `KEY_XA` vào `IdleWhitelistPrefixes` và miễn báo động đứng im trong `CheckIdleReport` và `CheckIdleAlarm`.

## 2. Điểm chưa chắc (đã chọn hướng an toàn / không đánh)

1. **Đường dự phòng `SetMainTargetFromList` khi `KL3D_SelectTarget` trả `OFF` và đang bật `onlyPet`**: Spec nói không `onlyPet` thì gọi `SetMainTargetFromList(sid, true, true)`, còn với `onlyPet` khi `KL3D_SelectTarget` bị `OFF` thì không nói rõ tham số thứ 2/3. Đã chọn truyền `SetMainTargetFromList(sid, false, false)` để tránh nhân vật tự ra chiêu, và vẫn đọc lại `KL3D_KeyTarget` kiểm `sidMinhChon == st.sid` trước khi trả `TRAIN`.
2. **Mảng thành viên đội có số phần tử ngoài 1..6**: Khi `teamType == 1` và `leaderGuid` hợp lệ nhưng `(end - begin)/4` ngoài `1..6`, Core giữ `trangthai = "KHONG_THAY"` (tên rỗng) để Lua rơi vào `KEY_XA` đứng chờ, không tự đánh 1:1.
3. **Đồng bộ `cungMay` ở nhịp đầu tiên**: Nhịp đầu tiên khi chưa có `KL3DUI._keyName`, GUI dùng `keyLeader` (nếu có) để tra `_accounts`; từ nhịp thứ 2 trở đi dùng `acc.KeyTargetName` mà Lua đọc từ tổ đội (đúng như spec mục 5 "ở lần gọi sau truyền `cungMay, map, x, y`").
4. **Kiểm tra `acc` cùng máy "trong game"**: Đang kiểm `other.WasInGame && other.NotInGameSince == DateTime.MinValue && !string.IsNullOrEmpty(other.CharName) && !other.CharName.StartsWith("(") && other.LastSceneId >= 0 && (other.LastPosX > 0 || other.LastPosY > 0)`. Nếu acc Key đang chết hoặc đang chuyển cảnh (`LastSceneId < 0`), có thể cần xác nhận thêm có muốn vẫn coi là `cungMay = true` khi acc Key đang chết hay không (hiện vẫn cho `true` nếu còn trong game và có toạ độ).

## 3. Đã kiểm và điều chưa kiểm

### Đã kiểm
- Biên dịch thử `dllmain.cpp` bằng MSVC x86 (`cl /nologo /O2 /LD /MT`) ra thư mục tạm: **thành công (`CL_EXIT=0`, 0 lỗi)**.
- Biên dịch thử `KL3DAuto.Gui` bằng `csc.exe` x86 ra thư mục tạm: **thành công (`CSC_EXIT=0`, 0 lỗi, 0 cảnh báo mới)**.
- Kiểm tra BOM và xuống dòng 4 file sửa: giữ nguyên (`dllmain.cpp`, `MainForm.cs`, `AccountContext.cs` = UTF8-BOM + CRLF; `kl3d_ui_helpers.lua` = NO-BOM + CRLF).
- Quét tĩnh quy tắc Lua 5.0.1 (`#`, `%`, `...`, `\`, `L[`, `string.match/gmatch`) trên toàn bộ đoạn mã thêm/sửa ở `kl3d_ui_helpers.lua`: **0 vi phạm**.

### Điều chưa kiểm
- **Giả lập Lua (mục 6 spec)**: Máy không cài sẵn trình thông dịch `lua.exe` / `luajit` / thư viện Python `lupa`, nên chưa chạy được bộ test giả lập H1–H8, `+0x1DC` cũ, đòn nhanh qua `seq`, đổi quái/đổi Key, đồng hồ lùi, Core cũ, `FightStep` kiểu cũ, `onlyPet`, nhặt lúc đánh/chờ.
- **Kiểm tra trong game thật (mục 6 spec)**: Chưa kiểm đọc `KL3D_KeyTarget` trực tiếp trên `KL3DClient.exe`, chưa thử 10 lần đổi mục tiêu, đứng cạnh quái khác 60 giây khi đội trưởng nghỉ, đội trưởng khuất tầm nhìn, và Nga My buff (theo yêu cầu brief không chạy/tắt game hay Auto và không build vào `bin/` gốc).
