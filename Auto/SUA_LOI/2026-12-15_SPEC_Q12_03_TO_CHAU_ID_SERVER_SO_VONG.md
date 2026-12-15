# SPEC Q12-03: Q1/Q2/Q3 Tô Châu theo ID server + ô nhập số vòng (mặc định 5)

- Ngày: 2026-12-15. Sandy chốt: NPC Q2 là **Hoa Kiếm Vũ**; mỗi Q tối đa **5 vòng/ngày**, thêm **1 ô điền tay** số vòng. Phân tích: Claude. Code: agy.
- File: `lua/modules/mod_q12_to_chau.lua`, `src/KL3DAuto.Gui/MainForm.cs`. Gốc: `main` 2910b43.
- Nguồn server (đã đọc): `Script.dat` 050100–050106, `event/xunhuan/boundary_between_song_and_liao.lua`, `bamboo_forest.lua`, `field_fastness.lua`.

## 1. Dữ liệu đúng (thay bảng `TAN_TAM_HOAN`)

| Q | script | mission | NPC | Tô Châu | Dòng Q (loại 4, opt 1) | Dòng vào PB (loại 10, opt 2) |
|---|---|---|---|---|---|---|
| Q1 | 50100 | 1260 | Tiền Hoành Vũ | 62,162 | tên Q "Một tên cũng không thể thoát" | "Thẳng tiến biên cương" |
| Q2 | 50101 | 1261 | Hoa Kiếm Vũ | 251,108 | "Trừ hại" | "Thẳng tiến rừng trúc" |
| Q3 | 50102 | 1262 | Tiền Hoành Vũ | 62,162 | "Sào huyệt của phỉ" | "Đến sơn trại phỉ tặc" |

Luật server:
- **Chỉ giữ 1 Q trong dải 1260–1269.** Đang giữ Q1 thì NPC **không hiện** dòng Q2/Q3 (`CheckConflictMission`).
- opt 1: chưa có Q ⇒ khung nhận; có Q đã xong ⇒ khung trả; có Q chưa xong ⇒ menu có dòng opt 2. **opt 2 = vào phó bản, cấm bấm.**
- Server gốc 10 lượt/ngày; Sandy giới hạn 5 (ô GUI). Bỏ Q xong phải chờ 15–30 phút.
- `050106` (Tiền Hoành Vũ, "Nhận danh hiệu", opt 7/8): không bao giờ bấm.

## 2. Sửa Lua (`mod_q12_to_chau.lua`)
1. Xoá `ModQ12.TAN_TAM_HOAN`. Thêm:
   ```lua
   -- Nguồn: Script.dat server TLBB (050100..050102), mission 1260..1262. Kiểm chứng 15/12.
   ModQ12.SERVER = { Q1 = { script = 50100, mission = 1260 }, Q2 = { script = 50101, mission = 1261 }, Q3 = { script = 50102, mission = 1262 } }
   ```
   `VER = "Q12-03 ID server + so vong (15/12)"`.
