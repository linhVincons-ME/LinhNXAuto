# SPEC QB-17: Q bang nguyên liệu (hái, đào, trồng, nấu) và Q câu thơ

Ngày 16/12/2026. Sandy đã chốt. Claude viết spec và kiểm tra, agy viết code. Phân tích: `2026-12-16_PHANTICH_DANH_SACH_Q_BANG_THEO_LOAI.md`.

File được sửa: `lua/modules/mod_q_bang.lua`, `lua/modules/mod_ky_nang_song.lua`, `src/KL3DAuto.Gui/MainForm.cs`, `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (mục 45y, cuối file). Không sửa file khác, không tạo file mới.

Lua 5.0.1: không `#`, `%`, `gmatch`/`match`, `...`, `s:method()`, không dấu gạch chéo ngược trong chuỗi. Tối đa 32 upvalue mỗi hàm và 200 local mỗi file: hàm mới gắn vào `ModQBang._*` / `ModKyNangSong.*`, không thêm `local function` ở cấp file. Chuỗi tiếng Việt so với chữ của game phải qua `HasAny`/`StartsAny`/`U().ToGame` như code hiện có.

## Lỗi hiện tại
Memo thật trong log 16/12:
- `Tìm #YKim Ngân Hoa#W(#GCó thể dùng kỹ năng hái thuốc để thu thập #W.), giao cho Mục Dịch (46, 91) của thành thị bang hội.` (Thương Nghiệp 600018)
- `Tìm #YSinh Thái Nhục Tùng#W(#GCó thể dùng kỹ năng nấu ăn để chế tạo #W.), giao cho Châu Thế Hữu (129, 99).` (Phát Triển 600008)

`Tim` không đọc phần trong ngoặc nên vào Tiền Trang tìm Tôn Tiến Bảo, không ai bán, rồi `Stop("KHONG_AI_BAN")` và GUI bỏ tích Q bang. Q câu thơ 600013 cũng vào `Tim`.

## 1. Đọc kỹ năng trong memo
`ModQBang._ParseSkillNote(low)` trả `"HAI"`, `"DAO"`, `"TRONG"`, `"NAU"`, `"KHAC"` hoặc nil. Chỉ khác nil khi memo có "dùng kỹ năng". HAI: "hái thuốc", "hái dược". DAO: "khai khoáng", "đào khoáng", "khai mỏ". TRONG: "trồng trọt", "trồng". NAU: "nấu ăn", "nấu nướng". Có "dùng kỹ năng" mà không khớp: KHAC.

Nhánh có người bán (`_ParseBuySeller`) vẫn đứng trước, giữ nguyên.

## 2. Thứ tự mới trong `Tim`
1. `CHO_CAP_NHAT_Q` như cũ.
2. Đọc món và số lượng, **kiểm túi trước**: đủ thì `_ReturnWithEnoughItems` (kể cả khi ô Hủy đang tích).
3. Ô `C.HuyNguyenLieu` đang tích: huỷ Q như hiện tại (mọi Q "Tìm" đi vào hàm này).
4. Có kỹ năng (mục 1): không bao giờ vào Tiền Trang. `C.TuHai` bật, loại HAI hoặc DAO và món có trong bảng mục 5: sang mục 4. Còn lại: đánh dấu thiếu món (mục 3).
5. Không có kỹ năng: mua ở Tôn Tiến Bảo như cũ.

