local U=KL3DUI
local fails,n="",0
local calls={}
local function C(k) return calls[k] or 0 end
local function inc(k) calls[k]=(calls[k] or 0)+1 end
local mine,ai=-1,0
local selres="OK"
W={st="OK",sid=100,name="Truong",map=1,x=50,y=50,act=0,seq=5,mt=-1,dich=0,chet=1,my=0}
function KL3D_KeyTarget(b) inc("kt"); lastb=b
 if W.st=="TAT" then return "TAT","TAT:M1(0)" end
 if W.st=="TAM" then return "TAM","SEH" end
 return W.st.."|"..W.sid.."|"..W.name.."|"..W.map.."|"..W.x.."|"..W.y.."|"..W.act.."|"..W.seq.."|"..W.mt.."|"..W.dich.."|"..W.chet.."|1|1|"..mine.."|"..W.my,"OK" end
function KL3D_SelectTarget(s) inc("sel"); if selres=="OK" then mine=tonumber(s) end return selres end
function SetMainTargetFromList(s,a,b) if b then inc("atk") else inc("selonly") end if fbok then mine=s end end
function AutoHit(v) inc("ah"..v) ai=v end
function AutoRunToTarget(x,y,m) inc("run") end
GAutoAdapter={MoveTo=function(x,y,m,t) inc("move") mv=x..","..y..","..m end}
local px,py,sc=50,50,1
U.GetPos=function() return px,py end
U.GetScene=function() return sc end
U.IsDead=function() return false end
local now=1000
local function step(dt,o) o=o or {}
 now=now+(dt or 600); __KL3D_OUT=nil
 local ok,e=pcall(U.FightStep,false,0,-1,0,0,now,"",15,o.pet or false,"","",0,o.b or "",true,o.cm or false,o.m or -1,o.x or 0,o.y or 0)
 if not ok then return "ERR "..tostring(e) end
 return __KL3D_OUT end
local hong=0
local function eq(nm,g,w) n=n+1 if g~=w then hong=hong+1 print("HONG  "..nm..": co "..tostring(g).." can "..tostring(w)) fails=fails..string.char(10).."FAIL "..nm..": co "..tostring(g).." can "..tostring(w) else print("DAT   "..nm) end end
local function reset() U._key=nil U._keyInMode=false U._last={} U._keyNoLootUntil=nil U._lootBusyUntil=nil U._fightLog="" calls={} mine=-1 selres="OK" fbok=false px,py,sc=50,50,1
 W.st="OK" W.x=50 W.y=50 W.act=0 W.seq=5 W.mt=-1 W.dich=0 W.chet=1 W.my=0 W.name="Truong" W.sid=100 now=now+100000 end
