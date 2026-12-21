# Tổng hợp kết quả phân tích REA — GAuto (`GAuto_Auto_Full`)

## 1. Tệp .NET Managed (REA `inspect-managed-artifact` / `inspect-managed-native-boundaries`)
- `GAuto Crack.exe` (`GAuto_Auto_None` v2.5.3.2, 320 types, 4.797 methods, 31 forms, 58 P/Invoke) — Evidence: `ev_d59b8f1a6b128d7eb4a60efb3d7308cfd5d280e8238679966848d5974c600c98`, `ev_0c2a9da0daf31dfb390e3b04fd8ff7bbac323f7cf636e97411fcc48f1c8e4e58`
- `GAuto.exe` (`GAuto_Auto_bs` v2.5.3.2, đóng gói/làm nhiễu metadata) — Evidence: `ev_48dcec4522cf4c5412941545c7569868300c60c3d7ab6537379ff0509d4953eb`
- `msvcp120d.dll` (`msvcp120d` v2.1.3.0, .NET/C++/CLI loader `CLoader`) — Evidence: `ev_cf71eace279c49c3af74b867bf170bea10183d8096d429c967d3dbb75e826a05`
- `DfsShlEx32.dll` (`Tamir.SharpSsh` SSH/SFTP bị obfuscate) — Evidence: `ev_46ede95569586797bb99580478b0654b58fb2ccd663d4d7cc354b36e69f032f0`
- `akas.dll` & `akkd.dll` (Mentalis.org Security / DiffieHellman) — Evidence: `ev_dfb887f486ccf5fb0d8283063e6fa5db28ae8e0df226b448df2f22878e4b7250`, `ev_bc7e7606e476e90a6c2906f677590c86a9734b579e5216152e30493be1b34612`

## 2. Tệp Native x86 (REA Ghidra `12.1.4`)
- `tinydll.dll` (2.722 hàm, 858 chuỗi): Core bot tiêm vào `Game.exe` (`TianLongBaBu WndClass`), móc `UI_CEGUI.dll`, `luaplus.dll`, `memalloc.dll`, `WS2_32.dll`. — Evidence: `ev_1fae2009356c3257eec9767e081ad22102c7dbccc99247f485624fb09892ddc0`, `ev_776f646e5953ec11141fc908075a5bccacf4a34138d2c6ce6ab3a56ae044ec6d`
- `gpilot.dll` (437 hàm, 433 chuỗi): Hook `SetWindowsHookExW` (`SetHook`/`RemoveHook`). — Evidence: `ev_0d3b003cd73b2713978121d370669356e4f4ba7b9a20293af15c6a3050f3a53`, `ev_75532fd8d02c21fe7f28e11d370669356e4f4ba7b9a20293af15c6a3050f3a53`
- `sperror.dll` (602 hàm, 144 chuỗi): Agile.NET Runtime (`AgileDotNetRT.pdb` v6.4.0.1). — Evidence: `ev_fde96e6a9f3e98b29bada7c263d59c22deb20b56d0c15500e8ae5c7c378e3414`, `ev_f19dbb2d7c5857f63c006043bdefbf243a6aaa4272ae21874f571237fbd868ca`
- `ghandle.exe` (774 hàm, 541 chuỗi): Tiện ích native (`entry` tại `0x406df3`). — Evidence: `ev_02e566447885317bd881a62b8ee44450aac9a06a29132a980960f5bccb60f1ed`, `ev_515681872eecba9e389f51a1721a3aeadb6da24824e3940141c8434ea13fc013`

## 3. Cơ sở dữ liệu SQLite (REA `inspect-sqlite-database`)
- `TLBB.db` (17 bảng: `auto_paths`, `RunFastTN`, `TNItem`, `TrongTrot`, `KhoangDuoc`, `ATAB`, `PhuBanRaVao`, `phubanpp`, `Skillset`, `Map`, v.v.) — Evidence: `ev_e48c85ff856ffcad68d6b0409b01cc64dda63804a3aa44551aca64666d4eb25b`
- `settings.dat` (5 khóa mặc định trống) — Evidence: `ev_c9896b6b74ef881e36c2b49e2a766d7d38ffbd974e83d2ac38bad4f2320c7380`