## 3. Thiếu món: giữ Q, báo, làm chữ khác
Không huỷ Q, không `Stop`, không để GUI bỏ tích.
- `ModQBang._MarkThieu(chu, m, want, need, why, retryMs)`: ghi `st.thieu[chu.id] = { memo, want, need, why, at, retryMs }`, dọn như nhánh "kẹt 15 phút" (hàng đợi, lastMemo, biến mua...), log 1 dòng: tên chữ, món, số lượng có/cần, chỗ lấy. Chỗ lấy: HAI/DAO ghi tên map, kỹ năng và cấp cần theo bảng mục 5; NAU "tự nấu ăn rồi để vào túi"; TRONG "tự trồng rồi để vào túi"; không ai bán "Tôn Tiến Bảo không bán". Tên món lấy từ memo đã ở mã game, phải truyền qua tham số `raw` của `Log`, không `ToGame` lần nữa.
- `ModQBang._DangThieu(c, list, nowMs)`: đọc trong vòng chọn chữ của `StepInner`, bỏ qua chữ đang thiếu như bỏ qua `st.stuck`. Xoá dấu thiếu khi: Q không còn / XONG / hỏng / memo đổi; túi đã đủ món (đếm tối đa 5 s một lần, log "đã có món, quay lại trả Q"); `C.HuyNguyenLieu` đang tích; đồng hồ lùi; hoặc có `retryMs` và đã qua `retryMs` và `C.TuHai` đang bật. Đang thiếu loại HAI/DAO mà Sandy vừa bật `C.TuHai` (lúc đánh dấu còn tắt) thì cũng xoá để thử ngay.
- Không còn chữ nào làm được mà còn chữ thiếu món: **không Stop**. Tắt tự đánh, về đứng trong thành bang, trả `QB_CHO_MON_<id chữ>`, log danh sách món đang chờ 5 phút một lần. Nếu đồng thời có chữ đang chờ/nghỉ thì chữ đó vẫn phải được thử lại đúng hạn như hiện nay.
- `KHONG_AI_BAN` (cả `Tim` lẫn `BuyAtAim`) chuyển sang `_MarkThieu`, không dừng nữa. Các mã `HET_TIEN`, `TUI_DAY`, `MUA_KHONG_TANG_TUI`, `KHONG_MO_DUOC_SHOP`, `TIM_MUA_THUONG_HOI_LAM_TAY` giữ nguyên là dừng.
- Xoá `st.thieu` ở chỗ đang xoá `st.stuck` (tích lại, `Reset`) và khi nạp lại module.

## 4. Tự hái / đào (tuỳ chọn, mặc định TẮT)
`C.TuHai` (nil thì false).

`mod_ky_nang_song.lua`: cho `StepKhoangDuoc(nowMs, job)` nhận thêm `job` (nil = chạy y hệt hiện nay). `job = { map, abil, type, pts }` thay cho `C.MapId`, `C.KhaiKhoang`/`C.HaiDuoc`, `C.DungIm` (coi là false), `C.HerbType` và danh sách điểm (chỉ `job.pts`, không trộn điểm tự học; vòng tuần tra lập lại khi job đổi, không chỉ khi map đổi). Bọc hợp lệ của job: đúng kỹ năng (`n.abil == job.abil`, hoặc `n.abil < 0`) **và** `n.type == job.type`. Giữ các bước có sẵn: chống kẹt thu thập, tự vệ, túi đầy, tinh lực, xuống ngựa, nhiều tài khoản cùng bãi. Thêm:
- `ModKyNangSong.StepQuest(nowMs, job)`: gọi `StepKhoangDuoc(nowMs, job)`, trả chuỗi trạng thái.
- `ModKyNangSong.StopQuest()`: bỏ bọc đang nhắm, nhả chỗ đã giữ, tắt tự đánh nếu tự vệ đang bật, xoá vòng tuần tra của job. Chạy Kỹ năng sống bình thường sau đó không được dính job cũ.
- `ModKyNangSong.HasSkill(defineId)` bọc `HasLifeSkill` (true/false/nil).
Không đọc được cấp kỹ năng bằng Lua (`Player:GetAbilityInfo` không trả kết quả), nên phát hiện thiếu cấp bằng cách thu hụt.

`mod_q_bang.lua`, `ModQBang._StepHai(chu, m, want, need, rec, nowMs)`:
- Chưa học kỹ năng (`HasSkill` = false): `_MarkThieu` lý do "chưa học <kỹ năng>", thử lại sau 5 phút. nil: chờ, trả `HAI_CHO_DOC_KY_NANG`, quá 20 s thì coi như có.
- Đang ở thành bang, Tiền Trang hoặc map khác thì phải ra được ngoài: kiểm `GAutoAdapter.GoToMap` có đi qua móc `GAutoAdapter.LeaveScene` không; nếu không thì dùng `GAutoAdapter.MoveTo(x, y, scene, ...)` tới điểm đầu của job cho tới khi đúng map.
- Đúng map: gọi `StepQuest`, trả `HAI_<trạng thái>`. Trong lúc hái phải cập nhật `st.memoAt` để luật kẹt 15 phút không cắt ngang; thay bằng giới hạn riêng: 20 phút kể từ lúc tới map mà chưa đủ món thì `_MarkThieu`, thử lại sau 30 phút.
- Đủ món: `StopQuest` rồi `_ReturnWithEnoughItems`.
- Thu hụt từ 4 bọc liên tiếp (`Gather.noStart`, tính từ lúc bắt đầu job): `_MarkThieu` "có thể chưa đủ cấp <kỹ năng> <cấp>", thử lại sau 30 phút.
- Nhặt được 5 bọc (tính từ lúc bắt đầu job) mà số món trong túi không tăng: `_MarkThieu` "mã loại cây không khớp", log `DiagTrippers`, thử lại sau 30 phút.
- `KNS_CHO_TINH_LUC`: `_MarkThieu` "hết tinh lực", thử lại sau 30 phút. `KNS_TUI_DAY`: `Stop("TUI_DAY")`. `KNS_KET_CUNG` không được để thành dừng cả Q bang: `_MarkThieu`, thử lại sau 30 phút.
- Mỗi 60 s không thấy bọc đúng loại thì log `DiagTrippers` một dòng để đối chiếu mã.
- Gọi `StopQuest` ở mọi đường thoát: đổi chữ, Q XONG, Stop, tắt Q bang, đánh dấu thiếu.

