# Phân tích đào khoáng (khai khoáng / hái dược): so sánh các Auto và đề xuất cho KiemLongAuto

Ngày 04/12/2026. Mục đích: chọn cách làm trước khi viết mã. **Chưa sửa mã.** Sandy cần duyệt mục 6 trước.

"Tiêm thẳng vào" ở đây là: Auto gọi **hàm của chính game** (đã nằm trong KL3DClient.exe) trên luồng game, thông qua Core.dll đã được nạp vào game. Không tự dựng gói tin, không bấm chuột giả, không đụng chống auto.

Nguồn đã đọc (chỉ đọc hành vi, không chép mã):
- GAutoFree: `E:\PHCT\GAUTOFREE\Release\GAuto_Auto_None.exe`, dịch ngược bằng dnSpy. Các hàm `KhaiKhoangHaiDuoc`, `DiTimBauVat`, `CallThocBocFunc`, `CallThocBocPacket`, `CheckPickStuck`, `ResetBocPre`, và phần bắt chữ hệ thống trong `SmartClass`.
- GAuto Full (`GAuto_Auto_Full`): mã và chuỗi bị làm rối. Chỉ đọc được bảng `TLBB.db`: `KhoangDuoc (MapID, PosX, PosY)` và `ATAB`.
- iAuto / LAuto (`E:\TLBB\Lauto\LAuto\src\iAuto`, cùng mã với `E:\TLBB\iAuto.x64`): `Class106.method_284` (khai khoáng, hái dược, khai thác dùng chung), `method_293`, `method_366`, `method_423`, `Class504.Boolean_9`, `Class531.smethod_14/15`.
- KLAuto: `docs/specs/T6-life-farming-mining.md`, `T6.F*`, `T6.H-harvest.md`, `docs/game-notes/life-skills.md`, `LATER.md` (Q24).
- KiemLongAuto hiện tại: `src/KL3DAuto.Core/dllmain.cpp` (`KL3D_ListTrippers`, `KL3D_TripperActive`, `KL3D_ActionState`), `lua/modules/mod_ky_nang_song.lua` (`StepGather`, `StepKhoangDuoc`), `THAY_DOI_VA_SUA_LOI.md` mục 9, 10, 14.

---

## 1. GAutoFree

