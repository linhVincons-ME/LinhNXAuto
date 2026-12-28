# SPEC FIT-06: Tab Thời trang không chạy với client 27/12, rà toàn bộ và sửa

Changelog: mục **FIT-06**. Người yêu cầu: Sandy, 28/12/2026. Phân tích: Claude. Code: agy.
Client đã xem: `KL3DClient.exe` build 27/12/2026 22:15, SHA256 `c7950185bbe4…`, ClientVer 100090. Đọc file trên đĩa, chưa thử trong game.

## 1. Đối chiếu

| Bên | Có gì về thời trang |
|---|---|
| iAuto (mã nguồn `LAuto/src/iAuto`) | Không có. Tìm `fashion`, `thời trang`, `Shop_Fitting`, `EquipChange`, `Display_Dress`: 0 kết quả |
| GAutoFree (`GAuto_Auto_None.exe`) | Không có. Tìm các chuỗi trên dạng ASCII và UTF-16: 0 kết quả |
| Client Kiếm Long | Có sẵn chức năng "Thử đồ" của cửa hàng. Lấy cách làm của client làm chuẩn |

Cách client tự thử đồ (`0x4ADAD4` gọi `0x439670`): đồng bộ avatar `EquipChange_Player` theo nhân vật, rồi **chỉ** đặt visual của ô bằng `SetEquipVisual`, rồi gắn `Shop_Fitting_FakeObject`. Mã thời trang được kiểm trong bảng `0x13D` trước khi dùng (`0x458DA3`): không có trong bảng thì đặt **-1**.

## 2. Lỗi

| # | Mức | Lỗi | Bằng chứng |
|---|---|---|---|
| L1 | Chặn hẳn | 4 địa chỉ ghi cứng đã lệch nên cả tab tự tắt (`SIG_SAI:0AD940`) | Test CORE R3; RestoreShopFitting `0x4AD940`->`0x4ADBD0`, SetRace `0x472F30`->`0x472FA0`, SetEquip `0x470270`->`0x4702E0`, SetEquipVisual `0x470510`->`0x470580` |
| L2 | Cao | Nhân vật không mặc thời trang thì bấm Đóng không trả lại được: visual cũ là -1, Core từ chối số âm (`BADARG`) | `0x458DA3` đặt -1; `PreviewOutfitSelfSafe` |
| L3 | Vừa | Đang thử mà đổi đồ thật (hoặc đổi nhân vật) rồi bấm Đóng thì Auto ghi đè bộ cũ lên bộ mới (chỉ hình ở máy mình) | Lua chỉ nhớ 1 số `_fitSelfOld` |
| L4 | Vừa | Đóng khung bằng nút Đóng/X của game thì nhân vật ngoài và cài đặt Ẩn thời trang không được trả lại | Chỉ nút Đóng trên Auto gọi `ClosePreviewOutfit` |
| L5 | Vừa | Bộ không có dữ liệu 3D (Bích Mặc, visual 999) vẫn báo OK, hiện bộ đang mặc | `UpdateEquip` `0x43C99C` rơi về `+0xA4[16]`; ThoiTrang_KL3D.xlsx ghi "Không có dữ liệu 3D" |
| L6 | Vừa | "Theo NV" sau khi xem Nam/Nữ vẫn giữ giới tính vừa xem | raceId -1 bỏ qua SetRace |
| L7 | Vừa | Chụp quá sớm: 350 ms, model chưa nạp nên ảnh trống | `10131145_Vis472_Nam.png`, `10124002_Vis252_Nam.png` khung trống |
| L8 | Vừa | Chụp khi game thu nhỏ hoặc bị che vẫn ghi ảnh rác và báo "Đã chụp" | Bỏ qua kết quả `captureWindowTo`; có ảnh 40 KB |
| L9 | Nhẹ | Không có khung `Shop_Fitting` vẫn báo OK, người dùng không thấy gì | `env=0` / `fo=0` chỉ vào log |
| L10 | Nhẹ | SetEquip ghi mã vật phẩm vào avatar là thừa, client không làm | `0x439670` |

Ảnh cũ trong `bin/fashion_3d` chụp 17/12 trước bản 46e nên đều là bộ đang mặc, phải chụp lại. Không xoá thay Sandy.

## 3. Sửa Core (`src/KL3DAuto.Core/dllmain.cpp`)

Xoá 4 hằng `RVA_FIT_*`, `FitLooksLikeFuncStart`, `FitAppendSig`, `fn_restore_fitting`, `fn_set_equip`. Khai báo trước `KeyScanExecPattern` (định nghĩa ở dưới). Thay `FitCheck` bằng `FitInit(DWORD base)`, chạy 1 lần, kết quả `g_fitChk` 1/-1, lý do vào `g_fitWhy`, tất cả lý do bắt đầu bằng `SIG_SAI:`.

