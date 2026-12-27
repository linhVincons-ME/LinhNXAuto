-- thế giới giả lập (chạy trước các file của Auto)
W = { scene = 0, name = "Lạc Dương", x = 100, y = 100, w = 320, h = 320, mobs = {}, npcs = {}, opts = {}, open = false, mount = -1, now = 1000000, clicks = {}, onClick = nil, onTalk = nil, core = true, log = {}, moves = {}, speed = 4, bag = {} }
STATIC = { [0]="Lạc Dương",[1]="Tô Châu",[2]="Đại Lý",[3]="Tung Sơn",[4]="Thái Hồ",[5]="Kính Hồ",[6]="Vô Lượng Sơn",[7]="Kiếm Các",[8]="Đôn Hoàng",[9]="Thiếu Lâm Tự",[10]="Cái Bang Tổng Đà",[11]="Quang Minh Điện",[12]="Núi Võ Đương",[17]="Thiên Sơn",[44]="Trân Long Kỳ Cuộc",[48]="Sào huyệt Ác Tặc",[139]="Thiếu Lâm Tự Mật Thất",[197]="Quỷ Cốc",[318]="Vạn Kiếm Cốc",[435]="Mộ Dung Sơn Trang",[437]="Ác Nhân Cốc",[516]="Mẫu Đơn Uyển",[521]="Đường Gia Bảo",[720]="Đào Hoa Đảo" }
local function G(s) return KL3DUI and KL3DUI.ToGame and KL3DUI.ToGame(s) or s end
function GetSceneID() return W.scene end
function GetCurrentSceneName() return G(W.name) end
function GetCurrentSceneNameById(i) return G(STATIC[i] or "") end
function GetSceneSize() return W.w, W.h end
function GetMountID() return W.mount end
function KL3D_SelfPos() if not W.core then return "" end return string.format("%.2f|%.2f", W.x, W.y) end
function KL3D_ListMobs() local t = {} for _, m in ipairs(W.mobs) do table.insert(t, string.format("%d,%.1f,%.1f,%d,%d,%s;", m.sid, m.x, m.y, m.hp, (m.hp == 0) and 1 or 0, G(m.name))) end
  for _, m in ipairs(W.npcs) do table.insert(t, string.format("%d,%.1f,%.1f,%d,%d,%s;", m.sid, m.x, m.y, 100, 0, G(m.name))) end return table.concat(t), "OK" end
function KL3D_MobTitles() local t = {} for _, m in ipairs(W.mobs) do if m.title and m.title ~= "" then table.insert(t, m.sid .. "," .. G(m.title) .. ";") end end return table.concat(t), "OK" end
function KL3D_ListNpcs() return "" end
function KL3D_FindNpc(nm, x, y, r) local b, bd = nil, tonumber(r) + 0.01
  for _, l in ipairs({ W.npcs, W.mobs }) do for _, m in ipairs(l) do
    local g = G(m.name) local dx, dy = m.x - tonumber(x), m.y - tonumber(y) local d = math.sqrt(dx*dx+dy*dy)
    if (nm == "" or string.find(KL3DUI.GL(g), KL3DUI.GL(nm), 1, true)) and d <= bd then b, bd = m, d end end end
  if not b then return "" end return b.sid .. "|" .. b.x .. "|" .. b.y .. "|" .. G(b.name) end
Player = {}
function Player:GetName() return "Test" end
function Player:GetPos() local k = 1.6 * 320 / W.w return W.x * k, W.y * k end
function Player:GetData(k) if k == "HP" or k == "MAXHP" then return 1000 elseif k == "MEMPAI" then return W.mp or 0 elseif k == "LEVEL" then return 90 end return 0 end
function Player:TalkToNpc(sid) if W.onTalk then W.onTalk(sid) end return true end
function GetNPCEventList_Num() return table.getn(W.opts) end
function GetNPCEventList_Item(i) local o = W.opts[i + 1] if not o then return end return "id", o.t or 1, o.script, o.opt, G(o.text) end
Quest_Env = { this = { Hide = function() W.open = false end, IsVisible = function() return W.open end } }
function QuestFrameOptionClicked(i, s, o) table.insert(W.clicks, { i = i, script = s, opt = o, at = W.now, open = W.open, scene = W.scene }) if W.onClick then W.onClick(i, s, o) end end
function AutoRunToTarget(x, y, sc) W.tx, W.ty = x, y end
function GetDictionaryString(k) return G((DICT and DICT[k]) or "") end
DataPool = { __object = 1 }
function DataPool:GetPlayerMission_Memo(i) return nil end
os = os or {}
CLOCK = { h = 3, m = 40, t = 1000000 }
os.time = function() return math.floor(W.now / 1000) end
os.date = function(f) if f == "*t" then return { hour = CLOCK.h, min = CLOCK.m, day = 26, month = 12, year = 2026, sec = 0 } end return "2026-12-26" end
os.getenv = function() return nil end
os.clock = function() return W.now / 1000 end
