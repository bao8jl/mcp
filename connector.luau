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
end end function a.d():typeof(__modImpl())local b=a.cache.d if not b then b={c=__modImpl()}a.cache.d=b end return b.c end end do local function __modImpl()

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

return b end function a.e():typeof(__modImpl())local b=a.cache.e if not b then b={c=__modImpl()}a.cache.e=b end return b.c end end do local function __modImpl()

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

return b end function a.f():typeof(__modImpl())local b=a.cache.f if not b then b={c=__modImpl()}a.cache.f=b end return b.c end end do local function __modImpl()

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

return b end function a.g():typeof(__modImpl())local b=a.cache.g if not b then b={c=__modImpl()}a.cache.g=b end return b.c end end do local function __modImpl()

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

return b end function a.h():typeof(__modImpl())local b=a.cache.h if not b then b={c=__modImpl()}a.cache.h=b end return b.c end end do local function __modImpl()

local b=a.h()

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

return c end function a.i():typeof(__modImpl())local b=a.cache.i if not b then b={c=__modImpl()}a.cache.i=b end return b.c end end do local function __modImpl()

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

return b end function a.j():typeof(__modImpl())local b=a.cache.j if not b then b={c=__modImpl()}a.cache.j=b end return b.c end end do local function __modImpl()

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

return b end function a.k():typeof(__modImpl())local b=a.cache.k if not b then b={c=__modImpl()}a.cache.k=b end return b.c end end do local function __modImpl()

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

return b end function a.l():typeof(__modImpl())local b=a.cache.l if not b then b={c=__modImpl()}a.cache.l=b end return b.c end end do local function __modImpl()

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
end end function a.m():typeof(__modImpl())local b=a.cache.m if not b then b={c=__modImpl()}a.cache.m=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.ScriptMappingPipeline
local d=b.HttpService
local e=b.BridgeURL
local f=b.StripDecompilerBanner
local g=b.base64_encode
local h=b.BuiltInDecompile
local i=b.GetScriptHash
local j=b.DecompilerAttemptState
local k=b.PreparedScript
local l=b.Concurrency
local m=256
local n=2
local o=3
local p=8
local q=65
local r=1024
local s={
providerId=nil,
expiresAt=0,
refreshToken=nil,
blockedBuiltinUntil=0,
}
local t={
startedAt=nil,
lastAt=nil,
samples=0,
lastReportAt=0,
revision=0,
}

local function RunWithTimeout(u,v)
local w=false
local x=false
local y

local z=task.spawn(function()
x,y=pcall(v)
w=true
end)

local A=os.clock()+u
while not w and os.clock()<A do
task.wait(0.05)
end

if not w then
pcall(task.cancel,z)
return false,"Timed out after "..tostring(u).."s."
end

if not x then
return false,y
end

return true,y
end

local function IsUnusableDecompiledSource(u)
if type(u)~="string"then
return true
end

local v=string.find(u,"%S")
if not v then
return true
end

local w=v+r-1
local x=string.lower(string.sub(u,v,w))

if string.find(x,"failed to decompile",1,true)then
return true
end

if string.find(x,"decompiler server not active",1,true)then
return true
end

if string.find(x,"decompiler is not active",1,true)then
return true
end

return false
end

local function RememberScriptSourceForHash(u,v)
if type(u)~="string"or u==""then return false end
if IsUnusableDecompiledSource(v)then return false end

c.sourceCacheByHash[u]=v
c.sourceCacheCheckedByHash[u]=true
return true
end

local function ReadScriptHash(u)
if type(i)~="function"then return nil end

local v,w=RunWithTimeout(n,function()
return i(u)
end)

if not v or type(w)~="string"or w==""then
return nil
end

return w
end

local function GetScriptHashForInstance(u)
local v=u:GetDebugId()
if c.scriptHashByDebugId[v]~=nil then
return c.scriptHashByDebugId[v]or nil
end

local w=ReadScriptHash(u)
c.scriptHashByDebugId[v]=w or false
return w
end

local function FetchCachedScriptSourceBatch(u,v)
if#v==0 then return true end

local w,x=pcall(request,{
Url="http://"..e.."/script-source-cache",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=d:JSONEncode{
clientId=u,
hashes=v,
},
})

if not w or type(x)~="table"or x.StatusCode~=200 or type(x.Body)~="string"then
return false
end

local y,z=pcall(function()
return d:JSONDecode(x.Body)
end)
if not y or type(z)~="table"or type(z.sources)~="table"then
return false
end

for A,B in ipairs(z.sources)do
if type(B)=="table"then
RememberScriptSourceForHash(B.scriptHash,B.source)
end
end

return true
end

