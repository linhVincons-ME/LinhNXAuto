# Báo cáo mục 46i: Sửa 2 lỗi review lần 3 của FIGHT-01 (G1, G2)

- Ngày: 2026-12-18
- Brief: `.ai/briefs/FIGHT01_46i_sua_review_lan3.md`
- Phạm vi thực hiện: chỉ đọc / tìm / sửa file, không chạy lệnh terminal, không sửa file C#.

## Chi tiết từng bước đã làm

### Đọc trước
- Đã đọc `CLAUDE.md` (quy tắc Lua 5.0.1 mục 4, changelog mục 6).
- Đã đọc `SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md` (mục 3 và mục 5).
- Đã đọc `lua/kl3d_ui_helpers.lua` (vùng `MatchAny`, `KL3DUI.FightStep`, `KL3DUI.MyPetNames`, `KL3DUI.FindNearestMob`) và cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (mục 46f–46h).

### G1: Không bao giờ nhắm vào pet của mình (`lua/kl3d_ui_helpers.lua`)
1. Thêm hàm local `MyPetNamesSafe()` ngay trên `KL3DUI.FightStep` (**dòng 1893–1898**): kiểm tra `type(KL3DUI.MyPetNames) == "function"`, gọi bọc `pcall(KL3DUI.MyPetNames)`, nếu thành công và trả bảng thì dùng, ngược lại trả `{}`.
2. Trong `KL3DUI.FightStep` (**dòng 1900–2064**):
   - Nhánh `->Tên` có Bỏ qua: chỉ gọi `local petSkip = MyPetNamesSafe()` khi `ListMobsLocal()` trả bảng khác `nil` (**dòng 1950**), lọc bỏ `m` khi `petSkip[m.name]` là true trong vòng tìm `best` (**dòng 1954**).
   - Nhánh Tự do có Ưu tiên hoặc Bỏ qua: chỉ gọi `local petSkip = MyPetNamesSafe()` khi `ListMobsLocal()` trả bảng khác `nil` (**dòng 1991**), lọc bỏ `m` khi `petSkip[m.name]` là true trong vòng tìm `bestPrio` / `bestOther` (**dòng 1996**).
   - Khi cả 2 danh sách `prioCsv` và `ignoreCsv` đều rỗng (`hasPrio == false` và `hasIgn == false`), không gọi `ListMobsLocal()` lẫn `MyPetNamesSafe()`, giữ nguyên đường cũ.
3. Không đoán cờ pet của `KL3D_ListMobs` (định dạng hiện tại `sid,x,y,hp,flag,tên`, `flag ~= 0` đang dùng để nhận diện quái chết); chỉ lọc theo tên từ `KL3DUI.MyPetNames()`.

### G2: Chọn quái Ưu tiên theo hạng trong danh sách (`lua/kl3d_ui_helpers.lua`)
4. Thêm hàm local `PrioRank(nameLower, tokens)` ngay trên `MyPetNamesSafe` (**dòng 1885–1891**): duyệt `for i, t in ipairs(tokens)`, dùng `string.find(nameLower, t, 1, true)` (cùng cách so khớp với `MatchAny`), trả chỉ số `i` (`1, 2, ...`) của token đầu tiên khớp, không khớp hoặc đầu vào rỗng trả `nil`.
5. Nhánh Tự do (**dòng 1993–2017**): giữ `bestPrio`, thêm `bestPrioRank` (khởi tạo `nil`), cập nhật khi `rk ~= nil` và `(bestPrioRank == nil or rk < bestPrioRank or (rk == bestPrioRank and d < bestPrioD))` (hạng nhỏ nhất thắng; cùng hạng thì con gần nhất thắng; vẫn lọc sống, `d <= searchRad`, không bị Bỏ qua, không phải pet).
6. Mục tiêu hiện tại (**dòng 2018–2034**): tính `curRank = (hasPrio and curLow ~= "") and PrioRank(curLow, prioTok) or nil` (**dòng 2020**), đổi điều kiện nhắm sang `if bestPrio and (curRank == nil or bestPrioRank < curRank) then` (**dòng 2022**). Cùng hạng không đổi mục tiêu; giữ nguyên `Ready("prio", nowMs, 1500)` + `Mark`, `FightLog("prio", ...)`, `SetAutoTrain`, `__KL3D_OUT = "TRAIN"` và thứ tự xét Ưu tiên trước `elseif curIsIgn`.
7. Đã xoá biến `curIsPrio` không còn dùng, không để biến thừa.

### Changelog (`SUA_LOI/THAY_DOI_VA_SUA_LOI.md`)
8. Đã thêm mục `### 46i. [FIGHT-01 sửa review lần 3] Loại pet khỏi chọn mục tiêu, Ưu tiên theo hạng (\`SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md\`, 18/12/2026)` ở cuối file (**dòng 2790–2805**), cùng kiểu các mục 46f–46h, có ghi chú pet lọc theo tên (`KL3DUI.MyPetNames()`), chưa dùng cờ pet của `KL3D_ListMobs`.

### Rà soát thủ công (không chạy lệnh terminal)
- Kiểm tra cú pháp Lua 5.0.1 cho toàn bộ vùng sửa (**dòng 1885–2064**): không dùng `#`, `%`, `string.gmatch`, `string.match`, `...`, `s:method()`, `goto`, dấu `\` trong chuỗi hay biến `L[`. Mọi lời gọi hàm game đều bọc `pcall`.
- Soát tay các tình huống:
  - 2 danh sách rỗng: không vào nhánh `hasPrio or hasIgn`, không gọi `ListMobsLocal` / `MyPetNames`.
  - Pet đứng gần nhất khi mục tiêu hiện tại nằm trong Bỏ qua: `petSkip[m.name]` loại pet khỏi `bestOther` và `bestPrio` → đổi sang quái hợp lệ khác (hoặc `TIM_QUAI` nếu không còn quái hợp lệ).
  - 2 quái Ưu tiên hạng 1 (xa, trong `searchRad`) và hạng 2 (gần): `bestPrioRank = 1` thắng `2` → nhắm hạng 1. Đang đánh hạng 2 (`curRank == 2`) gặp hạng 1 (`bestPrioRank == 1 < 2`) → đổi sang hạng 1 sau cooldown 1,5 s. Đang đánh hạng 1 (`curRank == 1`) gặp con hạng 1 khác gần hơn (`bestPrioRank == 1`) → không đổi.

## CÂU HỎI CHO CLAUDE

1. Trong `SUA_LOI/2026-12-18_REVIEW_LAN3_46F_46G_46H.md` mục 5 có nhắc chạy giả lập 9 + 2 tình huống `FightStep`, nhưng brief yêu cầu **KHÔNG chạy lệnh terminal** nên chưa chạy `luac -p` hay script giả lập Lua; Claude chạy kiểm tra biên dịch & giả lập giúp bước review sau.
2. Ở chế độ `->Tên`, khi `KL3DUI.NpcFind(wantName, ...)` trả về một đối tượng **không** nằm trong Bỏ qua (hoặc danh sách Bỏ qua rỗng), `NpcFind` gọi thẳng `KL3D_FindNpc` nên về lý thuyết vẫn có thể trúng pet nếu tên pet chứa `wantName`. Mình giữ đúng theo brief (chỉ lọc `petSkip` trong 2 vòng đọc `ListMobsLocal()`), hỏi Claude có cần xét thêm trường hợp này ở đợt sau không.
