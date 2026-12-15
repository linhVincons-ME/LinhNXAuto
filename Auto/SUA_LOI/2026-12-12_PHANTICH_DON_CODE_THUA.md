# PHÂN TÍCH: Dọn code debug và hàm thừa (đề xuất mục 45g / CLEAN-01)

Ngày: 12/12/2026. Người phân tích: Claude. Trạng thái: **CHỜ SANDY DUYỆT, chưa giao agy.**
Bản code đối chiếu: máy E: `E:\TLBB\KiemLong\Auto_free_mk_123456\Auto` (Version Lua "45d", mod_q_bang đã có QB-06).

Cách dò: liệt kê mọi hàm Lua (`function X.Y`, `local function`), hàm/trường C#, hàm Core.dll đăng ký cho Lua;
rồi tìm tên đó trong TOÀN BỘ lua/ + src/ (cả chuỗi Lua mà C# gửi bằng QueryLua/ExecSafeLua, cả cách gọi qua `U().Ten`,
`KL3DUI.Fn("Ten")`, alias `local X = ...`), bỏ các dòng chú thích. Hàm "thừa" = không còn chỗ nào gọi.
Kết quả chung: code khá sạch, **không có khối code bị comment bỏ**, Core.dll không có hàm C++ thừa.

---

## Nhóm A. Chắc chắn thừa (không ai gọi, xoá không đổi chức năng)

| # | Vị trí | Hàm / mục | Ghi chú |
|---|---|---|---|
| A1 | lua/kl3d_auto_main.lua:123-247 | `KL3DAuto.MapProbe()` | Dò dữ liệu đi liên map (05/12), ghi %TEMP%\kl3d_map_probe.txt + dump .luac. Không chỗ nào gọi; dữ liệu đã chuyển thành lua/kl_map_graph.lua. ~125 dòng. |
| A2 | lua/kl3d_ui_helpers.lua:500-503 | `KL3DUI.MapToRaw` | Hàm ngược của RawToMap, không dùng. |
| A3 | lua/gauto_adapter.lua:219-231 | `GAutoAdapter.HasBuff` | Không dùng (buff Nga My dùng đường khác). |
| A4 | lua/gauto_adapter.lua:690-700 | `GAutoAdapter.AddPointOverride` | Không ai thêm điểm sửa kẹt lúc chạy; `POINT_OVERRIDES` và `ResolvePointOverride` VẪN GIỮ. |
| A5 | lua/gauto_adapter.lua:1783-1793 | `GAutoAdapter.DescribePath` | Bản cũ của nút "Hướng nào?", đã thay bằng `DescribePathEx` (44l). |
| A6 | lua/modules/mod_thuong_nhan.lua:167 | `ModThuongNhan.GoHome` | Bọc 1 dòng gọi StartBack, không ai gọi. |
| A7 | lua/modules/mod_thuong_nhan.lua:952-955 | `local NearNpc` | Không dùng. |
| A8 | lua/modules/mod_ky_nang_song.lua:1376-1381 | `local NextNpc` | Không dùng. |
| A9 | lua/modules/kl_quest.lua:75-83 | `KLQuest.Abandon` | Không dùng (Q bang có `Abandon` riêng ở mod_q_bang.lua:1186). |
| A10 | src/KL3DAuto.Bridge/KL3DMemory.cs:54-55 | P/Invoke `FindWindow` | Chỉ dùng `FindWindowEx`. |
| A11 | src/KL3DAuto.Bridge/KL3DMemory.cs:431-441 | `SendKey()` | Gửi phím kiểu cũ, không còn gọi (đã chuyển sang Core.dll). |
| A12 | src/KL3DAuto.Bridge/KL3DMemory.cs:36,37,38,39 | `RVA_SCENE_MANAGER`, `RVA_SCRIPT_SYSTEM`, `RVA_WORLD_MANAGER`, `RVA_MAIN_HWND` | Hằng RVA bản v100059, không dùng (giữ `RVA_OBJECT_MANAGER` vì là dự phòng). |
| A13 | src/KL3DAuto.Gui/GLogin.cs:92-97 | `ProfileNameForPid()` | Không gọi. |
| A14 | src/KL3DAuto.Gui/MainForm.cs:2849-2859 | `ParseSelectedMapId()` | Đã thay bằng `ParseMapComboId`. |
| A15 | src/KL3DAuto.Gui/MainForm.cs:117,1173 | trường `_grpQBChu` | Chỉ gán, không đọc. |

Không xoá: các hàm override của lớp Encoding trong KL3DMemory.cs:768-789 (bắt buộc phải có dù không gọi trực tiếp).

## Nhóm B. Nghi ngờ, cần Sandy quyết