local function FetchCachedScriptSources(u,v)
if type(request)~="function"then return end
if type(u)~="string"or u==""then return end
if type(v)~="table"then return end

local w={}
local x={}
local function flush()
local y=FetchCachedScriptSourceBatch(u,w)
if y then
for z,A in w do
c.sourceCacheCheckedByHash[A]=true
end
end
table.clear(w)
end

for y,z in ipairs(v)do
if(
type(z)=="string"and
z~=""and
not c.sourceCacheByHash[z]and
not c.sourceCacheCheckedByHash[z]and
not x[z]
)then
x[z]=true
table.insert(w,z)
if#w>=m then
flush()
end
end
end

flush()
end

local function ReadScriptBytecode(u)
local v,w=RunWithTimeout(o,function()
return getscriptbytecode(u)
end)
if not v or w==nil then
return false,w or"Failed to read script bytecode."
end
return true,w
end

local function TryBuiltInDecompile(u)
if type(h)~="function"then
return nil,0,"Executor built-in decompile is unavailable.",false
end

local v=os.clock()
local w,x=RunWithTimeout(p,function()
return h(u)
end)
local y=math.floor((os.clock()-v)*1000)
if not w then
local z=tostring(x or"Built-in decompile failed.")
return nil,y,z,string.find(z,"Timed out",1,true)~=nil
end
if type(x)~="string"or x==""or IsUnusableDecompiledSource(x)then
return nil,y,"Built-in decompile returned no source.",false
end

return f(x),y
end

local function IsActiveMappingContext(u,v)
return(
u==c.generation and
v~=nil and
v==c.clientId
)
end

local function RefreshDecompilerPlan(u,v,w)
v=v or c.generation
w=w or c.clientId
if not IsActiveMappingContext(v,w)then return nil end
local x=os.clock()
if not u and s.expiresAt>x then
return s.providerId
end
if s.refreshToken then
local y=x+2
repeat task.wait()until not s.refreshToken or os.clock()>=y
return s.providerId
end
if type(request)~="function"then return nil end

local y={}
s.refreshToken=y

local z,A=RunWithTimeout(5,function()
return request{
Url="http://"..e.."/decompile-plan?clientId="..d:UrlEncode(w),
Method="GET",
Headers={Accept=
"application/json",
},
}
end)
if s.refreshToken~=y then return nil end
s.refreshToken=nil
if not IsActiveMappingContext(v,w)then return nil end
if not z or type(A)~="table"or A.StatusCode~=200 or type(A.Body)~="string"then
s.providerId=nil
s.expiresAt=x+0.25
return nil
end

local B,C=pcall(function()
return d:JSONDecode(A.Body)
end)
if not B or type(C)~="table"then
s.providerId=nil
s.expiresAt=x+0.25
return nil
end

s.providerId=if type(C.providerId)=="string"then C.providerId else nil
local D=math.max(0.25,math.min((tonumber(C.ttlMs)or 1000)/1000,5))
s.expiresAt=os.clock()+D
return s.providerId
end

local function ShouldUseDirectBuiltIn(u,v,w)
if u~="builtin"then return false end
if s.blockedBuiltinUntil>os.clock()then return false end
return type(h)=="function"and RefreshDecompilerPlan(false,v,w)=="builtin"
end

local function PostBuiltInObservation(u,v,w)
if not IsActiveMappingContext(v,w)then return end
local x=c.session
if not x then return end
t.revision+=1
u.clientId=w
u.providerId="builtin"
u.observationSessionId=x.id
u.observationSessionStartedAt=x.startedAt
u.observationRevision=t.revision
u.beginObservationSession=true
task.defer(function()
if not IsActiveMappingContext(v,w)then return end
pcall(request,{
Url="http://"..e.."/decompiler-observations",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=d:JSONEncode(u),
})
end)
end

local function ReportBuiltInDecompileSuccess(u,v,w)
if not IsActiveMappingContext(v,w)then return end
local x=os.clock()
if t.lastAt==nil or x-t.lastAt>2 then
t.startedAt=x
t.samples=0
end

t.lastAt=x
t.startedAt=t.startedAt or x
t.samples+=1
if x-t.startedAt<0.25 then return end
if x-t.lastReportAt<0.5 then return end
t.lastReportAt=x

local y=math.max(0.001,x-t.startedAt)
PostBuiltInObservation({
latencyMs=u,
successCount=t.samples,
throughputPerSecond=t.samples/y,
throughputWindowMs=y*1000,
throughputSamples=t.samples,
},v,w)
end

local function ReportBuiltInDecompileFailure(u,v,w,x,y)
if not IsActiveMappingContext(x,y)then return end
s.providerId=nil
s.expiresAt=0
s.blockedBuiltinUntil=os.clock()+5
if w==true then l:Reduce()end
PostBuiltInObservation({
latencyMs=v,
errorMessage=tostring(u or"Built-in decompile failed."),
timedOut=w==true,
},x,y)
end

