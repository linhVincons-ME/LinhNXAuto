# SM-02e: Q Sư Môn loại 6 (thu thập 5 món) = NHẶT vật phẩm trên map phái, theo iAuto

Changelog: 46t (cuối SUA_LOI/THAY_DOI_VA_SUA_LOI.md). Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi. Không chạy terminal, không commit. Chỉ sửa lua/modules/mod_su_mon.lua (và thêm hàm nhỏ trong lua/kl3d_ui_helpers.lua nếu cần). Báo cáo: .ai/briefs/SM02e_bao_cao.md.

## Vì sao
Log 19/12 16:30: "[SM] Q mới loại=6 script=229007 v6=40003022 memo=Các hạ hãy đi xem xung quanh, giúp ta tìm 5 #G#aB{_INFORESOURCE1060,40003022}#uVõ Đương Thủ Ô#u #G#Wtại#Y Núi Võ Đương#W. ... điểm Nhắc nhở màu vàng". Sandy: loại này phải chạy trong map phái để NHẶT, làm giống y iAuto.
WorkType6 hiện tại (mod_su_mon.lua ~1184-1224) gọi Q.Fight đánh quái => SAI. Bỏ đánh quái cho loại 6.

## iAuto làm thế nào (Class106.method_428, nhánh String_14 == "TimDo")
- Nhận diện: memo bỏ dấu chứa "timvathuthap" / "diemnhacnhomauvang" / "timdiemchidanmauvang" / "timduocdiemnhacnhomauvang" / "timdiemchithimauvang" => chế độ TimDo; tên vật = phần sau "#G", bỏ mã.
- Mỗi lượt:
  1. Không ở map phái => đi về NPC giao Q (method_434).
  2. Trong danh sách vật thể quanh mình, lấy vật có TÊN trùng tên vật phẩm (so không dấu), chưa nằm trong danh sách bỏ, gần nhất.
  3. Có: nếu cùng 1 vật quá 15 s mà chưa nhặt được => cho vào danh sách bỏ. Chạy tới cách <= 3; đang cưỡi ngựa thì xuống ngựa; rồi bấm vật đó (lệnh 106 = như bấm chuột vào vật).
  4. Không thấy vật nào: chưa cưỡi ngựa và bật dùng ngựa => lên ngựa; ngược lại chạy tới 1 điểm NGẪU NHIÊN trong danh sách điểm tuần tra của map (method_422).
  5. Không đánh quái.
  6. Đủ 5 món (Variable(i,0)==1 / đủ trong túi) => về trả Q.

## Làm trong Auto (dùng Core có sẵn, không đổi DLL)
Core có KL3D_ListTrippers() trả "sid,kind,x,y,abil,d0,...,d7;" (kind R = điểm tài nguyên / GrowPoint, I = bọc rơi; d0..d7 = 8 số int đầu của bản ghi GrowPoint, d0 thường là mã loại) và KL3D_TripperActive(sid) = bấm vào vật (giống KL3DUI.LootBoxStep ở kl3d_ui_helpers.lua ~1846). Core KHÔNG trả tên vật => thay "so tên" của iAuto bằng HỌC mã loại d0:

1. Map cần nhặt: lấy chữ giữa "#Y" và "#W" sau chữ "tại" trong memo (ví dụ "Núi Võ Đương"), so (bỏ dấu, chữ thường, bỏ số cuối) với KLQuest.SceneName(sc) của 9 map phái 9..17; trùng => map đó. Không đọc được => map phái của mình (sect). Log 1 lần: "[SM] thu thap <tên vật> x5 tai map <sc>".
2. Chưa ở map đó => GAutoAdapter.MoveTo tới điểm giữa vùng đầu tiên của SECT_BY_SC[map].area (hoặc NPC giao Q nếu là map mình) như các loại khác.
3. Ở map đó: đọc KL3D_ListTrippers, chỉ lấy kind == "R". Lần đầu vào map, log 1 lần toàn bộ danh sách R (sid, x, y, abil, d0, d1) để sau này điền bảng mã.
   Bảng nhớ ModSuMon.GatherType[itemId] = d0 tốt (lưu trong ModSuMon, sống qua các Q) và ModSuMon.GatherBad[itemId][d0] = true.
   Chọn ứng viên: nếu đã biết GatherType[itemId] thì chỉ lấy R có d0 đó; chưa biết thì lấy R có d0 KHÔNG nằm trong GatherBad[itemId] và abil <= 0 (điểm tài nguyên kỹ năng sống có abil > 0, bỏ). Bỏ sid trong qs.gBadSid. Lấy cái gần nhất.
4. Có ứng viên: giống iAuto: theo dõi sid đang nhắm, quá 15 s chưa nhặt được thì qs.gBadSid[sid] = true. Cách > 2.5 thì chạy tới (AutoRunToTarget / GAutoAdapter.MoveTo cùng map, tối đa 1 lệnh/1.5 s). Tới nơi: đang cưỡi thì xuống ngựa (GAutoAdapter.Ride(false)), rồi KL3D_TripperActive(tostring(sid)), ghi qs.gPick = {sid, d0, cnt trước khi bấm, lúc bấm}. "BUSY" = đang thao tác, chờ.
   Sau khi bấm 8 s: số món trong túi (CountBagByDefId(v6)) tăng => GatherType[itemId] = d0, log "[SM] hoc ma diem thu thap <itemId> = d0". Không tăng => đếm miss theo d0; 2 lần miss liên tiếp trên 2 sid khác nhau cùng d0 (và GatherType chưa biết) => GatherBad[itemId][d0] = true, log.
   Trong lúc đang chờ thu thập (action state 8 hoặc vừa bấm < 8 s) thì không làm gì khác.
5. Không có ứng viên: lên ngựa nếu đang bật cưỡi ngựa trong Auto, rồi chạy tới 1 điểm ngẫu nhiên (math.random) trong các vùng SECT_BY_SC[map].area (điểm ngẫu nhiên trong hình chữ nhật). Tới nơi (<= 4) hoặc 30 s thì chọn điểm khác. Không đánh quái, không bật auto train.
6. Đủ 5 món hoặc m.done => ReturnQuest như cũ. Giữ giới hạn 20 phút không tăng món => hủy/dừng như cũ.
7. Trạng thái trả về: "SM_TT_DI_MAP", "SM_TT_TIM", "SM_TT_TOI", "SM_TT_NHAT", "SM_TT_CHO", "SM_TT_TUAN_TRA". Đảm bảo không có trạng thái nào làm báo động đứng im kêu khi đang chờ thu thập (nếu cần thêm "SM_TT_" vào danh sách bỏ qua trong MainForm.cs IdleWhitelistPrefixes thì GHI RÕ trong báo cáo, KHÔNG sửa MainForm lần này).
8. Bỏ ExtractGatherMob / NM_GATHER_MAP khỏi đường chạy loại 6 (để lại hàm, chú thích "không dùng từ 46t").

## Kiểm
Cú pháp Lua 5.0 file đã sửa. Ghi file:dòng từng chỗ trong báo cáo.
