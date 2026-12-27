-- Tuc Cau nhieu luot toi khi NPC tu choi
local TC = ModTucCau TC.Config.Enabled = true local vao, tuchoi = 0, false
local function Ngoai() Goto(1, "Tô Châu", 187, 147) W.npcs = { { sid = 81, x = 188, y = 147, name = "Vu Thiên Thiên" } } end Ngoai()
W.onTalk = function() W.opts = { { script = 5, opt = 1, text = (vao >= 3) and "#{FBJR_091019_13}" or "Hoành Tảo Mẫu Đơn Uyển" } } W.open = true end
W.onClick = function() if W.scene == 1 and vao < 3 then vao = vao + 1 Goto(90 + vao, "Mẫu Đơn Uyển", 60, 60, 128) W.mobs = { { sid = 5, x = 62, y = 60, hp = 100, name = "Yêu hoa" } } end end
local r for l = 1, 3 do
  r = Main(300, 200, function(s) return vao == l or string.find(s, "_DUNG_", 1, true) end) Main(10) T("Vao luot " .. l, vao == l and W.scene == 90 + l, r)
  Ngoai() r = Main(3, 200, function(s) return string.find(s, "XONG_LUOT", 1, true) end) T("  ra: xong luot, khong dung", r == "TC_XONG_LUOT_" .. l and TC.Config.Enabled, r)
end
r = Main(300, 200, function(s) return string.find(s, "_DUNG_", 1, true) end) T("Luot 4 bi tu choi: dung", r == "TC_DUNG_HET_LUOT" and vao == 3, r)
print("TONG dat " .. OKN .. " hong " .. BADN)
