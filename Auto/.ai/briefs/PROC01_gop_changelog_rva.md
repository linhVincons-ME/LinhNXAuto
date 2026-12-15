# BRIEF cho agy: PROC-01 (changelog 45o)

Sandy đã duyệt (15/12/2026). Thư mục gốc: `Auto/`.

## Luật chung
- Implement exactly `SUA_LOI/2026-12-15_SPEC_PROC01_GOP_CHANGELOG_VA_PHAN_TICH_SUA_15_12.md` (đọc hết spec trước khi sửa). Follow `Auto/CLAUDE.md`: ưu tiên DLL (KL3DAuto.Core) trước, Lua/UI sau.
- Lua 5.0.1: không `#`, toán tử `%`, `gmatch`/`match`, `...`, `s:method()`, không dấu `\` trong chuỗi (dùng `string.char(92)`). Dùng `table.getn`, `string.gfind`, `math.mod`.
- Ô GUI mới thêm vào CUỐI `Controls` của nhóm cha.
- Ghi thay đổi vào `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`, mục **45o. [PROC-01]** (số mục theo `SUA_LOI/README.md`), theo kiểu các mục 45i/45j/45m: nguyên nhân, sửa gì theo hàm, cách kiểm tra. Chỉ ghi "đã kiểm tra" cho việc thật sự đã làm.
- KHÔNG commit. KHÔNG đụng `bin/KL3DAuto.ini`, `bin/KL3DAuto.accounts` hay bất cứ file nào trong `bin/`. KHÔNG build.
- KHÔNG chạy lệnh terminal, chỉ đọc/tìm/sửa file.
- Auto đang chạy và tự nạp lại Lua khi file đổi: mỗi file Lua phải sửa trọn vẹn, đúng cú pháp sau mỗi lần ghi.
- Chỗ nào trong spec không rõ, sai, hoặc không khớp code thật: DỪNG phần đó và báo, không đoán.

## Phạm vi lần này
- Chỉ làm mục 2 của spec, bước 1, 2, 3 (changelog, link REA, RVA-01 trong `dllmain.cpp`). Bước 4 (build) và 5 (git) KHÔNG làm.
- `Auto/THAY_DOI_VA_SUA_LOI.md`: chuyển nội dung sang changelog chính rồi báo lại; không xoá được file thì để Claude xoá.
- Các dòng khác trong bảng mục 1 thuộc spec sau, KHÔNG sửa `lua/`.

## Cuối cùng
In ra câu trả lời: danh sách file + hàm đã sửa, phần nào của spec CHƯA làm, và mục "CÂU HỎI CHO CLAUDE" (ghi "không có" nếu không có).