local function RequestServerDecompile(u,v,w,x)
if type(request)~="function"then
return nil,"request function is unavailable"
end

v=if type(v)=="table"then v else{}
local y={
clientId=x,
bytecode=g(u),
builtinAvailable=type(h)=="function",
}
if type(v.builtinSource)=="string"then
y.builtinSource=v.builtinSource
end
if type(v.builtinLatencyMs)=="number"then
y.builtinLatencyMs=v.builtinLatencyMs
end
if type(v.requestedProvider)=="string"then
y.requestedProvider=v.requestedProvider
end
if type(v.disabledProviders)=="table"then
y.disabledProviders=v.disabledProviders
end

local z,A=RunWithTimeout(q,function()
return request{
Url="http://"..e.."/decompile",
Method="POST",
Headers={
["Content-Type"]="application/json",Accept=
"application/json",
},
Body=d:JSONEncode(y),
}
end)
if not z then
return nil,tostring(A)
end

if type(A)~="table"or type(A.Body)~="string"then
return nil,"Decompile server returned no response body."
end

local B,C=pcall(function()
return d:JSONDecode(A.Body)
end)
if not B or type(C)~="table"then
return nil,"Decompile server returned invalid JSON."
end

local D
if type(C.attemptedProviders)=="table"and type(C.attemptedProviders[1])=="string"then
D=C.attemptedProviders[1]
end

if C.ok==true and type(C.source)=="string"and C.source~=""then
if IsUnusableDecompiledSource(C.source)then
return nil,C.source,false,D
end
return f(C.source),nil,false,D
end
if C.needsBuiltin==true and C.providerId=="builtin"then
return nil,nil,true,D
end

if type(C.error)=="string"and C.error~=""then
return nil,C.error,false,D
end
if type(C.attempts)=="table"then
return nil,table.concat(C.attempts,"\n\n"),false,D
end

return nil,"Decompile server failed without a detailed error.",false,D
end

local function PrepareScriptForMapping(u,v,w,x,y)
w=w or c.generation
x=x or c.clientId
local z=u:GetDebugId()
local A=GetScriptHashForInstance(u)
if v and A then
FetchCachedScriptSources(x,{A})
end

local B=A and c.sourceCacheByHash[A]or nil
if B then
if IsUnusableDecompiledSource(B)then
c.sourceCacheByHash[A]=nil
else
return{
debugId=z,
scriptHash=A,
source=B,
}
end
end

local C=RefreshDecompilerPlan(false,w,x)
local D=y or C
local E=y=="builtin"
if E or ShouldUseDirectBuiltIn(D,w,x)then
return{
debugId=z,
scriptHash=A,
retryProviderId=y,
useDirectBuiltin=true,
forceDirectBuiltinRetry=E,
}
end

local F,G=ReadScriptBytecode(u)
if not F then
return nil,G
end

return{
debugId=z,
scriptHash=A,
bytecode=G,
retryProviderId=y,
}
end

local function BuildServerOptions(u,v)
local w={}
if type(u.retryProviderId)=="string"then
w.requestedProvider=u.retryProviderId
end
if type(v)=="table"then
for x,y in v do
w[x]=y
end
end
return if next(w)==nil then nil else w
end

local function TakeRetryServerOptions(u,v)
local w=BuildServerOptions(u,v)
u.retryProviderId=nil
return w
end

local function DecompileScriptSource(u,v,w,x)
w=w or c.generation
x=x or c.clientId
local y
if not v then
v,y=PrepareScriptForMapping(u,true,w,x)
end
if not v then
return nil,y or"Failed to prepare script for decompile.",nil,nil
end

if type(v.source)=="string"and v.source~=""then
return v.source,nil,v.scriptHash,v
end
if v.useDirectBuiltin==true then
local z=v.forceDirectBuiltinRetry==true or
j.CanAttemptBuiltIn(
v,
s.blockedBuiltinUntil,
os.clock()
)
if z then
v.retryProviderId=nil
v.forceDirectBuiltinRetry=nil
v.initialProviderId=v.initialProviderId or"builtin"
j.MarkBuiltInAttempted(v)
local A,B,C,D=TryBuiltInDecompile(u)
if A then
ReportBuiltInDecompileSuccess(B,w,x)
if v.scriptHash then
RememberScriptSourceForHash(v.scriptHash,A)
end
return A,nil,v.scriptHash,v
end

j.DisableBuiltIn(v)
ReportBuiltInDecompileFailure(C,B,D,w,x)
end
local A,B=k.MaterializeServerFallback(v,function()
return ReadScriptBytecode(u)
end)
if not A then
return nil,B,v.scriptHash,v
end
end

