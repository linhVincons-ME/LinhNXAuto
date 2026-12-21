# FIX-21b: Làm lại Chế Dược thành module có list giống Trồng trọt

KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file. Không commit. Báo cáo: `.ai/briefs/FIX21b_bao_cao.md` (mục "CÂU HỎI CHO CLAUDE" nếu có gì không chắc). Changelog: mục "FIX-21b (21/12)" cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
Đặc tả: `SUA_LOI/2026-12-21_SPEC_FIX21_SUA_THEO_REVIEW_VA_CHE_DUOC.md` mục 1-2. FIX-21a đã thêm `KL3DUI.ListPlatforms` vào cuối `kl3d_ui_helpers.lua`.

Sandy: "tôi cần list chế giống như là trồng trọt, chọn vật phẩm và bấm chế là tới đúng vị trí được phép chế (nếu cần đúng vị trí)".

## Lỗi bản hiện tại (review A1, A2)
- `KL3DAuto.Step` chỉ được C# gọi khi `cfg.AnyModuleOn` (`MainForm.cs` khoảng dòng 4026 và 5266). Chế Dược không có ô module nên không bao giờ chạy. Trong `kl3d_auto_main.lua` nó lại đứng ở nhánh `elseif` cuối.
- Chờ cố định 2,5 s trong khi một lần chế mất 3000 ms. `DoneCount` đếm theo lần gọi, không theo lần thành công. Hết hoạt lực thì gọi lại mãi.
- `CRAFT_AB` trong `mod_che_duoc.lua` ghi sai tên nghề. Tên đúng có trong file dữ liệu.

## Dữ liệu
`lua/data/che_duoc_recipes.txt` (UTF-8, Claude đã tạo, không sửa file này). Mỗi dòng: `id|nghe|ten_nghe|cap|hoat_luc|tinh_luc|thoi_gian_ms|can_lo|ten`. Dòng bắt đầu bằng `#` là chú thích. `can_lo=1` chỉ có ở nghề 2 (Chế Dược, cần lò luyện đan, khoảng cách hợp lệ 5).

## C# (`MainForm.cs`, `AccountContext.cs` nếu cần)
1. Đọc file dữ liệu một lần, từ thư mục Lua đang dùng (`ResolveLuaDir` hoặc hàm tương đương) + `data\che_duoc_recipes.txt`. Không có file thì combo rỗng và log 1 dòng.
2. Thêm ô **"Chế Dược"** vào CUỐI hàng ô Kỹ năng sống (`p1.Controls.AddRange(...)`, chỗ có `_cboxTrongTrot`). Thêm nhóm **"Chế Dược"** vào panel mở rộng Kỹ năng sống (chỗ `grpTT`), đặt dưới grpTT; nới chiều cao panel và dời nút "Đóng cài đặt K.N.Sống" xuống. Control trong nhóm thêm theo thứ tự: combo Nghề, combo Vật phẩm, Số lượng (0 = tới hết), combo Thành lò + X + Y + nút "Lấy lò", nút "Đọc từ game", nhãn gợi ý. Mọi control mới nằm CUỐI nhóm cha của nó (quy tắc giữ thứ tự .ini cũ).
   - Combo Vật phẩm hiện `Tên (Cấp N, HL x)`, xếp theo cấp, lọc theo nghề đang chọn. Giá trị lưu vào cấu hình là **id công thức** (giống CropItem của Trồng trọt: hiện chữ, lưu giá trị).
   - Nhóm lò chỉ bật khi nghề đang chọn có `can_lo=1`.
   - "Đọc từ game": gọi `ModCheDuoc.ListLearned`, đánh dấu ✓ trước tên các công thức đã học. Không đổi lựa chọn.
   - "Lấy lò": gọi `ModCheDuoc.CaptureLo()`, kết quả `"OK|map|x|y|sig"` hoặc `"POS|map|x|y"` (không thấy lò, lấy vị trí nhân vật). Ghi vào ô Thành/X/Y, lưu `sig` vào cấu hình nhân vật và log.
3. `AccountRuntimeConfig`: thêm `CheDuoc` (bool), `CDPrescr`, `CDCount`, `CDLoMap`, `CDLoX`, `CDLoY`, `CDLoSig`. Đọc và ghi theo nhân vật như Trồng trọt. Thêm `CheDuoc` vào `AnyModuleOn`. Thêm chữ trạng thái ("Chế Dược") ở chỗ đang hiện "K.N.Sống".
4. Đẩy cấu hình xuống Lua theo cách `PushModuleConfig` đang làm với các module khác: `ModCheDuoc.Config.Enabled/PrescrId/MaxCount/LoMap/LoX/LoY/LoSig`. Đổi công thức hoặc số lượng thì reset bộ đếm.
5. Trạng thái trả về `CD_XONG` hoặc `CD_DUNG_*` thì gọi `StopQuestBox(acc, _cboxCheDuoc, "ModCheDuoc", "Chế Dược", st)`, giống các module khác (khoảng dòng 5281-5303).
6. Bỏ menu "Tự Chế Dược / Nghề Môn Phái..." và hàm `ShowCheDuocDialog` (thay bằng panel mới). Giữ menu Cất Thương khố.

