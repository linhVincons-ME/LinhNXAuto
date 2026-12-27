T=100000 os={time=function() return math.floor(T) end,getenv=function() return nil end}
FILES={}
io={open=function(p,m) 
 if m=="w" then local b={} return {write=function(_,s) table.insert(b,s) end,close=function() FILES[p]=table.concat(b) end} end
 local s=FILES[p] if not s then return nil end
 return {lines=function() return string.gfind(s,"([^\n]+)\n") end,read=function() return s end,close=function() end} end}