## 5. Bảng món hái / đào
Ghi thành `ModQBang.BAI_HAI` theo tên món (so bằng `U().ToGame(ten)` với tên trong memo). Cột: mã loại | tên | map | cấp cần | điểm. Mã loại < 100 là Khai khoáng (abil 7), từ 100 là Hái dược (abil 8). Chép đủ mọi điểm.

- 106 | Cam Thảo | 24 | 3 | 107,204 93,185 98,165 116,175 137,212 121,227 123,257 133,278 91,280 72,277 41,200 65,137 82,118 106,100 136,111 152,129 171,125 190,111 210,114 214,90 245,104 256,84 257,128 260,166 268,195 253,223 228,247 201,228 216,199 178,75
- 107 | Kim Ngân Hoa | 24 | 3 | 67,268 68,242 67,222 45,231 40,202 71,162 59,145 74,128 87,144 115,152 111,172
- 108 | Hoàng Cầm | 18 | 3 | 221,217 202,224 190,210 176,229 144,260 59,274 43,248 64,152 82,157 82,124 72,106 89,99 100,66 120,62 135,44 170,45 216,57 216,81 273,102 268,141 265,171 247,194 232,165 266,234 49,105 85,50
- 111 | Đỗ Trọng | 31 | 4 | 41,253 54,269 75,258 93,255 111,274 120,244 153,253 165,272 190,270 210,275 239,279 237,258 268,272 227,215 239,200 264,185 221,174 197,165 185,186 154,201 140,167 121,181 105,168 100,144 72,164 49,161 53,194 57,214 78,198 101,195
- 112 | Thương Thuật | 31 | 5 | 108,160 96,143 117,133 137,143 156,151 174,121 188,93 193,75 207,94 232,87 260,114 255,163 236,160 196,164 151,98 126,109 102,116 74,107 61,91 69,162 52,182 58,214 94,197 72,251
- 113 | Phục Linh | 31 | 5 | 159,213 184,200 199,172 223,167 246,168 262,131 225,204 207,228 162,150 138,150 119,202 71,205 61,260 115,268 164,93 185,70
- 114 | Phòng Phong | 25 | 5 | 265,176 272,202 240,188 229,203 251,231 276,251 227,279 194,272 161,214 141,212 139,175 155,166 141,151 179,132 194,148 56,47
- 115 | Hương Nhu | 25 | 6 | 63,48 85,69 110,60 152,47 141,112 173,133 205,101 219,156 205,188 247,218 232,241 258,177 281,144 263,119 276,40 86,109 54,95 52,128 110,164 115,195 142,227 70,195
- 116 | Hoàng Liên | 25 | 6 | 126,63 97,51 81,96 50,117 66,160 112,207 132,229 131,277 163,269 202,260 215,220 255,226 248,263 259,184 249,161 180,152 94,270 35,58
- 117 | Đương Qui | 19 | 6 | 242,61 111,64 86,49 82,70 64,68 66,121 54,135 50,153 58,188 105,186 142,262 172,255 182,225
- 118 | Quế Tâm | 19 | 7 | 184,220 181,191 144,167 170,122 190,139 211,101 212,80 245,89 262,98 255,124 236,119 263,161 238,183 165,85 104,52 67,122
- 119 | Hương Phụ | 19 | 7 | 241,81 234,61 258,63 200,116 162,138 136,144 106,142 84,131 67,139 103,188 87,201 164,218 182,223 143,260 239,240 255,158 59,71
- 120 | Hoắc Hương | 32 | 7 | 191,209 226,215 248,212 262,190 280,176 257,143 239,146 228,130 259,96 273,108 266,75 205,84 180,89 155,100 153,69 154,42 105,54 240,187 270,232 252,251 244,276 181,267
- 121 | Hồi Thần Thảo | 32 | 8 | 112,57 98,81 130,80 171,65 138,36 81,114 71,144 91,166 113,156 123,141 115,184 116,203 170,187 226,208 247,212 267,191 271,232 250,252 218,240 198,259 154,259 58,212 50,173 241,130
- 122 | Thủ Ô | 32 | 8 | 237,207 251,180 270,120 263,66 190,134 177,182 165,196 143,212 160,223 114,193 110,170 88,145 80,119 36,180 157,94 139,57 109,45
- 123 | Đông Trùng Hạ Thảo | 26 | 9 | 255,117 200,57 178,43 139,62 98,50 73,55 52,72 61,94 42,98 41,122 58,151 79,143 81,171 65,185 84,192 70,212 45,216 37,183 71,244 69,264 94,279 100,251 126,262 130,235 153,280 181,273 199,276 196,249
- 124 | Long Quì Tử | 26 | 10 | 212,247 207,228 225,211 232,231 269,203 241,163 245,114 176,132 178,162 123,113 106,133 93,154 80,138 54,146 84,182 103,205 91,223 128,221 148,242 168,234 156,272 123,263 93,265 63,268 44,268 58,248 55,205 53,87 54,68 79,68 101,55 198,56 218,38 261,39
- 5 | Kim Khoáng Thạch | 31 | 5 | 183,71 205,89 212,119 242,133 244,100 248,65 279,108 268,156 280,195 272,224 246,238 218,243 192,209 226,190 167,147 163,93 153,63 113,61 90,85 72,119 40,106 34,72 36,41 128,98 48,158 90,200 61,224 59,257 87,269 124,277 151,265 177,278 234,284 267,285 282,259
- 6 | Huyền Thiết Khoáng Thạch | 25 | 6 | 35,54 34,97 68,119 46,142 95,163 141,169 132,199 95,213 65,208 32,225 133,287 192,279 238,282 275,264 255,236 223,238 181,218 196,186 209,153 221,128 230,177 262,160 285,137 269,109 265,76 245,55 268,38 211,63 147,51 117,46 125,79 93,97 80,48 160,107 141,133 170,155
- 7 | Thủy Tinh Khoáng Thạch | 19 | 7 | 89,104 111,130 63,159 69,210 59,240 103,225 140,227 168,216 138,191 206,188 231,173 259,182 221,140 216,105 210,76 184,60 149,59 67,71 247,97 122,268
- 8 | Phỉ Thúy Khoáng Thạch | 32 | 8 | 182,266 177,238 194,212 216,248 276,231 264,190 270,133 226,129 231,101 189,97 171,131 152,109 125,136 80,132 54,112 37,81 55,53 87,75 126,72 119,35 159,36 165,66 266,61 202,167 151,182 125,213 142,247 108,268 57,185 88,168
- 9 | Chấn Vũ Khoáng Thạch | 26 | 9 | 284,274 258,284 223,286 219,252 212,220 181,233 161,256 130,264 99,258 71,246 47,263 43,232 69,204 103,215 132,196 153,172 130,154 108,132 92,165 46,148 56,101 97,70 144,58 189,43 240,59 253,94 251,123 275,144 281,109 283,68 271,40 209,133 199,168 182,198 146,225 141,114 50,37