-- H4
reset(); eq("H4 cho",step(),"KEY_CHO"); eq("AutoHit tat",ai,0); eq("khong bat AH",C("ah1"),0); eq("H4 ko chon",C("sel"),0)
-- muc tieu cu, act<>7, seq khong doi
W.mt=7 W.dich=1 W.chet=0; eq("mt cu khong danh",step(),"KEY_CHO"); eq("mt cu ko chon",C("sel"),0)
-- don nhanh qua seq
W.seq=6; eq("seq doi danh",step(),"TRAIN"); eq("chon dung",mine,7); eq("ra don",C("atk"),1)
-- H3 5s
eq("H3 4.8s",step(4800),"TRAIN"); eq("het 5s",step(600),"KEY_CHO")
-- Key danh lai cung con: phai ra don lai
local a=C("atk"); W.act=7; W.my=0; eq("danh lai",step(1000),"TRAIN"); eq("ra don lai",C("atk")>a,true)
-- minh dang danh: khong spam
W.my=7; a=C("atk"); for i=1,10 do step(600) end; eq("khong spam khi act7",C("atk"),a)
W.my=0; a=C("atk"); for i=1,10 do step(600) end; local d=C("atk")-a; eq("lap 1.5s ("..d..")",d>=2 and d<=5,true)
-- doi quai lien tuc
for i=20,29 do W.mt=i; eq("doi "..i,step(),"TRAIN"); eq("mine "..i,mine,i) end
-- quai chet
W.chet=1; eq("chet",step(),"KEY_CHO")
-- H7 nguoi choi
W.mt=300 W.dich=0 W.chet=0; local s0=C("sel"); eq("nguoi choi",step(),"KEY_CHO"); eq("ko chon nguoi",C("sel"),s0)
-- H5
W.mt=8 W.dich=1; px=90; a=C("atk"); eq("H5 xa",step(),"THEO_KEY"); eq("H5 ko danh",C("atk"),a); eq("H5 chay",C("run")>0,true)
-- H6
reset(); W.st="KHONG_THAY"; eq("H6b",step(),"KEY_XA"); eq("H6b dung yen",C("run")+C("move"),0)
eq("H6a",step(600,{cm=true,m=4,x=10,y=20}),"KEY_DI_TOI"); eq("H6a toi",mv,"10,20,4"); eq("H6 ko AH1",C("ah1"),0)
-- TAM
W.st="OK" W.act=7 W.mt=9 W.dich=1 W.chet=0; eq("lai danh",step(),"TRAIN"); W.st="TAM"; eq("TAM",step(),"KEY_CHO"); eq("TAM ko AH1",C("ah1"),0)
W.st="OK"; eq("sau TAM",step(),"TRAIN")
-- H8, H1
reset(); W.st="TAT"; step(); eq("TAT ->1:1",C("ah1")>0,true)
reset(); W.st="LA_KEY"; step(); eq("LA_KEY 1:1",C("ah1")>0,true)
reset(); W.st="KHONG_KEY"; step(); step(); eq("KHONG_KEY 1:1",C("ah1")>0,true)
eq("log 1 lan",string.len(U._fightLog)>0,true)
W.st="OK"; step(); eq("vao lai tat AH",ai,0)
local kt=KL3D_KeyTarget; KL3D_KeyTarget=nil; reset(); step(); eq("Core cu",C("ah1")>0,true); KL3D_KeyTarget=kt
-- doi Key: seq khac khong tinh la don
reset(); W.mt=5 W.dich=1 W.chet=0; step(); W.name="Khac" W.seq=99; eq("doi key",step(),"KEY_CHO")
-- dong ho lui
W.act=7; step(); W.act=0; now=now-50000; eq("dong ho lui",step(),"KEY_CHO")
-- onlyPet
reset(); W.act=7 W.mt=5 W.dich=1 W.chet=0; eq("pet",step(600,{pet=true}),"TRAIN"); step(3000,{pet=true}); eq("pet ko ra don",C("atk"),0); eq("pet chon",mine,5)
-- OFF du phong, HUT
reset(); W.act=7 W.mt=5 W.dich=1 W.chet=0; selres="OFF:x"; fbok=true; eq("OFF du phong",step(),"TRAIN")
reset(); W.act=7 W.mt=5 W.dich=1 W.chet=0; selres="HUT"; for i=1,5 do eq("HUT",step(),"KEY_CHO") end; eq("HUT ko ra don",C("atk"),0)
-- nhat
reset(); W.act=7 W.mt=5 W.dich=1 W.chet=0; step(); eq("chan nhat",U._keyNoLootUntil>now,true)
W.act=0 W.chet=1; U._lootBusyUntil=now+5000; px=90; eq("dang nhat",step(),"NHAT")
-- module goi kieu cu
reset(); W.act=7 W.mt=5 W.dich=1 W.chet=0; now=now+600; __KL3D_OUT=nil; pcall(U.FightStep,false,0,-1,0,0,now,"",15,false,"","",0); local o1,s1,k1=__KL3D_OUT,C("sel"),C("kt")
eq("module cu ko dung Key",s1+k1,0); eq("module cu ra",o1,"TRAIN")
print("TONG dat "..(n-hong).." hong "..hong)