2. `ModQ12.NPC.Q2`: `npc = "Hoa Kiếm Vũ"`, `utf8Names = { "Hoa Kiếm Vũ", "Hoa Kiếm Ảnh" }` (Vũ trước, Ảnh dự phòng). Tooltip GUI Q2 đổi thành "Hoa Kiếm Vũ 251,108".
3. Gán sẵn `ModQ12.IDS` = 50100/50101/50102 (sổ Q KL trả `GetPlayerMission_Display(i,7)` = script id, đã thấy ở Q bang: `8:600025:-:...`). Giữ đường học theo chữ làm dự phòng: nếu sau khi nhận mà `newM.id` khác số gán sẵn thì log 1 lần `"Q12: id so Q khac server: Qx=<id>"` và dùng id đọc được.
4. `ClickAcceptOption` / `ClickReturnOption`: chọn dòng theo **`x.script == n.script and tonumber(x.opt) == 1`** trước tiên. Thêm cấm tường minh trong `IsEnterOption`: `tonumber(o.opt) == 2 and (script 50100/50101/50102)` ⇒ true; script 50106 ⇒ true. Chữ chỉ là dự phòng.
5. **Sửa hết lượt sai** (B3 khoảng dòng 556–580 và nhánh `p.kind == "NHAN"` khoảng dòng 452–478):
   - Trước khi đánh dấu `hetLuot[qName]`, xét sổ Q: có Q khác của Q12 (id 50100–50102, hoặc trạng thái `DANG_LAM`/`XONG` của Q khác) ⇒ trả `Q12_<Q>_CHO_Q_KHAC`, **không** đánh dấu hết lượt, không dừng.
   - Chỉ đánh dấu hết lượt khi: (a) bắt được lời NPC/thông báo có "vượt quá" hoặc "ngày mai" trong `st.lastOptsAfter` / tin hệ thống, hoặc (b) đã đủ số vòng (mục 3), hoặc (c) sổ Q trống mà 3 lần liên tiếp không thấy dòng (cách nhau ≥ 10 s). Lời "30 phút" ⇒ `Q12_<Q>_CHO_30P`, chờ 5 phút rồi thử lại, không dừng.
6. Khi tích nhiều Q: chỉ nhận Q kế tiếp sau khi Q đang giữ đã trả (luật 1 Q). Thứ tự giữ Q1 → Q2 → Q3, bỏ qua Q đã đủ vòng.

## 3. Số vòng (mặc định 5, ô điền tay)
- Định nghĩa "vòng" = 1 lần **nhận** Q thành công (`DA_NHAN`) của Q đó trong ngày. Đếm riêng Q1/Q2/Q3, riêng từng nhân vật.
- GUI (`MainForm.cs`, khoảng dòng 995–1000): thêm `NumericUpDown _numQ12SoVong` (Min 1, Max 10, Value 5, rộng ~40 px, nhãn "vòng") **thêm vào CUỐI** `_cboxQ1.Parent.Controls` sau `_cboxQ12Tra` (CLAUDE.md quy tắc 5). Tooltip: "Số vòng tối đa mỗi Q mỗi ngày (server cho 10)". Lưu/đọc theo hồ sơ nhân vật như `QBCityScene` (`GetI(map, _numQ12SoVong, 5)`), field `Q12SoVong`.
- Bộ đếm ngày: GUI giữ `Q12Dem` theo nhân vật dạng `"yyyy-MM-dd|q1|q2|q3"` trong hồ sơ; khi nhận trạng thái `Q12_Qx_DA_NHAN` thì +1 (đổi ngày thì về 0), lưu ini.
- Đẩy xuống Lua (dòng 4164): thêm `c.SoVong = <n>; c.Dem1 = ..; c.Dem2 = ..; c.Dem3 = ..`.
- Lua: Q có `DemX >= SoVong` ⇒ không nhận nữa (`Q12_Qx_DU_VONG`), vẫn **trả** nếu đang giữ Q xong. Tất cả Q đang tích đều đủ vòng và không còn Q để trả ⇒ `Stop("Q12_DU_VONG")` (GUI xử lý giống `Q12_DUNG`).

## 4. Check test (Claude)
- Lua 5.0.1: biên dịch trong game; không `#`, `%`, `gmatch`.
- Mock: giữ Q1 `DANG_LAM`, bật Q1+Q2 ⇒ trạng thái `Q12_Q2_CHO_Q_KHAC`, không `HET_LUOT`.
- Mock: Dem2 = 5, SoVong = 5 ⇒ Q2 không nhận, vẫn trả nếu Q2 `XONG`.
- Trong game: log 1 lần sổ Q có `50100`/`50101`/`50102`; log dòng NPC có `50101,1` (nhận) và không bấm `50101,2`.
- `.ini` cũ không có `_numQ12SoVong` vẫn nạp được, mặc định 5.