Tên map: 18 Nhạn Nam, 19 Nhạn Bắc, 24 Nhĩ Hải, 25 Thương Sơn, 26 Thạch Lâm, 31 Long Tuyền, 32 Võ Di.

## 6. Q câu thơ (600013): thử tới khi đúng
Server gốc `ecity_0301poemcomplete.lua`: nói NPC giao Q, bấm dòng tên Q (script 600013, lựa chọn 0) thì hiện câu hỏi và 3 đáp án là các dòng script 600013, lựa chọn 1-3. Sai thì không mất Q, lần sau NPC hỏi câu khác. Đúng thì biến 0 của Q = 1 (XONG).
- `ModQBang._DapTho(chu, m, nowMs)`: gọi khi `m.id == 600013` hoặc `m.sub == "DOI_THO"` hoặc memo bắt đầu "đáp đúng" / "trả lời đúng", ở đầu `H.KyThuat` và thay cho chỗ "đáp đúng" đang vào `Tim` ở các chữ khác. Không bao giờ đi mua.
- Ô `C.HuyNguyenLieu` đang tích thì huỷ như nhãn của ô ("Tìm / Đáp đúng").
- Mỗi lượt dùng `AtGiver`: mở NPC, bấm dòng tên Q, đọc câu hỏi (các dòng chữ không bấm được) và các đáp án, bấm 1 đáp án, chờ tối đa 3 s xem Q XONG chưa, đóng hội thoại. Chưa xong thì nhịp sau làm lượt mới. Không giới hạn số lượt.
- Đáp án = dòng có `o.script == 600013` (hoặc bằng `m.id` nếu m.id thuộc Q câu thơ) và `o.opt` từ 1 đến 6. **Không bấm dòng của script khác.** Đây là câu hỏi của Q, không liên quan câu hỏi chống treo máy: nhánh phát hiện chống treo máy giữ nguyên và không được trả lời ở đó.
- Nhớ trong `st.tho` theo chữ câu hỏi: đáp án đã sai thì không chọn lại, đáp án đã đúng thì chọn ngay; chưa biết thì chọn ngẫu nhiên trong số còn lại. Đã sai hết thì xoá trí nhớ của câu đó.
- Không thấy đáp án: log đủ các dòng hội thoại (`LogOptions`), 3 lượt liền như vậy thì đánh dấu chữ này kẹt như luật 15 phút và làm chữ khác.
- Log mỗi lượt: số lượt, đáp án đã chọn, đúng/sai.