if type(v.bytecode)~="string"then
return nil,"Prepared script is missing bytecode.",v.scriptHash,v
end

local z=TakeRetryServerOptions(
v,
if v.builtinDisabled==true then{disabledProviders={"builtin"}}else nil
)
local A,B,C,D=RequestServerDecompile(
v.bytecode,
z,
w,
x
)
if not v.initialProviderId and type(D)=="string"then
v.initialProviderId=D
end
if C then
local E=j.CanAttemptBuiltIn(
v,
s.blockedBuiltinUntil,
os.clock()
)
if E then
j.MarkBuiltInAttempted(v)
local F,G,H,I=TryBuiltInDecompile(u)
if F then
ReportBuiltInDecompileSuccess(G,w,x)
A,B=RequestServerDecompile(v.bytecode,BuildServerOptions(v,{
requestedProvider="builtin",
builtinSource=F,
builtinLatencyMs=G,
}),w,x)
else
j.DisableBuiltIn(v)
ReportBuiltInDecompileFailure(H,G,I,w,x)
A,B=RequestServerDecompile(v.bytecode,BuildServerOptions(v,{
disabledProviders={"builtin"},
}),w,x)
end
else
j.DisableBuiltIn(v)
A,B=RequestServerDecompile(v.bytecode,BuildServerOptions(v,{
disabledProviders={"builtin"},
}),w,x)
end
end
if not A then
return nil,B,v.scriptHash,v
end

if v.scriptHash then
RememberScriptSourceForHash(v.scriptHash,A)
end
return A,nil,v.scriptHash,v
end

local function ResetDecompilerClient()
s.providerId=nil
s.expiresAt=0
s.refreshToken=nil
s.blockedBuiltinUntil=0
t.startedAt=nil
t.lastAt=nil
t.samples=0
t.lastReportAt=0
t.revision=0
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
end end function a.n():typeof(__modImpl())local b=a.cache.n if not b then b={c=__modImpl()}a.cache.n=b end return b.c end end do local function __modImpl()

return function(b)
local c=b.ScriptMappingPipeline
local d=b.WorkerPool
local e=b.UploadSession
local f=b.GenerateSessionGuid
local g=b.CoreGui
local h=b.CorePackages
local i=b.ScriptContext
local j=b.getnilinstances
local k=b.WorkerCount
local l=b.Concurrency
local m=b.JobStatus
local n=b.FailedResync
local o=b.UploadClient
local p=b.DecompilerClient
local q=o.EnqueueScriptSourceUpload
local r=o.IsScriptMappingTransportReady
local s=o.ResetScriptSourceUploadQueue
local t=p.DecompileScriptSource
local u=p.FetchCachedScriptSources
local v=p.GetScriptHashForInstance
local w=p.PrepareScriptForMapping
local x=p.RefreshDecompilerPlan
local y=p.ResetDecompilerClient
local z=4
local A=8
local B=256
local C

local function PublishCurrentMappingStatus()
m:Publish()
end

local function RemoveScriptFromMapping(D,E)
local F=c.jobs[D]
if E~=c.generation or not F or F.state=="removed"then return end

c.instances[D]=nil
c:SetJobState(F,"removed")
F.script=nil
F.prepared=nil
q{
kind="remove",
debugId=D,
generation=E,
attempts=0,
}
end

local function AttachScriptToMappingJob(D,E)
D.script=E
c.instances[D.debugId]=E
if D.destroyingConnection then return end
local F=D.generation
D.destroyingConnection=E.Destroying:Once(function()
RemoveScriptFromMapping(D.debugId,F)
end)
end

local function TrackScriptForMapping(D)
return c:TrackJob(D)~=nil
end

local function DeferScriptMappingUntilTransport(D,E,F,G)
local H=G or D:GetDebugId()
local I=c.jobs[H]
if F~=c.generation or not I then return end
if I.state=="mapped"or I.state=="failed"or I.state=="removed"then return end

c:SetJobState(I,"deferred")
AttachScriptToMappingJob(I,D)
I.prepared=E
end

local function RetryScriptMapping(D,E,F,G,H)
local I=H or D:GetDebugId()
local J=c.jobs[I]
if F~=c.generation or not J then return end
if J.state=="mapped"or J.state=="failed"or J.state=="removed"then return end
if string.find(tostring(G),"Timed out",1,true)then
l:Reduce()
end

J.mappingAttempts=(J.mappingAttempts or 0)+1
if J.mappingAttempts>=z then
m:MarkFailed(I,G or"Failed to prepare or decompile script source.")
return
end

