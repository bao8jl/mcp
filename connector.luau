local a={cache={}::any}do do local function __modImpl()
local b={}

local c=8
local d=1000
local e=2000000
local f=100
local g={["\n"]="\\n",["\r"]="\\r",["\t"]="\\t",['"']='\\"',["\\"]="\\\\"}

local h

local function escape(i)
return g[i]or string.format("\\x%02X",string.byte(i))
end


function b.clean(i)
local j,k=utf8.len(i)
if j then return i end

local l,m={},1
while k do
table.insert(l,string.sub(i,m,k-1))
table.insert(l,escape(string.sub(i,k,k)))
m=k+1
j,k=utf8.len(i,m)
end
table.insert(l,string.sub(i,m))
return table.concat(l)
end


function b.cut(i,j)
if#i<=j then return i,""end

local k=j
while k>0 and bit32.band(string.byte(i,k+1),0xC0)==0x80 do k-=1 end
return string.sub(i,1,k),"...(+"..(#i-k).." bytes)"
end

local function quote(i,j)
local k,l=b.cut(i,j.maxString)
return'"'..b.clean((string.gsub(k,'[%c"\\]',escape)))..'"'..l
end

local function toFloat(i)
return(string.unpack("f",string.pack("f",i)))
end

local function number(i)
if i~=i then return"nan"end
if math.abs(i)==math.huge then return if i>0 then"math.huge"else"-math.huge"end
if i%1==0 and math.abs(i)<9223372036854776E3 then return string.format("%d",i)end
if toFloat(i)~=i then return string.format("%.14g",i)end


local j=string.format("%.7g",i)
return if toFloat(tonumber(j))==i then j else string.format("%.9g",i)
end

local function instance(i)
local j=i:GetFullName()
if i==game then
j="game"
elseif not i:IsDescendantOf(game)then
j..=", not in the game"
end
return"<"..i.ClassName.." "..b.clean(j)..">"
end

local function cframe(i)
local j,k,l=i:ToOrientation()
local m="CFrame("..number(i.X)..", "..number(i.Y)..", "..number(i.Z)
local n={}
for o,p in{j,k,l}do n[o]=number(math.round(math.deg(p)*100)/100)end
local o=table.concat(n,", ")
return m..(if o=="0, 0, 0"then")"else"; degrees "..o..")")
end

local function other(i,j)
if j=="Instance"then return instance(i)end
if j=="CFrame"then return cframe(i)end
if j=="EnumItem"or j=="Enum"then return tostring(i)end
if j=="thread"then return"<thread "..coroutine.status(i)..">"end
if j=="buffer"then return"<buffer "..buffer.len(i).." bytes>"end
if j=="function"then
local k,l,m=debug.info(i,"sln")
local n=if k=="[C]"then k else k..":"..l
return"<function "..(if m and m~=""then m.." "else"")..b.clean(n)..">"
end

local k=string.gsub(tostring(i),"%-?%d+%.%d+[eE]?[%-+]?%d*",function(k)
return number(tonumber(k)or 0)
end)
return j.."("..b.clean(k)..")"
end

local function compareKeys(i,j)
local k,l=type(i),type(j)
if k~=l then return k<l end
if k=="number"or k=="string"then return i<j end
return tostring(i)<tostring(j)
end


local function encodeTable(i,j,k)
if j.open[i]then return"<cycle>"end
if next(i)==nil then return"{}"end
if k>=c then return"<table>"end
j.open[i]=true

local l,m,n={},{},0
local o=rawlen(i)
for p=1,math.min(o,d)do
table.insert(l,h(rawget(i,p),j,k+1))
end
n=o-#l
for p in next,i do
if type(p)=="number"and p%1==0 and p>=1 and p<=o then continue end
if#l+#m<d then
table.insert(m,p)
else
n+=1
end
end
table.sort(m,compareKeys)
for p,q in m do
local r=if type(q)=="string"and string.find(q,"^[%a_][%w_]*$")
then q
else"["..h(q,j,c).."]"
table.insert(l,r.." = "..h(rawget(i,q),j,k+1))
end
if n>0 then table.insert(l,"<"..n.." more>")end
j.open[i]=nil

local p="{"..table.concat(l,", ").."}"
if#p<=f and not string.find(p,"\n",1,true)then return p end
return"{\n  "..string.gsub(table.concat(l,",\n"),"\n","\n  ").."\n}"
end

function h(i,j,k)
if j.size>e then return"<cut>"end

local l=typeof(i)
local m
if l=="table"then return encodeTable(i,j,k)end
if l=="string"then
m=quote(i,j)
elseif l=="number"then
m=number(i)
elseif l=="nil"or l=="boolean"then
m=tostring(i)
else
local n,o=pcall(other,i,l)
m=if n then o else"<"..l..">"
end
j.size+=#m
return m
end

local function newState(i)
return{maxString=i or 500,size=0,open={}}
end

function b.value(i,j)
return h(i,newState(j),0)
end


function b.values(i,j)
local k=newState(j)
if i.n==0 then return"no value returned"end
if i.n==1 and type(i[1])=="string"and string.find(i[1],"\n",1,true)then
local l,m=b.cut(i[1],k.maxString)
return b.clean(l)..m
end

local l={}
for m=1,i.n do l[m]=h(i[m],k,0)end
local m=table.concat(l,", ")
return if#m<=f and not string.find(m,"\n",1,true)then m else table.concat(l,",\n")
end

return b end function a.a():typeof(__modImpl())local b=a.cache.a if not b then b={c=__modImpl()}a.cache.a=b end return b.c end end do local function __modImpl()


local b=10

local function walk(c,d,e)
for f,g in c:GetChildren()do
local h=g.Name
if h==d then return g end
if h==""or string.sub(d,1,#h+1)~=h.."."then continue end


local i=string.sub(d,#h+2)
if#i<#e.rest then
e.instance,e.rest=g,i
end
local j=walk(g,i,e)
if j then return j end
end
return nil
end

return function(c)
local d,e=loadstring("return "..c,"=path")
if d then
local f,g=pcall(d)
if f and typeof(g)=="Instance"then return g end
e=if f then"it is a "..typeof(g)..", not an Instance"else g
end

local f=string.gsub(c,"^game%.","")
local g={instance=game,rest=f}
local h=walk(game,f,g)
if h then return h end
if string.find(c,"[%(%[:]")then
error("Cannot evaluate '"..c.."': "..tostring(e),0)
end

local i={}
for j,k in g.instance:GetChildren()do
if#i>=b then break end
if not table.find(i,k.Name)then table.insert(i,k.Name)end
end
local j=if g.instance==game then"game"else g.instance:GetFullName()
error("No '"..g.rest.."' in "..j..". Its children: "..table.concat(i,", "),0)
end end function a.b():typeof(__modImpl())local b=a.cache.b if not b then b={c=__modImpl()}a.cache.b=b end return b.c end end do local function __modImpl()


local b=a.a()

local c=500
local d=20000
local e=500

local function age(f)
if f<120 then return math.round(f).."s ago"end
if f<7200 then return math.round(f/60).."m ago"end
return math.round(f/3600).."h ago"
end


return function(f)
local g={lines={},count=0}


function g.Recorder(h,i,j)
return function(...)
local k=table.pack(...)
for l=1,k.n do k[l]=tostring(k[l])end
h.count+=1
h.lines[h.count]={
level=i,
text=string.sub(table.concat(k," "),1,d),
timestamp=f(),
}
h.lines[h.count-c]=nil
return j(...)
end
end


function g.Since(h,i)
local j={}
for k=math.max(i,h.count-c)+1,h.count do
table.insert(j,h.lines[k].text)
end
return table.concat(j,"\n")
end


function g.Report(h,i,j)
local k=if j.filter then string.lower(j.filter)else""
local l,m,n,o=0,{},{},{}
local function add(p,q,r)
if j.level and p~=j.level then return end
if j.sinceSeconds and f()-r>j.sinceSeconds then return end
if k~=""and not string.find(string.lower(q),k,1,true)then return end

l+=1
m[p]=(m[p]or 0)+1
local s=n[p..q]
if not s then
s={level=p,text=q,count=0,timestamp=r}
n[p..q]=s
table.insert(o,s)
end
s.count+=1
s.order=l
s.timestamp=math.max(s.timestamp,r)
end
for p,q in i do
local r=string.gsub(q.message,"%s*Stack Begin%s*Stack End%s*$","")
add(string.sub(q.messageType.Name,8),r,q.timestamp)
end
for p=math.max(0,h.count-c)+1,h.count do
local q=h.lines[p]
add(q.level,q.text,q.timestamp)
end

if l==0 then return"0 lines."end
if j.summaryOnly then
local p={}
for q,r in m do table.insert(p,r.." "..q)end
table.sort(p,function(q,r)return string.match(q,"%a+")<string.match(r,"%a+")end)
return l.." lines: "..table.concat(p,", ").."."
end

table.sort(o,function(p,q)
if j.oldestFirst then p,q=q,p end
if p.timestamp~=q.timestamp then return p.timestamp>q.timestamp end
return p.order>q.order
end)
local p={}
for q=1,math.min(j.limit,#o)do
local r=o[q]
local s,t=b.cut(r.text,e)
local u=if r.count>1 then" x"..r.count else""
table.insert(p,"["..r.level..u..", "..age(f()-r.timestamp).."] "..s..t)
end
local q=if#p<2 then""elseif j.oldestFirst then", oldest first"else", newest first"
local r=if l>#o then" ("..l.." with repeats)"else""
return#p.." of "..#o.." lines"..q..r..":\n"..table.concat(p,"\n")
end

return g
end end function a.c():typeof(__modImpl())local b=a.cache.c if not b then b={c=__modImpl()}a.cache.c=b end return b.c end end do local function __modImpl()


local b=10

local c=0.3


return function(d,e)
local f={connections={},last=nil,ownUntil=0}

local function note()
if e()<f.ownUntil then return end

if isrbxactive and not isrbxactive()then return end
f.last=e()
end
for g,h in{d.InputBegan,d.InputChanged}do
table.insert(f.connections,h:Connect(note))
end


function f.Own(g,h)
g.ownUntil=e()+h+c
end

function f.Seconds(g)
return if g.last then math.floor(e()-g.last)else nil
end


function f.Claim(g,h)
local i=g:Seconds()
if h or not i or i>=b then return end
error("The player used the mouse or keyboard "..i.." s ago, so this would play against them. Wait, or pass force=true when they asked for it.",0)
end

function f.Stop(g)
for h,i in g.connections do i:Disconnect()end
end

return f
end end function a.d():typeof(__modImpl())local b=a.cache.d if not b then b={c=__modImpl()}a.cache.d=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.HttpService
local d=b.BridgeURL
local e=b.WebSocketAvailable
local f=b.GetRegistrationInfo
local g=b.GuiService
local h=b.Encode
local i=5
local j=5
local k=5
local l=20
local m=30
local n=3
local o=300
local p=5
local q={webSocketFailures=0,httpOnlyUntil=0}


local r={};do
r.__index=r

function r.BindToType(s,t,u)
s.Callbacks[t]=u
end



function r.HandleMessage(s,t)
local u=s.Callbacks[t.type]
local v={}
if u then
local w,x,y=pcall(u,t)
if not w then
v.error=tostring(x)
else
v.output=if type(x)=="string"then x else h.values{x,n=1}
for z,A in y or{}do v[z]=A end
end
else
v.error="This connector does not know '"..tostring(t.type).."'. Load the current connector.luau."
end


local w,x=pcall(g.GetErrorMessage,g)
if w and x~=""then v.gameError=x end
for y,z in v do v[y]=h.clean(tostring(z))end
v.id=t.id
return v
end

function r.IsAlive(s)
local t
task.spawn(function()
local u,v=pcall(request,{Url="http://"..d.."/api/server-info",Method="GET"})
t=u and v.StatusCode==200
end)

local u=os.clock()+5
while t==nil and os.clock()<u do task.wait(0.05)end
return t==true
end
end


local s=setmetatable({},{__index=r});do
s.__index=s

function s.new(t)
local u=setmetatable({},s)


local v
local w=task.spawn(function()
local w,x=pcall(function()
return WebSocket.connect("ws://"..d)
end)
if w then
v=x
end
end)

local x=os.clock()
repeat
task.wait(0.05)
until v~=nil or os.clock()-x>i

if v==nil then
pcall(task.cancel,w)
error("WebSocket connection timed out after "..i.." seconds")
end

u.WebSocket=v
u.Connected=true
u.Callbacks={}
u.ClientId=nil
u.Transport="ws"
u.ConnectedAt=os.clock()
u.LastReceivedAt=os.clock()
u.HeartbeatSupported=false
t(u)


u.MessageConnection=u.WebSocket.OnMessage:Connect(function(y)
u.LastReceivedAt=os.clock()

local z,A=pcall(c.JSONDecode,c,y)
if not z or type(A)~="table"then
return
end

if A.type=="registered"then
u.ClientId=A.clientId
return
end

if A.type=="pong"then
u.HeartbeatSupported=true
return
end

task.spawn(function()
u:Send(u:HandleMessage(A))
end)
end)


u.CloseConnection=u.WebSocket.OnClose:Connect(function()
u.Connected=false
end)


if not u:Send(f())then
u:Close()
error"Failed to send WebSocket registration."
end

local y=os.clock()
repeat
task.wait(0.05)
until(
u.ClientId~=nil or
not u.Connected or
os.clock()-y>j
)

if u.ClientId==nil then
u:Close()
error"WebSocket registration was not acknowledged."
end


u.HeartbeatThread=task.spawn(function()
local z=0
while u.Connected do
task.wait(k)
if not u.Connected then
break
end

if not u:Send{type="ping"}then
u.Connected=false
break
end

if u.HeartbeatSupported then
if os.clock()-u.LastReceivedAt>l then
u.Connected=false
break
end
elseif os.clock()-u.LastReceivedAt>l then
if u:IsAlive()then
z=0
else
z+=1
if z>=3 then
u.Connected=false
break
end
end
end
end
end)

return u
end

function s.Send(t,u)
if not t.Connected then
return false
end

local v,w=pcall(c.JSONEncode,c,u)
if not v then
return false
end

local x=pcall(function()
t.WebSocket:Send(w)
end)
if not x then
t.Connected=false
end

return x
end

function s.Close(t)
t.Connected=false

if t.HeartbeatThread and coroutine.running()~=t.HeartbeatThread then
pcall(task.cancel,t.HeartbeatThread)
end

if t.MessageConnection then
pcall(function()
t.MessageConnection:Disconnect()
end)
end

if t.CloseConnection then
pcall(function()
t.CloseConnection:Disconnect()
end)
end

pcall(function()
t.WebSocket:Close()
end)
end

end


local t=setmetatable({},{__index=r});do
t.__index=t

function t.new(u)
local v=setmetatable({},t)

v.Connected=true
v.Callbacks={}
v.PollInterval=0.1
v.ClientId=nil
v.Transport="http"
u(v)

if not v:Register()then
v.Connected=false
error"Failed to register with the bridge server over HTTP."
end


v.PollThread=task.spawn(function()
local w=0

while v.Connected do
local x=false
local y,z=pcall(function()
local y=request{
Url="http://"..d.."/poll?clientId="..c:UrlEncode(v.ClientId),
Method="GET"
}

if y.StatusCode~=204 and y.StatusCode~=200 then
return y.StatusCode
end

if y.Body and y.Body~=""then
local z=c:JSONDecode(y.Body)
local A={}
if typeof(z)=="table"and z.type==nil and#z>0 then
A=z
elseif typeof(z)=="table"and z.type~=nil then
A={z}
end

for B,C in ipairs(A)do
x=true
task.spawn(function()
v:Respond(v:HandleMessage(C))
end)
end
end

return y.StatusCode
end)

if y and(z==200 or z==204)then
w=0
elseif y and z==404 then
v.Connected=false
break
else
w+=1
if w>=p then
v.Connected=false
break
end

task.wait(math.min(0.25*2^w,4))
end

if v.RetryWebSocketAt and os.clock()>=v.RetryWebSocketAt then
v.Connected=false
break
end

if not x then
task.wait(v.PollInterval)
end
end
end)

return v
end

function t.Register(u)
local v,w=pcall(function()
local v=request{
Url="http://"..d.."/register",
Method="POST",
Headers={["Content-Type"]="application/json"},
Body=c:JSONEncode(f()),
}
if v.StatusCode~=200 or not v.Body then
return nil
end

local w=c:JSONDecode(v.Body)
if type(w)~="table"or type(w.clientId)~="string"then
return nil
end

return w.clientId
end)

if not v or w==nil then
return false
end

u.ClientId=w
return true
end

function t.Respond(u,v)
local w=c:JSONEncode(v)

for x=1,3 do
local y,z=pcall(request,{
Url="http://"..d.."/respond",
Method="POST",
Headers={["Content-Type"]="application/json"},
Body=w,
})
if y and type(z)=="table"and z.StatusCode==200 then
return true
end

task.wait(0.25*x)
end

return false
end

function t.Close(u)
u.Connected=false
end
end


local function CanUseWebSocket()
return e and os.clock()>=q.httpOnlyUntil
end

local function RecordWebSocketFailure()
q.webSocketFailures+=1

if q.webSocketFailures>=n then
q.webSocketFailures=0
q.httpOnlyUntil=os.clock()+o
end
end

local function RecordBridgeEnded(u)
if u.Transport~="ws"then
return
end

if os.clock()-u.ConnectedAt<m then
RecordWebSocketFailure()
else
q.webSocketFailures=0
end
end


local function CreateBridge(u)

assert(r:IsAlive(),"The server is off.")

if CanUseWebSocket()then
local v,w=pcall(s.new,u)
if v then
return w
end

RecordWebSocketFailure()
end

local v=t.new(u)
if e then
v.RetryWebSocketAt=math.max(q.httpOnlyUntil,os.clock()+60)
end

return v
end

return{
CreateBridge=CreateBridge,
RecordBridgeEnded=RecordBridgeEnded,
}
end end function a.e():typeof(__modImpl())local b=a.cache.e if not b then b={c=__modImpl()}a.cache.e=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c)
local d=setmetatable(c,b)
d.Queue={}
d.QueueHead=1
d.QueueTail=0
d.ActiveWorkers=0
d.ManagerGeneration=0
d.IsDestroyed=false
d.TaskLibrary=c.TaskLibrary or task
d:Reset()
return d
end

function b.QueueOperation(c,...)
if c.IsDestroyed then return end
c.QueueTail+=1
c.Queue[c.QueueTail]=table.pack(...)
c:DrainQueue()
end

function b.DrainQueue(c,d)
if c.IsDestroyed then return end
if d~=nil and c.ManagerGeneration~=d then return end

local e=c.ManagerGeneration
while c.ActiveWorkers<c.MaxConcurrent and c.QueueHead<=c.QueueTail do
local f=c.Queue[c.QueueHead]
c.Queue[c.QueueHead]=nil
c.QueueHead+=1
if not f then continue end

c.ActiveWorkers+=1
c.TaskLibrary.defer(function()
local g=f
while g do
if not c.IsDestroyed and c.ManagerGeneration==e then
local h,i=pcall(
c.MainCallback,
table.unpack(g,1,g.n)
)
if not h then
if c.OnError then
pcall(
c.OnError,
i,
table.unpack(g,1,g.n)
)
end
end
end

if c.IsDestroyed or c.ManagerGeneration~=e or c.ActiveWorkers>c.MaxConcurrent then
break
end

if c.QueueHead<=c.QueueTail then
g=c.Queue[c.QueueHead]
c.Queue[c.QueueHead]=nil
c.QueueHead+=1
else
g=nil
end
end



c.ActiveWorkers=math.max(0,c.ActiveWorkers-1)
c:DrainQueue()
end)
end
end

function b.Reset(c)
if c.IsDestroyed then return end
c.Queue={}
c.QueueHead=1
c.QueueTail=0
c.ManagerGeneration+=1
c:DrainQueue()
end

function b.SetMaxConcurrent(c,d)
c.MaxConcurrent=math.max(1,math.floor(tonumber(d)or 1))
c:DrainQueue()
end

function b.Destroy(c)
if c.IsDestroyed then return end
c.IsDestroyed=true
table.clear(c.Queue)
c.QueueHead=1
c.QueueTail=0
end

b.Stop=b.Destroy

return b end function a.f():typeof(__modImpl())local b=a.cache.f if not b then b={c=__modImpl()}a.cache.f=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

local c={
mapped=true,
failed=true,
}

local d={
queued={mapping=true,deferred=true,awaiting_upload=true,failed=true,removed=true},
mapping={queued=true,deferred=true,awaiting_upload=true,failed=true,removed=true},
deferred={queued=true,awaiting_upload=true,failed=true,removed=true},
awaiting_upload={mapped=true,failed=true,removed=true},
mapped={removed=true},
failed={queued=true,removed=true},
removed={},
}

function b.new()
return setmetatable({
jobs={},
instances=setmetatable({},{__mode="v"}),
total=0,
processed=0,
skipped=0,
disabled=false,
statusDirty=false,
clientId=nil,
workers=nil,
configuredWorkers=0,
currentWorkers=0,
successesSinceWorkerAdjustment=0,
descendantConnection=nil,
initialScanRunning=false,
initialScanFinished=false,
generation=0,
session=nil,
stateVersion=0,
upload={
queue={},
head=1,
tail=0,
bytes=0,
thread=nil,
},
bridge=nil,
sourceCacheByHash={},
sourceCacheCheckedByHash={},
scriptHashByDebugId={},
},b)
end

function b.IsActiveSession(e,f,g,h)
return(
e.session==f and
e.generation==g and
e.clientId==h
)
end

function b.IsFinished(e,f)
local g=f==nil and e.processed or f
return e.disabled or(
e.initialScanFinished and
g>=e.total
)
end

function b.Reset(e,f,g)
e.generation+=1
e.session=g
e.stateVersion=0
e.currentWorkers=e.configuredWorkers
e.successesSinceWorkerAdjustment=0
e.jobs={}
e.instances=setmetatable({},{__mode="v"})
e.total=0
e.processed=0
e.skipped=0
e.statusDirty=true
e.disabled=false
e.clientId=f
e.scriptHashByDebugId={}
e.sourceCacheByHash={}
e.sourceCacheCheckedByHash={}
e.initialScanRunning=false
e.initialScanFinished=false
end

function b.EnsureJob(e,f)
local g=e.jobs[f]
if g then return g,false end

g={debugId=f,generation=e.generation}
e.jobs[f]=g
e.total+=1
e.stateVersion+=1
e.statusDirty=true
return g,true
end

function b.TrackJob(e,f)
local g=e.jobs[f]
if g and g.state~="failed"then return nil end

if not g then
g=e:EnsureJob(f)
else
g.generation=e.generation
end
g.mappingAttempts=0
e:SetJobState(g,"queued")
return g
end

function b.TryStartMapping(e,f)
if e.jobs[f.debugId]~=f or f.generation~=e.generation then return false end
if f.state~="queued"then return false end
e:SetJobState(f,"mapping")
return true
end

function b.CanDeferScanJob(e,f,g)
return(
f~=nil and
f.generation==g and
g==e.generation and
f.state=="queued"
)
end

function b.SetJobState(e,f,g)
local h=f.state
if h==g then return false end
if h~=nil and not d[h][g]then
error("Invalid script mapping transition: "..tostring(h).." -> "..tostring(g))
end

if h=="mapped"then
e.processed=math.max(0,e.processed-1)
elseif h=="failed"then
e.processed=math.max(0,e.processed-1)
e.skipped=math.max(0,e.skipped-1)
end

if g=="mapped"then
e.processed+=1
elseif g=="failed"then
e.processed+=1
e.skipped+=1
elseif g=="removed"then
e.total=math.max(0,e.total-1)
end

f.state=g
if c[h]or c[g]or g=="removed"then
e.stateVersion+=1
e.statusDirty=true
end
return true
end

return b end function a.g():typeof(__modImpl())local b=a.cache.g if not b then b={c=__modImpl()}a.cache.g=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b
local c=0

function b.new(d,e,f)
local g=math.max(0,math.floor(tonumber(e)or 0))
local h=math.max(g,c+1)
c=h
return setmetatable({
id=d,
startedAt=h,
generation=f,
revision=0,
started=false,
},b)
end

function b.NextRevision(d)
d.revision+=1
return d.revision
end

function b.MarkStarted(d)
d.started=true
end

return b end function a.h():typeof(__modImpl())local b=a.cache.h if not b then b={c=__modImpl()}a.cache.h=b end return b.c end end do local function __modImpl()

local b={}

function b.CanAttemptBuiltIn(c,d,e)
return(
c.builtinAttempted~=true and
c.builtinDisabled~=true and
d<=e
)
end

function b.MarkBuiltInAttempted(c)
c.builtinAttempted=true
end

function b.DisableBuiltIn(c)
c.builtinAttempted=true
c.builtinDisabled=true
c.useDirectBuiltin=false
end

return b end function a.i():typeof(__modImpl())local b=a.cache.i if not b then b={c=__modImpl()}a.cache.i=b end return b.c end end do local function __modImpl()

local b=a.i()

local c={}

function c.MaterializeServerFallback(d,e)
b.DisableBuiltIn(d)
if type(d.bytecode)=="string"then
return true
end

local f,g=e()
if not f then
return false,g
end

d.bytecode=g
return true
end

return c end function a.j():typeof(__modImpl())local b=a.cache.j if not b then b={c=__modImpl()}a.cache.j=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c,d)
c.configuredWorkers=d
c.currentWorkers=d
return setmetatable({pipeline=c},b)
end

function b.Reduce(c)
local d=c.pipeline
local e=math.max(4,math.floor(d.currentWorkers/2))
if e>=d.currentWorkers then return end

d.currentWorkers=e
d.successesSinceWorkerAdjustment=0
if d.workers then
d.workers:SetMaxConcurrent(e)
end
end

function b.RecordSuccess(c)
local d=c.pipeline
if d.currentWorkers>=d.configuredWorkers then return end

d.successesSinceWorkerAdjustment+=1
if d.successesSinceWorkerAdjustment<100 then return end

d.successesSinceWorkerAdjustment=0
d.currentWorkers+=1
if d.workers then
d.workers:SetMaxConcurrent(d.currentWorkers)
end
end

return b end function a.k():typeof(__modImpl())local b=a.cache.k if not b then b={c=__modImpl()}a.cache.k=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b

function b.new(c,d)
d=d or{}
return setmetatable({
pipeline=c,
clock=d.Clock or os.clock,
taskLibrary=d.TaskLibrary or task,
intervalSeconds=d.IntervalSeconds or 30,
maxDelaySeconds=d.MaxDelaySeconds or 300,
batchSize=d.BatchSize or 8,
thread=nil,
},b)
end

function b.Schedule(c,d)
local e=math.max(0,d.resyncRounds or 0)
local f=math.min(
c.intervalSeconds*(2^e),
c.maxDelaySeconds
)
d.nextResyncAt=c.clock()+f
end

function b.Cancel(c,d)
d.nextResyncAt=nil
d.resyncRounds=nil
end

function b.Defer(c,d)
d.nextResyncAt=c.clock()+c.intervalSeconds
end

function b.GetDue(c,d)
d=d or c.clock()
local e={}
for f,g in c.pipeline.jobs do
if(
g.generation==c.pipeline.generation and
g.state=="failed"and
type(g.nextResyncAt)=="number"and
g.nextResyncAt<=d
)then
table.insert(e,g)
end
end

table.sort(e,function(f,g)
if f.nextResyncAt==g.nextResyncAt then
return f.debugId<g.debugId
end
return f.nextResyncAt<g.nextResyncAt
end)
while#e>c.batchSize do
table.remove(e)
end
return e
end

function b.Claim(c,d,e)
e=e or c.clock()
if c.pipeline.jobs[d.debugId]~=d then return false end
if d.generation~=c.pipeline.generation or d.state~="failed"then return false end
if type(d.nextResyncAt)~="number"or d.nextResyncAt>e then return false end

d.resyncRounds=(d.resyncRounds or 0)+1
d.nextResyncAt=nil
d.errorMessage=nil
return c.pipeline:TrackJob(d.debugId)==d
end

function b.Start(c,d)
if c.thread then return end
c.thread=c.taskLibrary.spawn(function()
while not c.pipeline.stopped do
c.taskLibrary.wait(c.intervalSeconds)
pcall(d)
end
end)
end

function b.ProcessDue(c,d,e)
for f,g in c:GetDue()do
local h,i=pcall(d,g)
if not h then
if e then
e(g,i)
else
c:Defer(g)
end
end
end
end

return b end function a.l():typeof(__modImpl())local b=a.cache.l if not b then b={c=__modImpl()}a.cache.l=b end return b.c end end do local function __modImpl()

local b={}
b.__index=b


function b.new(c,d)
return setmetatable({
pipeline=c,
failedResync=d,
},b)
end

function b.Publish(c)
c.pipeline.statusDirty=true
end

function b.MarkMapped(c,d,e)
local f=c.pipeline
local g=f.jobs[d]
if g and(g.state=="mapped"or g.state=="failed"or g.state=="removed")then
return false
end

if not g then
g=f:EnsureJob(d)
end

f:SetJobState(g,"mapped")
if c.failedResync then c.failedResync:Cancel(g)end
g.prepared=nil
g.script=nil
if e~=false then c:Publish()end
return true
end

function b.MarkFailed(c,d,e,f)
local g=c.pipeline
local h=g.jobs[d]
if h and(h.state=="mapped"or h.state=="failed"or h.state=="removed")then
return false
end

if not h then
h=g:EnsureJob(d)
end

g:SetJobState(h,"failed")
if c.failedResync then c.failedResync:Schedule(h)end
h.errorMessage=tostring(e or"unknown error")
h.prepared=nil
h.script=nil
if f~=false then c:Publish()end
return true
end

return b end function a.m():typeof(__modImpl())local b=a.cache.m if not b then b={c=__modImpl()}a.cache.m=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.ScriptMappingPipeline
local d=b.HttpService
local e=b.BridgeURL
local f=b.JobStatus
local g=64
local h=8388608
local i=0.5
local j=5
local k=8

local function IsScriptMappingTransportReady(l)
return(
c.bridge~=nil and
c.bridge.Connected==true and
c.bridge.ClientId~=nil and
c.bridge.ClientId==l
)
end

local function UploadScriptSourceBatch(l,m)
if not l then return false end
if not IsScriptMappingTransportReady(l)then return false end
local n=c.generation
local o=c.session
if not o then return false end

local p={}
local q={}
for r,s in m or{}do
if s.kind=="remove"then
table.insert(q,s.debugId)
else
table.insert(p,{
debugId=s.debugId,
path=s.path,
source=s.source,
scriptHash=s.scriptHash,
})
end
end

local r=#p
local s=math.min(c.total,c.processed+r)
local t=c:IsFinished(s)
local u=o:NextRevision()

local v,w=pcall(request,{
Url="http://"..e.."/script-sources",
Method="POST",
Headers={
["Content-Type"]="application/json"
},
Body=d:JSONEncode{
clientId=l,
scripts=p,
removedScriptIds=q,
hasFinishedMapping=t,
sourcesToMap=c.total,
processedSources=s,
skippedSources=c.skipped,
mappingSessionId=o.id,
mappingSessionStartedAt=o.startedAt,
mappingRevision=u,
beginMappingSession=not o.started,
}
})

if not v or not w or w.StatusCode~=200 then return false,u end

if(
not c:IsActiveSession(o,n,l)
)then
return false,u,"stale_session"
end

local x=u
if type(w.Body)=="string"and w.Body~=""then
local y,z=pcall(function()
return d:JSONDecode(w.Body)
end)
if y and type(z)=="table"and type(z.acceptedMappingRevision)=="number"then
x=z.acceptedMappingRevision
end
end
if x~=u then return false,u end

o:MarkStarted()
return true,u
end

local function EnqueueScriptSourceUpload(l)
l.queuedBytes=if type(l.source)=="string"then#l.source else 0
c.upload.tail+=1
c.upload.queue[c.upload.tail]=l
c.upload.bytes+=l.queuedBytes
end

local function DequeueScriptSourceUpload()
if c.upload.head>c.upload.tail then return nil end
local l=c.upload.queue[c.upload.head]
c.upload.queue[c.upload.head]=nil
c.upload.head+=1
if l then c.upload.bytes=math.max(0,c.upload.bytes-(l.queuedBytes or 0))end
return l
end

local function ResetScriptSourceUploadQueue()
c.upload.queue={}
c.upload.head=1
c.upload.tail=0
c.upload.bytes=0
end

local function StartUploadQueue()
if c.upload.thread then return end

c.upload.thread=task.spawn(function()
while not c.stopped do
if not IsScriptMappingTransportReady(c.clientId)then
task.wait(i)
continue
end
if c.upload.head>c.upload.tail then
if c.statusDirty then
local l=c.stateVersion
local m=UploadScriptSourceBatch(
c.clientId,
{}
)
if m and c.stateVersion==l then
c.statusDirty=false
end
end
task.wait(i)
continue
end

local l={}
local m=0
while c.upload.head<=c.upload.tail and#l<g do
local n=c.upload.queue[c.upload.head]
local o=if n and type(n.source)=="string"then#n.source else 0
if#l>0 and m+o>h then break end

local p=DequeueScriptSourceUpload()
if not p then continue end
local q=c.jobs[p.debugId]
local r=p.generation==c.generation and q~=nil
local s=r and(
(p.kind=="source"and q.state=="awaiting_upload")or
(p.kind=="remove"and q.state=="removed")
)
if s then
table.insert(l,p)
m+=o
end
end
if#l==0 then continue end

local n=c.stateVersion
local o=UploadScriptSourceBatch(c.clientId,l)
if o then
local p=0
for q,r in l do
if r.kind=="source"and r.generation==c.generation then
if f:MarkMapped(r.debugId,false)then
p+=1
end
end
end
c.statusDirty=
c.stateVersion~=n+p
else
local p=false
for q=#l,1,-1 do
local r=l[q]
if r.generation~=c.generation then
continue
end

r.attempts=(r.attempts or 0)+1
if r.kind=="source"and r.attempts>=j then
p=f:MarkFailed(
r.debugId,
"Source upload failed after "..tostring(r.attempts).." attempts.",
false
)or p
else
EnqueueScriptSourceUpload(r)
end
end
if p then f:Publish()end
local q=l[1]and l[1].attempts or 1
task.wait(math.min(2^math.max(0,q-1),k))
end

task.wait()
end
end)
end

return{
EnqueueScriptSourceUpload=EnqueueScriptSourceUpload,
IsScriptMappingTransportReady=IsScriptMappingTransportReady,
ResetScriptSourceUploadQueue=ResetScriptSourceUploadQueue,
StartUploadQueue=StartUploadQueue,
UploadQueueMaxBytes=33554432,
}
end end function a.n():typeof(__modImpl())local b=a.cache.n if not b then b={c=__modImpl()}a.cache.n=b end return b.c end end do local function __modImpl()

return function(b)
local c=a.a()
local d=b.ScriptMappingPipeline
local e=b.HttpService
local f=b.BridgeURL
local g=b.StripDecompilerBanner
local h=b.base64_encode
local i=b.BuiltInDecompile
local j=b.GetScriptHash
local k=b.DecompilerAttemptState
local l=b.PreparedScript
local m=b.Concurrency
local n=256
local o=2
local p=3
local q=8
local r=65
local s=1024
local t={
providerId=nil,
expiresAt=0,
refreshToken=nil,
blockedBuiltinUntil=0,
}
local u={
startedAt=nil,
lastAt=nil,
samples=0,
lastReportAt=0,
revision=0,
}

local function RunWithTimeout(v,w)
local x=false
local y=false
local z

local A=task.spawn(function()
y,z=pcall(w)
x=true
end)

local B=os.clock()+v
while not x and os.clock()<B do
task.wait(0.05)
end

if not x then
pcall(task.cancel,A)
return false,"Timed out after "..tostring(v).."s."
end

if not y then
return false,z
end

return true,z
end

local function IsUnusableDecompiledSource(v)
if type(v)~="string"then
return true
end

local w=string.find(v,"%S")
if not w then
return true
end

local x=w+s-1
local y=string.lower(string.sub(v,w,x))

if string.find(y,"failed to decompile",1,true)then
return true
end

if string.find(y,"decompiler server not active",1,true)then
return true
end

if string.find(y,"decompiler is not active",1,true)then
return true
end

return false
end

local function RememberScriptSourceForHash(v,w)
if type(v)~="string"or v==""then return false end
if IsUnusableDecompiledSource(w)then return false end

d.sourceCacheByHash[v]=w
d.sourceCacheCheckedByHash[v]=true
return true
end

local function ReadScriptHash(v)
if type(j)~="function"then return nil end

local w,x=RunWithTimeout(o,function()
return j(v)
end)

if not w or type(x)~="string"or x==""then
return nil
end

return x
end

local function GetScriptHashForInstance(v)
local w=v:GetDebugId()
if d.scriptHashByDebugId[w]~=nil then
return d.scriptHashByDebugId[w]or nil
end

local x=ReadScriptHash(v)
d.scriptHashByDebugId[w]=x or false
return x
end

local function FetchCachedScriptSourceBatch(v,w)
if#w==0 then return true end

local x,y=pcall(request,{
Url="http://"..f.."/script-source-cache",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode{
clientId=v,
hashes=w,
},
})

if not x or type(y)~="table"or y.StatusCode~=200 or type(y.Body)~="string"then
return false
end

local z,A=pcall(function()
return e:JSONDecode(y.Body)
end)
if not z or type(A)~="table"or type(A.sources)~="table"then
return false
end

for B,C in ipairs(A.sources)do
if type(C)=="table"then
RememberScriptSourceForHash(C.scriptHash,C.source)
end
end

return true
end

local function FetchCachedScriptSources(v,w)
if type(request)~="function"then return end
if type(v)~="string"or v==""then return end
if type(w)~="table"then return end

local x={}
local y={}
local function flush()
local z=FetchCachedScriptSourceBatch(v,x)
if z then
for A,B in x do
d.sourceCacheCheckedByHash[B]=true
end
end
table.clear(x)
end

for z,A in ipairs(w)do
if(
type(A)=="string"and
A~=""and
not d.sourceCacheByHash[A]and
not d.sourceCacheCheckedByHash[A]and
not y[A]
)then
y[A]=true
table.insert(x,A)
if#x>=n then
flush()
end
end
end

flush()
end

local function ReadScriptBytecode(v)
local w,x=RunWithTimeout(p,function()
return getscriptbytecode(v)
end)
if not w or x==nil then
return false,x or"Failed to read script bytecode."
end
return true,x
end

local function TryBuiltInDecompile(v)
if type(i)~="function"then
return nil,0,"Executor built-in decompile is unavailable.",false
end

local w=os.clock()
local x,y=RunWithTimeout(q,function()
return i(v)
end)
local z=math.floor((os.clock()-w)*1000)
if not x then
local A=tostring(y or"Built-in decompile failed.")
return nil,z,A,string.find(A,"Timed out",1,true)~=nil
end
if type(y)~="string"or y==""or IsUnusableDecompiledSource(y)then
return nil,z,"Built-in decompile returned no source.",false
end


return c.clean(g(y)),z
end

local function IsActiveMappingContext(v,w)
return(
v==d.generation and
w~=nil and
w==d.clientId
)
end

local function RefreshDecompilerPlan(v,w,x)
w=w or d.generation
x=x or d.clientId
if not IsActiveMappingContext(w,x)then return nil end
local y=os.clock()
if not v and t.expiresAt>y then
return t.providerId
end
if t.refreshToken then
local z=y+2
repeat task.wait()until not t.refreshToken or os.clock()>=z
return t.providerId
end
if type(request)~="function"then return nil end

local z={}
t.refreshToken=z

local A,B=RunWithTimeout(5,function()
return request{
Url="http://"..f.."/decompile-plan?clientId="..e:UrlEncode(x),
Method="GET",
Headers={Accept=
"application/json",
},
}
end)
if t.refreshToken~=z then return nil end
t.refreshToken=nil
if not IsActiveMappingContext(w,x)then return nil end
if not A or type(B)~="table"or B.StatusCode~=200 or type(B.Body)~="string"then
t.providerId=nil
t.expiresAt=y+0.25
return nil
end

local C,D=pcall(function()
return e:JSONDecode(B.Body)
end)
if not C or type(D)~="table"then
t.providerId=nil
t.expiresAt=y+0.25
return nil
end

t.providerId=if type(D.providerId)=="string"then D.providerId else nil
local E=math.max(0.25,math.min((tonumber(D.ttlMs)or 1000)/1000,5))
t.expiresAt=os.clock()+E
return t.providerId
end

local function ShouldUseDirectBuiltIn(v,w,x)
if v~="builtin"then return false end
if t.blockedBuiltinUntil>os.clock()then return false end
return type(i)=="function"and RefreshDecompilerPlan(false,w,x)=="builtin"
end

local function PostBuiltInObservation(v,w,x)
if not IsActiveMappingContext(w,x)then return end
local y=d.session
if not y then return end
u.revision+=1
v.clientId=x
v.providerId="builtin"
v.observationSessionId=y.id
v.observationSessionStartedAt=y.startedAt
v.observationRevision=u.revision
v.beginObservationSession=true
task.defer(function()
if not IsActiveMappingContext(w,x)then return end
pcall(request,{
Url="http://"..f.."/decompiler-observations",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode(v),
})
end)
end

local function ReportBuiltInDecompileSuccess(v,w,x)
if not IsActiveMappingContext(w,x)then return end
local y=os.clock()
if u.lastAt==nil or y-u.lastAt>2 then
u.startedAt=y
u.samples=0
end

u.lastAt=y
u.startedAt=u.startedAt or y
u.samples+=1
if y-u.startedAt<0.25 then return end
if y-u.lastReportAt<0.5 then return end
u.lastReportAt=y

local z=math.max(0.001,y-u.startedAt)
PostBuiltInObservation({
latencyMs=v,
successCount=u.samples,
throughputPerSecond=u.samples/z,
throughputWindowMs=z*1000,
throughputSamples=u.samples,
},w,x)
end

local function ReportBuiltInDecompileFailure(v,w,x,y,z)
if not IsActiveMappingContext(y,z)then return end
t.providerId=nil
t.expiresAt=0
t.blockedBuiltinUntil=os.clock()+5
if x==true then m:Reduce()end
PostBuiltInObservation({
latencyMs=w,
errorMessage=tostring(v or"Built-in decompile failed."),
timedOut=x==true,
},y,z)
end

local function RequestServerDecompile(v,w,x,y)
if type(request)~="function"then
return nil,"request function is unavailable"
end

w=if type(w)=="table"then w else{}
local z={
clientId=y,
bytecode=h(v),
builtinAvailable=type(i)=="function",
}
if type(w.builtinSource)=="string"then
z.builtinSource=w.builtinSource
end
if type(w.builtinLatencyMs)=="number"then
z.builtinLatencyMs=w.builtinLatencyMs
end
if type(w.requestedProvider)=="string"then
z.requestedProvider=w.requestedProvider
end
if type(w.disabledProviders)=="table"then
z.disabledProviders=w.disabledProviders
end

local A,B=RunWithTimeout(r,function()
return request{
Url="http://"..f.."/decompile",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=e:JSONEncode(z),
}
end)
if not A then
return nil,tostring(B)
end

if type(B)~="table"or type(B.Body)~="string"then
return nil,"Decompile server returned no response body."
end

local C,D=pcall(function()
return e:JSONDecode(B.Body)
end)
if not C or type(D)~="table"then
return nil,"Decompile server returned invalid JSON."
end

local E
if type(D.attemptedProviders)=="table"and type(D.attemptedProviders[1])=="string"then
E=D.attemptedProviders[1]
end

if D.ok==true and type(D.source)=="string"and D.source~=""then
if IsUnusableDecompiledSource(D.source)then
return nil,D.source,false,E
end
return g(D.source),nil,false,E
end
if D.needsBuiltin==true and D.providerId=="builtin"then
return nil,nil,true,E
end

if type(D.error)=="string"and D.error~=""then
return nil,D.error,false,E
end
if type(D.attempts)=="table"then
return nil,table.concat(D.attempts,"\n\n"),false,E
end

return nil,"Decompile server failed without a detailed error.",false,E
end

local function PrepareScriptForMapping(v,w,x,y,z)
x=x or d.generation
y=y or d.clientId
local A=v:GetDebugId()
local B=GetScriptHashForInstance(v)
if w and B then
FetchCachedScriptSources(y,{B})
end

local C=B and d.sourceCacheByHash[B]or nil
if C then
if IsUnusableDecompiledSource(C)then
d.sourceCacheByHash[B]=nil
else
return{
debugId=A,
scriptHash=B,
source=C,
}
end
end

local D=RefreshDecompilerPlan(false,x,y)
local E=z or D
local F=z=="builtin"
if F or ShouldUseDirectBuiltIn(E,x,y)then
return{
debugId=A,
scriptHash=B,
retryProviderId=z,
useDirectBuiltin=true,
forceDirectBuiltinRetry=F,
}
end

local G,H=ReadScriptBytecode(v)
if not G then
return nil,H
end

return{
debugId=A,
scriptHash=B,
bytecode=H,
retryProviderId=z,
}
end

local function BuildServerOptions(v,w)
local x={}
if type(v.retryProviderId)=="string"then
x.requestedProvider=v.retryProviderId
end
if type(w)=="table"then
for y,z in w do
x[y]=z
end
end
return if next(x)==nil then nil else x
end

local function TakeRetryServerOptions(v,w)
local x=BuildServerOptions(v,w)
v.retryProviderId=nil
return x
end

local function DecompileScriptSource(v,w,x,y)
x=x or d.generation
y=y or d.clientId
local z
if not w then
w,z=PrepareScriptForMapping(v,true,x,y)
end
if not w then
return nil,z or"Failed to prepare script for decompile.",nil,nil
end

if type(w.source)=="string"and w.source~=""then
return w.source,nil,w.scriptHash,w
end
if w.useDirectBuiltin==true then
local A=w.forceDirectBuiltinRetry==true or
k.CanAttemptBuiltIn(
w,
t.blockedBuiltinUntil,
os.clock()
)
if A then
w.retryProviderId=nil
w.forceDirectBuiltinRetry=nil
w.initialProviderId=w.initialProviderId or"builtin"
k.MarkBuiltInAttempted(w)
local B,C,D,E=TryBuiltInDecompile(v)
if B then
ReportBuiltInDecompileSuccess(C,x,y)
if w.scriptHash then
RememberScriptSourceForHash(w.scriptHash,B)
end
return B,nil,w.scriptHash,w
end

k.DisableBuiltIn(w)
ReportBuiltInDecompileFailure(D,C,E,x,y)
end
local B,C=l.MaterializeServerFallback(w,function()
return ReadScriptBytecode(v)
end)
if not B then
return nil,C,w.scriptHash,w
end
end

if type(w.bytecode)~="string"then
return nil,"Prepared script is missing bytecode.",w.scriptHash,w
end

local A=TakeRetryServerOptions(
w,
if w.builtinDisabled==true then{disabledProviders={"builtin"}}else nil
)
local B,C,D,E=RequestServerDecompile(
w.bytecode,
A,
x,
y
)
if not w.initialProviderId and type(E)=="string"then
w.initialProviderId=E
end
if D then
local F=k.CanAttemptBuiltIn(
w,
t.blockedBuiltinUntil,
os.clock()
)
if F then
k.MarkBuiltInAttempted(w)
local G,H,I,J=TryBuiltInDecompile(v)
if G then
ReportBuiltInDecompileSuccess(H,x,y)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
requestedProvider="builtin",
builtinSource=G,
builtinLatencyMs=H,
}),x,y)
else
k.DisableBuiltIn(w)
ReportBuiltInDecompileFailure(I,H,J,x,y)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
disabledProviders={"builtin"},
}),x,y)
end
else
k.DisableBuiltIn(w)
B,C=RequestServerDecompile(w.bytecode,BuildServerOptions(w,{
disabledProviders={"builtin"},
}),x,y)
end
end
if not B then
return nil,C,w.scriptHash,w
end

