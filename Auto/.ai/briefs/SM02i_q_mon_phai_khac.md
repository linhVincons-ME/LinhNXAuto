# SM-02i: Q Sư Môn yêu cầu tới MÔN PHÁI KHÁC (Mộ Dung...) mà Auto lại chạy trong phái của mình

Lua 5.0.1: không #, %, gmatch/match, ..., s:method(), backslash trong chuỗi. Không chạy terminal, không commit. Báo cáo: .ai/briefs/SM02i_bao_cao.md. Changelog viết vào .ai/briefs/SM02i_changelog.md (mục 46y).

## Log 20/12 (ZzHàNhizZ, Tinh Túc, map phái 16)
A) 10:07:15 "[SM] Q mới loại=4 script=229007 v5=162 v6=200 memo=Các hạ đi tìm #YMộ Dung Thùy#W ở phái #GMộ Dung#W #{_INFOAIM69, 109, 284, Mộ Dung Thùy}, ông ấy sẽ dẫn các hạ đi khiêu chiến Thủy các phó bổn."
   Auto KHÔNG đi map 284, mà nói NPC phó bản của phái mình (227901, Ngũ Thần Động) 2 lần, không thấy dòng => hủy Q (FB_KHONG_THAY_DONG) và chờ 15 phút. SAI.
B) 11:54:53 "[SM] Q mới loại=6 v6=40004508 memo=... tìm 5 #G#aB{_INFORESOURCE1060,40004508}#uKhôi Giáp Thất Lạc#u#aE #Wtại#Y Mộ Dung#W." => log "thu thap ... tai map 16" (map phái mình) và bấm điểm Tinh Túc (589/590/591) mãi không được. SAI: phải sang map Mộ Dung (284).
Kiếm Long có thêm phái Mộ Dung (map 284) mà server TLBB không có, và giao Q của phái khác cho nhân vật.

## Quy tắc chung (áp cho MỌI loại Q 1..9)
1. Nếu memo có _INFOAIM x,y,scene[,tên] với scene >= 0 thì ĐÍCH = (x,y,scene) đó, tên NPC = tên trong INFOAIM. Tuyệt đối không thay bằng map phái mình. Dùng KLQuest.AllAims nếu có nhiều điểm.
2. Nếu memo có "tại #Y<tên map>#W" (hoặc "ở phái #G<tên phái>#W") thì tìm scene theo tên trong TOÀN BỘ danh sách map (KLMapGraph.Scenes và KLQuest.SceneName(id) cho mọi id có trong KLMapGraph.Scenes, cộng thêm 284), so bỏ dấu, chữ thường, bỏ số cuối, chấp nhận chứa nhau ("Mộ Dung" khớp "Mộ Dung Sơn Trang"...). Không chỉ 9 map phái 9..17.
3. Chỉ khi memo KHÔNG nêu nơi nào mới dùng map phái mình / bảng SECT như cũ.
4. Nêu nơi mà không tìm ra scene: KHÔNG chạy về phái mình; log "[SM] khong ro map '<tên>'" rồi AbandonOrStop với lý do KHONG_RO_MAP (theo ô "Hủy Q không làm được").
5. Log 1 dòng mỗi Q: "[SM] dich: map <sc> (<nguồn: INFOAIM|tai-ten|mac-dinh>) x,y".

## Loại 4 / 8 (phó bản)
- Có INFOAIM: đi tới (x,y,scene) qua GAutoAdapter.MoveTo, nói chuyện NPC có tên trong INFOAIM (dùng SafeTalk/TalkAt bản 46s), rồi bấm dòng loại 10 (vào/khiêu chiến phó bản) giống như đang làm với NPC phó bản phái mình. Không dùng SECT_BY_SC[sect].fb khi có INFOAIM.
- Không thấy dòng loại 10: log đủ các dòng NPC (script/opt/text) như hiện tại, thử lại 1 lần sau 5 s, rồi mới hủy.
- Sau khi bấm dòng: giữ logic chờ Q xong / hủy Q phó bản như cũ (dùng script phó bản lấy từ dòng vừa bấm nếu khác bảng).

## Loại 6 (thu thập)
- Map nhặt theo quy tắc 2 (tìm trong mọi map, có Mộ Dung 284). Không dùng map phái mình khi memo nêu nơi khác.
- Món không có trong GATHER_GP (ví dụ 40004508 Khôi Giáp Thất Lạc): giữ cách tự học d0; khi học được, log rõ "[SM] hoc ma diem thu thap <itemId> = <d0> (map <sc>)" để ghi vào bảng sau.
- Nếu chưa tới map đích thì đi map trước (SM_TT_DI_MAP), KHÔNG quét/bấm điểm R ở map khác.
- Đếm GatherBad theo (itemId, scene) chứ không chỉ itemId.

## Loại 1, 2, 3, 9
- Rà từng hàm WorkType: mọi chỗ "if aim.scene < 0 then aim.scene = sect end", "MoveTo(..., sect, ...)", SECT_BY_SC[sect].area dùng khi memo nêu nơi khác => sửa theo quy tắc chung. Loại 3 (dùng vật phẩm trong vùng): nếu memo nêu map khác thì vùng = INFOAIM/điểm giữa map đó, không dùng area của phái mình.
- Ghi trong báo cáo danh sách từng chỗ đã đổi (file:dòng, trước/sau).

## Đi map Mộ Dung
- Kiểm KLMapGraph có scene 284 và có đường tới không (GAutoAdapter.FindPathBetweenMaps(1, 284) logic). Nếu không có: Dịch trạm "Đi đến các môn phái" thường có dòng "Môn Phái - Mộ Dung": thêm [284] vào GAutoAdapter.MON_PHAI với name = "" (chưa biết NPC ở Mộ Dung), short = "Mộ Dung", dtOpt = nil (bấm theo chữ), x,y = 0 => chỉ dùng cạnh chiều thành -> Mộ Dung, không tạo cạnh Mộ Dung -> thành khi name rỗng. Nếu không chắc thì KHÔNG sửa gauto_adapter, chỉ ghi đề xuất trong báo cáo; MoveTo vẫn có đường game (AutoRunToTarget có scene) làm dự phòng.

## Kiểm
Cú pháp Lua 5.0 các file đã sửa.

## Phạm vi file (bắt buộc)
- Chỉ được sửa: lua/modules/mod_su_mon.lua; nếu thật cần: lua/modules/kl_quest.lua, lua/gauto_adapter.lua.
- Được tạo: .ai/briefs/SM02i_bao_cao.md, .ai/briefs/SM02i_changelog.md.
- KHÔNG sửa bất kỳ file nào khác (đặc biệt SUA_LOI/*, kl3d_ui_helpers.lua, kl3d_auto_main.lua, mod_q12_to_chau.lua, src/*): đang có việc dở của người khác.
- Đổi ModSuMon.VER thành "SM-02i (20/12)".
