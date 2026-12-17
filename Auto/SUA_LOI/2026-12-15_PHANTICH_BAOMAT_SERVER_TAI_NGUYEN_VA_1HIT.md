# PHÂN TÍCH BẢO MẬT SERVER TLBB (PHÒNG THỦ): tài nguyên (vàng/KNB/item) & câu hỏi "hook DLL / buff dame 1-shot, 1-hit"

- Ngày: 2026-12-15. Người hỏi: **Sandy** (server cá nhân, mục đích thương mại hóa → cần vá lỗi trước khi mở).
- Phân tích: Claude (chỉ đọc, KHÔNG viết mã khai thác).
- Nguồn đã đọc trực tiếp (máy D:, thư mục REA server):
  - `D:\DevV2\Auto_Free\TLBB Onlie\tlbb.tar\tlbb\tlbb\` — server TLBB gốc.
  - 2 bản kiểm toán có sẵn: `REA_Analysis\BAO_MAT_VA_VAN_HANH_SERVER.md`, `BAO_MAT_CHUYEN_SAU_KINH_TE_VA_DUPE.md`.
  - `Server\Config\AllowableScriptFunc.txt` (whitelist 199 hàm client gọi được), đọc **đủ 199 dòng**.
  - `Server\Server` (ELF 32-bit, **đóng gói UPX** — chỉ đọc được chuỗi tĩnh ngoài gói).
  - Các script Lua server: `commisionshop.lua`, `city0_building5.lua`, `event_exchangeitembymenpaipoint.lua`, `ecaoyun.lua`, `oqianzhuang_yuanbao.lua`, `event_renwulian.lua`, `tulingzhu.lua`, `tudunzhu.lua`, `ExchangeHuaYuanQa.lua`, `GiftCode.lua`, và **5 script tự viết (`myNew`) được mở cho client gọi**: `oloulan_qianhongzhou.lua` (260001), `gem_Do_Displace.lua` (800119), `pet_aohoa.lua` (800124), `ytiancai_dresspain.lua` (830001), `odali_wuhun.lua` (809270).

> **Giới hạn phân tích:** binary `Server/World` bị nén UPX nên tôi không đọc được logic nhị phân (công thức sát thương, kiểm tra cooldown...). Kết luận ở Phần 1 dựa trên **kiến trúc chung của TLBB + bằng chứng gián tiếp** (chuỗi `X_SCRIPT`, `_IMPACT_LIST`, `Skill`, `SkillData_V1.txt`, `Impact.txt` nằm phía server), không phải từ việc đọc mã sát thương. Muốn khẳng định 100% phải giải nén UPX và kiểm tra hàm tính damage — xem "Việc nên làm tiếp" mục N1.

---

## 0. TÓM TẮT CHO SANDY

**Câu hỏi 1 — hook DLL client / buff dame để 1-shot, 1-hit có xảy ra được không?**
→ **Trên kiến trúc server này: KHÔNG, nếu chỉ sửa client.** Sát thương, HP, skill, hiệu ứng (Impact) đều do **binary server tính**, client chỉ gửi "ý định" (đánh target nào, dùng skill nào). Hook vào DLL client (kiểu KL3DAuto.Core) để "nâng damage" chỉ **đổi con số hiển thị trên máy người chơi**, server vẫn tính lại theo bảng chỉ số của chính nó → quái/người vẫn trừ máu thật theo công thức server. **Danh sách 199 hàm client được phép gọi (`AllowableScriptFunc.txt`) KHÔNG có bất kỳ hàm nào nhận giá trị sát thương/HP** — nên client không có đường hợp lệ nào "ra lệnh gây X damage".
→ **Nhưng** có 4 đường vòng vẫn tạo ra "mạnh bất thường / 1-hit" mà bạn phải khoá — xem Phần 1.B. Quan trọng nhất: **tăng tốc độ đánh (speed/attack-rate) và trang bị lậu từ lỗi dupe** — đó mới là rủi ro thật, không phải "sửa số damage".

**Câu hỏi 2 — tài nguyên (vàng, KNB, item):**
→ Rủi ro **cao và cụ thể**. Server này có **nhiều lỗi logic kinh tế thật**, trong đó tôi xác minh trực tiếp **3 lỗi NGHIÊM TRỌNG chưa có trong bản kiểm toán cũ** (Phần 2.A): nhuộm/nâng thời trang **miễn phí** (830001), và 2 chỗ **cộng item trước khi trừ nguyên liệu** có thể nhân bản. Cộng với các lỗi bản kiểm toán cũ đã nêu (TestNPC phát đồ free, dupe ShareMemory, 494 chỗ trừ đồ không kiểm tra...).
→ **Rà sâu bổ sung (Phần 2.C):** xác nhận 229022 tin giá client gửi lại (đổi đồ/lưu vòng 0 điểm); **dịch chuyển tức thì khi đang chở ngân phiếu** (hơn 20 hàm `Goto*`); `TOPChampion` có nhánh **tự tắt server**; đổi ngọc 800119 trừ tiền mà không chuyển ngọc.

**Việc cần làm trước khi mở server thương mại:** checklist Phần 4.

---

## 1. CÂU HỎI LỚN: "HOOK DLL / BUFF DAME 1-SHOT" — PHÂN TÍCH KIẾN TRÚC

### 1.A. Vì sao sửa client KHÔNG 1-shot được (server authoritative)

TLBB là kiến trúc **server quyết định (server-authoritative)** cho chiến đấu:

1. **Công thức sát thương nằm trong binary server, không nằm ở client.** Bằng chứng gián tiếp trong `Server/Server`: chuỗi `_IMPACT_LIST`, `Skill`, `X_SCRIPT`, đường dẫn `../Public/Data/Script`; và các bảng cấu hình chiến đấu `Public\Config\SkillData_V1.txt`, `Impact.txt`, `ImpactDirectly.txt`, `SkillTemplate_V1.txt`, `SkillBullet.txt` — **đều ở phía server đọc**. Khi bạn bấm skill, client gửi gói "dùng skill id S lên target T"; server tra bảng của chính nó, tính damage từ **chỉ số nhân vật mà server đang giữ**, rồi trừ HP và bắn kết quả về cho mọi client.
2. **Hook client chỉ đổi cái client thấy.** Nếu bạn hook DLL để hiển thị "999999 damage" hay để thanh HP nhân vật trông như bất tử, đó là **giả lập hiển thị**. Server không đọc lại con số đó. Ô nhớ chỉ số (atk/def/hp) trên client là **bản sao** server gửi xuống; sửa nó không làm server tính khác đi.
3. **Không có hàm sát thương trong whitelist.** `AllowableScriptFunc.txt` mở đúng 199 hàm cho client gọi qua gói `XSCRIPT`. Tôi đọc hết: tất cả là hàm **nhiệm vụ/mua bán/thú cưng/khảm ngọc/dịch chuyển** (ví dụ `OnTrade`, `BuyYuanbao`, `OnGemCarve`, `GotoShuHeGuZhen`...). **Không một hàm nào** nhận tham số kiểu "damage", "hp", "kill target". Nghĩa là **không có cửa hợp lệ** để client bảo server "gây sát thương tuỳ ý".

→ **Kết luận:** "buff dame để 1-shot/1-hit bằng cách hook client" là **client-side illusion**, không ăn vào server đúng chuẩn. Đây cũng chính là lý do dự án KiemLongAuto của bạn chọn hướng "gọi đúng hàm game như người chơi" — vì server không tin client về chiến đấu.

### 1.B. 4 đường vòng vẫn tạo "mạnh bất thường / 1-hit" mà PHẢI khoá

Dù không sửa được damage trực tiếp, các đường sau vẫn khiến một tài khoản đánh như "1-hit". Cần kiểm tra/vá:

| # | Đường tấn công | Bản chất | Server này có kiểm chưa? | Cách phòng thủ |
|---|---|---|---|---|
| **B1** | **Speed / attack-rate hack** (gửi gói tấn công nhanh hơn cooldown) | Client gửi gói "đánh" liên tục; nếu server không ép cooldown/khoảng thời gian skill phía server thì DPS tăng gấp nhiều lần → "như 1-hit" | **CHƯA xác minh** (nằm trong binary UPX) | Phải kiểm: server bắt buộc kiểm tra thời gian hồi chiêu & khoảng cách **phía server**, bỏ gói đến sớm. Đây là rủi ro 1-hit thực tế nhất. |
| **B2** | **Trang bị/ngọc/chỉ số lậu từ lỗi dupe kinh tế** | Không sửa damage, mà dùng lỗi ở Phần 2 để **nhân bản trang bị/ngọc top** rồi mặc → mạnh hợp lệ theo mắt server | Có (các lỗi Phần 2 là thật) | Vá toàn bộ lỗi dupe Phần 2. Đây là đường "1-shot" **gián tiếp nhưng khả thi**. |
| **B3** | **Gói skill/param dị dạng** (skill id, target id, số đạn ngoài phạm vi) | Gửi giá trị ngoài bảng để ép server xử lý sai (crash, hiệu ứng nhân đôi) | **CHƯA xác minh** | Server phải validate skill id ∈ bảng, target hợp lệ, cùng scene, trong tầm. Giám sát log map crash. |
| **B4** | **Lạm dụng `LuaFnSendSpecificImpactToUnit` / hàm Impact qua script** | Vài script tự viết tự gửi Impact (hiệu ứng) cho người chơi (xem 830001, 260001 gửi impact 18/148). Nếu có script nào cho client chọn impactId tuỳ ý → có thể tự buff | 5 script `myNew` mở cho client **cần soi kỹ** (Phần 2.A) | Không để tham số do client truyền trở thành impactId/giá trị buff. Hiện 830001/260001 hard-code impactId nên tạm an toàn mặt này. |

> Tóm lại trả lời Sandy: **"hook để sửa số damage" = vô hại với server. Nhưng "đánh nhanh bất thường (B1)" và "mặc đồ nhân bản (B2)" mới là cách người ta thực sự 1-hit trên private server** — và cả hai đều vá được phía server.

---

## 2. TÀI NGUYÊN (VÀNG / KNB / ITEM): LỖI CỤ THỂ

### 2.A. LỖI MỚI tôi xác minh trực tiếp (CHƯA có trong 2 bản kiểm toán cũ)

#### ★ MỚI-1 (NGHIÊM TRỌNG) — Nhuộm/nâng cấp thời trang MIỄN PHÍ: `myNew\event\ytiancai_dresspain.lua` (script 830001, `OnDressPaint`)
- Script này **được mở cho client gọi trực tiếp** (dòng 190 của `AllowableScriptFunc.txt`: `830001 OnDressPaint`).
- Trong hàm có một dòng chốt chặn sai:
  ```
  if 1==1 then
      LuaFnEquipLevelUp( sceneId, selfId, 1, DRESS_POS )
      x830001_NotifyTip( sceneId, selfId, "Nhuộm màu thành công!")
      return
  end
  ```
  `if 1==1 then ... return` **luôn đúng** → thực hiện nâng/nhuộm rồi **return ngay**.
- **Toàn bộ phần bên dưới là code chết:** kiểm tra có "Hồng Diệp Thành" (item 30503140/38000992), `CostMoney(...,50000)`, `LuaFnDelAvailableItem(...)` — **không bao giờ chạy**.
- **Tác động:** người chơi nhuộm/nâng cấp ngoại hình **không mất tiền, không mất nguyên liệu, không kiểm tra điều kiện gì** (chỉ chặn đúng loại trang bị type 16). Nếu `EquipLevelUp` ở đây cũng nâng thuộc tính/cấp của món → có thể nâng cấp item free. Vỡ cả nguồn thu nguyên liệu cash (Hồng Diệp Thành).
- **Cách vá:** bỏ nhánh `if 1==1 then ... return`; khôi phục đúng thứ tự **kiểm tra nguyên liệu → trừ tiền (`CostMoney`) → trừ nguyên liệu có kiểm tra return → mới `EquipLevelUp`**. Đây gần như là một dòng debug bị bỏ quên — cần rà cả thư mục `myNew\` xem còn chỗ `if 1==1`/`if true` nào khác.

#### ★ MỚI-2 (CAO) — Cộng trước, trừ sau trong `myNew\event\ExchangeHuaYuanQa.lua` (script 980001)
- Nhánh key 134/135/136 (đổi Hoa Nguyên lấy trứng/đồ): dòng ~125 `LuaFnTryRecieveItem(...)` (nhận đồ) rồi dòng ~128 mới `LuaFnDelAvailableItem(sceneId,selfId,20502010, needCount)` (trừ nguyên liệu). (Trùng mẫu lỗi mà bản kiểm toán cũ nêu ở file cùng tên nhưng khác đường dẫn — cần xác nhận đây là cùng một file production.)
- **Tác động:** nếu bước trừ nguyên liệu thất bại (item khoá, đang đặt sạp, số lượng vừa thay đổi) mà bước nhận đã chạy → nhận đồ mà không mất nguyên liệu (dupe nhẹ).
- **Cách vá:** kiểm tra đủ nguyên liệu + ô trống **trước**; trừ nguyên liệu **trước** và chỉ nhận đồ khi `LuaFnDelAvailableItem(...) == 1`.

#### ★ MỚI-3 (TRUNG BÌNH) — `gem_Do_Displace.lua` (800119, `Do_Displace`): trừ phù không kiểm tra kết quả
- Có kiểm tra `CostMoney(...) == -1` nhưng **4 lệnh `LuaFnDelAvailableItem` trừ phù (30900104/30900114) không kiểm tra giá trị trả về**. Nếu di chuyển ngọc (`GemEnchasing`) đã xảy ra mà việc trừ phù lệch (ví dụ số phù vừa đổi) → mất cân đối nguyên liệu.
- **Cách vá:** bọc mọi `LuaFnDelAvailableItem` trong `if ... ~= 1 then return/rollback end`, và trừ phù **trước** khi `GemEnchasing`.

#### ★ MỚI-4 (CAO, đã xác nhận ở 2.C) — `event_renwulian.lua` (229022, `ExchangeMissionItemForGoodBadFn`) nhận `needPoint` từ client
- Hàm đổi vật phẩm nhiệm vụ liên hoàn lấy **điểm thiện ác** theo tham số `needPoint` **do client truyền vào** (whitelist dòng 71 `229022 ...Fn`). Chỉ chặn `needPoint < 0`, rồi so `goodbadValue < needPoint` và trừ đúng `needPoint`.
- **Nghi vấn:** nếu `needPoint` không được server đối chiếu lại với "giá đúng" của vật phẩm trong bảng nhiệm vụ, client có thể gửi `needPoint` nhỏ để **đổi đồ giá rẻ bất thường**. Cần xác nhận server có kẹp `needPoint` theo bảng hay không (giống `229009` dưới đây dùng hằng số 400 cố định — an toàn hơn).
- Đối chiếu: `229009 ExchangeItemBymenpaipointFn` cũng nhận `needPoint` nhưng **bỏ qua nó**, dùng cố định `400` điểm môn phái và trừ 400 — mẫu này **đúng/an toàn**. `229022` nên sửa theo cùng nguyên tắc: **không tin tham số giá trị do client gửi**.

> Nguyên tắc chung rút ra: **mọi tham số "số lượng/giá/điểm" do client truyền qua XSCRIPT phải được server kẹp lại theo bảng dữ liệu, không dùng trực tiếp.**

### 2.B. Lỗi tài nguyên từ 2 bản kiểm toán cũ (tôi đã đối chiếu lại, xác nhận còn đúng)

| # | Vị trí | Lỗi | Mức |
|---|---|---|---|
| C1 | `myNew\obj\TestNPC.lua` (970030) | NPC test phát **500.000 KNB + 500.000 điểm tặng + 5.000 vàng + item cấp 6 + full skill**. Đang comment trong `Script.dat` nhưng file còn trên đĩa → bỏ `;` hoặc gắn nhầm scene là vỡ kinh tế. | Critical — **xoá hẳn file**. |
| C2 | `myNew\event\ExchangeHuaYuanQa.lua` | Cộng-trước-trừ-sau (trùng MỚI-2) + 494 chỗ `LuaFnDelAvailableItem` toàn server gọi như câu lệnh độc lập không kiểm tra return. | High |
| C3 | `Server\Config\ShareMemInfo.ini` | `SMUInterval≈13.8 ngày`, `DATAInterval≈10.4 ngày`. Crash giữa chu kỳ flush → rollback mất đồ hoặc **dupe qua giao dịch/mail**. | Critical — giảm về vài phút. |
| C4 | `Server\Config\ConfigInfo.ini` | `MaxDayCostYuanBao=4000000000` vượt ngưỡng 24-bit `16777215` → tràn số, vô hiệu hoá giới hạn tiêu KNB/ngày. | Critical — đặt ≤ 16777215. |
| C5 | `myNew\event\GiftCode.lua` (999998) + `GiftCodeCreate.php` | PHP dùng `rand()` (đoán được) + xuất mã plaintext; Lua nối `"./Var/GiftCode/"..card` rồi `remove()` → rủi ro **path traversal** nếu `card` chứa `..`/`/`. | High — validate `card` chỉ `[A-Za-z0-9]`, đúng độ dài. |
| C6 | `myNew\event\TOPChampion.lua` (999997) | Phát cùng lúc `AddMoney`+`YuanBao`+`ZengDian`+item. Cần `SetMissionFlag` **trước** khi phát (atomic) để tránh nhận nhiều lần khi gửi 2 gói liên tiếp. | High |
| C7 | `event\prize\eprize.lua` (888899) | Hàm `BuyYuanbao` (mở cho client) — đa số lệnh phát thưởng đang comment; cần chắc không có nhánh nào phát KNB không qua Billing. | Kiểm |

### 2.C. Rà sâu bổ sung 15/12 11:xx (mục N3): toàn bộ `myNew\` + đủ 199 hàm whitelist

Phạm vi đã đọc thêm: 41 file trong `myNew\` (đối chiếu đăng ký `Script.dat`), và quét tự động **tất cả 199 dòng** `AllowableScriptFunc.txt` → tách tham số client gửi lên, tìm chỗ tham số đó chảy vào tiền/item/điểm. Chỗ nghi vấn đều đọc tay lại. **Chưa đọc từng file:** 28 script nâng kỹ năng sống (`elevelup_*`, 7135xx) và 9 script sư môn (2290xx–229008) trong whitelist.

#### ★ MỚI-4 → ĐÃ XÁC NHẬN (CAO): `event_renwulian.lua` (229022) tin giá do client gửi lại
- Server tự tính giá rồi gửi xuống hộp xác nhận của client (UICommand 24), sau đó **dùng con số client gửi lại**:
  - `ExchangeMissionItemForGoodBad` (dòng ~657): giá = `600 + 4 × cấp item` → client trả về → `ExchangeMissionItemForGoodBadFn(needPoint)` trừ đúng `needPoint` (dòng 640).
  - `CurrentRoundStorage` (dòng ~713): giá = `1000` → client trả về → `CurrentRoundStorageFn(needPoint)` trừ `needPoint` (dòng 696).
  - Cả 2 hàm chỉ chặn `needPoint < 0`.
- **Tác động:** client sửa đổi gửi `needPoint = 0` thì đổi được vật phẩm Nhiệm vụ liên hoàn (1 lần/ngày), và lưu vòng nhiệm vụ mà **không mất điểm thiện ác**.
- **Cách vá:** trong 2 hàm `...Fn`, **tính lại giá ở server** (dùng lại đúng công thức trên), bỏ qua tham số `needPoint`. Đây là cách `229009` đang làm (cố định 400).

#### ★ MỚI-5 (CAO): dịch chuyển tức thì khi đang chở ngân phiếu / chạy Tào vận
- Có hơn 20 hàm dịch chuyển nằm trong whitelist: `GotoShuHeGuZhen` (17 NPC), `GotoJinghu/1/2`, `GotoYexihu`, `GotoHuoyangu`, `GotoGaochangmigong`, `GotoTKLMG`, `GotoYinaixueyuan`, `GotoPetisland_1`, `GotoHanXueLing`, `GotoShengShouShan`, `GotoLoulan`... Các hàm này gọi thẳng `x400900_TransferFunc` (`event\chuansong\team.lua`).
- Trong `TransferFunc`, phần kiểm tra **chính người gọi** đang có nhiệm vụ Tào vận (4021) hoặc mang **ngân phiếu** (40002000) đã bị **comment out** (`team.lua` dòng ~207–211). Chỉ còn kiểm tra đồng đội. Bản `TransferFuncFromNpc` (dòng 148) có kiểm tra, nhưng các hàm `Goto*` không gọi bản này.
- Các hàm `Goto*` cũng **không kiểm tra người chơi có đứng ở NPC hay vùng kích hoạt không**, vì client gọi được ở bất kỳ đâu qua XSCRIPT.
- **Tác động kinh tế:** Thương hội/Tào vận được thiết kế để chở ngân phiếu bằng đường bộ, có rủi ro bị cướp. Khi bỏ qua được luật cấm dịch chuyển, người chơi kiếm vàng nhanh và an toàn hơn thiết kế (đối chiếu: `tudunzhu.lua` `CallMe` có kiểm tra đúng 4021 và ngân phiếu).
- **Cách vá:** bật lại kiểm tra 4021/ngân phiếu cho chính người gọi trong `TransferFunc`, hoặc cho mọi `Goto*` gọi `TransferFuncFromNpc`. Thêm kiểm tra khoảng cách tới NPC hoặc vùng trong từng `Goto*`.

#### MỚI-3 cập nhật (TRUNG BÌNH, gây thiệt cho người chơi): `gem_Do_Displace.lua` (800119)
- Dòng gọi `GemEnchasing(...)` để chuyển ngọc **đang bị comment**. Hàm vẫn trừ 100.000 tiền và phù, báo "thành công", nhưng trong script **không có lệnh nào chuyển ngọc**. Cần thử trong game xem engine có tự chuyển không. Nếu không thì người chơi mất tiền mà không được gì, dễ bị khiếu nại hoặc đòi hoàn.

#### ★ MỚI-6 (NGHIÊM TRỌNG, hiện đang tắt): `TOPChampion.lua` (999997) có thể **tự tắt server**
- `x999997_OnPlayerLevelUp`: khi `level == toplevel` thì ghi file `./quitserver.cmd`, tức là ra lệnh **tắt server**. Hiện `toplevel = -1` nên chưa chạy. Chỉ cần ai đó đặt `toplevel = 79` cho sự kiện "đua TOP" là người đầu tiên lên cấp 79 sẽ làm sập server cho tất cả.
- Lỗi phụ: `OnDefaultEvent` dùng `top.param[i]` (i là chỉ số của `topList`) nên chỉ kiểm tra mốc 79, không bao giờ kiểm tra 99. Ngoài ra hàm phát thưởng trước rồi mới `remove(op)`; nếu xóa file thất bại thì nhận lại được. Nên xóa file trước, phát thưởng sau.
- **Cách vá:** xóa nhánh ghi `quitserver.cmd`, sửa vòng lặp, đổi thứ tự xóa/phát.

#### Lỗi nhỏ và lưu ý vận hành
| Mục | Chi tiết | Mức |
|---|---|---|
| `ShiZhuangRanSe.lua` | Bản thay thế **không bật** của 830001. Đừng dùng nó để vá MỚI-1: nó vẫn phát thời trang mới khi `LuaFnDelAvailableItem` thất bại (không kiểm tra kết quả) ⇒ nhân bản thời trang. | Lưu ý |
| `oluoyang_zhugecai.lua` (210533) | Phát 5 búa mỗi 2 giờ. Thời gian tính theo giây trong ngày, nên ai nhận sau 22:00 sẽ **bị khoá vĩnh viễn**. Chỉ kiểm tra 1 ô trống mà phát 5 món, nên món thừa bị mất. | Thấp (gây thiệt cho người chơi) |
| `odali_wuhun.lua` (809270) | `Kfs_Op_Do(Num=3)` gọi `print()` ⇒ client gọi liên tục sẽ làm đầy log/console server. Hàm này không làm gì khác, nên gỡ khỏi whitelist. | Thấp |
| `pet_aohoa.lua` (800124) | Chỉ báo lỗi, nên gỡ khỏi whitelist. | Thấp |
| `Script.dat` `809271=\myNew\item\Wuhun.lua` | File thật tên `wuhun.lua` (chữ thường). Server Linux phân biệt hoa thường nên sẽ **không nạp được**. | Vận hành |
| `Ride.lua` (999996) | `OnConditionCheck` đọc `g_Rider[nIndex].RecipeId` mà không kiểm tra `nil` ⇒ lỗi script với thú cưỡi không có trong bảng (chỉ báo lỗi, không khai thác được). | Thấp |
| 23/41 file `myNew\` | **Không đăng ký** trong `Script.dat` (AddImpact, XiuLian, paodian, zhenyuan, WuhunExt, XinfaFix...) nên không chạy. Nên dọn khỏi bản production để tránh bị bật nhầm. | Vận hành |

#### Đã kiểm và KHÔNG phải lỗi (loại báo động giả)
`805009 BanggongExchange` (kẹp 10–200, trừ cống hiến trước khi phát lệnh bài) · `805012 PutGuildMoney` (kiểm tra thành viên, số tiền, khoá an toàn, trừ tiền trước) · `229009 ExchangeItemBymenpaipointFn` (giá cố định 400) · `311010 OnTrade/OnHaggle*` (ManipulateID trong danh sách, giá do server đặt, thời gian chờ ở server) · `330001 SetPosition`, `300056 CallMe` (tọa độ lấy từ server) · `181000 BuyYuanbao` (kẹp 1–10000, hàm mua của eprize đang tắt) · `600052 ChangeOK` (kiểm tra khoảng tanktype và bang) · `800116 Buy/Sell` (logic nằm trong engine) · `980001 OnSubmit` (selectRadioId so với bảng phần thưởng).

---

## 3. CÁC LỖI VẬN HÀNH / HẠ TẦNG (không trực tiếp tài nguyên nhưng phải vá để thương mại hóa)

| # | Vị trí | Lỗi | Khắc phục |
|---|---|---|---|
| H1 | `Server\Config\GMList.ini` | Cấp sẵn **GM cho 54 GUID liên tiếp 1010000000–1010000053**. Vì GUID cấp tuần tự, **53 người tạo nhân vật đầu tiên tự thành GM**. | Xoá trắng, chỉ giữ GUID admin thật (`count=0/1`). |
| H2 | `debug_hook.lua` (777777) | Vẫn bật (`x777777_g_open=1`) trong `Script.dat`. `setcallhook` ghi toàn bộ call-stack ra đĩa → **sụt TPS / treo map**. | Đặt `x777777_g_open=0` và gỡ dòng `777777=\debug_hook.lua`. |
| H3 | `LoginInfo.ini`, `ShareMemInfo.ini`, `Billing\config.ini` | MySQL `root` + mật khẩu yếu plaintext (`tlbb1234`,`123456`); `CryptPwd=0`, `EnableLicense=0`, `ReLoginLimit=0`. | User DB riêng quyền hạn chế, mật khẩu mạnh, bật `ReLoginLimit`. |
| H4 | `ServerInfo.ini` / firewall | Port nội bộ `3306/777/8880/12680` không mã hoá/xác thực chéo. | Chặn tuyệt đối các port này ra internet; chỉ mở Login `7384` + Game `3731`. |
| H5 | Binary ELF x86 cũ (UPX) | Thiếu hardening (RELRO/PIE/Canary), dễ race khi nhiều script thao tác dữ liệu chia sẻ. | Chạy container/VM riêng, non-root, backup DB định kỳ, giám sát `Log/`. |
| H6 | Script `myNew` thừa | `DarkHades.lua` (999999), `LoDeNPC.lua` (900034), `Ride.lua` (999996), `pet_aohoa.lua` (800124, hiện chỉ báo lỗi) còn bật. | Gỡ script không dùng khỏi `Script.dat`; giảm bề mặt tấn công. |

---

## 4. CHECKLIST VÁ TRƯỚC KHI MỞ SERVER THƯƠNG MẠI (ưu tiên)

**Nhóm 1 — chặn vỡ kinh tế tức thì:**
1. Xoá hẳn `TestNPC.lua` (C1); rà mọi scene `.ini` xem có script `970030` không.
2. Sửa `ytiancai_dresspain.lua` 830001 — bỏ `if 1==1 then...return`, khôi phục trừ tiền/nguyên liệu (**MỚI-1**).
3. `MaxDayCostYuanBao ≤ 16777215` (C4).
4. Giảm `SMUInterval`/`DATAInterval` ShareMemory về vài phút, luôn `shm` flush trước khi stop (C3).

**Nhóm 2 — bịt dupe item:**
5. Sửa thứ tự trừ-trước-nhận-sau: `ExchangeHuaYuanQa` (MỚI-2/C2), `gem_Do_Displace` (MỚI-3); bọc 494 chỗ `LuaFnDelAvailableItem` bằng kiểm tra return.
6. Tính lại giá ở server trong `229022 ExchangeMissionItemForGoodBadFn` và `CurrentRoundStorageFn` (MỚI-4, đã xác nhận).
6b. Bật lại kiểm tra Tào vận/ngân phiếu cho người gọi trong `team.lua TransferFunc` + kiểm tra khoảng cách trong các `Goto*` (MỚI-5).
6c. Xoá nhánh `quitserver.cmd` trong `TOPChampion.lua` (MỚI-6); gỡ `809270`, `800124` khỏi whitelist; sửa tên `Wuhun.lua`.
7. `GiftCode`: validate `card` `[A-Za-z0-9]` đúng độ dài; PHP dùng `random_bytes()` (C5).
8. Atomic `SetMissionFlag` trước khi phát thưởng: `TOPChampion` (C6), các script phát KNB/item.

**Nhóm 3 — chặn "1-hit" thực tế (câu hỏi của Sandy):**
9. **Kiểm tra server có ép cooldown + tầm đánh phía server không (B1)** — nếu chưa, đây là ưu tiên cao nhất cho PvP/PvE cân bằng. Cần giải nén UPX để xác minh (N1).
10. Validate skill id/target/scene phía server (B3); giám sát log crash map.
11. Sau khi vá dupe (Nhóm 2) thì đường "mặc đồ nhân bản để 1-hit" (B2) tự khoá.

**Nhóm 4 — hạ tầng:**
12. `GMList.ini` (H1), tắt `debug_hook` (H2), đổi mật khẩu DB + user riêng (H3), chặn port nội bộ (H4), container non-root + backup (H5), gỡ script thừa (H6).

---

## N. VIỆC NÊN LÀM TIẾP (nếu Sandy muốn chắc chắn 100%)

- **N1 — Giải nén binary `Server`/`World`/`Login`: ĐÃ THỬ, Sandy quyết định DỪNG (15/12 10:30).** Kết quả đã có:
  - Cả 3 binary là ELF 32-bit, entropy ~7.9 trên toàn file ⇒ thân binary **thật sự bị nén**.
  - Packer là **UPX bị xáo**: chuỗi `$Info: ... Pub executable packer http://upx.sf.net $` còn, nhưng magic `UPX!` đã đổi thành `Pub!` (thấy ở cuối file) ⇒ `upx -d` bản 4.2.4 báo "not packed by UPX".
  - Vì vậy B1 (cooldown/tốc độ đánh) và B3 (validate skill) **vẫn chưa xác minh trong mã**. Thay bằng **kiểm thử thực tế trên server test**: dùng 1 tài khoản, ghi log server khi bấm skill liên tục, xem server có bỏ gói đến trước cooldown không. Kết luận ở Phần 1.A (hook client không 1-shot được) không phụ thuộc vào bước này.
- **N2 — So bảng `SkillData_V1.txt` / `Impact.txt`** của server gốc với `Config.axp` của Kiếm Long 3D để biết công thức/skill KL có khác bản gốc không.
- **N3 — Rà quét toàn bộ thư mục `myNew\`** tìm mọi `if 1==1`, `if true`, `--` chặn tạm, và mọi hàm whitelisted nhận tham số số lượng/giá trực tiếp.

---

## CÂU HỎI CHO SANDY (cần làm rõ trước khi đi tiếp)

1. ~~Giải nén UPX~~: Sandy đã chọn dừng (15/12), giữ kết luận hiện có.
2. Server Kiếm Long bạn đang vận hành có dùng **đúng bộ script `myNew` này** không, hay đã sửa khác? (Để tôi biết các lỗi MỚI-1..4 có áp đúng server thật của bạn không.)
3. Bạn muốn tôi **viết SPEC vá cụ thể (file:dòng) cho agy** từng mục trong checklist Phần 4, hay chỉ cần bản phân tích tổng quan này?
4. Có cần tôi xuất thêm **bản rút gọn 1 trang** (chỉ checklist) để bạn đưa cho người vận hành không?