1. **F1, đúng 1 vị trí** (hàm RestoreShopFitting, 73 byte, `??` = bất kỳ):
   `A1 ?? ?? ?? ?? 8B 48 3C 85 C9 74 3C E8 ?? ?? ?? ?? 8B 0D ?? ?? ?? ?? 85 C9 74 2D 8B 01 68 ?? ?? ?? ?? FF 50 58 85 C0 74 1F 8B 0D ?? ?? ?? ?? 85 C9 74 15 8B 01 6A 00 6A 00 6A 00 68 ?? ?? ?? ?? 68 ?? ?? ?? ?? FF 50 40 C3`
   Con trỏ sau `68` ở +0x3B là chuỗi `EquipChange_Player`, ở +0x40 là `Shop_Fitting_FakeObject` (kiểm con trỏ nằm trong ảnh exe trước khi so).
2. `sync` = đích của `E8` ở F1+0x0C. Phải nằm trong section thực thi và khớp toàn bộ mẫu 260 byte F2:
   `55 8B EC 51 8B C1 53 89 45 FC 8B 98 54 06 00 00 85 DB 0F 84 E7 00 00 00 57 8B B8 1C 01 00 00 85 FF 0F 84 D7 00 00 00 8B 9B 1C 01 00 00 85 DB 0F 84 C9 00 00 00 8B 47 08 8B 00 83 F8 FF 0F 84 BB 00 00 00 56 50 8B CB E8 ?? ?? ?? ?? 8B 47 08 8B CB FF 70 6C E8 ?? ?? ?? ?? 8B CF E8 ?? ?? ?? ?? 50 8B CB E8 ?? ?? ?? ?? 8B CF E8 ?? ?? ?? ?? 50 8B CB E8 ?? ?? ?? ?? 8B CF E8 ?? ?? ?? ?? 50 8B CB E8 ?? ?? ?? ?? 8B 47 08 8B CB FF 70 74 E8 ?? ?? ?? ?? 33 F6 56 8B CF E8 ?? ?? ?? ?? 50 56 8B CB E8 ?? ?? ?? ?? 56 8B CF E8 ?? ?? ?? ?? 50 56 8B CB E8 ?? ?? ?? ?? 56 8B CF E8 ?? ?? ?? ?? 50 56 8B CB E8 ?? ?? ?? ?? 46 83 FE 1B 7C C7 8B 75 FC 8B 8E 54 06 00 00 51 C7 04 24 00 00 00 00 8B 01 FF 90 A0 00 00 00 8B 8E 54 06 00 00 E8 ?? ?? ?? ?? 8B 8E 54 06 00 00 E8 ?? ?? ?? ?? 5E 5F 5B 8B E5 5D C3`
   Mẫu này cũng xác nhận offset avatar 0x654, charData 0x11C, dữ liệu +8, giới tính ở +0.
3. `SetRace` = đích `E8` ở sync+0x47. `SetEquipVisual` = đích `E8` ở sync+0xC3. Mỗi hàm bắt đầu `55 8B EC`, nằm trong section thực thi, và có mẫu thân hàm trong 0x100 byte đầu:
   - SetRace: `8B F1 8B 4E 08 8B 45 08 8B 11 89 55 ?? 3B D0 74 ?? 89 01 8B 4E 04 8B 01 8B 80 CC 00 00 00 FF D0`
   - SetEquipVisual: `8B 47 08 8B 4D 0C 39 8C B0 7C 01 00 00 0F 84 ?? ?? ?? ?? 89 8C B0 7C 01 00 00 8B 4F 04 56 8B 01 FF 90 C4 01 00 00`
4. `DressExists` (cdecl, 1 tham số, trả 0/1): mẫu `55 8B EC 83 7D 08 00 7F 04 33 C0 5D C3 8B 0D ?? ?? ?? ?? 85 C9 75 36 8B 0D ?? ?? ?? ?? 68 3D 01 00 00 8B 01 FF 50 40`, từ 1 vị trí trở lên, lấy vị trí đầu (client có 4 bản giống nhau), và ở +0x4D là `8B 01 FF 75 08 FF 10 F7 D8 1B C0 F7 D8 5D C3`.

