# Phân tích chi tiết Q Bang Hội, Bảo Tàng Đồ & Q Tô Châu — Ứng dụng vào LinhNXAuto

## 1. Q Bang Hội (8 chữ / 8 nhánh công trình)
Trong server gốc (`Public\Data\Script.dat` và `Public\Data\Script\event\city\`), hệ thống Q Bang gồm **8 nhánh đầy đủ**, mỗi nhánh có 1 script điều phối (`x6000xx`) và các nhiệm vụ con tương ứng:

| Nhánh | Script điều phối | MissionID | Các nhiệm vụ con (`ScriptID`) | Map phụ (nếu có) |
| :--- | :--- | :--- | :--- | :--- |
| **1. Công trình (Công)** | `ecity_0100engineering.lua` (`600002`) | `1105` | `600003` Tìm khoáng, `600004` Diệt tặc, `600005` Giao vũ khí, `600006` Thu thập nguyên liệu (`40003090..40003104`) | `kuangchang.nav` (Khoáng trường) |
| **2. Phát triển (Nông)** | `ecity_0200development.lua` (`600007`) | `1106` | `600008` Tìm cây, `600009` Hộ tống thú, `600010` Giao cây, `600011` Thu thập hạt giống (`40004200..`) | `muchang.nav` (Mục trường) |
| **3. Khoa kỹ (Thư)** | `ecity_0300scitech.lua` (`600012`) | `1107` | `600013` Đối thơ, `600014` Diệt sâu, `600015` Giao sách, `600016` Tìm chữ | - |
| **4. Thị trường (Thương)** | `ecity_0400market.lua` (`600017`) | `1108` | `600018` Tìm mầm, `600019` Đuổi ác bá, `600020` Thu nợ, `600021` Tìm sổ sách | - |
| **5. Khuếch trương (Mở rộng)** | `ecity_0500expand.lua` (`600023`) | `1109` | `600024` Liên lạc hào kiệt, `600025` Chỉ điểm đệ tử, `600026` Cứu gia quyến, `600027` Thu thập bảo thạch | - |
| **6. Quân sự / Quốc phòng** | `ecity_0600military.lua` (`600030`) | `1110` | `600031` Tuần la lệnh, `600032/33/34` Nói chuyện, `600044` (`ecity_0605beatback.lua`) Đánh trả | - |
| **7. Xây dựng (Công địa)** | `ecity_0700construction.lua` (`600035`) | `1111` | `600036` Tìm công cụ, `600037` Đuổi kẻ quấy rối, `600038` Tìm vật liệu, `600039` Diệt ác đồ | - |
| **8. Nghiên cứu** | `ecity_0800research.lua` (`600040`) | `1112` | `600041` Tìm tinh túy nghiên cứu, `600042` Tìm hợp chất, `600043` Tìm vật liệu nghiên cứu | - |

### Ứng dụng cho `LinhNXAuto` (`mod_q_bang.lua`, tham chiếu iAuto)
- iAuto nhận biết loại Q qua tiêu đề/mô tả trong sổ nhiệm vụ rồi rẽ nhánh theo `ScriptID` (`600002..600044`).
- Trong `LinhNXAuto`, `mod_q_bang.lua` đã bắt đầu hỗ trợ khung 8 chữ kiểu iAuto; từ bảng trên có thể **khớp chính xác `MissionID` (`1105..1112`)** và **ID vật phẩm nhiệm vụ** (`40003090..`, `40004200..`) thay vì chỉ dựa vào text tiếng Việt (vốn dễ lệch giữa TCVN3 và UTF-8 ở Kiếm Long 3D).
- Với các nhánh cần vào phụ bản nội bộ bang (`kuangchang.nav`, `muchang.nav`), cần bám đúng `SceneName` + dùng `KL3D_FindNpc`/`TalkNpc` để vào đúng cổng.

---

## 2. Bảo Tàng Đồ (BTD)
- **Chuỗi Script chính**:
  - `event_chengxiongdatu.lua` (`ScriptId = 229020`, `MissionId = 1200`): Nhiệm vụ Trừng Hung Đả Đồ tại NPC Trình Thanh Sương (Đại Lý `002072=\obj\dali\odali_chengxiong.lua`). Vật phẩm nhiệm vụ: `40004000` (num=1); phần thưởng: Bảo Tàng Đồ (`30000000`).
  - `eDynamicNPC_ThiefSoldier.lua` (`ScriptId = 050013`) & `eDynamicNPC_ThiefSoldier_JiangLi.lua` (`ScriptId = 050015`, vật phẩm `30505205`): Tặc Binh / phần thưởng khi đào bảo tàng.
  - `gp_renwu_chengxiongdatu_baoxiang.lua` (`ScriptId = 715031`): Rương bảo tàng (`GrowPoint`).
  - `object_chengxiongdatu_BossMonster.lua` (`807000`) & `object_chengxiongdatu_CorpseMonster.lua` (`807001`): Quái sinh ra khi đào đồ.
  - `event_diaorubaozang.lua` (`ScriptId = 229021`, `MissionId = 702`, `MissionIdPre = 701`, `CopySceneType = FUBEN_BAOZANG`, `LimitMembers = 3`, `CopySceneTotalTime = 6000`): Phó bản **Kho báu** (Tàng Bảo Động) khi đào trúng cổng vào phó bản (cần tối thiểu 3 người).
- **Ứng dụng cho `LinhNXAuto`**:
  - GAutoFree có mode `BTD` tự nhận Q Trừng Hung Đả Đồ (`MissionId = 1200`), chạy tới tọa độ quái mục tiêu, đánh xong trả Q lấy Bảo Tàng Đồ (`30000000`), rồi tự mở túi chuột phải (`DoSubAction`) theo tọa độ ghi trên mô tả bản đồ `30000000` và mở rương (`715031` qua `KL3D_TripperActive`).
  - Cần lưu ý trong Kiếm Long 3D: kiểm tra xem `MissionId` có giữ nguyên `1200` và `30000000` hay không trước khi mở auto BTD tự động đào.

---

## 3. Q Tô Châu (Tân Tam Hoàn: Q1, Q2, Q3)
- **NPC nhận**: Tiền Hoành Vũ (`relation_qianhongyu.lua`).
- **3 ải liên hoàn (`Script.dat`)**:
  1. **Q1 — Hoàng Kim Chi Liên** (`xinsanhuan_1.lua`, `ScriptId = 050220`, `MissionId = 1256`):
     - Bản đồ phó bản: `xuanmuchang.nav` (`xuanmuchang_area.ini`, `xuanmuchang_monster.ini`), `FUBEN_HUANGJINZHILIAN`, tối thiểu `LimitMembers = 3`.
     - Vật phẩm nhiệm vụ: `40004453` (Hoàng Kim Chi Liên), `40004460` (Thư của Hà Duyệt). Quái nhỏ: `13000..13009`.
  2. **Q2 — Huyền Phật Châu** (`xinsanhuan_2.lua`, `ScriptId = 050221`, `MissionId = 1257`):
     - Bản đồ phó bản: `dumuchang.nav`, `FUBEN_XUANFOUZHU`, `LimitMembers = 3`.
     - Vật phẩm: `40004454` (Huyền Phật Châu), `40004455..40004459` (Ngũ hành Âm Ma Châu).
  3. **Q3 — Dung Nham Chi Địa** (`xinsanhuan_3.lua`, `ScriptId = 050222`, `MissionId = 1258`):
     - Bản đồ phó bản: `huomuchang.nav`, `FUBEN_RONGYANZHIDI`, `LimitMembers = 3`.
- **Ứng dụng cho `LinhNXAuto` (tham chiếu GAutoFree `pathpoints.txt` `[Q1TOCHAU]`, `[Q2TOCHAU]`)**:
  - Có thể kết hợp danh sách waypoint `[Q1TOCHAU]` / `[Q2TOCHAU]` sẵn có trong `GAuto_Auto_Full\pathpoints.txt` với đúng `ScriptID` (`050220`, `050221`, `050222`) và `MissionID` (`1256`, `1257`, `1258`) để làm module Q1-Q2-Q3 Tô Châu tự động: nhận ở Tiền Hoành Vũ -> vào phó bản khi đủ `>= 3` người -> di chuyển theo waypoint -> đánh hết quái/boss -> thoát phó bản trả Q.
