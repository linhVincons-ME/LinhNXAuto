-- Lv28-40 goi pho ban voi force: tu choi thi phai dung, xong Q thi khong vao luot nua
local CT = ModChinhTuyen CT.Config.Enabled = true
local quest = nil KLQuest.ReadMissions = function() return { quest } end
local noi = 0
local function Lam(ten, sc, scn, x, y, npc, ma, dong)
  CT.Config.Enabled = true CT.Reset() ModAcTacAcBa.Reset() ModKyCuoc.Reset() noi = 0 W.log = {} W.open = false
  quest = { id = 900, name = KL3DUI.ToGame(ten), memo = KL3DUI.ToGame(ten), done = false, fail = false }
  Goto(sc, scn, x, y) W.npcs = {} for i = 1, 8 do table.insert(W.npcs, { sid = 70 + i, x = x + i, y = y, name = npc }) end
  W.onTalk = function() noi = noi + 1 W.opts = { dong or { script = 1, opt = 1, text = ma } } W.open = true end W.onClick = nil
  local dung, r = nil, nil for i = 1, 900 do Tick(200) KL3DAuto.Step(W.now) r = __KL3D_OUT if string.find(r, "^CT_DUNG") then dung = r CT.Config.Enabled = false break end end
  return dung, r
end
local dat = { { "KC", "Trân Long Kỳ Cuộc", 0, "Lạc Dương", 271, 88, "Vương Tích Tân", "#{FBJR_091019_13}" }, { "AB", "Ác Bá", 9, "Thiếu Lâm Tự", 100, 100, "Giang hồ tà đạo", "#{FBJR_091019_12}" }, { "AT", "Ác Tặc", 3, "Tung Sơn", 100, 100, "Ác Tặc Tạo Phản", "#{FZXX_170414_2}" } }
for _, d in ipairs(dat) do
  math.random = function(a, b) return a or 1 end
  local s, r = Lam(d[2], d[3], d[4], d[5], d[6], d[7], d[8]) T(d[1] .. " tu choi: Lv28-40 dung, khong noi chuyen lien tuc", s and string.find(s, "HET_LUOT", 1, true) and noi >= 1 and noi <= 2, tostring(s) .. " / " .. tostring(r) .. " / noi chuyen " .. noi .. " lan trong 180 s")
  s, r = Lam(d[2], d[3], d[4], d[5], d[6], d[7], "Xin chào") T(d[1] .. " khong vao duoc: Lv28-40 dung", s ~= nil and string.find(s, "CHUA_VAO_DUOC", 1, true) and noi >= 5, tostring(s) .. " / " .. tostring(r) .. " / noi chuyen " .. noi)
end
-- KC xong luot, Q done: khong bam vao nua
CT.Config.Enabled = true CT.Reset() ModKyCuoc.Reset() quest = { id = 900, name = KL3DUI.ToGame("Trân Long Kỳ Cuộc"), memo = "x", done = false, fail = false }
Goto(91, "Trân Long Kỳ Cuộc", 60, 60, 128) W.npcs = {} Main(5) quest.done = true local vao = 0 Goto(0, "Lạc Dương", 271, 88) W.npcs = { { sid = 71, x = 272, y = 88, name = "Vương Tích Tân" } } W.onTalk = function() W.opts = { { script = 401001, opt = 110, text = "Kỳ Cuộc" } } W.open = true end W.onClick = function() vao = vao + 1 end
Main(50) T("KC xong, Q done: khong vao luot nua", vao == 0 and string.find(__KL3D_OUT, "CT_TRA", 1, true) or string.find(__KL3D_OUT, "CAN_TRA_TAY", 1, true), vao .. " " .. tostring(__KL3D_OUT))
print("TONG dat " .. OKN .. " hong " .. BADN)