c:SetJobState(J,"queued")
AttachScriptToMappingJob(J,D)
J.prepared=E
local K=math.min(2^math.max(0,J.mappingAttempts-1),A)
task.delay(K,function()
if F~=c.generation or J.generation~=F then return end
if J.state~="queued"then return end
if not r(c.clientId)then
DeferScriptMappingUntilTransport(D,E,F,I)
return
end

c.workers:QueueOperation(D,E,F,I)
end)
end

local function QueueMappedScriptSource(D,E,F,G,H)
local I=H or D:GetDebugId()
local J=c.jobs[I]
if not J then
TrackScriptForMapping(I)
J=c.jobs[I]
elseif J.state=="failed"then
TrackScriptForMapping(I)
elseif J.state=="mapped"or J.state=="awaiting_upload"or J.state=="removed"then
return false
end

local K=D:GetFullName()
AttachScriptToMappingJob(J,D)

c:SetJobState(J,"awaiting_upload")
q{
kind="source",
debugId=I,
path=K,
source=E,
scriptHash=F,
attempts=0,
generation=G,
}
return true
end

local function MapScriptSource(D,E,F,G)
if F~=c.generation then return end

local H=G or D:GetDebugId()
local I=c.jobs[H]
if not I or I.state~="queued"then return end
if not r(c.clientId)then
DeferScriptMappingUntilTransport(D,E,F,H)
return
end
if not c:TryStartMapping(I)then return end

while c.upload.bytes>=o.UploadQueueMaxBytes do
if F~=c.generation then return end
if not r(c.clientId)then
DeferScriptMappingUntilTransport(D,E,F,H)
return
end
task.wait(0.05)
end

AttachScriptToMappingJob(I,D)
local J=c.clientId
if not E then
local K
E,K=w(
D,
true,
F,
J,
I.initialProviderId
)
if not E then
RetryScriptMapping(D,nil,F,K,H)
return
end
end
I.prepared=E
local K,L,M,N=t(
D,
E,
F,
J
)
I.prepared=N
if not I.initialProviderId and N then
I.initialProviderId=N.initialProviderId
end
if not K then
RetryScriptMapping(D,N,F,L,H)
return
end
if F~=c.generation then return end
if c.jobs[H]~=I then return end
if I.state=="mapped"or I.state=="failed"or I.state=="removed"then return end
I.mappingAttempts=0
l:RecordSuccess()

QueueMappedScriptSource(D,K,M,F,H)
end

C=function(D,E,F,G,H)
if G~=c.generation or type(H)~="string"then return end
RetryScriptMapping(E,F,G,tostring(D),H)
end

c.workers=d.new{
MaxConcurrent=k,
MainCallback=MapScriptSource,
OnError=C,
}

local function GetScriptByDebugId(D)
local E=c.instances[D]
if E then
return E
end

for F,G in game:QueryDescendants"LuaSourceContainer"do
if G.ClassName=="Script"and G.RunContext~=Enum.RunContext.Client then continue end
if G:GetDebugId()~=D then continue end

c.instances[D]=G
return G
end

for F,G in j()do
if not G:IsA"LuaSourceContainer"then continue end

if G.ClassName=="Script"and G.RunContext~=Enum.RunContext.Client then continue end
if G:GetDebugId()~=D then continue end

c.instances[D]=G
return G
end

return nil
end

local function RetryFailedScripts()
if not r(c.clientId)then return end

n:ProcessDue(function(D)
local E=GetScriptByDebugId(D.debugId)
if not E then
n:Defer(D)
return
end
if not n:Claim(D)then return end

AttachScriptToMappingJob(D,E)
c.workers:QueueOperation(
E,
nil,
D.generation,
D.debugId
)
end,function(D,E)
if D.state=="failed"then
n:Defer(D)
else
m:MarkFailed(
D.debugId,
"Failed to run periodic resync: "..tostring(E)
)
end
end)
end

local function StartFailedScriptResync()
n:Start(RetryFailedScripts)
end

local function IsCandidateScriptForMapping(D)
local E=(
D.ClassName=="Script"and(
D.RunContext==Enum.RunContext.Server or
D.RunContext==Enum.RunContext.Legacy
)
)
if E then return false end

local F=(
D.RobloxLocked or
D:IsDescendantOf(g)or
D:IsDescendantOf(h)or
D:IsDescendantOf(i)
)
if F then return false end

local G=D:GetDebugId()
if c.jobs[G]then return false end

return true
end

local function QueueScriptForMapping(D,E)
local F=D:GetDebugId()
if not TrackScriptForMapping(F)then return end
AttachScriptToMappingJob(c.jobs[F],D)

m:Publish()
local G=c.generation
if r(c.clientId)then
c.workers:QueueOperation(D,E,G,F)
else
DeferScriptMappingUntilTransport(D,E,G,F)
end
end