| Hạng mục | Cách làm |
|---|---|
| Tìm bọc | `tinydll.dll` tiêm vào client TLBB, đọc **danh sách bọc trong bộ nhớ** (ID, x, y, loại) và đẩy sang Auto. Auto không quét màn hình. |
| Chọn bọc | Duyệt toàn bộ danh sách, lấy **bọc gần nhất trong 50 ô**. Khoáng là loại 1–15, dược là loại 101–126. Có lọc dược: Quế Tâm 118, Đương Qui 117, Hương Phụ 119, Thương Thuật 112. Bỏ qua bọc nằm trong "danh sách đã lấy" (vòng 10 ô nhớ; trùng ID và lệch ≤ 0,5 ô). Riêng khai khoáng **không** né bọc có người khác đứng gần. Kiểu nhặt khác (hoa, tuyết) thì bỏ bọc có người chơi trong 2 ô. |
| Di chuyển | Xa hơn 6 ô thì chạy tới: 1 lần "chạy nhanh" (`CallMoveFlashPos`), sau đó tìm đường trong map (`CallInMapMove`). Từ 3–6 ô thì nhích lại gần. **Lên ngựa khi đi tuần** (`CallLenNgua`), **xuống ngựa trước khi thu** (`CallXuongNgua`). |
| Thu | `PostMessage(WM_THOCBOC, bocID)`: tinydll gọi **hàm thu thập của game**. Có thêm bản gửi gói (`WM_THOCBOCPACKET`). Trước khi chạm, chờ nhân vật hết bận (tối đa 2 giây). Sau khi chạm thì nghỉ 1 giây. |
| Biết đã xong | Trạng thái hành động = 8 nghĩa là đang thu. Hết 8 thì **Nhặt hết**. Bọc biến khỏi danh sách cũng coi là xong. Mỗi bọc chờ tối đa 9 giây (loại 799 là 12 giây). |
| Nhặt đồ | `CallPickAllItems` khi bảng "Vật phẩm" mở (`BocShow == 1`), ngay sau khi thu xong, và khi quá giờ. |
| Lỗi, quá giờ | Mỗi bọc có hạn 15 giây (`EventStamp`). Quá hạn thì cho bọc vào danh sách đã lấy rồi Nhặt hết. Kẹt chỗ (`CheckPickStuck`) thì bước ngẫu nhiên ±2 ô trong tối đa 1,2 giây. |
| Không đủ cấp | Bắt dòng chữ hệ thống "cần Hái / cần Khai…/ cần kỹ năng" (mã `KDCD`), cho bọc vào danh sách đã lấy rồi bỏ qua. Dòng "độ thành thạo" thì đếm và ghi log. |
| Tuần tra | Đi qua các điểm `KhoangDuoc` của map (bảng TLBB.db), bắt đầu từ một điểm ngẫu nhiên (Thái Hồ, map 4: điểm 8). Tới điểm (≤ 5–6 ô) thì đánh dấu xong. Hết vòng thì lập lại và chọn điểm đầu ngẫu nhiên. Sai map thì về map đó; đang ở Địa phủ thì ra trước. |
| Túi đầy, tinh lực | Trong hàm khai khoáng không kiểm. Túi đầy do luồng chung xử lý (về thành, bán). |
| Nhiều tài khoản | Mỗi tài khoản chạy một luồng riêng với danh sách bọc riêng. Hai nhân vật cùng map có thể tranh cùng một bọc. |

**Điểm mạnh:** đủ cả chu trình (tìm, chạy, xuống ngựa, chạm, chờ, nhặt, quá giờ, không đủ cấp, tuần tra). Đây là cách gần nhất với yêu cầu, và KiemLongAuto đã viết lại theo nó.
**Không dùng lại được:** tinydll và các địa chỉ viết cho TLBB 2D, không phải KL3D. Bản gửi gói thì không dùng (trái nguyên tắc).

## 2. GAuto (bản Full)

- Mã và chuỗi bị làm rối, không đọc được thuật toán.
- Dữ liệu dùng được: bảng `KhoangDuoc` (điểm tuần tra theo map) và `ATAB`. Các bảng này đã được xuất sang `lua/gauto_specs_data.lua`.
- Theo tên lớp và tên lệnh còn đọc được, GAuto là bản "đầy đủ" của cùng bộ công cụ GAutoFree, nên cách thu gần như chắc chắn giống GAutoFree.

## 3. iAuto / LAuto

| Hạng mục | Cách làm |
|---|---|
| Tìm bọc | Đọc **danh sách vật thể trong bộ nhớ** qua DLL riêng. Bọc hợp lệ khi đúng lớp tài nguyên (so vtable) và **tên** (bỏ dấu) khớp danh sách mỏ (`smethod_14`: mỏ đồng 1, sắt 2, bạc 3, hàn thiết 4, vàng 5, huyền thiết 6…, kèm bậc) hoặc danh sách dược (`smethod_15`). Không có điểm mỏ cố định. |
| Chọn bọc | Loại bọc trong danh sách đen `list_32`, ưu tiên bọc **chưa thử** (`List_9`), rồi chọn bọc **gần nhất**. |
| Di chuyển | Chạy tới bọc bằng hàm đi của game (đường dẫn trong map, tới ≤ 3 ô). **Xuống ngựa bằng Lua**: tìm buff có tên "Ride" rồi `Player:DispelBuffByIndex(i)`. |
| Thu | `PostMessage(id, 106)` = "bấm vào vật thể": DLL gọi hàm click vật thể của game. Rương đặc biệt dùng chiêu thu thập (3). |
| Biết đã xong | Đọc trạng thái hành động của nhân vật (8 = đang thu, khi đó không làm gì). Quá 5 giây thì đặt lại trạng thái. |
| Nhặt đồ | Dùng luồng nhặt đồ chung. |
| Hết bọc | Đi theo đường tuần tra của map (`method_423`, dữ liệu đường theo map ID). |
| Cấp, tinh lực | **Không** kiểm cấp kỹ năng so với bậc mỏ, không kiểm tinh lực hay hoạt lực. Túi đầy dùng chung luồng "Bán rác / Cất đồ". |
| Nhiều tài khoản | Mỗi nhân vật là một `Class106` riêng. Có cơ chế chờ tất cả nhân vật tới nơi (`method_106`). |