if w.scriptHash then
RememberScriptSourceForHash(w.scriptHash,B)
end
return B,nil,w.scriptHash,w
end

local function ResetDecompilerClient()
t.providerId=nil
t.expiresAt=0
t.refreshToken=nil
t.blockedBuiltinUntil=0
u.startedAt=nil
u.lastAt=nil
u.samples=0
u.lastReportAt=0
u.revision=0
end

return{
DecompileScriptSource=DecompileScriptSource,
FetchCachedScriptSources=FetchCachedScriptSources,
GetScriptHashForInstance=GetScriptHashForInstance,
PrepareScriptForMapping=PrepareScriptForMapping,
RefreshDecompilerPlan=RefreshDecompilerPlan,
ResetDecompilerClient=ResetDecompilerClient,
TakeRetryServerOptions=TakeRetryServerOptions,
}
end end function a.o():typeof(__modImpl())local b=a.cache.o if not b then b={c=__modImpl()}a.cache.o=b end return b.c end end do local function __modImpl()

return function(b)
local c=a.a()
local d=b.ScriptMappingPipeline
local e=b.WorkerPool
local f=b.UploadSession
local g=b.GenerateSessionGuid
local h=b.CoreGui
local i=b.CorePackages
local j=b.ScriptContext
local k=b.getnilinstances
local l=b.WorkerCount
local m=b.Concurrency
local n=b.JobStatus
local o=b.FailedResync
local p=b.UploadClient
local q=b.DecompilerClient
local r=p.EnqueueScriptSourceUpload
local s=p.IsScriptMappingTransportReady
local t=p.ResetScriptSourceUploadQueue
local u=q.DecompileScriptSource
local v=q.FetchCachedScriptSources
local w=q.GetScriptHashForInstance
local x=q.PrepareScriptForMapping
local y=q.RefreshDecompilerPlan
local z=q.ResetDecompilerClient
local A=4
local B=8
local C=256
local D

