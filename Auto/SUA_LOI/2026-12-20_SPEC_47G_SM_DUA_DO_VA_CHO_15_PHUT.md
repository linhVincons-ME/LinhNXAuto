# 47g: Sư Môn loại 2 đưa đồ bấm không ăn + "kẹt map" lúc chờ 15 phút (20/12/2026)

## Hiện tượng (Sandy 20:44: "tài khoản Hà Nhi kẹt map và lỗi q")
ZzHàNhizZ (Tinh Túc), log `bin/logs/Auto_2026-12-20.log`:

| Giờ | Việc |
|---|---|
| 20:37:51 | Q loại 2: đưa **Thuẫn Bài Thất Lạc** (v7 = 40004509) cho **Nhan Tra Tán** ở Tô Châu (96,86). |
| 20:37:51 | Không có log "chưa có … đi nhặt", tức là túi **đã có** món. |
| 20:38:25 / 30 / 36 | Nói NPC, dòng `1:229007,-1 Nhiệm vụ sư môn`, bấm. Hộp thoại không đổi. |
| 20:38:41 | Hụt 3 lần → hủy Q (`DUA_THU_HUT`), chờ 15 phút. |
| 20:39:41 → 20:43:42 | Đi về Tinh Túc chờ Q. Mỗi bước di chuyển cách nhau **đúng 60 s** ("Ket tai (96,86)", DT_DI_VONG, DT_DI, DT_MO_OK, DT_CHO_HOI_THOAI), nên trông như kẹt map. |

Lỗi 12:47 (đưa Khôi Giáp cho Tất Thăng) giống y như vậy.

## Nguyên nhân
1. **Bấm dòng Q bằng Core EventRequest với sid NPC có thể sai** (`ClickOption`, mod_su_mon.lua ~448).
   - Loại 2 tìm NPC bằng `NpcFind(npcName, x, y, 10)`, không khớp thì lấy **NPC bất kỳ gần nhất** trong 6 ô (`NpcFind("", …)`). Tô Châu đông NPC, nên dễ gửi sự kiện tới nhầm NPC: server bỏ qua, hộp thoại không đổi.
   - iAuto bấm bằng `QuestFrameOptionClicked(-1, script, opt)` trên hộp thoại đang mở (Class106 33527-33536), không cần sid.
   - Nhận / trả Q ở NPC giao Q vẫn chạy được vì tên NPC lấy từ bảng `GIVER` (đúng tên).
2. **Bước sau khi bấm loại 2 kiểm tra quá sớm.**
   - `Log("sau bấm dòng Q")` và kiểm `MissionReply_Env` chạy ngay cùng tick với lúc bấm (log 20:38:25 cùng giây), nên chưa thấy được phản hồi của server.
   - `ReturnQuest` thì kiểm `MissionReply_Env` sau Continue / Complete.
3. **Chờ 15 phút chỉ cho đi 1 bước mỗi 60 s** (`Accept`, ~1026-1031).
   - Ngoài 60 s đó thì trả `SM_CHO_15_PHUT` mà không gọi MoveTo. Mỗi 60 s chỉ gọi `TalkGiver`, tức `MoveTo` đúng 1 lần.
   - Nhân vật đứng giữa đường cả phút, có lúc đứng giữa hộp thoại dịch trạm (DT_CHO_HOI_THOAI).

## Sửa (chỉ lua/modules/mod_su_mon.lua, VER "SM-08 (20/12)")
### A. Loại 2 / 7 bấm như iAuto
Trong `WorkType2`:
- Tìm NPC theo thứ tự:
  1. `NpcFind(npcName, …, 10)`;
  2. `NpcFind(U().ToGame(ExtractTag(m.memo, "#R", "#W")), …, 10)`;
  3. nếu cả hai đều không thấy thì `npc = nil`. **Không** lấy NPC bất kỳ gần nhất.
- Log 1 lần mỗi Q: `"loại 2: NPC đích sid=… tên=…"` (hoặc "không tìm thấy NPC theo tên, bấm qua hộp thoại").
- Lần nói thứ 2 trở đi (`qs.talkTries >= 1`), hoặc khi `npc == nil`: bấm bằng `U().NpcClick(o.i, o.script, o.opt)` (QuestFrameOptionClicked), không qua `ClickOption` / EventRequest. Viết hàm nhỏ `ClickWhereOptDirect(pred)` giống `ClickWhereOpt` nhưng gọi `NpcClick`.
- Queue sau khi bấm:
  1. (bước trống, chờ 1 s cho server trả lời);
  2. log `"sau bấm dòng Q: " .. Q.OptionsText()`, cùng trạng thái hiện của `Quest_Env`, `MissionReply_Env` (`U().EnvVisible`);
  3. `QuestFrameMissionContinue(1)`;
  4. `QuestFrameMissionComplete(0)`;
  5. nếu `MissionReply_Env` hiện: log `"khung đặt vật phẩm hiện: cần đặt đồ bằng tay"`, `st.stopReason = "TRA_CAN_DAT_DO"`, STOP (như ReturnQuest);
  6. đóng hộp thoại, `talkTries + 1`.

### B. Chờ 15 phút: vẫn đi tiếp về NPC giao Q
Trong `Accept`, nhánh `st.wait15Until` (còn trong 60 s giữa 2 lần thử):
- Nếu chưa ở map phái (`U().GetScene() ~= sect`) hoặc cách NPC giao Q (`ModSuMon.GIVER[sect]`) quá 8 ô thì gọi `GAutoAdapter.MoveTo(g.x, g.y, sect, nowMs, 3)` mỗi nhịp:
  - `KET_CUNG` → `Stop("KET_CUNG")`;
  - còn lại → trả `"SM_CHO_15_PHUT_VE_" .. tostring(mv)` (giữ tiền tố `SM_CHO_15_PHUT` để GUI miễn kiểm đứng im).
- Đã đứng cạnh NPC thì giữ như cũ (`SM_CHO_15_PHUT`).

## Ngoài phạm vi
- Nếu sau A vẫn không ăn, log bước 2 sẽ cho biết server mở khung gì. Khi đó hỏi Sandy ảnh màn hình lúc tự bấm "Nhiệm vụ sư môn" ở NPC đưa đồ.
- Lua 5.0.1 theo CLAUDE.md. Không build, không commit.