**Điểm mạnh:** lọc bọc theo **tên** (không phụ thuộc mã loại), có danh sách đen, ưu tiên bọc chưa thử, xuống ngựa bằng Lua.
**Điểm yếu:** không kiểm cấp và tinh lực, phụ thuộc DLL click riêng. Lệnh 106 cũng chỉ là lớp vỏ quanh hàm click của game.

## 4. KLAuto (tài liệu)

- Chỉ có kế hoạch. Mục T6 ghi rõ: tìm mỏ thì đọc vật thể, còn **"bấm vào mỏ: chưa có cách an toàn"**. Câu hỏi Q24 đã được Sandy chốt: "thử Lua trước, rồi hàm game".
- Trong 1.250 hàm Lua của KL3D **không có** hàm thu thập. Vì vậy đường "hàm game" là đường duy nhất. KiemLongAuto đã làm đường này (mục 5).
- Có dữ liệu thật: kỹ năng sống "Trồng trọt" 1289/10. Nhân vật NisHaro lúc đó **chưa học** Khai khoáng.

## 5. KiemLongAuto hiện có (đã tiêm, đã chạy thật với bọc nông sản)

| Hạng mục | Hiện trạng |
|---|---|
| Tìm bọc | `KL3D_ListTrippers()` trong Core.dll đọc `CObjectManager` (0x66F7C0), lớp `CTripperObject_Resource` (dò vtable qua RTTI). Mỗi bọc trả về `id, R/I, x, y, mã kỹ năng sống, d1..d8` (d là các ô của bản ghi GrowPoint). Chỉ đọc, chạy trên luồng game, nằm trong `__try`. |
| Chọn bọc | `StepGather`: bọc gần nhất trong `C.GatherRadius` (50 ô), bỏ bọc đã lấy (nhớ 10 phút). Khoáng: mã kỹ năng = `C.AbilMine` (7), hoặc loại 1–15. Dược: mã 8, hoặc loại 101–126, có lọc dược theo `d[C.TypeField]`. |
| Di chuyển | `GAutoAdapter.MoveTo` (hàm tự chạy của game) tới ≤ 3 ô. **Chưa xuống ngựa.** |
| Thu | `KL3D_TripperActive(id)` gọi **vtable[25] `Tripper_Active` của game**, đúng hàm game chạy khi người chơi bấm bọc. Hàm này tự kiểm kỹ năng sống, tự bỏ qua khi đang thu, và tự dựng gói `CGUseAbility`. Core kiểm byte của hàm trước khi gọi; sai thì tự tắt. |
| Biết đã xong | `KL3D_ActionState()` = 8 là đang thu. Hết 8 thì Nhặt hết. Sau 4 giây chưa thấy 8 thì chạm lại, tối đa 3 lần. Một bọc tối đa 12 giây. |
| Nhặt đồ | `PlayerPackage:PickAllItem()` mỗi 0,9 giây tới khi bảng "Vật phẩm" đóng, tối đa 5 giây. Bảng vẫn mở thì báo "LOI" (túi đầy?). |
| Tuần tra | Điểm `KhoangDuoc` của GAuto theo map, điểm đầu ngẫu nhiên (Thái Hồ điểm 8), dừng 8 giây mỗi điểm. Có chế độ "Đứng im" ở điểm gần nhất. |
| Đã kiểm trên game | **Có, nhưng mới với bọc nông sản** (04/12). Chạm 4 cây, thanh thu chạy (trạng thái 8), Nhặt hết đủ 4 bọc. Tức là toàn bộ đường tiêm (đọc danh sách, `Tripper_Active`, trạng thái 8, Nhặt hết) đã chạy đúng trên KL3DClient.exe 1.0.0.3. |
| Chưa kiểm | Bọc **khoáng / dược** có đúng mã kỹ năng 7/8 không; ô d nào là mã loại; điểm tuần tra GAuto (map TLBB) có khớp map KL3D không; thu khi đang cưỡi ngựa; câu báo không đủ cấp; tinh lực. |

