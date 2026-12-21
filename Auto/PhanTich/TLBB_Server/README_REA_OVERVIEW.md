# Tổng quan REA Server TLBB gốc (`D:\DevV2\Auto_Free\TLBB Onlie\tlbb.tar\tlbb\tlbb`)

## 1. Cấu trúc tổng thể của Server
- **`Billing\`**: Dịch vụ xác thực & quản lý KNB/Point (`config.ini`, `libmysql.dll`, cổng lắng nghe `12680`).
- **`Server\`**:
  - Binary ELF Linux: `Login` (`10.7 MB`), `Server` (`16.3 MB`), `World` (`24.6 MB`), `ShareMemory` (`4.6 MB`), `smtool`.
  - Script vận hành: `run`, `stop`, `shm`, `whileLogin.sh`, `GiftCodeCreate.php`.
  - `Server\Config\`: Toàn bộ cấu hình mạng, DB, drop rate (`DropBoxContent.txt`, `MonsterDropBoxs.txt`, `DropRateOfItemTable.txt`), GM (`GMList.ini`), whitelist hàm client được gọi (`AllowableScriptFunc.txt`), và ShareMemory (`ShareMemInfo.ini`).
- **`Public\`**:
  - `Public\Config\`: Bảng dữ liệu dùng chung (`CommonItem.txt`, `EquipBase.txt`, `CityBuilding.txt`, `GrowPoint.txt`, ...).
  - `Public\Data\Script\`: Toàn bộ logic Lua phía server, đăng ký qua `Public\Data\Script.dat`.
  - `Public\Scene\`: Dữ liệu bản đồ, `.nav`, `_area.ini`, `_monster.ini`.

## 2. Giá trị ứng dụng cho LinhNXAuto (tham chiếu iAuto & GAutoFree)
1. **Tận dụng dữ liệu gốc để khỏi đoán mò ID / ScriptID**:
   - `Public\Data\Script.dat` chứa bảng ánh xạ chuẩn 100% giữa `ScriptID` và tệp Lua nhiệm vụ (ví dụ Q Bang `600002..600044`, BTD `229020/229021/715031`, Tân Tam Hoàn Tô Châu `050220..050222`).
   - `Public\Config\CommonItem.txt` & `EquipBase.txt` là bản text không mã hóa — có thể đối chiếu chéo trực tiếp với bản `Config.axp` của Kiếm Long 3D (`v100077`).
2. **Định hướng kiến trúc cho LinhNXAuto**:
   - **GAutoFree** mạnh về quản lý đa tài khoản (`AutoAccount`), state-machine (`CharStatuses`, `AIModes`), và bảng dữ liệu đường đi `AutoPaths`.
   - **iAuto** mạnh về xử lý thực dụng các phó bản/nhiệm vụ bằng ScriptID + `XSCRIPT` + tọa độ NPC chuẩn.
   - **LinhNXAuto** nên giữ kiến trúc **in-process Lua + RTTI** (`KL3DAuto.Core.dll` chống crash SEH/stack) kết hợp bộ dữ liệu `ScriptID / MissionID / ItemID` trích trực tiếp từ server gốc này để triển khai Q Bang 8 chữ, Bảo Tàng Đồ và Q Tô Châu.

## 3. Danh sách tệp REA đã lưu trong `REA_Analysis\`
- [README_REA_OVERVIEW.md](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/README_REA_OVERVIEW.md) — Tổng quan kiến trúc & định hướng ứng dụng
- [PHAN_TICH_NHIEM_VU_VA_AUTO.md](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/PHAN_TICH_NHIEM_VU_VA_AUTO.md) — Phân tích chi tiết Q Bang, Bảo Tàng Đồ, Q Tô Châu cho LinhNXAuto
- [BAO_MAT_VA_VAN_HANH_SERVER.md](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/BAO_MAT_VA_VAN_HANH_SERVER.md) — Kiểm toán bảo mật & lỗi vận hành server
- [missions_extracted.json](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/missions_extracted.json) — Dữ liệu JSON trích xuất tự động cho 43 script Q Bang, 4 script BTD, 5 script Q Tô Châu
- [security_suspect_scripts.txt](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/security_suspect_scripts.txt) — Mẫu các script nhạy cảm (`TestNPC.lua`, `TOPChampion.lua`, `debug_hook.lua`, `eprize.lua`)
- [script_dat_hits.txt](file:///D:/DevV2/Auto_Free/TLBB%20Onlie/tlbb.tar/tlbb/tlbb/REA_Analysis/script_dat_hits.txt) — Chỉ mục ScriptID trích từ `Script.dat`