## 7. GUI (`MainForm.cs`)
- Ô mới `_cboxQBTuHai`: "Tự hái / đào nguyên liệu Q bang (khi đủ kỹ năng)", mặc định không tích, thêm bằng `_pnlQBDetail.Controls.Add` **sau** lệnh AddRange cuối cùng của khung này (thứ tự ô trong .ini). Đặt vào khoảng trống giữa hàng `yb + 96` và `yBtn`, không đè nhãn nào; nếu không đủ chỗ thì dời các nút xuống. Tooltip: đủ kỹ năng thì tự tới bãi hái thuốc / đào khoáng; không đủ thì giữ Q, báo tên món và làm chữ khác; món nấu ăn, trồng trọt vẫn làm tay.
- Nối như `_cboxQBTuMua`: trường `QBTuHai` (mặc định false), lưu, đọc `GetB(map, _cboxQBTuHai, false)`, và `c.TuHai = ` trong chuỗi Lua cấu hình.
- Sửa tooltip ô Hủy Q Bang Nguyên Liệu: có sẵn món trong túi thì trả Q, không thì huỷ mọi Q "Tìm…" / "Đáp đúng…" thay vì mua, hái hay trả lời; huỷ làm số vòng của chữ đó về 0.

## 8. Changelog
Thêm mục `### 45y. [QB-17]` vào cuối `SUA_LOI/THAY_DOI_VA_SUA_LOI.md`: nguyên nhân, đã sửa gì, chưa kiểm tra gì. Giữ CRLF.

## 9. Bổ sung vòng 2 (16/12 14:06, Sandy): mua theo toạ độ ghi trong Q, và không đủ ngân lượng

Sandy: "Q nguyên liệu có 1 số có ghi rõ là tới lạc dương tô châu hay đại lý tọa độ bao nhiêu để mua, thì vẫn có thể làm được, và đặc biệt lưu ý là số vàng, ko đủ ngân lượng thì log báo về."

### 9.1 Có chỗ mua thì luôn đi mua
Các dạng có thật (log và bảng server gốc):
- `(Có thể đến chỗ #GLạc Dương Thành-Tiệm Cầm Đồ-#RHà Sinh Tài#W#{_INFOAIM95,152,0,Hà Sinh Tài} để mua), giao cho ...`
- `Có thể tại #G Tô Châu Thành Đông thị tìm #RChúc Tam Niệm #W#{_INFOAIM237,168,1,Chúc Tam Niệm} để thu mua.` (tên có dấu cách thừa cuối, phải cắt)
- `Có thể đến #GTiệm vũ khí thành Lạc Dương #RLâm Kim Long#W#{_INFOAIM212,156,0,Lâm Kim Long} để mua`