local function PublishCurrentMappingStatus()
n:Publish()
end

local function RemoveScriptFromMapping(E,F)
local G=d.jobs[E]
if F~=d.generation or not G or G.state=="removed"then return end

d.instances[E]=nil
d:SetJobState(G,"removed")
G.script=nil
G.prepared=nil
r{
kind="remove",
debugId=E,
generation=F,
attempts=0,
}
end

local function AttachScriptToMappingJob(E,F)
E.script=F
d.instances[E.debugId]=F
if E.destroyingConnection then return end
local G=E.generation
E.destroyingConnection=F.Destroying:Once(function()
RemoveScriptFromMapping(E.debugId,G)
end)
end

local function TrackScriptForMapping(E)
return d:TrackJob(E)~=nil
end

local function DeferScriptMappingUntilTransport(E,F,G,H)
local I=H or E:GetDebugId()
local J=d.jobs[I]
if G~=d.generation or not J then return end
if J.state=="mapped"or J.state=="failed"or J.state=="removed"then return end

d:SetJobState(J,"deferred")
AttachScriptToMappingJob(J,E)
J.prepared=F
end

local function RetryScriptMapping(E,F,G,H,I)
local J=I or E:GetDebugId()
local K=d.jobs[J]
if G~=d.generation or not K then return end
if K.state=="mapped"or K.state=="failed"or K.state=="removed"then return end
if string.find(tostring(H),"Timed out",1,true)then
m:Reduce()
end

