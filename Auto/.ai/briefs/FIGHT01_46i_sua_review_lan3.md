# Brief cho agy: mục 46i, sửa 2 lỗi review lần 3 của FIGHT-01 (G1, G2)

Đọc trước: `CLAUDE.md`, `SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md` (mục 3 và 5).
KHÔNG chạy lệnh terminal, chỉ đọc / tìm / sửa file. Chỉ sửa hàm `KL3DUI.FightStep` trong `lua/kl3d_ui_helpers.lua` (được thêm hàm nhỏ `local` ngay phía trên nó) và thêm mục changelog. Không sửa file C#. Có gì không rõ hoặc thấy sai, ghi vào mục "CÂU HỎI CHO CLAUDE" trong báo cáo `.ai/briefs/FIGHT01_46i_bao_cao.md`, không tự xử lý ngoài brief.

Lua 5.0.1 (CLAUDE.md mục 4): KHÔNG dùng `#`, toán tử `%`, `string.gmatch`, `string.match`, `...`, `s:method()` trên chuỗi, `goto`; chuỗi không chứa dấu `\`. Dùng `table.getn`, `string.find`, `string.lower`. Mọi lời gọi hàm game bọc `pcall`.

## G1: không bao giờ nhắm vào pet của mình

1. Trong `FightStep`, chỉ khi cần đọc `ListMobsLocal()` (nhánh `->Tên` có Bỏ qua, nhánh Tự do có Ưu tiên/Bỏ qua), lấy `local petSkip = KL3DUI.MyPetNames and KL3DUI.MyPetNames() or {}` (gọi bọc `pcall`; lỗi thì `{}`). Không gọi khi cả 2 danh sách rỗng (giữ nguyên đường cũ, không gọi thêm hàm nào).
2. `MyPetNames()` trả bảng khoá = tên pet nguyên bản game (như `FindNearestMob` dùng `skip[n.name]`). Bỏ qua quái `m` khi `petSkip[m.name]` là true, trong **cả hai** vòng: vòng tìm `best` của nhánh `->Tên` và vòng tìm `bestPrio` / `bestOther` của nhánh Tự do.
3. Nếu `KL3D_ListMobs` có cờ phân biệt pet thì dùng thêm; nếu không chắc (định dạng hiện tại `sid,x,y,hp,flag,tên`, `flag ~= 0` đang hiểu là chết) thì KHÔNG đoán, chỉ lọc theo tên.

## G2: chọn quái Ưu tiên theo hạng trong danh sách

4. Thêm hàm `local function PrioRank(nameLower, tokens)`: trả chỉ số `i` (1, 2, ...) của token đầu tiên trong `tokens` mà `string.find(nameLower, tokens[i], 1, true)` tìm thấy; không khớp trả `nil`. (Cùng cách so khớp với `MatchAny`.)
5. Nhánh Tự do: thay việc chọn `bestPrio` gần nhất bằng: hạng nhỏ nhất thắng; cùng hạng thì con gần nhất thắng. Giữ biến `bestPrio`, thêm `bestPrioRank`. Vẫn chỉ xét quái còn sống, trong `searchRad`, không bị Bỏ qua, không phải pet.
6. Mục tiêu hiện tại: `curRank = PrioRank(curLow, prioTok)` (nil nếu không phải Ưu tiên hoặc không có mục tiêu). Đổi điều kiện nhắm: nhắm `bestPrio` khi `bestPrio` có và (`curRank == nil` **hoặc** `bestPrioRank < curRank`). Mục tiêu hiện tại cùng hạng với `bestPrio` thì KHÔNG đổi (đang đánh dở con cùng hạng). Giữ nguyên `Ready("prio", nowMs, 1500)` + `Mark`, `FightLog("prio", ...)`, phần `SetAutoTrain` và `__KL3D_OUT = "TRAIN"`.
   - Khi mục tiêu hiện tại là quái Ưu tiên nhưng tên cũng nằm trong Bỏ qua: giữ thứ tự hiện tại (xét Ưu tiên trước, rồi `curIsIgn`). Trường hợp cur là Ưu tiên cùng hạng/hạng tốt hơn mà lại bị Bỏ qua thì vẫn rơi xuống nhánh `curIsIgn` như cũ (tức là chỉ thay `not curIsPrio` bằng điều kiện hạng ở bước 6, không đổi phần còn lại).
7. `curIsPrio` không còn dùng thì xoá; không để biến thừa.

## Changelog

8. Thêm cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` mục `### 46i. [FIGHT-01 sửa review lần 3] Loại pet khỏi chọn mục tiêu, Ưu tiên theo hạng (`SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md`, 18/12/2026)` cùng kiểu các mục 46f–46h: G1, G2 làm gì, file/hàm nào, dòng nào. Ghi chú: pet lọc theo tên (`KL3DUI.MyPetNames()`), chưa dùng cờ pet của `KL3D_ListMobs`.

## Báo cáo
Ghi `.ai/briefs/FIGHT01_46i_bao_cao.md`: mỗi bước đã làm gì, dòng nào; mục "CÂU HỎI CHO CLAUDE".