Yêu cầu cho `_ParseBuySeller` (và `BuyAtAim`):
- Mọi dạng trên đều ra đúng người bán, toạ độ, map, ở mọi chữ, kể cả khi `aim` truyền vào là nil. Lấy INFOAIM trong đoạn trước "giao cho", không lấy toạ độ NPC nhận đồ.
- Không có INFOAIM nhưng có tên thành (Lạc Dương = 0, Tô Châu = 1, Đại Lý = 2) kèm toạ độ dạng `(95, 152)`, `[95,152]` hoặc `95,152` trong đoạn trước "giao cho" và có chữ "mua": dùng toạ độ đó. Không có tên người bán thì nói với NPC gần toạ độ nhất.
- Memo có **cả** chỗ mua lẫn ghi chú "dùng kỹ năng": đi mua, không hái, không đánh dấu thiếu món vì kỹ năng.
- Có người bán nhưng không biết toạ độ (`KHONG_BIET_CHO_NGUOI_BAN`): `_MarkThieu`, không dừng.

### 9.2 Không đủ ngân lượng: báo rõ, giữ Q, làm chữ khác
Áp dụng cho người bán ghi trong Q, Hà Sinh Tài và Tôn Tiến Bảo. Thay cho `Stop("HET_TIEN")` ở các nhánh mua.
- `ModQBang._TienCo()` trả tổng `MONEY + MONEY_JZ`, và từng số (nil nếu không đọc được). `ModQBang._FmtTien(n)`: "a vàng b bạc c đồng" (1 vàng = 100 bạc = 10000 đồng), bỏ phần bằng 0, 0 thì "0 đồng".
- `BuyBooth` trả thêm giá món (`act:GetPrice()` qua pcall; không đọc được hoặc 0 thì nil). Các chỗ gọi hiện có không được hỏng.
- `GetPrice` ở shop NPC chưa kiểm chứng trên Kiếm Long, nên không chặn chỉ vì giá này: vẫn gửi **đúng 1** lệnh mua. Túi không tăng và (giá x số lượng còn thiếu > tiền đang có, hoặc tiền đọc được bằng 0, hoặc game báo không đủ tiền / ngân lượng / bạc) thì kết luận không đủ tiền ngay, không gửi thêm.
- Tiền đọc được bằng 0 trước khi đi: có thể do đang chuyển map (lỗi từng gặp ở Tàng Bảo Đồ), nên phải bằng 0 liên tục 10 s, đứng yên map ít nhất 3 s mới kết luận; trong lúc chờ trả `KIEM_TIEN`.
- Log đúng một dòng: `Q bang: không đủ ngân lượng mua <món> x<số> (cần <X>, có <Y>) - giữ Q, làm chữ khác`. Không biết giá thì ghi "cần ?".
- `_MarkThieu` với lý do tiền, lưu số tiền lúc đó và số cần. `_DangThieu` bỏ dấu khi tiền đã đủ số cần (không biết giá thì khi tiền tăng so với lúc đánh dấu) hoặc khi túi đã có món. Đọc tiền bằng nil/0 thì không kết luận gì. Chỉ còn chữ thiếu tiền thì đứng chờ như mục 3, log danh sách 5 phút một lần có ghi "thiếu ngân lượng".
- Mỗi lần mua được: log thêm giá đọc được và tiền trước / sau, để kiểm chứng `GetPrice`.

### 9.3 Lỗi soát được ở vòng 1 (phải sửa)
`ModQBang._StopHai()` gọi `ModKyNangSong.StopQuest()` vô điều kiện, kể cả khi Q bang không hề đang hái (ô Q bang tắt, `Reset`, `_MarkThieu`...). `StopQuest` xoá `Gather.cur`, `Claim`, `_fixed`, `_def` của Kỹ năng sống thường, nên có thể phá việc đào / hái bình thường của nhân vật. Sửa: chỉ gọi `StopQuest` khi `st.hai` khác nil hoặc `ModKyNangSong.Patrol` đang có `kdJob` (trường hợp Lua nạp lại giữa lúc hái); còn lại không làm gì.

### 9.4 Giữ nguyên
Không sửa phần vòng 1 đã đạt (hái / đào, câu thơ, giữ Q, GUI). `TUI_DAY`, `MUA_KHONG_TANG_TUI` (đủ tiền mà 3 lần không tăng), `KHONG_MO_DUOC_SHOP` vẫn dừng như cũ. Bổ sung mục 45y trong `SUA_LOI/THAY_DOI_VA_SUA_LOI.md` (giữ CRLF) về phần 9. Lua 5.0.1, không thêm `local function` cấp file.
