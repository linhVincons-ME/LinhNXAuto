# Tổng hợp kết quả phân tích REA — Kiếm Long 3D (`KiemLong3DFULL`)

## 1. Tổng quan mục tiêu (`KL3DClient.exe` & `Launcher.exe`)
- `Launcher.exe` (`.NET`, `Launcher v1.0.0.0`): cập nhật từ `http://chnupdate.info/kl3d/data/serverinfo.txt` và tải gói `.zip` qua FTP. — Evidence: `ev_1d15d63b20a6c7b0a32f5d1e4e27ecf2010cd436627c8acb913f00926a26752c`
- `KL3DClient.exe` (`PE x86`, ImageBase `0x400000`, `11.912` hàm, `7.088` chuỗi, Window Class `WuXiaShiJie WndClass`) — Evidence: `ev_2afa5397f85860f67d8aaef7d5991b1edd4d403a13c32685f2f00d338d1433e9`, `ev_265add856b08b4ebc1ec18b371e17846427f1a086927f967f014787cd1157032`

## 2. Địa chỉ & Con trỏ đã dịch ngược (REA Ghidra `12.1.4`)
| Thành phần | Địa chỉ (VA / RVA) | Tệp JSON / Evidence ID |
| :--- | :--- | :--- |
| Khởi tạo Singleton (`CObjectManager`, `CWorldManager`, `CScriptSystem`, `CDataPool`) | `0x0057c410` (`+0x17c410`) | `dec_0x57c9b3.json` (`ev_d4bb6d4f1af37aaa5b17702a2df58c43f642db706682638347a6ffde88965e52`) |
| `DoString` & `CScriptSystem*` (`0x006820e0 -> vtable+0x38 -> lua_State*`) | `0x00489dc0` (`+0x89dc0`) | `dec_0x489ea9.json` (`ev_b0ad2c20986a0e3cbc5d448ee0ba8c01c7305d858e7b4817c2080f1091d0816a`) |
| Bảng đăng ký **1.250 hàm Lua API** (`kl3d_lua_apis.txt`) | `0x0048b7b8` (bảng lớn 6.154 dòng) | `dec_0x48b7b8.json` (`ev_e6f17253504e9d043ee1a0ef8b302a75231dc3f3e1077658bf66f87cc1627647`) |
| `CObjectManager*` (`0x0066f7c0`), `PlayerMySelf` (`+0x3C`), `SetMainTargetFromList` | `0x004b64b0` (`+0xb64b0`) | `leaf_0x4b64b0.json` (`ev_2e6b5d35cfd270865eee893a3990fc86308a3decc99de1c87fa179e719595640`) |
| `Target:GetHPPercent` (`+0x11C -> +0x08 -> +0x3C`) | `0x004bc040` (`+0xbc040`) | `leaf_0x4bc040.json` (`ev_38ec817936b8b8573512c8972a5570ec9e0650719bb5fcb3d35a7e2730b24032`) |
| `GetSceneID` (`DAT_0066f698 -> vtable+0x48`) | `0x004b33c0` (`+0xb33c0`) | `leaf_0x4b33c0.json` (`ev_4ca81d8b02e7a7163e6bcf5758c693f6551265d43deadfb6edb094820e48a6e8`) |
| `GetPlayerFromList` (danh sách người chơi/NPC) | `0x004b2da0` (`+0xb2da0`) | `leaf_0x4b2da0.json` (`ev_f03bd1374813a2f689e483569e32f9e93cdb7ac267048f6cb3488373caaa5eba`) |
| `Pet:GetHP` (`piVar2[0xe]` = `+0x38`) | `0x004e5e00` (`+0xe5e00`) | `leaf_0x4e5e00.json` (`ev_256b5222abab47fead7dbca9b454f62660a7156842acaca09ac4bdf757307adc`) |

---

## 3. Cập nhật REA — Phiên bản `ClientVer=100077` (`15/12/2026`)
- Tệp dữ liệu REA mới đã lưu:
  - [kl3d_v100077_rvas.json](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/KiemLong/kl3d_v100077_rvas.json) — SHA256 mới và bảng RVA dịch `+0x3000`
  - [kl3d_v100077_new_strings.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/KiemLong/kl3d_v100077_new_strings.txt) — 145 chuỗi `.rdata` mới so với `v100059`
  - [config_axp_list_v100077.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/KiemLong/config_axp_list_v100077.txt) — Danh sách 1,611 tệp trong `Config.axp` (`15/12/2026`)
  - [interface_axp_list_v100077.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/KiemLong/interface_axp_list_v100077.txt) — Danh sách 740 tệp trong `Interface.axp` (`15/12/2026`)
- **KL3DClient.exe (`2,613,760` bytes, SHA256 `69a1c40c2ee1098e2b21d9d1a51bd20adeabe52739068ce998514c1308808b65`)**:
  - Toàn bộ `1,250` Lua API cũ vẫn còn nguyên (`0` hàm bị xóa).
  - Bổ sung: Crash Dump & Memory Telemetry (`stack[%02u] = %p`), phím tắt ẩn người chơi `SHORTCUT_F11F12 apply_hide_other`, `[GuildWarRoute]`, `[ChatHistory085]`, `HUYENSUC_ATTR_*`, `Shop_Fitting`, `PetProcreate`.
  - Bảng RVA tĩnh dịch `+0x3000` so với `v100059`:
    - `RVA_OBJECT_MANAGER`: `0x0026F7C0` -> `0x002727C0` (`853` xrefs)
    - `RVA_SCENE_MANAGER`: `0x0026F698` -> `0x00272698` (`130` xrefs)
    - `RVA_SCRIPT_SYSTEM`: `0x002820E0` -> `0x002850E0` (`25` xrefs)
    - `RVA_WORLD_MANAGER`: `0x00282108` -> `0x00285108` (`382` xrefs)
    - `RVA_MAIN_HWND`: `0x0026F620` -> `0x00272620` (`63` xrefs)
    - `SELL_PAT` (`Booth_SellItem`): vẫn khớp duy nhất 1 vị trí tại VA `0x004ac9ad`.
- **Main.dll (`3,927,040` bytes, `11/12/2026`)**: chuyển `FileSystemArchive::open` sang API Unicode (`CreateFileW`, `FindFirstFileW`, `MultiByteToWideChar`) và cập nhật xử lý D3D9 Swap Chain resize.
- **Config.axp (`62,359,050` bytes, `15/12/2026`)**: `commonitem.txt` tăng lên `0x0041412F` (`4,276,527` B, CRC `72B1C9AC`); `equipbase.txt` tăng lên `0x0088ABFA` (`8,956,922` B, CRC `462D3670`).
