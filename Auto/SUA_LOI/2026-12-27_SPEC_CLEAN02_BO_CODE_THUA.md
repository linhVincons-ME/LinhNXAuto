# CLEAN-02: Bỏ hàm và biến không còn dùng

- Ngày: 27/12/2026. Nền: nhánh `gop/fix27-key01-pb01` (e665498).
- Người viết đặc tả và duyệt: Claude. Người sửa code: agy.
- Nguyên tắc: **chỉ xoá code không ai chạy tới. Không đổi hành vi, không đổi chuỗi log, không sửa lỗi khác, không định dạng lại file, giữ nguyên kiểu xuống dòng và bảng mã của từng file.**

Cách tìm: `tests/static/lua_lint.py` phân tích cú pháp toàn bộ 21 file Lua, tính cả lời gọi từ chuỗi trong C#; trình biên dịch C# (CS0169, CS0414, CS0649) và Roslyn. Sau đó đọc tay từng chỗ.

## 1. Được sửa đúng các file sau
`lua/gauto_adapter.lua`, `lua/kl3d_auto_main.lua`, `lua/kl3d_glogin.lua`, `lua/kl3d_ui_helpers.lua`, `lua/modules/{mod_ac_tac_ac_ba,mod_che_duoc,mod_ky_nang_song,mod_q12_to_chau,mod_q_bang,mod_su_mon,mod_tang_bao_do,mod_thuong_nhan}.lua`, `src/KL3DAuto.Core/dllmain.cpp`, `src/KL3DAuto.Gui/{MainForm,GLogin}.cs`.

Số dòng dưới đây là số dòng TRƯỚC khi sửa.

## 2. Lua: xoá cả hàm (kèm chú thích riêng của hàm đó)
| File | Dòng | Hàm |
|---|---|---|
| mod_q12_to_chau | 712 | `local function InQ3PhoBan` |
| mod_su_mon | 744, 793, 2315 | `PetMaxSafe`, `ListMobsRaw`, `RandInt` |
| mod_tang_bao_do | 256, 307 | `ItemDesc`, `FindMapInBag` |
| mod_thuong_nhan | 649, 957 | `DialogCount`, `IsExtra` |
| mod_ac_tac_ac_ba | 102, 293 | `ModAcTacAcBa.ShouldRunNow`, `ModAcTacAcBa.InstSect` |
| mod_q_bang | 2382 | `ModQBang._CheckMoneyAndBagForBuy` |
| mod_che_duoc | 250, 259 | `ModCheDuoc.Start`, `ModCheDuoc.Stop` |

## 3. Lua: biến thừa
Lời gọi hàm ở vế phải phải GIỮ NGUYÊN, chỉ đổi tên biến nhận.

| File:dòng | Sửa thành |
|---|---|
| gauto_adapter:257 | `local _, ic = BuffText(i)` |
| gauto_adapter | xoá dòng gán `GAutoAdapter._now = nowMs` (988) |
| kl3d_ui_helpers:4007 | xoá dòng `GAutoAdapter._gameRoute = nil` (đợt 2) |
| kl3d_auto_main:563 | `local _, rp = pcall(KL3DAuto.MapGraphDump)` |
| kl3d_glogin:144 | `local ok = pcall(...)` (bỏ `, e`) |
| kl3d_ui_helpers:894 | xoá dòng `local name = USE_METHODS[m]` |
| kl3d_ui_helpers:2086 | `local okRev = FindAndCastSkill(...)` |
| kl3d_ui_helpers:2537 | xoá dòng `local mapKey = ...` (không đổi các chỉ số `f[n]` khác) |
| mod_che_duoc:348 | `local _, mvSt = ...` |
| mod_ky_nang_song:731 | `local _, mvs = ...` |
| mod_ky_nang_song:1057, 1721 | `local _, st = ...` |
| mod_ky_nang_song:1311 | xoá `local KEY_HARVEST = ...` |
| mod_ky_nang_song:1341 | xoá `local icon = ...` |
| mod_ky_nang_song:53 | xoá `ModKyNangSong._evLogged = false` |
| mod_q12_to_chau:1003, 1020, 1123, 1165, 1221, 1275 | xoá dòng `local i` đứng trước `for i = ...` |
| mod_q12_to_chau:73 | xoá `ModQ12.Q3_BOSS_KEYS` |
| mod_q_bang:5401 | `local _, why = ...` |
| mod_su_mon:2960, 2968 | xoá `local arrivedNow = false` và `arrivedNow = true` |
| mod_su_mon:204, 205, 206 | xoá `VAN_HAM_NHI`, `HVD_SCENE`, `HVD_PATROL` |
| mod_tang_bao_do:29, 33 | xoá `MISSION_TRUNG_HUNG`, `ITEM_BAO_TANG_DO` |
| mod_tang_bao_do:941 | `local aim = ReadDialogAim(ui)` |
| mod_tang_bao_do:1989 | `local slot, act = FindBagItemByDefId(...)` |
| mod_thuong_nhan:1368, 1382 | `local _, st = ...` |

