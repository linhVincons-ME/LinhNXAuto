-- gia lap: vi tri that X,Y; boss; bang chi hien khi BUOC VAO vung (x8-13,y19-24)
local G=KL3DUI.ToGame
Q3NAME=G("Dã ngoại trại phỉ") TC=G("Tô Châu") BOSS=G("Sơn Trại Đại Vương") TXT=G("Các hạ có chắc muốn rời khỏi phụ bản?")
SC=1 NAME=TC CLI=1 X=60 Y=60 BOX=false boxtxt=TXT hp=nil dead=false train=true book={} FOLLOW=false LEADER=false stuck=false goal=nil CLICK={}
bagfull=false REG=true
function GetSceneID() return SC end
function GetCurrentSceneName() return NAME end
function KL3D_ClientMapId() return tostring(CLI),"OK" end
function KL3D_SelfPos() return X.."|"..Y,"OK" end
function KL3D_ListMobs() if hp==nil then return "","OK" end local r=math.floor(hp*100+0.5) return "77,30,30,"..r..","..(r==0 and 1 or 0)..","..BOSS..";","OK" end
function KL3D_MobHpRaw() if hp==nil then return "","-1","NO_MOB" end return tostring(hp),(hp==0) and "1" or "0","OK" end
Player={GetName=function() return "Test" end,GetPos=function() return X*2.5,Y*2.5 end,InTeamFollowMode=function() return FOLLOW end,IsLeader=function() return LEADER end,StopFollow=function() FOLLOW=false table.insert(CLICK,"STOPFOLLOW") end}
function AutoRunToTarget(x,y,s) if not FOLLOW then goal={x,y} end end
KL3DUI.IsDead=function() return dead end
KL3DUI.AutoTrainActive=function() return train end
KL3DUI.SetAutoTrain=function(v) train=v end
KL3DUI.BagUsage=function() return bagfull and 30 or 5,30 end
KL3DUI.LootOpen=function() return LOOT==true end
KL3DUI.DumpDir="d"
GAutoAdapter=GAutoAdapter or {Config={}} GAutoAdapter.MoveTo=function() return true,"MOVING" end GAutoAdapter.Log=function(s) print("   LOG "..s) end
KLQuest.Log=function(a,b) print("   LOG["..T.."] "..tostring(a)..tostring(b or "")) end
KLQuest.ReadMissions=function() return book end
KLQuest.InScene=function(s) return SC==s end
MessageBox_Self_Env={this={IsVisible=function() return BOX end,Hide=function() BOX=false table.insert(CLICK,"HIDE") end},
 MessageBox_Self_Text={GetText=function() return boxtxt end},
 MessageBox_Self_OK_Clicked=function() BOX=false table.insert(CLICK,"OK") if inz() then SC=1 NAME=TC CLI=1 X=200 Y=200 goal=nil end end}
if CANCEL then MessageBox_Self_Env.MessageBox_Self_Cancel_Clicked=function() BOX=false table.insert(CLICK,"CANCEL") end end
function inz() return SC~=1 and X>=8 and X<=13 and Y>=19 and Y<=24 end
local C=ModQ12.Config C.Q3=true C.Q1=false C.Q2=false
was=false n=0
function tick() -- 0.25s
 T=T+0.25 n=n+1
 if goal and not dead and not stuck then local dx,dy=goal[1]-X,goal[2]-Y local d=math.sqrt(dx*dx+dy*dy) if d<1.2 then X,Y=goal[1],goal[2] goal=nil else X=X+dx/d*1.2 Y=Y+dy/d*1.2 end end
 local z=inz() if z and not was then BOX=true end was=z
 if RUNGUI~=false then
 if C.Q3 and math.mod(n,4)==1 then ModQ12.ExitConfirmGate() end
 if C.Q3 and not dead and math.mod(n,3)==0 then local ok,r=pcall(ModQ12.Step,T*1000) if not ok then print("   LOI "..tostring(r)) end last=r end end
 if KL3DUI.IsQ3Leaving then KL3DUI.IsQ3Leaving() end
end
function run(s) for i=1,s*4 do tick() end end
function M(done) book={{idx=0,id=50102,name=G("q3"),memo="",done=done,fail=false}} end
function enter(done) SC=90 NAME=Q3NAME CLI=80 X=11 Y=24 was=false goal=nil M(done) end
function reset() ModQ12.Reset() ModQ12.Gate={} FILES={} SC=1 NAME=TC CLI=1 X=60 Y=60 BOX=false boxtxt=TXT hp=nil dead=false train=true FOLLOW=false stuck=false goal=nil CLICK={} bagfull=false LOOT=false C.Q3=true RUNGUI=true book={} run(2) CLICK={} print("--------") end
DAT_N,HONG_N=0,0
function chk(nm,c) if c then DAT_N=DAT_N+1 else HONG_N=HONG_N+1 end print((c and "DAT  " or "HONG ")..nm.." | SC="..SC.." click="..table.concat(CLICK,",").." train="..tostring(train).." last="..tostring(last).." pos="..math.floor(X)..","..math.floor(Y)) end
function cnt(w) local k=0 for _,v in ipairs(CLICK) do if v==w then k=k+1 end end return k end
