# Tổng hợp kết quả phân tích REA — GAutoFree (`D:\DevV2\Auto_Free\GAUTOFREE\Release`)

## 1. Cấu trúc tệp trong `GAUTOFREE\Release`
- Nguồn dữ liệu đầy đủ (kèm kích thước & SHA256): [files_GAUTOFREE_Release.json](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/GAutoFree/files_GAUTOFREE_Release.json)
- Tệp thực thi chính: `GAuto_Auto_None.exe` (4,184,576 bytes, .NET x86 không obfuscate, kèm `GAuto_Auto_None.pdb` 2,848,256 bytes).
- Các thành phần đi kèm:
  - Native DLL / Hook / Launcher: `tinydll.dll`, `gpilot.dll`, `glogin.dll`, `ghandle.exe`, `GLauncher.exe`, `AssemblyLoaderx86.dll`
  - Cấu hình & Dữ liệu offline: `LOGIN.json`, `MyBase.json`, `settings.dat`, `TLBB.db`, `versions.txt`
  - Thư viện .NET: `ObjectListView.dll`, `Newtonsoft.Json.dll`, `System.Data.SQLite.dll`, `Ionic.Zip.dll`

## 2. Kết quả trích xuất Metadata & Kiến trúc (`GAuto_Auto_None.exe`)
- Tổng số Type được trích xuất: **285 types** — chi tiết tại [types_GAuto_Auto_None.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/GAutoFree/types_GAuto_Auto_None.txt).
- Toàn bộ Enum hệ thống: [enums_GAuto_Auto_None.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/GAutoFree/enums_GAuto_Auto_None.txt):
  - `SmartBot.AllEnums+AIModes`: `DANHQUANHDIEM (0)`, `DANHTUDO (1)`, `HOTRO (2)`, `KHAIKHOANG_HAIDUOC (3)`, `TRONGTROT (4)`, `THUONGNHAN (5)`, `SCRIPTING (6)`, `NHIEMVU (7)`.
  - `SmartBot.AllEnums+CharStatuses`: `IDLE (0)`, `REG_MOVE (2)`, `MOUNT (100)`, `EATING (101)`, `STALLING (102)`, `SEND_SKILL (200)`, `CLEAN_INVENTORY (201)`, `MOVE_TO_TARGET (205)`, `GOGOGO (250)`, `NHATBOC (251)`, `VETHANH (350)`, `NMBUFFMAU (351)`, `SELLING_NPC (352)`, `BUYING_NPC (353)`, `LENLAIBAITRAIN (354)`, `RUNNING_THUONGNHAN (9996)`, `MOVE_LONG_PATH (9997)`, `PET_HEALING (9998)`, `SELF_HEALING (9999)`, `TRIEUTAP (10000)`, `TRIEUTAPNOW (10001)`, `DUNGPHUDIVE (10002)`.
  - `SmartBot.AllEnums+PetActions`: `XuatChien (1)`, `CS_HT (2)`.
  - `SmartBot.AllEnums+NhatItemModes`: `NHATHET (0)`, `NHATLIST (1)`, `NHATLOAITRU (2)`.
  - `SmartBot.AllEnums+AutoModes`: `Lite (5)`, `Deluxe (4088)`, `Pro (1045820)`.
- Chi tiết Fields / Properties / Methods của các lớp cốt lõi (`SmartBot.frmMain`, `SmartBot.AutoAccount`, `SmartBot.PetClass`, `SmartBot.LoginProfileClass`, `SmartBot.AutoSettings`): [classes_core_GAuto_Auto_None.txt](file:///D:/DevV2/Auto_Free/Auto_free_mk_123456/Auto/REA/GAutoFree/classes_core_GAuto_Auto_None.txt).

## 3. Cơ chế cốt lõi đã đối chiếu sang `KiemLongAuto`
- Bật/tắt Auto theo checkbox dòng nhân vật (`_isAIEnabled`): tích = BẬT, bỏ tích = TẠM DỪNG toàn bộ.
- Quản lý Pet (`SmartBot.PetClass`): `ActivePetIndex`, `AlwaysActivePetName` (mặc định `Không xuất`), `CongSinhPetName`, `HuyetTePetName`.
- Tách biệt `Chế độ` (`AIModes`) và `T.Thái` (`CharStatuses`) trên `ListView`.
