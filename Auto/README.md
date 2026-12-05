# KL3D-Auto — Bộ Adapter & Điều phối GAuto trên nền tảng Kiếm Long 3D

Dự án này chuyển thể các thông số (Specs) và logic ưu tiên của **GAuto** sang chạy trực tiếp trên **Kiếm Long 3D** ([KL3DClient.exe](file:///D:/AI/KiemLong3DFULL/BinRelease/KL3DClient.exe)) bằng cách:
1. **Không sử dụng UI Hook cũ** (`UI_CEGUI.dll` / `memalloc.dll` không tồn tại ở Kiếm Long) — toàn bộ điều khiển đi qua API chuẩn của Kiếm Long (`UISystem.dll`, `LuaPlus.dll`).
2. **Tự động nhận diện (Auto-Attach)** qua Window Class `WuXiaShiJie WndClass` và bộ RVA đã kiểm chứng bằng REA Ghidra.
3. **Chuẩn hóa tọa độ & chống kẹt** (`GAutoAdapter.NormalizeCoords` & `GAutoAdapter.MoveTo`) kết hợp chu kỳ lặp **180ms** (150–200ms) tránh quá tải/ngắt kết nối.


> **Nguyên tắc dự án (Sandy):** mọi code ưu tiên **tiêm vào DLL**, tức là Core.dll gọi hàm của chính game trên luồng game; địa chỉ hàm dò bằng RTTI hoặc mẫu byte, có kiểm tra, sai thì tự tắt. Chỉ khi game không có hàm phù hợp mới dùng Lua/UI. Chi tiết ở `CLAUDE.md`.
---

## 1. Cấu trúc thư mục

```text
KL3D_Auto/
├── README.md
├── lua/
│   ├── gauto_adapter.lua            # Lớp Adapter ánh xạ GAuto -> Lua API Kiếm Long
│   ├── gauto_specs_data.lua         # Bảng thông số (auto_paths, RunFastTN, TrongTrot, KhoangDuoc, ATAB)
│   ├── kl3d_auto_main.lua           # Vòng lặp chính theo thứ tự ưu tiên (180ms)
│   └── modules/
│       ├── mod_thuong_nhan.lua      # Ưu tiên 1: Chạy Thương Nhân
│       ├── mod_ky_nang_song.lua     # Ưu tiên 2: Trồng trọt, Khai khoáng, Hái dược
│       └── mod_ac_tac_ac_ba.lua     # Ưu tiên 3: Phụ bản Ác Tặc & Ác Bá
└── src/
    └── KL3DAuto.Bridge/
        ├── KL3DAuto.Bridge.csproj   # Project C# x86 (.NET 4.0)
        ├── KL3DMemory.cs            # Auto-Attach WuXiaShiJie WndClass & đọc con trỏ KL3DClient.exe
        └── Program.cs               # Vòng lặp theo dõi trạng thái nhân vật (180ms)
```

---

## 2. Cách chạy

1. Chạy `Build_Auto.bat` (cần Visual Studio Build Tools để build `KL3DAuto.Core.dll`) rồi `Mo_Auto.bat` bằng quyền Admin.
   - **Cập nhật bản mới:** chạy `Update_Auto.bat`. Script lấy code mới từ GitHub, đóng Auto, build lại rồi mở lại Auto, giữ nguyên `bin\KL3DAuto.ini`. Chạy `Update_Auto.bat /thu` để chỉ xem có gì mới mà không thay đổi gì.
2. Mở game, vào nhân vật. Auto tự tiêm `KL3DAuto.Core.dll`, rồi **tự nạp toàn bộ thư mục `lua/` vào game** theo thứ tự:
   `kl3d_ui_helpers.lua` → `gauto_specs_data.lua` → `gauto_adapter.lua` → `modules/*.lua` → `kl3d_auto_main.lua`.
   File lớn hơn 32KB được chia nhỏ và ghép lại trong game (`loadstring`), không cần copy vào `BinRelease\AutoLua` nữa.
   Nút "Đồng bộ AutoLua" vẫn giữ để ai muốn tự `dofile` trong game.
3. Cấu hình được lưu tự động vào `bin\KL3DAuto.ini` khi tắt Auto và nạp lại khi mở.
4. Nếu đổi `TLBB.db`, chạy lại `tools\Export-GAutoSpecs.ps1` (đã sửa lỗi RunFastTN, thêm HPItem/MPItem/Map).

Chi tiết các thay đổi và lỗi đã sửa: xem `THAY_DOI_VA_SUA_LOI.md`.