K.mappingAttempts=(K.mappingAttempts or 0)+1
if K.mappingAttempts>=A then
n:MarkFailed(J,H or"Failed to prepare or decompile script source.")
return
end

d:SetJobState(K,"queued")
AttachScriptToMappingJob(K,E)
K.prepared=F
local L=math.min(2^math.max(0,K.mappingAttempts-1),B)
task.delay(L,function()
if G~=d.generation or K.generation~=G then return end
if K.state~="queued"then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,J)
return
end

d.workers:QueueOperation(E,F,G,J)
end)
end

local function QueueMappedScriptSource(E,F,G,H,I)
local J=I or E:GetDebugId()
local K=d.jobs[J]
if not K then
TrackScriptForMapping(J)
K=d.jobs[J]
elseif K.state=="failed"then
TrackScriptForMapping(J)
elseif K.state=="mapped"or K.state=="awaiting_upload"or K.state=="removed"then
return false
end

local L=c.clean(E:GetFullName())
AttachScriptToMappingJob(K,E)

d:SetJobState(K,"awaiting_upload")
r{
kind="source",
debugId=J,
path=L,
source=F,
scriptHash=G,
attempts=0,
generation=H,
}
return true
end

local function MapScriptSource(E,F,G,H)
if G~=d.generation then return end