---

## 6. Đề xuất

### Chọn: giữ đường tiêm hiện có của KiemLongAuto (hàm game `Tripper_Active`), theo **thuật toán GAutoFree**, lấy thêm 3 ý từ iAuto

**Lý do**
1. **An toàn và đúng nguyên tắc.** Gọi đúng hàm game dùng khi người chơi bấm bọc, trên luồng game. Game tự kiểm điều kiện và tự gửi gói. Không tự dựng gói (bỏ đường `WM_THOCBOCPACKET` của GAutoFree), không bấm chuột giả, không đụng chống auto.
2. **Đã chạy thật trên KL3D.** Cùng hàm, cùng trạng thái 8, cùng Nhặt hết, đã thu được nông sản hôm nay. GAutoFree và iAuto đều cần DLL riêng viết cho TLBB 2D, không chạy trên KL3D.
3. **Chịu được bản cập nhật game.** Core dò vtable bằng RTTI (tên lớp), kiểm byte hàm trước khi gọi, sai thì tự tắt và báo `TAT:`. Sau khi game cập nhật, Auto không gọi bừa mà chỉ ngừng thu.
4. **GAutoFree là thuật toán đầy đủ nhất**: chạy, xuống ngựa, chạm, chờ, nhặt, quá giờ, không đủ cấp, tuần tra ngẫu nhiên. Khung `StepGather` / `StepKhoangDuoc` đã viết theo nó, chỉ thiếu vài phần (bên dưới).
5. **iAuto bù 3 chỗ GAutoFree thiếu hoặc không hợp KL3D:**
   - lọc bọc theo **tên** khi mã loại chưa chắc;
   - **danh sách đen** và ưu tiên bọc chưa thử;
   - **xuống ngựa bằng Lua** (gỡ buff "Ride"). Cách này cần thử, vì KL3D chưa có hàm xuống ngựa đã kiểm.

### Dùng lại và làm mới

| Dùng lại (đã có) | Làm mới / sửa |
|---|---|
| `KL3D_ListTrippers`, `KL3D_TripperActive`, `KL3D_ActionState` (Core) | Không cần build Core lại, **trừ khi** cần đọc tên bọc (xem đề xuất 1 dưới) |
| `StepGather`: chạy, chạm, chờ 8, Nhặt hết, nhớ bọc 10 phút | Danh sách đen theo lỗi (không thu được 3 lần thì bỏ 30 phút); ưu tiên bọc chưa thử |
| `StepKhoangDuoc`: tuần tra, Đứng im, điểm GAuto | **Ghi điểm mỏ thật** khi thấy bọc khoáng (tự học điểm), dùng khi map KL3D khác điểm GAuto |
| Nút "Dò bọc quanh đây" | Đo mã kỹ năng và ô loại của bọc khoáng/dược thật, chỉnh `C.AbilMine` / `C.TypeField` |
| `PickAll`, `LootOpen` | Túi đầy: Nhặt hết lỗi 2 lần liền thì dừng và báo (hoặc về bán: chờ Sandy chọn) |
| `ReadEnergy` (đọc ENERGY) | Đọc **tinh lực (VIGOR)**: khai khoáng ở TLBB tốn tinh lực, hết thì dừng và báo |
| — | **Xuống ngựa** trước khi chạm (thử Lua gỡ buff "Ride"; không được thì báo người chơi xuống ngựa) |
| — | **Không đủ cấp**: bắt câu hệ thống như GAutoFree (`KDCD`); không bắt được thì dùng dấu hiệu "chạm OK nhưng không lên trạng thái 8 trong 4 giây × 3 lần" → bỏ loại bọc đó |
| — | Nhiều tài khoản: mỗi tài khoản giữ danh sách đã lấy riêng; tránh 2 tài khoản cùng nhắm một bọc (chia theo khoảng cách) |

