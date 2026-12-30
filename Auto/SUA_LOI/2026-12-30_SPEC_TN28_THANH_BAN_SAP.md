# SPEC TN-28: Thương nhân kẹt ở cổng thành vì thành bang bị sập (30/12/2026)

Mục changelog: `TN-28`. (TN-27 đã dùng cho đợt gộp 28/12.) Người viết code: agy. Review và kiểm thử: Claude.

## 1. Lỗi

Log `Auto_2026-12-30.log`, ZzHàNhizZ, thành mình 297, thành bạn 295, đang cầm phiếu và 6 Lương Thực:

- 15:12:37 tới map 18; từ 15:13:27 lặp ~3 giây/lần, hơn 400 lần: `Cong NPC 18 -> 295: hoi thoai chi co 1 nut bam, khong co nut 2.`
- Log 28-29/12: cổng 18(282,112) nút 2 = `Thành phố 2  TrungNguyên` -> vào map 295. Cổng 30(261,231) nút 2 = `Thành phố 2  langda` -> vào map 297.

Nguyên nhân: `GAutoAdapter.UseNpcGate` chọn thành theo số thứ tự nút cố định `npcmenuindex1`. Một thành sập thì danh sách ngắn đi và dồn số. Không có nút thì đóng hộp thoại, trả `GATE_SAI_DONG`, mở lại mãi. Thương nhân không biết là không vào được.

Chưa biết: "1 nut" có thể là 1 nút thành, HOẶC 1 dòng chữ không phải nút (khi không có dòng `kind == "id"` thì `pool = opts`). Log cũ không ghi chữ. (Sau đó Sandy xác nhận nút còn lại là `Thành phố 2 TrungNguyên`: thành 295 vẫn còn, thành sập là Thành phố 1, nút bị dồn số.)

iAuto (`Class106.cs` 34744-34760, 34925-34940) chọn nút bằng `EndsWith(tên thành)`, không theo số; tuyến do người dùng đặt, iAuto không tự chọn thành khác. Làm theo cách đó.

## 2. File được sửa

- `lua/gauto_adapter.lua`, `lua/modules/mod_thuong_nhan.lua`
- `tests/lua/unit/t_tn28.lua` (mới), `tests/run_tests.py` (thêm 1 dòng `them_lua`)
- `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (mục TN-28 cuối file), `SUA_LOI/README.md` (1 dòng mục lục)

Không sửa C#, Core, ini, file khác. Không commit. Lua 5.0.1: theo `CLAUDE.md` mục 4 (không `#`, `%` toán tử, `gmatch`/`match`, `...`, `s:method()`, không biến tên `L`, không dấu `\` trong chuỗi).

## 3. `gauto_adapter.lua`

### 3.1 Tên thành

- `GAutoAdapter.CITY_NAMES = { [295] = "TrungNguyên", [297] = "langda" }`: tên mặc định, ghi chú "từ log 28-29/12/2026". So sánh phải đổi sang mã chữ của game bằng `KL3DUI.K` / `KL3DUI.GL` như code hiện có.
- `GAutoAdapter._cityNames = GAutoAdapter._cityNames or {}`: tên học được (chuỗi của game), ưu tiên hơn mặc định.
- `GAutoAdapter.CityNameOf(text)`: tách tên khỏi dòng dạng `<chữ> <số> <khoảng trắng> <tên>` (ví dụ `Thành phố 2  TrungNguyên` -> `TrungNguyên`), bỏ khoảng trắng đầu/cuối. Không đúng dạng -> nil.
- So tên: bằng nhau sau `GL`; nếu không được thì so sau khi bỏ mọi byte >= 128 ở cả hai bên, chỉ nhận khi phần còn lại dài >= 4 và chỉ khớp đúng 1 nút.

### 3.2 Chọn nút: hàm riêng `GAutoAdapter.ChonNutThanh(hop, btns)`; trả `nút, lý do`

`btns` chỉ gồm dòng `kind == "id"`.

1. Biết tên của `hop.tomapid`: tìm nút trùng tên. Có -> trả nút đó dù số thứ tự đã đổi. Không có, mà danh sách có ít nhất 1 nút dạng tên thành -> nil, `"KHONG_CON_TEN"`.
2. Không biết tên (hoặc không nút nào dạng tên thành): lấy nút `npcmenuindex1 + 1` như cũ. Không có nút -> nil, `"THIEU_NUT"`. Nút đó mang tên đã biết của MỘT MAP KHÁC -> nil, `"TEN_THANH_KHAC"`.

Cổng NPC không phải thành giữ nguyên hành vi: lấy theo số.

`btns` rỗng (hộp thoại chỉ có chữ): xem 3.4, không bấm gì. Bỏ hẳn `pool = opts`, trừ khi có dòng nào trong `opts` có `script > 0` thì mới dùng các dòng đó làm nút (giữ tương thích).

### 3.3 Học tên

- Khi bấm nút: nhớ `{ from = hop.mapid, want = hop.tomapid, name = CityNameOf(text), at = nowMs }`.
- Ở lần gọi đầu của `GoToMap`/`MoveTo` mà scene đã khác `from` trong vòng 60 giây sau khi bấm: nếu scene mới là đích `tomapid` của một cổng NPC cùng `mapid` và cùng toạ độ trong `GAutoSpecs.AutoPaths`, ghi `_cityNames[scene mới] = name` (kể cả khi vào nhầm thành) và ghi 1 dòng log. Xoá trí nhớ này sau khi dùng hoặc quá hạn. Đồng hồ lùi: bỏ.

### 3.4 Đếm và kết luận, theo từng cổng (`key` = from>to), để trong bảng riêng, không dùng `g.at`

