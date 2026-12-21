# Kho Lưu Trữ Phân Tích Kỹ Thuật — LinhNXAuto / Kiếm Long 3D

Thư mục này quy tụ toàn bộ các file phân tích dữ liệu game Kiếm Long 3D, chế dược/nghề môn phái, phân tích tham chiếu GAuto / GAutoFree / iAuto và TLBB Server để tiện tra cứu lại bất cứ lúc nào.

## Cấu trúc thư mục

1. **`CheDuoc/`** — Phân tích Chế Dược & Nghề chế riêng từng môn phái (trích xuất trực tiếp từ `Config.axp` của Kiếm Long 3D):
   - `CheDuoc_KiemLong3D.xlsx` — Bảng Excel đầy đủ **289 công thức** trên **15 sheet** (`TongQuan`, `TongHop_TatCa`, `CheDuoc_Chung` + 13 sheet riêng từng môn phái: Thiếu Lâm, Minh Giáo, Cái Bang, Thiên Sơn, Thiên Long, Tinh Túc, Nga Mi, Võ Đương, Tiêu Diêu, Mộ Dung, Đường Môn, Quỷ Cốc, Đào Hoa Đảo).
   - `PHAN_TICH_CHE_DUOC_VA_NGHE_MON_PHAI.md` — Bảng tóm tắt số lượng công thức theo từng cấp (1–10) và từng môn phái.
   - `ability.txt`, `itemcompound.txt`, `recipekind.txt`, `petmedicinehccompound.txt` — Dữ liệu gốc đã giải mã từ `Config.axp` và chuyển đổi sang UTF-8 tiếng Việt sạch.

2. **`KiemLong3D/`** — Toàn bộ kết quả REA client Kiếm Long 3D (`D:\AI\KiemLong3DFULL`):
   - `SUMMARY_KiemLong.md`, `SoDoMap.md`, `kl3d_lua_apis.txt`
   - Dữ liệu update `ClientVer=100077`: `kl3d_v100077_rvas.json`, `kl3d_v100077_new_strings.txt`, `config_axp_list_v100077.txt`, `interface_axp_list_v100077.txt`
   - Các file decompile & chuỗi (`ghidra_kl3d.json`, `kl3d_strings.json`, `dec_*.json`, `leaf_*.json`, `kiemlong_launcher_managed.json`).

3. **`TLBB_Server/`** — Các báo cáo phân tích từ server TLBB tham chiếu (`TLBB Onlie\tlbb.tar\tlbb\tlbb\REA_Analysis`):
   - `README_REA_OVERVIEW.md`
   - `PHAN_TICH_NHIEM_VU_VA_AUTO.md` (Q Bang, Tàng Bảo Đồ, Q12 Tô Châu)
   - `BAO_MAT_VA_VAN_HANH_SERVER.md`
   - `BAO_MAT_CHUYEN_SAU_KINH_TE_VA_DUPE.md`

4. **`GAutoFree/`** — Kết quả REA `GAuto_Auto_None.exe` (UI, types, enums, core classes).

5. **`GAuto/`** — Kết quả REA bộ GAuto tham chiếu (`SUMMARY_GAuto.md`, `tlbb_db.json`, managed/native metadata).

6. **`iAuto/`** — Phân tích kiến trúc, giao diện, Q Bang và lộ trình của iAuto / LAuto.