Đề xuất 1 (tuỳ chọn, cần build Core): thêm tên bọc vào `KL3D_ListTrippers` để lọc theo tên như iAuto. Chỉ cần làm nếu mã kỹ năng / mã loại không đủ để phân biệt các loại mỏ.

### Rủi ro
- Điểm tuần tra GAuto viết cho map TLBB. Nếu KL3D đánh số map hoặc tọa độ khác thì Auto đi tuần sai chỗ. Khi đó phải dùng "tự học điểm" hoặc "Đứng im".
- Cưỡi ngựa: game có thể từ chối thu khi đang cưỡi. Gỡ buff bằng Lua cần thử trên game trước.
- Bản cập nhật game làm đổi vtable hoặc byte hàm: Core tự tắt (an toàn), nhưng phải build lại Core theo bản mới.
- Ruộng và mỏ dùng chung: người khác lấy mất bọc. Đã xử lý (bọc biến mất thì coi là xong và chọn bọc khác).
- Túi đầy: Nhặt hết không vào túi, bọc vẫn bị tính là đã thu.

### Cần đo trên game (khi Sandy đứng ở bãi khoáng, nhân vật đã học Khai khoáng)
1. Bấm "Dò bọc quanh đây" cạnh 2–3 mỏ và 2–3 cây dược: xem mã kỹ năng (7/8?) và ô d nào là loại (1–15 / 101–126).
2. Chạm 1 mỏ bằng Auto: có lên trạng thái 8 không, mất bao lâu, có bảng "Vật phẩm" không.
3. Chạm 1 mỏ quá cấp: game báo câu gì.
4. Chạm khi đang cưỡi ngựa: game có cho thu không.
5. Tinh lực (VIGOR) trước và sau mỗi lần thu.
6. Map ID và vài tọa độ bãi mỏ, so với điểm GAuto.
7. Bao lâu thì mỏ mọc lại (để chỉnh thời gian nhớ bọc 10 phút).

---

## 7. Đã làm (04/12, sau khi Sandy duyệt 13:43)

Sandy trả lời: acc nào đã học thì đào; túi đầy thì dừng và báo; được gỡ buff để xuống ngựa; có thể nhiều acc cùng bãi; hết tinh lực thì chờ hồi rồi chạy tiếp; đồng ý hướng đề xuất.

Đã làm trong `lua/modules/mod_ky_nang_song.lua` (chỉ Lua, chưa cần build Core): kiểm đã học kỹ năng, xuống ngựa, túi đầy, chờ tinh lực, danh sách đen + ưu tiên bọc chưa thử, giữ bọc giữa các acc qua tệp chung trong %TEMP%, tự học điểm mỏ. Chi tiết: `THAY_DOI_VA_SUA_LOI.md` mục 17.

Chưa làm: lọc theo **tên** bọc như iAuto (cần thêm tên vào `KL3D_ListTrippers`, phải tắt game để build Core). Chỉ làm nếu đo trên game thấy mã kỹ năng / mã loại không đủ để phân biệt mỏ.
