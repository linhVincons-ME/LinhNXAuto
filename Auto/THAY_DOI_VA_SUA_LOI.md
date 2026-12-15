
---

## 21. Cập nhật REA & RVA cho Game `ClientVer=100077` (15/12)
- **Phân tích REA `KL3DClient.exe v100077`** (`2,613,760` B, SHA256 `69a1c40c2ee1098e2b21d9d1a51bd20adeabe52739068ce998514c1308808b65`):
  - Lưu đầy đủ artifact vào `Auto\REA\KiemLong\`: [kl3d_v100077_rvas.json](REA/KiemLong/kl3d_v100077_rvas.json), [kl3d_v100077_new_strings.txt](REA/KiemLong/kl3d_v100077_new_strings.txt), [config_axp_list_v100077.txt](REA/KiemLong/config_axp_list_v100077.txt), [interface_axp_list_v100077.txt](REA/KiemLong/interface_axp_list_v100077.txt) và cập nhật [SUMMARY_KiemLong.md](REA/KiemLong/SUMMARY_KiemLong.md).
  - Toàn bộ 5 RVA tĩnh dự phòng dịch `+0x3000`: `RVA_OBJECT_MANAGER = 0x002727C0`, `RVA_SCENE_MANAGER = 0x00272698`, `RVA_SCRIPT_SYSTEM = 0x002850E0`, `RVA_WORLD_MANAGER = 0x00285108`, `RVA_MAIN_HWND = 0x00272620`.
  - Mẫu byte `SELL_PAT` của `KL3D_ShopSell` (`Booth_SellItem`) vẫn khớp duy nhất tại `0x004ac9ad`.
  - Đã cập nhật RVA dự phòng mới trong [KL3DMemory.cs](src/KL3DAuto.Bridge/KL3DMemory.cs) và [dllmain.cpp](src/KL3DAuto.Core/dllmain.cpp).
  - `Config.axp` (`1,611` mục) & `Interface.axp` (`740` mục): `commonitem.txt` tăng lên `4,276,527` B, `equipbase.txt` tăng lên `8,956,922` B.
