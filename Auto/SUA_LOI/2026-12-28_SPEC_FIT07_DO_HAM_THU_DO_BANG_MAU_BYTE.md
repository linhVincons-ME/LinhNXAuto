# SPEC FIT-07: mặc thử 3D tự tắt sau khi game cập nhật 27/12, dò hàm Thử đồ bằng mẫu byte (28/12/2026)

Sửa ở máy công ty. Máy nhà có bản FIT-06 (rộng hơn, chưa commit); khi gộp thì đối chiếu với bản này.

## Lỗi
28/12 15:30-15:33: mọi lần Mặc thử trả `SIG_SAI:0AD940`. Core ghi cứng 4 RVA của client v100077; client 27/12 22:15 đã dời hàm (lỗi đã biết R3 của KT-01).

## Địa chỉ trong client 27/12 (chỉ để đối chiếu, KHÔNG ghi vào code)
| Hàm | Cũ | Mới (VA) |
|---|---|---|
| Đồng bộ avatar từ nhân vật (this = MySelf) | 0x4399D0 | 0x439A00 |
| RestoreShopFitting | 0x4AD940 | 0x4ADBD0 |
| SetRace(raceId) | 0x472F30 | 0x472FA0 |
| SetEquip(ô, itemId) ghi +0x110 | 0x470270 | 0x4702E0 |
| SetEquipVisual(ô, visId) ghi +0x17C | 0x470510 | 0x470580 |

Hàm đồng bộ gọi đủ cả ba setter, nên là điểm neo duy nhất.

## Sửa `src/KL3DAuto.Core/dllmain.cpp`
1. Bỏ 4 hằng `RVA_FIT_*`, `FitLooksLikeFuncStart` và TODO. Thêm `FitInitSafe()`, gọi từ `FitCheck` đúng 1 lần, bọc `__try/__except` (lỗi: `SIG_SAI:SEH`). Kết quả giữ trong biến tĩnh: 4 con trỏ hàm và `g_fitOffAvatar`.
2. Tìm hàm đồng bộ trong các section thực thi, phải ra ĐÚNG 1 hàm. So byte theo offset từ đầu hàm, chỗ không nêu thì bỏ qua:
   - 0: `55 8B EC 51 8B C1 53 89 45 FC 8B 98`; 12: dword = offset avatar (hiện 0x654); 16: `85 DB 0F 84`
   - 24: `57 8B B8 1C 01 00 00 85 FF 0F 84`; 39: `8B 9B 1C 01 00 00 85 DB 0F 84`
   - 53: `8B 47 08 8B 00 83 F8 FF 0F 84`; 67: `56 50 8B CB E8`, rel32 ở 72 = SetRace
   - 0x93: `33 F6 56 8B CF E8`; 0x9D: `50 56 8B CB E8`, rel32 ở 0xA2 = SetEquip
   - 0xA6: `56 8B CF E8`; 0xAE: `50 56 8B CB E8`
   - 0xB7: `56 8B CF E8`; 0xBF: `50 56 8B CB E8`, rel32 ở 0xC4 = SetEquipVisual
   - 0xC8: `46 83 FE 1B 7C C7`
   Offset avatar phải trong 0x100..0x2000 và chia hết cho 4.
3. Đích rel32 phải nằm trong section thực thi (còn đủ số byte cần đọc), rồi kiểm từng setter:
   - Cả ba bắt đầu bằng `55 8B EC 6A FF 68`.
   - SetEquip: trong 0xA0 byte đầu có `39 8C B0 10 01 00 00` và sau đó `89 8C B0 10 01 00 00`.
   - SetEquipVisual: như trên với `7C 01 00 00`.
   - SetRace: trong 0x50 byte đầu có `8B 4E 08 8B 45 08 8B 11` và sau đó `89 01`.
4. RestoreShopFitting: đúng 1 chỗ trong section thực thi khớp `A1 <4 byte> 8B 48 3C 85 C9 74 ?? E8 <rel32 = hàm đồng bộ> 8B 0D`, và trong 0x50 byte đầu có `68 <địa chỉ chuỗi>` của cả `EquipChange_Player` lẫn `Shop_Fitting_FakeObject` (tìm bằng `FindCString`), và có `C3` sau hai lệnh đó. Byte `3C` phải bằng `OFF_OM_MYSELF`.
5. Bước nào không khớp thì `g_fitWhy = "SIG_SAI:<bước>"` (`DONG_BO`, `NHIEU_DONG_BO`, `OFF_AVATAR`, `SET_RACE`, `SET_EQUIP`, `SET_VISUAL`, `RESTORE`), tắt hẳn, không gọi gì. Giữ tiền tố `SIG_SAI` vì GUI đang dùng. Khớp thì `g_fitSig` ghi RVA của 5 hàm và offset avatar.
6. `PreviewOutfitSafe` và `PreviewOutfitSelfSafe` dùng con trỏ đã dò và `g_fitOffAvatar` thay cho 0x654. Thứ tự gọi giữ nguyên.
7. `PreviewOutfitSelfSafe`: cho phép `visId = -1` (nhỏ hơn -1 mới là `BADARG`), để nút Đóng trả lại được visual cũ khi nhân vật không mặc thời trang.
8. Sửa chú thích cho đúng.

## Sửa `tests/core/core_sig_test.cpp` và `tests/run_tests.py`
- Bỏ nhánh R3 đã biết. Thêm `Check`: `CORE-SIG-18` FitCheck trên exe thật; `CORE-SIG-19` 3 setter và hàm khôi phục đều khác NULL, khác nhau đôi một, offset avatar 0x654; `CORE-SIG-20` làm hỏng 1 byte trong mẫu hàm đồng bộ (vùng nhớ của test ghi được), đặt lại `g_fitChk = 0`, FitCheck phải trả false với `SIG_SAI:DONG_BO`, rồi trả lại byte.
- Tăng số tối thiểu bộ CORE từ 17 lên 20.

## Tài liệu
Thêm mục FIT-07 vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` và một dòng vào `SUA_LOI/README.md`.

## Ràng buộc
Không ghi cứng địa chỉ. Không sửa Lua, GUI hay danh sách bộ (thuộc FIT-06). Build `/W3 /WX` không cảnh báo. Giữ bảng mã và kiểu xuống dòng của từng file.