Hàm cho Lua:
- `KL3D_PreviewOutfit(itemId, raceId, visId)`: giữ chữ ký. `visId <= 0` hoặc `DressExists` = 0 thì trả `VIS_KHONG_CO:<visId>`, không đổi gì. Giới tính: 0/1 dùng luôn; -1 lấy giới tính nhân vật thật (`*(int*)raw` của MySelf, chỉ nhận 0/1). Gọi `SetRace` rồi `SetEquipVisual(16, visId)`. Không gọi SetEquip, không gọi RestoreShopFitting. Avatar rỗng: `NO_EQUIPCHANGE`.
- `KL3D_PreviewOutfitSelf(visId)`: kiểm `DressExists` như trên. Core tự nhớ (con trỏ MySelf, visual đang thử, visual cũ). Nếu chưa nhớ, hoặc MySelf đổi, hoặc visual hiện tại khác visual đang thử thì visual hiện tại là visual cũ mới. Trả `OK:<visual cũ>`.
- `KL3D_PreviewOutfitSelfRestore()` mới: chưa nhớ gì trả `KHONG_CO`; MySelf đổi hoặc visual hiện tại khác visual đang thử thì xoá nhớ, trả `DA_DOI`, không ghi; còn lại đặt lại visual cũ (**kể cả -1**), xoá nhớ, trả `OK:<visual cũ>`.
- `KL3D_PreviewOutfitSig()`: trả `OK:race=%06X vis=%06X co=%06X` (RVA) hoặc lý do.
- Mọi hàm bọc SEH như cũ.

## 4. Sửa Lua (`lua/kl3d_ui_helpers.lua`)

- `PreviewOutfit`: giữ thứ tự Core lần 1, gắn FakeObject 1 lần, Core lần 2. Core lần 1 khác `OK` thì trả luôn lỗi, không đụng `Display_Dress` hay nhân vật ngoài. Phần nhân vật ngoài: thành công thì `KL3DUI._fitSelfOn = true` (bỏ `_fitSelfOld`).
  Không có `env.this` hoặc không có `Shop_Fitting_FakeObject`: vẫn mặc thử nhân vật ngoài, nhưng trả `NO_KHUNG`.
- `ClosePreviewOutfit`: nếu `_fitSelfOn` thì gọi `KL3D_PreviewOutfitSelfRestore` (có thì gọi). Phần còn lại giữ nguyên.
- Mới `KL3DUI.FitWatch()`: đang thử (`_fitBound`) mà `env.this` không còn hiện thì gọi `ClosePreviewOutfit`, trả `DA_DONG`; không đang thử trả `NGHI`; còn lại `DANG_THU`. Lỗi khi đọc IsVisible thì coi là còn hiện.
- Khung mở lần đầu: `_fitShownAt` không cần; `FitWatch` chỉ xét đóng sau khi đã từng thấy khung hiện (`_fitSeen`).
- Đúng Lua 5.0.1 (CLAUDE.md mục 4). Cập nhật chú thích, `KL3DUI.Version` thêm `FIT06`.

## 5. Sửa GUI (`src/KL3DAuto.Gui/MainForm.cs`, `BuildTabThoiTrang`)

- Một hàm dịch lỗi dùng chung cho 3 nút: `SIG_SAI`, `VIS_KHONG_CO` ("bộ này không có dữ liệu 3D trong game"), `NO_KHUNG`, `NO_MYSELF`, `CORE_CU`, còn lại ghi nguyên mã.
- Timer 1 s chỉ chạy sau khi thử thành công, gọi `KL3DUI.FitWatch()` trên đúng acc đã thử; `DA_DONG`/`NGHI`/rỗng 5 lần liền thì dừng. Không chạy khi đang chụp. Nút Đóng của Auto áp dụng cho acc đã thử, không có thì acc đang chọn.
- Chụp 1 bộ và chụp tất cả dùng chung 1 luồng nền và 1 hàm. Mỗi giới tính chờ 1200 ms sau khi thử (ảnh đầu tiên 2500 ms). Nút kia bị khoá khi đang chụp.
- `captureWindowTo` trả false khi cửa sổ thu nhỏ (`IsIconic`), không hiện, toạ độ dưới -10000, hoặc sau 250 ms cửa sổ game không phải `GetForegroundWindow()`. False thì dừng chụp, ghi rõ lý do, không ghi file.
- Chụp tất cả: gặp `VIS_KHONG_CO` thì bỏ qua và đếm; cuối cùng ghi "đã chụp X bộ, bỏ qua Y bộ không có 3D". Lỗi khác thì dừng.
- Không thêm ô mới, không đổi thứ tự ô.

## 6. Test

- `tests/core/core_sig_test.cpp`: thay nhánh DA_BIET R3 bằng `Check("CORE-SIG-18 thoi trang", FitInit(...), ...)`; `run_tests.py` tăng số phép thử CORE lên 18.
- Mới `tests/lua/unit/t_thoi_trang.lua`, đăng ký trong `run_tests.py`: Core giả ghi lại lệnh gọi. Các ca: thử thành công gọi Core 2 lần và gắn khung 1 lần; `SIG_SAI` và `VIS_KHONG_CO` không đổi Display_Dress, không gọi Self; không có khung trả `NO_KHUNG`; Đóng gọi Restore đúng 1 lần và trả Display_Dress; FitWatch 4 trạng thái; Core cũ trả `CORE_CU`.
- `tests/static/giu_lai.txt`: sửa lý do dòng `KL3D_PreviewOutfitSig`.
- `Run_Test.bat` phải đạt hết, không còn R3 trong danh sách lỗi đã biết.