local I=H or E:GetDebugId()
local J=d.jobs[I]
if not J or J.state~="queued"then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,I)
return
end
if not d:TryStartMapping(J)then return end

while d.upload.bytes>=p.UploadQueueMaxBytes do
if G~=d.generation then return end
if not s(d.clientId)then
DeferScriptMappingUntilTransport(E,F,G,I)
return
end
task.wait(0.05)
end

AttachScriptToMappingJob(J,E)
local K=d.clientId
if not F then
local L
F,L=x(
E,
true,
G,
K,
J.initialProviderId
)
if not F then
RetryScriptMapping(E,nil,G,L,I)
return
end
end
J.prepared=F
local L,M,N,O=u(
E,
F,
G,
K
)
J.prepared=O
if not J.initialProviderId and O then
J.initialProviderId=O.initialProviderId
end
if not L then
RetryScriptMapping(E,O,G,M,I)
return
end
if G~=d.generation then return end
if d.jobs[I]~=J then return end
if J.state=="mapped"or J.state=="failed"or J.state=="removed"then return end
J.mappingAttempts=0
m:RecordSuccess()

QueueMappedScriptSource(E,L,N,G,I)
end

D=function(E,F,G,H,I)
if H~=d.generation or type(I)~="string"then return end
RetryScriptMapping(F,G,H,tostring(E),I)
end

d.workers=e.new{
MaxConcurrent=l,
MainCallback=MapScriptSource,
OnError=D,
}

local function GetScriptByDebugId(E)
local F=d.instances[E]
if F then
return F
end

for G,H in game:QueryDescendants"LuaSourceContainer"do
if H.ClassName=="Script"and H.RunContext~=Enum.RunContext.Client then continue end
if H:GetDebugId()~=E then continue end

d.instances[E]=H
return H
end

for G,H in k()do
if not H:IsA"LuaSourceContainer"then continue end

if H.ClassName=="Script"and H.RunContext~=Enum.RunContext.Client then continue end
if H:GetDebugId()~=E then continue end

d.instances[E]=H
return H
end

return nil
end

local function RetryFailedScripts()
if not s(d.clientId)then return end

o:ProcessDue(function(E)
local F=GetScriptByDebugId(E.debugId)
if not F then
o:Defer(E)
return
end
if not o:Claim(E)then return end

AttachScriptToMappingJob(E,F)
d.workers:QueueOperation(
F,
nil,
E.generation,
E.debugId
)
end,function(E,F)
if E.state=="failed"then
o:Defer(E)
else
n:MarkFailed(
E.debugId,
"Failed to run periodic resync: "..tostring(F)
)
end
end)
end

local function StartFailedScriptResync()
o:Start(RetryFailedScripts)
end

local function IsCandidateScriptForMapping(E)
local F=(
E.ClassName=="Script"and(
E.RunContext==Enum.RunContext.Server or
E.RunContext==Enum.RunContext.Legacy
)
)
if F then return false end

local G=(
E.RobloxLocked or
E:IsDescendantOf(h)or
E:IsDescendantOf(i)or
E:IsDescendantOf(j)
)
if G then return false end

local H=E:GetDebugId()
if d.jobs[H]then return false end

return true
end

local function QueueScriptForMapping(E,F)
local G=E:GetDebugId()
if not TrackScriptForMapping(G)then return end
AttachScriptToMappingJob(d.jobs[G],E)

n:Publish()
local H=d.generation
if s(d.clientId)then
d.workers:QueueOperation(E,F,H,G)
else
DeferScriptMappingUntilTransport(E,F,H,G)
end
end

local function ResumeDeferredScriptMappings()
if not s(d.clientId)then return end

for E,F in d.jobs do
if F.generation==d.generation and F.state=="deferred"then
d:SetJobState(F,"queued")
d.workers:QueueOperation(F.script,F.prepared,F.generation,E)
end
end
end

local function StartScriptMapping(E)
if not s(E)then return end

d.clientId=E
y(true,d.generation,E)

if not d.descendantConnection then
d.descendantConnection=game.DescendantAdded:Connect(function(F)
if not F:IsA"LuaSourceContainer"then
return
end

if not IsCandidateScriptForMapping(F)then return end
QueueScriptForMapping(F)
end)
end

if d.initialScanRunning or d.initialScanFinished then return end
d.initialScanRunning=true
local F=d.generation


task.spawn(function()
local G={}
local H=false local
I=pcall(function()
local I={
game:QueryDescendants"LuaSourceContainer",
k()
}
local J={}

for K,L in I do
for M,N in L do
if F~=d.generation then return end
local O,P=pcall(function()
if not N:IsA"LuaSourceContainer"then return nil end
if not IsCandidateScriptForMapping(N)then return nil end
return N:GetDebugId()
end)
if not O then
continue
end
if not P then continue end
if J[P]then continue end
J[P]=true
if not TrackScriptForMapping(P)then continue end
AttachScriptToMappingJob(d.jobs[P],N)
table.insert(G,{script=N,debugId=P})
end
end

n:Publish()

local K={}
local L={}
local function flushPreparedScripts()
v(E,K)
for M,N in L do
if F~=d.generation then return end
if s(E)then
d.workers:QueueOperation(N.script,nil,F,N.debugId)
else
DeferScriptMappingUntilTransport(N.script,nil,F,N.debugId)
end
end
table.clear(K)
table.clear(L)
end

for M,N in G do
if F~=d.generation then return end
local O=w(N.script)
if O then table.insert(K,O)end
table.insert(L,N)

if#L>=C then
flushPreparedScripts()
end
if M%250==0 then task.wait()end
end
flushPreparedScripts()

H=true
end)

if F~=d.generation then return end
d.initialScanRunning=false
if I and H then
d.initialScanFinished=true
d.stateVersion+=1
PublishCurrentMappingStatus()
return
end

for J,K in G do
local L=d.jobs[K.debugId]
if d:CanDeferScanJob(L,F)then
local M,N=pcall(
DeferScriptMappingUntilTransport,
K.script,
L.prepared,
F,
K.debugId
)
if not M then
local O,P=pcall(
RetryScriptMapping,
K.script,
L.prepared,
F,
tostring(N),
K.debugId
)
if not O then
n:MarkFailed(
K.debugId,
"Scan recovery failed: "..tostring(P),
false
)
end
end
end
end
task.delay(1,function()
ResumeDeferredScriptMappings()
StartScriptMapping(E)
end)
end)
end

local function ResetScriptMappingState(E)
for F,G in d.jobs do
if G.destroyingConnection then G.destroyingConnection:Disconnect()end
end
local F=d.descendantConnection
local G=d.generation+1
local H=f.new(
g(),
DateTime.now().UnixTimestampMillis,
G
)
d:Reset(E,H)
z()

if F then
F:Disconnect()
d.descendantConnection=nil
end

if d.workers then
d.workers:SetMaxConcurrent(d.currentWorkers)
d.workers:Reset()
end

t()
end

return{
DecompileScriptSource=u,
GetScriptByDebugId=GetScriptByDebugId,
QueueMappedScriptSource=QueueMappedScriptSource,
ResetScriptMappingState=ResetScriptMappingState,
ResumeDeferredScriptMappings=ResumeDeferredScriptMappings,
StartFailedScriptResync=StartFailedScriptResync,
StartScriptMapping=StartScriptMapping,
}
end end function a.p():typeof(__modImpl())local b=a.cache.p if not b then b={c=__modImpl()}a.cache.p=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=b.Console
local e=b.Encode
local f=b.LogService


local g={260,261,262,266,274,277,278,279,288,289,290,296,297,298,302,1024,1025,1026,1027,1028,1029,1030}


local h="already loaded"

local function Compile(i,j)
local k,l=loadstring(i,"="..j)
if not k then error(l,0)end
return k
end

c:BindToType("execute",function(i)
local j=string.match(tostring(i.label or"mcp"),"([^/\\]+)$")or"mcp"
local k=Compile(i.source,j)
local l=if i.setup then Compile(i.setup,"setup")else nil
local m=d.count
local n,o="running"
task.defer(function()
setthreadidentity(i.threadContext or 8)
local p,q=xpcall(function()
local p=k()
if p==h then return p end
if l then l()end
return nil
end,function(p)

return(string.gsub(debug.traceback(tostring(p),2),"\n[^\n]*\n[^\n]*\n*$",""))
end)
n=if not p then"failed"elseif q then q else"finished"
if not p then
o=q

task.spawn(error,q,0)
end
end)

local p=os.clock()+math.clamp(tonumber(i.waitSeconds)or 2,0,60)
while n=="running"and os.clock()<p do
task.wait()
end
return n,{error=o,printed=d:Since(m)}
end)

c:BindToType("rejoin",function()
local i=b.GuiService:GetErrorCode()
if i.Value==0 then error("The game is still connected.",0)end
local j='"'..b.GuiService:GetErrorMessage()..'" ('..i.Name..")"
if not table.find(g,i.Value)then
error("Roblox shows "..j..". That is no lost connection, so tell the user instead of joining again.",0)
end
b.TeleportService:Teleport(game.PlaceId,b.Players.LocalPlayer)
return j
end)

c:BindToType("start-script-mapping",function()
return b.RequestScriptMapping()
end)

c:BindToType("get-console-output",function(i)
return d:Report(f:GetLogHistory(),{
limit=math.clamp(tonumber(i.limit)or 20,1,200),
level=i.level,
filter=i.filter,
sinceSeconds=i.sinceSeconds,
oldestFirst=i.logsOrder=="OldestFirst",
summaryOnly=i.summaryOnly==true,
})
end)

c:BindToType("get-data-by-code",function(i)
local j=Compile(i.source,"mcp")
local k=d.count
setthreadidentity(i.threadContext or 8)
local l=table.pack(j())
setthreadidentity(8)
return e.values(l,i.maxStringChars),{printed=d:Since(k)}
end)
end end function a.q():typeof(__modImpl())local b=a.cache.q if not b then b={c=__modImpl()}a.cache.q=b end return b.c end end do local function __modImpl()


return function(b,c)
if not b then error(c,0)end
return b
end end function a.r():typeof(__modImpl())local b=a.cache.r if not b then b={c=__modImpl()}a.cache.r=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.r()
local e=b.ScriptMappingPipeline
local f=b.GetScriptByDebugId
local g=b.DecompileScriptSource
local h=b.QueueMappedScriptSource
local i=b.Resolve


c:BindToType("get-script-content",function(j)
local k
if j.debugId then

k=f(j.debugId)
d(k,"No live script instance found for ScriptProxy with DebugId: "..tostring(j.debugId))
else
setthreadidentity(8)
k=if j.path then i(j.path)else d(loadstring(j.source,"=mcp"))()
d(typeof(k)=="Instance","Script instance is not an instance.")
d(k:IsA"LuaSourceContainer",k:GetFullName().." is a "..k.ClassName..", not a script.")
d(not(
k.ClassName=="Script"and
k.RunContext~=Enum.RunContext.Client
),"Script instance is a server-only Script.")
end

local l,m,n=g(
k,
nil,
e.generation,
e.clientId
)
d(l,"Failed to decompile script: "..tostring(m))

local o=k:GetDebugId()
local p=e.jobs[o]
if e.clientId and(not p or p.state~="mapped")then
h(
k,
l,
n,
e.generation,
o
)
end
return l
end)
end end function a.s():typeof(__modImpl())local b=a.cache.s if not b then b={c=__modImpl()}a.cache.s=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=b.MarketplaceService
local e=b.RobloxReplicatedStorage
local f=b.Encode
local g=b.Resolve
local h=300

local function Detail(i)
local j
if i:IsA"ValueBase"then
j="Value"
elseif i:IsA"TextLabel"or i:IsA"TextButton"or i:IsA"TextBox"then
j="Text"
else
return""
end
return" "..j.." = "..f.value(i[j],80)
end

local function Title(i)
local j=#i:GetChildren()
return i.Name.." ["..i.ClassName.."]"..(if j>0 then" "..j else"")
end