| # | Vị trí | Mục | Vì sao hỏi |
|---|---|---|---|
| B1 | lua/kl3d_ui_helpers.lua:2699-2723 + dllmain.cpp (KL3D_EventRequest / MissionAccept / MissionContinue / MissionSubmit) | Nhận/trả Q bằng gói tin qua Core.dll | Chưa module nào dùng, nhưng đúng hướng "ưu tiên tiêm DLL" cho Q bang/Sư Môn sau này. Đề xuất GIỮ. |
| B2 | lua/kl3d_auto_main.lua:248-290 | `KL3DAuto.MapGraphDump()` + cờ `DumpMapGraphNow` | Công cụ xuất lại sơ đồ map khi game cập nhật. Chỉ chạy khi bật cờ tay. Đề xuất GIỮ. |
| B3 | lua/kl3d_ui_helpers.lua:1104-1240, 1249-1296, 1297-1390 + MainForm.cs:2985-3013 | `DebugTN`, `DebugNpc`, `DebugBagSummary`, `DiagPartial` | **Nút "Hồi phục" (tab Train) sau khi ăn thuốc còn chạy cả bộ chẩn đoán này**: quét toàn bộ `_G`, đọc metatable, gọi hàm game qua GuardCall và ghi file `kl3d_dump_*.luac`. Đây là đồ nghề dò Thương nhân/dùng thuốc từ 01/12, nay đã chạy được. Ghi chú cũ: quét `_G` từng làm hỏng lệnh gọi. Đề xuất: bỏ phần chẩn đoán khỏi nút Hồi phục và xoá 4 hàm (~300 dòng). Kéo theo `TN_PAT`, `MatchPat`, `GuardBegin/GuardEnd` nếu không còn ai dùng (agy kiểm lại). |
| B4 | lua/modules/mod_q_bang.lua:908-924, 938 | `DiagQuestApi()` | Lần đầu trả Q mỗi phiên quét toàn `_G` tìm hàm Quest/Mission để ghi log. Đã biết game dùng hàm nào. Đề xuất xoá. |
| B5 | _backup_truoc_khi_sua/ | Bản sao code trước 01/12 | Git đã lưu lịch sử. Đề xuất xoá thư mục. |
| B6 | bin/KL3DAuto.Gui.cu25876.exe, bin/KL3DAuto.ini.bak | File cũ | .exe từ 04/12, .ini.bak từ 03/12. Đề xuất xoá. |
| B7 | bin/kl3d_dump_*.luac (4 file), bin/kl3d_buoc.txt | Đồ chẩn đoán 01/12 | Xoá. **Sửa 12/12 22:45:** `bin/kl3d_hong.txt` PHẢI GIỮ: đây là danh sách hàm gây sập mà GuardCall/CallAll đọc lúc chạy (DumpDir = bin), bản trước ghi nhầm là file cũ. |
| B8 | bin/*.prev.exe / *.prev.dll | Bản dự phòng do Update_Auto.bat tạo | Dùng để quay lại bản trước. Đề xuất GIỮ. |
| B9 | bin/kl_map_graph_raw.txt, bin/ExtractKLR1.exe | Dữ liệu thô sơ đồ map, tool giải nén | Nguồn của kl_map_graph.lua. Đề xuất GIỮ. |
| B10 | bin/logs/*.log, bin/LoiDuLieu.txt | Log | Không đụng (Sandy tự quản). |

## Nhóm C. Log chẩn đoán còn chạy mỗi phiên (có thể Sandy vẫn cần)

Số lần trong log 12/12 (3845 dòng):

| # | Vị trí | Log | Số dòng/ngày | Đề xuất |
|---|---|---|---|---|
| C1 | mod_thuong_nhan.lua:250-255 | `Thuong nhan [DIAG] KL3D_BagItemParam(n) => ...` (1 lần/ô/phiên) | 52 | Xoá: đọc giá đã ổn. |
| C2 | mod_thuong_nhan.lua:298-311 | `[DIAG] Note act: ...` (chỉ khi không đọc được tiền phiếu) | 0 | Giữ (chỉ hiện khi lỗi). |
| C3 | mod_thuong_nhan.lua:1201, 1214 | `[DIAG_SHOP]`, `[DIAG] Khong mo duoc shop` | ít | Giữ (TN-20/TN-22 chưa xác nhận xong). |
| C4 | kl3d_ui_helpers.lua:505, 570-574 | `Map N: GetPos cu / Core` (1 lần/map) | 65 | Xoá nếu 45a (toạ độ Core) đã ổn. |
| C5 | mod_q_bang.lua:249-254 | `Q bang: buoc i/n=...` mỗi khi bước đổi | 179+72 | Giữ tới khi Q bang ổn, hoặc chỉ ghi khi WAIT/lỗi. |
| C6 | gauto_adapter.lua:999 | `Doi map: a -> b (dich map c)` | 259 | Giữ (soi đi đường). |
| C7 | MainForm.cs:3719-3752 + kl3d_ui_helpers.lua:2983 | `HiddenSleepProbe`: đo game "ngủ" khi ẩn, mỗi 30 s 1 dòng | tuỳ | Hỏi: HIDE-01 đã kết luận chưa? |

---

## Câu hỏi cho Sandy

1. Nhóm A (15 mục): đồng ý xoá hết?
2. B1, B2: giữ như đề xuất?
3. B3: bỏ chẩn đoán khỏi nút "Hồi phục" và xoá bộ DebugTN/DebugNpc/DebugBagSummary?
4. B4: xoá DiagQuestApi?
5. B5, B6, B7: xoá các thư mục/file cũ?
6. Nhóm C: chọn mục nào xoá (C1, C4 tôi đề xuất xoá), C5 giữ nguyên hay rút gọn, C7 còn cần không?
7. Thứ tự: làm QB-09 (đang chờ code, mục 45f) trước rồi mới dọn, hay dọn trước? Cả hai cùng sửa mod_q_bang.lua.

## Sau khi duyệt

Claude viết `2026-12-12_SPEC_CLEAN01_DON_CODE_THUA.md` giao agy theo đúng các mục được duyệt, rồi build lại
(Build_Auto.bat), kiểm tra biên dịch Lua 5.0 và grep lại để chắc không còn chỗ gọi tới hàm đã xoá.