local function ResumeDeferredScriptMappings()
if not r(c.clientId)then return end

for D,E in c.jobs do
if E.generation==c.generation and E.state=="deferred"then
c:SetJobState(E,"queued")
c.workers:QueueOperation(E.script,E.prepared,E.generation,D)
end
end
end

local function StartScriptMapping(D)
if not r(D)then return end

c.clientId=D
x(true,c.generation,D)

if not c.descendantConnection then
c.descendantConnection=game.DescendantAdded:Connect(function(E)
if not E:IsA"LuaSourceContainer"then
return
end

if not IsCandidateScriptForMapping(E)then return end
QueueScriptForMapping(E)
end)
end

if c.initialScanRunning or c.initialScanFinished then return end
c.initialScanRunning=true
local E=c.generation


task.spawn(function()
local F={}
local G=false local
H=pcall(function()
local H={
game:QueryDescendants"LuaSourceContainer",
j()
}
local I={}

for J,K in H do
for L,M in K do
if E~=c.generation then return end
local N,O=pcall(function()
if not M:IsA"LuaSourceContainer"then return nil end
if not IsCandidateScriptForMapping(M)then return nil end
return M:GetDebugId()
end)
if not N then
continue
end
if not O then continue end
if I[O]then continue end
I[O]=true
if not TrackScriptForMapping(O)then continue end
AttachScriptToMappingJob(c.jobs[O],M)
table.insert(F,{script=M,debugId=O})
end
end

m:Publish()

local J={}
local K={}
local function flushPreparedScripts()
u(D,J)
for L,M in K do
if E~=c.generation then return end
if r(D)then
c.workers:QueueOperation(M.script,nil,E,M.debugId)
else
DeferScriptMappingUntilTransport(M.script,nil,E,M.debugId)
end
end
table.clear(J)
table.clear(K)
end

for L,M in F do
if E~=c.generation then return end
local N=v(M.script)
if N then table.insert(J,N)end
table.insert(K,M)

if#K>=B then
flushPreparedScripts()
end
if L%250==0 then task.wait()end
end
flushPreparedScripts()

G=true
end)

if E~=c.generation then return end
c.initialScanRunning=false
if H and G then
c.initialScanFinished=true
c.stateVersion+=1
PublishCurrentMappingStatus()
return
end

for I,J in F do
local K=c.jobs[J.debugId]
if c:CanDeferScanJob(K,E)then
local L,M=pcall(
DeferScriptMappingUntilTransport,
J.script,
K.prepared,
E,
J.debugId
)
if not L then
local N,O=pcall(
RetryScriptMapping,
J.script,
K.prepared,
E,
tostring(M),
J.debugId
)
if not N then
m:MarkFailed(
J.debugId,
"Scan recovery failed: "..tostring(O),
false
)
end
end
end
end
task.delay(1,function()
ResumeDeferredScriptMappings()
StartScriptMapping(D)
end)
end)
end

local function ResetScriptMappingState(D)
for E,F in c.jobs do
if F.destroyingConnection then F.destroyingConnection:Disconnect()end
end
local E=c.descendantConnection
local F=c.generation+1
local G=e.new(
f(),
DateTime.now().UnixTimestampMillis,
F
)
c:Reset(D,G)
y()

if E then
E:Disconnect()
c.descendantConnection=nil
end

if c.workers then
c.workers:SetMaxConcurrent(c.currentWorkers)
c.workers:Reset()
end

s()
end

return{
DecompileScriptSource=t,
GetScriptByDebugId=GetScriptByDebugId,
QueueMappedScriptSource=QueueMappedScriptSource,
ResetScriptMappingState=ResetScriptMappingState,
ResumeDeferredScriptMappings=ResumeDeferredScriptMappings,
StartFailedScriptResync=StartFailedScriptResync,
StartScriptMapping=StartScriptMapping,
}
end end function a.o():typeof(__modImpl())local b=a.cache.o if not b then b={c=__modImpl()}a.cache.o=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=b.Console
local e=b.Encode
local f=b.LogService

local function Compile(g,h)
local i,j=loadstring(g,"="..h)
if not i then error(j,0)end
return i
end

c:BindToType("execute",function(g)
local h=string.match(tostring(g.label or"mcp"),"([^/\\]+)$")or"mcp"
local i=Compile(g.source,h)
local j=d.count
local k,l="running"
task.defer(function()
setthreadidentity(g.threadContext or 8)
local m,n=xpcall(i,function(m)

return(string.gsub(debug.traceback(tostring(m),2),"\n[^\n]*\n*$",""))
end)
k=if m then"finished"else"failed"
if not m then
l=n

task.spawn(error,n,0)
end
end)

local m=os.clock()+math.clamp(tonumber(g.waitSeconds)or 2,0,60)
while k=="running"and os.clock()<m do
task.wait()
end
return k,{error=l,printed=d:Since(j)}
end)

