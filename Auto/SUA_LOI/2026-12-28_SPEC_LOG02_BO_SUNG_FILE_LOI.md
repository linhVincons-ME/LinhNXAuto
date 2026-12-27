# SPEC LOG-02: file Loi_* ghi cả lỗi lặp lại, sửa dòng log "Ẩn" (28/12/2026)

Nền: bản sao `wt_log02` = commit 406ee19 = code đang có ở `wt_fix27` (gồm QB-19).
Chỉ sửa: `src/KL3DAuto.Gui/MainForm.cs`, `lua/gauto_adapter.lua`, `lua/modules/mod_tang_bao_do.lua`, `lua/modules/mod_thuong_nhan.lua`, `lua/modules/mod_q_bang.lua`, `lua/modules/mod_su_mon.lua`, và mục LOG-02 ở cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`.
Không sửa Core. Không đổi hành vi module: chỉ thêm lời gọi ghi log, không đổi điều kiện, giá trị trả về, thứ tự lệnh sẵn có. Giữ kiểu xuống dòng CRLF/LF sẵn có của từng file.
Lý do dùng Lua: việc này chỉ ghi log của chính Auto, game không có hàm tương ứng.

## A. Dòng "Ẩn" (`MainForm.cs` ~5943)
- `{3:0.1}` -> `{3:0.0}`. Trong .NET, `0.1` là số 1 viết cứng nên 78,1 in ra sai.
- `Ẩn: cpu +{1} ms` -> `Ẩn: đồng hồ game +{1} ms`.
- Đã rà: không chỗ nào khác dùng `:0.1}`; không code/script nào so chuỗi `cpu +`.

## B1. Lua: `GAutoAdapter.LogLoi(loai, msg)` (`gauto_adapter.lua`, ngay sau `GAutoAdapter.Log`)
- `loai` là chuỗi khớp `^[A-Z0-9_]+$` (dùng `string.find`): gọi `GAutoAdapter.Log("[LOI:" .. loai .. "] " .. msg)`. Sai dạng: gọi `GAutoAdapter.Log(msg)`.
- `msg` qua `tostring`; ký tự xuống dòng (`string.char(10)`, `string.char(13)`) đổi thành dấu cách trước khi đẩy vào hàng đợi.
- Không được ném lỗi với tham số nil.

Nơi gọi trong module dùng dạng an toàn: `if GAutoAdapter and GAutoAdapter.LogLoi then GAutoAdapter.LogLoi(...) end`.
Chữ trong `msg` viết KHÔNG DẤU (chuỗi có dấu trong Lua là UTF-8, tên đọc từ game là bảng mã khác, trộn vào sẽ hỏng chữ). Tên món / tên Q lấy từ game thì ghép nguyên. Mọi số đưa vào `string.format` phải qua `tonumber(...) or 0`; giá trị có thể nil thì dùng `%s` + `tostring`.

## B2. GUI (`MainForm.cs`)
- Hàm tĩnh thuần `internal static bool TachLoi(string line, out string loai, out string msg)`: đúng khi dòng bắt đầu bằng `[LOI:`, có `]`, phần giữa dài 1-40 ký tự và chỉ gồm A-Z, 0-9, `_`. `msg` = phần sau `]`, bỏ 1 dấu cách đầu nếu có. Sai dạng hoặc null: trả false, `loai = null`, `msg = line`.
- Hàm `private void NhanLogLua(AccountContext acc, AccountRuntimeConfig cfg, string line)`:
  - `TachLoi` sai: `AppendLog("[" + acc.CharName + "] " + line)` đúng như cũ.
  - `TachLoi` đúng: che tên đăng nhập trong `msg` bằng `LogMask.MaskNames(msg, _glogin.AllKnownUsers())` (`_glogin` null thì bỏ qua), `AppendLog("[" + acc.CharName + "] " + msg)`, rồi `ReportError(loai, acc, cfg, msg)`.
- Cả 2 chỗ đọc `PopLog` (~6397 `glSort` và ~6560 `gl`) gọi `NhanLogLua`. Giữ nguyên cách lọc dòng trống và `Trim()` của từng chỗ.
- `ReportError`, `ErrorLog` và mức gộp 5 phút giữ nguyên.

## B3. Chỗ gọi (mỗi sự kiện 1 lần)
| Loại | Chỗ | Điều kiện để chỉ gọi 1 lần | Nội dung |
|---|---|---|---|
| `BTD_HUY_Q` | `mod_tang_bao_do.lua` ~1804, ngay trước `return ModTangBaoDo._StepAbandon(st, ui, nowMs, detail)` trong nhánh quá 6 phút / 20 phút | `not st.abandonSince` | `Huy Q 229020: qua 6 phut` hoặc `qua 20 phut`, `da_goi_quai=co/khong`, `map=`, `Q=(x,z)`, `dung=(cx,cy)`, `so_lan_dung_lenh=` (`st.cmdUseCount`), `sau N s` (elapsed), `v5=`, `lenh=con/het` |
| `TN_MUA_HUT` | `mod_thuong_nhan.lua` ~2215 (else của `shopReopenCount <= 10`) | `st.shopReopenCount == 11` | `Mua hut qua 10 lan mo lai`, `gia=`, `tien=`, `o_trong=`, `ton=`, `buyMiss=`, `map=`, `mon=` + tên món ở cuối |
| `TN_MUA_HUT` | `ReopenShop` ~1984 (`shopReopenCount > 10`) | `st.shopReopenCount == 11` | như trên, lấy từ `st.pendingBuy` nếu còn, không có thì `mon=?` |
| `QB_KET_PB` | `mod_q_bang.lua` ~5078, nhánh `stopPatrol` | bản thân nhánh chỉ vào 1 lần (`P.cfg = nil`) | `Bo lien tiep N diem khong toi duoc, ngung tuan tra`, `map=`, `dung=(px,py)`, `Core=(x,y)` hoặc `khong_doc`, `he_so=` |
| `QB_KET_PB` | `mod_q_bang.lua` ~5092, nhánh chỉ có 1 điểm (`P.cfg = nil`) | như trên | `Bo diem duy nhat (x,y)` + như trên |
| `QB_KET_PB` | `gauto_adapter.lua`, `ApplyCoreScale` | chỉ khi `wasLocked` (chỉ phó bản Q bang khoá hệ số) | `Doi he so map N: cu -> moi`, `Core=(x,y)`, `tho=(x,y)` |
| `QB_KET_PB` | `gauto_adapter.lua`, nhánh "QB-10 mo khoa hoc lai" | có sẵn `_qb10Relearned` | `Doi he so map N: cu -> moi (ti le k), Core khong doc duoc`, `doc=(p.X,p.Y)`, `dich=(nx,ny)` |
| `QB_KET_PB` | `gauto_adapter.lua`, ngay sau log `Ket han tai ...` | trong khối `mv.ketLogged ~= destKey`; chỉ khi `KL3DUI.IsSceneScaleLocked(p.SceneID)` | `Ket han map N tai (x,y) -> dich (x,y) sau N lan (vong N)`, `he_so=`, `Core=(x,y)` hoặc `khong_doc` |
| `QB_KET_CHU` | `mod_q_bang.lua` ~5826 (QB-16, kẹt quá 15/30 phút, chuyển chữ) | `st.memoAt = nowMs` có sẵn | `Ket qua 15/30 phut, chuyen chu khac`, `id=`, `trang_thai=` (`st.lastLogStatus`), `map=`, `dung=(x,y)` |
| `SM_HUY_Q` | `mod_su_mon.lua`, `AbandonOrStop`, trong `if C.Huy then` trước `return AbandonSM` | mỗi lần huỷ | `Huy Q: <why>`, `id=`, `map=`, `dung=(x,y)`, `Q=` + `m.name` ở cuối |

`SM_HUY_Q` chỉ ghi khi `why` thuộc danh sách chắc chắn là lỗi: `TIM_VAT_MUA_HUT`, `KHAI_QUANG_HUT`, `DUA_THU_HUT`, `KHONG_VAO_DUOC_VUNG`, `DUNG_VP_HUT`, `FB_QUA_10_PHUT`, `FB_KHONG_XONG`, `THU_THAP_QUA_20_PHUT`.
Vị trí Core đọc bằng `KL3D_SelfPos` qua `pcall`, dạng "x|y" như `SoViTriCore`. Ở `gauto_adapter.lua` viết 1 hàm `GAutoAdapter.CoreText()` trả `"(x,y)"` hoặc `"khong_doc"`, `mod_q_bang.lua` dùng lại hàm này. Các dòng log cũ giữ nguyên.

## Đã rà, KHÔNG thêm
- Q12/Q3 (`StopQ3Only`), Chế Dược (`CD_DUNG_*`), Trồng trọt (`TT_DUNG*`), Q bang `KET_CUNG`/`KET_LO_TRINH`, Tàng Bảo Đồ `KHONG_HUY_DUOC_Q`, Sư Môn khi tắt ô Hủy: module dừng hẳn, GUI đã ghi `MODULE_DUNG`.
- Khai khoáng bỏ bọc 30 phút (`MarkBad`), Tàng Bảo Đồ bỏ một ô bản đồ, Q bang bỏ một điểm để sang điểm kế: bỏ qua bình thường.
- Tàng Bảo Đồ `m.fail` ("Q thất bại"): có thể do nhân vật chết, chưa chắc là lỗi Auto.
- Sư Môn `NHIEM_VU_KHO`, `TIM_VAT_TAT_TU_MUA`, `TIM_VAT_THIEU_TIEN`, `*_KHONG_CO_DIEM`, `*_KHONG_CO_CHO_MUA`...: do loại Q hoặc cấu hình.

## Kiểm
Định dạng 0 / 78,1 / 1631; `LogLoi` tới đúng loại trong `Loi_*`; 100 lần giống nhau gộp 1 bản ghi; tiền tố sai dạng thành log thường; tên đăng nhập bị che; `Gom_Log.ps1` nhận loại mới; mọi file Lua biên dịch trên LuaPlus 5.0.1; bộ KT-01; diff chỉ thêm lời gọi log.
