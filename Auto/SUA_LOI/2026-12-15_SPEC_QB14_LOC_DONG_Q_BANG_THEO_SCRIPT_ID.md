# SPEC QB-14: Q bang lọc dòng và phân loại Q con theo script ID server

- Ngày: 2026-12-15. Phân tích: Claude. Code: agy. File: `lua/modules/mod_q_bang.lua`. Gốc `main` 2910b43.
- Nguồn: `Script.dat` 600002–600049 (đã kiểm chứng với log game KL 12/12: 600024, 600025, 600046).

## 1. Hiện trạng
- Bảng chữ (dòng 52–68) đã có `scriptIds` đúng theo nhánh nhưng **không chỗ nào dùng**. QuocPhong có thêm `ids` trùng nghĩa.
- `IsQuestLine` (khoảng dòng 352) nhận **mọi** dòng 600000–600999 có `opt == -1` hoặc loại 3/10, bất kể nhánh. Nên ở NPC có nhiều nhánh (Trịnh Vô Danh: Xây Dựng + Nghiên Cứu) vẫn có thể bấm nhầm nhánh.
- Phân loại Q con đang dựa vào chữ trong memo (VISCII/TCVN3 dễ lệch).

## 2. Sửa
1. `missionId`: giữ làm chú thích (client không đọc được), đổi thành comment cuối dòng, không phải trường dữ liệu.
2. QuocPhong: gộp `ids` vào `scriptIds`, xoá `ids` và sửa chỗ đọc `chu.ids` (grep `%.ids`).
3. Thêm bảng chặn: `QB_NON_QUEST = { [600045]=true, [600046]=true, [600047]=true, [600048]=true, [600049]=true }` (gián điệp, thu thập bang). `IsBlockedByQ1` trả true cho các id này.
4. `IsQuestLine(o, chu)`: nếu `chu.scriptIds` có, dòng 600xxx chỉ hợp lệ khi `sc` nằm trong `chu.scriptIds`. Không có `chu` thì giữ luật cũ.
5. Thêm `QB_SUB = { [600003]="TIM_KHOANG", [600004]="DIET_TAC_PB", [600005]="GIAO_VU_KHI", [600006]="THU_THAP", [600008]="TIM_CAY", [600009]="HO_TONG", [600010]="GIAO_CAY", [600011]="THU_THAP", [600013]="DOI_THO", [600014]="DIET_SAU", [600015]="GIAO_SACH", [600016]="TIM_CHU", [600018]="TIM_MAM", [600019]="DUOI_AC_BA", [600020]="THU_NO", [600021]="TIM_SO", [600024]="DUA_THU", [600025]="CHI_DIEM", [600026]="CUU_GIA_QUYEN", [600027]="THU_THAP", [600031]="TUAN_LA", [600032]="NOI_CHUYEN", [600033]="NOI_CHUYEN", [600034]="NOI_CHUYEN", [600044]="DANH_TRA", [600036]="TIM_DUNG_CU", [600037]="DUOI_QUAY_ROI", [600038]="TIM_VAT_LIEU", [600039]="DIET_AC_DO", [600041]="TIM_TINH_TUY", [600042]="TIM_HOP_CHAT", [600043]="TIM_VAT_LIEU" }`. Khi đọc sổ Q, nếu `QB_SUB[m.id]` có thì log 1 lần `"Q bang: Q con <id>=<loai>"` và dùng loại này **trước** khi đoán theo chữ. Các nhánh đang chạy được theo chữ thì giữ đường cũ làm dự phòng; không viết lại logic từng loại trong spec này.

## 3. Check test (Claude)
- Mock menu Trịnh Vô Danh có dòng 600036 (Xây Dựng) và 600041 (Nghiên Cứu): chu = NghienCuu ⇒ chỉ nhận 600041.
- Mock dòng `600046/4` và `600045/-1` ⇒ bị chặn.
- Mock sổ Q có id 600025 ⇒ log "CHI_DIEM", không cần đọc memo.
- Lua 5.0.1 biên dịch trong game.