c:BindToType("start-script-mapping",function()
return b.RequestScriptMapping()
end)

c:BindToType("get-console-output",function(g)
return d:Report(f:GetLogHistory(),{
limit=math.clamp(tonumber(g.limit)or 20,1,200),
level=g.level,
filter=g.filter,
sinceSeconds=g.sinceSeconds,
oldestFirst=g.logsOrder=="OldestFirst",
summaryOnly=g.summaryOnly==true,
})
end)

c:BindToType("get-data-by-code",function(g)
local h=Compile(g.source,"mcp")
local i=d.count
setthreadidentity(g.threadContext or 8)
local j=table.pack(h())
setthreadidentity(8)
return e.values(j,g.maxStringChars),{printed=d:Since(i)}
end)
end end function a.p():typeof(__modImpl())local b=a.cache.p if not b then b={c=__modImpl()}a.cache.p=b end return b.c end end do local function __modImpl()


return function(b,c)
if not b then error(c,0)end
return b
end end function a.q():typeof(__modImpl())local b=a.cache.q if not b then b={c=__modImpl()}a.cache.q=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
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
end end function a.r():typeof(__modImpl())local b=a.cache.r if not b then b={c=__modImpl()}a.cache.r=b end return b.c end end do local function __modImpl()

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
end end function a.s():typeof(__modImpl())local b=a.cache.s if not b then b={c=__modImpl()}a.cache.s=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
local e=b.Encode
local f="https://gitlab.com/upio/cobalt/-/releases/permalink/latest/downloads/Cobalt.luau"


local function LoadCobalt()
if getgenv().Cobalt then return getgenv().Cobalt end

local g,h=pcall(function()loadstring(game:HttpGet(f))()end)
d(g,"Failed to load Cobalt: "..tostring(h))
local i=os.clock()+10
while not getgenv().Cobalt and os.clock()<i do task.wait(0.1)end
return d(getgenv().Cobalt,"Cobalt loaded but failed to initialize within 10 seconds.")
end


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
if#l==0 then return"0 remotes."end
table.sort(l,function(m,n)return m.calls>n.calls end)