c:BindToType("search-instances",function(i)
local j=g(i.root):QueryDescendants(i.selector)
if#j==0 then return"0 found."end

local k=math.clamp(tonumber(i.limit)or 20,1,100)
local l={#j.." found"..(if#j>k then", the first "..k..":"else":")}
for m=1,math.min(k,#j)do
local n=j[m]
local o,p=pcall(Detail,n)
table.insert(l,n:GetFullName().." ["..n.ClassName.."]"..(if o then p else""))
end
return table.concat(l,"\n")
end)

c:BindToType("get-game-info",function(i)
local j={PlaceId=game.PlaceId,GameId=game.GameId,PlaceVersion=game.PlaceVersion,JobId=game.JobId}
local k,l=pcall(d.GetProductInfo,d,game.PlaceId)
if k then
j.PlaceName=l.Name
j.Creator=l.Creator.Name
j.CreatorType=l.Creator.CreatorType
j.CreatorId=l.Creator.CreatorTargetId
j.PlaceDescription=if i.includeDescription==true then l.Description else nil
else
j.PlaceName="unknown: "..tostring(l)
end
local m,n=pcall(function()return e.GetServerType:InvokeServer()end)
j.ServerType=if m then n else"unknown: "..tostring(n)
return f.value(j,5000)
end)

c:BindToType("get-descendants-tree",function(i)
local j=g(i.root)
local k=math.clamp(tonumber(i.maxDepth)or 2,0,5)
local l=math.clamp(tonumber(i.maxChildren)or 20,1,30)
local m=if i.classFilter~=""then i.classFilter else nil
local n={Title(j)}

if i.summaryOnly==true then
local o,p,q=0,{},{}
local function count(r,s)
if s>k then return end
for t,u in r:GetChildren()do
if not m or u:IsA(m)then
o+=1
if not p[u.ClassName]then table.insert(q,u.ClassName)end
p[u.ClassName]=(p[u.ClassName]or 0)+1
end
count(u,s+1)
end
end
count(j,1)
table.sort(q,function(r,s)
if p[r]~=p[s]then return p[r]>p[s]end
return r<s
end)
for r,s in q do q[r]=s.." "..p[s]end
local r=if m then" "..m else""
table.insert(n,o..r.." below it down to depth "..k..": "..table.concat(q,", "))
return table.concat(n,"\n")
end

local o=h
local function draw(p,q)
local r=string.rep("  ",q)
local s,t=p:GetChildren(),0
for u,v in s do
if t>=l or o<=0 then
table.insert(n,r.."... "..#s-u+1 .." more")
return
end
local w=not m or v:IsA(m)
if not w and q>=k then continue end

table.insert(n,r..Title(v))
local x=#n
if q<k then draw(v,q+1)end

if not w and#n==x then
table.remove(n)
continue
end
t+=1
o-=1
end
end
if k>0 then draw(j,1)end
return table.concat(n,"\n")
end)
end end function a.t():typeof(__modImpl())local b=a.cache.t if not b then b={c=__modImpl()}a.cache.t=b end return b.c end end do local function __modImpl()

local b=a.r()
local c="https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"


return function()
if getgenv().Cobalt then return getgenv().Cobalt end

local d,e=pcall(function()loadstring(game:HttpGet(c))()end)
b(d,"Failed to load Cobalt: "..tostring(e))
local f=os.clock()+10
while not getgenv().Cobalt and os.clock()<f do task.wait(0.1)end
return b(getgenv().Cobalt,"Cobalt loaded but failed to initialize within 10 seconds.")
end end function a.u():typeof(__modImpl())local b=a.cache.u if not b then b={c=__modImpl()}a.cache.u=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.r()
local e=b.Encode
local f=a.u()


local function DescribeCall(g,h)
local i="  "..g.."."
if typeof(h.Origin)=="Instance"then
i..=" from "..h.Origin:GetFullName()..(if h.Line then":"..h.Line else"")
elseif h.IsExecutor then
i..=" from the executor"
end
i..=": "..(if h.Arguments.n==0 then"no arguments"else e.values(h.Arguments))
if h.InvokeResult then i..=" returned "..e.values(h.InvokeResult)end
return(string.gsub(i,"\n","\n    "))
end

local function List(g,h)
local i=string.lower(h.nameFilter or"")
local j=math.clamp(tonumber(h.limit)or 10,1,100)
local k=if h.summaryOnly==true then 0 else math.clamp(tonumber(h.maxCallsPerRemote)or 2,0,20)

local l={}
for m,n in if h.direction=="Outgoing"or h.direction=="Incoming"then{h.direction}else{"Outgoing","Incoming"}do
for o,p in g.Logs[n]do
if typeof(p.Instance)~="Instance"then continue end
if not string.find(string.lower(p.Instance.Name),i,1,true)then continue end
table.insert(l,{side=n,log=p,calls=#p.Calls})
end
end
if#l==0 then return"0 found."end
table.sort(l,function(m,n)return m.calls>n.calls end)

local m={#l.." found"..(if#l>j then", the "..j.." with most calls:"else":")}
for n=1,math.min(j,#l)do
local o,p,q=l[n].side,l[n].log,l[n].calls
local r=p.Instance.ClassName
local s=p.Method or((g.FunctionForClasses or{})[o]or{})[r]or""
table.insert(m,o.." "..p.Instance:GetFullName().." ["..r.."] "..s.." x"..q
..(if p.Blocked then", blocked"else"")..(if p.Ignored then", ignored"else""))
for t=math.max(1,q-k+1),q do
table.insert(m,DescribeCall(t,p.Calls[t]))
end
end
return table.concat(m,"\n")
end


local function Switch(g,h,i,j,k)
local l={}
for m,n in g.Logs[h.direction]do
if typeof(n.Instance)~="Instance"then continue end
local o=n.Instance:GetFullName()
if n.Instance.Name~=h.remoteName and o~=h.remoteName then continue end
if(n[i]==true)~=k then n[j](n)end
table.insert(l,o)
end
d(#l>0,"No remote '"..h.remoteName.."' in the "..h.direction.." logs. It has to be logged at least once.")
return i.." = "..tostring(k).." for "..table.concat(l,", ")
end

c:BindToType("remote-spy",function(g)
local h=f().shared
local i=g.operation
if i=="list"then return List(h,g)end
if i=="block"or i=="unblock"then return Switch(h,g,"Blocked","Block",i=="block")end
if i=="ignore"or i=="unignore"then return Switch(h,g,"Ignored","Ignore",i=="ignore")end
if i=="clear"then
h.ClearLogs()
return"All remote spy logs are cleared."
end

local j={Outgoing=0,Incoming=0}
for k in j do
for l in h.Logs[k]do j[k]+=1 end
end
return"Cobalt is loaded. Outgoing remotes: "..j.Outgoing..", incoming remotes: "..j.Incoming.."."
end)
end end function a.v():typeof(__modImpl())local b=a.cache.v if not b then b={c=__modImpl()}a.cache.v=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.r()
local e=b.VirtualInputManager
local f=b.Encode
local g=b.Resolve
local h={"MouseButton1Down","MouseButton1Up","MouseButton1Click","Activated"}
local i={"MouseButton2Down","MouseButton2Up","MouseButton2Click",table.unpack(h)}

c:BindToType("type-text-box",function(j)
local k=g(j.path)
d(k:IsA"TextBox",k:GetFullName().." is a "..k.ClassName..", not a TextBox.")

k:CaptureFocus()
task.wait(0.05)
if j.useKeyPress then
for l,m in utf8.codes(j.text)do
e:SendTextInputCharacterEvent(utf8.char(m),nil)
task.wait()
end
task.wait(0.05)
else
k.Text=j.text
end
k:ReleaseFocus(j.enter==true)
return"Typed into "..k:GetFullName()..". Its text is now "..f.value(k.Text).."."
end)

c:BindToType("click-button",function(j)
local k=g(j.path)
d(k:IsA"GuiButton",k:GetFullName().." is a "..k.ClassName..", not a GuiButton.")
d(typeof(firesignal)=="function","Your executor does not support 'firesignal', which is required for this command.")

local l=h
if j.action then
d(table.find(i,j.action),"Invalid action. Valid actions are: "..table.concat(i,", "))
l={j.action}
end

local m,n={},0
for o,p in l do
local q=if type(getconnections)=="function"then#getconnections(k[p])else"?"
n+=if q=="?"then 1 else q
m[o]=p.." "..q
end
for o,p in l do firesignal(k[p])end
return"Clicked "..k:GetFullName()..". Listeners: "..table.concat(m,", ").."."
..(if n==0 then" No script listens, so nothing happened."else"")
end)
end end function a.w():typeof(__modImpl())local b=a.cache.w if not b then b={c=__modImpl()}a.cache.w=b end return b.c end end do local function __modImpl()


return function(b,c)
local d=a.r()
local e=b.VirtualInputManager
local f=b.Activity
local g=b.Encode
local h=b.Resolve
local i=b.Players.LocalPlayer
local j=10

local k=4

local l=0.38
local m

local function Numbers(n,o)
local p={}
for q in string.gmatch(n,"[^,]+")do
local r=tonumber(q)
if not r then return nil end
table.insert(p,r)
end
return if#p==o then p else nil
end

local function Describe(n)
return n:GetFullName().." ["..n.ClassName.."]"
end


local function Locate(n)
local o=Numbers(n,3)
if o then return Vector3.new(o[1],o[2],o[3])end
local p=h(n)
if p:IsA"BasePart"then return p.Position,p end
if p:IsA"Attachment"then return p.WorldPosition,p end
d(p:IsA"PVInstance",Describe(p).." has no place in the world.")
return p:GetPivot().Position,p
end


local function Aim(n)
local o=Numbers(n,2)
if o then return o[1],o[2],n,""end

local p=h(n)
local q=p:IsA"GuiObject"
local r=b.GuiService:GetGuiInset().Y
local s,t
if q then
local u,v=p.AbsolutePosition,p.AbsoluteSize
s,t=u.X+v.X/2,u.Y+v.Y/2+r
else
local u,v=workspace.CurrentCamera:WorldToViewportPoint((Locate(n)))
d(v,p:GetFullName().." is not in view. Turn the camera to it first.")
s,t=u.X,u.Y
end


local u,v
for w,x in i.PlayerGui:GetGuiObjectsAtPosition(s,t-r)do
v=x==p
if v then break end
if x.Active and not u and not x:IsDescendantOf(p)then u=x end
end
d(v or not q,p:GetFullName().." is not on the screen: it is hidden, or outside.")
local w=if u then" "..Describe(u).." lies over it and may catch it."else""
return s,t,p:GetFullName().." ("..math.round(s)..", "..math.round(t)..")",w
end

c:BindToType("activity",function()
return tostring(f:Seconds()or"none")
end)

c:BindToType("mouse",function(n)
local o=n.action
f:Claim(n.force)
d(o~="drag"or n.to,"A drag needs to.")
local p,q,r,s=Aim(n.at)
local t,u,v
if o=="drag"then t,u,v=Aim(n.to)end
local w=if n.right then 1 else 0
local function set(x,y,z)
e:SendMouseButtonEvent(y,z,w,x,nil,0)
end
f:Own(math.max(n.holdSeconds or 0,0.3)+(if o=="scroll"then math.abs(n.amount)*0.05 else 0))

e:SendMouseMoveEvent(p,q,nil)

if o~="move"then task.wait(0.05)end
if o=="click"then
set(true,p,q)
task.wait(n.holdSeconds)
set(false,p,q)
elseif o=="down"or o=="up"then
set(o=="down",p,q)
elseif o=="scroll"then
for x=1,math.abs(n.amount)do
e:SendMouseWheelEvent(p,q,n.amount>0,nil)
task.wait()
end
elseif o=="drag"then
set(true,p,q)
local x,y=pcall(function()
for x=1,j do
task.wait(math.max(n.holdSeconds,0.3)/j)
local y=x/j
e:SendMouseMoveEvent(p+(t-p)*y,q+(u-q)*y,nil)
end
task.wait(0.05)
end)
set(false,t,u)
if not x then error(y,0)end
return"drag from "..r.." to "..v.."."..s
end
return o.." at "..r.."."..s
end)

c:BindToType("keyboard",function(n)
f:Claim(n.force)
local o={}

for p,q in n.keys do
o[p]=Enum.KeyCode:FromName(q)
d(o[p],"There is no key "..q..". Use names of Enum.KeyCode, such as E, Space or LeftShift.")
end
f:Own(if n.action=="press"then n.holdSeconds else 0)
if n.action~="up"then
for p,q in o do e:SendKeyEvent(true,q,false,nil)end
end
if n.action=="press"then task.wait(n.holdSeconds)end
if n.action~="down"then
for p=#o,1,-1 do e:SendKeyEvent(false,o[p],false,nil)end
end
return n.action..": "..table.concat(n.keys," + ").."."
end)

local function FlatDistance(n,o)
return math.sqrt((n.X-o.X)^2+(n.Z-o.Z)^2)
end


local function HoldKeys(n,o,p)
local q=workspace.CurrentCamera.CFrame
local r=if p then FlatDistance(o,p)else 0
local function along(s)
local t=math.sqrt(s.X^2+s.Z^2)
if r==0 or t==0 then return 0 end
return((p.X-o.X)*s.X+(p.Z-o.Z)*s.Z)/(r*t)
end
local s,t=along(q.LookVector),along(q.RightVector)
for u,v in{W=s,S=-s,D=t,A=-t}do
local w=v>l
if w==(n[u]==true)then continue end
n[u]=w
e:SendKeyEvent(w,Enum.KeyCode:FromName(u),false,nil)
end
end


local function Follow(n,o,p,q,r,s)
local t=b.PathfindingService:CreatePath()
pcall(function()t:ComputeAsync(n:GetPivot().Position,p)end)
local u={{Position=p}}
if t.Status==Enum.PathStatus.Success then u=t:GetWaypoints()end
for v,w in u do
if w.Action==Enum.PathWaypointAction.Jump then s()end
r(w.Position)
local x,y=n:GetPivot().Position,os.clock()
while FlatDistance(n:GetPivot().Position,w.Position)>k do
if o.Health<=0 or i.Character~=n then return"The character died or was replaced."end
if os.clock()>q then return"Out of time."end
task.wait(0.1)
local z=n:GetPivot().Position
if(z-x).Magnitude>1 then x,y=z,os.clock()end
if os.clock()-y>2 then return"Stuck: something is in the way."end
r(w.Position)
end
end
return"Arrived."
end

local function Walk(n,o,p,q)
local r=Follow(n,o,p,q,function(r)

o:MoveTo(r)
end,function()o.Jump=true end)
if r~="Arrived."then o:MoveTo(n:GetPivot().Position)end
return r
end


local function WalkWithKeys(n,o,p,q)
local r={}
f:Own(q-os.clock())
local s,t=pcall(Follow,n,o,p,q,function(s)
HoldKeys(r,n:GetPivot().Position,s)
end,function()
e:SendKeyEvent(true,Enum.KeyCode:FromName"Space",false,nil)
task.delay(0.1,function()e:SendKeyEvent(false,Enum.KeyCode:FromName"Space",false,nil)end)
end)
HoldKeys(r)
f:Own(0)
if not s then error(t,0)end
return if t=="Arrived."then"Arrived with the movement keys."else t
end

c:BindToType("move-character",function(n)
f:Claim(n.force)
local o=i.Character
local p=o and o:FindFirstChildOfClass"Humanoid"
d(p,"There is no character now.")
local q,r=Locate(n.to)
local s
if n.how~="teleport"then
local t,u=o:GetPivot().Position,os.clock()+n.timeoutSeconds
if n.how=="walk"then s=Walk(o,p,q,u)end

if n.how=="keys"or string.find(s,"^Stuck")and FlatDistance(t,o:GetPivot().Position)<1 then
s=WalkWithKeys(o,p,q,u)
end
else
if r then
local t=if r:IsA"BasePart"then r.Size elseif r:IsA"Model"then r:GetExtentsSize()else nil
q+=Vector3.new(0,(if t then t.Y/2 else 0)+3,0)
end
if p.Sit then

p.Sit=false
task.wait(0.2)
end
o:PivotTo(CFrame.new(q))

task.wait(1)
s="Teleported."
end
local t=o:GetPivot().Position
local u={math.round(t.X),math.round(t.Y),math.round(t.Z)}
return s.." The character is at "..table.concat(u,", ")..", "..math.round((t-q).Magnitude).." studs from there."
end)

c:BindToType("interact",function(n)
local o=h(n.path)
local p
for q,r in{"ProximityPrompt","ClickDetector","TouchTransmitter"}do
p=if o:IsA(r)then o else o:FindFirstChildWhichIsA(r,true)
if p then break end
end
d(p,o:GetFullName().." holds no ProximityPrompt, ClickDetector or touch part.")
if p:IsA"ProximityPrompt"then
fireproximityprompt(p)
elseif p:IsA"ClickDetector"then
fireclickdetector(p)
else
local q=i.Character
local r=q and q:FindFirstChild"HumanoidRootPart"
d(r,"There is no character now.")
firetouchinterest(r,p.Parent,0)
task.wait()
firetouchinterest(r,p.Parent,1)
end
return"Used "..Describe(p).."."
end)

c:BindToType("camera",function(n)
local o=workspace.CurrentCamera
if not n.at then
o.CameraType,m=m or Enum.CameraType.Custom,nil
return"The camera is back with the game."
end
f:Claim(n.force)
local p=Locate(n.at)
local q=if n.from then Locate(n.from)else p+Vector3.new(0.6,0.5,0.6)*n.distance
m=m or o.CameraType
o.CameraType=Enum.CameraType.Scriptable
o.CFrame=CFrame.lookAt(q,p)

task.wait()
task.wait()
local r=(o.CFrame.Position-q).Magnitude<1
return"The camera looks at "..g.value(p).." from "..g.value(q).."."
..(if r then""else" The game moves the camera itself and took it back.")
end)

c:BindToType("inspect-instance",function(n)
local o=h(n.path)
local p=n.filter and string.lower(n.filter)
local function wanted(q)
return not p or string.find(string.lower(q),p,1,true)~=nil
end
local q,r=pcall(Instance.new,o.ClassName)
local s={}
for t,u in b.ReflectionService:GetPropertiesOfClass(o.ClassName)do
local v=u.Name
if v=="Name"or v=="Parent"or v=="ClassName"or not wanted(v)then continue end
local w,x=pcall(function()return o[v]end)
if not w or x==nil then continue end
if q and not n.all and not p then
local y,z=pcall(function()return r[v]end)
if y and z==x then continue end
end
table.insert(s,v.." = "..g.value(x,200))
end
if q then r:Destroy()end
table.sort(s)
table.insert(s,1,Describe(o))

local t={}
for u,v in o:GetAttributes()do
if wanted(u)then table.insert(t,u.." = "..g.value(v,200))end
end
table.sort(t)
if#t>0 then
table.insert(s,"Attributes:")
table.move(t,1,#t,#s+1,s)
end
if p and#s==1 then table.insert(s,"No property or attribute has '"..n.filter.."' in its name.")end
local u=o:GetTags()
if#u>0 and not p then table.insert(s,"Tags: "..table.concat(u,", "))end
return table.concat(s,"\n")
end)
end end function a.x():typeof(__modImpl())local b=a.cache.x if not b then b={c=__modImpl()}a.cache.x=b end return b.c end end do local function __modImpl()


local b=a.a()

local c=2000
local d=5
local e=5
local f=300

local function shorten(g)
local h,i=b.cut((string.gsub(g,"%s*\n%s*"," ")),f)
return h..i
end

local function sign(g)return if g>0 then 1 elseif g<0 then-1 else 0 end


return function(g)
local h={started=g(),entries={},count=0,total=0,events=0,recent={},values={},changes={}}

local function push(i,j)
local k=g()-h.started
local l={subject=i,text=j,first=k,last=k,count=1}
h.count+=1
h.entries[h.count]=l
h.entries[h.count-c]=nil
return l
end


function h.Total(i)return i.total end


function h.Add(i,j,k)
k=shorten(k)
i.total+=1
local l=g()-i.started
local m={}
for n,o in i.recent[j]or{}do
if l-o.last<=d then table.insert(m,o)end
end
i.recent[j]=m

local n
for o,p in m do
if p.text==k then n=p end
end
if not n and#m>=e then
n=m[#m]
n.varied=true
end
if n then
n.count+=1
n.last=l
return
end
i.events+=1
table.insert(m,push(j,k))
end

local function change(i,j,k,l)
h.total+=1
local m=typeof(j)
local n=if m=="number"and k and typeof(k.value)=="number"then sign(j-k.value)
elseif m=="Vector3"then"moves"
else nil
local o=h.changes[i]
local p=g()-h.started

if n and o and o.direction==n and o.events==h.events and p-o.last<=d then
o.to=l
o.count+=1
o.last=p
return
end
o=push(i,nil)
o.from,o.to=if k then k.text else"nil",l
o.direction,o.events=n,h.events
h.changes[i]=o
end


function h.Sample(i,j)
local k={}
for l in j do table.insert(k,l)end
for l in i.values do
if j[l]==nil then table.insert(k,l)end
end
table.sort(k,function(l,m)return tostring(l)<tostring(m)end)
for l,m in k do
local n,o=j[m],i.values[m]
if typeof(n)=="Vector3"then n=Vector3.new(math.round(n.X),math.round(n.Y),math.round(n.Z))end
local p=b.value(n)
if i.sampled and p~=(if o then o.text else"nil")then change(tostring(m),n,o,p)end
i.values[m]=if n~=nil then{value=n,text=p}else nil
end
i.sampled=true
end

local function describe(i)
local j=string.format("%.1f",i.first)
local k=string.format("%.1f",i.last)
if k~=j then j..="-"..k end
local l=j.."s "..i.subject..": "
if i.to then
return l..shorten(i.from).." -> "..shorten(i.to)..(if i.count>1 then" ("..i.count.." changes)"else"")
end
if i.count==1 then return l..i.text end
return l..i.text.." (x"..i.count..(if i.varied then", with other values)"else")")
end


function h.Read(i,j)
local k=string.lower(j.filter or"")
local l={}
for m=math.max(0,i.count-c)+1,i.count do
local n=i.entries[m]
if n.last<(j.fromSeconds or 0)or n.first>(j.toSeconds or math.huge)then continue end
local o=describe(n)
if string.find(string.lower(o),k,1,true)then
table.insert(l,{index=m,last=n.last,line=o})
end
end

local m=j.limit or 100
local n=#l
if n>m then
table.sort(l,function(o,p)
if o.last~=p.last then return o.last>p.last end
return o.index>p.index
end)
for o=n,m+1,-1 do l[o]=nil end
table.sort(l,function(o,p)return o.index<p.index end)
end

local o={}
for p,q in i.values do table.insert(o,tostring(p).." = "..shorten(q.text))end
table.sort(o)
local p=math.floor((i.stopped or g())-i.started)
local q=i.count.." events"
if i.count>c then q..=", "..i.count-c.." oldest dropped"end
if n<math.min(i.count,c)then q..=", "..n.." match"end
if n>m then q..=", the newest "..m.." of them"end
local r={
(if i.stopped then"Stopped after "else"Recording for ")..p.." s: "..q..".",
"Now: "..(if#o>0 then table.concat(o,", ")else"nothing is sampled"),
}
for s,t in l do table.insert(r,t.line)end
return table.concat(r,"\n")
end

return h
end end function a.y():typeof(__modImpl())local b=a.cache.y if not b then b={c=__modImpl()}a.cache.y=b end return b.c end end do local function __modImpl()

local b=a.a()
local c=a.u()
local d=a.y()
local e=a.r()
local f=3600
local g=5

local h=2
local i=300
local j="roblox-mcp"

local k={Cobalt=true,RobloxGui=true}

return function(l,m)
local n=j.."/recording-"..l.Players.LocalPlayer.UserId..".txt"

local function Sampler(o,p)
local q,r=loadstring(o,"=mcp")
if not q then error(r,0)end
local function Run()
setthreadidentity(p)
local s=table.pack(pcall(q))
setthreadidentity(8)
if not s[1]then error(s[2],0)end
return s[2]
end
local s=Run()
if type(s)=="function"then
q=s
s=Run()
end
e(type(s)=="table","The code has to return a table of named values, or a function that returns one.")
return Run,s
end


local function RemoteReader(o)
local p=c().shared.Logs
local q={}
local function Each(r)
for s,t in{Outgoing="-> ",Incoming="<- "}do
for u,v in p[s]do
local w,x=q[v]or 0,#v.Calls
q[v]=x
if not r or w==x or typeof(v.Instance)~="Instance"then continue end
local y=v.Instance:GetFullName()
if not string.find(string.lower(y),string.lower(o),1,true)then continue end
for z=if w>x then 1 else w+1,x do
local A=v.Calls[z]
r(t..y,(if A.Arguments.n==0 then"no arguments"else b.values(A.Arguments))
..(if A.IsExecutor then" (by the executor)"else""))
end
end
end
end
Each()
return Each
end


local function Tracer(o,p)
local q,r=loadstring(o,"=mcp")
if not q then error(r,0)end
local s=q()
e(type(s)=="table","trace has to return a table of named functions.")
for t,u in s do
e(type(u)=="function","trace: "..tostring(t).." is a "..typeof(u)..", not a function.")
end
e(hookfunction and restorefunction,"This executor cannot hook functions.")
local function Restore()
for t,u in s do pcall(restorefunction,u)end
end
for t,u in s do
local v,w
local x,y=pcall(function()
v=hookfunction(u,function(...)

if not w then
w=true

local x=2
while debug.info(x,"s")=="[C]"and debug.info(x+1,"s")do x+=1 end
local y,z=debug.info(x,"sl")
pcall(p,"call "..tostring(t),b.values(table.pack(...)).." from "..tostring(y)..":"..tostring(z))
w=false
end
return v(...)
end)
end)
if not x then
Restore()
error("trace: "..tostring(t).." cannot be hooked: "..tostring(y),0)
end
end
return Restore
end


local function IsNews(o,p,q)
if not p or not p:IsA"ScreenGui"or k[p.Name]then return false end
if not string.find(o.Text,"[%a\128-\255]")and not string.find(o.Text,"^%s*[%+%-]")then return false end
return not q or not string.find(string.lower(p.Name..": "..o.Text),string.lower(q),1,true)
end

local function Start(o)
local p,q
if o.source then p,q=Sampler(o.source,o.threadContext or 8)end
local r=if o.remotes then RemoteReader(o.remotes)else nil
if getgenv().MCP_Recording then getgenv().MCP_Recording.Stop()end

local s=d(os.clock)
local t=if o.trace then Tracer(o.trace,function(t,u)s:Add(t,u)end)else nil
local u,v={},{}
local w,x,y=l.Console.count,"",true
local z,A=os.clock(),0
if q then s:Sample(q)end

table.insert(u,l.LogService.MessageOut:Connect(function(B,C)
if C.Name=="MessageError"then s:Add("error",(string.gsub(B,"%s*Stack Begin%s*Stack End%s*$","")))end
end))
local B=l.Players.LocalPlayer:FindFirstChildOfClass"PlayerGui"
for C,D in{B,if gethui then gethui()else nil}do
table.insert(u,D.DescendantAdded:Connect(function(E)
if E:IsA"TextLabel"then v[E]=0 end
end))
end

local function Tick()
local C=l.Console.lines
for D=w+1,l.Console.count do
local E=C[D]
if E then s:Add(if E.level=="Warning"then"warn"else"print",E.text)end
end
w=l.Console.count
if r then r(function(D,E)s:Add(D,E)end)end

for D,E in v do
v[D]=nil
if D.Text~=""then
local F=D:FindFirstAncestorWhichIsA"LayerCollector"
if IsNews(D,F,o.ignore)then s:Add("text "..F.Name,D.Text)end
end
if D.Text==""and E<g then v[D]=E+1 end
end
local D,E=pcall(l.GuiService.GetErrorMessage,l.GuiService)
if D and E~=x then
x=E
if E~=""then s:Add("Roblox shows",E)end
end
if p then
local F,G=pcall(p)
if not F then
s:Add("code",tostring(G))
elseif type(G)=="table"then
s:Sample(G)
end
end
end

local function Save()
local C=s:Total()
if C==A then return end
z,A=os.clock(),C
if not isfolder(j)then makefolder(j)end
writefile(n,os.time().."\n"..s:Read{limit=i})
end

local function Stop()
if not y then return end
y=false
if t then t()end
s.stopped=os.clock()
for C,D in u do D:Disconnect()end
Save()
end

getgenv().MCP_Recording={Stop=Stop,Read=function(C)return s:Read(C)end}
task.spawn(function()
while true do
task.wait(o.intervalSeconds or 0.2)
if not y then return end
if os.clock()-s.started>f then return Stop()end
local C,D=pcall(Tick)
if not C then s:Add("recorder",tostring(D))end
if os.clock()-z>=h then Save()end
end
end)
end


local function ReadSaved(o)
e(isfile(n),"Nothing is recorded, in this place or before it.")
local p=string.split(readfile(n),"\n")
local q=string.lower(o.filter or"")
local r={}
for s=4,#p do
local t=tonumber(string.match(p[s],"^[%d%.]+"))
if t<(o.fromSeconds or 0)or t>(o.toSeconds or math.huge)then continue end
if string.find(string.lower(p[s]),q,1,true)then table.insert(r,p[s])end
end
local s=math.max(1,#r-(o.limit or 100)+1)
return"Nothing is recorded in this place. This is the last recording, saved "..os.time()-tonumber(p[1]).." s ago:\n"
..p[2].."\n"..p[3].."\n"..table.concat(r,"\n",s)
end


local function Test(o)
l.Activity:Claim(o.force)
local p=getgenv().Library
e(type(p)=="table"and type(p.ConfigFlags)=="table"and type(p.Flags)=="table","No script with a Library is loaded.")
local q={}
for r,s in o.flags do
e(p.ConfigFlags[r],"There is no flag "..r..".")
table.insert(q,{name=r,value=s})
end
local function copy(r)return if type(r)=="table"then table.clone(r)else r end
local r={}

for s in p.ConfigFlags do r[s]=copy(p.Flags[s])end


table.sort(q,function(s,t)
local u,v=type(s.value)=="boolean",type(t.value)=="boolean"
if u~=v then return v end
return s.name<t.name
end)
Start(o)
local function Set(s,t)
setthreadidentity(8)
p.ConfigFlags[s](t)
end
local s,t=pcall(function()
for s,t in q do Set(t.name,t.value)end
end)
local u={}
for v in p.ConfigFlags do
if b.value(p.Flags[v])~=b.value(r[v])then table.insert(u,v)end
end
local v=os.clock()+o.seconds
while s and os.clock()<v do task.wait(0.5)end

local w="The flags stay on."
if not o.keep or not s then

table.sort(u,function(x,y)
local z,A=type(p.Flags[x])=="boolean",type(p.Flags[y])=="boolean"
if z~=A then return z end
return x<y
end)
local x={}
for y,z in u do
local A=r[z]
if A==nil and type(p.Flags[z])=="boolean"then A=false end
if A==nil or not pcall(Set,z,A)then table.insert(x,z)end
end
w=if#x==0 then"The flags are back as they were."else"These flags could not be put back: "..table.concat(x,", ").."."
end
getgenv().MCP_Recording.Stop()
if not s then error(tostring(t).." "..w,0)end
return getgenv().MCP_Recording.Read(o).."\n"..w
end

m:BindToType("record",function(o)
if o.operation=="test"then return Test(o)end
if o.operation=="start"then Start(o)end
local p=getgenv().MCP_Recording
if not p then return ReadSaved(o)end
if o.operation=="stop"then p.Stop()end
return p.Read(o)
end)
end end function a.z():typeof(__modImpl())local b=a.cache.z if not b then b={c=__modImpl()}a.cache.z=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.CreateBridge
local d=b.ScriptMappingPipeline
local e=b.StartUploadQueue
local f=b.PublishScriptMappingStatus
local g=b.ResetScriptMappingState
local h=b.StartScriptMapping
local i=b.StartFailedScriptResync
local j=b.ResumeDeferredScriptMappings
local k=b.RecordBridgeEnded
local l={a.q()
,a.s()
,a.t()
,a.v()
,a.w()
,a.x()
,a.z()
,
}
local m=1

local n=getgenv().DisableInitialScriptDecompMapping==false

local function StartMapping(o)
h(o)
i()
j()
f()
end

b.RequestScriptMapping=function()
if n then return"running"end
n=true
d.disabled=false
d.stateVersion+=1
StartMapping(d.clientId)
return"started"
end


local o={}
getgenv().MCP_Connector=o
local function IsCurrent()
return getgenv().MCP_Connector==o
end

local function BindHandlers(p)
for q,r in l do
r(b,p)
end
end


while IsCurrent()do
local p,q=pcall(c,BindHandlers)

if not p then
task.wait(m)
m=math.min(m*2,4)
continue
end
m=1

local r=q.ClientId
d.bridge=q
e()

if d.clientId~=r then
g(r)
end

if n then
StartMapping(r)
else
d.clientId=r
d.disabled=true
d.stateVersion+=1
f()
end

while q.Connected and IsCurrent()do
task.wait(0.1)
end
k(q)
q:Close()
d.bridge=nil
task.wait(1)
end

d.stopped=true
g(nil)
end end function a.A():typeof(__modImpl())local b=a.cache.A if not b then b={c=__modImpl()}a.cache.A=b end return b.c end end end




if getgenv().MCP_Loaded==true then
return
end

getgenv().MCP_Loaded=true

local b=getgenv().BridgeURL or getgenv().bridgeurl or...or"localhost:16384"
getgenv().BridgeURL=b
getgenv().bridgeurl=b


while not game:IsLoaded()and game:GetService"GuiService":GetErrorCode().Value==0 do task.wait(0.1)end


local c=cloneref or function(c)return c end

local d:RobloxReplicatedStorage=c(game:GetService"RobloxReplicatedStorage")
local e:VirtualInputManager=c(Instance.new"VirtualInputManager")
local f:MarketplaceService=c(game:GetService"MarketplaceService")
local g:CoreGui=c(game:GetService"CoreGui")
local h:CorePackages=c(game:GetService"CorePackages")
local i:ScriptContext=c(game:GetService"ScriptContext")
local j:HttpService=c(game:GetService"HttpService")
local k:LogService=c(game:GetService"LogService")
local l:GuiService=c(game:GetService"GuiService")
local m:Players=c(game:GetService"Players")
local n:TeleportService=c(game:GetService"TeleportService")
local o:PathfindingService=c(game:GetService"PathfindingService")
local p=c(game:GetService"ReflectionService")
local q:UserInputService=c(game:GetService"UserInputService")



local r
do




local s='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'


r=base64encode or function(t)
return((t:gsub('.',function(u)
local v,w='',u:byte()
for x=8,1,-1 do v=v..(w%2^x-w%2^(x-1)>0 and'1'or'0')end
return v
end)..'0000'):gsub('%d%d%d?%d?%d?%d?',function(u)
if(#u<6)then return''end
local v=0
for w=1,6 do v=v+(u:sub(w,w)=='1'and 2^(6-w)or 0)end
return s:sub(v+1,v+1)
end)..({'','==','='})[#t%3+1])
end
end


local s=a.a()
local t=a.b()

local u=type(getscripthash)=="function"and getscripthash or nil
local v=type(decompile)=="function"and decompile or nil


local w=a.c()(function()return DateTime.now().UnixTimestampMillis/1000 end)
print=w:Recorder("Output",getgenv().print or print)
warn=w:Recorder("Warning",getgenv().warn or warn)



local function StripDecompilerBanner(x)
if typeof(x)~="string"then return x end
return(string.gsub(x,"^%s*%-%-[^\n]*[Dd]ecompiled[^\n]*\n","",1))
end

local x=getnilinstances or function()return{}end


local y=(
typeof(WebSocket)~="nil"and
typeof(WebSocket.connect)=="function"
)and(getgenv().DisableWebSocket~=true)


local function GenerateSessionGuid()
local z,A=pcall(function()
return j:GenerateGUID(false)
end)
if z and type(A)=="string"and A~=""then
return A
end
return tostring(os.clock()).."-"..tostring(math.random(1,1000000000))
end

local function GetClientIdentityKey()
local z=m.LocalPlayer
return table.concat({
tostring(game.PlaceId or 0),
tostring(game.JobId or""),
tostring(z and z.UserId or 0),
},":")
end

local function GetStableClientSessionId()
local z=GetClientIdentityKey()
if type(getgenv().MCP_ClientSessionId)~="string"or getgenv().MCP_ClientIdentityKey~=z then
getgenv().MCP_ClientSessionId=GenerateSessionGuid()
getgenv().MCP_ClientIdentityKey=z
end
return getgenv().MCP_ClientSessionId
end


local z
local function WaitForPlaceName()
if z then return end
local A=task.spawn(function()
local A,B=pcall(f.GetProductInfo,f,game.PlaceId)
if A then z=B.Name end
end)
local B=os.clock()+2
while coroutine.status(A)~="dead"and os.clock()<B do task.wait(0.05)end
end

local function GetRegistrationInfo()
local A=m.LocalPlayer
WaitForPlaceName()
return{
type="register",
username=A and A.Name or"Unknown",
userId=A and A.UserId or 0,
placeId=game.PlaceId,
gameId=game.GameId,
jobId=game.JobId,
placeName=z or"Unknown",
sessionId=GetStableClientSessionId(),
}
end


if getgenv().MCP_Activity then getgenv().MCP_Activity:Stop()end
local A=a.d()(q,os.clock)
getgenv().MCP_Activity=A


local B=a.e(){
HttpService=j,
BridgeURL=b,
WebSocketAvailable=y,
GetRegistrationInfo=GetRegistrationInfo,
GuiService=l,
Encode=s,
}
local C=B.CreateBridge


local D=a.f()
local E=a.g()
local F=a.h()
local G=a.i()
local H=a.j()
local I=E.new()
local J=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_ScriptMappingWorkers)or 24),64)
)
local K=a.k().new(
I,
J
)
local L=math.max(
5,
math.min(tonumber(getgenv().MCP_FailedScriptResyncInterval)or 30,600)
)
local M=a.l().new(I,{
IntervalSeconds=L,
MaxDelaySeconds=math.max(L,300),
BatchSize=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_FailedScriptResyncBatchSize)or 8),32)
),
})
local N=a.m().new(
I,
M
)
local O=a.n(){
ScriptMappingPipeline=I,
HttpService=j,
BridgeURL=b,
JobStatus=N,
}
local P=a.o(){
ScriptMappingPipeline=I,
HttpService=j,
BridgeURL=b,
StripDecompilerBanner=StripDecompilerBanner,
base64_encode=r,
BuiltInDecompile=v,
GetScriptHash=u,
DecompilerAttemptState=G,
PreparedScript=H,
Concurrency=K,
}
local Q=a.p(){
ScriptMappingPipeline=I,
WorkerPool=D,
UploadSession=F,
GenerateSessionGuid=GenerateSessionGuid,
CoreGui=g,
CorePackages=h,
ScriptContext=i,
getnilinstances=x,
WorkerCount=J,
Concurrency=K,
JobStatus=N,
FailedResync=M,
UploadClient=O,
DecompilerClient=P,
}
local R=O.StartUploadQueue
local function PublishScriptMappingStatus()
N:Publish()
end
local S=Q.StartScriptMapping
local T=Q.StartFailedScriptResync
local U=Q.ResetScriptMappingState
local V=Q.ResumeDeferredScriptMappings
local W=Q.GetScriptByDebugId
local X=Q.QueueMappedScriptSource
local Y=Q.DecompileScriptSource a.A()

{
CreateBridge=C,
RecordBridgeEnded=B.RecordBridgeEnded,
ScriptMappingPipeline=I,
StartUploadQueue=R,
PublishScriptMappingStatus=PublishScriptMappingStatus,
ResetScriptMappingState=U,
StartScriptMapping=S,
StartFailedScriptResync=T,
ResumeDeferredScriptMappings=V,
GetScriptByDebugId=W,
DecompileScriptSource=Y,
QueueMappedScriptSource=X,
LogService=k,
GuiService=l,
Players=m,
TeleportService=n,
PathfindingService=o,
ReflectionService=p,
MarketplaceService=f,
RobloxReplicatedStorage=d,
VirtualInputManager=e,
Console=w,
Activity=A,
Encode=s,
Resolve=t,
}