## 4. C#
- `MainForm.cs`: xoá khai báo `_cboxNoKS` (57), `_numTheoSau` (59), `_cboxNMQuanDoan` (68), giữ các biến khác cùng dòng. Xoá 3 bản `AddQuestRow` có `out` (1641, 1652, 1664), GIỮ bản 5 tham số ở 1631. Xoá hàm `ReadConfigFromUi` (4309, không ai gọi) và hàm riêng `GetSelectedPetIndex` (3643) vì chỉ `ReadConfigFromUi` dùng. Hàm riêng nào khác chỉ `ReadConfigFromUi` gọi thì xoá theo và liệt kê ra.
- `GLogin.cs`: xoá trường `DryRun` (69) và dòng `if (DryRun) ...` (354).

## 4b. C#: trường cấu hình ghi mà không ai đọc (đợt 2)
Trong `AccountRuntimeConfig` (MainForm.cs): `TrungAc`, `TanThu`, `XayDung`, `BTDMoBanDo`, `AnKhongThuNho`. Xoá khai báo trong lớp và chỗ gán trong hàm dựng cấu hình từ `acc.Settings` (`GetB`/`= false`). GIỮ NGUYÊN các ô trên giao diện `_cboxTrungAc`, `_cboxTanThu`, `_cboxXayDung`, `_cboxBTDMoBanDo`, `_cboxAnKhongThuNho` và mọi chỗ dùng chúng, vì vị trí ô ảnh hưởng tới .ini kiểu cũ và `_cboxAnKhongThuNho` đang được đọc trực tiếp.

## 5. Core
- `dllmain.cpp`: xoá hàm `Lua_KL3D_TalkNpc` (708), `TalkNpcSafe` (690) kèm chú thích (687-689) và dòng `RegisterOne(L, "KL3D_TalkNpc", ...)` (3070). Xoá theo hằng `NPC_TALK_DIST` (375), kiểu `SvrIdCtx`, hàm `VisitFindKeyByObj` NẾU không còn chỗ nào khác dùng. KHÔNG đụng `NpcInit`, `g_sendDefEvt` và các mẫu byte.

## 6. Không được đụng
`KL3DUI.MissionAccept/Continue/Submit`, `EventRequest`, `KL3DAuto.MapGraphDump`, `KD_VER/QB_VER/TN_VER`, `KL3D_PreviewOutfitSig`, `ErrorLog.Clock`, `ErrorLog.NhanFile`, thư mục `tests/`, `bin/`.

## 7. Nghiệm thu
1. `python -I tests/run_tests.py --dot-bien`: kết quả `DAT`, lint 0 lỗi 0 thừa.
2. File mẫu hành vi `tests/lua/pb01/vang_khongdoi.txt` không đổi một chữ.
3. Core, Bridge, Gui biên dịch được; C# không còn CS0169/CS0414/CS0649.
4. Diff chỉ có dòng xoá và các dòng đổi tên biến nêu ở trên.