local m={#l.." remotes"..(if#l>j then", the "..j.." with most calls:"else":")}
for n=1,math.min(j,#l)do
local o,p,q=l[n].side,l[n].log,l[n].calls
local r=p.Instance.ClassName
local s=p.Method or((g.FunctionForClasses or{})[o]or{})[r]or""
table.insert(m,o.." "..p.Instance:GetFullName().." ["..r.."] "..s..", "..q.." calls"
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
local h=LoadCobalt().shared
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
end end function a.t():typeof(__modImpl())local b=a.cache.t if not b then b={c=__modImpl()}a.cache.t=b end return b.c end end do local function __modImpl()

return function(b,c)
local d=a.q()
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
end end function a.u():typeof(__modImpl())local b=a.cache.u if not b then b={c=__modImpl()}a.cache.u=b end return b.c end end do local function __modImpl()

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
local l={a.p()
,a.r()
,a.s()
,a.t()
,a.u()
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
end end function a.v():typeof(__modImpl())local b=a.cache.v if not b then b={c=__modImpl()}a.cache.v=b end return b.c end end end




if getgenv().MCP_Loaded==true then
return
end

getgenv().MCP_Loaded=true

local b=getgenv().BridgeURL or getgenv().bridgeurl or...or"localhost:16384"
getgenv().BridgeURL=b
getgenv().bridgeurl=b


if not game:IsLoaded()then
game.Loaded:Wait()
end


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



local n
do




local o='ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'


n=base64encode or function(p)
return((p:gsub('.',function(q)
local r,s='',q:byte()
for t=8,1,-1 do r=r..(s%2^t-s%2^(t-1)>0 and'1'or'0')end
return r
end)..'0000'):gsub('%d%d%d?%d?%d?%d?',function(q)
if(#q<6)then return''end
local r=0
for s=1,6 do r=r+(q:sub(s,s)=='1'and 2^(6-s)or 0)end
return o:sub(r+1,r+1)
end)..({'','==','='})[#p%3+1])
end
end


local o=a.a()
local p=a.b()

local q=type(getscripthash)=="function"and getscripthash or nil
local r=type(decompile)=="function"and decompile or nil


local s=a.c()(function()return DateTime.now().UnixTimestampMillis/1000 end)
print=s:Recorder("Output",getgenv().print or print)
warn=s:Recorder("Warning",getgenv().warn or warn)



local function StripDecompilerBanner(t)
if typeof(t)~="string"then return t end
return(string.gsub(t,"^%s*%-%-[^\n]*[Dd]ecompiled[^\n]*\n","",1))
end

local t=getnilinstances or function()return{}end


local u=(
typeof(WebSocket)~="nil"and
typeof(WebSocket.connect)=="function"
)and(getgenv().DisableWebSocket~=true)


local function GenerateSessionGuid()
local v,w=pcall(function()
return j:GenerateGUID(false)
end)
if v and type(w)=="string"and w~=""then
return w
end
return tostring(os.clock()).."-"..tostring(math.random(1,1000000000))
end

local function GetClientIdentityKey()
local v=m.LocalPlayer
return table.concat({
tostring(game.PlaceId or 0),
tostring(game.JobId or""),
tostring(v and v.UserId or 0),
},":")
end

local function GetStableClientSessionId()
local v=GetClientIdentityKey()
if type(getgenv().MCP_ClientSessionId)~="string"or getgenv().MCP_ClientIdentityKey~=v then
getgenv().MCP_ClientSessionId=GenerateSessionGuid()
getgenv().MCP_ClientIdentityKey=v
end
return getgenv().MCP_ClientSessionId
end


local v
local function WaitForPlaceName()
if v then return end
local w=task.spawn(function()
local w,x=pcall(f.GetProductInfo,f,game.PlaceId)
if w then v=x.Name end
end)
local x=os.clock()+2
while coroutine.status(w)~="dead"and os.clock()<x do task.wait(0.05)end
end

local function GetRegistrationInfo()
local w=m.LocalPlayer
WaitForPlaceName()
return{
type="register",
username=w and w.Name or"Unknown",
userId=w and w.UserId or 0,
placeId=game.PlaceId,
jobId=game.JobId,
placeName=v or"Unknown",
sessionId=GetStableClientSessionId(),
}
end


local w=a.d(){
HttpService=j,
BridgeURL=b,
WebSocketAvailable=u,
GetRegistrationInfo=GetRegistrationInfo,
GuiService=l,
Encode=o,
}
local x=w.CreateBridge


local y=a.e()
local z=a.f()
local A=a.g()
local B=a.h()
local C=a.i()
local D=z.new()
local E=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_ScriptMappingWorkers)or 24),64)
)
local F=a.j().new(
D,
E
)
local G=math.max(
5,
math.min(tonumber(getgenv().MCP_FailedScriptResyncInterval)or 30,600)
)
local H=a.k().new(D,{
IntervalSeconds=G,
MaxDelaySeconds=math.max(G,300),
BatchSize=math.max(
1,
math.min(math.floor(tonumber(getgenv().MCP_FailedScriptResyncBatchSize)or 8),32)
),
})
local I=a.l().new(
D,
H
)
local J=a.m(){
ScriptMappingPipeline=D,
HttpService=j,
BridgeURL=b,
JobStatus=I,
}
local K=a.n(){
ScriptMappingPipeline=D,
HttpService=j,
BridgeURL=b,
StripDecompilerBanner=StripDecompilerBanner,
base64_encode=n,
BuiltInDecompile=r,
GetScriptHash=q,
DecompilerAttemptState=B,
PreparedScript=C,
Concurrency=F,
}
local L=a.o(){
ScriptMappingPipeline=D,
WorkerPool=y,
UploadSession=A,
GenerateSessionGuid=GenerateSessionGuid,
CoreGui=g,
CorePackages=h,
ScriptContext=i,
getnilinstances=t,
WorkerCount=E,
Concurrency=F,
JobStatus=I,
FailedResync=H,
UploadClient=J,
DecompilerClient=K,
}
local M=J.StartUploadQueue
local function PublishScriptMappingStatus()
I:Publish()
end
local N=L.StartScriptMapping
local O=L.StartFailedScriptResync
local P=L.ResetScriptMappingState
local Q=L.ResumeDeferredScriptMappings
local R=L.GetScriptByDebugId
local S=L.QueueMappedScriptSource
local T=L.DecompileScriptSource a.v()

{
CreateBridge=x,
RecordBridgeEnded=w.RecordBridgeEnded,
ScriptMappingPipeline=D,
StartUploadQueue=M,
PublishScriptMappingStatus=PublishScriptMappingStatus,
ResetScriptMappingState=P,
StartScriptMapping=N,
StartFailedScriptResync=O,
ResumeDeferredScriptMappings=Q,
GetScriptByDebugId=R,
DecompileScriptSource=T,
QueueMappedScriptSource=S,
LogService=k,
MarketplaceService=f,
RobloxReplicatedStorage=d,
VirtualInputManager=e,
Console=s,
Encode=o,
Resolve=p,
}