## Lua (`lua/modules/mod_che_duoc.lua`, `lua/kl3d_auto_main.lua`)
- Bảng tên nghề lấy đúng theo file dữ liệu (2 Chế Dược, 11 Khai Quang, 12 Thuật Thánh Hỏa, 13 Nấu Tửu, 14 Huyền Băng Thuật, 15 Chế Cổ, 16 Chế Độc, 17 Chế Phù, 18 Luyện Đan, 19 Kỳ Môn Độn Giáp, 52 Ma Lệ Thuật, 56 Cẩm Nang Đường Môn, 58 Phù Lục Phương Tề, 60 Lục Điển Đào Hoa).
- `ModCheDuoc.CaptureLo()`: `KL3DUI.ListPlatforms(px, py, 8)`. Có thì lấy cái gần nhất và trả `"OK|scene|x|y|d0,d1,...,d7"`; không có thì `"POS|scene|px|py"`.
- `ModCheDuoc.Step(nowMs)`, máy trạng thái:
  1. `PrescrId` không có trong danh sách đã học (`ListLearned` cache 60 s) thì `CD_DUNG_CHUA_HOC`.
  2. Công thức cần lò (Lua giữ bảng `id -> can_lo, thoi_gian_ms` do C# đẩy xuống, hoặc C# đẩy sẵn `NeedLo`/`TimeMs` cùng config):
     - Có `LoMap/LoX/LoY`: chưa ở map đó hoặc cách lò > 3 thì `GAutoAdapter.MoveTo(LoX, LoY, LoMap, nowMs, 2)` và trả `CD_DI_LO`; kết quả KET_CUNG thì `CD_DUNG_KET_DUONG`.
     - Chưa lưu lò: thử `KL3DUI.ListPlatforms(px, py, 30)`. Nếu có `LoSig` thì chọn lò có d khớp sig; nếu không lò nào khớp thì lấy lò gần nhất. Đi tới lò đã chọn. Không có lò nào thì `CD_DUNG_CHUA_CO_LO`.
     - So sig: chỉ so các giá trị d trong khoảng `-1..65535`. Giá trị lớn hơn có thể là con trỏ và đổi mỗi lần mở game (xem báo cáo FIX21a mục câu hỏi 2), nên bỏ qua khi so.
     - `CaptureLo` log đủ d0..d7 của lò gần nhất để Claude xác định ID loại lò.
  3. Đã tới: tắt auto-train, xuống ngựa nếu đang cưỡi (dùng hàm đang có trong helpers/adapter), đứng yên.
  4. Trạng thái 8 (`KL3D_ActionState`) thì `CD_DANG_CHE`. Chưa hết `thoi_gian_ms + 800` kể từ lần gọi trước thì `CD_CHO`.
  5. Trước khi gọi chế, đọc `before = GetPrescr_Item_Maximum(id)`. Bằng 0 thì `CD_DUNG_HET_NL`. Gọi chế (giữ thứ tự thử `LifeAbility:Do_Combine(id, 1)` rồi `Compound_Preparation(id)` như bản cũ).
  6. Lần Step sau khi xong (không còn trạng thái 8 và đã quá thời gian): `after < before` thì thành công (`DoneCount+1`, lỗi liên tiếp = 0); không thì lỗi liên tiếp + 1. Ba lỗi liên tiếp thì `CD_DUNG_KHONG_CHE_DUOC` và log gợi ý "thiếu hoạt lực / sai vị trí / đang di chuyển".
  7. `MaxCount > 0` và `DoneCount >= MaxCount` thì `CD_XONG`.
  - Mỗi thay đổi trạng thái log 1 dòng qua `GAutoAdapter.Log` (không spam mỗi nhịp).
- `kl3d_auto_main.lua`: Chế Dược là module bình thường. Đặt nhánh của nó trước các module "nặng" nếu đang bật (nhân vật chỉ chạy 1 module một lúc), hoặc giữ thứ tự nhưng ghi rõ trong báo cáo vì sao.
- Lua 5.0.1: không `#`, `%`, `gmatch/match`, `...`, `s:method()`; không `\` trong chuỗi.

## Phạm vi file
- Sửa: `lua/modules/mod_che_duoc.lua`, `lua/kl3d_auto_main.lua`, `src/KL3DAuto.Gui/MainForm.cs`, `src/KL3DAuto.Gui/AccountContext.cs`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (thêm mục cuối). Nếu đóng gói payload (`Build_Auto.bat` hoặc code tạo `LinhNXAuto.payload.gz`) không mang theo `lua\data\*.txt` thì sửa cho mang theo và ghi trong báo cáo.
- Tạo: `.ai/briefs/FIX21b_bao_cao.md`.
- Không sửa `lua/data/che_duoc_recipes.txt` và các file khác.