Mỗi lần mở hộp thoại mới mà đọc thất bại tính 1 lần; đóng hộp thoại sau mỗi lần như hiện nay. Lần đầu và khi nội dung đổi phải ghi log ĐẦY ĐỦ các dòng: `[số] kind/script/opt chữ`. Không ghi lại dòng giống hệt (tối đa 1 lần / 60 giây).

- Danh sách CÓ nút dạng tên thành nhưng không có thành cần tới: đủ >= 4 lần liên tiếp VÀ kéo dài >= 8 giây -> trả `GATE_KHONG_CON_THANH`.
- Hộp thoại không có nút, hoặc `THIEU_NUT` với cổng không phải dạng tên thành: >= 10 lần liên tiếp VÀ >= 30 giây -> trả `GATE_KHONG_VAO_DUOC`.
- Bấm đúng nút nhưng không đổi map: 8 lần bấm -> nghỉ 60 giây (`GATE_CHO_THU_LAI`, log 1 dòng kèm chữ NPC đang hiện nếu có). Sau 3 vòng như vậy -> `GATE_KHONG_VAO_DUOC`.
- Chưa mở được hộp thoại, chưa thấy NPC, thiếu API: KHÔNG tính là thất bại, KHÔNG xoá đếm.
- Chọn được nút thì xoá đếm đọc thất bại. Đổi map thì xoá hết đếm của cổng. Đồng hồ lùi hoặc quá 60 giây không đọc lần nào (trừ lúc đang nghỉ) thì đếm lại từ đầu.
- Sau khi kết luận: không mở hộp thoại nữa trong 60 giây (trả ngay kết luận cũ), sau đó đọc lại 1 lần; thấy thành thì chạy tiếp bình thường.
- `GAutoAdapter.QuenCong()` xoá đếm và kết luận (giữ tên đã học). `QuenKet()` không gọi hàm này.
- `GAutoAdapter.CacThanhOCong(key)` trả chuỗi tên các nút lần đọc cuối, để module ghi log.

## 4. `mod_thuong_nhan.lua`

- `GoNpc`: `GoToMap` trả `GATE_KHONG_CON_THANH` hoặc `GATE_KHONG_VAO_DUOC` -> đặt `st.cityStop = { map, home, friend, ma }`, `ma` = `TN_DUNG_THANH_KHONG_CON` hoặc `TN_DUNG_KHONG_VAO_DUOC_THANH`; dừng di chuyển; trả `false, ma`. Cả 2 chỗ gọi `GoNpc` trong `Step` trả thẳng `ma` này.
- Đầu `Step`, cạnh `shopStoppedScene`: còn `st.cityStop` mà `home` và `friend` chưa đổi thì trả `ma`; đã đổi ID thì xoá và gọi `QuenCong()`.
- Log đúng 1 lần khi dừng, tiếng Việt có dấu, nêu: thành nào (thành mình/bạn, ID, tên nếu biết), các thành đang có ở cổng, số hàng đang cầm, "giữ nguyên phiếu, hàng, tiền", và việc cần làm: đổi ô ID thành bạn rồi tích lại Thương nhân. Với `KHONG_VAO_DUOC` phải nói rõ là CHƯA kết luận thành sập.
- Không gửi gì khác: không huỷ phiếu, không bán, không mua, không trả phiếu, không đổi `st.mode`, không tự chọn thành khác, không cộng lượt.
- Xoá `cityStop` và gọi `QuenCong()` khi: tích lại ô (nhánh > 3000 ms hiện có), `ResetTam`, `StartGo`, `StartBack`.
- `cityStop` không ghi vào file trạng thái.
- `TN_VER` đổi thành `"TN-28 chon thanh theo ten (30/12)"`.

GUI đã tự bỏ tích khi trạng thái bắt đầu bằng `TN_DUNG`; không cần sửa C#.

## 5. Test `t_tn28.lua` (nạp theo nhóm `nen` + `mod_thuong_nhan.lua`; dùng hội thoại giả, giả lập đi qua cổng thật của `AutoPaths`)

1. Hai thành bình thường `[X, TrungNguyên]` -> bấm nút 2, tới 295, không dừng.
2. Thành kia sập, còn `[Thành phố 1  TrungNguyên]` -> bấm nút 1, tới 295.
3. 295 sập, còn `[Thành phố 1  X]` -> không bấm nút nào, dừng `TN_DUNG_THANH_KHONG_CON`; phiếu/hàng/tiền/`mode`/lượt không đổi; log có X; sau đó 200 nhịp không mở thêm hộp thoại, không ghi thêm log.
4. Chỉ lỗi 1-3 lần rồi hiện đủ -> không dừng, vào được 295.
5. Hộp thoại chỉ có chữ -> không dừng trước 30 giây; quá hạn dừng `TN_DUNG_KHONG_VAO_DUOC_THANH`.
6. Không mở được hộp thoại (mạng) 5 phút -> không dừng.
7. Bấm mà không đổi map -> có nghỉ 60 giây, tối đa 24 lần bấm, rồi dừng.
8. Sau khi dừng: đổi `FriendCityMapId` -> chạy tiếp, hàng còn nguyên. Tích lại không đổi ID -> kiểm tra lại từ đầu, dừng lại lần nữa.
9. Thành chưa biết tên: lấy theo số; vào nhầm thì học tên, lần sau không bấm nhầm nữa.
10. Thành mình (297) mất khi đang về -> dừng, giữ hàng.
11. Cổng NPC không dạng tên thành: vẫn bấm theo số như cũ.
12. Đồng hồ lùi giữa chừng: không dừng sai, không treo.

Test 2, 3, 5 phải hỏng trên mã cũ.
