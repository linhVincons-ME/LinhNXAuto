# SPEC cho agy: Thương nhân – game báo "nội dung thay đổi" thì nói chuyện lại NPC, mở lại cửa hàng rồi mua tiếp (theo iAuto)
Claude phân tích 12/12 02:0x. agy code. Changelog mục mới 45c (TN-22). Lua 5.0.1 rules. Ưu tiên hàm game/DLL.

## iAuto làm thế nào (E:\TLBB\Lauto\LAuto\src\iAuto)
- Class106.cs ~34695–34727 (method_471, phần mua ở thành): mỗi lần thử mua (vòng 10 lần, nghỉ 333 ms) đều gọi method_474() TRƯỚC rồi mới chạy Lua
  `for i=1,12 do theAction,isSoldOut = City:EnumCityShop(i) ... City:DoCityShop(i) end`.
- method_474() (Class106.cs:34973): bấm lại dòng hội thoại NPC 805012/5, 805012/22024, rồi dòng có chữ "cuahangthuongnhan"
  (Class520.method_2 / method_7 = bấm dòng hội thoại theo script/option hoặc theo chữ).
  => iAuto KHÔNG đọc câu thông báo: nó luôn mở lại cửa hàng trước mỗi lần mua, nên khi game đổi nội dung (đổi chu kỳ giá, cửa hàng bị đóng) nó tự mở lại.
- Mua xong thì `setmetatable(_G,{__index=CityShop_Env}); this:Hide();` để đóng cửa hàng.

## Auto mình hiện tại (lua/modules/mod_thuong_nhan.lua)
- BuyGoods (~895–945): gọi City:DoCityShop(ô) 1 lần, pcall thành công là log "mua ... (ô N)" và tính đã mua, KHÔNG kiểm tra hàng có vào túi thật không.
- Step mục 4 (~1189): chỉ TalkOption(OPTS_SHOP) khi ShopOpen() = false. Nếu cửa hàng vẫn hiện nhưng game đã báo nội dung thay đổi (DoCityShop bị server bỏ qua),
  Auto cứ bấm mua trên trang cũ → không mua được, không mở lại.

## Sửa
### T1. Xác nhận mua thật
- Trước DoCityShop: đếm số hàng thương nhân trong túi (GoodsInBag()) và tiền phiếu (cash). Sau ~800–1200 ms kiểm lại.
- Không tăng hàng (hoặc tiền phiếu không giảm) → coi là mua hụt: st.buyMiss = (st.buyMiss or 0) + 1. Chỉ log "mua" khi xác nhận được.
### T2. Mua hụt / game báo thay đổi → nói chuyện lại NPC, mở lại cửa hàng (như iAuto method_474)
- Khi st.buyMiss >= 1, hoặc phát hiện thông báo thay đổi (T3): đóng cửa hàng (U().ShopClose()), U().NpcClose(), rồi TalkOption(OPTS_SHOP, KEY_SHOP) để mở lại;
  chờ ShopOpen() rồi đọc lại ShopItems() (giá mới) và mua tiếp. Log "Thương nhân: nội dung cửa hàng thay đổi -> mở lại cửa hàng (lần k)".
- Tối đa 10 lần liên tiếp/1 lượt mua (giống vòng 10 của iAuto), mỗi lần cách ≥ 1 s; quá 10 lần thì log và đi bước kế (không kẹt).
- Áp dụng cả bước BÁN (SellGoods) nếu bán hụt.
### T3. Bắt câu thông báo của game (nếu làm được)
- Tìm hàm Lua game hiện câu thông báo hệ thống (dò _G các hàm có "Msg"/"Notify"/"Tip"/"SystemInfo" bằng công cụ dump trong kl3d_auto_main.lua),
  bọc lại để ghi câu cuối vào biến KL3DUI._lastSysMsg (giữ gọi hàm gốc). Nếu câu có "thay đổi" (ToGame) trong 5 s gần nhất khi đang mua/bán → chạy T2 ngay.
- Không tìm được hàm thì chỉ dùng T1+T2 (vẫn đủ, giống iAuto).

## Kiểm thử
1. luac -p + quét Lua 5.0.
2. Chạy Thương nhân qua lúc đổi chu kỳ giá: log có "mở lại cửa hàng", sau đó "mua ... (ô N)" tiếp, số hàng trong túi tăng đúng.
3. Không còn tình trạng log "mua" mà túi không có hàng.