## 7. Phạm vi

Chỉ sửa 3 file nguồn trên, `tests/`, và thêm mục FIT-06 cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`. Không build vào `bin/`, không commit. Không rõ chỗ nào thì dừng và hỏi.
Bộ thời trang mới của client: xem mục 9.

## 8. Review lần 1 (Claude, 28/12/2026)

Core đạt, không sửa gì thêm. Cần sửa:
- **R1 (Lua, `PreviewOutfit`)**: đang `Show()` khung trước khi gọi Core lần 1, nên `SIG_SAI` / `VIS_KHONG_CO` để lại khung trống. Gọi Core lần 1 trước; `OK` rồi mới đọc IsVisible, `Show()`, gắn FakeObject. Thêm phép thử: hai lỗi này không gọi `Show`.
- **R2 (GUI)**: chụp xong không bật lại `fitWatchTimer`, đóng khung bằng X thì không trả lại đồ. Trong khối kết thúc của luồng chụp, sau `fitCapturing = false`, nếu `fitAcc != null` thì `fitWatchTimer.Start()`.
- **R3 (GUI)**: đang chụp mà bấm "Mặc thử 3D" hoặc nhấp đúp danh sách sẽ chen vào ảnh. `doPreview` thoát sớm khi `fitCapturing`, ghi log "Đang chụp, bấm Dừng chụp trước."
- **R4 (GUI)**: bấm Đóng khi đang chụp phải đặt `batchCancel = true` và để luồng chụp tự đóng khung khi kết thúc (cờ `closeAfterCapture`), không gọi Close xen giữa.
- **R5 (GUI)**: đang thử ở nhân vật A rồi thử hoặc chụp ở nhân vật B thì A bị bỏ quên. Trước khi đổi `fitAcc` sang acc khác, gọi `ClosePreviewOutfit` cho acc cũ.

## 9. Rà lần 2 và danh sách bộ (Claude, 28/12/2026)

Đọc `Config.axp` (28/12/2026 04:56) bằng hàm giải mã của chính `Main.dll` client đang cài (cách của `tools/ExtractKLR1.cpp`, 2 địa chỉ mới của bản này: `0x12CC70`, `0x12B580`; file trong `tools/` chưa sửa).

- `EquipBase.txt`: 2000 vật phẩm thời trang (ô 16), mã trùng hết với bản trích cũ. **Không có bộ mới được phát hành.** Tên, visual, icon của 366 dòng cũ đều đúng.
- `EquipDress.txt` (bảng `0x13D`, game chỉ vẽ visual có ở đây, `0x43B9F9`): 258 visual, đều có file mesh Nam và Nữ trong client.
- **L11 (vừa)**: 97/366 dòng không có trong bảng này nên không mặc thử được. Bản cũ ghi chỉ có Bích Mặc là sai. Dòng đầu danh sách (được chọn sẵn) lại chính là Bích Mặc.
- 9 visual có 3D nhưng chưa vật phẩm nào dùng. Thêm 6: 522, 523 (áo dài Việt Nam), 552, 564, 565, 566. Không thêm 524 đến 526: là áo, găng, giày Trùng Lâu rời, không phải thời trang trọn bộ. Tên 6 bộ do Claude đặt theo tên mesh, chưa phải tên chính thức. Chưa kiểm được vật liệu (màu) của chúng, phải xem trong game.
- Đổi giới tính với cùng một visual (chụp Nữ rồi Nam): `SetRace` gọi `0x43C330` dựng lại model, không cần gọi lại visual. Không phải lỗi.

`bin/fashion_list.txt` mới, 372 dòng: 269 bộ có 3D, 6 bộ chưa mở (mã = visual), 97 bộ không có 3D (cột 5 = `K3D`).

Việc cho agy:
- `BuildTabThoiTrang`: dòng có cột 5 là `K3D` thì hiển thị thêm ` [không có 3D]` ở cuối. Bấm "Mặc thử 3D" hay "Chụp" vẫn gọi Core như cũ (Core quyết định). `lblCount` lúc không tìm kiếm giữ nguyên dạng "N bộ". Không đổi gì khác.
- Mới `tests/static/thoi_trang.py`, đăng ký trong `run_tests.py` tên `STATIC danh sach thoi trang` theo kiểu các file static khác: file đọc được UTF-8, mỗi dòng 4 hoặc 5 cột, cột 1 và cột 3 là số dương, tên không rỗng, mã cột 1 không trùng, cột 5 chỉ là `K3D`, dòng đầu không phải `K3D`, đủ 6 visual 522, 523, 552, 564, 565, 566.
- Thêm 1 dòng vào cuối mục FIT-06 của `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
